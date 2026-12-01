import AppKit

final class TouchBarController: NSObject, NSTouchBarDelegate {
    static let trayID = NSTouchBarItem.Identifier("com.dhiraj.agentbar.tray")
    private static let buttonPrefix = "com.dhiraj.agentbar.button."

    private var config: AgentBarConfig
    private var touchBar = NSTouchBar()
    private var trayItem: NSCustomTouchBarItem?

    /// What is on screen: a list of steps (one per question); default = config buttons.
    private var steps: [[ButtonConfig]] = []
    private var stepIndex = 0
    private var generation = 0
    private var current: [ButtonConfig] { steps.indices.contains(stepIndex) ? steps[stepIndex] : [] }

    init(config: AgentBarConfig) {
        self.config = config
        super.init()
    }

    func install() {
        PrivateDFR.showsCloseBox(true)
        installTrayItem()
    }

    func update(config: AgentBarConfig) {
        self.config = config
        if let item = trayItem { NSTouchBarItem.agentbar_removeSystemTrayItem(item) }
        installTrayItem()
        show()
    }

    private func installTrayItem() {
        let item = NSCustomTouchBarItem(identifier: Self.trayID)
        item.view = NSButton(title: config.controlStripTitle ?? "🤖",
                             target: self, action: #selector(trayTapped))
        trayItem = item
        NSTouchBarItem.agentbar_addSystemTrayItem(item)
        PrivateDFR.setControlStripPresence(Self.trayID.rawValue, true)
    }

    @objc private func trayTapped() { show() }

    /// Show the default buttons from config.json.
    func show() { present(steps: [config.buttons]) }

    /// Show buttons built for a specific prompt (possibly several steps).
    func present(steps newSteps: [[ButtonConfig]]) {
        steps = newSteps.filter { !$0.isEmpty }
        stepIndex = 0
        presentCurrentStep()
    }

    func hide() {
        NSTouchBar.agentbar_minimizeSystemModal(touchBar)
    }

    private func presentCurrentStep() {
        NSTouchBar.agentbar_dismissSystemModal(touchBar)
        generation += 1
        let tb = NSTouchBar()
        tb.delegate = self
        tb.defaultItemIdentifiers = current.indices.map {
            NSTouchBarItem.Identifier("\(Self.buttonPrefix)\(generation).\($0)")
        }
        touchBar = tb
        NSTouchBar.agentbar_presentSystemModal(tb, trayIdentifier: Self.trayID)
    }

    // MARK: NSTouchBarDelegate
    func touchBar(_ touchBar: NSTouchBar,
                  makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        guard identifier.rawValue.hasPrefix(Self.buttonPrefix),
              let idx = Int(identifier.rawValue.split(separator: ".").last ?? ""),
              current.indices.contains(idx) else { return nil }
        let cfg = current[idx]
        let item = NSCustomTouchBarItem(identifier: identifier)

        if cfg.action.type == "label" {
            let label = NSTextField(labelWithString: cfg.title)
            label.textColor = .secondaryLabelColor
            item.view = label
            return item
        }

        let button = NSButton(title: cfg.title, target: self, action: #selector(buttonTapped(_:)))
        button.tag = idx
        if let hex = cfg.color, let color = NSColor(hex: hex) { button.bezelColor = color }
        if let w = cfg.width {
            button.widthAnchor.constraint(equalToConstant: CGFloat(w)).isActive = true
        }
        item.view = button
        return item
    }

    @objc private func buttonTapped(_ sender: NSButton) {
        guard current.indices.contains(sender.tag) else { return }
        let cfg = current[sender.tag]
        Actions.perform(cfg.action)
        if cfg.advance == true, stepIndex + 1 < steps.count {
            stepIndex += 1
            // Give the terminal a moment to move to the next question.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { self.presentCurrentStep() }
        }
    }
}

/// DFRFoundation is a private framework; resolve its C functions at runtime.
enum PrivateDFR {
    private static let handle = dlopen(
        "/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation", RTLD_NOW)

    static func setControlStripPresence(_ id: String, _ present: Bool) {
        typealias Fn = @convention(c) (CFString, Bool) -> Void
        guard let h = handle, let sym = dlsym(h, "DFRElementSetControlStripPresenceForIdentifier") else {
            NSLog("AgentBar: DFRElementSetControlStripPresenceForIdentifier not found"); return
        }
        unsafeBitCast(sym, to: Fn.self)(id as CFString, present)
    }

    static func showsCloseBox(_ on: Bool) {
        typealias Fn = @convention(c) (Bool) -> Void
        guard let h = handle, let sym = dlsym(h, "DFRSystemModalShowsCloseBoxWhenFrontMost") else { return }
        unsafeBitCast(sym, to: Fn.self)(on)
    }
}

extension NSColor {
    convenience init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(srgbRed: CGFloat((v >> 16) & 0xFF) / 255,
                  green: CGFloat((v >> 8) & 0xFF) / 255,
                  blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }
}
