import AppKit
import QuartzCore
import CoreText

/// The date, the weather and the word of the day, halfway up the left-hand side, for as long as the saver runs.
///
/// That is clear of the clock that macOS puts over the top of a screen saver, and of Quack and the shops down below.
/// It is in front of the city, so it brings a soft shade with it to be read against. It is drawn once into a bitmap,
/// and again only when it has something new to say.
final class Caption {
    let layer = plainLayer()

    private static let width: CGFloat = 620, height: CGFloat = 400
    private static let middle: CGFloat = 505                            // how high up the screen, which is 1000 tall

    private let wu: CGFloat, scale: CGFloat
    private let margin: CGFloat
    private let fit: CGFloat                    // smaller than life on a screen too narrow for it
    private let shade = plainLayer(), card = plainLayer()
    private var said = ""

    /// Whether the user wants any of it.
    static var wanted: Bool { Settings.prefs.showWord || Settings.prefs.showWeather }

    init(wu: CGFloat, scale: CGFloat) {
        self.wu = wu
        self.scale = scale
        margin = max(28, wu * 0.035)
        fit = min(1, (wu - margin * 2) / Caption.width)
        layer.addSublayer(shade)
        layer.addSublayer(card)
        refresh()
        // Words that never leave could burn into some screens, so they wander by a few units, far too slowly to see.
        // They all go by the same clock, so that when one scene fades into another they are in the same place in both.
        wander("position.x", 12, over: 170)
        wander("position.y", 10, over: 230)
    }

    private func wander(_ path: String, _ far: CGFloat, over time: CFTimeInterval) {
        let a = CABasicAnimation(keyPath: path)
        a.fromValue = NSNumber(value: Double(-far / 2))
        a.toValue = NSNumber(value: Double(far / 2))
        a.isAdditive = true
        a.duration = time
        a.autoreverses = true
        a.repeatCount = .infinity
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        a.beginTime = 1
        card.add(a, forKey: path)
    }

    /// Draws the words again if the weather has moved on. (A new day, and so a new word, brings a whole new scene.)
    func refresh() {
        let say = Caption.heading()
        guard say != said else { return }
        said = say
        put()
    }

    private func put() {
        let p = Caption.picture(scale: scale * fit)
        let w = p.wide * fit, h = p.tall * fit
        card.contents = p.image.image
        card.bounds = CGRect(origin: .zero, size: p.image.size)
        card.transform = CATransform3DMakeScale(fit, fit, 1)
        card.position = P(margin - 10 * fit, Caption.middle + h / 2 - p.image.size.height * fit)       // its top left corner is where the words begin
        let dark = Caption.backing(wide: margin + w, tall: h)
        shade.contents = dark.image
        shade.bounds = CGRect(origin: .zero, size: dark.size)
        shade.position = P(0, Caption.middle - dark.size.height / 2)
    }

    /// A shade in from the edge of the screen, that melts away above, below and to the right of the words.
    private static func backing(wide: CGFloat, tall: CGFloat) -> Bitmap {
        let soft: CGFloat = 180, W = wide + soft * 1.6, H = tall + soft * 2, color = Light.captionShade
        // it is all gentle slopes, so a small picture of it will do
        return makeBitmap(W, H, scale: 0.5) { ctx in
            let n = Int(W / 4)
            for i in 0...n {
                let x = CGFloat(i) * 4, across = 1 - smooth(wide - soft * 0.5, W, x)
                guard across > 0 else { continue }
                let stops = (0...24).map { k -> (CGFloat, RGBA) in
                    let y = CGFloat(k) / 24 * H
                    return (CGFloat(k) / 24, color.with(Light.captionBacking * across * smooth(0, soft * 1.25, y) * (1 - smooth(H - soft * 1.25, H, y))))
                }
                vGradient(ctx, R(x, 0, 4, H), stops)
            }
        }
    }

    // MARK: The words

    static func heading() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_CA")
        f.timeZone = Almanack.toronto
        f.dateFormat = "EEEE, MMMM d"
        var bits = [f.string(from: Env.now.date)]
        let w = Env.weather
        // only a real reading is worth telling anybody
        if Settings.prefs.showWeather && w.live {
            if let t = w.temperature {
                var s = degrees(t)
                if let feels = w.feelsLike, abs(feels - t) >= 5 { s += ", feels \(degrees(feels))" }
                bits.append(s)
            }
            bits.append(w.words(Env.daypart))
        }
        return bits.joined(separator: "  ·  ").uppercased(with: Locale(identifier: "en_CA"))
    }

    static func degrees(_ c: Double) -> String {
        let v = Settings.prefs.fahrenheit ? c * 9 / 5 + 32 : c
        let n = Int(v.rounded())
        return "\(n < 0 ? "−" : "")\(abs(n))°\(Settings.prefs.fahrenheit ? "F" : "C")"
    }

    /// The words, starting at the top left of the picture, and how far across it and down it they really reach.
    static func picture(scale: CGFloat) -> (image: Bitmap, wide: CGFloat, tall: CGFloat) {
        let ink = Light.caption, shade = Light.captionShade
        let W = width - 20
        func text(_ s: String, _ font: String, _ size: CGFloat, _ alpha: CGFloat, kern: CGFloat = 0, leading: CGFloat = 0) -> NSAttributedString {
            var line = leading
            let style = withUnsafeBytes(of: &line) { p in
                [CTParagraphStyleSetting(spec: .lineSpacingAdjustment, valueSize: MemoryLayout<CGFloat>.size, value: p.baseAddress!)]
                    .withUnsafeBufferPointer { CTParagraphStyleCreate($0.baseAddress, 1) }
            }
            return NSAttributedString(string: s, attributes: [
                NSAttributedString.Key(kCTFontAttributeName as String): makeFont(font, size),
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink.with(alpha).cg,
                NSAttributedString.Key(kCTKernAttributeName as String): kern,
                NSAttributedString.Key(kCTParagraphStyleAttributeName as String): style,
            ])
        }
        func size(fitting s: String, _ font: String, _ most: CGFloat, kern: CGFloat = 0) -> CGFloat {
            let w = textWidth(s, makeFont(font, most), kern: kern)
            return w > W ? most * W / w : most
        }
        var blocks: [(NSAttributedString, CGFloat)] = []                // and the space above each
        let head = heading()
        blocks.append((text(head, "AvenirNext-DemiBold", size(fitting: head, "AvenirNext-DemiBold", 17, kern: 2), 0.92, kern: 2), 0))
        if Settings.prefs.showWord {
            let w = WordOfTheDay.today
            blocks.append((text(w.word, "Baskerville-SemiBold", size(fitting: w.word, "Baskerville-SemiBold", 66), 1), 12))
            blocks.append((text("\(w.say)  ·  \(w.part)", "AvenirNext-MediumItalic", 18, 0.85, kern: 0.4), 2))
            blocks.append((text(w.meaning, "Baskerville-SemiBold", 25, 1, leading: 2), 9))
            blocks.append((text(w.example, "Baskerville-SemiBoldItalic", 20.5, 0.84, leading: 2), 7))
        }
        var wide: CGFloat = 0, tall: CGFloat = 0
        let image = makeBitmap(width, height, scale: scale) { ctx in
            // twice over: a wide soft shadow, then the words again with a tight one
            // (by day, when there is a pale city behind them, with one in between as well)
            for (pass, blur) in (Env.isDay ? [20, 8, 4] : [20, 4] as [CGFloat]).enumerated() {
                var y = height - 8
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: blur * scale, color: shade.with(pass == 0 ? 0.85 : 0.7).cg)
                ctx.beginTransparencyLayer(auxiliaryInfo: nil)
                for (s, above) in blocks {
                    y -= above
                    let setter = CTFramesetterCreateWithAttributedString(s)
                    func size(_ w: CGFloat) -> CGSize { CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(), nil, CGSize(width: w, height: 400), nil) }
                    func deep(_ w: CGFloat) -> CGFloat { size(w).height.rounded(.up) }
                    // as narrow as it can be without taking another line, so that no word is left on a line by itself
                    let h = deep(W)
                    var w = W
                    while w > W * 0.55 && deep(w - 8) == h { w -= 8 }
                    wide = max(wide, 10 + size(w).width)
                    let frame = CTFramesetterCreateFrame(setter, CFRange(), CGPath(rect: R(10, y - h - 2, w + 1, h + 2), transform: nil), nil)
                    CTFrameDraw(frame, ctx)
                    y -= h + 2
                }
                tall = height - y
                ctx.endTransparencyLayer()
                ctx.restoreGState()
            }
        }
        return (image, wide, tall)
    }
}
