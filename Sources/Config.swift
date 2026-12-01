import Foundation

struct AgentBarConfig: Codable {
    var controlStripTitle: String?
    var buttons: [ButtonConfig]
}

struct ButtonConfig: Codable {
    var title: String
    var color: String?      // hex, e.g. "#2E7D32"
    var width: Double?
    var action: ButtonAction
    /// For multi-step prompts (several questions): move to the next step after tapping.
    var advance: Bool?
}

/// type = "key"   -> press `key` (or each of `keys` in order) with optional `modifiers`
/// type = "text"  -> type `text`, then Return if `pressReturn` is true
/// type = "shell" -> run `command` with zsh
/// type = "label" -> not a button, just shows `title` as text
struct ButtonAction: Codable {
    var type: String
    var key: String?
    /// Optional sequence of keys pressed one after another, e.g. ["3", "return"].
    var keys: [String]?
    var modifiers: [String]?
    var text: String?
    var pressReturn: Bool?
    var command: String?
}

enum ConfigStore {
    static let dir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/agentbar")
    static let url = dir.appendingPathComponent("config.json")

    static let defaultJSON = """
    {
      "controlStripTitle": "🤖",
      "buttons": [
        { "title": "✅ 1 Yes",    "color": "#2E7D32", "width": 110, "action": { "type": "key", "key": "1" } },
        { "title": "⏩ 2 Always", "color": "#1565C0", "width": 120, "action": { "type": "key", "key": "2" } },
        { "title": "✋ 3 No",     "color": "#C62828", "width": 100, "action": { "type": "key", "key": "3" } }
      ]
    }
    """

    static func load() -> (AgentBarConfig, String?) {
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            try? defaultJSON.write(to: url, atomically: true, encoding: .utf8)
        }
        do {
            let data = try Data(contentsOf: url)
            return (try JSONDecoder().decode(AgentBarConfig.self, from: data), nil)
        } catch {
            let fallback = try! JSONDecoder().decode(AgentBarConfig.self, from: Data(defaultJSON.utf8))
            return (fallback, "Could not read \(url.path): \(error.localizedDescription)")
        }
    }
}
