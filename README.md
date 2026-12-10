# Mount & Blade II: Bannerlord on CrossOver (Mac): crash and freeze fixes

Fixes for Bannerlord (Steam, v1.5.7 / build 125802) in a **CrossOver 25.1.1** bottle on Apple Silicon, with zsh scripts that apply them, back up everything they change, and check the result.

Tested on a MacBook Pro 14" M3 Pro (18 GB), macOS 26. **Status: working.** Saves load, and the campaign map, 3D scenes, battles and the Load Game screen all render.

## The two problems and their fixes

| # | Symptom | Cause | Fix |
|---|---------|-------|-----|
| 1 | Crash ~17 s after start | The bottle's Graphics was **Auto**, which picked **D3DMetal**. Bannerlord's texture streaming (`grGraniteDX11.dll`) then crashes with an access violation. | Bottle Graphics → **DXMT** |
| 2 | With DXMT: **Load Game freezes** (the mouse moves, nothing reacts), and Continue **sticks on the loading picture** | With **dynamic resolution** on, the render thread polls GPU timing queries (`TIMESTAMP_DISJOINT`/`TIMESTAMP`) until they finish. DXMT v0.80 never finishes them, so the render thread loops forever and the main thread waits on it. | **Dynamic Resolution off** (Options › Video), i.e. `enable_dynamic_resolution_scale = 0` |

## Quick start

1. Install Bannerlord through Steam in a CrossOver bottle, and start the game once.
2. Quit the game, then in Terminal:

   ```
   git clone https://github.com/allbutgold/bannerlord-crossover-fix.git
   cd bannerlord-crossover-fix
   scripts/check.sh        # read-only: shows what needs fixing
   scripts/apply-fix.sh    # Graphics -> DXMT, dynamic resolution off (backs up first)
   ```

3. Start the game from Steam as usual, or with `scripts/launch.sh`. **Leave Dynamic Resolution off**: turning it back on brings the freeze back.

The scripts find the bottle that has Bannerlord installed. If more than one does, name it: `BOTTLE_NAME="Steam" scripts/check.sh`. Run them from Terminal, with the game closed.

**Don't use Options › Performance › "Run Benchmark".** The benchmark measures GPU time with the same timestamp queries and always hangs on DXMT. To see FPS, start the game with `scripts/launch.sh --hud` (Apple's Metal performance overlay).

## Graphics preset for an M3 Pro (large battles)

`scripts/preset-m3pro.sh` (game closed) sets a preset tuned for **large battles and sieges** (battle size 600) on an M3 Pro (18-core GPU, 18 GB). Starting point was everything on Very High at 2704×1690. v1 and v2 were earlier versions, measured below; **v3 is what the script sets**.

| Setting (in-game name) | Very High | v1 | v2 | **v3** | Why |
|---|---|---|---|---|---|
| Dynamic Resolution | On | Off | Off | **Off** | Required: hangs on DXMT (see above) |
| Frame Limiter | 203 | 60 | 60 | 60 | Even frame pacing, less heat and fan noise on a laptop |
| Resolution Scale | 100 % | 100 % | 100 % | **85 %** | About 28 % fewer pixels; upscaled and sharpened (sharpen 50) |
| Texture Streaming Budget | Very High | High | High | High | Memory is shared between CPU and GPU |
| Shadow Resolution | Very High | High | Medium | Medium | Expensive with many units on screen |
| Character Detail | Very High | High | Medium | Medium | Level of detail for every soldier |
| Foliage | Very High | High | Medium | Medium | GPU and draw-call load |
| Environment / Decal detail | Very High | High | High | High | |
| Particle Quality | High | High | Medium | Medium | Dust and smoke |
| Lighting Quality | High | High | High | **Medium** | GPU |
| Shader Quality | High | High | High | **Medium** | GPU |
| Ambient Occlusion (TSAO) | On | On | On | **Off** | Full-screen effect, costly at this resolution |
| Subsurface scattering (skin) | On | On | On | **Off** | Full-screen effect |
| Tessellation | On | On | On | **Off** | Terrain and wall geometry |
| Screen-space reflections | On (High) | On (Low) | Off | Off | Costly, little visible gain |
| Motion Blur, Depth of Field, Film Grain | On | Off | Off | Off | Cost GPU time, add little |
| Number of Ragdolls | Unlimited | 5 | 3 | 3 | CPU load in battles (the game runs under Rosetta) |
| Number of Corpses | 250 | 125 | 75 | 75 | CPU/GPU load in long battles |

Unchanged: 2704×1690 Fullscreen (a 16:10 mode that macOS draws below the notch), SMAA, texture quality High, terrain and water High, bloom and sun shafts, battle size 600.

**v1, measured** (Metal HUD, Custom Battle with default armies of ~120 per side; `evidence/perf-2026-12-10/v1-*`):

| Scene | FPS | GPU time |
|---|---|---|
| Main menu | 60 (cap) | 3–4 ms |
| Deployment, infantry clash | 58–60 | 19–21 ms |
| Cavalry charge, many units moving | 50–56 | 23–24 ms |
| Open ground, riding | 59–60 | 20–21 ms |

**v2, measured** (siege Custom Battle, player defending on the walls; `evidence/perf-2026-12-10/v2-*`):

| Scene | FPS | GPU time |
|---|---|---|
| Custom Battle menu | 59 | 13 ms |
| On the walls, wide view over the field, smoke | 31–38 | 29–37 ms |
| Inside the gatehouse and towers | 37–45 | 25–30 ms |

GPU time is above the frame interval throughout, so the GPU sets the limit. v3 trades render resolution and post effects for headroom in sieges. If battles still drop below ~30 fps, lower Battle Size first, then Shadow Resolution.

## Scripts

All scripts are zsh, need no network access, and copy every file they change to `backups/` (timestamped, never overwritten) first.

| Script | What it does |
|--------|--------------|
| `scripts/check.sh` | Read-only status: backend, dynamic resolution, DXMT files checked against the official v0.80 checksums, last game log. |
| `scripts/apply-fix.sh` | Applies fixes 1 and 2. |
| `scripts/preset-m3pro.sh` | Applies the graphics preset above. |
| `scripts/set-backend-dxmt.sh [--apply]` | Sets the bottle's Graphics to DXMT. Dry run by default. |
| `scripts/options.sh show/set/clear-safe-mode` | Reads or edits `engine_config.txt` (keys and numeric values only, CRLF kept). |
| `scripts/steam.sh` | Starts Steam in the bottle and waits for logon. `Bannerlord.exe` stalls at Steam init without it. |
| `scripts/launch.sh [--hud] [--continue] [--log] [--no-watchdog]` | Starts `Bannerlord.exe` directly and skips the Safe Mode prompt. `--hud`: FPS overlay. `--continue`: load the last save. `--log`: CrossOver and DXMT logs in `logs/`. `--no-watchdog`: lets `winedbg` attach. |
| `scripts/backtrace.sh` | `winedbg` backtrace of every thread of the running game, into `logs/` (needs `--no-watchdog`). |
| `scripts/set-sync.sh msync/esync/none` | Testing only: switches the bottle's sync mode. Refuses while the game runs, quits Steam cleanly, then restarts the bottle. |

Where things are: game configs and saves in `~/Documents/Mount and Blade II Bannerlord/` (CrossOver links the bottle's Documents folder to the Mac's); game logs in the bottle's `C:\ProgramData\Mount and Blade II Bannerlord\logs`.

## Security and privacy

- **What the scripts change:** the bottle's `cxbottle.conf` (graphics backend, sync mode), and the game's `engine_config.txt` and `BannerlordConfig.txt`. Nothing else, and nothing outside your user account. Graphics and sync settings apply to every program in that bottle.
- **DXMT version:** the fix was tested with DXMT **v0.80**, installed by hand from [the official release](https://github.com/3Shain/dxmt/releases/tag/v0.80) into CrossOver's `lib/dxmt` folders (archive `dxmt-v0.80-builtin.tar.gz`, SHA-256 `8f260e36b5739e68f3bad613381441385c4dc7b85b78ba8de653d5a6a264529d`). If you do the same, check the archive's checksum first. Replacing files inside `CrossOver.app` breaks its code signature, so macOS can no longer detect later changes to it; `scripts/check.sh` compares the DXMT files with the official checksums instead. A CrossOver update replaces the bundle, including those files.
- **Logs stay local:** `logs/` and `backups/` are git-ignored. CrossOver, Wine and game logs contain your user name, computer name and similar.
- **Publishing your own logs:** `python3 -I tools/privacy_check.py` finds your user name, home folder, computer name, macOS temp-folder id, e-mail addresses, Steam ids and TaleWorlds machine ids in every file git would commit; `--fix` masks them. Turn it on as a pre-commit hook with `git config core.hooksPath .githooks`. It can't read images: check screenshots by eye (the Steam overlay shows your profile name).
- The evidence in this repo is masked that way (`/Users/USER`, `MACHINE`, `REDACTED`). The original crash dump isn't published: it holds raw process memory. `minidump-analysis.txt` has what it showed.

## How problem 2 was found

1. **The freeze is a hang, not a crash.** `rgl_log` stops right after `GauntletSaveLoadScreen` loads `inventory_character_scene` (the character preview), and the watchdog sees no exception. The process stays alive at ~17 % CPU, and the Wine `+seh` log shows no exception at that moment.
2. **Backtrace** (`launch.sh --no-watchdog`, then `backtrace.sh`): `evidence/load-hang-2026-12-10/backtrace-*.txt`.
   - Main thread: waits on a condition variable (`taleworlds.native+0xc255e` → `msvcp140`).
   - Render thread: in `Sleep` from `taleworlds.native+0x2c91a0`, called from `+0x15842d`.
   - DXMT's own threads (`dxmt-encode-thr`, `dxmt-finish-thr`) and all game workers are idle.
3. **Disassembly** (`evidence/load-hang-2026-12-10/disassembly.txt`): the render-thread function calls `ID3D11DeviceContext` vtable slot `0xe8` (= `GetData`) with DataSize 16 (`D3D11_QUERY_DATA_TIMESTAMP_DISJOINT`), then 8 (a `UINT64` timestamp), in a `while (GetData(...) != S_OK) Sleep(1)` loop. The main thread waits for a flag the render thread sets only after this loop.
4. **The same stacks** appear when loading a save with Continue: the log reaches `MapScreen::HandleResume`, but the screen stays on the loading picture. The main menu works because it has no 3D scene to time. The built-in benchmark hangs the same way.
5. **Test matrix** (each run: main menu → Load Game, or `--continue`):

| Change | Result |
|--------|--------|
| DXMT, defaults | Load Game freezes; Continue sticks on the loading screen |
| + DXMT `d3d11.ignoreMapFlagNoWait = True` | freezes |
| + bottle sync none (MSync off) | freezes (identical stacks) |
| + `force_single_threading = 1` (editor key, ignored in shipping builds) | freezes (identical stacks) |
| **+ `enable_dynamic_resolution_scale = 0`** | **map, 3D scenes and Load Game all OK** |

Dynamic resolution is the GPU-timing user; turning it off removes the queries, and with them the hang. The underlying bug is in DXMT (timestamp queries never complete). DXMT v0.81 doesn't change that code; CrossOver 26.x is untested here.

## Problem 1: details

| # | Finding | Source |
|---|---------|--------|
| 1 | Access violation `0xC0000005` at `grGraniteDX11.dll + 0x2790f` | `evidence/crash-2026-12-10/` (watchdog log, `minidump-analysis.txt`) |
| 2 | The loaded `d3d11.dll`/`dxgi.dll` image sizes match CrossOver's D3DMetal DLLs; `winemetal.dll` (DXMT) was not loaded | `minidump-analysis.txt`, `evidence/crossover/backend-d3d11-sizes.txt` |
| 3 | rgl log: `Selected graphics adapter: AMD Compatibility Mode` (D3DMetal's spoofed GPU). With DXMT it reads `Apple M3 Pro`. | `rgl_log_1528.txt`, `evidence/test-2026-12-10/` |
| 4 | The bottle was on Graphics **Auto**. CrossOver's per-game database decides what Auto picks, so it can change without you doing anything. | `evidence/crossover/cxbottle-envvars-2026-12-10.txt` |
| 5 | DXMT is the recommended backend for Bannerlord on CrossOver (CodeWeavers forum, AppleGamingWiki). | `evidence/crossover/dxmt-files.txt` |

The crash happened during module loading at startup, before any save was loaded.

## Notes

- After a force quit the game asks "Safe Mode?". Answer **No**; `launch.sh` clears the prompt for you.
- Saves are never touched or committed. Steam Cloud syncs them, so don't move or delete save files while testing.
- Two CrossOver copies on one Mac are easy to mix up: the scripts use `/Applications/CrossOver.app`, or `~/Applications/CrossOver.app` if there is none (override with `CX_APP=`).

## License

MIT, see [LICENSE](LICENSE). It covers the scripts, tools and documentation in this repository. The logs and
screenshots in `evidence/` are output of the game and third-party software, included only to document the fixes.
DXMT, CrossOver and the game's own files are not included and stay under their owners' terms.
