# InteractionHUD — the historical interaction prompt (bottom-center) and
# the candle-tinted event ticker (top-left). Fed by the EdmundUI
# orchestrator from the player's scanner + CaseManager signals.
class_name InteractionHUD
extends CanvasLayer

var _prompt: Label
var _prompt_plate: PanelContainer
var _ticker: Label
var _ticker_plate: PanelContainer
var _ticker_time := 0.0


func _ready() -> void:
	layer = 15

	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.theme = HistoricalTheme.build()
	add_child(anchor)

	# interaction prompt: small ink plate, bottom-center
	_prompt_plate = PanelContainer.new()
	_prompt_plate.add_theme_stylebox_override("panel", HistoricalTheme.ink_box(2))
	_prompt_plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_plate.offset_bottom = -64
	anchor.add_child(_prompt_plate)
	_prompt = HistoricalTheme.label("", 16, HistoricalTheme.CANDLE)
	_prompt_plate.add_child(_prompt)

	# ticker: parchment strip, top-left
	_ticker_plate = PanelContainer.new()
	_ticker_plate.add_theme_stylebox_override("panel", HistoricalTheme.sheet_box(0))
	_ticker_plate.position = Vector2(16, 16)
	anchor.add_child(_ticker_plate)
	_ticker = HistoricalTheme.label("", 14, HistoricalTheme.INK)
	_ticker_plate.add_child(_ticker)


func show_prompt(text: String) -> void:
	_prompt.text = text
	_prompt_plate.visible = text != ""


func tick(text: String) -> void:
	_ticker.text = text
	_ticker_plate.visible = true
	_ticker_time = 4.0


func _process(delta: float) -> void:
	if _ticker_time > 0.0:
		_ticker_time -= delta
		if _ticker_time <= 0.0:
			_ticker_plate.visible = false
