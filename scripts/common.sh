# Shared paths and helpers for the Bannerlord CrossOver scripts. Source it, don't run it.
# Override any of these from the environment, e.g.  BOTTLE_NAME="Steam" scripts/check.sh

REPO="${0:A:h:h}"
CX_APP="${CX_APP:-/Applications/CrossOver.app}"
[[ -d "$CX_APP" ]] || CX_APP="$HOME/Applications/CrossOver.app"
CX_BIN="$CX_APP/Contents/SharedSupport/CrossOver/bin"
[[ -x "$CX_BIN/cxstart" ]] || { echo "CrossOver not found (set CX_APP to CrossOver.app)." >&2; exit 1; }

BOTTLES_DIR="$HOME/Library/Application Support/CrossOver/Bottles"
GAME_REL='drive_c/Program Files (x86)/Steam/steamapps/common/Mount & Blade II Bannerlord'

# The bottle that holds the game: BOTTLE_NAME if set, else the only bottle that has it installed.
if [[ -z "${BOTTLE_NAME:-}" ]]; then
  _found=("$BOTTLES_DIR"/*/"$GAME_REL"(N/))
  if (( ${#_found} != 1 )); then
    echo "Can't tell which CrossOver bottle holds Bannerlord (found ${#_found})." >&2
    echo "Set it, e.g.:  BOTTLE_NAME=\"Steam\" scripts/${ZSH_ARGZERO:t}" >&2
    exit 1
  fi
  BOTTLE_NAME="${${_found[1]#$BOTTLES_DIR/}%%/*}"
  unset _found
fi
[[ "$BOTTLE_NAME" != */* && "$BOTTLE_NAME" != .* ]] || { echo "Bad BOTTLE_NAME: $BOTTLE_NAME" >&2; exit 1; }
BOTTLE="$BOTTLES_DIR/$BOTTLE_NAME"
[[ -d "$BOTTLE/drive_c" ]] || { echo "No CrossOver bottle named '$BOTTLE_NAME'." >&2; exit 1; }
DRIVE_C="$BOTTLE/drive_c"

GAME_WIN='C:\Program Files (x86)\Steam\steamapps\common\Mount & Blade II Bannerlord'
GAME_DIR="$BOTTLE/$GAME_REL"
BIN_WIN="$GAME_WIN\\bin\\Win64_Shipping_Client"
BIN_DIR="$GAME_DIR/bin/Win64_Shipping_Client"

PROGRAMDATA="$DRIVE_C/ProgramData/Mount and Blade II Bannerlord"
# CrossOver links the bottle's Documents folder to your Mac's ~/Documents.
DOCS="$DRIVE_C/users/crossover/Documents/Mount and Blade II Bannerlord"
CONFIGS="$DOCS/Configs"
SAVES="$DOCS/Game Saves"

BACKUP_DIR="$REPO/backups"
LOG_DIR="$REPO/logs"
MODULES='_MODULES_*Native*SandBoxCore*Sandbox*StoryMode*CustomBattle*_MODULES_'

# backup FILE: copy FILE into backups/ with a timestamp, never overwriting an earlier backup.
backup() {
  local f="$1" base dst n=1
  [[ -e "$f" ]] || return 0
  mkdir -p "$BACKUP_DIR"
  base="$BACKUP_DIR/${f:t}.$(date +%Y%m%d-%H%M%S)"
  dst="$base"
  while [[ -e "$dst" ]]; do dst="$base.$n"; (( n++ )); done
  cp -p "$f" "$dst"
  echo "backup: $dst"
}

# Is the game running? (Run the scripts from Terminal: tools that sandbox their commands
# can hide other programs' processes, and this check would then answer "no".)
game_running() {
  pgrep -f 'Bannerlord\.exe|TaleWorlds\.MountAndBlade\.Launcher\.exe' >/dev/null 2>&1
}

steam_running() {
  pgrep -f 'Steam\\steam\.exe' >/dev/null 2>&1
}
