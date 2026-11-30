import UIKit

enum StyleKind: Int, CaseIterable {
    case glass, standard, skeuo
    var title: String { ["Glass", "Default", "Skeuo"][rawValue] }
}

extension UIColor {
    convenience init(hex: UInt32, a: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: a)
    }
}

extension Notification.Name { static let styleChanged = Notification.Name("styleChanged") }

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
    var accent: UIColor { [UIColor(hex: 0x7AA2FF), UIColor(hex: 0x4D6BFE), UIColor(hex: 0x2F66D0)][style.rawValue] }
    var userText: UIColor { style == .standard ? .white : (style == .skeuo ? .white : .white) }
    var statusBar: UIStatusBarStyle { style == .skeuo ? .default : .lightContent }
}

// MARK: - Animated background

final class BackgroundView: UIView {
    private let base = CAGradientLayer()
    private var blobs: [CAGradientLayer] = []
    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.addSublayer(base)
        for c in [0x4D6BFE, 0x9B5CFF, 0x22D3EE] as [UInt32] {
            let b = CAGradientLayer()
            b.type = .radial
            b.startPoint = CGPoint(x: 0.5, y: 0.5); b.endPoint = CGPoint(x: 1, y: 1)
            b.colors = [UIColor(hex: c, a: 0.55).cgColor, UIColor(hex: c, a: 0).cgColor]
            layer.addSublayer(b); blobs.append(b)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(apply), name: .styleChanged, object: nil)
        apply()
    }
    required init?(coder: NSCoder) { fatalError() }

    @objc func apply() {
        switch Theme.shared.style {
        case .glass: base.colors = [UIColor(hex: 0x080B18).cgColor, UIColor(hex: 0x16103A).cgColor]
        case .standard: base.colors = [UIColor(hex: 0x0E0E10).cgColor, UIColor(hex: 0x0E0E10).cgColor]
        case .skeuo: base.colors = [UIColor(hex: 0xE4E7EC).cgColor, UIColor(hex: 0xB9BFC9).cgColor]
        }
        UIView.animate(withDuration: 0.5) { self.blobs.forEach { $0.opacity = Theme.shared.style == .glass ? 1 : 0 } }
    }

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
