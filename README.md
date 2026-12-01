# AgentBar

Custom MacBook Touch Bar buttons for approving Claude Code (or any agent) prompts with one tap, and for any other shortcut you want on the Touch Bar.

- **Approval prompts** show the tool name and `✅ 1 Yes` · `⏩ 2 Always` · `✋ No`.
- **Claude's multiple-choice questions** show one button per option (2, 3 or 4), plus `✏️ Other`, with labels shortened to fit.
- Buttons pop up automatically through Claude Code hooks and hide again when the prompt is answered.
- A 🤖 icon in the Control Strip opens your own buttons from a JSON config at any time.
- Works with Claude Code in Terminal and VS Code, including the VS Code extension.

```
┌───┬──────────────────────────────────────────────────────────────────────────┐
│ ✕ │ Database  [1 PostgreSQL] [2 MySQL] [3 SQLite (emb…] [4 MongoDB] [✏️ Other] │
└───┴──────────────────────────────────────────────────────────────────────────┘
┌───┬───────────────────────────────────────────────┐
│ ✕ │ Bash   [✅ 1 Yes] [⏩ 2 Always] [✋ No]          │
└───┴───────────────────────────────────────────────┘
```

No third-party apps. It is a small native Swift app.

## Install (fresh Mac)

Requirements: a MacBook with a Touch Bar, Xcode Command Line Tools (`xcode-select --install`), and `jq` (`brew install jq`).

```sh
git clone https://github.com/dpdhirajpatil/AgentBar.git ~/AgentBar
cd ~/AgentBar
./install.sh
```

`install.sh` does the following:
1. Creates a free, local, self-signed code-signing certificate, **AgentBar Local Signing**, in your login keychain (`scripts/create-signing-cert.sh`).
2. Copies the default buttons to `~/.config/agentbar/config.json`, unless you already have a config.
3. Builds the app and installs it to `~/Applications/AgentBar.app`, then launches it (`build.sh --install`).
4. Adds the Claude Code hooks to `~/.claude/settings.json`. It merges with your existing settings and saves a backup (`scripts/install-claude-hooks.sh`).
5. Opens **System Settings → Privacy & Security → Accessibility**.

Then:
- Turn on **AgentBar** in the Accessibility list. It needs this to press keys for you. If it isn't listed, click **+** and add `~/Applications/AgentBar.app`.
- Optional: menu bar 🤖 → **Launch at Login**.
- Restart Claude Code, or open `/hooks` once, so it loads the hooks.

To check that it worked, run `tail ~/.config/agentbar/agentbar.log`. It should show `accessibilityTrusted=true`.

## How it works

| Piece | What it does |
|---|---|
| Control Strip 🤖 | Private AppKit/DFRFoundation APIs (the same ones MTMR and Pock use) add a Control Strip item and a "system modal" Touch Bar that works in every app. |
| Key presses | `CGEvent` keyboard events are sent to the frontmost app, which is why Accessibility permission is needed. |
| Claude Code hooks | `PermissionRequest` and `PreToolUse` (matcher `AskUserQuestion`) pipe the hook JSON to `AgentBar prompt`. `PostToolUse` and `Stop` run `AgentBar hide`. |
| Prompt parsing | `Sources/PromptParser.swift` builds buttons for the exact prompt it receives. |

Hook commands it installs:

```json
"PermissionRequest": [{ "hooks": [{ "type": "command", "command": "~/Applications/AgentBar.app/Contents/MacOS/AgentBar prompt >/dev/null 2>&1 || true", "async": true }] }],
"PreToolUse":        [{ "matcher": "AskUserQuestion", "hooks": [{ "type": "command", "command": "…/AgentBar prompt …", "async": true }] }],
"PostToolUse":       [{ "hooks": [{ "type": "command", "command": "…/AgentBar hide …", "async": true }] }],
"Stop":              [{ "hooks": [{ "type": "command", "command": "…/AgentBar hide …", "async": true }] }]
```

### Key behaviour (learned the hard way)
- **Approval prompt:** a number key selects and submits. `No` sends **Esc**, so it rejects whether the prompt has 2 or 3 options.
- **Question dialog:** a number key only *highlights* an option, so option buttons press **number, then Enter**.
- Claude Code's hook data doesn't reliably say whether "Yes, don't ask again" is offered, so `⏩ 2 Always` is always shown. On a 2-option prompt, 2 means No.
- Not yet verified: multi-question prompts, multi-select (uses `→` to move to the next question) and plan approval. Check `~/.config/agentbar/last-prompt.json` to see what the hook sent.

## Your own buttons: `~/.config/agentbar/config.json`

These buttons appear when you tap 🤖 in the Control Strip. After editing, choose menu bar 🤖 → **Reload Config**, or run `AgentBar reload`.

```json
{ "title": "✅ Yes",    "color": "#2E7D32", "width": 110, "action": { "type": "key", "key": "1" } }
{ "title": "🧪 Tests",  "color": "#6A1B9A", "action": { "type": "text", "text": "run the tests", "pressReturn": true } }
{ "title": "⏹ Stop",    "action": { "type": "key", "key": "c", "modifiers": ["ctrl"] } }
{ "title": "Pick 3",    "action": { "type": "key", "keys": ["3", "return"] } }
{ "title": "🚀 Deploy", "action": { "type": "shell", "command": "open -a Terminal ~/Projects" } }
```

| Action type | Fields |
|---|---|
| `key` | `key`, or `keys` for a sequence (a–z, 0–9, return, escape, tab, space, delete, up/down/left/right, punctuation), plus optional `modifiers` (`cmd`, `shift`, `ctrl`, `option`) |
| `text` | `text`, and optional `"pressReturn": true` |
| `shell` | `command` (run with `zsh -lc`) |
| `label` | `title` is shown as plain text, not a button |

## CLI

```sh
B=~/Applications/AgentBar.app/Contents/MacOS/AgentBar
$B show      # show your config buttons
$B hide      # hide the Touch Bar buttons
$B reload    # reload config.json
echo '<hook json>' | $B prompt   # show buttons for a Claude Code hook payload
```

## Development

```sh
./build.sh            # build into build/AgentBar.app
./build.sh --install  # build, copy to ~/Applications, relaunch
```

| File | Purpose |
|---|---|
| `Sources/TouchBarController.swift` | Control Strip item, button rows, multi-step prompts |
| `Sources/PromptParser.swift` | Hook JSON → buttons |
| `Sources/Actions.swift` | Key, text and shell actions; tap log |
| `Sources/Config.swift` | Config format and default buttons |
| `Sources/AppDelegate.swift` | Menu bar menu, CLI messages, Accessibility prompt |
| `Sources/Bridging.h` | Private Touch Bar API declarations |

## Troubleshooting

| Symptom | Fix |
|---|---|
| Buttons appear but taps do nothing | `tail ~/.config/agentbar/agentbar.log`. If it shows `accessibilityTrusted=false`, turn AgentBar on in Accessibility. If the certificate was missing, the build was signed ad-hoc and the permission resets on every rebuild. Run `scripts/create-signing-cert.sh`, rebuild, then run `tccutil reset Accessibility com.dhiraj.agentbar` and grant it again. |
| Buttons don't pop up for prompts | Restart Claude Code or open `/hooks`. Check `jq .hooks ~/.claude/settings.json`. |
| A question picks the wrong option | Check `~/.config/agentbar/last-prompt.json` and adjust `Sources/PromptParser.swift`. |
| A future macOS update breaks the Touch Bar | The private Touch Bar APIs may have changed. The selectors used are listed in `Sources/Bridging.h`. |

## Uninstall

```sh
pkill -x AgentBar; rm -rf ~/Applications/AgentBar.app ~/.config/agentbar
# Remove the AgentBar entries from "hooks" in ~/.claude/settings.json (or restore a .bak-agentbar-* backup)
# Delete the "AgentBar Local Signing" certificate in Keychain Access → login → My Certificates
```
