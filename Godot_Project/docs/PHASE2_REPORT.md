# PHASE 2 REPORT — THE LAST SIN: Godot runnable prototype

**Date:** 2026-12-08 · **Branch:** `migration/godot-prototype` (from `main` @ `2d155c9`) · **Engine verified:** Godot `4.6.stable.official.89cea1439` (`gl_compatibility` / OpenGL 3.3 path)

---

## 1. Scope honored

Phase 2 asked for a *runnable prototype*, not a plan. Delivered: a small Gothic-mystery village slice (moor, boundary stone, cottage row, inn, dead trees, drystone wall), Edmund (walk/run, no jump by design), third-person mouse camera, one interaction loop, title/controls UI, journal UI, real narrative JSON loaded from the repo's own data. **No file outside `Godot_Project/` was created, deleted or modified.** `03_Unreal/`, `02_Art/`, `05_Narrative/` untouched — `git status` before commit shows only new files under `Godot_Project/`.

## 2. Files created (all new, all inside Godot_Project/)

| File | Role |
|---|---|
| `project.godot` | gl_compatibility renderer, 1280×720, full input map (WASD/E/J/H/F) |
| `scenes/main/village.tscn` | main scene: Edmund body+collision+camera rig+scanner, NarrativeCore |
| `scenes/ui/title_controls.tscn` + `scripts/ui/title_controls_ui.gd` | game name + controls overlay (H) |
| `scenes/ui/journal.tscn` + `scripts/ui/journal_ui.gd` | evidence journal (J) — real evidence fields |
| `scripts/player/edmund_player.gd` | walk 1.1 m/s / run 2.1 m/s, rotate-toward-motion |
| `scripts/camera/third_person_rig.gd` | SpringArm shoulder camera, mouse orbit, ESC toggle |
| `scripts/interaction/interactable.gd` | Area3D interactables, evidence collection |
| `scripts/interaction/interaction_scanner.gd` | nearest-in-range prompt + E key |
| `scripts/narrative/narrative_core.gd` | loads ORIGINAL JSON (16 evidence, 12-node dialogue, world blockout) |
| `scripts/evidence/village.gd` | procedural world builder + built-in self-test (TLS_TEST=1) |
| `data/narrative/*.json` (3 files) | unmodified copies of `05_Narrative` originals (source of truth stays there) |
| `tests/test_village.gd` | headless test entry |
| `docs/phase2_sandbox_render.png` | rendered-frame proof from the sandbox |
| `README.md`, `docs/PHASE2_REPORT.md` | this documentation |

## 3. Actual test results (this Linux sandbox, repeated runs)

| # | Check | Result |
|---|---|---|
| 1 | `--import` (resource import pass) | **no script errors / no warnings** |
| 2 | Headless self-test `TLS_TEST=1` | `TLS-SELFTEST result=PASS` — asserts: 16 evidence, 12 dialogue nodes (npc CHR-03), 21 world buildings, 14 interactables, 7 palette entries, ROOT→first-choice dialogue walk, `EVD-DISH`/`EVD-GRAVE` collect, ≥3 interactables in tree |
| 3 | Close→reopen ×3 fresh processes | PASS, PASS, 0 script errors (stable reopen) |
| 4 | Runtime memory | **VmRSS 110 MB** (VmPeak 370 MB during load) — trivial for 16 GB RAM |
| 5 | Real GL render via Xvfb + Mesa llvmpipe, 1280×720 | Compatibility renderer drew a real frame: verified `phase2_sandbox_render.png` — 3,559 distinct colors, ~8,000 edge pixels (geometry), ~2,500 warm CDL pixels (candle windows/label), fog gradient present. Audio falls back to dummy driver (no sound card in sandbox — expected) |
| 6 | FPS measured | **~145 headless / ~15 llvmpipe-software** — **these numbers describe THIS sandbox only, NOT the target device. No target-device FPS claim is made.** |

## 4. What still needs the user's local Windows test (honest boundary)

The sandbox has no display hardware and no Intel GPU. On the i3/HD 4000 machine, run once:
1. Install Godot 4.6-stable (unzip, no account).
2. Import `Godot_Project/project.godot` → press **F5**.
3. Confirm: window opens, WASD moves Edmund, mouse orbits camera, walking to the amber-glowing dish near the boundary stone and pressing **E** shows the real evidence text; **J** opens the journal; **F** shows FPS.
4. Update the Intel driver first if OpenGL misbehaves (15.33.47.5059+ fixes known HD 4000 OpenGL slowness on Win10 — documented in the phase-1 report).
5. If fps < ~25: disable vsync, shrink window to 1152×648, drop shadow distance to 25 — all one-line edits listed in README "tuning".

## 5. Known issues (full list, no omissions)

1. Edmund is a capsule+coat placeholder mesh (real `tls_chr_001_edmund_vale_v001.fbx` import is phase 3 — deferred deliberately so this phase stays minimal and runnable).
2. Buildings are stylized primitive boxes (real KIT FBX assets: phase 5).
3. Gwendolyn dialogue tree is loaded and walked by tests, but no in-game dialogue UI yet (phase 4).
4. No save/load yet (phase 4).
5. V-sync warning under llvmpipe (sandbox artifact; harmless).
6. Audio falls back to dummy driver in sandbox (no sound card); on Windows it should use WASAPI — verify locally.
7. Movement/camera *feel* (deadzones, sensitivity) is untuned pending local playtest.

## 6. Verdict

The prototype **runs green**: clean import, PASS self-test ×3 reopen cycles, real 3D frame rendered under Compatibility renderer, 110 MB RAM. It is **fit to proceed to phase 3** *conditionally* on one local Windows smoke test (§4) — the only remaining unknown is the HD 4000 driver behavior, which no sandbox can answer. Nothing in the original project was modified; `main` and `migration/godot-engine` remain exactly as they were.
