<p align="center">
  <img src=".github/banner.svg" alt="Bottled: Mount &amp; Blade II: Bannerlord on Apple Silicon Macs with CrossOver" width="100%">
</p>

<p align="center">
  <img alt="Status: playable" src="https://img.shields.io/badge/status-playable-2ea44f">
  <img alt="CrossOver 25.1" src="https://img.shields.io/badge/CrossOver-25.1-c0392b">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Mac-Apple%20Silicon-555555?logo=apple">
  <img alt="DXMT v0.80" src="https://img.shields.io/badge/DXMT-v0.80-d8c27c">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue">
</p>

<p align="center">
  <b>Play Mount &amp; Blade II: Bannerlord (Steam) on an Apple Silicon Mac with CrossOver 25.1.</b><br>
  Fixes the startup crash and the Load Game freeze, and comes with a preset for big battles.
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#playing">Playing</a> ·
  <a href="#what-it-fixes">What it fixes</a> ·
  <a href="#performance">Performance</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#security-and-privacy">Security</a>
</p>

---

## At a glance

| | |
|---|---|
| **Works** | Campaign map, towns and scenes, field battles, sieges, Load Game, Continue |
| **Tested on** | MacBook Pro 14" M3 Pro (18 GB), macOS 26, CrossOver 25.1.1, DXMT v0.80, game v1.5.7 |
| **Performance** | 60 fps on the map and in medium battles; 30–45 fps in sieges (see [Performance](#performance)) |
| **Setup time** | About 5 minutes |
| **Undo** | Every changed file is backed up to `backups/` first |

## Quick start

### Before you start

- [ ] Bannerlord installed through Steam in a CrossOver bottle, and started once.
- [ ] DXMT v0.80 in CrossOver (tested version; see [Security and privacy](#security-and-privacy) for how to check it).

### 1. Get this folder

```bash
git clone https://github.com/allbutgold/bottled-bannerlord.git ~/bottled-bannerlord
```

### 2. Fix

Quit the game, then double-click **Fix Bannerlord.command**. It switches the bottle's graphics to DXMT, turns dynamic resolution off, and ends with a checklist that should say ok everywhere.

### 3. Play

Double-click **Start Bannerlord.command**, or start the game from Steam as usual.

> [!IMPORTANT]
> Leave **Options › Video › Dynamic Resolution** off, and don't use **Options › Performance › Run Benchmark**. Both freeze the game on DXMT (see [What it fixes](#what-it-fixes)).

> [!TIP]
> Downloaded the folder as a ZIP instead of with `git`? macOS then blocks double-clicking the `.command` files. Right-click one, choose **Open**, then **Open** again. That's needed once per file.

## Playing

- **Start**: *Start Bannerlord.command* starts Steam in the bottle if needed, then the game. Steam's Play button works too.
- **Better frame rates in big battles**: run `scripts/preset-m3pro.sh` with the game closed (details in [Performance](#performance)).
- **After a game or CrossOver update**: double-click *Fix Bannerlord.command* again. A CrossOver update also replaces DXMT, so check that `scripts/check.sh` still says ok.
- **"Safe Mode?" after a crash or force quit**: answer **No**. *Start Bannerlord.command* skips the prompt for you.
- **See your FPS**: `scripts/launch.sh --hud` shows Apple's Metal performance overlay.

## What it fixes

| Symptom | Cause | Fix |
|---|---|---|
| Crash about 17 s after start | The bottle's Graphics is **Auto**, which picks **D3DMetal**. Bannerlord's texture streaming (`grGraniteDX11.dll`) crashes with an access violation on it. | Graphics → **DXMT** |
| With DXMT: **Load Game freezes** (the mouse moves, nothing reacts), and Continue **sticks on the loading picture** | With **dynamic resolution** on, the render thread waits for GPU timing queries (`TIMESTAMP_DISJOINT`/`TIMESTAMP`) that DXMT v0.80 never completes, and the main thread waits on the render thread | **Dynamic Resolution off** (`enable_dynamic_resolution_scale = 0`) |
| With DXMT: the built-in **benchmark** hangs | It times the GPU with the same queries | Don't use it; use `scripts/launch.sh --hud` for FPS |

<details>
<summary><b>How the freeze was tracked down</b></summary>

1. **A hang, not a crash.** `rgl_log` stops right after `GauntletSaveLoadScreen` loads `inventory_character_scene` (the character preview), and the watchdog sees no exception. The process stays alive at ~17 % CPU, and the Wine `+seh` log shows no exception at that moment.
2. **Backtrace** (`launch.sh --no-watchdog`, then `backtrace.sh`): `evidence/load-hang-2026-12-10/backtrace-*.txt`.
   - Main thread: waits on a condition variable (`taleworlds.native+0xc255e` → `msvcp140`).
   - Render thread: in `Sleep` from `taleworlds.native+0x2c91a0`, called from `+0x15842d`.
   - DXMT's own threads (`dxmt-encode-thr`, `dxmt-finish-thr`) and all game workers are idle.
3. **Disassembly** (`evidence/load-hang-2026-12-10/disassembly.txt`): the render-thread function calls `ID3D11DeviceContext` vtable slot `0xe8` (= `GetData`) with DataSize 16 (`D3D11_QUERY_DATA_TIMESTAMP_DISJOINT`), then 8 (a `UINT64` timestamp), in a `while (GetData(...) != S_OK) Sleep(1)` loop. The main thread waits for a flag the render thread sets only after this loop.
4. **The same stacks** appear when loading a save with Continue: the log reaches `MapScreen::HandleResume`, but the screen stays on the loading picture. The main menu works because it has no 3D scene to time.
5. **Test matrix** (each run: main menu → Load Game, or `--continue`):

| Change | Result |
|---|---|
| DXMT, defaults | Load Game freezes; Continue sticks on the loading screen |
| + DXMT `d3d11.ignoreMapFlagNoWait = True` | freezes |
| + bottle sync none (MSync off) | freezes (identical stacks) |
| + `force_single_threading = 1` (editor key, ignored in shipping builds) | freezes (identical stacks) |
| **+ `enable_dynamic_resolution_scale = 0`** | **map, 3D scenes and Load Game all work** |

The underlying bug is in DXMT: its timestamp queries never complete. DXMT v0.81 doesn't change that code; CrossOver 26.x is untested here.
</details>

<details>
<summary><b>Details of the startup crash</b></summary>

| # | Finding | Source |
|---|---|---|
| 1 | Access violation `0xC0000005` at `grGraniteDX11.dll + 0x2790f` | `evidence/crash-2026-12-10/` (watchdog log, `minidump-analysis.txt`) |
| 2 | The loaded `d3d11.dll`/`dxgi.dll` image sizes match CrossOver's D3DMetal DLLs; DXMT's `winemetal.dll` was not loaded | `minidump-analysis.txt`, `evidence/crossover/backend-d3d11-sizes.txt` |
| 3 | rgl log: `Selected graphics adapter: AMD Compatibility Mode` (D3DMetal's spoofed GPU). With DXMT it reads `Apple M3 Pro` | `rgl_log_1528.txt`, `evidence/test-2026-12-10/` |
| 4 | The bottle was on Graphics **Auto**. CrossOver's per-game database decides what Auto picks, so it can change without you doing anything | `evidence/crossover/cxbottle-envvars-2026-12-10.txt` |
| 5 | DXMT is the recommended backend for Bannerlord on CrossOver (CodeWeavers forum, AppleGamingWiki) | `evidence/crossover/dxmt-files.txt` |

The crash happens during module loading at startup, before any save is loaded.
</details>

## Performance

On an M3 Pro, Bannerlord is limited by the GPU: GPU time per frame sits above the frame interval in heavy scenes. `scripts/preset-m3pro.sh` (game closed) sets a preset tuned for **large battles and sieges** with battle size 600:

| Setting (in-game name) | Very High | **Preset** | Why |
|---|---|---|---|
| Dynamic Resolution | On | **Off** | Required: freezes on DXMT |
| Frame Limiter | 203 | **60** | Even frame pacing, less heat and fan noise |
| Resolution Scale | 100 % | **85 %** | About 28 % fewer pixels, upscaled and sharpened |
| Texture Streaming Budget | Very High | **High** | Memory is shared between CPU and GPU |
| Shadow Resolution, Character Detail, Foliage | Very High | **Medium** | Expensive with many soldiers on screen |
| Particle Quality | High | **Medium** | Dust and smoke |
| Lighting, Shader Quality | High | **Medium** | GPU |
| Ambient Occlusion, Subsurface Scattering, Tessellation, Screen-Space Reflections | On | **Off** | Costly full-screen effects |
| Motion Blur, Depth of Field, Film Grain | On | **Off** | Cost GPU time, add little |
| Ragdolls / Corpses | Unlimited / 250 | **3 / 75** | CPU load in long battles (the game runs under Rosetta) |

Unchanged: 2704×1690 Fullscreen (a 16:10 mode that macOS draws below the notch), SMAA, textures High, terrain and water High, bloom, sun shafts, battle size 600.

<details>
<summary><b>Measurements behind the preset</b></summary>

The preset was refined in three steps; each was measured with the Metal HUD on screen recordings (`evidence/perf-2026-12-10/`).

**Step 1** (shadows and detail High, 100 % resolution, ambient occlusion, subsurface scattering and tessellation on), Custom Battle with ~120 per side:

| Scene | FPS | GPU time |
|---|---|---|
| Main menu | 60 (cap) | 3–4 ms |
| Deployment, infantry clash | 58–60 | 19–21 ms |
| Cavalry charge, many units moving | 50–56 | 23–24 ms |
| Open ground, riding | 59–60 | 20–21 ms |

**Step 2** (shadows, character detail, foliage and particles Medium, reflections off), siege with the player on the walls:

| Scene | FPS | GPU time |
|---|---|---|
| Custom Battle menu | 59 | 13 ms |
| On the walls, wide view over the field, smoke | 31–38 | 29–37 ms |
| Inside the gatehouse and towers | 37–45 | 25–30 ms |

**Step 3** (the preset: 85 % resolution, ambient occlusion, subsurface scattering and tessellation off, lighting and shaders Medium) trades sharpness and effects for headroom in sieges.

If battles still drop below ~30 fps, lower Battle Size first, then Shadow Resolution.
</details>

## Troubleshooting

Start with `scripts/check.sh`: it shows the bottle's graphics backend, the dynamic resolution setting, whether DXMT is the tested version, and the end of the last game log.

<details>
<summary><b>The game crashes about 17 seconds after starting</b></summary>

The bottle uses D3DMetal. Run *Fix Bannerlord.command*, or set Graphics to DXMT in the bottle's settings in CrossOver.
</details>

<details>
<summary><b>Load Game freezes, or Continue sticks on the loading screen</b></summary>

Dynamic resolution is on. Quit the game (Cmd-Q if it's frozen) and run *Fix Bannerlord.command*. In the game, leave Options › Video › Dynamic Resolution off.
</details>

<details>
<summary><b>The game stalls before the main menu</b></summary>

Steam isn't running in the bottle. Use *Start Bannerlord.command*, or start Steam in the bottle first (`scripts/steam.sh`).
</details>

<details>
<summary><b>"Can't tell which CrossOver bottle holds Bannerlord"</b></summary>

More than one bottle has the game installed. Name the one to use: `BOTTLE_NAME="Steam" scripts/check.sh` (works for every script).
</details>

<details>
<summary><b>The game asks "Safe Mode?"</b></summary>

It closed unexpectedly last time. Answer **No**. *Start Bannerlord.command* skips the prompt.
</details>

Still stuck? [Open an issue](../../issues/new/choose) with the output of `scripts/check.sh`.

## Commands

All scripts are zsh, run from this folder in Terminal, need no network access, and copy every file they change to `backups/` (timestamped, never overwritten) first. They find the bottle that has Bannerlord installed; to pick one, put `BOTTLE_NAME="Name"` in front.

| Command | What it does |
|---|---|
| `scripts/check.sh` | Read-only status: backend, dynamic resolution, DXMT checked against the official v0.80 checksums, last game log |
| `scripts/apply-fix.sh` | Applies both fixes. Same as *Fix Bannerlord.command* |
| `scripts/preset-m3pro.sh` | Applies the large-battle preset |
| `scripts/launch.sh [--hud] [--continue] [--log] [--no-watchdog]` | Starts the game directly and skips the Safe Mode prompt. `--hud`: FPS overlay. `--continue`: load the last save. `--log`: CrossOver and DXMT logs in `logs/`. `--no-watchdog`: lets `winedbg` attach |
| `scripts/steam.sh` | Starts Steam in the bottle and waits for it to sign in |
| `scripts/options.sh show/set/clear-safe-mode` | Reads or edits `engine_config.txt` (setting names and numbers only) |
| `scripts/set-backend-dxmt.sh [--apply]` | Sets the bottle's Graphics to DXMT; dry run without `--apply` |
| `scripts/backtrace.sh` | `winedbg` backtrace of every thread of the running game, into `logs/` (start it with `--no-watchdog`) |
| `scripts/set-sync.sh msync/esync/none` | Testing only: switches the bottle's sync mode. Refuses while the game runs and quits Steam cleanly first |

Game settings and saves live in `~/Documents/Mount and Blade II Bannerlord/` (CrossOver links the bottle's Documents folder to the Mac's); game logs in the bottle's `C:\ProgramData\Mount and Blade II Bannerlord\logs`.

## Security and privacy

- **What changes**: the bottle's `cxbottle.conf` (graphics backend, sync mode) and the game's `engine_config.txt` and `BannerlordConfig.txt`. Nothing else, nothing outside your user account, and never your saves. Graphics and sync settings apply to every program in that bottle.
- **DXMT version**: the fix was tested with DXMT **v0.80** from [the official release](https://github.com/3Shain/dxmt/releases/tag/v0.80), installed by hand into CrossOver's `lib/dxmt` folders. If you do the same, check the archive first: `dxmt-v0.80-builtin.tar.gz` has SHA-256 `8f260e36b5739e68f3bad613381441385c4dc7b85b78ba8de653d5a6a264529d`. Replacing files inside CrossOver.app breaks its code signature, so macOS can no longer detect later changes to it; `scripts/check.sh` compares the DXMT files with the official checksums instead. A CrossOver update replaces them.
- **Logs stay local**: `logs/` and `backups/` are git-ignored. CrossOver, Wine and game logs contain your user name, computer name and similar.
- **Before sharing a log**: `python3 -I tools/privacy_check.py FILE` finds your user name, home folder, computer name, macOS temp-folder id, e-mail addresses, Steam ids and TaleWorlds machine ids; `--fix` masks them. It can't read images: check screenshots by eye (the Steam overlay shows your profile name). Contributors can turn the check on for commits: `git config core.hooksPath .githooks`.
- **The evidence here** is masked the same way (`/Users/USER`, `MACHINE`, `REDACTED`). The original crash dump isn't published because it holds raw process memory; `minidump-analysis.txt` has what it showed.

## More Bottled games

| | |
|---|---|
| [**bottled-anno117**](https://github.com/allbutgold/bottled-anno117) | Anno 117: Pax Romana on CrossOver with Apple's D3DMetal 4: black screen, startup crash and loading hang fixed, one-click setup |

Found a fix for another game? Ideas and reports are welcome in [Issues](../../issues).

## License

MIT, see [LICENSE](LICENSE). It covers the scripts, tools and documentation in this repository. The logs and screenshots in `evidence/` are output of the game and third-party software, included only to document the fixes. DXMT, CrossOver and the game's own files are not included and stay under their owners' terms.
