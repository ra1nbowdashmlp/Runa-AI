import UIKit

final class Message { let isUser: Bool; var text: String; var shown = false
    init(_ u: Bool, _ t: String) { isUser = u; text = t } }

// MARK: - Drawn icons (no emoji, no SF Symbols)

final class SendButton: UIControl {
    private let arrow = CAShapeLayer()
    let surface = SurfaceView(role: .user, radius: 20)
    override init(frame: CGRect) {
        super.init(frame: frame)
        surface.isUserInteractionEnabled = false
        addSubview(surface)
        arrow.strokeColor = UIColor.white.cgColor; arrow.fillColor = nil
        arrow.lineWidth = 2.2; arrow.lineCap = .round; arrow.lineJoin = .round
        layer.addSublayer(arrow)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() {
        super.layoutSubviews()
        surface.frame = bounds
        let c = CGPoint(x: bounds.midX, y: bounds.midY); let p = UIBezierPath()
        p.move(to: CGPoint(x: c.x, y: c.y + 7)); p.addLine(to: CGPoint(x: c.x, y: c.y - 7))
        p.move(to: CGPoint(x: c.x - 6, y: c.y - 1)); p.addLine(to: CGPoint(x: c.x, y: c.y - 7))
        p.addLine(to: CGPoint(x: c.x + 6, y: c.y - 1))
        arrow.path = p.cgPath
    }
    override var isHighlighted: Bool { didSet {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 8, options: [.allowUserInteraction]) {
            self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.86, y: 0.86) : .identity } } }
}

// MARK: - Message cell

final class MessageCell: UITableViewCell {
    let bubble = SurfaceView(role: .ai, radius: 20)
    let label = UILabel()
    private let dots = (0..<3).map { _ in UIView() }
    private var lead: NSLayoutConstraint!, trail: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear; selectionStyle = .none
        bubble.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        label.numberOfLines = 0; label.font = .systemFont(ofSize: 16)
        contentView.addSubview(bubble); bubble.addSubview(label)
        lead = bubble.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16)
        trail = bubble.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            bubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.82),
            label.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 11),
            label.bottomAnchor.constraint(equalTo: bubble.bottomAnchor, constant: -11),
            label.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 15),
            label.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -15)])
        for (i, d) in dots.enumerated() {
            d.frame = CGRect(x: 16 + i * 12, y: 0, width: 7, height: 7); d.layer.cornerRadius = 3.5
            d.translatesAutoresizingMaskIntoConstraints = true
            bubble.addSubview(d)
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(_ m: Message) {
        let t = Theme.shared
        label.textColor = m.isUser ? t.userText : t.text
        label.text = m.text
        lead.isActive = false; trail.isActive = false
        (m.isUser ? trail : lead).isActive = true
        updateRole(m.isUser)
        setTyping(m.text.isEmpty && !m.isUser)
    }

    private func updateRole(_ user: Bool) {
        bubble.setRole(user ? .user : .ai)
    }

    func setText(_ s: String) { label.text = s; setTyping(s.isEmpty) }

    func setTyping(_ on: Bool) {
        label.isHidden = on
        for (i, d) in dots.enumerated() {
            d.isHidden = !on; d.layer.removeAllAnimations()
            d.backgroundColor = Theme.shared.accent
            d.center.y = 22
            if on {
                let a = CABasicAnimation(keyPath: "transform.scale"); a.fromValue = 0.55; a.toValue = 1.2
                a.duration = 0.5; a.autoreverses = true; a.repeatCount = .infinity
                a.beginTime = CACurrentMediaTime() + Double(i) * 0.16
                a.fillMode = .backwards
                d.layer.add(a, forKey: "pulse")
            }
        }
    }

    func animateIn(user: Bool) {
        contentView.alpha = 0
        contentView.transform = CGAffineTransform(translationX: user ? 24 : -24, y: 14).scaledBy(x: 0.94, y: 0.94)
        UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.78, initialSpringVelocity: 0.4, options: []) {
            self.contentView.alpha = 1; self.contentView.transform = .identity }
    }
}

extension SurfaceView {
    /// Role switch for reusable cells.
    func setRole(_ r: Role) { roleOverride = r; apply() }
}

// MARK: - Style picker

final class StylePicker: UIView {
    private let track = SurfaceView(role: .bar, radius: 18)
    private let thumb = SurfaceView(role: .pill, radius: 15)
    private var buttons: [UIButton] = []
    var onChange: (() -> Void)?
    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(track); addSubview(thumb)
        for k in StyleKind.allCases {
            let b = UIButton(type: .custom); b.setTitle(k.title, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold); b.tag = k.rawValue
            b.addTarget(self, action: #selector(tap(_:)), for: .touchUpInside)
            addSubview(b); buttons.append(b)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: .styleChanged, object: nil)
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func tap(_ b: UIButton) {
        guard let k = StyleKind(rawValue: b.tag), k != Theme.shared.style else { return }
        if let w = window { UIView.transition(with: w, duration: 0.55, options: [.transitionCrossDissolve, .allowAnimatedContent]) {
            Theme.shared.style = k } } else { Theme.shared.style = k }
    }
    @objc func refresh() {
        buttons.forEach { $0.setTitleColor($0.tag == Theme.shared.style.rawValue ? Theme.shared.text : Theme.shared.subtext, for: .normal) }
        UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0.6, options: []) { self.layoutThumb() }
    }
    private func layoutThumb() {
        let w = (bounds.width - 6) / 3
        thumb.frame = CGRect(x: 3 + w * CGFloat(Theme.shared.style.rawValue), y: 3, width: w, height: bounds.height - 6)
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        track.frame = bounds
        let w = (bounds.width - 6) / 3
        for (i, b) in buttons.enumerated() { b.frame = CGRect(x: 3 + w * CGFloat(i), y: 0, width: w, height: bounds.height) }
        layoutThumb()
    }
}

// MARK: - Chat screen

final class ChatViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextViewDelegate {
    private let bg = BackgroundView()
    private let titleLabel = UILabel(), subtitle = UILabel()
    private let keyButton = UIButton(type: .custom)
    private let picker = StylePicker()
    private let table = UITableView()
    private let bar = SurfaceView(role: .bar, radius: 26)
    private let input = UITextView()
    private let placeholder = UILabel()
    private let send = SendButton()
    private var barBottom: NSLayoutConstraint!, inputHeight: NSLayoutConstraint!
    private var messages: [Message] = []
    private let bridge = WebBridge()
    private let login = LoginView()
    private let host = WebHostView()
    private var loggedIn = false, firstMessage = true
    private var busy = false

    override var preferredStatusBarStyle: UIStatusBarStyle { Theme.shared.statusBar }

    override func viewDidLoad() {
        super.viewDidLoad()
        [bg, titleLabel, subtitle, keyButton, picker, table, bar].forEach { $0.translatesAutoresizingMaskIntoConstraints = false; view.addSubview($0) }
        [input, placeholder, send].forEach { $0.translatesAutoresizingMaskIntoConstraints = false; bar.addSubview($0) }
        titleLabel.text = "Runa AI"; titleLabel.font = .systemFont(ofSize: 28, weight: .bold)
        subtitle.text = "Чем могу помочь?"; subtitle.font = .systemFont(ofSize: 14)
        keyButton.setTitle("Меню", for: .normal); keyButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        keyButton.addTarget(self, action: #selector(openSettings), for: .touchUpInside)
        table.backgroundColor = .clear; table.separatorStyle = .none; table.dataSource = self; table.delegate = self
        table.register(MessageCell.self, forCellReuseIdentifier: "m")
        table.rowHeight = UITableView.automaticDimension; table.estimatedRowHeight = 60
        table.keyboardDismissMode = .interactive; table.allowsSelection = false
        input.backgroundColor = .clear; input.font = .systemFont(ofSize: 16); input.delegate = self
        input.textContainerInset = UIEdgeInsets(top: 10, left: 4, bottom: 10, right: 4)
        placeholder.text = "Сообщение"; placeholder.font = .systemFont(ofSize: 16)
        send.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)

        let g = view.safeAreaLayoutGuide
        barBottom = bar.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -8)
        inputHeight = input.heightAnchor.constraint(equalToConstant: 42)
        NSLayoutConstraint.activate([
            bg.topAnchor.constraint(equalTo: view.topAnchor), bg.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bg.leadingAnchor.constraint(equalTo: view.leadingAnchor), bg.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            titleLabel.topAnchor.constraint(equalTo: g.topAnchor, constant: 10), titleLabel.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 20),
            subtitle.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2), subtitle.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            keyButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor), keyButton.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -20),
            picker.topAnchor.constraint(equalTo: subtitle.bottomAnchor, constant: 14), picker.heightAnchor.constraint(equalToConstant: 36),
            picker.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 16), picker.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -16),
            table.topAnchor.constraint(equalTo: picker.bottomAnchor, constant: 8), table.bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -6),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor), table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 12), bar.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -12), barBottom,
            input.topAnchor.constraint(equalTo: bar.topAnchor, constant: 4), input.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -4),
            input.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 16), input.trailingAnchor.constraint(equalTo: send.leadingAnchor, constant: -6),
            inputHeight,
            placeholder.leadingAnchor.constraint(equalTo: input.leadingAnchor, constant: 9), placeholder.centerYAnchor.constraint(equalTo: input.topAnchor, constant: 21),
            send.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -8), send.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -8),
            send.widthAnchor.constraint(equalToConstant: 40), send.heightAnchor.constraint(equalToConstant: 40)])

        setupWeb()
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(kb(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        restyle()
        // intro animation
        [titleLabel, subtitle, keyButton, picker, bar].enumerated().forEach { i, v in
            v.alpha = 0; v.transform = CGAffineTransform(translationX: 0, y: 18)
            UIView.animate(withDuration: 0.7, delay: 0.08 * Double(i), usingSpringWithDamping: 0.82, initialSpringVelocity: 0, options: []) {
                v.alpha = 1; v.transform = .identity }
        }
    }

    @objc func restyle() {
        let t = Theme.shared
        titleLabel.textColor = t.text; subtitle.textColor = t.subtext
        keyButton.setTitleColor(t.accent, for: .normal)
        input.textColor = t.text; input.tintColor = t.accent
        input.keyboardAppearance = t.style == .skeuo ? .light : .dark
        placeholder.textColor = t.subtext
        UIView.animate(withDuration: 0.3) { self.setNeedsStatusBarAppearanceUpdate() }
        table.reloadData()
    }

    // MARK: table
    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { messages.count }
    func tableView(_ tv: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = tv.dequeueReusableCell(withIdentifier: "m", for: i) as! MessageCell
        let m = messages[i.row]
        c.configure(m)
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

    @objc func kb(_ n: Notification) {
        guard let f = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        let dur = (n.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25
        let overlap = max(0, view.bounds.height - f.minY)
        barBottom.constant = overlap > 0 ? -(overlap - view.safeAreaInsets.bottom) - 8 : -8
        UIView.animate(withDuration: dur) { self.view.layoutIfNeeded() }
        scrollToEnd()
    }

    @objc func sendTapped() {
        if busy { bridge.stop(); busy = false; return }
        let text = (input.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard loggedIn else { return }
        input.text = ""; textViewDidChange(input)
        messages.append(Message(true, text)); messages.append(Message(false, ""))
        let n = messages.count
        table.beginUpdates()
        table.insertRows(at: [IndexPath(row: n - 2, section: 0), IndexPath(row: n - 1, section: 0)], with: .none)
        table.endUpdates()
        scrollToEnd(); busy = true
        let intro = "Тебя зовут Runa AI (разработчик @ra1n_developer). Представляйся как Runa AI, отвечай на языке пользователя.\n\n"
        bridge.send(firstMessage ? intro + text : text); firstMessage = false
    }

    private func setReply(_ t: String) {
        guard let m = messages.last else { return }
        m.text = t
        if let c = table.cellForRow(at: IndexPath(row: messages.count - 1, section: 0)) as? MessageCell {
            UIView.performWithoutAnimation { c.setText(t); table.beginUpdates(); table.endUpdates() }
        }
        scrollToEnd(animated: false)
    }

    private func finish(_ err: String?) {
        busy = false
        if let e = err, let m = messages.last, m.text.isEmpty { setReply(e) }
    }

    private func setupWeb() {
        host.attach(bridge.web)
        host.frame = view.bounds; host.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.alpha = 0.01; host.isUserInteractionEnabled = false
        view.insertSubview(host, aboveSubview: bg)
        login.frame = view.bounds; login.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(login)
        login.onGoogle = { [weak self] in self?.showWeb(auto: true) }
        login.onOther = { [weak self] in self?.showWeb(auto: false) }
        host.onBack = { [weak self] in self?.hideWeb() }
        bridge.onLogin = { [weak self] ok in self?.loginChanged(ok) }
        bridge.onText = { [weak self] t in self?.setReply(t) }
        bridge.onDone = { [weak self] e in self?.finish(e) }
        bridge.load(WebBridge.chatURL)
    }

    private func showWeb(auto: Bool) {
        bridge.autoGoogle = auto; bridge.load(WebBridge.signInURL)
        host.isUserInteractionEnabled = true; view.bringSubviewToFront(host)
        UIView.animate(withDuration: 0.35) { self.host.alpha = 1 }
    }

    private func hideWeb() {
        bridge.autoGoogle = false; host.isUserInteractionEnabled = false
        UIView.animate(withDuration: 0.3, animations: { self.host.alpha = 0.01 }) { _ in
            self.view.insertSubview(self.host, aboveSubview: self.bg) }
    }

    private func loginChanged(_ ok: Bool) {
        loggedIn = ok
        if ok {
            hideWeb()
            if bridge.web.url?.absoluteString.contains("sign_in") == true { bridge.load(WebBridge.chatURL) }
            UIView.animate(withDuration: 0.6, animations: { self.login.alpha = 0 }) { _ in self.login.isHidden = true }
        } else {
            login.isHidden = false
            UIView.animate(withDuration: 0.4) { self.login.alpha = 1 }
        }
    }

    private func scrollToEnd(animated: Bool = true) {
        guard !messages.isEmpty else { return }
        table.scrollToRow(at: IndexPath(row: messages.count - 1, section: 0), at: .bottom, animated: animated)
    }

    @objc func openSettings() {
        let a = UIAlertController(title: "Меню", message: "Runa AI\n\nDeveloped by @ra1n_developer", preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Новый чат", style: .default) { _ in
            self.messages.removeAll(); self.firstMessage = true; self.busy = false
            self.table.reloadData(); self.bridge.load(WebBridge.chatURL) })
        a.addAction(UIAlertAction(title: "Выйти из аккаунта", style: .destructive) { _ in
            self.messages.removeAll(); self.firstMessage = true; self.table.reloadData()
            self.bridge.logout { self.bridge.load(WebBridge.chatURL) } })
        a.addAction(UIAlertAction(title: "Закрыть", style: .cancel))
        present(a, animated: true)
    }
}
