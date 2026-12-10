#!/bin/zsh
# Start Steam in the bottle (Bannerlord.exe needs it running) and wait until it has logged on.
# Usage: scripts/steam.sh
set -euo pipefail
source "${0:A:h}/common.sh"
CONN="$DRIVE_C/Program Files (x86)/Steam/logs/connection_log.txt"
mkdir -p "$LOG_DIR"

if steam_running; then echo "Steam is already running."; exit 0; fi
t0=$(date +%s)
nohup "$CX_BIN/cxstart" --bottle "$BOTTLE_NAME" --no-gui -- 'C:\Program Files (x86)\Steam\steam.exe' \
  >"$LOG_DIR/steam-stdout.txt" 2>&1 &
echo -n "Waiting for Steam to log on"
for i in {1..80}; do
  if [[ -f "$CONN" && $(stat -f %m "$CONN") -gt $t0 ]] && tail -3 "$CONN" | grep -q 'Logged On'; then
    echo " - done."; exit 0
  fi
  echo -n .; sleep 3
done
echo " - no logon after 4 minutes; check the Steam window (it may want you to sign in)." >&2
exit 1
