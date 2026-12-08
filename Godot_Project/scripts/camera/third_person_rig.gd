# Third-person shoulder camera rig (Camera3D on a SpringArm3D).
# The Sin-Eater uses an over-the-shoulder view (GAME_BIBLE §1: "third-person
# shoulder-swinging"). Mouse motion rotates yaw/pitch; the SpringArm keeps
# collision-aware distance. No smoothing nodes — cheap on weak GPUs.
extends Node3D

const MOUSE_SENSITIVITY := 0.0025
const PITCH_MIN := -1.2
const PITCH_MAX := 0.6

var pitch := -0.25
var yaw := 0.0

@onready var spring: SpringArm3D = $SpringArm
@onready var camera: Camera3D = $SpringArm/Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		yaw -= event.relative.x * MOUSE_SENSITIVITY
		pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY, PITCH_MIN, PITCH_MAX)
		_apply_rotation()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _apply_rotation() -> void:
	rotation = Vector3(0.0, yaw, 0.0)
	spring.rotation = Vector3(pitch, 0.0, 0.0)
