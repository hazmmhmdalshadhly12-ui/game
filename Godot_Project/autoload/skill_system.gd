# SkillSystem — THE LAST SIN: Edmund's five investigative skills.
#
# Autoload: registered as "SkillSystem" in project.godot.
#
# Design rule: every skill MUST affect gameplay, not just show numbers.
#
#   Observation      — widens the interaction scanner radius (scanner asks
#                      observation_radius_scale()), reveals hidden world
#                      clues (nodes in group "obs_hidden" whose
#                      observation_level_required <= level), small XP for
#                      every evidence found in the world.
#   Investigation    — gates how deep an examined evidence reads out
#                      (examine_detail unlocks at level >= 1; the item's
#                      source line and reliability readout deepen), and
#                      shortens the required inspect hold time.
#   Deduction        — evidence linking in the journal REQUIRES level >= 1;
#                      each level adds one active link (link_budget()).
#   Memory           — journal "People & Events" recap: memory entries are
#                      recorded by dialogues/visits; recap_visible_count()
#                      limits how many the journal lists (older entries stay
#                      "blurry" until the skill grows).
#   Dialogue Insight — dialogue choices carrying requires_skill are only
#                      offered when level >= required (contradiction /
#                      perception picks), and grant XP when used.
#
# Levels 1..5. XP curve: 100 + 60*(level-1) to reach the next level.
extends Node

signal skill_xp_gained(skill: String, amount: int, reason: String)
signal skill_level_up(skill: String, new_level: int)
signal skills_changed

const SKILL_ORDER := [
	"observation", "investigation", "deduction", "memory", "dialogue_insight",
]

const SKILL_INFO := {
	"observation": {
		"name": "Observation",
		"desc": "Notices what does not belong. Widens the reach of your eye at scenes and reveals marks others step past.",
		"effect": "Interaction reach +15% per level · reveals hidden scene clues",
	},
	"investigation": {
		"name": "Investigation",
		"desc": "The coroner's patience. A close, slow reading of things and papers.",
		"effect": "Unlocks deep examination of evidence · faster inspection",
	},
	"deduction": {
		"name": "Deduction",
		"desc": "Two facts pressed together make a third. Draw lines between evidence in the ledger.",
		"effect": "Enables evidence linking · +1 active link per level",
	},
	"memory": {
		"name": "Memory",
		"desc": "Faces, names, debts. What Blackthorne told you, kept straight.",
		"effect": "Journal keeps more People & Events entries in clear recall",
	},
	"dialogue_insight": {
		"name": "Dialogue Insight",
		"desc": "Hears the sentence under the sentence. Opens perception choices when evidence backs them.",
		"effect": "Unlocks perception dialogue options · spots contradictions",
	},
}

var _levels := {}
var _xp := {}


func _ready() -> void:
	for s in SKILL_ORDER:
		_levels[s] = 1
		_xp[s] = 0


# ── queries ───────────────────────────────────────────────────────
func level(skill: String) -> int:
	return int(_levels.get(skill, 1))


func xp(skill: String) -> int:
	return int(_xp.get(skill, 0))


func xp_to_next(skill: String) -> int:
	return 100 + 60 * (level(skill) - 1)


func levels_snapshot() -> Dictionary:
	var snap := {}
	for s in SKILL_ORDER:
		snap[s] = {"level": _levels[s], "xp": _xp[s], "xp_to_next": xp_to_next(s)}
	return snap


# ── gameplay effects ──────────────────────────────────────────────
func observation_radius_scale() -> float:
	return 1.0 + 0.15 * float(level("observation") - 1)


func observation_reveals(required_level: int) -> bool:
	return level("observation") >= required_level


func examine_depth() -> int:
	return level("investigation")


# Seconds the player must hold the inspect pose before deep detail unlocks
# (Investigation speeds this up; never below 0.6 s).
func inspect_hold_seconds() -> float:
	return maxf(0.6, 2.2 - 0.35 * float(examine_depth() - 1))


func link_budget() -> int:
	return level("deduction")   # active links allowed on the deduction board


func can_link() -> bool:
	return level("deduction") >= 1


func recap_visible_count() -> int:
	return 2 + level("memory") * 2   # clear-recall entries in the journal


func dialogue_condition_ok(requires: Dictionary) -> bool:
	var skill_reqs: Dictionary = requires.get("skill", {})
	for skill in skill_reqs:
		if level(String(skill)) < int(skill_reqs[skill]):
			return false
	return true


# ── progression ───────────────────────────────────────────────────
func add_xp(skill: String, amount: int, reason: String = "") -> void:
	if not _levels.has(skill) or amount <= 0:
		return
	_xp[skill] = int(_xp[skill]) + amount
	skill_xp_gained.emit(skill, amount, reason)
	var leveled := false
	while _xp[skill] >= xp_to_next(skill) and level(skill) < 5:
		_xp[skill] = int(_xp[skill]) - xp_to_next(skill)
		_levels[skill] = level(skill) + 1
		leveled = true
		skill_level_up.emit(skill, level(skill))
	if leveled:
		skills_changed.emit()
	else:
		skills_changed.emit()


# ── reset (New Game) ──────────────────────────────────────────────
func reset() -> void:
	for s in SKILL_ORDER:
		_levels[s] = 1
		_xp[s] = 0
	skills_changed.emit()


# ── persistence ───────────────────────────────────────────────────
func save_state() -> Dictionary:
	var out := {}
	for s in SKILL_ORDER:
		out[s] = {"level": _levels[s], "xp": _xp[s]}
	return out


func load_state(data: Dictionary) -> void:
	for s in SKILL_ORDER:
		if data.has(s):
			_levels[s] = int(data[s].get("level", 1))
			_xp[s] = int(data[s].get("xp", 0))
	skills_changed.emit()
