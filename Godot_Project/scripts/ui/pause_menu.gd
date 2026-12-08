# PauseMenu — the October-evening pause (P). Resumes, saves, loads,
# shows the controls, quits. Pauses the whole tree while open.
class_name PauseMenu
extends EdmundPanel

var _save_status: Label


func _init() -> void:
	super("— PAUSED —", Vector2i(420, 380))


func _build(content: VBoxContainer) -> void:
	var saver := get_node_or_null("/root/SaveSystem")
	var resume := Button.new()
	resume.text = "Return to the case"
	resume.pressed.connect(close)
	content.add_child(resume)

	var save := Button.new()
	save.text = "Write the ledger (save)"
	save.disabled = saver == null
	save.pressed.connect(func() -> void:
		(get_node_or_null("/root/SaveSystem") as Node).save_game()
		_save_status.text = "The ledger is written.")
	content.add_child(save)

	var load_btn := Button.new()
	load_btn.text = "Read the ledger (load)"
	load_btn.disabled = saver == null or not saver.has_save()
	load_btn.pressed.connect(func() -> void:
		if (get_node_or_null("/root/SaveSystem") as Node).load_game():
			_save_status.text = "The ledger reads true."
			close())
	content.add_child(load_btn)

	_save_status = HistoricalTheme.label("", 12, HistoricalTheme.MOOR)
	content.add_child(_save_status)

	content.add_child(HistoricalTheme.rule())
	var controls := HistoricalTheme.label(
		"WASD walk · Shift run · Mouse camera · E interact\n" +
		"F examine · J ledger · K skills · I satchel · P pause", 13, HistoricalTheme.SLATE)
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
