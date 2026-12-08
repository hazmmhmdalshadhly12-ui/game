# Godot_Project — THE LAST SIN: The Sin-Eater (Phase 2 prototype)

> **Branch:** `migration/godot-prototype` (from `main` @ `2d155c9`)
> **Engine:** Godot 4.6-stable (`4.6.stable.official.89cea1439`) — `gl_compatibility` renderer (OpenGL 3.3)
> **Target device:** Intel Core i3 (3rd gen) · Intel HD Graphics 4000 · 16GB RAM · HDD · Windows — 1280×720
> **Origin:** this folder was created by the Phase-2 migration task. It does NOT touch `03_Unreal/`, `02_Art/`, `05_Narrative/` originals in any way.

## What this prototype is

A small, *runnable* Gothic-mystery village slice built entirely from Godot primitives (boxes/capsules, ~45 meshes, 2 lights, distance fog) — deliberately cheap for the Ivy Bridge iGPU, styled with the **original palette from `05_Narrative/world/blackthorne_blockout.json`** (SLT slate, INK ink, MSS moor, CDL candle, PPR paper).

1. **Main scene** `scenes/main/village.tscn` — moor ground, boundary stone, cottage row, the inn, dead trees, drystone wall, October overcast lighting + light valley fog + one warm candle light.
2. **Edmund Vale** — `scripts/player/edmund_player.gd` (CharacterBody3D): walk 1.1 m/s, run 2.1 m/s (Shift), no jump by design.
3. **Third-person camera** — `scripts/camera/third_person_rig.gd` (SpringArm3D, mouse orbit, ESC releases mouse).
4. **Interaction** — `scripts/interaction/` (Area3D items + scanner, E to interact).
5. **Real game data** — `scripts/narrative/narrative_core.gd` loads UNMODIFIED copies of the repo's own JSON: 16 evidence entries, Gwendolyn's 12-node dialogue tree, world blockout (21 buildings, 14 interactables, palette, fog).
6. **UI** — title + controls overlay (H), evidence journal (J) showing real evidence fields, FPS counter (F).

## Controls

| Key | Action |
|---|---|
| WASD / arrows | walk |
| Shift (hold) | run |
| Mouse | third-person camera |
| E | interact / collect evidence |
| J | investigation ledger (journal) |
| H | title/controls overlay |
| F | FPS counter |
| Esc | release / recapture mouse |

## How to run

### Editor (Windows — your machine)
1. Install **Godot 4.6-stable** (standard build, no .NET needed): <https://godotengine.org/download> — no account, no installer, just unzip.
2. Open Godot → **Import** → select `Godot_Project/project.godot` → **Import & Edit**. First open runs the resource import (~seconds — the project is tiny).
3. Press **F5** (Play Main Scene). 1280×720 window, Compatibility renderer.

### Headless self-test (any OS, no display)
```
TLS_TEST=1 godot --headless --path Godot_Project
```
The scene boots, runs the built-in self-test, prints `TLS-SELFTEST result=PASS|FAIL(n)` and exits with code 0/1. On Windows PowerShell: `$env:TLS_TEST=1; & "Godot.exe" --headless --path Godot_Project`.

## Verified in this environment (Linux sandbox, headless)

| Check | Result |
|---|---|
| `--import` pass | no script errors, no warnings |
| Headless self-test `TLS_TEST=1` | **PASS** (5/5 categories, 0 failures) |
| Close→reopen ×3 (fresh process each time) | PASS, PASS, 0 script errors |
| Runtime memory (game, headless) | VmRSS **110 MB** / VmPeak 370 MB |
| FPS in sandbox (NOT the target device) | ~145 headless — meaningless for your GPU, must be measured locally with F |

What the self-test actually asserts (real data, not placeholders):
- `evidence_slice.json` → **16** evidence entries loaded
- `dlg_gwendolyn.json` → **12** dialogue nodes, npc `CHR-03`, ROOT→first-choice walk resolves to a live node
- `blackthorne_blockout.json` → **21** buildings, **14** interactables, **7** palette entries
- `collect_evidence("EVD-DISH")` / `"EVD-GRAVE")` return the real entries
- ≥3 interactable Area3D nodes present in the scene tree

**NOT tested here (needs your Windows machine, honestly stated):** real GL 3.3 rendering on the HD 4000 driver, windowed input feel, mouse capture, visible lighting/fog look, target FPS. The sandbox has no display and no Intel GPU — no claim is made about them.

## Layout

```
Godot_Project/
├── project.godot          # gl_compatibility + 1280x720 + input map
├── scenes/
│   ├── main/village.tscn  # the runnable scene (all 7 required elements)
│   └── ui/                # title+controls overlay, journal
├── scripts/
│   ├── player/edmund_player.gd
│   ├── camera/third_person_rig.gd
│   ├── interaction/interactable.gd + interaction_scanner.gd
│   ├── narrative/narrative_core.gd   # loads the original JSON
│   ├── evidence/village.gd           # world builder + self-test
│   └── ui/journal_ui.gd + title_controls_ui.gd
├── data/narrative/        # UNMODIFIED copies of 05_Narrative JSON (source of truth stays in 05_Narrative)
├── tests/test_village.gd
└── docs/                  # phase-2 report
```

## Known issues (honest list)

1. Edmund is a capsule + coat-box with a floating label (no skeletal model yet — the real FBX import from `02_Art/exports/fbx/tls_chr_001_edmund_vale_v001.fbx` is phase 3; deliberately deferred to keep this phase truly runnable).
2. Buildings are stylized boxes; the real KIT FBX assets land in phase 5.
3. Gwendolyn's dialogue is *loaded and walked by the self-test* but has no in-game dialogue UI yet (phase 4).
4. Vsync is ON (mode 2); if local FPS disappoints, try disabling vsync in display settings first.
5. No save/load yet (phase 4).

## Next phase gate

The prototype is fit to proceed to **Phase 3** (Edmund real mesh + movement tuning) *after* one local Windows check: open the project, press F5, walk around, confirm it renders on the HD 4000 driver and note the FPS number. If that fails, the documented fallback is in `docs/` phase-2 report §4.

---

## Phase 3 — Blackthorne Village (feature/blackthorne-village)

The main scene is now `scenes/world/village/blackthorne.tscn`: the FULL explorable village (9 landmark sites, 6 enterable interiors, 33 unified interactables — doors/drawers/readables/lights/evidence, 252 collision bodies, world bounds, forest ring, two exits with signs, ambient wind from `04_Audio`). See `docs/PHASE3_VILLAGE_REPORT.md`.

Run exactly as before (Godot 4.6 → Import project.godot → F5). Headless: `TLS_TEST=1 godot --headless --path Godot_Project`.
