import AppKit
import ApplicationServices
import CoreGraphics

enum Log {
    static let url = ConfigStore.dir.appendingPathComponent("agentbar.log")
    static func write(_ line: String) {
        let entry = "\(ISO8601DateFormatter().string(from: Date())) \(line)\n"
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(Data(entry.utf8)); try? h.close()
        } else {
            try? entry.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

enum Actions {
    static func perform(_ action: ButtonAction) {
        switch action.type {
        case "key":
            var sequence = action.keys ?? []
            if sequence.isEmpty, let key = action.key { sequence = [key] }
            Log.write("tap keys=\(sequence) accessibilityTrusted=\(AXIsProcessTrusted()) frontApp=\(NSWorkspace.shared.frontmostApplication?.localizedName ?? "?")")
            pressSequence(sequence, modifiers: action.modifiers ?? [])
        case "text":
            if let text = action.text { typeText(text) }
            if action.pressReturn == true { pressKey("return", modifiers: []) }
        case "shell":
            if let cmd = action.command { runShell(cmd) }
        case "label":
            break
        default:
            NSLog("AgentBar: unknown action type \(action.type)")
        }
    }

    static let keyCodes: [String: CGKeyCode] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9,
        "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17,
        "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "=": 24, "9": 25, "7": 26,
        "-": 27, "8": 28, "0": 29, "]": 30, "o": 31, "u": 32, "[": 33, "i": 34, "p": 35,
        "return": 36, "enter": 36, "l": 37, "j": 38, "'": 39, "k": 40, ";": 41, "\\": 42,
        ",": 43, "/": 44, "n": 45, "m": 46, ".": 47, "tab": 48, "space": 49, "`": 50,
        "delete": 51, "backspace": 51, "escape": 53, "esc": 53,
        "left": 123, "right": 124, "down": 125, "up": 126,
    ]

    /// Press keys one by one with a short pause so terminal UIs can redraw between them.
    static func pressSequence(_ keys: [String], modifiers: [String]) {
        for (i, key) in keys.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08 * Double(i)) {
                pressKey(key, modifiers: modifiers)
            }
        }
    }

    static func pressKey(_ key: String, modifiers: [String]) {
        guard let code = keyCodes[key.lowercased()] else {
            NSLog("AgentBar: unknown key \(key)"); return
        }
        var flags = CGEventFlags()
        for m in modifiers {
            switch m.lowercased() {
            case "cmd", "command": flags.insert(.maskCommand)
            case "shift": flags.insert(.maskShift)
            case "ctrl", "control": flags.insert(.maskControl)
            case "opt", "option", "alt": flags.insert(.maskAlternate)
            default: break
            }
        }
        let src = CGEventSource(stateID: .hidSystemState)
        for down in [true, false] {
            let ev = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: down)
            ev?.flags = flags
            ev?.post(tap: .cghidEventTap)
        }
    }

    static func typeText(_ text: String) {
        let src = CGEventSource(stateID: .hidSystemState)
        for ch in text {
            let units = Array(String(ch).utf16)
            for down in [true, false] {
                let ev = CGEvent(keyboardEventSource: src, virtualKey: 0, keyDown: down)
                ev?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                ev?.post(tap: .cghidEventTap)
            }
        }
    }

    static func runShell(_ command: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        p.arguments = ["-lc", command]
        do { try p.run() } catch { NSLog("AgentBar: shell failed \(error)") }
    }
}
