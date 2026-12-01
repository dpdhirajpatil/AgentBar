#!/bin/zsh
# Add AgentBar hooks to Claude Code user settings (~/.claude/settings.json).
# Merges with existing settings, keeps a backup, and is safe to re-run (no duplicates).
set -euo pipefail
command -v jq >/dev/null || { echo "jq is required: brew install jq"; exit 1; }

SETTINGS=~/.claude/settings.json
BIN='~/Applications/AgentBar.app/Contents/MacOS/AgentBar'
PROMPT_CMD="$BIN prompt >/dev/null 2>&1 || true"
HIDE_CMD="$BIN hide >/dev/null 2>&1 || true"

mkdir -p ~/.claude
[[ -f $SETTINGS ]] || echo '{}' > $SETTINGS
cp $SETTINGS "$SETTINGS.bak-agentbar-$(date +%Y%m%d%H%M%S)"

jq --arg p "$PROMPT_CMD" --arg h "$HIDE_CMD" '
  def strip: map(select((.hooks // []) | all(.command | test("AgentBar.app/Contents/MacOS/AgentBar") | not)));
  .hooks = (.hooks // {}) |
  .hooks.PermissionRequest = ((.hooks.PermissionRequest // []) | strip) + [{"hooks":[{"type":"command","command":$p,"async":true}]}] |
  .hooks.PreToolUse        = ((.hooks.PreToolUse        // []) | strip) + [{"matcher":"AskUserQuestion","hooks":[{"type":"command","command":$p,"async":true}]}] |
  .hooks.PostToolUse       = ((.hooks.PostToolUse       // []) | strip) + [{"hooks":[{"type":"command","command":$h,"async":true}]}] |
  .hooks.Stop              = ((.hooks.Stop              // []) | strip) + [{"hooks":[{"type":"command","command":$h,"async":true}]}]
' "$SETTINGS" > "$SETTINGS.tmp" && mv "$SETTINGS.tmp" "$SETTINGS"

echo "✓ Claude Code hooks installed in $SETTINGS (backup saved next to it)"
