#!/bin/zsh
# Read-only status check: is the bottle and game set up the way the fix needs?
# Usage: scripts/check.sh
set -uo pipefail
source "${0:A:h}/common.sh"
CONF="$BOTTLE/cxbottle.conf"
CFG="$CONFIGS/engine_config.txt"
ok()  { print -P "%F{green}ok%f    $*"; }
bad() { print -P "%F{red}FIX%f   $*"; }
info() { print -P "info  $*"; }

# SHA-256 of the official DXMT v0.80 release files (github.com/3Shain/dxmt/releases/tag/v0.80,
# archive dxmt-v0.80-builtin.tar.gz, sha256 8f260e36b5739e68f3bad613381441385c4dc7b85b78ba8de653d5a6a264529d).
typeset -A DXMT_080=(
  x86_64-windows/d3d11.dll      7ca382af0eb32d8a432f6efb14d594fefb45673663be1f7e6682254bff885c47
  x86_64-windows/dxgi.dll       fc58aae0aba511a1ec4d2417e5bba6adb888bb14315d0f59cccdfd27f670d544
  x86_64-windows/d3d10core.dll  833d26971abc8661efc8b5cc18548c70ce8e482e4ea4b1d3f69a367612264d26
  x86_64-windows/winemetal.dll  514245d533c750599614311a792c45ed600aef52948571d98c0fc70fd3df16e0
  x86_64-unix/winemetal.so      3d50d7f39c64778c71d0af2fce1cde818d09ffbce7c4f7b8ae24ae1df567c0ca
)

echo "Bottle: $BOTTLE_NAME   CrossOver: $(defaults read "$CX_APP/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null)"
be=$(sed -nE 's/^"CX_GRAPHICS_BACKEND" = "(.*)"/\1/p' "$CONF")
[[ $be == dxmt ]] && ok "Graphics backend: dxmt" || bad "Graphics backend: '${be:-auto}' (want dxmt: scripts/set-backend-dxmt.sh --apply)"
ms=$(sed -nE 's/^"WINEMSYNC" = "(.*)"/\1/p' "$CONF")
[[ $ms == 1 ]] && ok "MSync on" || info "MSync: '$ms' (CrossOver's default is on; not related to the freeze)"

if [[ -f "$CFG" ]]; then
  dr=$(sed -nE 's/^enable_dynamic_resolution_scale = ([0-9]+).*/\1/p' "$CFG")
  [[ $dr == 0 ]] && ok "Dynamic resolution off" || bad "enable_dynamic_resolution_scale = $dr (want 0: scripts/apply-fix.sh)"
  se=$(sed -nE 's/^safely_exited = ([0-9]+).*/\1/p' "$CFG")
  [[ $se == 1 ]] && ok "Last session exited cleanly" || info "safely_exited = $se: the game will ask about Safe Mode; answer No"
else
  info "No engine_config.txt yet: start the game once, then run this again."
fi

lib="$CX_APP/Contents/SharedSupport/CrossOver/lib/dxmt"
dxmt=match
for f h in "${(@kv)DXMT_080}"; do
  if [[ ! -f "$lib/$f" ]]; then dxmt=missing; break; fi
  [[ $(shasum -a 256 "$lib/$f" | cut -d' ' -f1) == "$h" ]] || dxmt=other
done
case $dxmt in
  match)   ok "DXMT files are the official v0.80 release" ;;
  other)   info "DXMT files are not v0.80 (CrossOver's own build or another version; the fix was tested with v0.80)" ;;
  missing) bad "DXMT files missing in $lib" ;;
esac

game_running && info "Bannerlord is running"
last=$(ls -t "$PROGRAMDATA"/logs/rgl_log_[0-9]*.txt 2>/dev/null | head -1)
if [[ -n $last ]]; then
  echo "Last game log: ${last:t}"
  grep -E 'Selected graphics adapter|MapScreen::HandleResume|SaveLoadScreen::HandleResume' "$last" | tail -3 | sed 's/^/  /'
  tail -1 "$last" | sed 's/^/  last line: /'
fi
