#!/bin/zsh
# Read or change Bannerlord's engine_config.txt (Documents/Mount and Blade II Bannerlord/Configs).
# Every change backs the file up to backups/ first. Quit the game before changing anything:
# it rewrites the file on exit.
#
# Usage: scripts/options.sh show [key...]
#        scripts/options.sh set key value [key value...]
#        scripts/options.sh clear-safe-mode     (safely_exited = 1: no "Safe Mode?" prompt)
set -euo pipefail
source "${0:A:h}/common.sh"
CFG="$CONFIGS/engine_config.txt"
[[ -f "$CFG" ]] || { echo "Not found: $CFG" >&2; exit 1; }

# Keys are plain names and values plain numbers, so nothing can inject extra lines.
KEY_RE='^[a-z][a-z0-9_]*$'
VAL_RE='^-?[0-9]+(\.[0-9]+)?$'
check_key() { [[ $1 =~ $KEY_RE ]] || { echo "Not a setting name: '$1'" >&2; exit 2; }; }

cmd="${1:-show}"; shift || true
case $cmd in
  show)
    if (( $# )); then
      for k; do check_key "$k"; grep "^$k = " "$CFG" || echo "$k: not set"; done
    else
      cat "$CFG"
    fi ;;
  set|clear-safe-mode)
    [[ $cmd == clear-safe-mode ]] && set -- safely_exited 1
    (( $# % 2 == 0 && $# > 0 )) || { echo "set needs key value pairs" >&2; exit 2; }
    for k v in "$@"; do
      check_key "$k"
      [[ $v =~ $VAL_RE ]] || { echo "Not a number for $k: '$v'" >&2; exit 2; }
    done
    game_running && { echo "Quit Bannerlord first." >&2; exit 1; }
    backup "$CFG"
    for k v in "$@"; do
      if grep -q "^$k = " "$CFG"; then
        # The file uses CRLF line ends: keep them.
        K=$k V=$v perl -i -pe 's/^(\Q$ENV{K}\E = )[^\r\n]*/$1$ENV{V}/' "$CFG"
      else
        printf '%s = %s\r\n' "$k" "$v" >> "$CFG"
      fi
      grep "^$k = " "$CFG"
    done ;;
  *) echo "unknown command: $cmd" >&2; exit 2 ;;
esac
