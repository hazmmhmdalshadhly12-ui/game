# DialogueRunner — expandable dialogue system for THE LAST SIN.
#
# Autoload: registered as "DialogueRunner" in project.godot.
#
# Data: UNMODIFIED copies of the ORIGINAL 05_Narrative dialogue trees in
# Godot_Project/data/dialogues/ (5 canon NPCs — no invented characters).
# The original files carry: on_enter {set_flags, give_evidence, trust_delta,
# tension_delta} and choices {effects, next}.
#
# Skill hooks are added as an OVERLAY (data/dialogues/insight_overlays.json):
# perception choices keyed by node id, each with requires {skill: {...},
# evidence: [...]} — the original canon files stay untouched.
#
# Effects handled: set_flags, trust_delta (per NPC), tension_delta,
# give_evidence (-> CaseManager), memory recording (People & Events).
extends Node

signal dialogue_started(npc_id: String, npc_name: String)
signal node_entered(node: Dictionary, choices: Array)
signal dialogue_finished(npc_id: String)
signal trust_changed(npc_id: String, trust: int)
signal tension_changed(tension: float)

const DIALOGUES_DIR := "res://data/dialogues/"
const OVERLAY_PATH := "res://data/dialogues/insight_overlays.json"

# canon NPC registry (05_Narrative/sim — names and initial trust)
const NPC_REGISTRY := {
	"CHR-03": {"name": "Gwendolyn Meredith", "trust": 15, "dialogue": "dlg_chr003_gwendolyn_c1.json"},
	"CHR-04": {"name": "Rev. Silas Crane", "trust": -10, "dialogue": "dlg_chr004_crane_c1.json"},
	"CHR-06": {"name": "Mair Hughes", "trust": 0, "dialogue": "dlg_chr006_mair_c1.json"},
	"CHR-13": {"name": "Bedwyr Coles", "trust": 0, "dialogue": "dlg_chr013_coles_c1.json"},
	"CHR-17": {"name": "Ifor Meredith", "trust": 20, "dialogue": "dlg_chr017_ifor_c2.json"},
}

var _trees := {}          # npc_id -> dialogue tree dict
var _overlay := {}        # node_id -> [extra choices]
var session_flags := {}
var session_trust := {}   # npc_id -> int
var session_tension := 0.0
var active_npc := ""
var _current_node := {}


func _ready() -> void:
	for npc_id in NPC_REGISTRY:
		session_trust[npc_id] = int(NPC_REGISTRY[npc_id].get("trust", 0))
	_load_all()


func _load_all() -> void:
	for npc_id in NPC_REGISTRY:
		var path := DIALOGUES_DIR + String(NPC_REGISTRY[npc_id].get("dialogue", ""))
		var parsed: Variant = _read_json(path)
		if parsed is Dictionary:
			_trees[npc_id] = parsed
	var ov: Variant = _read_json(OVERLAY_PATH)
	if ov is Dictionary:
		_overlay = ov.get("overlay", {})


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_warning("DialogueRunner: missing %s (skipped)" % path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


# ── session ───────────────────────────────────────────────────────
func npc_name(npc_id: String) -> String:
	return String(NPC_REGISTRY.get(npc_id, {}).get("name", npc_id))


func trust(npc_id: String) -> int:
	return int(session_trust.get(npc_id, 0))


func has_tree(npc_id: String) -> bool:
	return _trees.has(npc_id)


# Starts a dialogue. Returns the first node, or {} if unavailable.
func start_dialogue(npc_id: String) -> Dictionary:
	if not _trees.has(npc_id):
		push_warning("DialogueRunner: no dialogue tree for %s" % npc_id)
		return {}
	active_npc = npc_id
	var tree: Dictionary = _trees[npc_id]
	var root_id := String(tree.get("root", "ROOT"))
	var node := find_node(npc_id, root_id)
	_lock_player(true)
	dialogue_started.emit(npc_id, npc_name(npc_id))
	_enter_node(npc_id, node)
	return node


func find_node(npc_id: String, node_id: String) -> Dictionary:
	if not _trees.has(npc_id):
		return {}
	for n in _trees[npc_id].get("nodes", []):
		if String(n.get("id", "")) == node_id:
			return n
	return {}


func _enter_node(npc_id: String, node: Dictionary) -> void:
	_current_node = node
	_apply_on_enter(npc_id, node)
	var choices := available_choices(npc_id, node)
	node_entered.emit(node, choices)


# ── choice availability ───────────────────────────────────────────
func available_choices(npc_id: String, node: Dictionary) -> Array:
	var out := []
	var case_mgr := get_node_or_null("/root/CaseManager")
	var skills := get_node_or_null("/root/SkillSystem")
	for c in node.get("choices", []):
		if _choice_allowed(c, case_mgr, skills):
			out.append(c)
	# perception overlay (Dialogue Insight) — appended when conditions hold.
	# Overlay keys are "NODE_ID:NPC_ID" because ROOT ids repeat across trees.
	var overlay_key := "%s:%s" % [String(node.get("id", "")), npc_id]
	for c in _overlay.get(overlay_key, []):
		if _choice_allowed(c, case_mgr, skills):
			out.append(c)
	return out


func _choice_allowed(c: Dictionary, case_mgr: Node, skills: Node) -> bool:
	var req: Dictionary = c.get("requires", {})
	for flag in req.get("flags", {}):
		if not session_flags.get(String(flag), 0) == req["flags"][flag]:
			return false
	if case_mgr:
		for ev_id in req.get("evidence", []):
			if not bool(case_mgr.has_evidence(String(ev_id))):
				return false
	if skills:
		var skill_reqs: Dictionary = req.get("skill", {})
		for skill in skill_reqs:
			if int(skills.level(String(skill))) < int(skill_reqs[skill]):
				return false
	return true


# ── choosing ──────────────────────────────────────────────────────
func choose(choice: Dictionary) -> Dictionary:
	var npc_id := active_npc
	if npc_id == "":
		return {}
	var effects: Dictionary = choice.get("effects", {})
	_apply_effects(npc_id, effects)
	if bool(choice.get("perception", false)):
		var skills := get_node_or_null("/root/SkillSystem")
		if skills:
			skills.add_xp("dialogue_insight", 25, "perception choice used")

	var next_id := String(choice.get("next", ""))
	if next_id == "" or next_id == "END":
		return _finish(npc_id)
	var node := find_node(npc_id, next_id)
	if node.is_empty():
		return _finish(npc_id)
	_enter_node(npc_id, node)
	return node


func _finish(npc_id: String) -> Dictionary:
	active_npc = ""
	_lock_player(false)
	# a conversation kept is a memory sharpened
	var skills := get_node_or_null("/root/SkillSystem")
	if skills:
		skills.add_xp("memory", 15, "conversation finished: %s" % npc_id)
	dialogue_finished.emit(npc_id)
	return {}


# ── effects ───────────────────────────────────────────────────────
func _apply_on_enter(npc_id: String, node: Dictionary) -> void:
	var oe: Dictionary = node.get("on_enter", {})
	_apply_effects(npc_id, oe)
	# memory: log who you spoke with and what they said (first visit only)
	var flag_key := "MEMOIR:%s:%s" % [npc_id, node.get("id", "")]
	if not session_flags.get(flag_key, 0):
		session_flags[flag_key] = 1
		_record_dialogue_memory(npc_id, node)


func _apply_effects(npc_id: String, effects: Dictionary) -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	var flags: Dictionary = effects.get("set_flags", {})
	for f in flags:
		session_flags[String(f)] = flags[f]
	# FLAG BRIDGE: village door gates read the SCENE's narrative_core
	# session_flags (unified_interactable._gate_open) — mirror ours there
	# so conversation topics unlock story doors in Blackthorne.
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	if core and "session_flags" in core:
		for f in flags:
			core.session_flags[String(f)] = flags[f]
	if effects.has("trust_delta"):
		session_trust[npc_id] = trust(npc_id) + int(effects["trust_delta"])
		trust_changed.emit(npc_id, trust(npc_id))
	if effects.has("tension_delta"):
		session_tension = session_tension + float(effects["tension_delta"])
		tension_changed.emit(session_tension)
	for ev_id in effects.get("give_evidence", []):
		if case_mgr and case_mgr.has_method("grant_evidence"):
			case_mgr.grant_evidence(String(ev_id))


func _record_dialogue_memory(npc_id: String, node: Dictionary) -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null or not case_mgr.has_method("record_memory"):
		return
	var text := String(node.get("text", ""))
	if text.length() > 110:
		text = text.substr(0, 107) + "..."
	var speaker := npc_name(npc_id)
	case_mgr.record_memory("%s: \"%s\"" % [speaker, text], "person", "Conversation")


# ── reset (New Game) ──────────────────────────────────────────────
func reset() -> void:
	session_flags.clear()
	session_tension = 0.0
	for npc_id in NPC_REGISTRY:
		session_trust[npc_id] = int(NPC_REGISTRY[npc_id].get("trust", 0))
	if active_npc != "":
		active_npc = ""


# ── helpers ───────────────────────────────────────────────────────
func _lock_player(locked: bool) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_input_locked"):
		player.set_input_locked(locked)


func save_state() -> Dictionary:
	return {
		"flags": session_flags,
		"trust": session_trust,
		"tension": session_tension,
	}


func load_state(data: Dictionary) -> void:
	if data.has("flags"):
		session_flags = data["flags"]
	if data.has("trust"):
		session_trust = data["trust"]
	if data.has("tension"):
		session_tension = float(data["tension"])
