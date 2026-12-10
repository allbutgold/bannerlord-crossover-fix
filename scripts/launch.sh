#!/bin/zsh
# Start Bannerlord.exe directly in the CrossOver bottle (skips the TaleWorlds launcher,
# as AppleGamingWiki recommends). Have Steam open in the bottle for achievements/cloud.
#
# Usage: scripts/launch.sh [--log] [--continue] [--no-watchdog] [--hud]
#   --log       write a CrossOver log (+seh,+loaddll,+process) and DXMT's own log to logs/
#   --continue  pass /continuegame: load the save named LatestSaveGameName in
#               BannerlordConfig.txt (the last one you saved) straight away
#   --hud       show Apple's Metal performance HUD (FPS, frame time) in the game window.
#               Use it instead of the game's own benchmark, which hangs on DXMT.
#   --no-watchdog  don't start the crash watchdog, so winedbg can attach (scripts/backtrace.sh)
set -euo pipefail
source "${0:A:h}/common.sh"

log=0 cont=0 nowd=0 hud=0
for a in "$@"; do
  case $a in
    --log) log=1 ;; --continue) cont=1 ;; --no-watchdog) nowd=1 ;; --hud) hud=1 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

game_running && { echo "Bannerlord is already running." >&2; exit 1; }

# After a crash or force quit the game asks "Safe Mode?" on the next start. Skip that prompt.
if grep -q '^safely_exited = 0' "$CONFIGS/engine_config.txt" 2>/dev/null; then
  "${0:A:h}/options.sh" clear-safe-mode
fi

args=(/singleplayer "$MODULES")
(( cont )) && args+=(/continuegame)
# The game starts Watchdog.exe as its debugger; it blocks winedbg from attaching.
(( nowd )) && args+=(/no_watchdog)

if (( hud )); then
  export MTL_HUD_ENABLED=1
fi

if (( log )); then
  mkdir -p "$LOG_DIR"
  stamp="$(date +%Y%m%d-%H%M%S)"
  export CX_LOG="$LOG_DIR/cx-$stamp.log"
  export WINEDEBUG='+seh,+loaddll,+process'
  export DXMT_LOG_LEVEL=info
  export DXMT_LOG_PATH="Z:${LOG_DIR//\//\\}"
  echo "CrossOver log: $CX_LOG"
fi

exec "$CX_BIN/cxstart" --bottle "$BOTTLE_NAME" --no-gui --workdir "$BIN_WIN" -- \
  "$BIN_WIN\\Bannerlord.exe" "${args[@]}"
