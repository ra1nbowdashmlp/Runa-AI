import UIKit
import WebKit

final class PrimaryButton: UIControl {
    private let surface = SurfaceView(role: .user, radius: 26)
    private let label = UILabel()
    init(title: String) {
        super.init(frame: .zero)
        surface.isUserInteractionEnabled = false; addSubview(surface)
        label.text = title; label.textColor = .white; label.textAlignment = .center
        label.font = .systemFont(ofSize: 17, weight: .semibold); addSubview(label)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); surface.frame = bounds; label.frame = bounds }
    override var isHighlighted: Bool { didSet {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.55, initialSpringVelocity: 8, options: [.allowUserInteraction]) {
            self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity } } }
}

final class LoginView: UIView {
    var onGoogle: (() -> Void)?, onOther: (() -> Void)?, onAlreadySignedIn: (() -> Void)?
    private let bg = BackgroundView()
    private let logo = UIImageView()
    private let glow = CALayer()
    private let title = UILabel(), sub = UILabel(), foot = UILabel()
    private let google = PrimaryButton(title: "Войти через Google (Safari)")
    private let other = UIButton(type: .custom)
    private let already = UIButton(type: .custom)

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(bg)
        logo.image = UIImage(named: "Logo"); logo.contentMode = .scaleAspectFill
        logo.layer.cornerRadius = 30; logo.clipsToBounds = true
        glow.shadowColor = UIColor(hex: 0x7A6BFF).cgColor; glow.shadowOpacity = 0.7
        glow.shadowRadius = 30; glow.shadowOffset = .zero
        glow.backgroundColor = UIColor(hex: 0x0A0F2D).cgColor; glow.cornerRadius = 30
        layer.addSublayer(glow); addSubview(logo)
        let float = CABasicAnimation(keyPath: "transform.translation.y"); float.fromValue = -6; float.toValue = 6
        float.duration = 2.6; float.autoreverses = true; float.repeatCount = .infinity
        float.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        logo.layer.add(float, forKey: "f"); glow.add(float, forKey: "f")
        let breathe = CABasicAnimation(keyPath: "shadowRadius"); breathe.fromValue = 18; breathe.toValue = 42
        breathe.duration = 2.2; breathe.autoreverses = true; breathe.repeatCount = .infinity; glow.add(breathe, forKey: "b")
        title.text = "Runa AI"; title.font = .systemFont(ofSize: 38, weight: .bold)
        sub.text = "Войдите, чтобы продолжить"; sub.font = .systemFont(ofSize: 15)
        foot.text = "Developed by @ra1n_developer"; foot.font = .systemFont(ofSize: 12)
        other.setTitle("Войти по почте/телефону в приложении", for: .normal); other.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        already.setTitle("Я уже вошёл в Safari — продолжить", for: .normal); already.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        [title, sub, foot].forEach { $0.textAlignment = .center }
        [title, sub, google, other, already, foot].forEach { addSubview($0) }
        google.addTarget(self, action: #selector(g), for: .touchUpInside)
        other.addTarget(self, action: #selector(o), for: .touchUpInside)
        already.addTarget(self, action: #selector(a), for: .touchUpInside)
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func g() { onGoogle?() }
    @objc func o() { onOther?() }
    @objc func a() { onAlreadySignedIn?() }
    @objc func restyle() {
        let t = Theme.shared
        title.textColor = t.text; sub.textColor = t.subtext; foot.textColor = t.subtext
        other.setTitleColor(t.accent, for: .normal); already.setTitleColor(t.subtext, for: .normal)
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        bg.frame = bounds
        let w = bounds.width, cy = bounds.height * 0.38
        let r = CGRect(x: (w - 120) / 2, y: cy - 100, width: 120, height: 120)
        logo.frame = r; glow.frame = r
        title.frame = CGRect(x: 0, y: cy + 50, width: w, height: 46)
        sub.frame = CGRect(x: 0, y: cy + 98, width: w, height: 22)
        google.frame = CGRect(x: 32, y: cy + 150, width: w - 64, height: 52)
        other.frame = CGRect(x: 32, y: cy + 212, width: w - 64, height: 36)
        already.frame = CGRect(x: 32, y: cy + 250, width: w - 64, height: 32)
        foot.frame = CGRect(x: 0, y: bounds.height - safeAreaInsets.bottom - 34, width: w, height: 18)
    }
}

final class WebHostView: UIView {
    var onBack: (() -> Void)?
    private let bar = UIView(), back = UIButton(type: .custom), titleL = UILabel()
    private weak var web: WKWebView?
    init(title: String) {
        super.init(frame: .zero)
        backgroundColor = UIColor(hex: 0x0E0E10)
        addSubview(bar); bar.addSubview(back); bar.addSubview(titleL)
        titleL.text = title; titleL.textColor = .white; titleL.font = .systemFont(ofSize: 16, weight: .semibold); titleL.textAlignment = .center
        back.setTitle("Закрыть", for: .normal); back.setTitleColor(UIColor(hex: 0x7AA2FF), for: .normal)
        back.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium); back.contentHorizontalAlignment = .left
        back.addTarget(self, action: #selector(tap), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func tap() { onBack?() }
    func attach(_ w: WKWebView) { web?.removeFromSuperview(); web = w; insertSubview(w, at: 0); setNeedsLayout() }
    func setTitle(_ s: String) { titleL.text = s }
    func detach() { web?.removeFromSuperview(); web = nil }
    override func layoutSubviews() {
        super.layoutSubviews()
        let top = safeAreaInsets.top
        bar.frame = CGRect(x: 0, y: 0, width: bounds.width, height: top + 44)
        back.frame = CGRect(x: 16, y: top, width: 90, height: 44)
        titleL.frame = CGRect(x: 100, y: top, width: bounds.width - 200, height: 44)
        web?.frame = CGRect(x: 0, y: top + 44, width: bounds.width, height: bounds.height - top - 44)
    }
}
