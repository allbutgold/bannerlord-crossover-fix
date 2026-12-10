#!/bin/zsh
# The fix for "Load Game freezes" / "stuck on the loading screen" with Graphics: DXMT.
#
# With dynamic resolution on, Bannerlord's render thread waits in a loop for D3D11
# TIMESTAMP_DISJOINT / TIMESTAMP queries (GPU timings). DXMT v0.80 never reports those
# as finished, so the render thread spins forever and the main thread waits on it.
# Turning dynamic resolution off stops the game from using these queries.
#
# What this does (backs each file up to backups/ first):
#   1. bottle Graphics -> DXMT (D3DMetal crashes at startup in grGraniteDX11.dll)
#   2. engine_config.txt: enable_dynamic_resolution_scale = 0
#   3. removes the force_single_threading test key if an earlier test left it
#
# Quit Bannerlord first. In-game, leave Options > Video > Dynamic Resolution OFF.
# Usage: scripts/apply-fix.sh
set -euo pipefail
source "${0:A:h}/common.sh"
CFG="$CONFIGS/engine_config.txt"

game_running && { echo "Quit Bannerlord first (it rewrites engine_config.txt on exit)." >&2; exit 1; }

"${0:A:h}/set-backend-dxmt.sh" --apply

if grep -q '^enable_dynamic_resolution_scale = 0' "$CFG" && ! grep -q '^force_single_threading' "$CFG"; then
  echo "engine_config.txt already has dynamic resolution off."
else
  "${0:A:h}/options.sh" set enable_dynamic_resolution_scale 0
  if grep -q '^force_single_threading' "$CFG"; then
    perl -i -ne 'print unless /^force_single_threading = /' "$CFG"   # already backed up above
    echo "removed force_single_threading"
  fi
fi
echo "Done. Start the game from Steam as usual, or with scripts/launch.sh."
