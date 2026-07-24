#!/bin/bash

set -euo pipefail

ROOT="$HOME/.codex/codex-dream-skin-autostart"
PLIST="$HOME/Library/LaunchAgents/com.openai.codex-dream-skin-autostart.plist"
DOMAIN="gui/$(id -u)"
LABEL="$DOMAIN/com.openai.codex-dream-skin-autostart"

rm -f "$ROOT/disabled"
launchctl bootstrap "$DOMAIN" "$PLIST" >/dev/null 2>&1 || true
launchctl kickstart -k "$LABEL"
printf 'Dream Skin automatic recovery is enabled.\n'

