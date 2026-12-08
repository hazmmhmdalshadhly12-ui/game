# SkillsPanel — Edmund's five investigative skills (K).
# Each row: name, level, XP bar, and the gameplay effect stated plainly —
# the panel explains what the numbers DO, not just the numbers.
class_name SkillsPanel
extends EdmundPanel

var _rows := {}


func _init() -> void:
	super("THE DETECTIVE'S CRAFT — SKILLS", Vector2i(620, 480))


func _build(content: VBoxContainer) -> void:
	var skills := get_node_or_null("/root/SkillSystem")
	var order := ["observation", "investigation", "deduction", "memory", "dialogue_insight"]
	var first := true
	for skill_id in order:
		if not first:
			content.add_child(HistoricalTheme.rule())
		first = false
		var info: Dictionary = skills.SKILL_INFO[skill_id] if skills else {}
		var name_lbl := HistoricalTheme.label(String(info.get("name", skill_id)), 18)
		content.add_child(name_lbl)
		content.add_child(HistoricalTheme.label(String(info.get("desc", "")), 13, HistoricalTheme.SLATE))

		var row := HBoxContainer.new()
		content.add_child(row)
		var lvl := HistoricalTheme.label("", 16, HistoricalTheme.BLOOD)
		lvl.custom_minimum_size = Vector2(150, 0)
		row.add_child(lvl)
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(0, 16)
		row.add_child(bar)
		var xp := HistoricalTheme.label("", 12, HistoricalTheme.SLATE)
		xp.custom_minimum_size = Vector2(90, 0)
		row.add_child(xp)

		var effect := HistoricalTheme.label("", 13, HistoricalTheme.MOOR)
		content.add_child(effect)
		_rows[skill_id] = {"lvl": lvl, "bar": bar, "xp": xp, "effect": effect}
	_fill()


func _fill() -> void:
	var skills := get_node_or_null("/root/SkillSystem")
	if skills == null:
		return
	for skill_id in _rows:
		var row: Dictionary = _rows[skill_id]
		var lv: int = skills.level(skill_id)
		var xpv: int = skills.xp(skill_id)
		var nextv: int = skills.xp_to_next(skill_id)
		(row["lvl"] as Label).text = "Level %d / 5" % lv
		(row["bar"] as ProgressBar).value = 100.0 * float(xpv) / float(nextv)
		(row["xp"] as Label).text = "%d / %d" % [xpv, nextv]
		(row["effect"] as Label).text = String(skills.SKILL_INFO[skill_id].get("effect", ""))


func _rebuild() -> void:
	_fill()
