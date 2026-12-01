import AppKit

// CLI mode: `AgentBar show|hide|reload` sends a message to the running app and exits.
// Handy for Claude Code hooks or any script.
// `AgentBar prompt` reads a Claude Code hook payload (JSON) from stdin and shows
// buttons that match that specific prompt.
let commands = ["show", "hide", "reload", "prompt"]
if CommandLine.arguments.count > 1 {
    let cmd = CommandLine.arguments[1]
    guard commands.contains(cmd) else {
        print("usage: AgentBar [\(commands.joined(separator: "|"))]")
        exit(1)
    }
    var info: [AnyHashable: Any]? = nil
    if cmd == "prompt" {
        let data = FileHandle.standardInput.readDataToEndOfFile()
        info = ["json": String(data: data, encoding: .utf8) ?? "{}"]
    }
    DistributedNotificationCenter.default().postNotificationName(
        .init("com.dhiraj.agentbar.\(cmd)"), object: nil, userInfo: info, deliverImmediately: true)
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
