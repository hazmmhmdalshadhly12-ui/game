# Integration Report — The Playable Vertical Slice

> Branch `migration/godot-prototype` · base `a6020a4` → merged
> `feature/blackthorne-village` (1 commit) + `feature/edmund-gameplay`
> (5 commits) + integration commits. Engine Godot **4.6-stable**,
> Compatibility renderer (OpenGL 3.3 — no Vulkan), per the target device
> contract (i3-3rd-gen / Intel HD 4000 / 16GB / HDD / Windows).

## 1. Merge record (all work preserved)

| Step | Commit | Note |
|---|---|---|
| Safe copy | branch `backup/migration-pre-merge` (pushed) | pre-merge snapshot of the base |
| Inspect | — | both branches' diffs reviewed file-by-file; overlap = `project.godot` (different hunks) + 1 .import |
| Merge village | `37a7791` | --no-ff; village builder/unified interactables/reading overlay/ambience kept whole |
| Merge edmund | `c9e4698` | --no-ff; character/systems/UI kept whole |
| Verify import | `fdba246` | merged project imports with 0 errors |
| Integrate | `2b19f70` | gameplay layer + game flow + settings + menus |
| Fix + e2e | `fa10ae7` | scanner NPC contract + flow suite |
| Docs & build | (final commit) | report, run instructions, export presets |

**No agent's work was deleted.** Village-owned files
(`blackthorne.tscn` content, `village.gd`, `unified_interactable.gd`,
`village_builder.gd`, old `journal.tscn`/`title_controls`) are intact —
integration happened additively (one new child node `GameplayLayer`) or
at runtime (the old phase-2 journal overlay is replaced in memory, its
source untouched).

## 2. Systems complete and verified

| System | State | Verified by |
|---|---|---|
| Blackthorne world (9 sites, 6 interiors, 33 interactables, 252 colliders, world bounds) | ✅ complete | village self-test |
| Real Edmund character (65-bone rig + 1847 outfit) in the world | ✅ complete | flow test "[3] real character rig in world" |
| Movement (walk 1.1 / run 2.1 m/s, accel, camera-relative, wall collision) | ✅ complete | movement suite + flow walk (1.62 m) |
| Animation set (10 procedural states, speed-matched, crossfaded) | ✅ complete (procedural) | character suite |
| Third-person camera (behind-shoulder, collision arm, sensitivity setting) | ✅ complete | movement suite + settings test |
| Unified interaction (doors w/ story gates, drawers, reading overlay, lights, evidence) | ✅ complete | village self-test kinds check |
| Evidence ledger (collect/examine/categories/link/insights/notes/memory) | ✅ complete | systems suite (37 checks) |
| Skills ×5 with gameplay effects | ✅ complete | systems + flow |
| Dialogue (5 canon NPCs + perception overlay + trust/tension) | ✅ complete | systems + flow (E-dialogue) |
| Journal (4 tabs, linking UI, memory recap) | ✅ complete | flow |
| Save/Load v3 (evidence/skills/conversations/position; no evidence loss) | ✅ complete | systems + flow rollback |
| Main menu (New/Continue/Settings/Credits/Exit) | ✅ complete | flow |
| Intro (4 narrated cards) → world transition | ✅ complete | flow |
| Progression (objective HUD, conversation/evidence counts, story conclusion, moor-gate ending) | ✅ complete | flow |
| Settings (volume/sensitivity/graphics Low-Med/resolution/fullscreen, persisted) | ✅ complete | settings live-apply tests |
| Pause menu (Resume/Journal/Settings/Save/Load/Main Menu) | ✅ complete | flow (panels) |
| Flag bridge (dialogues unlock village story doors) | ✅ complete | runtime bridge, covered via gate flow |

## 3. Vertical slice play-through (what a new player can do, no editor)

Boot `TLS_Windows_x86_64.exe` / `TLS_Linux.x86_64` → New Game → read the
four intro cards → control Edmund in the full village → walk the south
road → talk to Gwendolyn/Crane/Coles/Mair/Ifor → collect the dish, the
torn page, the grave entry, the ledger → examine closely (F) → open the
ledger (J) → draw a line between two pieces → **INS-REFUSAL** forms →
the conclusion objective completes → the moor gate now lets you leave →
slice summary → credits. Save at any pause; Continue restores everything.

**Automated proof:** `tests/test_game_flow.gd` simulates exactly this
loop headlessly — **37/37 checks PASS** (exit 0), including the real
E-press through the interaction scanner, the insight → boundary ending,
and save/mutate/load rollback.

## 4. Test results (all on the merged tree)

| Suite | Result |
|---|---|
| village self-test (world integrity + doors/drawers/readers/lights/evidence + collision counts) | PASS |
| character core (rig, 65 bones, anims) | PASS |
| player movement/interaction (physics) | PASS |
| systems (skills/case/dialogue/save — 37 checks) | PASS |
| investigation room (16 checks) | PASS |
| **game flow e2e (37 checks)** | **PASS** |

Exported build sanity: the **Linux binary was executed headless in this
sandbox and boots to the main menu with 0 errors** (`--quit-after 120`,
exit 0).

## 5. Temporary / placeholder systems (honest list)

1. **NPC bodies**: dark capsules + name labels (dialogue/interaction are
   real). Swap the `Visual` subtree when real NPC models arrive.
2. **Animations**: procedural set (the repo's FBX captures are
   low-amplitude test anims — kept side-by-side in `anim_preview.tscn`).
   No foot IK (speed-matched playback only).
3. **Old phase-2 journal overlay**: replaced at runtime by the ledger
   (source files preserved for the village branch's compatibility).
4. **Intro art**: text cards on parchment — no illustrated frames yet.
5. **Day-2+ content**: Ifor's dialogue is canon C2 data; slice covers
   Day 1–2 scope only.

## 6. Remaining issues / known bugs

1. Village doors reset closed on save-load (collected evidence and all
   other state persist; door swings are not serialized yet).
2. Foot sliding during accel/decel ramps (no IK).
3. Windows build not executed in this sandbox (no Windows host) —
   produced by official cross-export; the identical Linux export was
   executed and verified.
4. Performance on the actual i3/HD-4000 device is unmeasured here; the
   compatibility renderer + Low tier settings are prepared, but per the
   sandbox rules the 144.9 FPS figure is NOT a target-device claim.
5. Dialogue perception overlay covers 8 node hooks; more can be added in
   `insight_overlays.json` without code changes.

## 7. Deliverables

- Runnable builds: `build/TLS_Windows_x86_64.exe`,
  `build/TLS_Linux.x86_64`, `build/README_RUN.txt` (also packaged as
  a zip in the delivery folder).
- Run instructions + controls: `build/README_RUN.txt`,
  `Godot_Project/docs/edmund_integration.md` (systems contract).
- This report: `reports/INTEGRATION_REPORT.md`.
- Last commit on `migration/godot-prototype`: see the push summary.
