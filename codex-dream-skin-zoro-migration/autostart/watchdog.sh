#!/bin/bash

set -u

ROOT="$HOME/.codex/codex-dream-skin-autostart"
ENGINE="$HOME/.codex/codex-dream-skin-studio"
START="$ENGINE/scripts/start-dream-skin-macos.sh"
DISABLED="$ROOT/disabled"
LOG="$ROOT/watchdog.log"
PORT=9341
GRACE_SECONDS=12
RETRY_SECONDS=90

mkdir -p "$ROOT"
chmod 700 "$ROOT"

log() {
  printf '%s %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*" >> "$LOG"
}

rotate_log() {
  local bytes=0
  [ -f "$LOG" ] || return 0
  bytes="$(stat -f '%z' "$LOG" 2>/dev/null || printf '0')"
  case "$bytes" in ''|*[!0-9]*) bytes=0 ;; esac
  if [ "$bytes" -gt 1048576 ]; then
    mv -f "$LOG" "$LOG.previous"
  fi
}

discover_codex_exe() {
  local app identifier executable
  for app in "/Applications/ChatGPT.app" "$HOME/Applications/ChatGPT.app" \
    "/Applications/Codex.app" "$HOME/Applications/Codex.app"; do
    [ -f "$app/Contents/Info.plist" ] || continue
    identifier="$(plutil -extract CFBundleIdentifier raw -o - "$app/Contents/Info.plist" 2>/dev/null || true)"
    [ "$identifier" = "com.openai.codex" ] || continue
    executable="$(plutil -extract CFBundleExecutable raw -o - "$app/Contents/Info.plist" 2>/dev/null || true)"
    [ -n "$executable" ] || continue
    printf '%s/Contents/MacOS/%s\n' "$app" "$executable"
    return 0
  done
  return 1
}

codex_pid() {
  local exe="$1"
  local pid command
  while read -r pid command; do
    [ -n "$pid" ] || continue
    case "$command" in
      "$exe"*) printf '%s\n' "$pid"; return 0 ;;
    esac
  done < <(ps -axo pid=,command=)
  return 1
}

injector_running() {
  ps -axo command= | grep -F -- \
    "$ENGINE/scripts/injector.mjs --watch --port $PORT --theme-dir " >/dev/null 2>&1
}

cdp_ready() {
  local pid="$1"
  local command targets
  command="$(ps -p "$pid" -o command= 2>/dev/null || true)"
  case "$command" in
    *"--remote-debugging-address=127.0.0.1"*"--remote-debugging-port=$PORT"*) ;;
    *) return 1 ;;
  esac
  targets="$(curl --noproxy '*' --silent --fail --max-time 2 \
    "http://127.0.0.1:$PORT/json/list" 2>/dev/null || true)"
  printf '%s' "$targets" | grep -F 'app://-/index.html' >/dev/null 2>&1
}

health_report() {
  local exe pid=""
  exe="$(discover_codex_exe 2>/dev/null || true)"
  [ -n "$exe" ] && pid="$(codex_pid "$exe" 2>/dev/null || true)"
  printf 'enabled=%s\n' "$([ -f "$DISABLED" ] && printf 'false' || printf 'true')"
  printf 'codex_pid=%s\n' "$pid"
  if [ -n "$pid" ] && cdp_ready "$pid"; then printf 'cdp=true\n'; else printf 'cdp=false\n'; fi
  if injector_running; then printf 'injector=true\n'; else printf 'injector=false\n'; fi
}

if [ "${1:-}" = "--check" ]; then
  health_report
  exit 0
fi

last_pid=""
first_seen=0
last_attempt=0

log "watchdog started"
while true; do
  rotate_log
  if [ -f "$DISABLED" ]; then
    last_pid=""
    first_seen=0
    sleep 10
    continue
  fi

  if [ ! -x "$START" ]; then
    log "Dream Skin engine is missing; waiting"
    sleep 60
    continue
  fi

  exe="$(discover_codex_exe 2>/dev/null || true)"
  if [ -z "$exe" ]; then
    sleep 30
    continue
  fi
  pid="$(codex_pid "$exe" 2>/dev/null || true)"
  if [ -z "$pid" ]; then
    last_pid=""
    first_seen=0
    sleep 5
    continue
  fi

  if cdp_ready "$pid" && injector_running; then
    last_pid="$pid"
    first_seen=0
    sleep 10
    continue
  fi

  now="$(date +%s)"
  if [ "$pid" != "$last_pid" ]; then
    last_pid="$pid"
    first_seen="$now"
    log "Codex $pid started without a complete skin session; waiting ${GRACE_SECONDS}s"
  fi
  if [ $((now - first_seen)) -lt "$GRACE_SECONDS" ]; then
    sleep 3
    continue
  fi
  if [ $((now - last_attempt)) -lt "$RETRY_SECONDS" ]; then
    sleep 10
    continue
  fi

  last_attempt="$now"
  log "reapplying Dream Skin to Codex $pid"
  if "$START" --port "$PORT" --restart-existing >> "$LOG" 2>&1; then
    log "Dream Skin reapplied successfully"
  else
    status=$?
    log "Dream Skin reapply failed with status $status"
  fi
  sleep 15
done
