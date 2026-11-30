import AppKit
import QuartzCore
import Metal

struct SpriteInstance {
    var m: SIMD4<Float>
    var t: SIMD4<Float>
    var color: SIMD4<Float>
}

struct FlakeInstance {
    var a: SIMD4<Float>                 // x0, drift, falls per master period, phase
    var b: SIMD4<Float>                 // sway amplitude, sways per master period, sway phase, size
    var c: SIMD4<Float>                 // alpha
}

struct FrameUniforms {
    var viewSize: SIMD2<Float>
    var timeU: Float                    // position within the master period, 0…1
    var pad: Float = 0
}

enum DrawCmd {
    case sprites(MTLTexture, Int, Int)  // texture, first instance, count
    case snow(Int)
}

/// Collects one frame's sprites, in painting order, straight into the buffer the GPU reads.
/// Neighbours that share a texture become a single draw call.
struct FrameBuilder {
    let base: UnsafeMutablePointer<SpriteInstance>
    let capacity: Int
    var count = 0
    var cmds: [DrawCmd]
    private var runStart = 0
    private var runUID: Int32 = -1
    private var runTex: MTLTexture?

    init(base: UnsafeMutablePointer<SpriteInstance>, capacity: Int, cmds: [DrawCmd]) {
        self.base = base
        self.capacity = capacity
        self.cmds = cmds
    }

    mutating func flush() {
        if count > runStart, let tx = runTex { cmds.append(.sprites(tx, runStart, count - runStart)) }
        runStart = count
    }

    mutating func snow(_ i: Int) {
        flush()
        runUID = -1
        runTex = nil
        cmds.append(.snow(i))
    }

    /// Adds every sprite of one plane of one item, moved to where the item is on screen.
    @inline(__always)
    mutating func add(_ item: MItem, plane: Int, zoom: Float, dx: Float, dy: Float) {
        item.planes[plane].withUnsafeBufferPointer { sprites in
            for s in sprites {
                var alpha: Float = 1
                if s.anim0 >= 0 {
                    alpha = item.animValues[Int(s.anim0)]
                    if s.anim1 >= 0 { alpha *= item.animValues[Int(s.anim1)] }
                    if alpha <= 0.002 { continue }
                }
                if count >= capacity { return }
                if s.texUID != runUID {
                    flush()
                    runUID = s.texUID
                    runTex = item.textures[Int(s.texIndex)].texture
                }
                base[count] = SpriteInstance(m: s.m * zoom, t: SIMD4(s.t.x * zoom + dx, s.t.y * zoom + dy, 0, 0), color: s.color * alpha)
                count += 1
            }
        }
    }

    /// A single quad in screen units, for the readout.
    mutating func add(_ tex: Tex, x: Float, y: Float, w: Float, h: Float) {
        guard count < capacity else { return }
        flush()
        runUID = tex.uid
        runTex = tex.texture
        base[count] = SpriteInstance(m: SIMD4(w, 0, 0, h), t: SIMD4(x, y, 0, 0), color: SIMD4(1, 1, 1, 1))
        count += 1
    }
}

final class Renderer {
    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let spritePipeline: MTLRenderPipelineState
    private let snowPipeline: MTLRenderPipelineState
    private let sampler: MTLSamplerState
    private var ring: [MTLBuffer] = []
    private let inflight = DispatchSemaphore(value: 3)
    private var frame = 0
    private var cmdScratch: [DrawCmd] = []
    static let capacity = 24_000
    /// Testing only: present empty frames, to measure what presenting alone costs.
    static let drawNothing = ProcessInfo.processInfo.environment["METAL_EMPTY"] != nil

    private(set) var lastSprites = 0, lastDraws = 0

    /// The readout in the corner, when there is one.
    var hud: (tex: Tex, w: Float, h: Float)?

    init?(device: MTLDevice) {
        self.device = device
        guard let q = device.makeCommandQueue(),
              let lib = try? device.makeLibrary(source: shaderSource, options: nil) else { return nil }
        queue = q
        func pipeline(_ vs: String, _ fs: String) -> MTLRenderPipelineState? {
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = lib.makeFunction(name: vs)
            d.fragmentFunction = lib.makeFunction(name: fs)
            let c = d.colorAttachments[0]!
            c.pixelFormat = .bgra8Unorm
            c.isBlendingEnabled = true                       // everything is premultiplied
            c.sourceRGBBlendFactor = .one
            c.sourceAlphaBlendFactor = .one
            c.destinationRGBBlendFactor = .oneMinusSourceAlpha
            c.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            return try? device.makeRenderPipelineState(descriptor: d)
        }
        let sd = MTLSamplerDescriptor()
        sd.minFilter = .linear
        sd.magFilter = .linear
        sd.sAddressMode = .clampToEdge
        sd.tAddressMode = .clampToEdge
        guard let sp = pipeline("sprite_vs", "sprite_fs"), let sn = pipeline("snow_vs", "sprite_fs"),
              let smp = device.makeSamplerState(descriptor: sd) else { return nil }
        spritePipeline = sp
        snowPipeline = sn
        sampler = smp
        for _ in 0..<3 {
            guard let b = device.makeBuffer(length: Renderer.capacity * MemoryLayout<SpriteInstance>.stride, options: .storageModeShared) else { return nil }
            ring.append(b)
        }
    }

    /// Draws one frame to the screen. Returns false if it had to be skipped.
    @discardableResult
    func draw(scene: MScene, time t: Double, layer: CAMetalLayer, provided: CAMetalDrawable?, stats: FrameStats) -> Bool {
        let began = CACurrentMediaTime()
        guard inflight.wait(timeout: .now()) == .success else { stats.skipped += 1; return false }
        guard let drawable = provided ?? layer.nextDrawable(), let cb = queue.makeCommandBuffer() else {
            inflight.signal()
            stats.skipped += 1
            return false
        }
        encode(scene: scene, time: t, into: cb, target: drawable.texture)
        drawable.addPresentedHandler { [stats] d in stats.didPresent(d.presentedTime) }
        let sem = inflight
        cb.addCompletedHandler { _ in sem.signal() }
        cb.present(drawable)
        cb.commit()
        stats.didRender(cpu: CACurrentMediaTime() - began)
        return true
    }

    /// Draws one frame into a picture, for checking the result without a window.
    func image(scene: MScene, time t: Double, width: Int, height: Int) -> CGImage? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]
        d.storageMode = device.hasUnifiedMemory ? .shared : .managed
        guard let target = device.makeTexture(descriptor: d), let cb = queue.makeCommandBuffer() else { return nil }
        encode(scene: scene, time: t, into: cb, target: target)
        if !device.hasUnifiedMemory, let blit = cb.makeBlitCommandEncoder() {
            blit.synchronize(resource: target)
            blit.endEncoding()
        }
        cb.commit()
        cb.waitUntilCompleted()
        guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: sRGBSpace,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
              let raw = ctx.data else { return nil }
        target.getBytes(raw, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        return ctx.makeImage()
    }

    private func encode(scene: MScene, time t: Double, into cb: MTLCommandBuffer, target: MTLTexture) {
        let buffer = ring[frame % ring.count]
        frame += 1
        cmdScratch.removeAll(keepingCapacity: true)
        var builder = FrameBuilder(base: buffer.contents().bindMemory(to: SpriteInstance.self, capacity: Renderer.capacity),
                                   capacity: Renderer.capacity, cmds: cmdScratch)
        if !Renderer.drawNothing { scene.emit(&builder, time: t, stamp: frame) }
        if let h = hud { builder.add(h.tex, x: 10 / Float(scene.unit), y: 10 / Float(scene.unit), w: h.w, h: h.h) }
        builder.flush()
        cmdScratch = builder.cmds
        lastSprites = builder.count
        lastDraws = cmdScratch.count

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 3 / 255, green: 6 / 255, blue: 20 / 255, alpha: 1)
        guard let enc = cb.makeRenderCommandEncoder(descriptor: pass) else { return }

        var uniforms = FrameUniforms(viewSize: SIMD2(Float(scene.wu), 1000), timeU: Float(t.truncatingRemainder(dividingBy: MScene.masterPeriod) / MScene.masterPeriod))
        enc.setVertexBytes(&uniforms, length: MemoryLayout<FrameUniforms>.stride, index: 1)
        enc.setFragmentSamplerState(sampler, index: 0)
        var spritesBound = false
        for cmd in cmdScratch {
            switch cmd {
            case let .sprites(tex, start, count):
                if !spritesBound {
                    enc.setRenderPipelineState(spritePipeline)
                    enc.setVertexBuffer(buffer, offset: 0, index: 0)
                    spritesBound = true
                }
                enc.setFragmentTexture(tex, index: 0)
                enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: count, baseInstance: start)
            case let .snow(i):
                let batch = scene.snow[i]
                guard batch.count > 0 else { continue }
                enc.setRenderPipelineState(snowPipeline)
                enc.setVertexBuffer(batch.buffer, offset: 0, index: 0)
                enc.setFragmentTexture(batch.tex.texture, index: 0)
                enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: batch.count)
                spritesBound = false
            }
        }
        enc.endEncoding()
    }
}

let shaderSource = """
#include <metal_stdlib>
using namespace metal;

struct Uniforms { float2 viewSize; float timeU; float pad; };
struct SpriteInst { float4 m; float4 t; float4 color; };
struct FlakeInst { float4 a; float4 b; float4 c; };
struct VOut { float4 position [[position]]; float2 uv; float4 color; };

vertex VOut sprite_vs(uint vid [[vertex_id]], uint iid [[instance_id]],
                      const device SpriteInst *inst [[buffer(0)]], constant Uniforms &u [[buffer(1)]]) {
    SpriteInst s = inst[iid];
    float2 c = float2(vid & 1, vid >> 1);
    float2 p = float2(s.m.x * c.x + s.m.z * c.y + s.t.x, s.m.y * c.x + s.m.w * c.y + s.t.y);
    VOut o;
    o.position = float4(p / u.viewSize * 2.0 - 1.0, 0.0, 1.0);
    o.uv = float2(c.x, 1.0 - c.y);
    o.color = s.color;
    return o;
}

// Every flake's whole journey is worked out here from the clock alone: nothing is sent per frame.
vertex VOut snow_vs(uint vid [[vertex_id]], uint iid [[instance_id]],
                    const device FlakeInst *inst [[buffer(0)]], constant Uniforms &u [[buffer(1)]]) {
    FlakeInst f = inst[iid];
    float fall = fract(u.timeU * f.a.z + f.a.w);
    float sway = f.b.x * sin(6.2831853 * (u.timeU * f.b.y + f.b.z));
    float2 centre = float2(f.a.x + f.a.y * fall + sway, 1030.0 - 1060.0 * fall);
    float2 c = float2(vid & 1, vid >> 1);
    float2 p = centre + (c - 0.5) * f.b.w;
    VOut o;
    o.position = float4(p / u.viewSize * 2.0 - 1.0, 0.0, 1.0);
    o.uv = float2(c.x, 1.0 - c.y);
    o.color = float4(f.c.x);
    return o;
}

fragment float4 sprite_fs(VOut in [[stage_in]], texture2d<float> tex [[texture(0)]], sampler smp [[sampler(0)]]) {
    return tex.sample(smp, in.uv) * in.color;
}
"""
