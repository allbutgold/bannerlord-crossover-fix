#!/bin/zsh
# Switch the CrossOver bottle that holds Bannerlord to Graphics: DXMT.
# Same effect as: CrossOver > select the bottle > Advanced Settings > Graphics > DXMT.
# (Graphics: Auto can pick D3DMetal, which crashes the game at startup.)
# This applies to every program in that bottle. Quit CrossOver programs in the bottle first.
#
# Usage: scripts/set-backend-dxmt.sh            (dry run: shows the change)
#        scripts/set-backend-dxmt.sh --apply    (backs up cxbottle.conf, then edits it)
set -euo pipefail
source "${0:A:h}/common.sh"
CONF="$BOTTLE/cxbottle.conf"
[[ -f "$CONF" ]] || { echo "Not found: $CONF" >&2; exit 1; }
grep -q '^"CX_GRAPHICS_BACKEND" = ' "$CONF" || {
  echo "No Graphics setting in $CONF: set Graphics to DXMT in the bottle's settings in CrossOver." >&2; exit 1; }

NEW="$(mktemp "${TMPDIR:-/tmp}/cxbottle.conf.XXXXXX")"
trap 'rm -f "$NEW"' EXIT
sed -E 's/^"CX_GRAPHICS_BACKEND" = ".*"$/"CX_GRAPHICS_BACKEND" = "dxmt"/' "$CONF" > "$NEW"

if diff -u "$CONF" "$NEW"; then
  echo "Bottle '$BOTTLE_NAME' already uses DXMT; nothing to do."; exit 0
fi
if [[ "${1:-}" != "--apply" ]]; then
  echo; echo "Dry run for bottle '$BOTTLE_NAME'. Re-run with --apply to back up and write this change."
  exit 0
fi

backup "$CONF"
cat "$NEW" > "$CONF"   # write in place: keeps the file's owner and permissions
echo "Bottle '$BOTTLE_NAME' now uses DXMT."
