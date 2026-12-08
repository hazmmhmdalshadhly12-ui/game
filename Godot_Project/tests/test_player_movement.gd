# Player movement + interaction test (headless, real physics):
#   godot46 --headless --path Godot_Project res://tests/test_player_movement.tscn
# Simulates input actions, drives physics frames, and verifies:
#   walk/run speeds, start/stop anim transitions, wall collision (no
#   penetration), interaction pipeline (scanner -> stub -> player notify ->
#   interact anim), face_towards.
extends Node3D

var failures := 0
var player: CharacterBody3D
var interacted_fired := false
var stub: Area3D


func _ready() -> void:
	print("TLS-PLY-TEST: begin")
	await _run_tests()
	print("TLS-PLY-TEST result=%s" % ("PASS" if failures == 0 else "FAIL(%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)


func _run_tests() -> void:
	player = get_node("EdmundVale")
	stub = get_node("StubInteractable")
	player.interacted.connect(func(_a: Area3D) -> void: interacted_fired = true)

	_check("player in 'player' group", player.is_in_group("player"))
	_check("real rig built", player.get_node_or_null("Visual/TLS_Rig_Human_Edmund") != null)
	var ap: AnimationPlayer = player.get_node("AnimationPlayer")
	_check("anim library ready", ap.has_animation("edmund/idle"))

	# face -Z (toward the wall at z=-7); W walks toward the face direction
	player.rotation.y = PI
	for i in 3:
		await get_tree().physics_frame

	# 1) walk forward: 40 frames at ~60fps
	Input.action_press("move_forward")
	for i in 40:
		await get_tree().physics_frame
	var pos_after_walk: Vector3 = player.global_position
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_check("walk moves (dz=%.2f)" % pos_after_walk.z, pos_after_walk.z < -0.5)
	_check("walk speed ~1.1 (got %.2f)" % speed, absf(speed - 1.1) < 0.6)
	_check("walk anim playing", String(ap.current_animation).ends_with("walk"))
	Input.action_release("move_forward")

	# 2) run: hold run action + forward
	Input.action_press("run")
	Input.action_press("move_forward")
	for i in 50:
		await get_tree().physics_frame
	speed = Vector2(player.velocity.x, player.velocity.z).length()
	_check("run speed ~2.1 (got %.2f)" % speed, absf(speed - 2.1) < 0.75)
	_check("run anim playing", String(ap.current_animation).ends_with("run"))

	# 3) wall collision: wall at z = -7 (box), player must stop before z < -6.3
	for i in 60:
		await get_tree().physics_frame
	var wall_pos: Vector3 = player.global_position
	_check("wall stops player (z=%.2f > -6.3)" % wall_pos.z, wall_pos.z > -6.3)
	Input.action_release("move_forward")
	Input.action_release("run")

	# 4) stop -> idle
	for i in 50:
		await get_tree().physics_frame
	speed = Vector2(player.velocity.x, player.velocity.z).length()
	_check("stopped (speed %.2f)" % speed, speed < 0.15)
	_check("idle after stop", String(ap.current_animation).ends_with("idle"))

	# 5) interaction: stand near the stub (proper standing height) and press E
	player.global_position = stub.global_position + Vector3(0, 0.6, 1.2)
	player.face_towards(stub.global_position)
	for i in 10:
		await get_tree().physics_frame
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 15:
		await get_tree().physics_frame
	_check("interact signal fired", interacted_fired)
	_check("interact anim playing", String(ap.current_animation).ends_with("interact"))

	# 6) input lock (dialogue/UI guard)
	player.set_input_locked(true)
	Input.action_press("move_forward")
	for i in 20:
		await get_tree().physics_frame
	var locked_pos: Vector3 = player.global_position
	Input.action_release("move_forward")
	player.set_input_locked(false)
	var speed_locked := Vector2(player.velocity.x, player.velocity.z).length()
	_check("input lock holds position (moved %.3f)" % speed_locked, speed_locked < 0.05
			and locked_pos.distance_to(stub.global_position + Vector3(0, 0.6, 1.2)) < 0.3)


func _press_shift(down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_SHIFT
	ev.pressed = down
	Input.parse_input_event(ev)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("TLS-PLY-TEST ok: ", label)
	else:
		print("TLS-PLY-TEST FAIL: ", label)
		failures += 1
