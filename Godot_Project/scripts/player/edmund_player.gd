# THE LAST SIN: The Sin-Eater — Edmund Vale player controller.
# Phase 2 prototype: walk + run, no jump (by design — the game has no jumping),
# third-person shoulder camera handled by CameraRig (sibling script).
# Movement: CharacterBody3D with the repo's documented speeds
# (GAME_BIBLE: walk 4 km/h ~ 1.1 m/s, run 7.5 km/h ~ 2.1 m/s — kept slow,
# deliberate, investigative; sprint only while held).
extends CharacterBody3D

const WALK_SPEED := 1.1
const RUN_SPEED := 2.1
const ACCEL_GROUND := 12.0
const DECEL_GROUND := 16.0
const ROTATE_SPEED := 10.0

var is_running := false
var current_speed := WALK_SPEED

@onready var anim_sprite: Label3D = $Visual/BodyLabel
@onready var collision: CollisionShape3D = $Collision


func _physics_process(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_forward", "move_back")
	)
	var dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	is_running = Input.is_key_pressed(KEY_SHIFT)
	current_speed = RUN_SPEED if is_running else WALK_SPEED

	if dir.length() > 0.001:
		velocity.x = lerp(velocity.x, dir.x * current_speed, ACCEL_GROUND * delta)
		velocity.z = lerp(velocity.z, dir.z * current_speed, ACCEL_GROUND * delta)
		var target_yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, ROTATE_SPEED * delta)
		anim_sprite.text = "EDMUND — walk" if not is_running else "EDMUND — run"
	else:
		velocity.x = lerp(velocity.x, 0.0, DECEL_GROUND * delta)
		velocity.z = lerp(velocity.z, 0.0, DECEL_GROUND * delta)
		anim_sprite.text = "EDMUND — idle"

	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0

	move_and_slide()
