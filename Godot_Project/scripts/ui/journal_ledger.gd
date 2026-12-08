# JournalLedger — Edmund's investigation ledger (J).
#
# Tabs:
#   Evidence     — collected pieces, category filter, full detail, EXAMINE
#                  button (Investigation-gated deep detail), LINK mode.
#   People&Events— memory recap (Memory skill decides the clear-recall count).
#   Deductions   — drawn links, formed insights, player conclusions.
#   Notes        — Edmund's own pencil lines (add via the ruled line box).
#
# Linking: pick a piece → "draw line" → pick a second → CaseManager.try_link.
# Valid pairs form an insight when the data's link_paths complete; invalid
# pairs are rejected WITHOUT revealing anything. Requires Deduction >= 1.
class_name JournalLedger
extends EdmundPanel

var _evidence_list: ItemList
var _detail_title: Label
var _detail_meta: Label
var _detail_body: RichTextLabel
var _examine_btn: Button
var _link_btn: Button
var _category_filter: OptionButton
var _pending_link := ""
var _memory_list: RichTextLabel
var _deduction_list: RichTextLabel
var _notes_list: RichTextLabel
var _note_input: LineEdit
var _status: Label

const TYPE_LABELS := {
	"physical": "Physical", "documentary": "Documentary",
	"testimonial": "Testimonial", "hearsay": "Hearsay",
}


func _init() -> void:
	super("EDMUND VALE — INVESTIGATION LEDGER", Vector2i(860, 540))


func _build(content: VBoxContainer) -> void:
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(tabs)

	# ── Evidence tab ─────────────────────────────────────
	var ev_root := HBoxContainer.new()
	ev_root.name = "Evidence"
	tabs.add_child(ev_root)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(340, 0)
	ev_root.add_child(left)
	_category_filter = OptionButton.new()
	for t in ["All", "Physical", "Documentary", "Testimonial", "Hearsay"]:
		_category_filter.add_item(t)
	_category_filter.item_selected.connect(func(_i: int) -> void: _rebuild())
	left.add_child(_category_filter)
	_evidence_list = ItemList.new()
	_evidence_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_evidence_list.item_selected.connect(func(idx: int) -> void: _show_detail(idx))
	left.add_child(_evidence_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_root.add_child(right)
	_detail_title = HistoricalTheme.label("—", 19)
	_detail_meta = HistoricalTheme.label("", 13, HistoricalTheme.SLATE)
	_detail_body = RichTextLabel.new()
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_color_override("default_color", HistoricalTheme.INK)
	right.add_child(_detail_title)
	right.add_child(_detail_meta)
	right.add_child(HistoricalTheme.rule())
	right.add_child(_detail_body)
	var btn_row := HBoxContainer.new()
	right.add_child(btn_row)
	_examine_btn = Button.new()
	_examine_btn.text = "Examine closely (F)"
	_examine_btn.pressed.connect(func() -> void: _on_examine_pressed())
	btn_row.add_child(_examine_btn)
	_link_btn = Button.new()
	_link_btn.text = "Draw a line..."
	_link_btn.pressed.connect(_on_link_pressed)
	btn_row.add_child(_link_btn)
	_status = HistoricalTheme.label("", 13, HistoricalTheme.BLOOD)
	btn_row.add_child(_status)

	# ── People & Events tab ──────────────────────────────
	var mem := VBoxContainer.new()
	mem.name = "People & Events"
	tabs.add_child(mem)
	_memory_list = RichTextLabel.new()
	_memory_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_memory_list.add_theme_color_override("default_color", HistoricalTheme.INK)
	mem.add_child(_memory_list)

	# ── Deductions tab ───────────────────────────────────
	var ded := VBoxContainer.new()
	ded.name = "Deductions"
	tabs.add_child(ded)
	_deduction_list = RichTextLabel.new()
	_deduction_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_deduction_list.add_theme_color_override("default_color", HistoricalTheme.INK)
	ded.add_child(_deduction_list)

	# ── Notes tab ────────────────────────────────────────
	var notes := VBoxContainer.new()
	notes.name = "Notes"
	tabs.add_child(notes)
	_notes_list = RichTextLabel.new()
	_notes_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_notes_list.add_theme_color_override("default_color", HistoricalTheme.INK)
	notes.add_child(_notes_list)
	var note_row := HBoxContainer.new()
	notes.add_child(note_row)
	_note_input = LineEdit.new()
	_note_input.placeholder_text = "A pencil line in the ledger..."
	_note_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_row.add_child(_note_input)
	var add_btn := Button.new()
	add_btn.text = "Record"
	add_btn.pressed.connect(_on_note_added)
	note_row.add_child(add_btn)


func _rebuild() -> void:
	_fill_evidence_list()
	_fill_memory()
	_fill_deductions()
	_fill_notes()
	if _pending_link != "":
		_link_btn.text = "Draw a line from: %s  (pick second)" % _pending_link.split(" — ")[0]
	# refresh currently shown detail
	var idx := _evidence_list.get_selected_items()
	if idx.size() > 0:
		_show_detail(idx[0])


# ── evidence tab ─────────────────────────────────────────────────
func _fill_evidence_list() -> void:
	_evidence_list.clear()
	var filter := "all" if _category_filter == null or _category_filter.selected <= 0 \
			else String(_category_filter.get_item_text(_category_filter.selected)).to_lower()
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	for ev in case_mgr.collected_list():
		var type := String(ev.get("type", ""))
		if filter != "all" and TYPE_LABELS.get(type, type).to_lower() != filter:
			continue
		var mark := " ✓ examined" if bool(case_mgr.is_examined(String(ev.get("id", "")))) else ""
		_evidence_list.add_item("%s%s" % [String(ev.get("name", "?")), mark], null, false)


func _show_detail(idx: int) -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	var ev: Variant = _ev_for_index(idx)
	if ev == null:
		return
	var e: Dictionary = ev
	_detail_title.text = String(e.get("name", "?"))
	var rel := float(e.get("reliability", 0.0))
	_detail_meta.text = "%s · reliability %d%% · found: %s" % [
		TYPE_LABELS.get(String(e.get("type", "")), "?"), int(rel * 100.0),
		String(e.get("source", "?"))]
	_detail_body.text = String(e.get("description", ""))
	_pending_link = ""
	_link_btn.text = "Draw a line..."
	_status.text = ""
	# examine availability: examined → deep detail; else the button prompts it
	if bool(case_mgr.is_examined(String(e.get("id", "")))):
		_examine_btn.text = "Examined"
		_examine_btn.disabled = false
	else:
		_examine_btn.text = "Examine closely (F)"
		_examine_btn.disabled = false


func _ev_for_index(idx: int) -> Variant:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return null
	var filter := "all" if _category_filter == null or _category_filter.selected <= 0 \
			else String(_category_filter.get_item_text(_category_filter.selected)).to_lower()
	var shown := []
	for ev in case_mgr.collected_list():
		var type := String(ev.get("type", ""))
		if filter != "all" and TYPE_LABELS.get(type, type).to_lower() != filter:
			continue
		shown.append(ev)
	if idx < 0 or idx >= shown.size():
		return null
	return shown[idx]


func _on_examine_pressed() -> void:
	var idx := _evidence_list.get_selected_items()
	if idx.is_empty():
		return
	var ev: Variant = _ev_for_index(idx[0])
	if ev == null:
		return
	var case_mgr := get_node_or_null("/root/CaseManager")
	var detail: Dictionary = case_mgr.examine_evidence(String(ev["id"]))
	_detail_body.text = "%s\n\n[i]%s[/i]" % [
		String(detail.get("description", "")),
		String(detail.get("examine_detail", "")),
	]
	_examine_btn.text = "Examined"
	# examining takes a moment: tell the player character to hold the pose
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("play_hold_anim") and player.hold_state == 0:
		var kind: int = 2 if String(detail.get("type", "")) == "documentary" else 1
		player.play_hold_anim(kind)


func _on_link_pressed() -> void:
	var skills := get_node_or_null("/root/SkillSystem")
	if skills and not bool(skills.can_link()):
		_status.text = "Deduction is not trained yet — the facts stay apart."
		return
	var idx := _evidence_list.get_selected_items()
	if idx.is_empty():
		_status.text = "Choose a piece of evidence first."
		return
	var ev: Variant = _ev_for_index(idx[0])
	if ev == null:
		return
	var id := String(ev["id"])
	if _pending_link == "":
		_pending_link = id + " — " + String(ev.get("name", ""))
		_link_btn.text = "Line from: %s  (pick second piece)" % String(ev.get("name", ""))
		_status.text = ""
	else:
		var first := _pending_link.split(" — ")[0]
		_pending_link = ""
		_resolve_link(first, id)


func _resolve_link(a: String, b: String) -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	var res: Dictionary = case_mgr.try_link(a, b)
	_link_btn.text = "Draw a line..."
	if bool(res.get("ok", false)):
		_status.text = ""
		var link: Dictionary = res.get("link", {})
		_detail_body.text += "\n\n[b]Line drawn.[/b] " + String(link.get("note", ""))
		var insight: Dictionary = res.get("insight", {})
		if not insight.is_empty():
			_detail_body.text += "\n\n[color=#7a2e2a][b]INSIGHT — %s[/b][/color]\n%s" % [
				String(insight.get("name", "")), String(insight.get("description", ""))]
	else:
		match String(res.get("reason", "")):
			"no_connection":
				_status.text = "These two facts say nothing to each other."
			"link_budget_full":
				_status.text = "You can hold only %d lines in your head. Untie one first." % case_mgr.active_link_budget()
			"deduction_too_low":
				_status.text = "Deduction is not trained yet."
			"already_linked":
				_status.text = "That line is already drawn."
			_:
				_status.text = "The line does not take."
	_fill_deductions()


# ── other tabs ───────────────────────────────────────────────────
func _fill_memory() -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	var lines := "[b]People & Events — what Blackthorne told you[/b]\n\n"
	var recap: Array = case_mgr.memory_recap()
	if recap.is_empty():
		lines += "[i]Nothing yet. Conversations and places will settle here.[/i]"
	var skills := get_node_or_null("/root/SkillSystem")
	var blurred: int = case_mgr.memory_entries().size() - recap.size()
	for m in recap:
		lines += "[b]%s[/b] — %s\n[color=#3a4550](%s)[/color]\n\n" % [
			String(m.get("category", "?")), String(m.get("text", "")), String(m.get("source", ""))]
	if blurred > 0:
		lines += "[i]%d older recollection%s too blurred to recall — Memory sharpens them.[/i]" % [
			blurred, "" if blurred == 1 else "s"]
	_memory_list.text = lines


func _fill_deductions() -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	var lines := "[b]Lines drawn between evidence[/b]\n\n"
	var links: Array = case_mgr.links_made()
	if links.is_empty():
		lines += "[i]No lines yet. Pick two pieces in the Evidence tab and draw one.[/i]\n"
	for l in links:
		var a: String = String(case_mgr.get_evidence(String(l.get("a", ""))).get("name", l.get("a")))
		var b: String = String(case_mgr.get_evidence(String(l.get("b", ""))).get("name", l.get("b")))
		lines += "[b]%s ↔ %s[/b]\n%s\n\n" % [a, b, String(l.get("note", ""))]
	lines += "\n[b]Insights[/b]\n"
	var insights: Array = case_mgr.insights_unlocked()
	if insights.is_empty():
		lines += "[i]The case has not spoken yet.[/i]"
	for i in insights:
		lines += "[color=#7a2e2a][b]%s[/b][/color]\n%s\n\n" % [
			String(i.get("name", "")), String(i.get("description", ""))]
	_deduction_list.text = lines


func _fill_notes() -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	var lines := ""
	var notes: Array = case_mgr.notes_list()
	if notes.is_empty():
		lines = "[i]The pencil waits.[/i]"
	for n in notes:
		lines += "— %s\n" % String(n.get("text", ""))
	_notes_list.text = lines


func _on_note_added() -> void:
	var text := _note_input.text.strip_edges()
	if text == "":
		return
	var case_mgr := get_node_or_null("/root/CaseManager")
	case_mgr.add_note(text, "observation")
	_note_input.text = ""
	_fill_notes()


func _on_open() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_input_locked"):
		player.set_input_locked(true)


func close() -> void:
	super.close()
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_input_locked"):
		player.set_input_locked(false)
