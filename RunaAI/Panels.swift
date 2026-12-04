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
    var onWarmModeChanged: ((Bool) -> Void)?
    private(set) var warmMode = false
    private let logo = UIImageView(image: UIImage(named: "Logo"))
    private let hello = UILabel(), sub = UILabel()
    private let warmRow = ToggleRow("Тёплый режим", on: false)
    private let warmHint = UILabel()
    private var chips: [ChipButton] = []
    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        logo.layer.cornerRadius = 22; logo.clipsToBounds = true
        hello.text = "Чем могу помочь?"; hello.font = .systemFont(ofSize: 26, weight: .bold)
        sub.text = "Выберите подсказку или напишите свой вопрос"; sub.font = .systemFont(ofSize: 14)
        [hello, sub].forEach { $0.textAlignment = .center }
        warmHint.text = "Тёплый, заботливый тон: поддержка, интерес к тебе, без романтики"
        warmHint.font = .systemFont(ofSize: 12); warmHint.numberOfLines = 0; warmHint.textAlignment = .center
        warmRow.onChange = { [weak self] on in self?.warmMode = on; self?.onWarmModeChanged?(on) }
        [logo, hello, sub, warmRow, warmHint].forEach { addSubview($0) }
        for (i, t) in EmptyView.prompts.enumerated() {
            let c = ChipButton(t); c.tag = i
            c.addTarget(self, action: #selector(pick(_:)), for: .touchUpInside)
            addSubview(c); chips.append(c)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { hello.textColor = Theme.shared.text; sub.textColor = Theme.shared.subtext; warmHint.textColor = Theme.shared.subtext }
    @objc func pick(_ c: ChipButton) { onPick?(EmptyView.prompts[c.tag]) }

    func reset() { warmMode = false }

    func playIn() {
        for (i, v) in ([logo, hello, sub, warmRow, warmHint] as [UIView] + chips as [UIView]).enumerated() {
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
        let warmBlockH: CGFloat = compact ? 0 : 92
        let headH: CGFloat = compact ? 44 : 178
        var y = max(6, (h - headH - chipsH - warmBlockH) / 2)
        if !compact { logo.frame = CGRect(x: (w - 84) / 2, y: y, width: 84, height: 84); y += 100 }
        hello.frame = CGRect(x: 0, y: y, width: w, height: 32); y += compact ? 44 : 36
        if !compact { sub.frame = CGRect(x: 16, y: y, width: w - 32, height: 20); y += 42 }
        warmRow.isHidden = compact; warmHint.isHidden = compact
        if !compact {
            warmRow.frame = CGRect(x: 24, y: y, width: w - 48, height: 48); y += 54
            warmHint.frame = CGRect(x: 32, y: y, width: w - 64, height: 28); y += 38
        }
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
    func tableView(_ tv: UITableView, titleForDeleteConfirmationButtonForRowAt i: IndexPath) -> String? { "Удалить" }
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
    var onClear: (() -> Void)?, onLogout: (() -> Void)?, onProvider: (() -> Void)?, onLog: (() -> Void)?
    private let dim = UIView(), sheet = SurfaceView(role: .bar, radius: 28), grab = UIView()
    private let title = UILabel(), styleL = UILabel(), foot = UILabel(), snowL = UILabel()
    private let snowSw = UISwitch()
    private let picker = StylePicker()
    private let iconsL = UILabel()
    private let iconPicker = IconPicker()
    private let provider = RowButton("ИИ-провайдер")
    private let log = RowButton("Журнал событий")
    private let clear = RowButton("Очистить историю"), logout = RowButton("Выйти из аккаунта", destructive: true)
    private let sheetH: CGFloat = 540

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
        iconsL.text = "Иконка приложения"; iconsL.font = .systemFont(ofSize: 13, weight: .semibold)
        [grab, title, styleL, picker, snowL, snowSw, iconsL, iconPicker, provider, log, clear, logout, foot].forEach { sheet.addSubview($0) }
        provider.addTarget(self, action: #selector(p), for: .touchUpInside)
        log.addTarget(self, action: #selector(lg), for: .touchUpInside)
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
        iconsL.textColor = Theme.shared.subtext
    }
    @objc func snowToggled() { Theme.shared.snow = snowSw.isOn }
    @objc func p() { onProvider?() }
    @objc func lg() { onLog?() }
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
        iconsL.frame = CGRect(x: 22, y: 192, width: w - 44, height: 18)
        iconPicker.frame = CGRect(x: 16, y: 214, width: w - 32, height: 64)
        provider.frame = CGRect(x: 16, y: 292, width: w - 32, height: 48)
        log.frame = CGRect(x: 16, y: 348, width: w - 32, height: 48)
        clear.frame = CGRect(x: 16, y: 404, width: w - 32, height: 48)
        logout.frame = CGRect(x: 16, y: 460, width: w - 32, height: 48)
        foot.frame = CGRect(x: 0, y: 522, width: w, height: 16)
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
    let name: String
    let size: Int
    let preview: UIImage        // photo thumbnail, or a drawn file card
    let previewData: Data       // stored in history
    let isFile: Bool
    /// The site uploads the file itself; this is how long we wait before pressing send.
    var uploadWaitMs: Int { min(15000, 3500 + size / 150) }

    static func make(name: String, size: Int, thumb: Data?) -> Attachment {
        if let t = thumb, let img = UIImage(data: t) {
            return Attachment(name: name, size: size, preview: img, previewData: t, isFile: false)
        }
        let c = fileCard(name)
        return Attachment(name: name, size: size, preview: c, previewData: c.pngData() ?? Data(), isFile: true)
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

// MARK: - App icon picker (uses UIApplication.setAlternateIconName, available since iOS 10.3)

final class ToggleRow: UIView {
    var onChange: ((Bool) -> Void)?
    private let surface = SurfaceView(role: .pill, radius: 16)
    private let label = UILabel()
    private let sw = UISwitch()
    init(_ title: String, on: Bool) {
        super.init(frame: .zero)
        surface.isUserInteractionEnabled = false; addSubview(surface)
        label.text = title; label.font = .systemFont(ofSize: 15, weight: .medium); addSubview(label)
        sw.isOn = on; sw.addTarget(self, action: #selector(changed), for: .valueChanged); addSubview(sw)
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { label.textColor = Theme.shared.text; sw.onTintColor = Theme.shared.accent }
    @objc func changed() { onChange?(sw.isOn) }
    override func layoutSubviews() {
        super.layoutSubviews(); surface.frame = bounds
        sw.sizeToFit()
        sw.center = CGPoint(x: bounds.width - 16 - sw.bounds.width / 2, y: bounds.height / 2)
        label.frame = CGRect(x: 16, y: 0, width: bounds.width - sw.bounds.width - 40, height: bounds.height)
    }
}

final class IconSwatch: UIControl {
    private let iv = UIImageView(), ring = CAShapeLayer()
    init(_ imageName: String) {
        super.init(frame: .zero)
        iv.image = UIImage(named: imageName); iv.contentMode = .scaleAspectFill; iv.clipsToBounds = true
        iv.layer.cornerRadius = 14; iv.isUserInteractionEnabled = false
        addSubview(iv)
        ring.fillColor = nil; ring.strokeColor = UIColor.white.cgColor; ring.lineWidth = 2.5
        layer.addSublayer(ring)
    }
    required init?(coder: NSCoder) { fatalError() }
    var markedSelected = false { didSet { ring.strokeColor = (markedSelected ? Theme.shared.accent : UIColor.clear).cgColor } }
    override func layoutSubviews() {
        super.layoutSubviews(); iv.frame = bounds.insetBy(dx: 3, dy: 3)
        ring.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), cornerRadius: 15).cgPath
    }
}

final class IconPicker: UIView {
    // (display asset in Assets.xcassets for the swatch, alternate-icon key for Info.plist, nil = primary icon)
    static let options: [(asset: String, key: String?)] = [
        ("AppIcon", nil), ("AppIconBlueR", "AppIconBlueR"), ("AppIconDefault", "AppIconDefault"), ("AppIconNewYear", "AppIconNewYear"), ("AppIconPink", "AppIconPink")
    ]
    private var swatches: [IconSwatch] = []
    override init(frame: CGRect) {
        super.init(frame: frame)
        for (i, o) in IconPicker.options.enumerated() {
            let s = IconSwatch(o.asset); s.tag = i
            s.addTarget(self, action: #selector(tap(_:)), for: .touchUpInside)
            addSubview(s); swatches.append(s)
        }
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func tap(_ s: IconSwatch) {
        guard UIApplication.shared.supportsAlternateIcons else {
            AppLog.shared.add("Иконка", "Система не поддерживает смену иконки"); return
        }
        let key = IconPicker.options[s.tag].key
        UIApplication.shared.setAlternateIconName(key) { err in
            if let err = err { AppLog.shared.add("Иконка", "Не удалось сменить: \(err.localizedDescription)") }
            else { AppLog.shared.add("Иконка", "Иконка изменена: \(key ?? "основная")") }
            self.refresh()
        }
    }
    func refresh() {
        let current = UIApplication.shared.alternateIconName
        for (i, s) in swatches.enumerated() { s.markedSelected = IconPicker.options[i].key == current }
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let n = CGFloat(swatches.count), gap: CGFloat = 10
        let side = min(64, (bounds.width - gap * (n - 1)) / n)
        for (i, s) in swatches.enumerated() { s.frame = CGRect(x: CGFloat(i) * (side + gap), y: 0, width: side, height: side) }
    }
}

// MARK: - AI provider screen (DeepSeek web, or a custom OpenAI-compatible API)

final class ProviderCard: UIControl {
    private let surface = SurfaceView(role: .ai, radius: 16)
    private let nameL = UILabel(), subL = UILabel(), check = CAShapeLayer()
    init(_ name: String, _ sub: String) {
        super.init(frame: .zero)
        surface.isUserInteractionEnabled = false; addSubview(surface)
        nameL.text = name; nameL.font = .systemFont(ofSize: 16, weight: .semibold)
        subL.text = sub; subL.font = .systemFont(ofSize: 13)
        [nameL, subL].forEach { addSubview($0) }
        check.fillColor = nil; check.strokeColor = UIColor.white.cgColor; check.lineWidth = 2; check.lineCap = .round; check.lineJoin = .round
        layer.addSublayer(check)
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    var markedSelected = false { didSet { check.opacity = markedSelected ? 1 : 0 } }
    @objc func restyle() { nameL.textColor = Theme.shared.text; subL.textColor = Theme.shared.subtext; check.strokeColor = Theme.shared.accent.cgColor }
    override func layoutSubviews() {
        super.layoutSubviews(); surface.frame = bounds
        nameL.frame = CGRect(x: 18, y: 10, width: bounds.width - 70, height: 22)
        subL.frame = CGRect(x: 18, y: 32, width: bounds.width - 70, height: 18)
        let c = CGPoint(x: bounds.width - 30, y: bounds.height / 2), p = UIBezierPath()
        p.move(to: CGPoint(x: c.x - 9, y: c.y)); p.addLine(to: CGPoint(x: c.x - 3, y: c.y + 6)); p.addLine(to: CGPoint(x: c.x + 9, y: c.y - 7))
        check.path = p.cgPath
    }
}

final class ProviderView: UIView, UITextFieldDelegate {
    var onClose: (() -> Void)?
    private let dim = UIView(), sheet = SurfaceView(role: .bar, radius: 28)
    private let title = UILabel(), hint = UILabel()
    private let deepseekCard = ProviderCard("DeepSeek (сайт)", "Вход через аккаунт, бесплатно")
    private var presetCards: [ProviderCard] = []
    private let nameF = UITextField(), urlF = UITextField(), keyF = UITextField(), modelF = UITextField()
    private let saveBtn = PrimaryButton(title: "Сохранить и использовать")
    private let scroll = UIScrollView()
    private var fieldsTop: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        dim.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        dim.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(close)))
        addSubview(dim); addSubview(sheet)
        title.text = "ИИ-провайдер"; title.font = .systemFont(ofSize: 22, weight: .bold)
        hint.text = "DeepSeek работает через сайт и не требует ключа. Свой API вызывается напрямую: подходит OpenAI, NVIDIA NIM и совместимые серверы."
        hint.font = .systemFont(ofSize: 13); hint.numberOfLines = 0
        sheet.addSubview(title); sheet.addSubview(hint); sheet.addSubview(scroll)
        deepseekCard.addTarget(self, action: #selector(pickDeepSeek), for: .touchUpInside)
        scroll.addSubview(deepseekCard)
        for (name, url, model) in ProviderStore.presets {
            let c = ProviderCard(name, url)
            c.addTarget(self, action: #selector(pickPreset(_:)), for: .touchUpInside)
            c.tag = presetCards.count
            presetCards.append(c); scroll.addSubview(c)
            _ = model
        }
        for (f, ph) in [(nameF, "Название"), (urlF, "Base URL, напр. https://api.openai.com/v1"),
                        (keyF, "API ключ"), (modelF, "Модель, напр. gpt-4o-mini")] {
            f.attributedPlaceholder = NSAttributedString(string: ph, attributes: [.foregroundColor: UIColor.gray])
            f.borderStyle = .roundedRect; f.font = .systemFont(ofSize: 15); f.delegate = self
            scroll.addSubview(f)
        }
        keyF.isSecureTextEntry = true
        saveBtn.addTarget(self, action: #selector(save), for: .touchUpInside)
        scroll.addSubview(saveBtn)
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle(); refreshSelection()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() {
        title.textColor = Theme.shared.text; hint.textColor = Theme.shared.subtext
        [nameF, urlF, keyF, modelF].forEach { $0.textColor = Theme.shared.text; $0.backgroundColor = Theme.shared.text.withAlphaComponent(0.06) }
    }
    @objc func close() { onClose?() }
    func textFieldShouldReturn(_ f: UITextField) -> Bool { f.resignFirstResponder(); return true }

    private func refreshSelection() {
        let kind = ProviderStore.shared.kind
        deepseekCard.markedSelected = kind == .deepseekWeb
        presetCards.forEach { $0.markedSelected = false }
    }

    @objc func pickDeepSeek() {
        ProviderStore.shared.kind = .deepseekWeb
        AppLog.shared.add("Провайдер", "Выбран DeepSeek (сайт)")
        refreshSelection()
    }

    @objc func pickPreset(_ c: ProviderCard) {
        let p = ProviderStore.presets[c.tag]
        nameF.text = p.name; urlF.text = p.baseURL; modelF.text = p.model
        urlF.becomeFirstResponder()
    }

    @objc func save() {
        guard let url = urlF.text, !url.isEmpty, let model = modelF.text, !model.isEmpty else {
            let a = UIAlertController(title: "Заполните поля", message: "Нужны хотя бы Base URL и название модели.", preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Ок", style: .default))
            parentViewControllerAlert(a); return
        }
        let p = APIProvider(id: UUID().uuidString, name: (nameF.text?.isEmpty == false ? nameF.text! : "Свой API"),
                            baseURL: url, apiKey: keyF.text ?? "", model: model)
        ProviderStore.shared.upsert(p); ProviderStore.shared.activeProviderID = p.id; ProviderStore.shared.kind = .customAPI
        AppLog.shared.add("Провайдер", "Подключён «\(p.name)» (\(p.model))")
        [nameF, urlF, keyF, modelF].forEach { $0.text = ""; $0.resignFirstResponder() }
        refreshSelection()
        onClose?()
    }

    private func parentViewControllerAlert(_ a: UIAlertController) {
        var r: UIResponder? = self
        while let rr = r { if let vc = rr as? UIViewController { vc.present(a, animated: true); return }; r = rr.next }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        dim.frame = bounds
        let top = safeAreaInsets.top + 8, h = bounds.height - top - safeAreaInsets.bottom - 8, w = bounds.width - 16
        sheet.bounds = CGRect(x: 0, y: 0, width: w, height: h); sheet.center = CGPoint(x: bounds.width / 2, y: top + h / 2)
        title.frame = CGRect(x: 22, y: 20, width: w - 44, height: 30)
        hint.frame = CGRect(x: 22, y: 54, width: w - 44, height: 48)
        scroll.frame = CGRect(x: 0, y: 108, width: w, height: h - 116)
        var y: CGFloat = 8
        deepseekCard.frame = CGRect(x: 16, y: y, width: w - 32, height: 56); y += 66
        for c in presetCards { c.frame = CGRect(x: 16, y: y, width: w - 32, height: 56); y += 66 }
        y += 8
        for f in [nameF, urlF, keyF, modelF] { f.frame = CGRect(x: 16, y: y, width: w - 32, height: 44); y += 54 }
        saveBtn.frame = CGRect(x: 16, y: y + 4, width: w - 32, height: 50); y += 70
        scroll.contentSize = CGSize(width: w, height: y)
    }

    func present() {
        isHidden = false; setNeedsLayout(); layoutIfNeeded(); refreshSelection()
        dim.alpha = 0; sheet.transform = CGAffineTransform(translationX: 0, y: bounds.height)
        UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.3, options: []) {
            self.dim.alpha = 1; self.sheet.transform = .identity }
    }
    func dismiss() {
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseIn], animations: {
            self.dim.alpha = 0; self.sheet.transform = CGAffineTransform(translationX: 0, y: self.bounds.height)
        }) { _ in self.isHidden = true }
    }
}

// MARK: - Log screen

final class LogView: UIView {
    var onClose: (() -> Void)?
    private let dim = UIView(), sheet = SurfaceView(role: .bar, radius: 28)
    private let title = UILabel(), text = UITextView(), clearBtn = RowButton("Очистить журнал")

    override init(frame: CGRect) {
        super.init(frame: frame)
        dim.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        dim.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(close)))
        addSubview(dim); addSubview(sheet)
        title.text = "Журнал событий"; title.font = .systemFont(ofSize: 22, weight: .bold)
        text.isEditable = false; text.font = UIFont(name: "Menlo", size: 12) ?? .systemFont(ofSize: 12); text.backgroundColor = .clear
        clearBtn.addTarget(self, action: #selector(clearLog), for: .touchUpInside)
        [title, text, clearBtn].forEach { sheet.addSubview($0) }
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .logChanged, object: nil)
        restyle(); reload()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { title.textColor = Theme.shared.text; text.textColor = Theme.shared.text }
    @objc func close() { onClose?() }
    @objc func clearLog() { AppLog.shared.clear() }
    @objc func reload() {
        let t = AppLog.shared.formatted()
        text.text = t.isEmpty ? "Пока пусто." : t
        if !t.isEmpty { text.scrollRangeToVisible(NSRange(location: (text.text as NSString).length, length: 0)) }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        dim.frame = bounds
        let top = safeAreaInsets.top + 8, h = bounds.height - top - safeAreaInsets.bottom - 8, w = bounds.width - 16
        sheet.bounds = CGRect(x: 0, y: 0, width: w, height: h); sheet.center = CGPoint(x: bounds.width / 2, y: top + h / 2)
        title.frame = CGRect(x: 22, y: 20, width: w - 44, height: 30)
        text.frame = CGRect(x: 16, y: 58, width: w - 32, height: h - 130)
        clearBtn.frame = CGRect(x: 16, y: h - 64, width: w - 32, height: 48)
    }

    func present() {
        isHidden = false; setNeedsLayout(); layoutIfNeeded(); reload()
        dim.alpha = 0; sheet.transform = CGAffineTransform(translationX: 0, y: bounds.height)
        UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.3, options: []) {
            self.dim.alpha = 1; self.sheet.transform = .identity }
    }
    func dismiss() {
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseIn], animations: {
            self.dim.alpha = 0; self.sheet.transform = CGAffineTransform(translationX: 0, y: self.bounds.height)
        }) { _ in self.isHidden = true }
    }
}

// MARK: - First-run "choose your AI" screen

final class OnboardingView: UIView {
    var onDone: (() -> Void)?
    private let bg = BackgroundView()
    private let logo = UIImageView(image: UIImage(named: "Logo"))
    private let title = UILabel(), sub = UILabel()
    private let deepseekCard = ProviderCard("DeepSeek", "Войдите через аккаунт — бесплатно, без ключей")
    private let apiCard = ProviderCard("Свой API", "OpenAI, NVIDIA NIM и другие совместимые серверы")
    private let foot = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(bg)
        logo.layer.cornerRadius = 22; logo.clipsToBounds = true
        title.text = "Выберите ИИ"; title.font = .systemFont(ofSize: 28, weight: .bold); title.textAlignment = .center
        sub.text = "Можно поменять позже в настройках"; sub.font = .systemFont(ofSize: 14); sub.textAlignment = .center
        foot.text = "Developed by @ra1n_developer"; foot.font = .systemFont(ofSize: 12); foot.textAlignment = .center
        deepseekCard.addTarget(self, action: #selector(pickDeepSeek), for: .touchUpInside)
        apiCard.addTarget(self, action: #selector(pickAPI), for: .touchUpInside)
        [logo, title, sub, deepseekCard, apiCard, foot].forEach { addSubview($0) }
        NotificationCenter.default.addObserver(self, selector: #selector(restyle), name: .styleChanged, object: nil)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func restyle() { title.textColor = Theme.shared.text; sub.textColor = Theme.shared.subtext; foot.textColor = Theme.shared.subtext }
    @objc func pickDeepSeek() {
        ProviderStore.shared.kind = .deepseekWeb; ProviderStore.shared.onboarded = true
        AppLog.shared.add("Онбординг", "Выбран DeepSeek"); onDone?()
    }
    @objc func pickAPI() {
        ProviderStore.shared.kind = .customAPI; ProviderStore.shared.onboarded = true
        AppLog.shared.add("Онбординг", "Выбран свой API"); onDone?()
    }
    override func layoutSubviews() {
        super.layoutSubviews(); bg.frame = bounds
        let w = bounds.width, cy = bounds.height * 0.3
        logo.frame = CGRect(x: (w - 84) / 2, y: cy, width: 84, height: 84)
        title.frame = CGRect(x: 0, y: cy + 100, width: w, height: 36)
        sub.frame = CGRect(x: 0, y: cy + 140, width: w, height: 20)
        deepseekCard.frame = CGRect(x: 24, y: cy + 180, width: w - 48, height: 64)
        apiCard.frame = CGRect(x: 24, y: cy + 254, width: w - 48, height: 64)
        foot.frame = CGRect(x: 0, y: bounds.height - safeAreaInsets.bottom - 30, width: w, height: 18)
    }
    func playIn() {
        for (i, v) in ([logo, title, sub, deepseekCard, apiCard] as [UIView]).enumerated() {
            v.alpha = 0; v.transform = CGAffineTransform(translationX: 0, y: 20).scaledBy(x: 0.95, y: 0.95)
            UIView.animate(withDuration: 0.7, delay: 0.08 * Double(i), usingSpringWithDamping: 0.8, initialSpringVelocity: 0, options: []) {
                v.alpha = 1; v.transform = .identity }
        }
    }
}
