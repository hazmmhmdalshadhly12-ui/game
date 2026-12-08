# Title + controls overlay (H toggles). Shows the game name and the control
# map; FPS toggle (F) handled by Village self-test logic.
extends CanvasLayer

@onready var panel: PanelContainer = $Panel
@onready var title: Label = $Panel/Margin/VBox/Title
@onready var body: RichTextLabel = $Panel/Margin/VBox/Body


func _ready() -> void:
	title.text = "THE LAST SIN: The Sin-Eater"
	body.text = "[color=#E8A34D]Blackthorne, Wales — October 1847[/color]\n"
	body.text += "[color=#D9CBB2]A historical gothic mystery adventure — Godot prototype (phase 2)[/color]\n\n"
	body.text += "[b]Controls[/b]\n"
	body.text += "WASD / arrows — walk\n"
	body.text += "Hold Shift — run\n"
	body.text += "Mouse — third-person camera\n"
	body.text += "E — interact / collect evidence\n"
	body.text += "J — investigation ledger\n"
	body.text += "H — this help\n"
	body.text += "F — FPS counter\n"
	body.text += "Esc — release / recapture mouse"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		panel.visible = not panel.visible
