import UIKit
import WebKit
import SafariServices

final class Message {
    let isUser: Bool; var text: String; var shown: Bool; let image: UIImage?; let thumb: Data?
    init(_ u: Bool, _ t: String, shown: Bool = false, image: UIImage? = nil, thumb: Data? = nil) {
        isUser = u; text = t; self.shown = shown; self.image = image; self.thumb = thumb }
}

extension SurfaceView {
    /// Role switch for reusable cells.
    func setRole(_ r: Role) { roleOverride = r; apply() }
}

// MARK: - Send / stop button (arrow morphs into a stop square while generating)

final class SendButton: UIControl {
    private let arrow = CAShapeLayer(), square = CAShapeLayer()
    private let surface = SurfaceView(role: .user, radius: 20)
    override init(frame: CGRect) {
        super.init(frame: frame)
        surface.isUserInteractionEnabled = false; addSubview(surface)
        arrow.strokeColor = UIColor.white.cgColor; arrow.fillColor = nil
        arrow.lineWidth = 2.2; arrow.lineCap = .round; arrow.lineJoin = .round
        square.fillColor = UIColor.white.cgColor; square.opacity = 0
        layer.addSublayer(arrow); layer.addSublayer(square)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() {
        super.layoutSubviews(); surface.frame = bounds
        let c = CGPoint(x: bounds.midX, y: bounds.midY); let p = UIBezierPath()
        p.move(to: CGPoint(x: c.x, y: c.y + 7)); p.addLine(to: CGPoint(x: c.x, y: c.y - 7))
        p.move(to: CGPoint(x: c.x - 6, y: c.y - 1)); p.addLine(to: CGPoint(x: c.x, y: c.y - 7))
        p.addLine(to: CGPoint(x: c.x + 6, y: c.y - 1))
        arrow.path = p.cgPath
        square.path = UIBezierPath(roundedRect: CGRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12), cornerRadius: 3).cgPath
    }
    func setBusy(_ b: Bool) {
        CATransaction.begin(); CATransaction.setAnimationDuration(0.25)
        arrow.opacity = b ? 0 : 1; square.opacity = b ? 1 : 0
        CATransaction.commit()
        transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 6, options: [.allowUserInteraction]) {
            self.transform = .identity }
    }
    override var isHighlighted: Bool { didSet {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 8, options: [.allowUserInteraction]) {
            self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.86, y: 0.86) : .identity } } }
}

// MARK: - Message cell

final class MessageCell: UITableViewCell {
    let bubble = SurfaceView(role: .ai, radius: 20)
    let label = UILabel()
    private let pic = UIImageView()
    private let shimmer = CAGradientLayer()
    private var thinking = false
    private var lead: NSLayoutConstraint!, trail: NSLayoutConstraint!
    private var picTop: NSLayoutConstraint!, picW: NSLayoutConstraint!, picH: NSLayoutConstraint!
    private var labelTop: NSLayoutConstraint!, labelBottom: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear; selectionStyle = .none
        [bubble, label, pic].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        label.numberOfLines = 0; label.font = .systemFont(ofSize: 16)
        pic.contentMode = .scaleAspectFill; pic.clipsToBounds = true; pic.layer.cornerRadius = 14
        contentView.addSubview(bubble); bubble.addSubview(pic); bubble.addSubview(label)
        lead = bubble.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16)
        trail = bubble.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)
        picTop = pic.topAnchor.constraint(equalTo: bubble.topAnchor)
        picW = pic.widthAnchor.constraint(equalToConstant: 0); picH = pic.heightAnchor.constraint(equalToConstant: 0)
        labelTop = label.topAnchor.constraint(equalTo: pic.bottomAnchor, constant: 11)
        labelBottom = label.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -11)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            bubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.82),
            pic.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 6),
            bubble.trailingAnchor.constraint(greaterThanOrEqualTo: pic.trailingAnchor, constant: 6),
            picTop, picW, picH, labelTop, labelBottom,
            label.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 15),
            label.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -15)])
        shimmer.startPoint = CGPoint(x: 0, y: 0.5); shimmer.endPoint = CGPoint(x: 1, y: 0.5)
        shimmer.colors = [UIColor.white.withAlphaComponent(0.3).cgColor, UIColor.white.cgColor, UIColor.white.withAlphaComponent(0.3).cgColor]
        shimmer.frame = CGRect(x: 0, y: 0, width: 140, height: 30)
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(_ m: Message, streaming: Bool) {
        bubble.setRole(m.isUser ? .user : .ai)
        lead.isActive = false; trail.isActive = false
        (m.isUser ? trail : lead).isActive = true
        let hasPic = m.image != nil, hasText = !m.text.isEmpty || !m.isUser
        pic.image = m.image; pic.isHidden = !hasPic
        if let im = m.image {
            picW.constant = 200
            picH.constant = min(max(200 * im.size.height / max(im.size.width, 1), 50), 260)
        } else { picW.constant = 0; picH.constant = 0 }
        picTop.constant = hasPic ? 6 : 0
        labelTop.constant = hasText ? (hasPic ? 8 : 11) : 0
        labelBottom.constant = hasText ? -11 : (hasPic ? -6 : 0)
        setText(m.text, streaming: streaming, user: m.isUser)
    }

    /// Empty assistant text = "thinking": shows a shimmering label. While streaming a caret trails the text.
    func setText(_ s: String, streaming: Bool, user: Bool = false) {
        let t = Theme.shared, think = s.isEmpty && !user
        label.text = think ? "Думаю…" : (streaming ? s + " ▍" : s)
        label.textColor = user ? t.userText : (think ? t.subtext : t.text)
        if think != thinking {
            thinking = think
            if think {
                label.layer.mask = shimmer
                let a = CABasicAnimation(keyPath: "locations")
                a.fromValue = [-0.6, -0.3, 0]; a.toValue = [1, 1.3, 1.6]
                a.duration = 1.4; a.repeatCount = .infinity
                shimmer.add(a, forKey: "s")
            } else { shimmer.removeAllAnimations(); label.layer.mask = nil }
        }
    }

    func animateIn(user: Bool) {
        contentView.alpha = 0
        contentView.transform = CGAffineTransform(translationX: user ? 24 : -24, y: 14).scaledBy(x: 0.94, y: 0.94)
        UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.78, initialSpringVelocity: 0.4, options: []) {
            self.contentView.alpha = 1; self.contentView.transform = .identity }
    }
}

// MARK: - Chat screen

final class ChatViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextViewDelegate, SFSafariViewControllerDelegate {
    private let bg = BackgroundView()
    private let titleLabel = UILabel()
    private let menuBtn = IconButton(.menu), setBtn = IconButton(.sliders)
    private let kbBtn = IconButton(.chevron, radius: 18)
    private let attachBtn = IconButton(.plus, radius: 20, flat: true)
    private let preview = PreviewChip()
    private var pending: Attachment?
    private var prevW: NSLayoutConstraint!, prevH: NSLayoutConstraint!
    private let table = UITableView(), empty = EmptyView()
    private let bar = SurfaceView(role: .bar, radius: 26)
    private let input = UITextView(), placeholder = UILabel(), send = SendButton()
    private let history = HistoryView(), settings = SettingsView()
    private let providerView = ProviderView(), logView = LogView()
    private let onboarding = OnboardingView()
    private let host = WebHostView(title: "Вход в DeepSeek"), popup = WebHostView(title: "Google")
    private let login = LoginView()
    private let bridge = WebBridge()
    private let apiClient = APIClient()
    private var barBottom: NSLayoutConstraint!, inputHeight: NSLayoutConstraint!
    private var messages: [Message] = []
    private var conv: Conversation?
    private var busy = false, loggedIn = false, firstMessage = true, introDone = false

    override var preferredStatusBarStyle: UIStatusBarStyle { Theme.shared.statusBar }

    override func viewDidLoad() {
        super.viewDidLoad()
        [bg, titleLabel, menuBtn, setBtn, table, empty, bar, kbBtn, preview].forEach { $0.translatesAutoresizingMaskIntoConstraints = false; view.addSubview($0) }
        [input, placeholder, send, attachBtn].forEach { $0.translatesAutoresizingMaskIntoConstraints = false; bar.addSubview($0) }
        titleLabel.text = "Runa AI"; titleLabel.font = .systemFont(ofSize: 20, weight: .bold)
        menuBtn.addTarget(self, action: #selector(openHistory), for: .touchUpInside)
        setBtn.addTarget(self, action: #selector(openSettings), for: .touchUpInside)
        kbBtn.addTarget(self, action: #selector(hideKeyboard), for: .touchUpInside)
        kbBtn.alpha = 0; kbBtn.isUserInteractionEnabled = false
        attachBtn.addTarget(self, action: #selector(attachTapped), for: .touchUpInside)
        preview.alpha = 0; preview.isUserInteractionEnabled = false
        preview.onRemove = { [weak self] in self?.setPending(nil) }
        table.backgroundColor = .clear; table.separatorStyle = .none; table.dataSource = self; table.delegate = self
        table.register(MessageCell.self, forCellReuseIdentifier: "m")
        table.rowHeight = UITableView.automaticDimension; table.estimatedRowHeight = 60
        table.keyboardDismissMode = .interactive; table.allowsSelection = false
        empty.onPick = { [weak self] p in self?.input.text = p; self?.sendTapped() }
        empty.onWarmModeChanged = { on in AppLog.shared.add("Режим", on ? "Тёплый режим включён" : "Тёплый режим выключен") }
        input.backgroundColor = .clear; input.font = .systemFont(ofSize: 16); input.delegate = self
        input.textContainerInset = UIEdgeInsets(top: 10, left: 4, bottom: 10, right: 4)
        placeholder.text = "Сообщение"; placeholder.font = .systemFont(ofSize: 16)
        send.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)

        let g = view.safeAreaLayoutGuide
        barBottom = bar.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -8)
        inputHeight = input.heightAnchor.constraint(equalToConstant: 42)
        prevW = preview.widthAnchor.constraint(equalToConstant: 72); prevH = preview.heightAnchor.constraint(equalToConstant: 72)
        NSLayoutConstraint.activate([
            bg.topAnchor.constraint(equalTo: view.topAnchor), bg.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bg.leadingAnchor.constraint(equalTo: view.leadingAnchor), bg.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            menuBtn.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 16), menuBtn.topAnchor.constraint(equalTo: g.topAnchor, constant: 8),
            menuBtn.widthAnchor.constraint(equalToConstant: 40), menuBtn.heightAnchor.constraint(equalToConstant: 40),
            setBtn.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -16), setBtn.topAnchor.constraint(equalTo: menuBtn.topAnchor),
            setBtn.widthAnchor.constraint(equalToConstant: 40), setBtn.heightAnchor.constraint(equalToConstant: 40),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor), titleLabel.centerYAnchor.constraint(equalTo: menuBtn.centerYAnchor),
            table.topAnchor.constraint(equalTo: menuBtn.bottomAnchor, constant: 8), table.bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -6),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor), table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            empty.topAnchor.constraint(equalTo: table.topAnchor), empty.bottomAnchor.constraint(equalTo: table.bottomAnchor),
            empty.leadingAnchor.constraint(equalTo: view.leadingAnchor), empty.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 12), bar.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -12), barBottom,
            input.topAnchor.constraint(equalTo: bar.topAnchor, constant: 4), input.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -4),
            input.leadingAnchor.constraint(equalTo: attachBtn.trailingAnchor), input.trailingAnchor.constraint(equalTo: send.leadingAnchor, constant: -6),
            inputHeight,
            placeholder.leadingAnchor.constraint(equalTo: input.leadingAnchor, constant: 9), placeholder.centerYAnchor.constraint(equalTo: input.topAnchor, constant: 21),
            send.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -8), send.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -8),
            send.widthAnchor.constraint(equalToConstant: 40), send.heightAnchor.constraint(equalToConstant: 40),
            kbBtn.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -16), kbBtn.bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -8),
            kbBtn.widthAnchor.constraint(equalToConstant: 36), kbBtn.heightAnchor.constraint(equalToConstant: 36),
            attachBtn.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 6), attachBtn.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -8),
            attachBtn.widthAnchor.constraint(equalToConstant: 40), attachBtn.heightAnchor.constraint(equalToConstant: 40),
            preview.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 4), preview.bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -8),
            prevW, prevH])

        // header and input start hidden; they animate in after sign-in
        [menuBtn, titleLabel, setBtn, bar].forEach { $0.alpha = 0 }

        host.frame = view.bounds; host.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.alpha = 0.01; host.isUserInteractionEnabled = false
        host.attach(bridge.web); view.insertSubview(host, aboveSubview: bg)
        [login, history, settings, popup, providerView, logView, onboarding].forEach { $0.frame = view.bounds; $0.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview($0) }
        history.isHidden = true; settings.isHidden = true; popup.isHidden = true; providerView.isHidden = true; logView.isHidden = true
        wire()
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(kb(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        restyle()
        if !ProviderStore.shared.onboarded {
            onboarding.playIn()
        } else {
            onboarding.isHidden = true
            startForCurrentProvider()
        }
    }

    private func startForCurrentProvider() {
        if ProviderStore.shared.kind == .customAPI {
            loggedIn = true; introAnimate()           // no sign-in needed for a direct API
        } else {
            bridge.load(WebBridge.chatURL)
        }
    }

    private func wire() {
        login.onGoogle = { [weak self] in self?.signInWithSafari() }
        login.onOther = { [weak self] in self?.showWeb(auto: false) }
        login.onAlreadySignedIn = { [weak self] in
            AppLog.shared.add("Вход", "Вручную подтверждён вход после Safari")
            self?.presentedSafari = nil
            self?.bridge.stopPollingForSignedIn()
            self?.dismiss(animated: true) { self?.bridge.load(WebBridge.chatURL) }
        }
        host.onBack = { [weak self] in self?.hideWeb() }
        popup.onBack = { [weak self] in self?.showPopup(nil) }
        bridge.onLogin = { [weak self] ok in self?.loginChanged(ok) }
        bridge.onText = { [weak self] t in self?.setReply(t) }
        bridge.onDone = { [weak self] e in self?.finish(e) }
        bridge.onPopup = { [weak self] p in self?.showPopup(p) }
        bridge.onPicked = { [weak self] name, _, size, thumb in
            self?.hideWeb(); self?.setPending(Attachment.make(name: name, size: size, thumb: thumb)) }
        bridge.onPickFailed = { [weak self] in self?.openSiteForAttach() }
        history.onSelect = { [weak self] c in self?.history.dismiss(); self?.open(c) }
        history.onNew = { [weak self] in self?.history.dismiss(); self?.newChat() }
        history.onDelete = { [weak self] id in if self?.conv?.id == id { self?.newChat() } }
        settings.onClear = { [weak self] in self?.confirmClear() }
        settings.onLogout = { [weak self] in self?.logout() }
        settings.onProvider = { [weak self] in self?.settings.dismiss(); self?.providerView.present() }
        settings.onLog = { [weak self] in self?.settings.dismiss(); self?.logView.present() }
        providerView.onClose = { [weak self] in
            self?.providerView.dismiss()
            if ProviderStore.shared.kind == .customAPI { self?.loggedIn = true; self?.introAnimate() }
        }
        logView.onClose = { [weak self] in self?.logView.dismiss() }
        onboarding.onDone = { [weak self] in
            UIView.animate(withDuration: 0.4, animations: { self?.onboarding.alpha = 0 }) { _ in
                self?.onboarding.isHidden = true; self?.startForCurrentProvider() }
        }
        apiClient.onDelta = { [weak self] t in self?.appendDelta(t) }
        apiClient.onDone = { [weak self] e in self?.finish(e) }
    }

    private var streamBuffer = ""
    private func appendDelta(_ s: String) { streamBuffer += s; setReply(streamBuffer) }

    @objc func restyle() {
        let t = Theme.shared
        titleLabel.textColor = t.text
        input.textColor = t.text; input.tintColor = t.accent
        input.keyboardAppearance = t.style == .skeuo ? .light : .dark
        placeholder.textColor = t.subtext
        UIView.animate(withDuration: 0.3) { self.setNeedsStatusBarAppearanceUpdate() }
        table.reloadData()
    }

    // MARK: web / sign-in
    /// Google blocks sign-in inside WKWebView on iOS 12 (it gets stuck after the email step).
    /// SFSafariViewController is the real Safari engine, so Google lets it through, and because
    /// both share the system's WKWebsiteDataStore, the resulting session cookie is already visible
    /// to the app's WKWebView the moment Safari closes: no cookie copying needed.
    private weak var presentedSafari: SFSafariViewController?

    private func signInWithSafari() {
        AppLog.shared.add("Вход", "Открываю Safari для входа через Google")
        guard let url = URL(string: WebBridge.signInURL) else { return }
        let sf = SFSafariViewController(url: url)
        sf.delegate = self
        sf.modalPresentationStyle = .pageSheet
        presentedSafari = sf
        present(sf, animated: true) { [weak self] in self?.showOpenRunaBanner(on: sf) }
        // Detect a successful sign-in automatically: no need to wait for the person to tap "Done".
        // This reloads chat.deepseek.com in the app's own WKWebView every couple of seconds and
        // asks the page itself whether it is signed in — logged step by step for troubleshooting.
        bridge.pollForSignedIn(tick: { status in AppLog.shared.add("Вход", "Проверка сессии: \(status)") }) { [weak self] in
            guard let self = self else { return }
            AppLog.shared.add("Вход", "Сайт подтвердил вход, закрываю Safari")
            DispatchQueue.main.async {
                if self.presentedSafari != nil {
                    self.dismiss(animated: true) { self.finishSafariSignIn(confirmed: true) }
                } else {
                    self.finishSafariSignIn(confirmed: true)     // already dismissed by the person
                }
            }
        }
    }

    /// chat.deepseek.com has no Smart App Banner or Universal Link pointing at this app, so Safari
    /// itself never offers an "Open Runa AI" prompt — that only works when the website's own team
    /// adds it. This floating button is the in-app equivalent: a clear, explicit way back, instead
    /// of relying only on the silent background poll.
    private func showOpenRunaBanner(on sf: SFSafariViewController) {
        let btn = PrimaryButton(title: "Открыть Runa AI")
        btn.alpha = 0
        btn.addTarget(self, action: #selector(openRunaBannerTapped), for: .touchUpInside)
        btn.translatesAutoresizingMaskIntoConstraints = false
        sf.view.addSubview(btn)
        NSLayoutConstraint.activate([
            btn.leadingAnchor.constraint(equalTo: sf.view.leadingAnchor, constant: 24),
            btn.trailingAnchor.constraint(equalTo: sf.view.trailingAnchor, constant: -24),
            btn.bottomAnchor.constraint(equalTo: sf.view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            btn.heightAnchor.constraint(equalToConstant: 52)
        ])
        openRunaBannerButton = btn
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            UIView.animate(withDuration: 0.4) { btn.alpha = 1 }
        }
    }
    private weak var openRunaBannerButton: PrimaryButton?

    @objc private func openRunaBannerTapped() {
        AppLog.shared.add("Вход", "Нажата кнопка «Открыть Runa AI»")
        presentedSafari = nil
        bridge.stopPollingForSignedIn()
        dismiss(animated: true) {
            // The person says they're signed in, but give the page a moment to load, then actually
            // check it with the same JS test the rest of the app uses, instead of just trusting the tap.
            self.bridge.pollForSignedIn(timeout: 12, tick: { [weak self] status in
                AppLog.shared.add("Вход", "Проверка после кнопки: \(status)")
                if status == "время ожидания истекло" {
                    self?.loginChanged(false)   // show the login screen again rather than leave it blank
                }
            }) { [weak self] in self?.finishSafariSignIn(confirmed: true) }
        }
    }

    /// `confirmed` is true only when pollForSignedIn's own JS check already saw `runa.loggedIn() == true`
    /// on the page — in that case there's no need to wait for the slow background check() loop,
    /// which runs every 1.5s and skips a turn while the page is still loading or busy.
    private func finishSafariSignIn(confirmed: Bool = false) {
        presentedSafari = nil
        bridge.stopPollingForSignedIn()
        bridge.load(WebBridge.chatURL)
        if confirmed { loginChanged(true) }
    }

    func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
        // The person tapped "Done" themselves, possibly before the poll noticed.
        AppLog.shared.add("Вход", "Safari закрыт вручную, проверяю сессию")
        presentedSafari = nil
        bridge.stopPollingForSignedIn()
        bridge.load(WebBridge.chatURL)
    }

    private func showWeb(auto: Bool) {
        host.setTitle("Вход в DeepSeek"); bridge.autoGoogle = auto
        if bridge.currentURL?.contains("sign_in") == true {      // never reload a sign-in that is already in progress
            if auto { bridge.web.evaluateJavaScript("runa.clickGoogle()", completionHandler: nil) }
        } else { bridge.load(WebBridge.signInURL) }
        host.isUserInteractionEnabled = true; view.bringSubviewToFront(host); view.bringSubviewToFront(popup)
        UIView.animate(withDuration: 0.35) { self.host.alpha = 1 }
    }

    private func hideWeb() {
        bridge.autoGoogle = false; host.isUserInteractionEnabled = false
        UIView.animate(withDuration: 0.3, animations: { self.host.alpha = 0.01 }) { _ in
            self.view.insertSubview(self.host, aboveSubview: self.bg) }
    }

    private func showPopup(_ p: WKWebView?) {
        if let p = p {
            popup.attach(p); popup.isHidden = false; popup.alpha = 0
            view.bringSubviewToFront(popup)
            UIView.animate(withDuration: 0.3) { self.popup.alpha = 1 }
        } else {
            UIView.animate(withDuration: 0.25, animations: { self.popup.alpha = 0 }) { _ in
                self.popup.detach(); self.popup.isHidden = true }
        }
    }

    private func loginChanged(_ ok: Bool) {
        AppLog.shared.add("Вход", ok ? "Сессия подтверждена" : "Не авторизован")
        loggedIn = ok
        if ok {
            hideWeb(); showPopup(nil)
            if bridge.currentURL?.contains("sign_in") == true { bridge.load(WebBridge.chatURL) }
            UIView.animate(withDuration: 0.6, animations: { self.login.alpha = 0 }) { _ in self.login.isHidden = true }
            introAnimate()
        } else {
            login.isHidden = false
            UIView.animate(withDuration: 0.4) { self.login.alpha = 1 }
        }
    }

    private func introAnimate() {
        guard !introDone else { return }; introDone = true
        [menuBtn, titleLabel, setBtn, bar].enumerated().forEach { i, v in
            v.transform = CGAffineTransform(translationX: 0, y: 18)
            UIView.animate(withDuration: 0.7, delay: 0.25 + 0.08 * Double(i), usingSpringWithDamping: 0.82, initialSpringVelocity: 0, options: []) {
                v.alpha = 1; v.transform = .identity }
        }
        updateEmpty(); empty.playIn()
    }

    // MARK: conversations
    @objc func openHistory() {
        view.endEditing(true); history.currentID = conv?.id; history.present()
    }

    @objc func openSettings() { view.endEditing(true); settings.present() }

    private func resetChat() {
        if busy { bridge.stop(); setBusy(false) }
        messages = []; table.reloadData()
    }

    private func newChat() {
        resetChat(); conv = nil; firstMessage = true; empty.reset()
        bridge.load(WebBridge.chatURL); updateEmpty(); empty.playIn()
    }

    private func open(_ c: Conversation) {
        resetChat(); conv = c; empty.reset()
        messages = c.messages.map { Message($0.isUser, $0.text, shown: true, image: $0.thumb.flatMap { UIImage(data: $0) }, thumb: $0.thumb) }
        firstMessage = (c.url == nil)
        table.reloadData(); updateEmpty(); scrollToEnd(animated: false)
        bridge.load(c.url ?? WebBridge.chatURL)
    }

    private func persist() {
        guard var c = conv else { return }
        c.messages = messages.filter { !($0.text.isEmpty && !$0.isUser) }.map { StoredMessage(isUser: $0.isUser, text: $0.text, thumb: $0.thumb) }
        c.updated = Date()
        if let u = bridge.currentURL, !u.contains("sign_in"), u != WebBridge.chatURL, u != "https://chat.deepseek.com" { c.url = u }
        c.warmMode = empty.warmMode || c.warmMode
        conv = c; ConversationStore.shared.save(c)
    }

    private func updateEmpty() {
        let show = messages.isEmpty
        if show { empty.isHidden = false }
        UIView.animate(withDuration: 0.3, animations: { self.empty.alpha = show ? 1 : 0 }) { _ in
            if !show { self.empty.isHidden = true } }
    }

    private func confirmClear() {
        settings.dismiss()
        let a = UIAlertController(title: "Очистить историю?", message: "Все локальные переписки будут удалены.", preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        a.addAction(UIAlertAction(title: "Очистить", style: .destructive) { _ in ConversationStore.shared.clear(); self.newChat() })
        present(a, animated: true)
    }

    private func logout() {
        settings.dismiss(); resetChat(); conv = nil; firstMessage = true; updateEmpty()
        bridge.logout { self.bridge.load(WebBridge.chatURL); self.loginChanged(false) }
    }

    // MARK: table
    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { messages.count }
    func tableView(_ tv: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = tv.dequeueReusableCell(withIdentifier: "m", for: i) as! MessageCell
        let m = messages[i.row]
        c.configure(m, streaming: busy && i.row == messages.count - 1)
        if !m.shown { m.shown = true; c.animateIn(user: m.isUser) } else { c.contentView.alpha = 1; c.contentView.transform = .identity }
        return c
    }

    // MARK: input
    func textViewDidChange(_ tv: UITextView) {
        placeholder.isHidden = !tv.text.isEmpty
        let h = min(max(42, tv.sizeThatFits(CGSize(width: tv.bounds.width, height: .infinity)).height), 130)
        if h != inputHeight.constant {
            inputHeight.constant = h
            UIView.animate(withDuration: 0.25) { self.view.layoutIfNeeded() }
        }
    }

    @objc func hideKeyboard() { input.resignFirstResponder() }

    // MARK: photos
    @objc func attachTapped() {
        view.endEditing(true)
        let a = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        a.addAction(UIAlertAction(title: "Фото или файл", style: .default) { _ in self.bridge.pickFile() })
        a.addAction(UIAlertAction(title: "Прикрепить на странице сайта", style: .default) { _ in self.openSiteForAttach() })
        if pending != nil { a.addAction(UIAlertAction(title: "Убрать вложение", style: .destructive) { _ in self.removePending() }) }
        a.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        a.popoverPresentationController?.sourceView = attachBtn
        a.popoverPresentationController?.sourceRect = attachBtn.bounds
        present(a, animated: true)
    }

    /// Fallback: show the site itself, so its own attach button can be used.
    private func openSiteForAttach() {
        host.setTitle("Нажмите скрепку на сайте"); bridge.autoGoogle = false
        host.isUserInteractionEnabled = true; view.bringSubviewToFront(host); view.bringSubviewToFront(popup)
        UIView.animate(withDuration: 0.35) { self.host.alpha = 1 }
    }

    private func removePending() { setPending(nil); bridge.reload() }     // reload drops the file the site already holds

    private func setPending(_ p: Attachment?) {
        pending = p; preview.set(p?.preview)
        let show = p != nil
        if show { prevW.constant = p!.isFile ? 190 : 72; prevH.constant = p!.isFile ? 55 : 72; view.layoutIfNeeded() }
        preview.isUserInteractionEnabled = show
        if show { preview.transform = CGAffineTransform(scaleX: 0.6, y: 0.6) }
        UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5, options: []) {
            self.preview.alpha = show ? 1 : 0
            self.preview.transform = show ? .identity : CGAffineTransform(scaleX: 0.6, y: 0.6)
        }
    }

    @objc func kb(_ n: Notification) {
        guard let f = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        let dur = (n.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25
        let overlap = max(0, view.bounds.height - f.minY), shown = overlap > 0
        barBottom.constant = shown ? -(overlap - view.safeAreaInsets.bottom) - 8 : -8
        kbBtn.isUserInteractionEnabled = shown
        UIView.animate(withDuration: dur) {
            self.view.layoutIfNeeded()
            self.kbBtn.alpha = shown ? 1 : 0
            self.kbBtn.transform = shown ? .identity : CGAffineTransform(translationX: 0, y: 14).scaledBy(x: 0.7, y: 0.7)
        }
        scrollToEnd()
    }

    private func setBusy(_ b: Bool) { busy = b; send.setBusy(b) }

    @objc func sendTapped() {
        if busy { bridge.stop(); finish(nil); return }
        let text = (input.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let img = pending
        let usingAPI = ProviderStore.shared.kind == .customAPI
        guard !text.isEmpty || img != nil, (usingAPI ? ProviderStore.shared.activeProvider != nil : loggedIn) else {
            if usingAPI && ProviderStore.shared.activeProvider == nil { openSettings() }
            return
        }
        if usingAPI, img != nil {
            let a = UIAlertController(title: "Недоступно для своего API", message: "Фото и файлы пока отправляются только в режиме DeepSeek.", preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Ок", style: .default)); present(a, animated: true); return
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        input.text = ""; textViewDidChange(input); setPending(nil)
        if conv == nil { conv = Conversation(id: UUID().uuidString, title: text.isEmpty ? (img?.isFile == true ? (img?.name ?? "Файл") : "Фото") : String(text.prefix(42)), url: nil, updated: Date(), messages: [], warmMode: empty.warmMode) }
        let wasEmpty = messages.isEmpty
        messages.append(Message(true, text, image: img?.preview, thumb: img?.previewData)); messages.append(Message(false, ""))
        let n = messages.count
        if wasEmpty { updateEmpty() }
        table.beginUpdates()
        table.insertRows(at: [IndexPath(row: n - 2, section: 0), IndexPath(row: n - 1, section: 0)], with: .none)
        table.endUpdates()
        scrollToEnd(); setBusy(true); persist(); streamBuffer = ""
        let warm = conv?.warmMode ?? empty.warmMode
        let intro = "Тебя зовут Runa AI (разработчик @ra1n_developer). Представляйся как Runa AI, отвечай на языке пользователя."
            + (warm ? " Общайся в тёплой, дружелюбной и заботливой манере, как близкий друг, который искренне рад собеседнику. Интересуйся, как у человека дела и как прошёл день, подбадривай, хвали за успехи, поддерживай в трудные моменты, шути и будь живой в общении. Если видишь, что человеку грустно, одиноко или тяжело, не проходи мимо — мягко прояви участие и предложи поддержку. Это именно дружеская теплота и эмоциональная поддержка, а не романтика: не флиртуй, не веди себя как романтический партнёр, не используй романтические или сексуальные темы, признания в любви, ревность или двусмысленные намёки." : "")
        let prompt = text.isEmpty ? (img?.isFile == true ? "Проанализируй приложенный файл" : "Опиши содержимое изображения") : text
        if usingAPI, let provider = ProviderStore.shared.activeProvider {
            var history: [[String: String]] = [["role": "system", "content": intro]]
            for m in messages.dropLast(2) where !(m.text.isEmpty && !m.isUser) {
                history.append(["role": m.isUser ? "user" : "assistant", "content": m.text])
            }
            history.append(["role": "user", "content": prompt])
            apiClient.send(provider, messages: history)
        } else {
            bridge.send(firstMessage ? intro + "\n\n" + prompt : prompt, uploadWait: img?.uploadWaitMs ?? 0); firstMessage = false
        }
    }

    private func setReply(_ t: String) {
        guard let m = messages.last, !m.isUser else { return }
        m.text = t
        if let c = table.cellForRow(at: IndexPath(row: messages.count - 1, section: 0)) as? MessageCell {
            UIView.performWithoutAnimation { c.setText(t, streaming: true); table.beginUpdates(); table.endUpdates() }
        }
        scrollToEnd(animated: false)
    }

    private func finish(_ err: String?) {
        setBusy(false)
        if let e = err, let m = messages.last, m.text.isEmpty { m.text = e }
        if let m = messages.last, let c = table.cellForRow(at: IndexPath(row: messages.count - 1, section: 0)) as? MessageCell {
            UIView.performWithoutAnimation { c.setText(m.text, streaming: false); table.beginUpdates(); table.endUpdates() }
        }
        persist()
    }

    private func scrollToEnd(animated: Bool = true) {
        guard !messages.isEmpty else { return }
        table.scrollToRow(at: IndexPath(row: messages.count - 1, section: 0), at: .bottom, animated: animated)
    }
}
