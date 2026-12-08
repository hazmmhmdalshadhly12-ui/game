# EdmundPanel — base class for the historical overlay panels.
#
# A CanvasLayer holding one centered parchment sheet, hidden by default,
# toggled with open()/close(). Subclasses override _build(content: VBoxContainer)
# and optionally _on_open(). Esc/J etc. are routed by the EdmundUI
# orchestrator; panels also close on their own header "×" button.
class_name EdmundPanel
extends CanvasLayer

signal panel_closed

var sheet: PanelContainer
var content: VBoxContainer
var is_open := false
@export var auto_open := false   # demo wrappers open themselves when run directly

var _title := "PANEL"
var _min_size := Vector2i(680, 420)


func _init(title: String = "PANEL", min_size := Vector2i(680, 420)) -> void:
	_title = title
	_min_size = min_size
	layer = 20


func _ready() -> void:
	var t := HistoricalTheme.build()
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", HistoricalTheme.sheet_box(4))
	sheet.custom_minimum_size = Vector2(_min_size)

	# full-screen dim + centering
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.06, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	dim.theme = t
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	center.theme = t
	center.add_child(sheet)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	sheet.add_child(margin)

	var outer := VBoxContainer.new()
	margin.add_child(outer)

	# header: rule + title + close
	var header := HBoxContainer.new()
	var title := HistoricalTheme.label(_title, 22, HistoricalTheme.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "  ✕  "
	close_btn.pressed.connect(close)
	header.add_child(close_btn)
	outer.add_child(header)
	outer.add_child(HistoricalTheme.rule())

	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(content)

	_build(content)
	visible = false
	if auto_open:
		call_deferred("open")


func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	_on_open()
	_rebuild()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	panel_closed.emit()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


# subclasses rebuild dynamic content here (called on every open)
func _rebuild() -> void:
	pass


# subclasses create their static structure once here
func _build(_content: VBoxContainer) -> void:
	pass


func _on_open() -> void:
	pass
