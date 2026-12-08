# THE LAST SIN: The Sin-Eater — Edmund Vale player controller (v2).
#
# Replaces the phase-2 capsule placeholder with the REAL character:
#   - visuals: EdmundRig (65-bone skinned body + 7-piece 1847 outfit)
#   - animation: EdmundAnimBuilder procedural library + crossfaded states
#   - movement: camera-relative walk/run with accel/decel, start/stop steps,
#     turn-in-place, speed-matched playback (anti foot-slide)
#
# VILLAGE COMPATIBILITY (scenes/main/village.tscn is owned by another agent
# and must keep working unchanged):
#   - this same script is attached to village.tscn's EdmundVale
#   - every child it needs is OPTIONAL (get_node_or_null): Collision,
#     Visual/BodyLabel (+ capsule meshes, hidden), CameraRig, InteractionScanner
#   - when Visual has no real rig, one is built at runtime inside Visual
#   - the old Label3D state text is replaced by the character rig
#
# Public surface for other systems (docs/edmund_integration.md):
#   signals: state_changed(new_state), interacted(area), inspect_started,
#            inspect_ended, dialogue_focus_started, dialogue_focus_ended
#   methods: set_input_locked(locked), play_hold_anim(name), stop_hold_anim(),
#            face_towards(global_pos), notify_interacted(area)
#   group:   "player"
extends CharacterBody3D

signal state_changed(new_state: String)
signal interacted(target: Node3D)
signal inspect_started
signal inspect_ended

enum MoveState { IDLE, STARTING, LOCOMOTION, STOPPING, TURNING }
enum HoldState { NONE, INSPECT, READ, ONE_SHOT }

const WALK_SPEED := 1.1        # GAME_BIBLE: 4 km/h
const RUN_SPEED := 2.1         # GAME_BIBLE: 7.5 km/h
const ACCEL_GROUND := 10.0
const DECEL_GROUND := 14.0
const ROTATE_SPEED := 9.0
const TURN_ROTATE_SPEED := 4.2      # during turn-in-place anim
const TURN_TRIGGER_ANGLE := 1.65    # ~95 deg
const STOP_TRIGGER_SPEED := 0.35
const ANIM_BLEND := 0.22
const ANIM_BLEND_FAST := 0.12
const GRAVITY := 9.8

const LIB := "edmund"


var move_state: int = MoveState.IDLE
var hold_state: int = HoldState.NONE
var input_locked := false
var current_speed := WALK_SPEED
var is_running := false
var _turn_dir := 0.0
var _turn_remaining := 0.0
var _anim_player: AnimationPlayer
var _camera_rig: Node3D
var _scanner: Node3D

@onready var visual: Node3D = get_node_or_null("Visual")
@onready var collision: CollisionShape3D = get_node_or_null("Collision")


func _ready() -> void:
	add_to_group("player")
	_camera_rig = get_node_or_null("CameraRig")
	_scanner = get_node_or_null("InteractionScanner")
	_setup_character_visual()
	_setup_animation_player()


# ── character assembly ────────────────────────────────────────────
func _setup_character_visual() -> void:
	if visual == null:
		return
	# hide the phase-2 placeholder visuals (capsule + label)
	for legacy_name in ["BodyLabel", "EdmundVisualMesh", "EdmundCoat"]:
		var legacy := visual.get_node_or_null(legacy_name)
		if legacy:
			legacy.visible = false
	var rig_result: Dictionary = EdmundRig.build(visual)
	if rig_result.is_empty():
		push_warning("EdmundPlayer: real rig unavailable; placeholder remains")
		return


func _setup_animation_player() -> void:
	_anim_player = get_node_or_null("AnimationPlayer")
	if _anim_player == null:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "AnimationPlayer"  # deterministic for get_node()
		add_child(_anim_player)
	_anim_player.root_node = NodePath("../Visual")
	var sk := visual.get_node_or_null("TLS_Rig_Human_Edmund/Skeleton3D") as Skeleton3D if visual else null
	if sk == null:
		push_warning("EdmundPlayer: skeleton not found under Visual; animation disabled")
		return
	if not _anim_player.has_animation_library(LIB):
		var lib: AnimationLibrary = EdmundAnimBuilder.build_library(sk)
		if lib != null:
			_anim_player.add_animation_library(LIB, lib)
	_anim_player.animation_finished.connect(_on_animation_finished)
	_play_anim(EdmundAnimBuilder.ANIM_IDLE, 0.0)


# ── main loop ─────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	if hold_state == HoldState.INSPECT or hold_state == HoldState.READ:
		_damp_velocity(delta, DECEL_GROUND * 2.0)
		move_and_slide()
		return

	var input_dir := Vector2.ZERO
	if not input_locked:
		input_dir = Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("move_forward", "move_back"))

	var dir := _camera_relative_direction(input_dir)
	is_running = not input_locked and _run_held()
	current_speed = RUN_SPEED if is_running else WALK_SPEED

	if dir.length() > 0.05:
		_move_towards(dir, delta)
	else:
		_decelerate(delta)

	move_and_slide()
	_update_state_machine(delta, dir)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0


func _camera_relative_direction(input_dir: Vector2) -> Vector3:
	if input_dir.length() < 0.01:
		return Vector3.ZERO
	# The camera rig is a CHILD of the body, so camera-relative movement is:
	# body basis ∘ mouse-orbit yaw ∘ local input. W walks toward the face
	# direction (+Z local — the rig faces +Z), which equals the camera look
	# when orbit is 0. Using only the LOCAL orbit yaw avoids the feedback
	# loop (body turning chasing a co-rotating camera).
	var orbit := 0.0
	if _camera_rig != null:
		orbit = _camera_rig.rotation.y
	var local := Quaternion(Vector3.UP, orbit) * Vector3(input_dir.x, 0.0, -input_dir.y)
	return (global_basis * local).normalized()


func _run_held() -> bool:
	if InputMap.has_action("run"):
		return Input.is_action_pressed("run")
	return Input.is_key_pressed(KEY_SHIFT)


func _move_towards(dir: Vector3, delta: float) -> void:
	velocity.x = lerpf(velocity.x, dir.x * current_speed, ACCEL_GROUND * delta)
	velocity.z = lerpf(velocity.z, dir.z * current_speed, ACCEL_GROUND * delta)

	var target_yaw := atan2(dir.x, dir.z)
	var yaw_error := absf(angle_difference(rotation.y, target_yaw))
	var speed := Vector2(velocity.x, velocity.z).length()

	if move_state == MoveState.TURNING:
		rotation.y = lerp_angle(rotation.y, target_yaw, TURN_ROTATE_SPEED * delta)
		return
	if yaw_error > TURN_TRIGGER_ANGLE and speed < STOP_TRIGGER_SPEED:
		_begin_turn(target_yaw)
		return
	rotation.y = lerp_angle(rotation.y, target_yaw, ROTATE_SPEED * delta)


func _decelerate(delta: float) -> void:
	_damp_velocity(delta, DECEL_GROUND)


func _damp_velocity(delta: float, decel: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, decel * delta)
	velocity.z = lerpf(velocity.z, 0.0, decel * delta)


func _begin_turn(target_yaw: float) -> void:
	move_state = MoveState.TURNING
	var yaw_error := angle_difference(rotation.y, target_yaw)
	_turn_dir = signf(yaw_error)
	_turn_remaining = absf(yaw_error)
	# turn_time = time needed to rotate the remaining angle at TURN rate
	var turn_time := clampf(_turn_remaining / TURN_ROTATE_SPEED, 0.35, 0.85)
	_anim_player.speed_scale = clampf(turn_time / 0.6, 0.7, 1.6)
	_play_anim(EdmundAnimBuilder.ANIM_TURN_R if yaw_error > 0.0 else EdmundAnimBuilder.ANIM_TURN_L, ANIM_BLEND_FAST)


func _update_state_machine(delta: float, dir: Vector3) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()

	match move_state:
		MoveState.TURNING:
			if dir.length() > 0.05:
				var target_yaw := atan2(dir.x, dir.z)
				rotation.y = lerp_angle(rotation.y, target_yaw, TURN_ROTATE_SPEED * delta)
				_turn_remaining = absf(angle_difference(rotation.y, target_yaw))
				if _turn_remaining < 0.25:
					_end_turn()
			else:
				_turn_remaining -= TURN_ROTATE_SPEED * delta
				if _turn_remaining <= 0.05:
					_end_turn()
		MoveState.STARTING:
			if dir.length() < 0.05 and speed < STOP_TRIGGER_SPEED:
				_enter(MoveState.IDLE, EdmundAnimBuilder.ANIM_IDLE, ANIM_BLEND)
			elif speed > STOP_TRIGGER_SPEED:
				pass  # wait for the start_step one-shot to finish
		MoveState.LOCOMOTION:
			_update_locomotion_anim(speed, delta)
			if dir.length() < 0.05 and speed < STOP_TRIGGER_SPEED:
				_enter(MoveState.IDLE, EdmundAnimBuilder.ANIM_IDLE, ANIM_BLEND)
			elif dir.length() < 0.05 and speed >= STOP_TRIGGER_SPEED:
				_enter(MoveState.STOPPING, EdmundAnimBuilder.ANIM_STOP, ANIM_BLEND_FAST)
		MoveState.STOPPING:
			if dir.length() > 0.05:
				_begin_start_step()
			# idle crossfade happens on the stop_settle finished signal
		MoveState.IDLE:
			if dir.length() > 0.05:
				_begin_start_step()
			elif speed > STOP_TRIGGER_SPEED:
				_enter(MoveState.LOCOMOTION, EdmundAnimBuilder.ANIM_WALK, ANIM_BLEND)
		MoveState.STARTING:
			pass

	# speed-matched playback (anti foot-slide)
	if move_state == MoveState.LOCOMOTION and _anim_player.current_animation != null:
		var anim := String(_anim_player.current_animation)
		if anim.ends_with(EdmundAnimBuilder.ANIM_WALK):
			_anim_player.speed_scale = clampf(speed / EdmundAnimBuilder.WALK_NOMINAL_SPEED, 0.6, 1.6)
		elif anim.ends_with(EdmundAnimBuilder.ANIM_RUN):
			_anim_player.speed_scale = clampf(speed / EdmundAnimBuilder.RUN_NOMINAL_SPEED, 0.6, 1.8)


func _update_locomotion_anim(speed: float, _delta: float) -> void:
	var want := EdmundAnimBuilder.ANIM_RUN if is_running and speed > WALK_SPEED + 0.25 else EdmundAnimBuilder.ANIM_WALK
	if _anim_player.current_animation == null or \
			not String(_anim_player.current_animation).ends_with(want):
		_play_anim(want, ANIM_BLEND)


func _begin_start_step() -> void:
	_enter(MoveState.STARTING, EdmundAnimBuilder.ANIM_START, ANIM_BLEND_FAST)
	_anim_player.speed_scale = 1.0


func _end_turn() -> void:
	_anim_player.speed_scale = 1.0
	if Vector2(velocity.x, velocity.z).length() > STOP_TRIGGER_SPEED:
		_enter(MoveState.LOCOMOTION, EdmundAnimBuilder.ANIM_WALK, ANIM_BLEND_FAST)
	else:
		_enter(MoveState.IDLE, EdmundAnimBuilder.ANIM_IDLE, ANIM_BLEND_FAST)


func _enter(state: int, anim: String, blend: float) -> void:
	move_state = state
	if anim != "":
		_play_anim(anim, blend)
	_anim_player.speed_scale = 1.0
	state_changed.emit(_state_name(state))


func _play_anim(anim: String, blend: float) -> void:
	if _anim_player == null or not _anim_player.has_animation(LIB + "/" + anim):
		return
	if _anim_player.current_animation != null and \
			String(_anim_player.current_animation).ends_with(anim) and \
			_anim_player.is_playing():
		return
	_anim_player.play(LIB + "/" + anim, blend)


func _on_animation_finished(anim_name: StringName) -> void:
	var anim := String(anim_name)
	if hold_state == HoldState.ONE_SHOT:
		hold_state = HoldState.NONE
	if anim.ends_with(EdmundAnimBuilder.ANIM_START):
		var speed := Vector2(velocity.x, velocity.z).length()
		if speed > STOP_TRIGGER_SPEED:
			_enter(MoveState.LOCOMOTION,
					EdmundAnimBuilder.ANIM_RUN if is_running else EdmundAnimBuilder.ANIM_WALK, ANIM_BLEND_FAST)
		else:
			_enter(MoveState.IDLE, EdmundAnimBuilder.ANIM_IDLE, ANIM_BLEND)
	elif anim.ends_with(EdmundAnimBuilder.ANIM_STOP):
		_enter(MoveState.IDLE, EdmundAnimBuilder.ANIM_IDLE, ANIM_BLEND)
	elif anim.ends_with(EdmundAnimBuilder.ANIM_TURN_L) or anim.ends_with(EdmundAnimBuilder.ANIM_TURN_R):
		_end_turn()
	elif anim.ends_with(EdmundAnimBuilder.ANIM_INTERACT):
		if Vector2(velocity.x, velocity.z).length() > 0.05:
			_begin_start_step()
		else:
			_enter(MoveState.IDLE, EdmundAnimBuilder.ANIM_IDLE, ANIM_BLEND)


# ── holds (inspect / read) & interaction hooks ────────────────────
func play_hold_anim(kind: int) -> void:
	var anim := EdmundAnimBuilder.ANIM_INSPECT if kind == HoldState.INSPECT else EdmundAnimBuilder.ANIM_READ
	hold_state = kind
	_play_anim(anim, ANIM_BLEND_FAST)
	_anim_player.speed_scale = 1.0
	if kind == HoldState.INSPECT:
		inspect_started.emit()


func stop_hold_anim() -> void:
	if hold_state == HoldState.NONE:
		return
	hold_state = HoldState.NONE
	inspect_ended.emit()
	if Vector2(velocity.x, velocity.z).length() > 0.05:
		_begin_start_step()
	else:
		_enter(MoveState.IDLE, EdmundAnimBuilder.ANIM_IDLE, ANIM_BLEND_FAST)


func notify_interacted(target: Node3D) -> void:
	# called by InteractionScanner after a successful try_interact
	if hold_state == HoldState.INSPECT or hold_state == HoldState.READ:
		stop_hold_anim()
	hold_state = HoldState.ONE_SHOT
	_play_anim(EdmundAnimBuilder.ANIM_INTERACT, ANIM_BLEND_FAST)
	_anim_player.speed_scale = 1.0
	interacted.emit(target)


func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if locked:
		velocity.x = 0.0
		velocity.z = 0.0


func face_towards(global_pos: Vector3) -> void:
	var to := global_pos - global_position
	to.y = 0.0
	if to.length() > 0.01:
		rotation.y = atan2(to.x, to.z)


func _state_name(state: int) -> String:
	match state:
		MoveState.IDLE: return "idle"
		MoveState.STARTING: return "starting"
		MoveState.LOCOMOTION: return "locomotion"
		MoveState.STOPPING: return "stopping"
		MoveState.TURNING: return "turning"
	return "unknown"
