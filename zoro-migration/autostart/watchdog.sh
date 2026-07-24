#!/bin/bash

# Re-apply the external theme only after Codex itself has been updated.
set -euo pipefail

ENGINE="$HOME/.codex/codex-dream-skin-studio"
STATE_DIR="$HOME/Library/Application Support/CodexDreamSkinStudio/autostart"
VERSION_FILE="$STATE_DIR/codex-bundle-version"
LOCK_DIR="$STATE_DIR/watchdog.lock"
LOG_FILE="$STATE_DIR/watchdog.log"

[ -x "$ENGINE/scripts/start-dream-skin-macos.sh" ] || exit 0
/bin/mkdir -p "$STATE_DIR"
/bin/chmod 700 "$STATE_DIR"

if ! /bin/mkdir "$LOCK_DIR" 2>/dev/null; then
  exit 0
fi
trap '/bin/rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

# Use the engine's signed-app discovery and process validation.
. "$ENGINE/scripts/common-macos.sh"
discover_codex_app

current_version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$CODEX_BUNDLE/Contents/Info.plist" 2>/dev/null || true)"
case "$current_version" in
  ''|*[!0-9.]*) exit 0 ;;
esac

if [ ! -f "$VERSION_FILE" ]; then
  /usr/bin/printf '%s\n' "$current_version" > "$VERSION_FILE"
  /bin/chmod 600 "$VERSION_FILE"
  exit 0
fi

previous_version="$(/bin/cat "$VERSION_FILE" 2>/dev/null || true)"
[ "$current_version" != "$previous_version" ] || exit 0

# Do not launch or restart Codex solely because of this periodic check.
codex_is_running || exit 0

if "$ENGINE/scripts/start-dream-skin-macos.sh" --restart-existing >> "$LOG_FILE" 2>&1; then
  /usr/bin/printf '%s\n' "$current_version" > "$VERSION_FILE"
  /bin/chmod 600 "$VERSION_FILE"
fi
