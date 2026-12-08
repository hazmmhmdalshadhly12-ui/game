# PHASE 3 REPORT — Blackthorne Village (feature/blackthorne-village)

**Date:** 2026-12-08 · **Base branch:** `migration/godot-prototype` · **Engine:** Godot 4.6-stable, `gl_compatibility`

## 1. What was built

A complete, explorable 3D village replacing the primitive phase-2 slice — every site from the brief exists with its own visual identity (buttressed stone church + bell tower, timber-framed inn with hearth, whitewashed crofter's house, timber barn-house, thatched cottage, brick doctor's house with porch, fascia-front store…), plus interiors, roads, forest, gates and collision.

| Requirement | Delivered |
|---|---|
| Village square + center | well with roof, 2 market stalls, notice board (readable) |
| Stone houses (varied) | 2-storey slate house A + long whitewashed crofter B |
| Wooden/rural buildings | timber-framed house C (posts+girt, tarred look) |
| Historic church | St. Cynog: nave, buttresses, 8.5m bell tower, gothic windows, altar, pews |
| Old churchyard | 12 tilted headstones (varied, incl. Josiah's grave = real EVD-GRAVE), lychgate, low walls |
| Village inn | 2-level timber facade, hanging sign (readable), full common-room interior |
| General store | fascia sign (readable), display window, counter, shelves, goods, scales |
| Doctor's house | porch, brass plate (readable), day-book (readable, story clue), medicine cabinet |
| Edmund's cottage | thatched stone cottage: father's chair, ledger (EVD-LEDGER), letters drawer, hearth candle |
| Roads/lanes | 8 mud-lane segments connecting all sites |
| Forest around village | 56 trees ring (trunk + cone canopy, randomized heights/tilts) |
| Clear entrances/exits | Moor Gate (south, readable sign) + Mine Road arch (east, readable — Y Porth 1839 lore) |
| Interiors (6) | church, inn, store, doctor, Edmund's cottage, houses A/B/C — furniture, hearths, candles |

## 2. Interactivity — ONE unified system (no per-item code)

`scripts/world/unified_interactable.gd` — a single class handling all 6 kinds:
- **doors** (8): swing animation, collision auto-disables when open (never blocks), locks via narrative flags (`locked_by`) with story denial messages
- **drawers** (3): slide-out animation, hide evidence (inn = EVD-TORN-PAGE)
- **read** (9): notice board, inn sign, store fascia, doctor's brass plate & day-book, parish register, Josiah's letters, moor gate & mine road signs
- **evidence** (5): real IDs from 05_Narrative JSON — EVD-GRAVE, EVD-DISH, EVD-LEDGER, EVD-TORN-PAGE (through the real NarrativeCore)
- **light** (2): toggleable candles (inn table, Edmund's hearth)
- **examine**: flavor text everywhere (the well, the boundary stone, house rooms)

## 3. Visual detail (cheap on Compatibility renderer)

- **Materials library** (`materials_library.gd`): 18 shared materials with deterministic procedural noise textures (stone courses, wood planks, thatch bands, mottled mud/plaster) — buildings are NOT repeated cubes
- **1847 lighting**: overcast slate sun + warm candle omni lights (fire-orange hearths, CDL gold) — interiors lit without Vulkan features
- **Fog**: light valley fog (0.012 density) per the blockout's day-1 data
- **Ambience**: wind loop from the repo's own `04_Audio` (licensed placeholder set) with 3D falloff
- **Palette**: original blockout JSON colors (SLT/MSS/BRF/CDL/INK/PPR) — source of truth preserved

## 4. Collision & performance

- 252 StaticBody3D (every wall, roof, floor, tree, stall, pew collides)
- 4 invisible world-bounds walls — the player cannot fall off the map
- Door collision disables while open (tested by self-test 4d)
- Memory: **VmRSS 116 MB** (VmPeak 371 MB) — well within 16 GB
- Draw path: box/plane primitives + 2 light classes only; omni lights shadow-free; sun shadows capped at 40 m
- No Vulkan-dependent effects (no Reflections/SDF/SSAO); fog + vertex-friendly materials only

## 5. Verified HERE (Linux sandbox — honest boundary)

| Test | Result |
|---|---|
| Import pass | 0 script errors / 0 warnings |
| Self-test `TLS_TEST=1` (extended for village) | **PASS** — asserts: 33 interactables, doors=8/drawers=3/readers=9/lights=2/evidence=5, static_bodies=252, bounds_walls=4, door open→collision disabled→close→re-enabled, drawer open/close, reading overlay spawns, real evidence collected (16 total from JSON), dialogue walk |
| Real GL render via Xvfb (llvmpipe, 1280×720) | village drawn: 5,473 distinct colors, ~7,000 geometry-edge pixels, ~1,700 warm candle pixels — screenshot in `docs/village_render_1280x720.png` |
| Memory | VmRSS 116 MB |
| FPS | headless ~145 / software-render ~15 — **sandbox numbers only, no target-device claim** |

**Still needs your Windows machine:** the real HD 4000 driver behavior, actual target FPS with the full village on screen, input feel, sound through WASAPI. Walk the village once locally (F5) and report the F-key FPS number — that is the only remaining unknown.

## 6. Known issues (honest list)

1. Edmund is still the capsule placeholder (phase-4 player work — deliberately untouched per the brief: "do not modify the player controller").
2. Buildings are procedural primitives, not the KIT FBX meshes — the real `02_Art` FBX import is a later phase; the materials library keeps them visually distinct meanwhile.
3. Interiors load always (no interior streaming) — fine at this scale (252 bodies), revisit if the world grows 10×.
4. NPC posts exist but no villagers walk yet (NPC schedules are a later phase).
5. Door tween is 0.45 s fixed; no sound on door open (foley assets exist but wiring deferred).
6. The reading overlay's mouse-capture toggle assumes a captured mouse at start (fine for gameplay, slight quirk in editor preview).

## 7. How to run

1. Godot 4.6-stable → Import `Godot_Project/project.godot` → **F5** (main scene is now `scenes/world/village/blackthorne.tscn`).
2. Walk the square → church door [E] → enter, altar, register [E] → out → inn → drawer → store/doctor's → Edmund's cottage west lane → the sin-dish by the boundary stone → moor gate south.
3. Headless check: `TLS_TEST=1 godot --headless --path Godot_Project` → expects `TLS-SELFTEST result=PASS`, exit 0.

## 8. File map (new files this branch — originals untouched)

```
Godot_Project/
├── scenes/world/village/blackthorne.tscn   ← NEW main scene (9 sites)
├── scripts/world/
│   ├── village_builder.gd                   ← the whole village construction
│   ├── materials_library.gd                 ← 18 procedural materials
│   └── unified_interactable.gd              ← the ONE interaction system
├── scripts/ui/reading_overlay.gd            ← shared reading UI
├── assets/audio/*.wav                       ← copies of 04_Audio originals
└── docs/village_render_1280x720.png         ← render proof
```

Modified (2 files, additive only): `scripts/evidence/village.gd` (self-test extension + ambience + village-world hookup; the old primitive builder kept as fallback for the phase-2 branch) and `project.godot` (main scene path).
