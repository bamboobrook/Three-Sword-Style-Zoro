#!/bin/bash

set -euo pipefail

ROOT="$HOME/.codex/codex-dream-skin-autostart"
PLIST="$HOME/Library/LaunchAgents/com.openai.codex-dream-skin-autostart.plist"
DOMAIN="gui/$(/usr/bin/id -u)"

/bin/mkdir -p "$ROOT"
/usr/bin/touch "$ROOT/disabled"
/bin/launchctl bootout "$DOMAIN" "$PLIST" >/dev/null 2>&1 || true
/bin/rm -f "$PLIST" "$ROOT/watchdog.sh"

printf 'Dream Skin automatic recovery has been disabled and removed.\n'
printf 'The installed theme and engine were left in place.\n'

