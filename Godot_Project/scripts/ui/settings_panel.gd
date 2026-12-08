# SettingsPanel — audio / graphics / camera / display (opened from the
# main menu or the pause menu). Bound to SettingsSystem; changes apply
# instantly and persist to user://tls_settings.json.
class_name SettingsPanel
extends EdmundPanel

var _volume: HSlider
var _sensitivity: HSlider
var _quality: OptionButton
var _resolution: OptionButton
var _fullscreen: CheckButton
var _status: Label


func _init() -> void:
	super("SETTINGS", Vector2i(560, 500))


func _build(content: VBoxContainer) -> void:
	var settings := get_node_or_null("/root/SettingsSystem")
	if settings == null:
		content.add_child(HistoricalTheme.label("SettingsSystem missing", 15, HistoricalTheme.BLOOD))
		return

	content.add_child(HistoricalTheme.label("Sound", 17))
	var vol_row := HBoxContainer.new()
	content.add_child(vol_row)
	vol_row.add_child(HistoricalTheme.label("Master volume", 14, HistoricalTheme.SLATE))
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 1.0
	_volume.step = 0.05
	_volume.value = settings.master_volume
	_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume.custom_minimum_size = Vector2(0, 20)
	_volume.value_changed.connect(func(v: float) -> void: settings.set_master_volume(v))
	vol_row.add_child(_volume)

	content.add_child(HistoricalTheme.rule())
	content.add_child(HistoricalTheme.label("Graphics — Intel HD 4000 contract", 17))
	_quality = OptionButton.new()
	_quality.add_item("Low (fog off, no shadows, dimmer ambient)")
	_quality.add_item("Medium (fog, shadows, as authored)")
	_quality.selected = 0 if settings.graphics_quality == "low" else 1
	_quality.item_selected.connect(func(i: int) -> void:
		settings.set_graphics("low" if i == 0 else "medium"))
	content.add_child(_quality)

	content.add_child(HistoricalTheme.rule())
	content.add_child(HistoricalTheme.label("Camera", 17))
	var sens_row := HBoxContainer.new()
	content.add_child(sens_row)
	sens_row.add_child(HistoricalTheme.label("Mouse sensitivity", 14, HistoricalTheme.SLATE))
	_sensitivity = HSlider.new()
	_sensitivity.min_value = 0.2
	_sensitivity.max_value = 3.0
	_sensitivity.step = 0.1
	_sensitivity.value = settings.camera_sensitivity
	_sensitivity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sensitivity.custom_minimum_size = Vector2(0, 20)
	_sensitivity.value_changed.connect(func(v: float) -> void: settings.set_camera_sensitivity(v))
	sens_row.add_child(_sensitivity)

	content.add_child(HistoricalTheme.rule())
	content.add_child(HistoricalTheme.label("Display", 17))
	_resolution = OptionButton.new()
	for r in settings.RESOLUTIONS:
		_resolution.add_item(String(r["label"]))
	_resolution.selected = settings.resolution_index
	_resolution.item_selected.connect(func(i: int) -> void: settings.set_resolution(i))
	content.add_child(_resolution)
	_fullscreen = CheckButton.new()
	_fullscreen.text = "Fullscreen"
	_fullscreen.button_pressed = settings.fullscreen
	_fullscreen.toggled.connect(func(on: bool) -> void: settings.set_fullscreen(on))
	content.add_child(_fullscreen)

	content.add_child(HistoricalTheme.rule())
	content.add_child(HistoricalTheme.label("Controls", 17))
	content.add_child(HistoricalTheme.label(
		"WASD / arrows — walk · Shift — run · Mouse — camera\n" +
		"E — interact / collect · F — examine closely · J — ledger\n" +
		"K — skills · I — satchel · P — pause · 1..9 — dialogue choices", 13, HistoricalTheme.SLATE))

	_status = HistoricalTheme.label("", 12, HistoricalTheme.MOOR)
	content.add_child(_status)
