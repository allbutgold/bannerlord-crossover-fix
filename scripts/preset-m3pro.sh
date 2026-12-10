#!/bin/zsh
# Graphics preset for a MacBook Pro 14" M3 Pro (18-core GPU, 18 GB) on CrossOver/DXMT, tuned
# for large battles (battle size 600). Starting point: everything Very High at 2704x1690.
# v1 (High shadows/detail) measured 50-60 fps in a ~240-unit Custom Battle, GPU-limited.
# v2 lowered the settings that scale with unit count: shadows, character LOD, particles,
# foliage, SSR, ragdolls, corpses. Measured 31-45 fps in a siege, still GPU-limited.
# v3 (this) also renders at 85 % resolution (upscaled to 2704x1690 and sharpened) and turns
# off ambient occlusion, subsurface scattering and tessellation; lighting and shaders Medium.
# Backs up both config files first. Quit the game before running it.
#
# Usage: scripts/preset-m3pro.sh
set -euo pipefail
source "${0:A:h}/common.sh"
game_running && { echo "Quit Bannerlord first (it rewrites its config on exit)." >&2; exit 1; }

# engine_config.txt (Options > Video / Graphics). Value meanings are in README.md.
"${0:A:h}/options.sh" set \
  enable_dynamic_resolution_scale 0 \
  max_framerate 60 \
  texture_budget 2 \
  shadowmap_resolution 1 \
  foliage_quality 2 \
  environment_detail 3 \
  character_detail 2 \
  decal_quality 3 \
  particle_quality 1 \
  postfx_ssr 0 \
  postfx_ssr_quality 0 \
  postfx_motion_blur 0 \
  postfx_dof 0 \
  postfx_grain 0 \
  number_of_ragdolls 2 \
  resolution_scale 85.0000 \
  occlusion_technique 0 \
  postfx_sssss 0 \
  tesselation 0 \
  lighting_quality 1 \
  shader_quality 1

# BannerlordConfig.txt (Options > Gameplay / Performance): fewer corpses kept in battles.
BC="$CONFIGS/BannerlordConfig.txt"
backup "$BC"
perl -i -pe 's/^NumberOfCorpses=\d+/NumberOfCorpses=2/' "$BC"
grep -E '^(NumberOfCorpses|BattleSize)=' "$BC"
