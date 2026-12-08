# NarrativeCore — loads the ORIGINAL 05_Narrative JSON data (unmodified copies
# in data/narrative/) and serves it to the rest of the game. This is the seed
# of the full investigation system port: evidence, one dialogue (Gwendolyn),
# and world blockout data (fog, palette, interactables) are already consumed
# in the prototype. Dialogue UI and evidence journal live in scripts/ui/.
extends Node

const EVIDENCE_PATH := "res://data/narrative/evidence_slice.json"
const DIALOGUE_PATH := "res://data/narrative/dlg_gwendolyn.json"
const WORLD_PATH := "res://data/narrative/blackthorne_world.json"

signal evidence_collected(evidence: Dictionary)
signal dialogue_finished(final_node_id: String)

var _evidence := []          # full evidence array from the slice
var _collected := {}        # id -> evidence dict
var _dialogue := {}         # loaded dialogue tree
var _world := {}            # blockout data (palette, fog, interactables)

# Quest state (minimal, honest phase-2 scope): one objective — collect the
# evidence the slice marks for Day 1 opening (the dish by the boundary stone).
var quest_objective_total := 3
var quest_objective_done := 0


func _ready() -> void:
	add_to_group("narrative_core")
	_load_all()


func _load_all() -> void:
	var ev_json: Variant = _read_json(EVIDENCE_PATH)
	if ev_json is Dictionary:
		_evidence = ev_json.get("evidence", [])
	var dlg_json: Variant = _read_json(DIALOGUE_PATH)
	if dlg_json is Dictionary:
		_dialogue = dlg_json
	var world_json: Variant = _read_json(WORLD_PATH)
	if world_json is Dictionary:
		_world = world_json


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("NarrativeCore: missing data file %s" % path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("NarrativeCore: cannot open %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed == null:
		push_error("NarrativeCore: invalid JSON in %s" % path)
	return parsed


func collect_evidence(evidence_id: String) -> Variant:
	for e in _evidence:
		if e.get("id", "") == evidence_id:
			if not _collected.has(evidence_id):
				_collected[evidence_id] = e
				quest_objective_done += 1
			evidence_collected.emit(e)
			return e
	push_warning("NarrativeCore: unknown evidence id %s" % evidence_id)
	return null


func collected_count() -> int:
	return _collected.size()


func evidence_all() -> Array:
	return _evidence


func evidence_collected_list() -> Array:
	return _collected.values()


func world_data() -> Dictionary:
	return _world


func palette() -> Dictionary:
	return _world.get("palette", {})


func dialogue_nodes() -> Array:
	return _dialogue.get("nodes", [])


func dialogue_root() -> String:
	return _dialogue.get("root", "")


func dialogue_id() -> String:
	return _dialogue.get("id", "")


func dialogue_npc() -> String:
	return _dialogue.get("npc", "")


func find_node(node_id: String) -> Dictionary:
	for n in dialogue_nodes():
		if n.get("id", "") == node_id:
			return n
	return {}


func start_dialogue() -> Dictionary:
	return find_node(dialogue_root() if dialogue_root() != "" else "ROOT")


func apply_node_effects(node: Dictionary) -> void:
	# on_enter: { set_flags: {...}, trust_delta: {...} } — trust/flags applied
	# to a session dictionary for now (full VillageState port is a later phase).
	var on_enter: Dictionary = node.get("on_enter", {})
	for flag_key in on_enter.get("set_flags", {}):
		session_flags[flag_key] = on_enter["set_flags"][flag_key]
	for who in on_enter.get("trust_delta", {}):
		session_trust[who] = session_trust.get(who, 0) + on_enter["trust_delta"][who]


var session_flags := {}
var session_trust := {}


func quest_progress() -> String:
	return "%d / %d" % [quest_objective_done, quest_objective_total]


# ---- Self-test hooks (TLS_TEST=1) ----
func test_counts() -> Dictionary:
	return {
		"evidence_total": _evidence.size(),
		"evidence_collected": _collected.size(),
		"dialogue_nodes": dialogue_nodes().size(),
		"dialogue_npc": dialogue_npc(),
		"world_buildings": _world.get("buildings", []).size(),
		"world_interactables": _world.get("interactables", []).size(),
		"palette_entries": palette().size(),
	}
