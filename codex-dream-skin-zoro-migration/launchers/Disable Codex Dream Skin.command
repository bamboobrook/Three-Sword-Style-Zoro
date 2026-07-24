#!/bin/bash

set -euo pipefail

ROOT="$HOME/.codex/codex-dream-skin-autostart"
PLIST="$HOME/Library/LaunchAgents/com.openai.codex-dream-skin-autostart.plist"
DOMAIN="gui/$(id -u)"

mkdir -p "$ROOT"
touch "$ROOT/disabled"
launchctl bootout "$DOMAIN" "$PLIST" >/dev/null 2>&1 || true
printf 'Dream Skin automatic recovery is disabled. Theme files were not removed.\n'

