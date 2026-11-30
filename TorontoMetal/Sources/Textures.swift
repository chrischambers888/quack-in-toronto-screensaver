import AppKit
import Metal

/// One GPU texture. Counts its bytes while it is alive so the saver can report what it holds.
final class Tex {
    let texture: MTLTexture
    let uid: Int32
    let bytes: Int

    private static let lock = NSLock()
    private static var nextUID: Int32 = 1
    private static var live = 0

    /// Bytes of texture memory currently held by every scene in this process.
    static var liveBytes: Int {
        lock.lock(); defer { lock.unlock() }
        return live
    }

    init(_ texture: MTLTexture) {
        self.texture = texture
        bytes = texture.width * texture.height * 4
        Tex.lock.lock()
        uid = Tex.nextUID
        Tex.nextUID &+= 1
        Tex.live += bytes
        Tex.lock.unlock()
    }

    deinit {
        Tex.lock.lock()
        Tex.live -= bytes
        Tex.lock.unlock()
    }
}

/// Turns the art code's bitmaps into textures. Small shared pictures (a snowflake, a lamp glow)
/// are uploaded once and reused; large ones are unique to the building they belong to, and the
/// original bitmap is let go as soon as it is on the GPU, so each picture is held only once.
///
/// The cache is only ever touched on the scene's generation queue.
final class TextureStore {
    let device: MTLDevice
    private var shared: [ObjectIdentifier: (image: CGImage, tex: Tex)] = [:]
    private var gradients: [String: Tex] = [:]
    private static let sharedLimit = 160 * 160          // pixels; anything larger is not cached

    init(device: MTLDevice) { self.device = device }

    private(set) lazy var white: Tex = {
        var px: [UInt8] = [255, 255, 255, 255]
        return TextureStore.make(device: device, width: 1, height: 1, bytes: &px, bytesPerRow: 4)!
    }()

    /// An anti-aliased disc, for the few solid layers the art rounds off completely.
    private(set) lazy var disc: Tex = {
        let n = 64
        let ctx = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo)!
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: n, height: n))
        return TextureStore.make(device: device, image: ctx.makeImage()!)!
    }()

    func texture(for image: CGImage) -> Tex? {
        let small = image.width * image.height <= TextureStore.sharedLimit
        let key = ObjectIdentifier(image)
        if small, let hit = shared[key] { return hit.tex }
        guard let t = TextureStore.make(device: device, image: image) else { return nil }
        if small { shared[key] = (image, t) }               // holding the image keeps its identity unique
        return t
    }

    /// A vertical ramp, as used for the haze between rows of buildings. `colors[0]` is the bottom.
    func gradient(colors: [CGColor], locations: [CGFloat]) -> Tex? {
        let key = colors.map { ($0.components ?? []).map { String(format: "%.4f", Double($0)) }.joined(separator: ",") }.joined(separator: "|")
            + "@" + locations.map { String(format: "%.4f", Double($0)) }.joined(separator: ",")
        if let g = gradients[key] { return g }
        let h = 256
        guard let ctx = CGContext(data: nil, width: 1, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo),
              let grad = CGGradient(colorsSpace: sRGBSpace, colors: colors as CFArray, locations: locations) else { return nil }
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        guard let img = ctx.makeImage(), let t = TextureStore.make(device: device, image: img) else { return nil }
        gradients[key] = t
        return t
    }

    /// Lets go of shared pictures nothing on screen is using any more.
    func sweep() {
        for key in Array(shared.keys) {
            guard var entry = shared[key] else { continue }
            shared[key] = nil
            if !isKnownUniquelyReferenced(&entry.tex) { shared[key] = entry }
        }
    }

    // MARK: Upload (safe from any thread)

    static func make(device: MTLDevice, image: CGImage) -> Tex? {
        let w = image.width, h = image.height
        guard w > 0, h > 0 else { return nil }
        let native = image.bitsPerPixel == 32 && image.bitsPerComponent == 8
            && (image.alphaInfo == .premultipliedFirst || image.alphaInfo == .noneSkipFirst)
            && image.bitmapInfo.intersection(.byteOrderMask) == .byteOrder32Little
        if native, let data = image.dataProvider?.data, let p = CFDataGetBytePtr(data),
           CFDataGetLength(data) >= image.bytesPerRow * (h - 1) + w * 4 {
            return make(device: device, width: w, height: h, bytes: p, bytesPerRow: image.bytesPerRow)
        }
        // Anything in another layout is redrawn into the one the renderer expects.
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return nil }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return make(device: device, width: w, height: h, bytes: raw, bytesPerRow: ctx.bytesPerRow)
    }

    static func make(device: MTLDevice, width: Int, height: Int, bytes: UnsafeRawPointer, bytesPerRow: Int) -> Tex? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        d.usage = .shaderRead
        // On Apple silicon the CPU and GPU share memory; "managed" (the Mac default) would keep a second copy.
        d.storageMode = device.hasUnifiedMemory ? .shared : .managed
        guard let t = device.makeTexture(descriptor: d) else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: bytes, bytesPerRow: bytesPerRow)
        return Tex(t)
    }
}
