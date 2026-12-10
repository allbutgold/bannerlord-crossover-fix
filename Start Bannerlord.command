#!/bin/zsh
# Double-click in Finder to play: starts Steam in the bottle if needed, then the game.
cd "${0:A:h}"
scripts/steam.sh || { read -k1 -s "?Press any key to close this window."; exit 1; }
log="${TMPDIR:-/tmp}/bottled-bannerlord-launch.log"
nohup scripts/launch.sh >"$log" 2>&1 &   # detached: closing this window won't close the game
sleep 3
if ! kill -0 $! 2>/dev/null && ! grep -q 'already running' "$log"; then
  cat "$log"; read -k1 -s "?Press any key to close this window."; exit 1
fi
grep -q 'already running' "$log" && echo "Bannerlord is already running." || echo "Bannerlord is starting."
echo "You can close this window."
