# Edmund Gameplay — Integration Contract with Blackthorne

> Branch `feature/edmund-gameplay` (from `migration/godot-prototype`).
> This document is for the agent/developer owning the **village scene**
> (`Godot_Project/scenes/main/village.tscn` + `scripts/evidence/village.gd`).
> Those two files were **not modified** on this branch — everything below
> explains how the new systems attach to them as-is.

## 1. What the village scene gets automatically (zero changes)

`village.tscn` instantiates `scripts/player/edmund_player.gd` on
`EdmundVale`. The upgraded script, at `_ready()`:

1. Builds the **real character** inside `EdmundVale/Visual`:
   `Visual/TLS_Rig_Human_Edmund/Skeleton3D` + 12 skinned meshes (body +
   7-piece 1847 outfit). The legacy capsule meshes and `BodyLabel` are
   hidden automatically (not deleted).
2. Creates `EdmundVale/AnimationPlayer` (named deterministically) and
   loads the 10-animation procedural library.
3. Keeps the scene's existing `CameraRig`, `InteractionScanner`,
   `Collision` nodes — they are used, not replaced.

Verified by `TLS_TEST=1` on the village scene: **PASS** (all 5 original
self-test sections + evidence/dialogue/world counts unchanged).

## 2. Autoloads (registered in project.godot, load order)

| Autoload | Responsibility |
|---|---|
| `SkillSystem` | 5 skills, XP/levels, gameplay-effect API |
| `CaseManager` | evidence ledger, examination, linking, insights, notes, memory |
| `DialogueRunner` | canon NPC dialogue trees, flags/trust/tension |
| `SaveSystem` | `user://tls_save_v3.json` save/load |
| `EdmundUI` | panels, HUD, input routing, inspect flow |

## 3. Groups (the whole integration surface)

| Group | Who joins | Consumer |
|---|---|---|
| `player` | EdmundVale (added by the player script) | DialogueRunner lock, SaveSystem, EdmundUI |
| `interactables` | evidence props (Area3D, existing village contract), NPCs (`npc_base.gd`), hidden clues (after reveal) | `interaction_scanner.gd` |
| `npcs` | NPC base scenes | scene-wide queries |
| `narrative_core` | the scene's NarrativeCore node (village already has it) | CaseManager catch-up, interactable.gd |
| `obs_hidden` | *(optional)* hidden clues — visibility contract, see §5 | EdmundUI/SkillSystem |

## 4. Signals other systems may subscribe to

```
SkillSystem.skill_xp_gained(skill, amount, reason)
SkillSystem.skill_level_up(skill, new_level)
SkillSystem.skills_changed
CaseManager.evidence_collected_sig(ev: Dictionary)
CaseManager.evidence_examined(ev)
CaseManager.link_made(link)
CaseManager.link_rejected(a, b, reason)
CaseManager.insight_unlocked(insight)
CaseManager.note_added(note) / memory_recorded(entry) / case_changed
DialogueRunner.dialogue_started(npc_id, npc_name)
DialogueRunner.node_entered(node, choices)
DialogueRunner.dialogue_finished(npc_id)
DialogueRunner.trust_changed(npc_id, trust) / tension_changed(t)
SaveSystem.game_saved / game_loaded
Player (EdmundVale): state_changed(s) · interacted(area) · inspect_started · inspect_ended
EdmundUI.hud ticker: hud.tick(text) — or EdmundUI.tick(text)
```

## 5. Placing content in the village with the new systems

### NPCs (canon only — CHR-03/04/06/13/17)
Attach `scripts/npc/npc_base.gd` to a Node3D with children `Visual` (any
mesh) and `PromptLabel` (Label3D). Set `npc_id = "CHR-03"` etc. It joins
`interactables` automatically; E starts the canon dialogue; the player
locks, faces the NPC, and the DialogueUI appears. **The placeholder
capsule visual is temporary** — swap the `Visual` subtree when real NPC
models arrive; the script does not care.

### Hidden observation clues
Attach `scripts/interaction/hidden_clue.gd` to an Area3D with a
`PromptLabel` child. Set `evidence_id`, `observation_level_required`.
It stays invisible until `SkillSystem.level("observation") >= required`,
then joins `interactables`.

### Evidence props
The existing `village.gd::_make_interactable()` contract is unchanged —
props already flow into CaseManager (catch-up sync, load-order safe).

## 6. Skill effects the village can rely on

| Skill | Effect call site | Gameplay result |
|---|---|---|
| Observation | `interaction_scanner.current_radius()` ×(1+0.15·(lvl−1)) | wider interaction reach; hidden clues reveal |
| Investigation | `CaseManager.examine_evidence()` | `examine_detail` unlocks; `inspect_hold_seconds()` shortens |
| Deduction | `CaseManager.try_link()` | linking requires lvl≥1; budget = lvl |
| Memory | `CaseManager.memory_recap()` | journal keeps `2+2·lvl` clear entries |
| Dialogue Insight | `DialogueRunner._choice_allowed()` | perception choices from `insight_overlays.json` |

## 7. Save format

`user://tls_save_v3.json`, version 3: `{version, saved_at, skills, case,
dialogue, player}`. Load order independent; unknown keys ignored.

## 8. Run/test commands (Godot 4.6-stable)

```bash
godot --headless --path Godot_Project --import
TLS_TEST=1 godot --headless --path Godot_Project res://scenes/main/village.tscn
TLS_TEST=1 godot --headless --path Godot_Project res://scenes/edmund/investigation_room.tscn
godot --headless --path Godot_Project res://tests/test_character_core.tscn
godot --headless --path Godot_Project res://tests/test_player_movement.tscn
godot --headless --path Godot_Project --script tests/test_systems.gd
```
All exit code 0 = PASS.
