#!/bin/zsh
# Double-click in Finder for the first setup, or after a game or CrossOver update.
# Quit the game first. Switches the bottle to DXMT, turns dynamic resolution off, then checks.
cd "${0:A:h}"
scripts/apply-fix.sh && echo && scripts/check.sh
echo
read -k1 -s "?Press any key to close this window."
