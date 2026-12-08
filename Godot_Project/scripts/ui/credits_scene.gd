# CreditsScene — the people and pieces behind the slice.
extends CanvasLayer


func _ready() -> void:
	layer = 1
	var dim := ColorRect.new()
	dim.color = Color("12161a")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	dim.theme = HistoricalTheme.build()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", HistoricalTheme.sheet_box(4))
	sheet.custom_minimum_size = Vector2(620, 480)
	center.add_child(sheet)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	sheet.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var title := HistoricalTheme.label("— CREDITS —", 30, HistoricalTheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(HistoricalTheme.rule())
	var body := RichTextLabel.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_color_override("default_color", HistoricalTheme.INK)
	body.text = "[b]THE LAST SIN: The Sin-Eater[/b] — vertical slice\n\n" + \
		"[b]World — Blackthorne village:[/b]\nterrain, nine landmarks, six interiors, doors, drawers, reading overlay, ambience (feature/blackthorne-village)\n\n" + \
		"[b]Character & gameplay — Edmund Vale:[/b]\n65-bone rigged character, procedural animation, movement, camera, skills, evidence ledger, dialogue, journal, save system (feature/edmund-gameplay)\n\n" + \
		"[b]Canon narrative data:[/b]\nevidence slice, link rules, insights, five dialogue trees, world registry (05_Narrative)\n\n" + \
		"[b]Engine:[/b] Godot Engine 4.6 — MIT license. All art and data original to this repository.\n\n" + \
		"[i]The Sin-Eater ate the village's sins. Who ate his?[/i]"
	box.add_child(body)
	var back := Button.new()
	back.text = "Back to the title"
	back.pressed.connect(func() -> void: get_node("/root/GameFlow").go_to_main_menu())
	box.add_child(back)
