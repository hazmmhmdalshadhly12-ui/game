# CaseManager — evidence, examination, linking, insights, notes, memory.
#
# Autoload: registered as "CaseManager" in project.godot.
#
# Data: the ORIGINAL 05_Narrative evidence slice (unmodified copy already
# used by the prototype — data/narrative/evidence_slice.json). It carries:
#   evidence[]   — id/name/description/examine_detail/type/reliability/source
#   link_rules[] — id/a/b/valid/insight/note
#   insights[]   — id/name/description/link_paths/requires_examined
#
# Integration with the village (owned by the other agent): village
# interactables call narrative_core.collect_evidence() directly. CaseManager
# CONNECTS to NarrativeCore.evidence_collected and mirrors every pickup —
# no village file is touched.
#
# The solution is never auto-revealed: insights only form when the PLAYER
# makes the links (and has examined the required evidence). Wrong links are
# simply rejected — no spoilers, no soft-locks.
extends Node

signal evidence_collected_sig(ev: Dictionary)
signal evidence_examined(ev: Dictionary)
signal link_made(link: Dictionary)
signal link_rejected(a: String, b: String, reason: String)
signal insight_unlocked(insight: Dictionary)
signal note_added(note: Dictionary)
signal memory_recorded(entry: Dictionary)
signal case_changed

const EVIDENCE_PATH := "res://data/narrative/evidence_slice.json"

var _evidence_by_id := {}
var _link_rules := []
var _insights := []
var _collected := {}          # id -> evidence dict
var _examined := {}           # id -> true
var _links := []              # [{rule_id, a, b, insight_id, note}]
var _insights_unlocked := {}  # id -> true
var _notes := []              # [{id, text, category, day}]
var _memory := []             # [{id, text, category, source, detail_level}]
var _note_counter := 0
var _memory_counter := 0


func _ready() -> void:
	_load_data()
	_hook_narrative_core()


func _load_data() -> void:
	var parsed: Variant = _read_json(EVIDENCE_PATH)
	if parsed is Dictionary:
		for e in parsed.get("evidence", []):
			_evidence_by_id[String(e.get("id", ""))] = e
		_link_rules = parsed.get("link_rules", [])
		_insights = parsed.get("insights", [])


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("CaseManager: missing data file %s" % path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _hook_narrative_core() -> void:
	# The NarrativeCore is a SCENE node (added by village.tscn /
	# investigation_room.tscn) — it does not exist at autoload time.
	# Retry on a cheap timer until the scene provides one, then stop.
	var timer := Timer.new()
	timer.name = "CoreHookTimer"
	timer.wait_time = 0.5
	timer.one_shot = false
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if _connect_narrative_core():
			(timer as Timer).stop())
	add_child(timer)


func _connect_narrative_core() -> bool:
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	if core and core.has_signal("evidence_collected") \
			and not core.evidence_collected.is_connected(_on_core_evidence_collected):
		core.evidence_collected.connect(_on_core_evidence_collected)
		return true
	return false


func _on_core_evidence_collected(ev: Dictionary) -> void:
	var id := String(ev.get("id", ""))
	if id != "" and not _collected.has(id):
		_collected[id] = ev
		evidence_collected_sig.emit(ev)
		# finding something in the world sharpens the eye
		var skills := get_node_or_null("/root/SkillSystem")
		if skills:
			skills.add_xp("observation", 12, "evidence found: %s" % id)
		case_changed.emit()


# ── evidence ──────────────────────────────────────────────────────
func _sync_from_core() -> void:
	# Deterministic catch-up: connect to the scene's NarrativeCore when it
	# appears and mirror anything it has already collected. Keeps the case
	# ledger correct regardless of scene/autoload load order.
	if _connect_narrative_core():
		var core: Node = get_tree().get_first_node_in_group("narrative_core")
		if core and core.has_method("evidence_collected_list"):
			for ev in core.evidence_collected_list():
				var id := String(ev.get("id", ""))
				if id != "" and not _collected.has(id):
					_collected[id] = ev


func grant_evidence(id: String) -> Variant:
	# an NPC or script hands the player a piece of evidence directly
	if _evidence_by_id.has(id) and not _collected.has(id):
		var ev: Dictionary = _evidence_by_id[id]
		_collected[id] = ev
		evidence_collected_sig.emit(ev)
		case_changed.emit()
		return ev
	return null


func evidence_count() -> int:
	_sync_from_core()
	return _evidence_by_id.size()


func collected_count() -> int:
	_sync_from_core()
	return _collected.size()


func collected_list() -> Array:
	_sync_from_core()
	return _collected.values()


func has_evidence(id: String) -> bool:
	_sync_from_core()
	return _collected.has(id)


func get_evidence(id: String) -> Dictionary:
	return _evidence_by_id.get(id, {})


func is_examined(id: String) -> bool:
	return _examined.has(id)


func evidence_by_category(type: String) -> Array:
	var out := []
	for e in _collected.values():
		if String(e.get("type", "")) == type:
			out.append(e)
	return out


func categories_present() -> Array:
	var types := {}
	for e in _collected.values():
		types[String(e.get("type", "?"))] = true
	return types.keys()


# Deep examination — returns the detail lines the player may currently read.
# Investigation level gates the depth; examining grants Investigation XP.
func examine_evidence(id: String) -> Dictionary:
	if not _collected.has(id):
		return {}
	var ev: Dictionary = _collected[id]
	var first_time := not _examined.has(id)
	_examined[id] = true
	var skills := get_node_or_null("/root/SkillSystem")
	var depth := 1
	if skills:
		depth = int(skills.examine_depth())
		if first_time:
			skills.add_xp("investigation", 25, "examined: %s" % id)
	var out := {
		"id": id,
		"name": ev.get("name", ""),
		"description": ev.get("description", ""),
		"type": ev.get("type", ""),
		"reliability": ev.get("reliability", 0.0),
		"source": ev.get("source", ""),
	}
	# deep detail only for a trained eye (and only once truly examined)
	if depth >= 1 and (_examined.has(id) or first_time):
		out["examine_detail"] = ev.get("examine_detail", "")
	else:
		out["examine_detail"] = ""
	out["first_time"] = first_time
	evidence_examined.emit(ev)
	case_changed.emit()
	return out


# ── linking & insights ────────────────────────────────────────────
func links_made() -> Array:
	return _links


func active_link_budget() -> int:
	var skills := get_node_or_null("/root/SkillSystem")
	if skills:
		return int(skills.link_budget())
	return 0


# Try to draw a line between two collected pieces of evidence.
# Returns {ok: bool, reason: String, insight: Dictionary (if a new one formed)}
func try_link(a_id: String, b_id: String) -> Dictionary:
	var skills := get_node_or_null("/root/SkillSystem")
	if skills and not bool(skills.can_link()):
		return {"ok": false, "reason": "deduction_too_low"}
	if not _collected.has(a_id) or not _collected.has(b_id):
		return {"ok": false, "reason": "evidence_missing"}
	if _links.size() >= active_link_budget():
		return {"ok": false, "reason": "link_budget_full"}

	var rule := _find_rule(a_id, b_id)
	if rule.is_empty():
		link_rejected.emit(a_id, b_id, "no_connection")
		return {"ok": false, "reason": "no_connection"}

	var rule_id := String(rule.get("id", ""))
	for l in _links:
		if String(l.get("rule_id", "")) == rule_id:
			return {"ok": false, "reason": "already_linked"}

	var link := {
		"rule_id": rule_id,
		"a": a_id,
		"b": b_id,
		"insight_id": String(rule.get("insight", "")),
		"note": String(rule.get("note", "")),
	}
	_links.append(link)
	if skills:
		skills.add_xp("deduction", 20, "link: %s" % rule_id)
	link_made.emit(link)

	var new_insight := _check_insights()
	case_changed.emit()
	return {"ok": true, "reason": "", "link": link, "insight": new_insight}


func _find_rule(a: String, b: String) -> Dictionary:
	for r in _link_rules:
		if bool(r.get("valid", false)) and \
				((String(r.get("a")) == a and String(r.get("b")) == b) or \
				 (String(r.get("a")) == b and String(r.get("b")) == a)):
			return r
	return {}


func _check_insights() -> Dictionary:
	for ins in _insights:
		var iid := String(ins.get("id", ""))
		if _insights_unlocked.has(iid):
			continue
		if not _insight_requirements_met(ins):
			continue
		_insights_unlocked[iid] = true
		insight_unlocked.emit(ins)
		var skills := get_node_or_null("/root/SkillSystem")
		if skills:
			skills.add_xp("deduction", 40, "insight: %s" % iid)
			skills.add_xp("memory", 10, "insight recorded: %s" % iid)
		return ins
	return {}


func _insight_requirements_met(ins: Dictionary) -> bool:
	# at least one declared link path must be fully drawn
	var any_path_complete := false
	for path in ins.get("link_paths", []):
		var all_made: bool = path.size() > 0
		for rule_id in path:
			var found := false
			for l in _links:
				if String(l.get("rule_id", "")) == String(rule_id):
					found = true
					break
			if not found:
				all_made = false
				break
		if all_made:
			any_path_complete = true
			break
	if not any_path_complete:
		return false
	# examined requirements
	for req in ins.get("requires_examined", []):
		if not _examined.has(String(req)):
			return false
	return true


func insights_unlocked() -> Array:
	var out := []
	for ins in _insights:
		if _insights_unlocked.has(String(ins.get("id", ""))):
			out.append(ins)
	return out


func insights_known_ids() -> Array:
	return _insights_unlocked.keys()


# ── notes & conclusions (player's own writing) ────────────────────
func add_note(text: String, category: String = "observation") -> Dictionary:
	_note_counter += 1
	var note := {
		"id": "NOTE-%03d" % _note_counter,
		"text": text,
		"category": category,   # observation / deduction / accusation
		"day": _current_day(),
	}
	_notes.append(note)
	note_added.emit(note)
	case_changed.emit()
	return note


func notes_list(category: String = "") -> Array:
	if category == "":
		return _notes
	var out := []
	for n in _notes:
		if String(n.get("category", "")) == category:
			out.append(n)
	return out


# ── memory (People & Events) ──────────────────────────────────────
func record_memory(text: String, category: String, source: String) -> Dictionary:
	# dedupe by text to keep the journal honest
	for m in _memory:
		if String(m.get("text", "")) == text:
			return m
	_memory_counter += 1
	var entry := {
		"id": "MEM-%03d" % _memory_counter,
		"text": text,
		"category": category,   # person / event / place
		"source": source,
		"detail_level": 1,
	}
	_memory.append(entry)
	memory_recorded.emit(entry)
	case_changed.emit()
	return entry


func memory_entries() -> Array:
	return _memory


func memory_recap() -> Array:
	# Memory skill decides how many entries stay in clear recall
	var skills := get_node_or_null("/root/SkillSystem")
	var visible := _memory.size()
	if skills:
		visible = int(skills.recap_visible_count())
		visible = mini(visible, _memory.size())
	return _memory.slice(maxi(0, _memory.size() - visible))


func _current_day() -> int:
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	if core and "quest_objective_done" in core:
		return 1
	return 1


# ── reset (New Game) ──────────────────────────────────────────────
func reset() -> void:
	_collected.clear()
	_examined.clear()
	_links.clear()
	_insights_unlocked.clear()
	_notes.clear()
	_memory.clear()
	_note_counter = 0
	_memory_counter = 0
	case_changed.emit()


# ── persistence ───────────────────────────────────────────────────
func save_state() -> Dictionary:
	return {
		"collected": _collected.keys(),
		"examined": _examined.keys(),
		"links": _links,
		"insights_unlocked": _insights_unlocked.keys(),
		"notes": _notes,
		"memory": _memory,
		"note_counter": _note_counter,
		"memory_counter": _memory_counter,
	}


func load_state(data: Dictionary) -> void:
	_collected.clear()
	for id in data.get("collected", []):
		if _evidence_by_id.has(String(id)):
			_collected[String(id)] = _evidence_by_id[String(id)]
	_examined = {}
	for id in data.get("examined", []):
		_examined[String(id)] = true
	_links = data.get("links", [])
	_insights_unlocked = {}
	for id in data.get("insights_unlocked", []):
		_insights_unlocked[String(id)] = true
	_notes = data.get("notes", [])
	_memory = data.get("memory", [])
	_note_counter = int(data.get("note_counter", 0))
	_memory_counter = int(data.get("memory_counter", 0))
	case_changed.emit()
