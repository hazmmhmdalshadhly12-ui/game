# Reading overlay — shared UI for letters/books/signs (kind="read").
# Dark parchment panel with the text; E/click closes. Created lazily ONCE.
extends CanvasLayer

var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel


func _ready() -> void:
	layer = 50
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _make_style())
	_panel.visible = false
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(640, 380)
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 21)
	_title.add_theme_color_override("font_color", Color("E8A34D"))
	box.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_body)
	var hint := Label.new()
	hint.text = "[E] / click — close"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("7FA8C9"))
	box.add_child(hint)


func _make_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.07, 0.06, 0.95)
	s.border_color = Color("D9CBB2")
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(8)
	return s


func open_text(title: String, body: String) -> void:
	_title.text = title
	_body.text = body
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close() -> void:
	_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not _panel.visible:
		return
	if (event is InputEventKey and event.pressed and (event.keycode == KEY_E or event.keycode == KEY_ESCAPE)) or (event is InputEventMouseButton and event.pressed):
		_close()
		get_viewport().set_input_as_handled()
