# Edmund Gameplay — Test Results & Delivery Report

> Branch `feature/edmund-gameplay` · Engine: Godot **4.6-stable** (exact
> version the project targets: `4.6.stable.official.89cea1439`) ·
> Renderer: gl_compatibility (as configured for the target device).
> All results below are from real headless runs of this branch, not claims.

## 1. Test runs (exit code = 0 required for PASS)

| # | Suite | Command | Result |
|---|---|---|---|
| 1 | Character core (rig+anims) | `godot --headless --path Godot_Project res://tests/test_character_core.tscn` | **PASS** |
| 2 | Player movement+interaction (real physics) | `godot --headless --path Godot_Project res://tests/test_player_movement.tscn` | **PASS** |
| 3 | Systems (skills/case/dialogue/save) | `godot --headless --path Godot_Project --script tests/test_systems.gd` | **PASS** (37 checks) |
| 4 | Investigation room (full loop) | `TLS_TEST=1 godot --headless --path Godot_Project res://scenes/edmund/investigation_room.tscn` | **PASS** (16 checks) |
| 5 | Village backward-compat | `TLS_TEST=1 godot --headless --path Godot_Project res://scenes/main/village.tscn` | **PASS** |

### What each suite actually verifies

1. **Character core** — 65-bone skeleton, head at 1.53 m, 12 merged skinned
   meshes, all 10 procedural animations exist with tracks, playback moves
   bones (walk thigh delta > 0.1 rad), feet below pelvis (upright rig).
2. **Player movement** — walk speed 1.10 m/s (spec 1.1), run 2.10 m/s
   (spec 2.1), wall collision stops the body without penetration,
   walk/run/idle/interact animations engage through the state machine,
   E-interaction fires scanner→interactable→player notify, input lock
   freezes the body (dialogue guard).
3. **Systems** — XP→level curve, Observation radius scaling (×1.15 @ lvl2),
   evidence grant/examine (deep detail gated by Investigation), valid link
   accepted via the data's own `link_rules`, insight `INS-REFUSAL` forms
   from completed link path, invalid pair rejected, link budget enforced
   at Deduction lvl 1 and grows with the level, memory dedupe, 5 canon
   dialogue trees + names, trust deltas, perception choice appears exactly
   when skill+evidence requirements hold and jumps to the existing canon
   node, save/load roundtrip with rollback verification.
4. **Investigation room** — real rig in scene, interactables, canon NPC
   dialogue start/lock/unlock, UI panels open/close cycle, evidence
   collection through the village-compatible E-path, examine detail,
   hidden clue gated by Observation 1→2 reveal + evidence grant.
5. **Village** — all original self-test sections still PASS with every
   new autoload active and the real character rig built inside the
   village scene (no village file touched).

## 2. Sandbox FPS note

Village self-test measured 144.9 FPS in this headless sandbox — this says
nothing about the target Intel HD 4000 device; it only confirms the frame
loop is alive and cheap. No on-device claim is made.

## 3. Honest limitations

- **Animations are procedural, not mocap-grade.** The repo's imported FBX
  captures (`tls_anm_001/002`) are low-amplitude test anims (largest bone
  delta 0.244 rad) and are shown side-by-side in `anim_preview.tscn` as
  reference only. The playable set (idle/walk/run/turn/start/stop/
  interact/inspect/read) is authored in code on measured bone axes.
- **No foot IK.** Playback rate is matched to ground speed (anti-slide)
  but perfect foot planting is not implemented; tiny sliding remains on
  accel/decel ramps.
- **NPC visuals are placeholders** (dark capsule + name label) until real
  NPC models exist; the NPC script takes any `Visual` subtree.
- **No visual screenshots** — this sandbox has no GPU/display; every
  verification is numeric/logical (see the no-screenshots statement in
  reports/M3_EVIDENCE/ for the same limitation on earlier milestones).
- Dialogue choices from the canon JSON carry no `requires` fields, so
  all vanilla choices are always available; only the overlay perception
  choices are gated (by design — canon files untouched).

## 4. Remaining work (suggested order)

1. Real NPC models from the character team → drop into `npc_base` Visual.
2. Author-quality animations (Blender pipeline already in-repo) → bake
   into the `edmund` animation library; the AnimationPlayer/state machine
   needs no changes.
3. Connect `CaseManager.notes` categories to the deduction board UI the
   narrative milestone plans (hypotheses/accusations are NOT implemented
   here — they belong to the M3.7 pillars system).
4. Wire `EdmundUI` open/close states with the village title/controls
   overlay (H) to avoid double overlays during cutscenes.
5. Inventory currently derives from evidence categories only; add real
   tools when the story requires them.

## 5. Commits on this branch

```
97e62f8 edmund-ui+scenes: historical UI suite, investigation room, scene set
8b8a125 edmund-systems: skills, case manager, dialogue runner, save system
7d3feaf edmund-core: real character in-game — player v2, camera fix, movement tests
cfff774 edmund-core: import real Edmund Vale FBX assets + import probes
```
Base: `migration/godot-prototype` @ `a6020a4`.
