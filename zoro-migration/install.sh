#!/bin/bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd -P)"
ENGINE_SOURCE="$ROOT/engine"
THEME_SOURCE="$ROOT/theme"
AUTOSTART_SOURCE="$ROOT/autostart"
ENGINE_DEST="$HOME/.codex/codex-dream-skin-studio"
ENGINE_STAGE="$ENGINE_DEST.installing.$$"
ENGINE_BACKUP="$ENGINE_DEST.backup-$(/bin/date '+%Y%m%d%H%M%S')"
STATE_ROOT="$HOME/Library/Application Support/CodexDreamSkinStudio"
AUTOSTART_DIR="$STATE_ROOT/autostart"
AGENT_LABEL="com.openai.codex-dream-skin-update-watchdog"
AGENT_DEST="$HOME/Library/LaunchAgents/$AGENT_LABEL.plist"
LOAD_AGENT=false

if [ "${1:-}" = "--load-agent" ]; then
  LOAD_AGENT=true
elif [ "$#" -ne 0 ]; then
  printf 'Usage: %s [--load-agent]\n' "$0" >&2
  exit 2
fi

[ -d "$ENGINE_SOURCE" ] || { printf 'Missing engine directory: %s\n' "$ENGINE_SOURCE" >&2; exit 1; }
[ -f "$THEME_SOURCE/background.jpg" ] || { printf 'Missing background image.\n' >&2; exit 1; }
[ -f "$THEME_SOURCE/theme.json" ] || { printf 'Missing theme metadata.\n' >&2; exit 1; }

/bin/mkdir -p "$HOME/.codex" "$STATE_ROOT" "$AUTOSTART_DIR" "$HOME/Library/LaunchAgents"
/bin/rm -rf "$ENGINE_STAGE"
/bin/mkdir -p "$ENGINE_STAGE"
/usr/bin/rsync -a --delete --exclude '.git/' "$ENGINE_SOURCE/" "$ENGINE_STAGE/"
/bin/chmod 700 "$ENGINE_STAGE"/*.command "$ENGINE_STAGE"/scripts/*.sh 2>/dev/null || true
if [ -e "$ENGINE_DEST" ]; then
  /bin/mv "$ENGINE_DEST" "$ENGINE_BACKUP"
fi
if ! /bin/mv "$ENGINE_STAGE" "$ENGINE_DEST"; then
  [ ! -e "$ENGINE_BACKUP" ] || /bin/mv "$ENGINE_BACKUP" "$ENGINE_DEST"
  printf 'Could not activate the new theme engine; restored the prior engine.\n' >&2
  exit 1
fi
/bin/chmod 700 "$ENGINE_DEST"/*.command "$ENGINE_DEST"/scripts/*.sh 2>/dev/null || true
/bin/cp -f "$THEME_SOURCE/background.jpg" "$STATE_ROOT/zoro-three-sword-style.jpg"
/bin/chmod 600 "$STATE_ROOT/zoro-three-sword-style.jpg"

# Stage the selected image without starting or restarting Codex.
"$ENGINE_DEST/scripts/load-image-theme-macos.sh" \
  --file "$STATE_ROOT/zoro-three-sword-style.jpg" \
  --name "索隆 · 三刀流" \
  --appearance dark --safe-area left --task-mode ambient \
  --focus-x 0.76 --focus-y 0.48 --no-apply

/bin/cp -f "$AUTOSTART_SOURCE/watchdog.sh" "$AUTOSTART_DIR/watchdog.sh"
/bin/chmod 700 "$AUTOSTART_DIR/watchdog.sh"
/usr/bin/sed \
  -e "s|__WATCHDOG_PATH__|$AUTOSTART_DIR/watchdog.sh|" \
  -e "s|__LOG_PATH__|$AUTOSTART_DIR/watchdog.log|" \
  "$AUTOSTART_SOURCE/$AGENT_LABEL.plist" > "$AGENT_DEST"
/usr/libexec/PlistBuddy -c 'Print :Label' "$AGENT_DEST" >/dev/null

# Record the installed bundle version as baseline so regular launches are untouched.
. "$ENGINE_DEST/scripts/common-macos.sh"
discover_codex_app
bundle_version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$CODEX_BUNDLE/Contents/Info.plist")"
/usr/bin/printf '%s\n' "$bundle_version" > "$AUTOSTART_DIR/codex-bundle-version"
/bin/chmod 600 "$AUTOSTART_DIR/codex-bundle-version"

if [ "$LOAD_AGENT" = true ]; then
  /bin/launchctl bootout "gui/$(/usr/bin/id -u)/$AGENT_LABEL" 2>/dev/null || true
  /bin/launchctl bootstrap "gui/$(/usr/bin/id -u)" "$AGENT_DEST"
fi

printf '索隆 · 三刀流 is staged. Restart/apply Codex separately to make it live.\n'
