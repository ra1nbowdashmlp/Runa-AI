import UIKit

// MARK: - Small controls (everything is drawn in code: no emoji, no SF Symbols)

final class IconButton: UIControl {
    enum Kind { case menu, sliders, chevron, plus }
    private let kind: Kind
    private let surface: SurfaceView
    private let icon = CAShapeLayer()
    init(_ kind: Kind, radius: CGFloat = 20, flat: Bool = false) {
        self.kind = kind
        surface = SurfaceView(role: .pill, radius: radius)
        super.init(frame: .zero)
        surface.isUserInteractionEnabled = false; addSubview(surface)
        surface.isHidden = flat
        icon.fillColor = nil; icon.lineWidth = 2; icon.lineCap = .round; icon.lineJoin = .round
        layer.addSublayer(icon)
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { icon.strokeColor = Theme.shared.text.cgColor }
    override func layoutSubviews() {
        super.layoutSubviews(); surface.frame = bounds
        let c = CGPoint(x: bounds.midX, y: bounds.midY); let p = UIBezierPath()
        func line(_ a: CGPoint, _ b: CGPoint) { p.move(to: a); p.addLine(to: b) }
        switch kind {
        case .menu:
            line(CGPoint(x: c.x - 8, y: c.y - 4), CGPoint(x: c.x + 8, y: c.y - 4))
            line(CGPoint(x: c.x - 8, y: c.y + 4), CGPoint(x: c.x + 2, y: c.y + 4))
        case .sliders:
            line(CGPoint(x: c.x - 8, y: c.y - 4), CGPoint(x: c.x + 8, y: c.y - 4))
            line(CGPoint(x: c.x - 8, y: c.y + 4), CGPoint(x: c.x + 8, y: c.y + 4))
            p.move(to: CGPoint(x: c.x + 5.5, y: c.y - 4))
            p.addArc(withCenter: CGPoint(x: c.x + 3, y: c.y - 4), radius: 2.5, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            p.move(to: CGPoint(x: c.x - 0.5, y: c.y + 4))
            p.addArc(withCenter: CGPoint(x: c.x - 3, y: c.y + 4), radius: 2.5, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        case .plus:
            line(CGPoint(x: c.x - 8, y: c.y), CGPoint(x: c.x + 8, y: c.y))
            line(CGPoint(x: c.x, y: c.y - 8), CGPoint(x: c.x, y: c.y + 8))
        case .chevron:
            p.move(to: CGPoint(x: c.x - 7, y: c.y - 3)); p.addLine(to: CGPoint(x: c.x, y: c.y + 4)); p.addLine(to: CGPoint(x: c.x + 7, y: c.y - 3))
        }
        icon.path = p.cgPath
    }
    override var isHighlighted: Bool { didSet {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.55, initialSpringVelocity: 8, options: [.allowUserInteraction]) {
            self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.88, y: 0.88) : .identity } } }
}

final class RowButton: UIControl {
    private let surface = SurfaceView(role: .pill, radius: 16)
    private let label = UILabel()
    private let destructive: Bool
    init(_ title: String, destructive: Bool = false) {
        self.destructive = destructive
        super.init(frame: .zero)
        surface.isUserInteractionEnabled = false; addSubview(surface)
        label.text = title; label.font = .systemFont(ofSize: 16, weight: .medium); addSubview(label)
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { label.textColor = destructive ? UIColor(hex: 0xFF5C6C) : Theme.shared.text }
    override func layoutSubviews() { super.layoutSubviews(); surface.frame = bounds; label.frame = bounds.insetBy(dx: 18, dy: 0) }
    override var isHighlighted: Bool { didSet {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 6, options: [.allowUserInteraction]) {
            self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.97, y: 0.97) : .identity } } }
}

final class ChipButton: UIControl {
    private let surface = SurfaceView(role: .ai, radius: 18)
    private let label = UILabel()
    init(_ title: String) {
        super.init(frame: .zero)
        surface.isUserInteractionEnabled = false; addSubview(surface)
        label.text = title; label.font = .systemFont(ofSize: 15, weight: .medium); label.textAlignment = .center; addSubview(label)
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { label.textColor = Theme.shared.text }
    override func layoutSubviews() { super.layoutSubviews(); surface.frame = bounds; label.frame = bounds.insetBy(dx: 14, dy: 0) }
    override var isHighlighted: Bool { didSet {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 6, options: [.allowUserInteraction]) {
            self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.97, y: 0.97) : .identity } } }
}

// MARK: - Style picker (lives in Settings)

final class StylePicker: UIView {
    private let track = SurfaceView(role: .bar, radius: 18)
    private let thumb = SurfaceView(role: .pill, radius: 15)
    private var buttons: [UIButton] = []
    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(track); addSubview(thumb)
        for k in StyleKind.allCases {
            let b = UIButton(type: .custom); b.setTitle(k.title, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold); b.tag = k.rawValue
            b.addTarget(self, action: #selector(tap(_:)), for: .touchUpInside)
            addSubview(b); buttons.append(b)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: .styleChanged, object: nil)
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func tap(_ b: UIButton) {
        guard let k = StyleKind(rawValue: b.tag), k != Theme.shared.style else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if let w = window {
            UIView.transition(with: w, duration: 0.55, options: [.transitionCrossDissolve, .allowAnimatedContent]) { Theme.shared.style = k }
        } else { Theme.shared.style = k }
    }
    @objc func refresh() {
        buttons.forEach { $0.setTitleColor($0.tag == Theme.shared.style.rawValue ? Theme.shared.text : Theme.shared.subtext, for: .normal) }
        UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0.6, options: []) { self.layoutThumb() }
    }
    private func layoutThumb() {
        let w = (bounds.width - 6) / CGFloat(StyleKind.allCases.count)
        thumb.frame = CGRect(x: 3 + w * CGFloat(Theme.shared.style.rawValue), y: 3, width: w, height: bounds.height - 6)
    }
    override func layoutSubviews() {
        super.layoutSubviews(); track.frame = bounds
        let w = (bounds.width - 6) / CGFloat(StyleKind.allCases.count)
        for (i, b) in buttons.enumerated() { b.frame = CGRect(x: 3 + w * CGFloat(i), y: 0, width: w, height: bounds.height) }
        layoutThumb()
    }
}

// MARK: - Empty state with suggestions

final class EmptyView: UIView {
    static let prompts = ["Придумай идею для проекта", "Объясни простыми словами", "Помоги написать письмо", "Найди ошибку в коде"]
    var onPick: ((String) -> Void)?
    private let logo = UIImageView(image: UIImage(named: "Logo"))
    private let hello = UILabel(), sub = UILabel()
    private var chips: [ChipButton] = []
    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        logo.layer.cornerRadius = 22; logo.clipsToBounds = true
        hello.text = "Чем могу помочь?"; hello.font = .systemFont(ofSize: 26, weight: .bold)
        sub.text = "Выберите подсказку или напишите свой вопрос"; sub.font = .systemFont(ofSize: 14)
        [hello, sub].forEach { $0.textAlignment = .center }
        [logo, hello, sub].forEach { addSubview($0) }
        for (i, t) in EmptyView.prompts.enumerated() {
            let c = ChipButton(t); c.tag = i
            c.addTarget(self, action: #selector(pick(_:)), for: .touchUpInside)
            addSubview(c); chips.append(c)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { hello.textColor = Theme.shared.text; sub.textColor = Theme.shared.subtext }
    @objc func pick(_ c: ChipButton) { onPick?(EmptyView.prompts[c.tag]) }

    func playIn() {
        for (i, v) in ([logo, hello, sub] as [UIView] + chips as [UIView]).enumerated() {
            v.alpha = 0; v.transform = CGAffineTransform(translationX: 0, y: 22).scaledBy(x: 0.95, y: 0.95)
            UIView.animate(withDuration: 0.7, delay: 0.07 * Double(i), usingSpringWithDamping: 0.8, initialSpringVelocity: 0, options: []) {
                v.alpha = 1; v.transform = .identity }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, h = bounds.height, compact = h < 420
        logo.isHidden = compact; sub.isHidden = compact
        let chipsH = CGFloat(chips.count) * 56 - 10
        let headH: CGFloat = compact ? 44 : 178
        var y = max(6, (h - headH - chipsH) / 2)
        if !compact { logo.frame = CGRect(x: (w - 84) / 2, y: y, width: 84, height: 84); y += 100 }
        hello.frame = CGRect(x: 0, y: y, width: w, height: 32); y += compact ? 44 : 36
        if !compact { sub.frame = CGRect(x: 16, y: y, width: w - 32, height: 20); y += 42 }
        for c in chips { c.frame = CGRect(x: 24, y: y, width: w - 48, height: 46); y += 56 }
    }
}

// MARK: - History drawer

final class HistoryCell: UITableViewCell {
    let titleL = UILabel(), dateL = UILabel(), mark = UIView()
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear; selectionStyle = .none
        titleL.font = .systemFont(ofSize: 16, weight: .medium); dateL.font = .systemFont(ofSize: 12)
        mark.layer.cornerRadius = 1.5
        [titleL, dateL, mark].forEach { contentView.addSubview($0) }
    }
    required init?(coder: NSCoder) { fatalError() }
    func configure(_ c: Conversation, current: Bool, date: String) {
        let t = Theme.shared
        titleL.text = c.title; dateL.text = date
        titleL.textColor = t.text; dateL.textColor = t.subtext
        mark.backgroundColor = t.accent; mark.isHidden = !current
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = contentView.bounds.width
        titleL.frame = CGRect(x: 22, y: 12, width: w - 40, height: 22)
        dateL.frame = CGRect(x: 22, y: 36, width: w - 40, height: 16)
        mark.frame = CGRect(x: 10, y: 16, width: 3, height: 32)
    }
}

final class HistoryView: UIView, UITableViewDataSource, UITableViewDelegate {
    var onSelect: ((Conversation) -> Void)?, onNew: (() -> Void)?, onDelete: ((String) -> Void)?
    var currentID: String?
    private let dim = UIView(), panel = SurfaceView(role: .bar, radius: 28)
    private let table = UITableView(), title = UILabel(), emptyL = UILabel()
    private let newBtn = PrimaryButton(title: "Новый чат")
    private var items: [Conversation] = []
    private var rowAnim = false
    private let df: DateFormatter = {
        let d = DateFormatter(); d.dateStyle = .medium; d.timeStyle = .short; d.doesRelativeDateFormatting = true; return d }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        dim.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        dim.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismiss)))
        addSubview(dim); addSubview(panel)
        title.text = "История"; title.font = .systemFont(ofSize: 24, weight: .bold)
        emptyL.text = "Пока нет переписок"; emptyL.font = .systemFont(ofSize: 15); emptyL.textAlignment = .center
        table.backgroundColor = .clear; table.separatorStyle = .none
        table.dataSource = self; table.delegate = self; table.rowHeight = 66
        table.register(HistoryCell.self, forCellReuseIdentifier: "h")
        newBtn.addTarget(self, action: #selector(newTapped), for: .touchUpInside)
        [title, newBtn, table, emptyL].forEach { panel.addSubview($0) }
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { title.textColor = Theme.shared.text; emptyL.textColor = Theme.shared.subtext; table.reloadData() }
    @objc func newTapped() { onNew?() }

    private var panelW: CGFloat { min(bounds.width * 0.84, 380) }
    override func layoutSubviews() {
        super.layoutSubviews()
        dim.frame = bounds
        let top = safeAreaInsets.top + 8, h = bounds.height - top - safeAreaInsets.bottom - 8, w = panelW
        panel.bounds = CGRect(x: 0, y: 0, width: w, height: h)
        panel.center = CGPoint(x: 8 + w / 2, y: top + h / 2)
        title.frame = CGRect(x: 22, y: 20, width: w - 44, height: 30)
        newBtn.frame = CGRect(x: 16, y: 62, width: w - 32, height: 48)
        table.frame = CGRect(x: 0, y: 122, width: w, height: h - 130)
        emptyL.frame = CGRect(x: 0, y: 170, width: w, height: 24)
    }

    func present() {
        items = ConversationStore.shared.items; table.reloadData(); emptyL.isHidden = !items.isEmpty
        isHidden = false; setNeedsLayout(); layoutIfNeeded()
        dim.alpha = 0; panel.transform = CGAffineTransform(translationX: -(panelW + 30), y: 0)
        rowAnim = true
        UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.86, initialSpringVelocity: 0.2, options: []) {
            self.dim.alpha = 1; self.panel.transform = .identity }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { self.rowAnim = false }
    }

    @objc func dismiss() {
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseIn], animations: {
            self.dim.alpha = 0; self.panel.transform = CGAffineTransform(translationX: -(self.panelW + 30), y: 0)
        }) { _ in self.isHidden = true }
    }

    func tableView(_ tv: UITableView, numberOfRowsInSection s: Int) -> Int { items.count }
    func tableView(_ tv: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = tv.dequeueReusableCell(withIdentifier: "h", for: i) as! HistoryCell
        let it = items[i.row]
        c.configure(it, current: it.id == currentID, date: df.string(from: it.updated))
        return c
    }
    func tableView(_ tv: UITableView, willDisplay cell: UITableViewCell, forRowAt i: IndexPath) {
        guard rowAnim else { return }
        cell.alpha = 0; cell.transform = CGAffineTransform(translationX: -24, y: 0)
        UIView.animate(withDuration: 0.5, delay: 0.1 + 0.05 * Double(i.row), usingSpringWithDamping: 0.85, initialSpringVelocity: 0, options: []) {
            cell.alpha = 1; cell.transform = .identity }
    }
    func tableView(_ tv: UITableView, didSelectRowAt i: IndexPath) { tv.deselectRow(at: i, animated: false); onSelect?(items[i.row]) }
    func tableView(_ tv: UITableView, titleForDeleteConfirmationButton i: IndexPath) -> String? { "Удалить" }
    func tableView(_ tv: UITableView, commit style: UITableViewCell.EditingStyle, forRowAt i: IndexPath) {
        guard style == .delete else { return }
        let id = items[i.row].id
        ConversationStore.shared.delete(id: id); items.remove(at: i.row)
        tv.deleteRows(at: [i], with: .left); emptyL.isHidden = !items.isEmpty
        onDelete?(id)
    }
}

// MARK: - Settings sheet

final class SettingsView: UIView {
    var onClear: (() -> Void)?, onLogout: (() -> Void)?
    private let dim = UIView(), sheet = SurfaceView(role: .bar, radius: 28), grab = UIView()
    private let title = UILabel(), styleL = UILabel(), foot = UILabel(), snowL = UILabel()
    private let snowSw = UISwitch()
    private let picker = StylePicker()
    private let clear = RowButton("Очистить историю"), logout = RowButton("Выйти из аккаунта", destructive: true)
    private let sheetH: CGFloat = 376

    override init(frame: CGRect) {
        super.init(frame: frame)
        dim.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        dim.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismiss)))
        addSubview(dim); addSubview(sheet)
        grab.backgroundColor = UIColor.gray.withAlphaComponent(0.5); grab.layer.cornerRadius = 2
        title.text = "Настройки"; title.font = .systemFont(ofSize: 22, weight: .bold)
        styleL.text = "Стиль оформления"; styleL.font = .systemFont(ofSize: 13, weight: .semibold)
        foot.text = "Developed by @ra1n_developer"; foot.font = .systemFont(ofSize: 12); foot.textAlignment = .center
        snowL.text = "Снегопад"; snowL.font = .systemFont(ofSize: 16, weight: .medium)
        snowSw.isOn = Theme.shared.snow
        snowSw.addTarget(self, action: #selector(snowToggled), for: .valueChanged)
        [grab, title, styleL, picker, snowL, snowSw, clear, logout, foot].forEach { sheet.addSubview($0) }
        clear.addTarget(self, action: #selector(c), for: .touchUpInside)
        logout.addTarget(self, action: #selector(l), for: .touchUpInside)
        sheet.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(pan(_:))))
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() {
        title.textColor = Theme.shared.text; styleL.textColor = Theme.shared.subtext; foot.textColor = Theme.shared.subtext
        snowL.textColor = Theme.shared.text; snowSw.onTintColor = Theme.shared.accent
    }
    @objc func snowToggled() { Theme.shared.snow = snowSw.isOn }
    @objc func c() { onClear?() }
    @objc func l() { onLogout?() }

    override func layoutSubviews() {
        super.layoutSubviews()
        dim.frame = bounds
        let w = bounds.width - 16
        sheet.bounds = CGRect(x: 0, y: 0, width: w, height: sheetH)
        sheet.center = CGPoint(x: bounds.width / 2, y: bounds.height - safeAreaInsets.bottom - 8 - sheetH / 2)
        grab.frame = CGRect(x: (w - 36) / 2, y: 8, width: 36, height: 4)
        title.frame = CGRect(x: 22, y: 22, width: w - 44, height: 28)
        styleL.frame = CGRect(x: 22, y: 64, width: w - 44, height: 18)
        picker.frame = CGRect(x: 16, y: 88, width: w - 32, height: 40)
        snowL.frame = CGRect(x: 22, y: 146, width: w - 110, height: 32)
        snowSw.frame = CGRect(x: w - 16 - 51, y: 147, width: 51, height: 31)
        clear.frame = CGRect(x: 16, y: 200, width: w - 32, height: 48)
        logout.frame = CGRect(x: 16, y: 262, width: w - 32, height: 48)
        foot.frame = CGRect(x: 0, y: 336, width: w, height: 16)
    }

    func present() {
        isHidden = false; setNeedsLayout(); layoutIfNeeded()
        dim.alpha = 0; sheet.transform = CGAffineTransform(translationX: 0, y: sheetH + 60)
        UIView.animate(withDuration: 0.6, delay: 0, usingSpringWithDamping: 0.82, initialSpringVelocity: 0.3, options: []) {
            self.dim.alpha = 1; self.sheet.transform = .identity }
    }

    @objc func dismiss() {
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseIn], animations: {
            self.dim.alpha = 0; self.sheet.transform = CGAffineTransform(translationX: 0, y: self.sheetH + 60)
        }) { _ in self.isHidden = true }
    }

    @objc func pan(_ g: UIPanGestureRecognizer) {
        let ty = max(0, g.translation(in: self).y)
        switch g.state {
        case .changed: sheet.transform = CGAffineTransform(translationX: 0, y: ty); dim.alpha = max(0, 1 - ty / 400)
        case .ended, .cancelled:
            if ty > 100 || g.velocity(in: self).y > 700 { dismiss() }
            else { UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: []) {
                self.sheet.transform = .identity; self.dim.alpha = 1 } }
        default: break
        }
    }
}

// MARK: - Photo attachment

struct Attachment {
    let base64: String          // sent to the site
    let name: String
    let mime: String
    let preview: UIImage        // shown in chat (photo thumbnail or a drawn file card)
    let previewData: Data       // stored in history
    let isFile: Bool
    let text: String?           // text-file contents: used when the site cannot accept uploads (iOS < 14.5)
    var payload: [String: String] { ["data": base64, "name": name, "type": mime] }

    static let maxFileBytes = 8 * 1024 * 1024
    static var uploadSupported: Bool { if #available(iOS 14.5, *) { return true }; return false }

    static func image(_ img: UIImage) -> Attachment? {
        func scaled(_ im: UIImage, _ maxSide: CGFloat) -> UIImage {
            let s = max(im.size.width, im.size.height)
            let k = min(1, maxSide / s)
            let size = CGSize(width: im.size.width * k, height: im.size.height * k)
            UIGraphicsBeginImageContextWithOptions(size, true, 1)
            im.draw(in: CGRect(origin: .zero, size: size))
            let r = UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext()
            return r ?? im
        }
        guard let d = scaled(img, 1600).jpegData(compressionQuality: 0.72),
              let t = scaled(img, 480).jpegData(compressionQuality: 0.6), let p = UIImage(data: t) else { return nil }
        return Attachment(base64: d.base64EncodedString(), name: "photo.jpg", mime: "image/jpeg", preview: p, previewData: t, isFile: false, text: nil)
    }

    static func file(url: URL) -> Attachment? {
        guard let d = try? Data(contentsOf: url), d.count <= maxFileBytes else { return nil }
        let name = url.lastPathComponent
        var txt: String? = nil
        if let s = String(data: d, encoding: .utf8), !s.prefix(2000).contains("\0") {
            txt = s.count > 30000 ? String(s.prefix(30000)) + "\n…(файл обрезан)" : s
        }
        let card = fileCard(name)
        guard let png = card.pngData() else { return nil }
        return Attachment(base64: d.base64EncodedString(), name: name, mime: mimeType(url.pathExtension.lowercased()),
                          preview: card, previewData: png, isFile: true, text: txt)
    }

    static func mimeType(_ ext: String) -> String {
        let m = ["pdf": "application/pdf", "txt": "text/plain", "md": "text/markdown", "csv": "text/csv", "json": "application/json",
                 "html": "text/html", "rtf": "application/rtf", "png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg",
                 "doc": "application/msword", "xls": "application/vnd.ms-excel", "ppt": "application/vnd.ms-powerpoint",
                 "docx": "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                 "xlsx": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                 "pptx": "application/vnd.openxmlformats-officedocument.presentationml.presentation"]
        return m[ext] ?? "application/octet-stream"
    }

    /// A small self-contained card (extension badge + file name), drawn in code.
    static func fileCard(_ name: String) -> UIImage {
        let size = CGSize(width: 220, height: 64)
        UIGraphicsBeginImageContextWithOptions(size, false, 2)
        defer { UIGraphicsEndImageContext() }
        UIColor(hex: 0x1F2540).setFill()
        UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 14).fill()
        let badge = CGRect(x: 10, y: 12, width: 40, height: 40)
        UIColor(hex: 0x4D6BFE).setFill(); UIBezierPath(roundedRect: badge, cornerRadius: 10).fill()
        let ext = (name as NSString).pathExtension.uppercased()
        let c = NSMutableParagraphStyle(); c.alignment = .center
        let ea: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: ext.count > 3 ? 10 : 12, weight: .bold),
                                                 .foregroundColor: UIColor.white, .paragraphStyle: c]
        (ext.isEmpty ? "FILE" : String(ext.prefix(4))).draw(in: CGRect(x: badge.minX, y: badge.midY - 8, width: 40, height: 16), withAttributes: ea)
        let l = NSMutableParagraphStyle(); l.lineBreakMode = .byTruncatingTail
        let na: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 13, weight: .medium),
                                                 .foregroundColor: UIColor.white, .paragraphStyle: l]
        let h = (name as NSString).boundingRect(with: CGSize(width: 150, height: 36), options: .usesLineFragmentOrigin, attributes: na, context: nil).height
        (name as NSString).draw(in: CGRect(x: 60, y: 32 - h / 2, width: 150, height: min(h, 36)), withAttributes: na)
        return UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
    }
}

final class PreviewChip: UIView {
    var onRemove: (() -> Void)?
    private let iv = UIImageView(), x = UIControl(), cross = CAShapeLayer()
    override init(frame: CGRect) {
        super.init(frame: frame)
        iv.contentMode = .scaleAspectFill; iv.clipsToBounds = true; iv.layer.cornerRadius = 16
        iv.layer.borderWidth = 1; iv.layer.borderColor = UIColor.white.withAlphaComponent(0.3).cgColor
        x.backgroundColor = UIColor.black.withAlphaComponent(0.7); x.layer.cornerRadius = 11
        cross.strokeColor = UIColor.white.cgColor; cross.lineWidth = 1.8; cross.lineCap = .round
        let p = UIBezierPath()
        p.move(to: CGPoint(x: 7, y: 7)); p.addLine(to: CGPoint(x: 15, y: 15))
        p.move(to: CGPoint(x: 15, y: 7)); p.addLine(to: CGPoint(x: 7, y: 15))
        cross.path = p.cgPath; x.layer.addSublayer(cross)
        x.addTarget(self, action: #selector(tap), for: .touchUpInside)
        addSubview(iv); addSubview(x)
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func tap() { onRemove?() }
    func set(_ img: UIImage?) { if let i = img { iv.image = i } }
    override func layoutSubviews() {
        super.layoutSubviews(); iv.frame = bounds
        x.frame = CGRect(x: bounds.width - 26, y: 4, width: 22, height: 22)
    }
}
