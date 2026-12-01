import AppKit
import ApplicationServices
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: TouchBarController!
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let (config, error) = ConfigStore.load()
        controller = TouchBarController(config: config)
        controller.install()
        setupMenuBar()
        listenForCommands()
        requestAccessibilityIfNeeded()
        Log.write("launched accessibilityTrusted=\(AXIsProcessTrusted())")
        if let error { alert(error) }
    }

    // MARK: Menu bar (reload / edit config / login item / quit)
    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "🤖"
        let menu = NSMenu()
        menu.addItem(withTitle: "Show Touch Bar Buttons", action: #selector(showBar), keyEquivalent: "")
        menu.addItem(withTitle: "Reload Config", action: #selector(reload), keyEquivalent: "r")
        menu.addItem(withTitle: "Open Config…", action: #selector(openConfig), keyEquivalent: ",")
        let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit AgentBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.items.forEach { if $0.action != #selector(NSApplication.terminate(_:)) { $0.target = self } }
        statusItem.menu = menu
    }

    @objc private func showBar() { controller.show() }

    @objc private func reload() {
        let (config, error) = ConfigStore.load()
        if let error { alert(error); return }
        controller.update(config: config)
    }

    @objc private func openConfig() { NSWorkspace.shared.open(ConfigStore.url) }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister(); sender.state = .off
            } else {
                try SMAppService.mainApp.register(); sender.state = .on
            }
        } catch { alert("Launch at Login failed: \(error.localizedDescription)") }
    }

    // MARK: Commands from CLI / hooks
    private func listenForCommands() {
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(forName: .init("com.dhiraj.agentbar.show"), object: nil, queue: .main) { [weak self] _ in
            self?.controller.show()
        }
        dnc.addObserver(forName: .init("com.dhiraj.agentbar.hide"), object: nil, queue: .main) { [weak self] _ in
            self?.controller.hide()
        }
        dnc.addObserver(forName: .init("com.dhiraj.agentbar.reload"), object: nil, queue: .main) { [weak self] _ in
            self?.reload()
        }
        dnc.addObserver(forName: .init("com.dhiraj.agentbar.prompt"), object: nil, queue: .main) { [weak self] note in
            let json = note.userInfo?["json"] as? String ?? "{}"
            // Keep the last payload around to make tuning easier.
            try? json.write(to: ConfigStore.dir.appendingPathComponent("last-prompt.json"),
                            atomically: true, encoding: .utf8)
            if let steps = PromptParser.steps(fromHookJSON: json) {
                self?.controller.present(steps: steps)
            } else {
                self?.controller.show()
            }
        }
    }

    // Sending keystrokes to other apps requires Accessibility permission.
    private func requestAccessibilityIfNeeded() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
    }

    private func alert(_ text: String) {
        let a = NSAlert()
        a.messageText = "AgentBar"
        a.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        a.runModal()
    }
}
