#!/bin/zsh
# Choose Wine's thread-synchronisation mode for the bottle: msync (CrossOver's default on
# macOS), esync, or none (plain wineserver sync). Same as CrossOver > Advanced Settings.
# Only for testing: the freeze this repo fixes is not sync-related, so leave it on msync.
#
# The mode only applies to a fresh wineserver, so this stops every program in the bottle.
# It refuses while the game runs, and asks Steam to quit cleanly (cloud sync) before the rest
# is stopped. Backs up cxbottle.conf first.
#
# Usage: scripts/set-sync.sh msync|esync|none
set -euo pipefail
source "${0:A:h}/common.sh"
CONF="$BOTTLE/cxbottle.conf"

case "${1:-}" in
  msync) m=1 e=0 ;; esync) m=0 e=1 ;; none) m=0 e=0 ;;
  *) echo "usage: ${0:t} msync|esync|none" >&2
     grep -E '^"WINE[EM]SYNC"' "$CONF" || true; exit 2 ;;
esac

game_running && { echo "Quit Bannerlord first: this restarts every program in the bottle." >&2; exit 1; }

if steam_running; then
  echo "Asking Steam to quit..."
  "$CX_BIN/cxstart" --bottle "$BOTTLE_NAME" --no-gui -- 'C:\Program Files (x86)\Steam\steam.exe' -shutdown \
    >/dev/null 2>&1 || true
  for i in {1..30}; do steam_running || break; sleep 1; done
  steam_running && { echo "Steam is still running: quit it, then run this again." >&2; exit 1; }
fi

echo "Stopping the rest of bottle '$BOTTLE_NAME'..."
WINEPREFIX="$BOTTLE" "$CX_BIN/wineserver" -k 2>/dev/null || true
sleep 2

backup "$CONF"
perl -i -pe "s/^\"WINEMSYNC\" = \".*\"/\"WINEMSYNC\" = \"$m\"/; s/^\"WINEESYNC\" = \".*\"/\"WINEESYNC\" = \"$e\"/" "$CONF"
grep -E '^"WINE[EM]SYNC"' "$CONF"
