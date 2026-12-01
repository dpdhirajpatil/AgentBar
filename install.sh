#!/bin/zsh
# One-command setup for AgentBar on a fresh Mac.
set -euo pipefail
cd "${0:A:h}"

echo "→ Checking requirements"
xcode-select -p >/dev/null 2>&1 || { echo "Install Xcode Command Line Tools first: xcode-select --install"; exit 1; }
command -v jq >/dev/null || { echo "jq is required: brew install jq"; exit 1; }

echo "→ Signing certificate"
./scripts/create-signing-cert.sh

echo "→ Default button config"
mkdir -p ~/.config/agentbar
if [[ ! -f ~/.config/agentbar/config.json ]]; then
  cp config/default-config.json ~/.config/agentbar/config.json
  echo "✓ Copied config/default-config.json to ~/.config/agentbar/config.json"
else
  echo "✓ Keeping existing ~/.config/agentbar/config.json"
fi

echo "→ Building and installing AgentBar"
./build.sh --install

echo "→ Claude Code hooks"
./scripts/install-claude-hooks.sh

echo "→ Accessibility permission"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
cat <<MSG

Almost done. In System Settings → Privacy & Security → Accessibility:
  turn ON "AgentBar" (or click + and add ~/Applications/AgentBar.app).
Then: menu bar 🤖 → Launch at Login (optional), and restart Claude Code.

Check it worked:  tail ~/.config/agentbar/agentbar.log  →  accessibilityTrusted=true
MSG
