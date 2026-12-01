import Foundation

/// Turns a Claude Code hook payload into Touch Bar button steps.
/// Each step is one row of buttons (one per question for AskUserQuestion).
enum PromptParser {
    private static let palette = ["#1565C0", "#6A1B9A", "#00838F", "#EF6C00", "#AD1457", "#2E7D32"]
    private static let maxLabel = 14

    static func steps(fromHookJSON json: String) -> [[ButtonConfig]]? {
        guard let obj = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] else {
            return nil
        }
        let tool = obj["tool_name"] as? String ?? ""
        let input = obj["tool_input"] as? [String: Any] ?? [:]

        switch tool {
        case "AskUserQuestion":
            return questionSteps(input)
        case "ExitPlanMode":
            return [planApprovalButtons()]
        case "":
            return nil
        default:
            return [permissionButtons(tool: tool)]
        }
    }

    // MARK: Permission prompt: Yes / (Always) / No

    private static func permissionButtons(tool: String) -> [ButtonConfig] {
        var b: [ButtonConfig] = [label(shortTool(tool))]
        b.append(button("✅ 1 Yes", "#2E7D32", key: "1"))
        // Claude Code's hook data doesn't reliably say whether "Yes, don't ask again"
        // is offered, so always show it. On a 2-option prompt, "2" just means No.
        b.append(button("⏩ 2 Always", "#1565C0", key: "2"))
        // Esc always means "No" in the prompt, regardless of how many options it has.
        b.append(button("✋ No", "#C62828", key: "escape"))
        return b
    }

    // MARK: Plan approval: options are numbered, Esc keeps planning

    private static func planApprovalButtons() -> [ButtonConfig] {
        [label("Plan"),
         button("1", "#2E7D32", key: "1"),
         button("2", "#1565C0", key: "2"),
         button("3", "#6A1B9A", key: "3"),
         button("✋ Esc", "#C62828", key: "escape")]
    }

    // MARK: AskUserQuestion: one row per question, one button per option

    private static func questionSteps(_ input: [String: Any]) -> [[ButtonConfig]]? {
        let questions = input["questions"] as? [[String: Any]] ?? []
        guard !questions.isEmpty else { return nil }
        let multiQuestion = questions.count > 1
        var steps: [[ButtonConfig]] = []
        var anyMulti = false

        for (qi, q) in questions.enumerated() {
            let options = q["options"] as? [[String: Any]] ?? []
            let multi = q["multiSelect"] as? Bool ?? false
            anyMulti = anyMulti || multi
            var row: [ButtonConfig] = []

            let header = (q["header"] as? String) ?? "Q\(qi + 1)"
            row.append(label(multiQuestion ? "\(qi + 1)/\(questions.count) \(shorten(header))" : shorten(header)))

            for (i, opt) in options.enumerated() {
                let text = shorten(opt["label"] as? String ?? "Option \(i + 1)")
                // Single-select: picking an option moves Claude Code to the next question.
                // The number key only highlights an option; Enter confirms it.
                row.append(button("\(i + 1) \(text)", palette[i % palette.count],
                                  keys: [String(i + 1), "return"], advance: !multi))
            }
            // Claude Code always appends an "Other" (type your own answer) option.
            row.append(button("✏️ Other", "#455A64", keys: [String(options.count + 1), "return"]))
            if multi {
                row.append(button("Next →", "#37474F", key: "right", advance: true))
            }
            steps.append(row)
        }

        // With several questions (or multi-select) Claude Code ends on a review/submit screen.
        if multiQuestion || anyMulti {
            steps.append([label("Review"),
                          button("✅ Submit", "#2E7D32", key: "return"),
                          button("✋ Cancel", "#C62828", key: "escape")])
        }
        return steps
    }

    // MARK: Helpers

    private static func button(_ title: String, _ color: String, key: String,
                               advance: Bool = false) -> ButtonConfig {
        button(title, color, keys: [key], advance: advance)
    }

    private static func button(_ title: String, _ color: String, keys: [String],
                               advance: Bool = false) -> ButtonConfig {
        ButtonConfig(title: title, color: color, width: nil,
                     action: ButtonAction(type: "key", keys: keys), advance: advance)
    }

    private static func label(_ text: String) -> ButtonConfig {
        ButtonConfig(title: text, color: nil, width: nil, action: ButtonAction(type: "label"), advance: nil)
    }

    private static func shorten(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.count <= maxLabel ? t : String(t.prefix(maxLabel - 1)) + "…"
    }

    private static func shortTool(_ tool: String) -> String {
        // mcp__server__tool -> tool
        if tool.hasPrefix("mcp__"), let last = tool.split(separator: "_").last { return shorten(String(last)) }
        return shorten(tool)
    }
}
