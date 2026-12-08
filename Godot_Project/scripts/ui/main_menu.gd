# MainMenu — the 1847 parchment title screen.
# New Game / Continue / Settings / Credits / Exit. Ink background, candle
# accents, no 3D cost — safe for the Ivy Bridge iGPU.
extends CanvasLayer

var _continue_btn: Button
var _status: Label


func _ready() -> void:
	layer = 0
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
	sheet.custom_minimum_size = Vector2(460, 520)
	center.add_child(sheet)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	sheet.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := HistoricalTheme.label("THE LAST SIN", 42, HistoricalTheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := HistoricalTheme.label("The Sin-Eater — Blackthorne, Wales, October 1847", 14, HistoricalTheme.SLATE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(HistoricalTheme.rule())
	box.add_child(HistoricalTheme.label("A Gothic Mystery in one day and one village", 13, HistoricalTheme.MOOR))

	var new_btn := Button.new()
	new_btn.text = "New Game"
	new_btn.pressed.connect(func() -> void: _flow().new_game())
	box.add_child(new_btn)

	_continue_btn = Button.new()
	_continue_btn.text = "Continue"
	_continue_btn.pressed.connect(func() -> void: _flow().continue_game())
	box.add_child(_continue_btn)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.pressed.connect(func() -> void: _open_settings())
	box.add_child(settings_btn)

	var credits_btn := Button.new()
	credits_btn.text = "Credits"
	credits_btn.pressed.connect(func() -> void: _flow().go_to_credits())
	box.add_child(credits_btn)

	var exit_btn := Button.new()
	exit_btn.text = "Exit"
	exit_btn.pressed.connect(func() -> void: _flow().exit_game())
	box.add_child(exit_btn)

	_status = HistoricalTheme.label("", 12, HistoricalTheme.BLOOD)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)

	var foot := HistoricalTheme.label("Godot 4 · Compatibility renderer · vertical slice build", 11, HistoricalTheme.SLATE)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(foot)


func _flow() -> Node:
	return get_node("/root/GameFlow")


func _open_settings() -> void:
	var ui := get_node_or_null("/root/EdmundUI")
	if ui and ui.settings_panel:
		ui.settings_panel.open()


func _process(_d: float) -> void:
	if _continue_btn:
		var has: bool = _flow().has_save()
		_continue_btn.disabled = not has
		_continue_btn.tooltip_text = "" if has else "No ledger written yet."
