#!/bin/zsh
# Build AgentBar.app and (with --install) copy it to ~/Applications and launch it.
set -euo pipefail
cd "${0:A:h}"
APP=build/AgentBar.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Resources/Info.plist "$APP/Contents/Info.plist"
swiftc -O -swift-version 5 \
  -import-objc-header Sources/Bridging.h \
  -framework AppKit -framework ServiceManagement \
  Sources/*.swift -o "$APP/Contents/MacOS/AgentBar"
# Sign with the local self-signed certificate if present, so macOS keeps the
# Accessibility permission across rebuilds. Falls back to ad-hoc signing.
IDENTITY="AgentBar Local Signing"
if security find-certificate -c "$IDENTITY" >/dev/null 2>&1; then
  codesign --force --sign "$IDENTITY" --identifier com.dhiraj.agentbar "$APP"
else
  echo "warning: '$IDENTITY' certificate not found, using ad-hoc signing (Accessibility must be re-granted after each rebuild)"
  codesign --force --sign - --identifier com.dhiraj.agentbar "$APP"
fi
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x AgentBar 2>/dev/null || true
  mkdir -p ~/Applications
  rm -rf ~/Applications/AgentBar.app
  cp -R "$APP" ~/Applications/
  open ~/Applications/AgentBar.app
  echo "Installed to ~/Applications/AgentBar.app and launched"
fi
