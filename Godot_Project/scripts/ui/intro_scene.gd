# IntroScene — the opening: four parchment cards, then Blackthorne.
# Click / Space / Enter advances. Ends with GameFlow.go_to_world().
extends CanvasLayer

const SLIDES := [
	{
		"title": "Blackthorne, Wales — October 1847",
		"body": "A village of slate and sheep's wool, of one church, one inn, and one grave that did not need to be dug so soon.\n\nJosiah Vale — the sin-eater — was found at his own table, three days after the burial he should have fed at. The plate by the boundary stone stayed full.",
	},
	{
		"title": "The Letter",
		"body": "\"Mr Edmund Vale,\n\nThe village will not say what your father died refusing. The register is locked, the gravedigger will not meet my eye, and the bell rang at an hour no bell is rung.\n\nCome before the fog does. — a friend of your father's\"",
	},
	{
		"title": "Edmund Vale",
		"body": "You are Edmund Vale — the sin-eater's son, lately of London, with a coroner's patience and your father's silence to answer for.\n\nYour kit is packed: a notebook, a lens, a candle stub. The coach leaves you at the south road, where the moor gate leans against the wind.",
	},
	{
		"title": "Blackthorne",
		"body": "The village ahead holds the answers: the villagers with their guarded half-truths, the churchyard with its fresh earth, your father's cottage with its locked ledger.\n\n[E] speaks and takes. [F] examines closely. [J] is your ledger.\n\nThe fog is lifting.",
	},
]

var _idx := 0
var _title: Label
var _body: RichTextLabel
var _hint: Label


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
	sheet.custom_minimum_size = Vector2(680, 440)
	center.add_child(sheet)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	sheet.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	_title = HistoricalTheme.label("", 26, HistoricalTheme.INK)
	box.add_child(_title)
	box.add_child(HistoricalTheme.rule())
	_body = RichTextLabel.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_color_override("default_color", HistoricalTheme.INK)
	box.add_child(_body)
	_hint = HistoricalTheme.label("", 12, HistoricalTheme.SLATE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	var row := HBoxContainer.new()
	box.add_child(row)
	var skip := Button.new()
	skip.text = "Skip the letter"
	skip.pressed.connect(func() -> void: _flow().go_to_world())
	row.add_child(skip)
	var next := Button.new()
	next.text = "Continue"
	next.pressed.connect(_advance)
	row.add_child(next)
	_show(0)


func _show(i: int) -> void:
	_idx = clampi(i, 0, SLIDES.size() - 1)
	_title.text = String(SLIDES[_idx]["title"])
	_body.text = String(SLIDES[_idx]["body"])
	_hint.text = "Card %d of %d — Space / click" % [_idx + 1, SLIDES.size()]


func _advance() -> void:
	if _idx >= SLIDES.size() - 1:
		_flow().go_to_world()
	else:
		_show(_idx + 1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE or event.physical_keycode == KEY_ENTER:
			_advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		_advance()


func _flow() -> Node:
	return get_node("/root/GameFlow")
