import UIKit

enum StyleKind: Int, CaseIterable {
    case glass, standard, skeuo, newYear
    var title: String { ["Glass", "Default", "Skeuo", "Новый год"][rawValue] }
}

extension UIColor {
    convenience init(hex: UInt32, a: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: a)
    }
}

extension Notification.Name {
    static let styleChanged = Notification.Name("styleChanged")
    static let snowChanged = Notification.Name("snowChanged")
}

final class Theme {
    static let shared = Theme()
    var style: StyleKind = StyleKind(rawValue: UserDefaults.standard.integer(forKey: "style")) ?? .glass {
        didSet {
            UserDefaults.standard.set(style.rawValue, forKey: "style")
            NotificationCenter.default.post(name: .styleChanged, object: nil)
        }
    }
    var text: UIColor { style == .skeuo ? UIColor(hex: 0x23262C) : UIColor(hex: 0xEDEDF0) }
    var subtext: UIColor { style == .skeuo ? UIColor(hex: 0x5A606B) : UIColor(hex: 0x9A9BA5) }
    var accent: UIColor { [UIColor(hex: 0x7AA2FF), UIColor(hex: 0x4D6BFE), UIColor(hex: 0x2F66D0), UIColor(hex: 0xF4C95D)][style.rawValue] }
    var snow: Bool {
        get { UserDefaults.standard.object(forKey: "snow") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "snow"); NotificationCenter.default.post(name: .snowChanged, object: nil) }
    }
    var userText: UIColor { style == .standard ? .white : (style == .skeuo ? .white : .white) }
    var statusBar: UIStatusBarStyle { style == .skeuo ? .default : .lightContent }
}

// MARK: - Animated background

final class BackgroundView: UIView {
    private let base = CAGradientLayer()
    private var blobs: [CAGradientLayer] = []
    private let snow = CAEmitterLayer()
    private let lights = CALayer()
    private var lightsKey = ""

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.addSublayer(base)
        for _ in 0..<3 {
            let b = CAGradientLayer()
            b.type = .radial
            b.startPoint = CGPoint(x: 0.5, y: 0.5); b.endPoint = CGPoint(x: 1, y: 1)
            layer.addSublayer(b); blobs.append(b)
        }
        snow.emitterShape = .line
        snow.beginTime = CACurrentMediaTime() - 14      // pre-warm: the screen is already snowing on launch
        layer.addSublayer(snow); layer.addSublayer(lights)
        NotificationCenter.default.addObserver(self, selector: #selector(apply), name: .styleChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(apply), name: .snowChanged, object: nil)
        apply()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func cg(_ h: UInt32) -> CGColor { UIColor(hex: h).cgColor }

    @objc func apply() {
        let s = Theme.shared.style
        switch s {
        case .glass: base.colors = [cg(0x080B18), cg(0x16103A)]
        case .standard: base.colors = [cg(0x0E0E10), cg(0x0E0E10)]
        case .skeuo: base.colors = [cg(0xE4E7EC), cg(0xB9BFC9)]
        case .newYear: base.colors = [cg(0x06142B), cg(0x2A0D1E)]
        }
        let pal: [UInt32] = s == .newYear ? [0xE5484D, 0x1F9D63, 0xF4C95D] : [0x4D6BFE, 0x9B5CFF, 0x22D3EE]
        for (i, b) in blobs.enumerated() { b.colors = [UIColor(hex: pal[i], a: 0.55).cgColor, UIColor(hex: pal[i], a: 0).cgColor] }
        let on: Float = (s == .glass || s == .newYear) ? 1 : 0
        UIView.animate(withDuration: 0.5) { self.blobs.forEach { $0.opacity = on } }
        lights.isHidden = s != .newYear

        snow.isHidden = !Theme.shared.snow
        let tint = s == .skeuo ? UIColor(hex: 0x8FA6C8) : UIColor.white
        let k: Float = s == .newYear ? 3.2 : 1
        snow.emitterCells = [
            cell(BackgroundView.dot, 4 * k, 0.35, 22, 0.55, tint),
            cell(BackgroundView.dot, 2.5 * k, 0.6, 38, 0.75, tint),
            cell(BackgroundView.flake, 1 * k, 0.55, 55, 0.9, tint)]
        startFestiveLoop(enabled: s == .newYear)
    }

    private func cell(_ img: CGImage?, _ rate: Float, _ scale: CGFloat, _ speed: CGFloat, _ alpha: CGFloat, _ tint: UIColor) -> CAEmitterCell {
        let c = CAEmitterCell()
        c.contents = img
        c.birthRate = rate; c.lifetime = Float(900 / speed)
        c.velocity = speed; c.velocityRange = speed * 0.35
        c.emissionLongitude = .pi / 2 + 0.12; c.emissionRange = .pi / 8
        c.scale = scale; c.scaleRange = scale * 0.5
        c.color = tint.withAlphaComponent(alpha).cgColor
        c.alphaRange = 0.25
        c.spin = 0.4; c.spinRange = 0.8
        return c
    }

    static let dot: CGImage? = {
        let d: CGFloat = 28
        UIGraphicsBeginImageContextWithOptions(CGSize(width: d, height: d), false, 0)
        defer { UIGraphicsEndImageContext() }
        guard let ctx = UIGraphicsGetCurrentContext(),
              let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0).cgColor] as CFArray,
                                 locations: [0.25, 1]) else { return nil }
        let c = CGPoint(x: d / 2, y: d / 2)
        ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: d / 2, options: [])
        return UIGraphicsGetImageFromCurrentImageContext()?.cgImage
    }()

    static let flake: CGImage? = {
        let d: CGFloat = 40
        UIGraphicsBeginImageContextWithOptions(CGSize(width: d, height: d), false, 0)
        defer { UIGraphicsEndImageContext() }
        guard let ctx = UIGraphicsGetCurrentContext() else { return nil }
        ctx.setStrokeColor(UIColor.white.cgColor); ctx.setLineWidth(1.8); ctx.setLineCap(.round)
        let c = CGPoint(x: d / 2, y: d / 2), r = d / 2 - 3
        for i in 0..<3 {
            let a = CGFloat.pi / 3 * CGFloat(i)
            ctx.move(to: CGPoint(x: c.x - cos(a) * r, y: c.y - sin(a) * r))
            ctx.addLine(to: CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r))
        }
        ctx.strokePath()
        return UIGraphicsGetImageFromCurrentImageContext()?.cgImage
    }()

    private func buildLights() {
        let key = "\(bounds.width)x\(safeAreaInsets.top)"
        guard key != lightsKey, bounds.width > 0 else { return }
        lightsKey = key
        lights.sublayers?.forEach { $0.removeFromSuperlayer() }
        lights.frame = bounds
        let top = max(safeAreaInsets.top - 14, 2), w = bounds.width, swags = 4
        let sw = w / CGFloat(swags)
        let path = UIBezierPath(); path.move(to: CGPoint(x: 0, y: top))
        for i in 0..<swags {
            path.addQuadCurve(to: CGPoint(x: sw * CGFloat(i + 1), y: top), controlPoint: CGPoint(x: sw * (CGFloat(i) + 0.5), y: top + 32))
        }
        let wire = CAShapeLayer(); wire.path = path.cgPath; wire.fillColor = nil
        wire.strokeColor = UIColor(hex: 0x6A6A78, a: 0.8).cgColor; wire.lineWidth = 1
        lights.addSublayer(wire)
        let colors: [UInt32] = [0xE5484D, 0xF4C95D, 0x2BB673, 0x4D9BFF]
        let n = 18
        for i in 0..<n {
            let x = w * (CGFloat(i) + 0.5) / CGFloat(n)
            let u = x.truncatingRemainder(dividingBy: sw) / sw
            let y = top + 64 * u * (1 - u) + 5
            let bulb = CAShapeLayer()
            bulb.path = UIBezierPath(ovalIn: CGRect(x: x - 3.5, y: y, width: 7, height: 8)).cgPath
            let col = UIColor(hex: colors[i % colors.count])
            bulb.fillColor = col.cgColor
            bulb.shadowColor = col.cgColor; bulb.shadowOpacity = 1; bulb.shadowRadius = 9; bulb.shadowOffset = .zero
            bulb.transform = CATransform3DMakeScale(1.3, 1.3, 1)
            let tw = CABasicAnimation(keyPath: "opacity"); tw.fromValue = 1; tw.toValue = 0.3
            tw.fromValue = 1; tw.toValue = 0.15
            tw.duration = 0.5 + Double(i % 3) * 0.2; tw.autoreverses = true; tw.repeatCount = .infinity
            tw.beginTime = CACurrentMediaTime() + Double(i) * 0.12; tw.fillMode = .backwards
            bulb.add(tw, forKey: "tw")
            lights.addSublayer(bulb)
        }
    }

    // MARK: - Occasional festive flyovers (a small Santa silhouette, drifting stars)

    private var festiveTimer: Timer?

    private func startFestiveLoop(enabled: Bool) {
        festiveTimer?.invalidate(); festiveTimer = nil
        guard enabled else { return }
        festiveTimer = Timer.scheduledTimer(withTimeInterval: 9, repeats: true) { [weak self] _ in
            guard let s = self, Theme.shared.style == .newYear, Theme.shared.snow else { return }
            if Bool.random() { s.flySanta() } else { s.twinkleBurst() }
        }
        // show the first flyover shortly after the style turns on, not 9s later
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            if Theme.shared.style == .newYear { self?.flySanta() }
        }
    }

    private func flySanta() {
        guard bounds.width > 0 else { return }
        let santa = CAShapeLayer()
        santa.path = BackgroundView.santaPath
        santa.fillColor = UIColor(hex: 0xE5484D).cgColor
        santa.strokeColor = UIColor.white.withAlphaComponent(0.8).cgColor
        santa.lineWidth = 0.6
        santa.shadowColor = UIColor(hex: 0xF4C95D).cgColor; santa.shadowOpacity = 0.6; santa.shadowRadius = 6
        let scale: CGFloat = 0.9
        santa.bounds = CGRect(x: 0, y: 0, width: 64 * scale, height: 30 * scale)
        santa.transform = CATransform3DMakeScale(scale, scale, 1)
        let y = bounds.height * CGFloat.random(in: 0.08...0.3)
        let leftToRight = Bool.random()
        let from = CGPoint(x: leftToRight ? -40 : bounds.width + 40, y: y)
        let to = CGPoint(x: leftToRight ? bounds.width + 40 : -40, y: y - 20)
        santa.position = from
        if !leftToRight { santa.setAffineTransform(CGAffineTransform(scaleX: -1, y: 1)) }
        layer.addSublayer(santa)
        let move = CAKeyframeAnimation(keyPath: "position")
        let mid = CGPoint(x: (from.x + to.x) / 2, y: min(from.y, to.y) - 26)
        let path = UIBezierPath(); path.move(to: from); path.addQuadCurve(to: to, controlPoint: mid)
        move.path = path.cgPath; move.duration = 6.5; move.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]; fade.keyTimes = [0, 0.12, 0.85, 1]; fade.duration = move.duration
        let group = CAAnimationGroup(); group.animations = [move, fade]; group.duration = move.duration
        group.isRemovedOnCompletion = true
        santa.add(group, forKey: "fly")
        DispatchQueue.main.asyncAfter(deadline: .now() + move.duration + 0.1) { santa.removeFromSuperlayer() }
    }

    /// A soft sparkle burst, like a distant firework, somewhere over the top half of the screen.
    private func twinkleBurst() {
        guard bounds.width > 0 else { return }
        let center = CGPoint(x: bounds.width * CGFloat.random(in: 0.2...0.8), y: bounds.height * CGFloat.random(in: 0.12...0.32))
        let colors: [UInt32] = [0xF4C95D, 0xE5484D, 0x2BB673, 0x4D9BFF]
        for _ in 0..<10 {
            let dot = CALayer()
            let s: CGFloat = CGFloat.random(in: 2...4)
            dot.bounds = CGRect(x: 0, y: 0, width: s, height: s); dot.cornerRadius = s / 2
            let col = UIColor(hex: colors.randomElement()!)
            dot.backgroundColor = col.cgColor
            dot.shadowColor = col.cgColor; dot.shadowOpacity = 1; dot.shadowRadius = 4; dot.shadowOffset = .zero
            dot.position = center
            layer.addSublayer(dot)
            let a = CGFloat.random(in: 0...(2 * .pi)), r = CGFloat.random(in: 18...42)
            let move = CABasicAnimation(keyPath: "position")
            move.toValue = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
            let fade = CABasicAnimation(keyPath: "opacity"); fade.fromValue = 1; fade.toValue = 0
            let scale = CABasicAnimation(keyPath: "transform.scale"); scale.fromValue = 1; scale.toValue = 0.2
            let group = CAAnimationGroup(); group.animations = [move, fade, scale]
            group.duration = 1.1; group.timingFunction = CAMediaTimingFunction(name: .easeOut)
            dot.add(group, forKey: "burst")
            DispatchQueue.main.asyncAfter(deadline: .now() + group.duration) { dot.removeFromSuperlayer() }
        }
    }

    /// A tiny sleigh-and-reindeer silhouette, drawn once in code.
    static let santaPath: CGPath = {
        let p = UIBezierPath()
        p.move(to: CGPoint(x: 0, y: 20))
        p.addCurve(to: CGPoint(x: 18, y: 20), controlPoint1: CGPoint(x: 4, y: 12), controlPoint2: CGPoint(x: 12, y: 12))
        p.addLine(to: CGPoint(x: 22, y: 26)); p.addLine(to: CGPoint(x: 2, y: 26)); p.close()
        for i in 0..<3 {
            let bx = CGFloat(22 + i * 10)
            p.move(to: CGPoint(x: bx, y: 20)); p.addLine(to: CGPoint(x: bx + 7, y: 11))
            p.addLine(to: CGPoint(x: bx + 10, y: 12)); p.addLine(to: CGPoint(x: bx + 4, y: 20)); p.close()
        }
        return p.cgPath
    }()

    override func layoutSubviews() {
        super.layoutSubviews()
        base.frame = bounds
        let d = max(bounds.width, bounds.height) * 0.8
        for (i, b) in blobs.enumerated() {
            b.bounds = CGRect(x: 0, y: 0, width: d, height: d)
            let from = CGPoint(x: bounds.width * [0.2, 0.9, 0.5][i], y: bounds.height * [0.2, 0.5, 0.95][i])
            let to = CGPoint(x: bounds.width * [0.8, 0.1, 0.2][i], y: bounds.height * [0.6, 0.2, 0.4][i])
            b.position = from
            b.removeAllAnimations()
            let a = CABasicAnimation(keyPath: "position")
            a.fromValue = from; a.toValue = to
            a.duration = 9 + Double(i) * 3; a.autoreverses = true; a.repeatCount = .infinity
            a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            b.add(a, forKey: "drift")
        }
        snow.frame = bounds
        snow.emitterPosition = CGPoint(x: bounds.midX, y: -12)
        snow.emitterSize = CGSize(width: bounds.width * 1.2, height: 1)
        buildLights()
    }
}

// MARK: - Surface (adapts to current style)

final class SurfaceView: UIView {
    enum Role { case user, ai, bar, pill }
    let initialRole: Role
    var roleOverride: Role?
    var role: Role { roleOverride ?? initialRole }
    var radius: CGFloat
    private let blur = UIVisualEffectView(effect: nil)
    private let fill = CAGradientLayer()
    private let rim = CAGradientLayer()
    private let rimMask = CAShapeLayer()

    init(role: Role, radius: CGFloat = 20) {
        self.initialRole = role; self.radius = radius
        super.init(frame: .zero)
        addSubview(blur); blur.isUserInteractionEnabled = false
        layer.insertSublayer(fill, at: 0)
        layer.addSublayer(rim)
        rimMask.fillColor = UIColor.clear.cgColor; rimMask.strokeColor = UIColor.white.cgColor; rimMask.lineWidth = 1.2
        rim.mask = rimMask
        NotificationCenter.default.addObserver(self, selector: #selector(apply), name: .styleChanged, object: nil)
        apply()
    }
    required init?(coder: NSCoder) { fatalError() }

    @objc func apply() {
        let t = Theme.shared
        layer.shadowOpacity = 0
        switch t.style {
        case .glass:
            blur.effect = UIBlurEffect(style: .dark)
            let tint = role == .user ? t.accent : UIColor.white
            fill.colors = [tint.withAlphaComponent(role == .user ? 0.45 : 0.10).cgColor,
                           tint.withAlphaComponent(role == .user ? 0.20 : 0.03).cgColor]
            rim.colors = [UIColor.white.withAlphaComponent(0.65).cgColor, UIColor.white.withAlphaComponent(0.04).cgColor,
                          UIColor.white.withAlphaComponent(0.25).cgColor]
            rim.isHidden = false
        case .newYear:
            blur.effect = UIBlurEffect(style: .dark)
            if role == .user {
                fill.colors = [UIColor(hex: 0xE5484D, a: 0.78).cgColor, UIColor(hex: 0xA6202A, a: 0.68).cgColor]
            } else {
                fill.colors = [UIColor(hex: 0x1F8A5B, a: 0.30).cgColor, UIColor(hex: 0x0E3B2C, a: 0.22).cgColor]
            }
            rim.colors = [UIColor(hex: 0xF4C95D, a: 0.9).cgColor, UIColor.white.withAlphaComponent(0.05).cgColor,
                          UIColor(hex: 0xF4C95D, a: 0.4).cgColor]
            rim.isHidden = false
        case .standard:
            blur.effect = nil
            let c = role == .user ? t.accent : (role == .pill ? UIColor(hex: 0x303036) : UIColor(hex: 0x1C1C20))
            fill.colors = [c.cgColor, c.cgColor]
            rim.isHidden = true
        case .skeuo:
            blur.effect = nil
            fill.colors = role == .user ? [UIColor(hex: 0x78A6F7).cgColor, UIColor(hex: 0x2C5FC4).cgColor]
                                        : [UIColor.white.cgColor, UIColor(hex: 0xD9DDE4).cgColor]
            rim.colors = [UIColor.white.withAlphaComponent(0.95).cgColor, UIColor.black.withAlphaComponent(0.25).cgColor]
            rim.isHidden = false
            layer.shadowColor = UIColor.black.cgColor; layer.shadowOpacity = 0.28
            layer.shadowOffset = CGSize(width: 0, height: 3); layer.shadowRadius = 5
        }
        fill.startPoint = CGPoint(x: 0.5, y: 0); fill.endPoint = CGPoint(x: 0.5, y: 1)
        rim.startPoint = CGPoint(x: 0, y: 0); rim.endPoint = CGPoint(x: 1, y: 1)
        if t.style == .skeuo { rim.startPoint = CGPoint(x: 0.5, y: 0); rim.endPoint = CGPoint(x: 0.5, y: 1) }
        layer.cornerRadius = radius
        layer.masksToBounds = false
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        blur.frame = bounds; blur.layer.cornerRadius = radius; blur.clipsToBounds = true
        fill.frame = bounds; fill.cornerRadius = radius
        rim.frame = bounds
        rimMask.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.6, dy: 0.6), cornerRadius: radius).cgPath
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: radius).cgPath
    }
}
