# Third-person shoulder camera rig (Camera3D on a SpringArm3D).
# The Sin-Eater uses an over-the-shoulder view (GAME_BIBLE §1: "third-person
# shoulder-swinging"). Mouse motion rotates yaw/pitch; the SpringArm keeps
# collision-aware distance. No smoothing nodes — cheap on weak GPUs.
#
# SPRING_PITCH_OFFSET: SpringArm3D places its child at LOCAL +Z (verified by
# tools/probe_springarm.gd: camera lands at (0,0,3.0) looking -Z). Edmund's
# rig faces +Z (Z-up FBX fix), so the arm is yawed by PI to put the camera
# BEHIND the character's back, looking over the shoulder.
extends Node3D

const MOUSE_SENSITIVITY_BASE := 0.0025
var mouse_sensitivity := MOUSE_SENSITIVITY_BASE   # ×SettingsSystem multiplier
const PITCH_MIN := -1.2
const PITCH_MAX := 0.6
const SPRING_YAW_OFFSET := PI

var pitch := -0.25
var yaw := 0.0

@onready var spring: SpringArm3D = $SpringArm
@onready var camera: Camera3D = $SpringArm/Camera3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var settings := get_tree().root.get_node_or_null("SettingsSystem")
	if settings:
		mouse_sensitivity = MOUSE_SENSITIVITY_BASE * float(settings.camera_sensitivity)
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, PITCH_MIN, PITCH_MAX)
		_apply_rotation()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _apply_rotation() -> void:
	rotation = Vector3(0.0, yaw, 0.0)
	spring.rotation = Vector3(pitch, SPRING_YAW_OFFSET, 0.0)


# Camera LOOK direction projected on the ground plane (world space) —
# used by the player for camera-relative movement without a feedback loop:
# the rig is a CHILD of the player body, so movement composes the body's
# own basis with the LOCAL mouse-orbit yaw only.
# Derivation: arm yawed by PI -> camera plane-look in rig space =
# (sin yaw, 0, cos yaw); world adds the body's basis.
func look_direction_plane() -> Vector3:
	var l := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	return (global_basis * l).normalized()


# Right vector on the ground plane (world space) = camera local +X.
func right_direction_plane() -> Vector3:
	var r := Vector3(cos(rotation.y), 0.0, -sin(rotation.y))
	return (global_basis * r).normalized()
