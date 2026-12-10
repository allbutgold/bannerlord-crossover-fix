#!/bin/zsh
# Dump the call stacks of every thread of a running (e.g. frozen) Bannerlord.exe with winedbg.
# The game must have been started with scripts/launch.sh --no-watchdog: otherwise its
# Watchdog.exe is already attached as debugger and winedbg can't attach.
#
# Usage: scripts/backtrace.sh [output-file]     (default: logs/backtrace-<time>.txt)
set -euo pipefail
source "${0:A:h}/common.sh"
mkdir -p "$LOG_DIR"
out="${1:-$LOG_DIR/backtrace-$(date +%Y%m%d-%H%M%S).txt}"

# Find the Windows process id of Bannerlord.exe.
wpid=$("$CX_BIN/wine" --bottle "$BOTTLE_NAME" winedbg --command 'info proc' 2>/dev/null \
  | awk 'tolower($0) ~ /bannerlord\.exe/ {print $1; exit}')
[[ -n "$wpid" ]] || { echo "Bannerlord.exe is not running in the bottle." >&2; exit 1; }
echo "Bannerlord.exe wpid=0x$wpid -> $out"

"$CX_BIN/wine" --bottle "$BOTTLE_NAME" winedbg --command 'bt all' "0x$wpid" >"$out" 2>&1 || true
echo "$(grep -c '^Backtracing' "$out" || true) threads written."
