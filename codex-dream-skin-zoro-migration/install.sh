#!/bin/bash

set -euo pipefail

PACKAGE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ENGINE_SOURCE="$PACKAGE_ROOT/engine/codex-dream-skin-studio"
THEME_SOURCE="$PACKAGE_ROOT/theme"
WATCHDOG_SOURCE="$PACKAGE_ROOT/autostart/watchdog.sh"
PLIST_TEMPLATE="$PACKAGE_ROOT/autostart/com.openai.codex-dream-skin-autostart.plist.template"

DRY_RUN="false"
LOAD_AGENT="false"

usage() {
  cat <<'EOF'
Usage: ./install.sh [--dry-run] [--load-agent]

  --dry-run     Validate and print the operations without changing the Mac.
  --load-agent  Enable the update-recovery LaunchAgent after installing files.
                Close Codex before using this option.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN="true" ;;
    --load-agent) LOAD_AGENT="true" ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

run() {
  if [ "$DRY_RUN" = "true" ]; then
    printf '+'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

fail() {
  printf 'Install failed: %s\n' "$*" >&2
  exit 1
}

[ "$(/usr/bin/uname -s)" = "Darwin" ] || fail "This package supports macOS only."
[ -d "$ENGINE_SOURCE" ] || fail "Missing engine directory: $ENGINE_SOURCE"
[ -f "$THEME_SOURCE/theme.json" ] || fail "Missing theme.json"
[ -f "$THEME_SOURCE/background.jpg" ] || fail "Missing background.jpg"
[ -x "$WATCHDOG_SOURCE" ] || fail "watchdog.sh is not executable"
[ -f "$PLIST_TEMPLATE" ] || fail "Missing LaunchAgent template"
[ -f "$HOME/.codex/config.toml" ] \
  || fail "Codex has not been initialized. Start Codex once, close it, then retry."

CODEX_BUNDLE=""
for candidate in \
  "/Applications/ChatGPT.app" "$HOME/Applications/ChatGPT.app" \
  "/Applications/Codex.app" "$HOME/Applications/Codex.app"; do
  [ -f "$candidate/Contents/Info.plist" ] || continue
  identifier="$(/usr/bin/plutil -extract CFBundleIdentifier raw -o - \
    "$candidate/Contents/Info.plist" 2>/dev/null || true)"
  if [ "$identifier" = "com.openai.codex" ]; then
    CODEX_BUNDLE="$candidate"
    break
  fi
done
[ -n "$CODEX_BUNDLE" ] || fail "Could not find the official Codex app (com.openai.codex)."

STATE_ROOT="$HOME/Library/Application Support/CodexDreamSkinStudio"
ACTIVE_THEME="$STATE_ROOT/theme"
LIBRARY_THEME="$STATE_ROOT/themes/custom-1784517458680"
ENGINE_TARGET="$HOME/.codex/codex-dream-skin-studio"
AUTOSTART_ROOT="$HOME/.codex/codex-dream-skin-autostart"
WATCHDOG_TARGET="$AUTOSTART_ROOT/watchdog.sh"
PLIST_TARGET="$HOME/Library/LaunchAgents/com.openai.codex-dream-skin-autostart.plist"
LABEL="com.openai.codex-dream-skin-autostart"
DOMAIN="gui/$(/usr/bin/id -u)"
STAMP="$(/bin/date '+%Y%m%d-%H%M%S')-$$"
BACKUP_ROOT="$STATE_ROOT/migration-backups/$STAMP"

backup_if_present() {
  local source="$1"
  local name="$2"
  if [ -e "$source" ] || [ -L "$source" ]; then
    run /bin/mkdir -p "$BACKUP_ROOT"
    run /bin/mv "$source" "$BACKUP_ROOT/$name"
  fi
}

printf 'Codex bundle: %s\n' "$CODEX_BUNDLE"
printf 'Installing theme: 索隆 · 三刀流 (2560x1440)\n'

run /bin/mkdir -p "$HOME/.codex" "$STATE_ROOT/themes" "$AUTOSTART_ROOT" \
  "$HOME/Library/LaunchAgents"

backup_if_present "$ENGINE_TARGET" "codex-dream-skin-studio"
run /usr/bin/ditto "$ENGINE_SOURCE" "$ENGINE_TARGET"

backup_if_present "$ACTIVE_THEME" "active-theme"
run /usr/bin/ditto "$THEME_SOURCE" "$ACTIVE_THEME"

backup_if_present "$LIBRARY_THEME" "library-theme-custom-1784517458680"
run /usr/bin/ditto "$THEME_SOURCE" "$LIBRARY_THEME"

backup_if_present "$WATCHDOG_TARGET" "watchdog.sh"
run /bin/cp "$WATCHDOG_SOURCE" "$WATCHDOG_TARGET"
run /bin/chmod 700 "$AUTOSTART_ROOT"
run /bin/chmod 700 "$WATCHDOG_TARGET"

if [ "$DRY_RUN" = "true" ]; then
  printf '+ generate portable plist at %q from %q\n' "$PLIST_TARGET" "$PLIST_TEMPLATE"
else
  temporary_plist="$PLIST_TARGET.$$.tmp"
  /bin/cp "$PLIST_TEMPLATE" "$temporary_plist"
  /usr/bin/plutil -replace ProgramArguments.1 -string "$WATCHDOG_TARGET" "$temporary_plist"
  /usr/bin/plutil -replace StandardOutPath -string "$AUTOSTART_ROOT/launchd.log" "$temporary_plist"
  /usr/bin/plutil -replace StandardErrorPath -string "$AUTOSTART_ROOT/launchd-error.log" "$temporary_plist"
  /usr/bin/plutil -lint "$temporary_plist" >/dev/null
  /bin/chmod 600 "$temporary_plist"
  backup_if_present "$PLIST_TARGET" "com.openai.codex-dream-skin-autostart.plist"
  /bin/mv "$temporary_plist" "$PLIST_TARGET"
fi

if [ "$LOAD_AGENT" = "true" ]; then
  run /bin/rm -f "$AUTOSTART_ROOT/disabled"
  if [ "$DRY_RUN" = "true" ]; then
    printf '+ launchctl bootout %q %q  # ignored if not loaded\n' "$DOMAIN" "$PLIST_TARGET"
    printf '+ launchctl bootstrap %q %q\n' "$DOMAIN" "$PLIST_TARGET"
  else
    /bin/launchctl bootout "$DOMAIN" "$PLIST_TARGET" >/dev/null 2>&1 || true
    /bin/launchctl bootstrap "$DOMAIN" "$PLIST_TARGET"
  fi
  printf 'Automatic recovery is enabled. Start Codex normally.\n'
else
  printf 'Files installed. Automatic recovery was not loaded.\n'
  printf 'To enable it later (with Codex closed): %s --load-agent\n' "$PACKAGE_ROOT/install.sh"
fi

if [ "$DRY_RUN" = "false" ] && [ -d "$BACKUP_ROOT" ]; then
  printf 'Previous files were backed up to: %s\n' "$BACKUP_ROOT"
fi

