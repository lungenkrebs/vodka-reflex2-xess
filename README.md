# VODKA + Reflex 2 Frame Warp (XeSS FG) — unofficial patch

NVIDIA **Reflex 2 Frame Warp** in GTA VI on top of [VODKA](https://github.com/skuza-oss/vodka),
**including XeSS Frame Generation**. This is a small, unofficial patch for **VODKA 0.7.0**
(3 files, ~40 lines) plus an installer. It is **not** a fork of VODKA.

> Single-player only. No online games, no anti-cheat games. Experimental — use at your own risk.
> Not affiliated with NVIDIA, VODKA, Intel or the game's publisher.

## What it does

VODKA 0.7.0 already ships Reflex 2 Frame Warp, but its direct warp path is disabled while
**XeSS Frame Generation** is active (`!xefg` in `host.rs`), so F9 stays at `frame warp calibrating`.
This patch feeds the warp the depth + camera inputs that XeSS FG already consumes and warps the
HUDless picture right before Intel's swap chain tags it. Result: Reflex 2 works with XeSS FG.

With **DLSS** Frame Generation the warp already works in stock VODKA — no patch needed for that.

## Requirements

- Windows 10/11 x64, NVIDIA RTX (Turing or newer)
- **VODKA 0.7.0** installed and working (portable or installed)
- VODKA's `dlss\` folder able to hold `nvngx_latewarp.dll`
- Steam account with **THE FINALS** in the library (free; **no need to install it**)
- Steam mobile app for the QR sign-in (one time)

The patched runtime is built from VODKA's GPL source at commit `ad61e45734ef` plus the patch in
this repository. See [SOURCE.md](SOURCE.md) and the [latest release](https://github.com/lungenkrebs/vodka-reflex2-xess/releases/latest).

## Quick start

0. **Download this repository** (green **Code** button -> *Download ZIP*) and extract it anywhere.
1. Install VODKA 0.7.0 and start it once (so `%APPDATA%\app.skuza.vodka\launcher-config.json` exists).
2. Double-click **`Reflex2.cmd`**.
3. Choose **`1` — Play with Reflex 2**.
   - On first run it downloads the patched `vodka.exe`, backs up the original, downloads
     `nvngx_latewarp.dll` from THE FINALS via your Steam login (QR), and sets `frame_warp = on`.
4. Play. In **F9** the line changes from `frame warp calibrating` to
   `Reflex 2 (NGX) | … us GPU | input age … ms | … deg`.

## Menu

| Option | What it does |
|---|---|
| `1` | Play with Reflex 2 (installs/updates automatically if needed) |
| `2` | Play without Reflex 2 (for an A/B comparison) |
| `3` | Toggle `frame_warp` on/off without starting |
| `4` | Install / repair the patch and the latewarp DLL |
| `5` | Restore the original `vodka.exe` from the automatic backup |
| `6` | Show the last Frame Warp log lines |
| `0` | Quit |

The header always shows: VODKA version, patch state, DLL, `frame_warp`, and the last warp telemetry.

## How to see that it works

- **F9**: `Reflex 2 (NGX)` with `input age`; with warp ~10–25 ms, otherwise roughly one frame
  (30 fps -> ~35–50 ms).
- **First person** (F7) and **mouse look**; calibration takes 1–2 seconds of real camera movement.
- While turning fast, a smeared strip appears at the screen edge — that is the warp.
- FPS do **not** change (30 fps stays 33.3 ms); the warp reduces camera latency, not frame time.
- Log: `%APPDATA%\app.skuza.vodka\logs\launcher.log`, look for
  `frame warp (Reflex 2): NGX feature 15 created` and `telemetry … warped=…`.

## Frame generation notes

- **XeSS FG** (`frame_generator = xess`): works with this patch (the reason for it).
- **DLSS FG** (`frame_generator = dlss`): works in stock VODKA already; with the patch it keeps working.
- Without frame generation the warp is the cleanest, but at low fps the effect is subtle.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `Patch: NOT installed` | Menu `4`; make sure VODKA is 0.7.0 |
| `latewarp DLL: MISSING` | Menu `4`; THE FINALS must be in the Steam library |
| F9 stays `frame warp calibrating` | Play (not menus), first person, move the mouse 1–2 s |
| No `input age` line | `frame_warp` is off (menu `3`) or the patch is not installed |
| Double edges around the character (third person) | Warp is a first-person feature (F7). The start script already caps it with `LARP_FRAME_WARP_MAX_DEG=1.2` and `LARP_FRAME_WARP_INPUT_DELAY_MS=8`; calmer: `0.8` / `15`. With XeSS FG off you can tell whether the FG itself ghosts |
| Ghosting when turning fast | Try `frame_generator = dlss`, or turn the warp off for that session |
| Steam download: "not available from this account" | Add THE FINALS to your Steam library (free), retry `4` |

## Uninstall

Menu **`5` — Restore the original VODKA exe** copies the newest
`vodka.exe.bak-<date>` back. The latewarp DLL can stay; nothing else is modified.
To remove everything, also delete `dlss\nvngx_latewarp.dll` and set `frame_warp = off`.

## Legal / source

This repository contains **no game files and no NVIDIA binaries**. The installer downloads
`nvngx_latewarp.dll` from the user's own Steam account. VODKA and this patch are
**GPL-3.0-or-later**; the corresponding source for the released `vodka.exe` is the upstream
VODKA repository at commit `ad61e45734ef` plus the patch in [`patch/`](patch/). See [SOURCE.md](SOURCE.md).

## Credits

- [VODKA](https://github.com/skuza-oss/vodka) by skuza — the runtime and the Frame Warp implementation.
- NVIDIA Reflex 2 / `nvngx_latewarp.dll` — NVIDIA / THE FINALS (not included).
- The patch was written for this demo; it is intentionally tiny and easy to upstream.
