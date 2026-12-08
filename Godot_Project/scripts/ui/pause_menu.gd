# PauseMenu — the October-evening pause (P).
# Resume / Journal / Settings / Save / Main Menu / Controls / Quit.
# Pauses the whole tree while open.
class_name PauseMenu
extends EdmundPanel

var _save_status: Label


func _init() -> void:
	super("— PAUSED —", Vector2i(460, 480))


func _build(content: VBoxContainer) -> void:
	var resume := Button.new()
	resume.text = "Return to the case"
	resume.pressed.connect(close)
	content.add_child(resume)

	var journal_btn := Button.new()
	journal_btn.text = "The ledger (J)"
	journal_btn.pressed.connect(func() -> void:
		close()
		var ui := get_node_or_null("/root/EdmundUI")
		if ui and ui.journal:
			ui.journal.open())
	content.add_child(journal_btn)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.pressed.connect(func() -> void:
		close()
		var ui := get_node_or_null("/root/EdmundUI")
		if ui and ui.settings_panel:
			ui.settings_panel.open())
	content.add_child(settings_btn)

	var saver := get_node_or_null("/root/SaveSystem")
	var save := Button.new()
	save.text = "Write the ledger (save)"
	save.disabled = saver == null
	save.pressed.connect(func() -> void:
		var flow := get_node_or_null("/root/GameFlow")
		if flow and flow.save_now():
			_save_status.text = "The ledger is written. (%s)" % Time.get_datetime_string_from_system())
	content.add_child(save)

	_save_status = HistoricalTheme.label("", 12, HistoricalTheme.MOOR)
	content.add_child(_save_status)

	var load_btn := Button.new()
	load_btn.text = "Read the last ledger (load)"
	load_btn.disabled = saver == null or not saver.has_save()
	load_btn.pressed.connect(func() -> void:
		if (get_node_or_null("/root/SaveSystem") as Node).load_game():
			_save_status.text = "The ledger reads true."
			close())
	content.add_child(load_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		get_node("/root/GameFlow").go_to_main_menu())
	content.add_child(menu_btn)

	content.add_child(HistoricalTheme.rule())
	var controls := HistoricalTheme.label(
		"WASD walk · Shift run · Mouse camera · E interact · F examine\n" +
		"J ledger · K skills · I satchel · P pause · 1..9 dialogue", 13, HistoricalTheme.SLATE)
	content.add_child(controls)

	var quit := Button.new()
	quit.text = "Leave Blackthorne (quit)"
	quit.pressed.connect(func() -> void: get_tree().quit())
	content.add_child(quit)


func open() -> void:
	super.open()
	get_tree().paused = true


func close() -> void:
	super.close()
	get_tree().paused = false
