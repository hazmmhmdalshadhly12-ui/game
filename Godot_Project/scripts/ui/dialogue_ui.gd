# DialogueUI — the conversation plate (bottom of screen).
# Speaker name, the spoken line, and the choices. Perception choices are
# marked, trust is shown as a small meter, keyboard 1..9 picks a choice.
# The orchestrator feeds it from DialogueRunner signals.
class_name DialogueUI
extends CanvasLayer

signal choice_picked(choice: Dictionary)

var _plate: PanelContainer
var _speaker: Label
var _text: RichTextLabel
var _choices_box: VBoxContainer
var _trust: Label
var _hint: Label
var _current_choices := []
var is_open := false


func _ready() -> void:
	layer = 30
	visible = false

	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.theme = HistoricalTheme.build()
	add_child(anchor)

	_plate = PanelContainer.new()
	_plate.add_theme_stylebox_override("panel", HistoricalTheme.ink_box(4))
	_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_plate.offset_left = 120
	_plate.offset_right = -120
	_plate.offset_top = -290
	_plate.offset_bottom = -18
	anchor.add_child(_plate)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	_plate.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var head := HBoxContainer.new()
	_speaker = HistoricalTheme.label("—", 19, HistoricalTheme.CANDLE)
	_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_speaker)
	_trust = HistoricalTheme.label("", 13, HistoricalTheme.STEEL)
	head.add_child(_trust)
	box.add_child(head)
	_text = RichTextLabel.new()
	_text.fit_content = true
	_text.custom_minimum_size = Vector2(0, 84)
	_text.add_theme_color_override("default_color", Color("e8dcc2"))
	box.add_child(_text)
	box.add_child(HistoricalTheme.rule())
	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 4)
	box.add_child(_choices_box)
	_hint = HistoricalTheme.label("", 11, Color(0.6, 0.55, 0.45))
	box.add_child(_hint)


func show_node(npc_name: String, node: Dictionary, choices: Array, trust: int) -> void:
	is_open = true
	visible = true
	_speaker.text = npc_name
	_text.text = String(node.get("text", ""))
	_trust.text = "trust %d" % trust
	_current_choices = choices
	for c in _choices_box.get_children():
		c.queue_free()
	var idx := 0
	for choice in choices:
		idx += 1
		var btn := Button.new()
		var prefix := "%d. " % idx
		if bool(choice.get("perception", false)):
			prefix += "[insight] "
		btn.text = prefix + String(choice.get("text", ""))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var tone := String(choice.get("tone", ""))
		if tone == "perceptive" or bool(choice.get("perception", false)):
			btn.add_theme_color_override("font_color", HistoricalTheme.CANDLE)
			btn.add_theme_color_override("font_hover_color", HistoricalTheme.CANDLE)
		btn.pressed.connect(_on_choice.bind(choice))
		_choices_box.add_child(btn)
	_hint.text = "1..%d to choose · trust shifts with your manner" % idx


func _on_choice(choice: Dictionary) -> void:
	choice_picked.emit(choice)


func hide_plate() -> void:
	is_open = false
	visible = false
	_current_choices = []


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var num := -1
		match event.physical_keycode:
			KEY_1: num = 1
			KEY_2: num = 2
			KEY_3: num = 3
			KEY_4: num = 4
			KEY_5: num = 5
			KEY_6: num = 6
			KEY_7: num = 7
			KEY_8: num = 8
			KEY_9: num = 9
		if num >= 1 and num <= _current_choices.size():
			_on_choice(_current_choices[num - 1])
			get_viewport().set_input_as_handled()
