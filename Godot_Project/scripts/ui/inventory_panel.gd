# InventoryPanel — Edmund's satchel (I).
# Story-faithful: the satchel carries the physical/documentary evidence he
# has gathered, plus his working kit. Testimonials/hearsay live in the
# journal instead — they are words, not objects.
class_name InventoryPanel
extends EdmundPanel

var _list: RichTextLabel


func _init() -> void:
	super("THE SATCHEL — FIELD KIT", Vector2i(600, 460))


func _build(content: VBoxContainer) -> void:
	var kit := HistoricalTheme.label(
		"Notebook and pencil · candle stubs · the coroner's tin\n" +
		"a lens · twine · Josiah's old kettle-hook", 14, HistoricalTheme.SLATE)
	content.add_child(kit)
	content.add_child(HistoricalTheme.rule())
	var head := HistoricalTheme.label("Carried from the case:", 16)
	content.add_child(head)
	_list = RichTextLabel.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_color_override("default_color", HistoricalTheme.INK)
	content.add_child(_list)


func _rebuild() -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	var lines := ""
	var count := 0
	for type in ["physical", "documentary"]:
		for ev in case_mgr.evidence_by_category(type):
			count += 1
			lines += "[b]%s[/b] — %s\n" % [
				String(ev.get("name", "?")), String(ev.get("description", "")).left(90)]
	if count == 0:
		lines = "[i]Empty but for the kit. The case will fill it.[/i]"
	lines += "\n[i]Words and rumours are kept in the ledger, not the satchel.[/i]"
	_list.text = lines
