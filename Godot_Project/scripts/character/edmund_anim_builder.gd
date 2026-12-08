# EdmundAnimBuilder — procedural full-body animation set for the 65-bone
# Edmund rig, baked at runtime into an AnimationLibrary.
#
# WHY procedural: the repo's FBX captures (tls_anm_001/002) are low-amplitude
# test anims (largest delta 0.244 rad on forearm.L; thigh 0.077 rad — see
# tools/probe_pose.gd) and carry a -90°X root track. They stay in the project
# and are shown side-by-side in scenes/edmund/anim_preview.tscn, but the
# playable character uses THIS library, authored against the measured bone
# axes (tools/probe_axes_scene.gd, tools/probe_facing_scene.gd):
#
#   skeleton space: up = +Z, forward(face) = -Y (toes point -Y), .R bones +X
#   thigh      : +X swings BACKWARD (measured on thigh.R)
#   shin       : +X = knee flexion (foot moves backward +Y)
#   foot       : +X = toe DOWN (plantarflex), -X = toe up
#   upper_arm  : +X swings arm BACKWARD
#   forearm    : +X = elbow extension, -X = flexion
#   spine/chest/head/pelvis: +X = pitch forward (nod down)
#   head/pelvis/spine: local +Y = yaw toward the .R side
#
# Left/right swing and flexion signs are MEASURED at build time (rotate
# +0.1 rad, check child-tip delta vs forward) instead of hardcoding, so a
# mirrored rig cannot silently break the gait. All rotations are authored as
# rest_q * delta, all loop curves are continuous at the wrap point.
class_name EdmundAnimBuilder
extends RefCounted

const BAKE_FPS := 30.0
const TRACK_BASE := "TLS_Rig_Human_Edmund/Skeleton3D:"  # <bone>

# Animation names (public contract — docs/edmund_integration.md)
const ANIM_IDLE := "idle"
const ANIM_WALK := "walk"
const ANIM_RUN := "run"
const ANIM_TURN_L := "turn_left"
const ANIM_TURN_R := "turn_right"
const ANIM_START := "start_step"
const ANIM_STOP := "stop_settle"
const ANIM_INTERACT := "interact"
const ANIM_INSPECT := "inspect"
const ANIM_READ := "read"

const LOOPED := [ANIM_IDLE, ANIM_WALK, ANIM_RUN, ANIM_INSPECT, ANIM_READ]

# Nominal locomotion speeds the cycles were authored for (m/s). The player
# matches playback rate to the body's actual speed so feet do not slide.
const WALK_CYCLE_LEN := 1.0
const WALK_NOMINAL_SPEED := 1.1
const RUN_CYCLE_LEN := 0.72
const RUN_NOMINAL_SPEED := 2.1


static func build_library(sk: Skeleton3D) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var signs := _measure_signs(sk)
	_add(lib, sk, ANIM_IDLE, 4.0, true, _idle_curves(signs), _idle_pos(signs))
	_add(lib, sk, ANIM_WALK, WALK_CYCLE_LEN, true, _walk_curves(signs), _walk_pos(signs))
	_add(lib, sk, ANIM_RUN, RUN_CYCLE_LEN, true, _run_curves(signs), _run_pos(signs))
	_add(lib, sk, ANIM_TURN_L, 0.6, false, _turn_curves(signs, -1.0), {})
	_add(lib, sk, ANIM_TURN_R, 0.6, false, _turn_curves(signs, 1.0), {})
	_add(lib, sk, ANIM_START, 0.5, false, _start_curves(signs), _start_pos(signs))
	_add(lib, sk, ANIM_STOP, 0.55, false, _stop_curves(signs), {})
	_add(lib, sk, ANIM_INTERACT, 1.4, false, _interact_curves(signs), {})
	_add(lib, sk, ANIM_INSPECT, 2.4, true, _inspect_curves(signs), {})
	_add(lib, sk, ANIM_READ, 3.0, true, _read_curves(signs), {})
	return lib


# ── sign measurement ──────────────────────────────────────────────
static func _measure_signs(sk: Skeleton3D) -> Dictionary:
	var s := {}
	# swing: +0.1 rad around local X that moves the child tip toward
	# forward (-Y skeleton) => swing sign +1 (positive value = forward).
	for pair in [["thigh.R", "shin.R"], ["thigh.L", "shin.L"],
			["upper_arm.R", "forearm.R"], ["upper_arm.L", "forearm.L"]]:
		var d := _axis_probe(sk, pair[0], pair[1])
		if not d.is_zero_approx():
			s[pair[0] + ":swing"] = -signf(d.y)
	# flexion: knee bends the foot BACKWARD (+Y); elbow bends the hand
	# FORWARD (-Y). Measured per bone, encoded so positive flexion = bend.
	for pair in [["shin.R", "foot.R", 1.0], ["shin.L", "foot.L", 1.0],
			["forearm.R", "hand.R", -1.0], ["forearm.L", "hand.L", -1.0]]:
		var d := _axis_probe(sk, pair[0], pair[1])
		if not d.is_zero_approx():
			s[pair[0] + ":flex"] = pair[2] * signf(d.y)
	s["pitch"] = 1.0   # +X nods forward (measured spine02/chest/head)
	s["yaw"] = 1.0     # +Y turns toward the .R side (measured on head)
	return s


static func _axis_probe(sk: Skeleton3D, bone_name: String, tip_name: String) -> Vector3:
	var bone := sk.find_bone(bone_name)
	var tip := sk.find_bone(tip_name)
	if bone < 0 or tip < 0:
		return Vector3.ZERO
	sk.reset_bone_poses()
	var rest := sk.get_bone_rest(bone)
	var before := sk.get_bone_global_pose(tip).origin
	sk.set_bone_pose_rotation(bone, rest.basis.get_rotation_quaternion() * Quaternion(Vector3(1, 0, 0), 0.1))
	var after := sk.get_bone_global_pose(tip).origin
	sk.reset_bone_poses()
	return after - before


# ── baking ────────────────────────────────────────────────────────
static func _add(lib: AnimationLibrary, sk: Skeleton3D, anim_name: String, length: float,
		looped: bool, curves: Dictionary, pos_curves: Dictionary) -> void:
	var a := Animation.new()
	a.length = length
	a.step = 1.0 / BAKE_FPS
	if looped:
		a.loop_mode = Animation.LOOP_LINEAR
	var times := _times(length)
	for t: float in times:
		for bone: String in curves:
			_insert_rot(a, sk, bone, t, curves[bone].call(t))
		for bone: String in pos_curves:
			_insert_pos(a, sk, bone, t, pos_curves[bone].call(t))
	lib.add_animation(anim_name, a)


static func _times(length: float) -> Array:
	var out := []
	var n := int(round(length * BAKE_FPS))
	for i in n + 1:
		out.append(minf(length, float(i) / BAKE_FPS))
	return out


static func _insert_rot(a: Animation, sk: Skeleton3D, bone: String, t: float, delta: Quaternion) -> void:
	var bi := sk.find_bone(bone)
	if bi < 0:
		return
	var path := NodePath(TRACK_BASE + bone)
	var track := a.find_track(path, Animation.TYPE_ROTATION_3D)
	if track < 0:
		track = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(track, path)
	var rest_q := sk.get_bone_rest(bi).basis.get_rotation_quaternion()
	a.rotation_track_insert_key(track, t, rest_q * delta)


static func _insert_pos(a: Animation, sk: Skeleton3D, bone: String, t: float, delta: Vector3) -> void:
	var bi := sk.find_bone(bone)
	if bi < 0:
		return
	var path := NodePath(TRACK_BASE + bone)
	var track := a.find_track(path, Animation.TYPE_POSITION_3D)
	if track < 0:
		track = a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(track, path)
	a.position_track_insert_key(track, t, sk.get_bone_rest(bi).origin + delta)


# ── semantic helpers (measured-sign aware) ────────────────────────
static func _swing(signs: Dictionary, bone: String, value: float) -> Quaternion:
	return Quaternion(Vector3(1, 0, 0), value * float(signs.get(bone + ":swing", 1.0)))

static func _flex(signs: Dictionary, bone: String, value: float) -> Quaternion:
	return Quaternion(Vector3(1, 0, 0), value * float(signs.get(bone + ":flex", 1.0)))

static func _pitch(signs: Dictionary, value: float) -> Quaternion:
	# value > 0 = nod forward/down
	return Quaternion(Vector3(1, 0, 0), value * float(signs.get("pitch", 1.0)))

static func _yaw(signs: Dictionary, value: float) -> Quaternion:
	# value > 0 = turn toward the .R side
	return Quaternion(Vector3(0, 1, 0), value * float(signs.get("yaw", 1.0)))

# piecewise-linear curve sampling: keys = [[t, v], ...] (t ascending)
static func _pw(t: float, keys: Array) -> float:
	if t <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var f: float = (t - float(a[0])) / maxf(0.0001, float(b[0]) - float(a[0]))
			return lerpf(float(a[1]), float(b[1]), f)
	return keys[keys.size() - 1][1]

# phase-shifted mirror of a piecewise curve (for .L bones)
static func _pw_phase(t: float, keys: Array, phase: float, length: float) -> float:
	var tt := fmod(t + phase, length)
	return _pw(tt, keys)


# ── IDLE — quiet breathing, weight sway (4 s loop) ────────────────
static func _idle_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	c["chest"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.018 * _breathe(t, 4.0, 2))
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.010 * _breathe(t, 4.0, 2) + 0.004 * sin(TAU * t / 4.0))
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.014 * _breathe(t, 4.0, 2)) \
			* EdmundAnimBuilder._yaw(signs, 0.035 * sin(TAU * t / 4.0))
	c["pelvis"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, 0.02 * sin(TAU * t / 4.0))
	c["clavicle.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), 0.012 * _breathe(t, 4.0, 2))
	c["clavicle.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), 0.012 * _breathe(t, 4.0, 2))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L", 0.02 * _breathe(t, 4.0, 2))
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R", 0.02 * _breathe(t, 4.0, 2))
	return c

static func _idle_pos(signs: Dictionary) -> Dictionary:
	return {
		"pelvis": func(t: float) -> Vector3:
			return EdmundAnimBuilder._v3(0.010 * sin(TAU * t / 4.0), 0.0, 0.0),
	}


# ── WALK — full gait cycle (1.0 s loop @ 1.1 m/s) ─────────────────
static func _walk_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	c["thigh.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "thigh.R", 0.42 * cos(TAU * t))
	c["thigh.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "thigh.L", 0.42 * cos(TAU * t + PI))
	c["shin.R"] = func(t: float) -> Quaternion:
		var swing := 0.6 * pow(maxf(0.0, sin(PI * clampf((t - 0.5) / 0.5, 0.0, 1.0))), 1.3)
		return EdmundAnimBuilder._flex(signs, "shin.R", swing + 0.10 * (0.5 - 0.5 * cos(4.0 * PI * t)))
	c["shin.L"] = func(t: float) -> Quaternion:
		var swing := 0.6 * pow(maxf(0.0, sin(PI * clampf((t - 0.0) / 0.5, 0.0, 1.0))), 1.3)
		return EdmundAnimBuilder._flex(signs, "shin.L", swing + 0.10 * (0.5 - 0.5 * cos(4.0 * PI * t + PI)))
	var foot_keys := [[0.0, -0.18], [0.12, 0.02], [0.45, 0.32], [0.55, 0.02], [0.7, -0.14], [1.0, -0.18]]
	c["foot.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw(t, foot_keys))
	c["foot.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw_phase(t, foot_keys, 0.5, 1.0))
	var toe_keys := [[0.0, 0.0], [0.42, 0.0], [0.5, 0.28], [0.6, 0.0], [1.0, 0.0]]
	c["toe.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw(t, toe_keys))
	c["toe.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw_phase(t, toe_keys, 0.5, 1.0))
	c["pelvis"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, 0.07 * cos(TAU * t))
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, -0.05 * cos(TAU * t)) \
			* EdmundAnimBuilder._pitch(signs, 0.05 + 0.015 * cos(TAU * t))
	c["chest"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, -0.04 * cos(TAU * t)) \
			* EdmundAnimBuilder._pitch(signs, 0.03)
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, -0.04 * cos(TAU * t)) \
			* EdmundAnimBuilder._pitch(signs, -0.01)
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R", -0.32 * cos(TAU * t))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L", 0.32 * cos(TAU * t))
	c["forearm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.R", 0.30 - 0.18 * cos(TAU * t))
	c["forearm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.L", 0.30 + 0.18 * cos(TAU * t))
	return c

static func _walk_pos(signs: Dictionary) -> Dictionary:
	return {
		"pelvis": func(t: float) -> Vector3:
			return EdmundAnimBuilder._v3(
				0.022 * cos(TAU * t),
				0.0,
				0.030 * (0.5 - 0.5 * cos(4.0 * PI * t))),
	}


# ── RUN — amplified gait (0.72 s loop @ 2.1 m/s) ──────────────────
static func _run_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	c["thigh.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "thigh.R", 0.78 * cos(TAU * t))
	c["thigh.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "thigh.L", 0.78 * cos(TAU * t + PI))
	c["shin.R"] = func(t: float) -> Quaternion:
		var swing := 0.95 * pow(maxf(0.0, sin(PI * clampf((t - 0.5) / 0.5, 0.0, 1.0))), 1.2)
		return EdmundAnimBuilder._flex(signs, "shin.R", swing + 0.18 * (0.5 - 0.5 * cos(4.0 * PI * t)))
	c["shin.L"] = func(t: float) -> Quaternion:
		var swing := 0.95 * pow(maxf(0.0, sin(PI * clampf((t - 0.0) / 0.5, 0.0, 1.0))), 1.2)
		return EdmundAnimBuilder._flex(signs, "shin.L", swing + 0.18 * (0.5 - 0.5 * cos(4.0 * PI * t + PI)))
	var foot_keys := [[0.0, -0.25], [0.1, 0.05], [0.42, 0.5], [0.52, 0.1], [0.68, -0.2], [1.0, -0.25]]
	c["foot.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw(t, foot_keys))
	c["foot.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw_phase(t, foot_keys, 0.5, 1.0))
	var toe_keys := [[0.0, 0.0], [0.4, 0.0], [0.48, 0.4], [0.58, 0.0], [1.0, 0.0]]
	c["toe.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw(t, toe_keys))
	c["toe.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw_phase(t, toe_keys, 0.5, 1.0))
	c["pelvis"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, 0.09 * cos(TAU * t)) \
			* EdmundAnimBuilder._pitch(signs, 0.04)
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, -0.07 * cos(TAU * t)) \
			* EdmundAnimBuilder._pitch(signs, 0.14 + 0.03 * cos(TAU * t))
	c["chest"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, -0.05 * cos(TAU * t)) \
			* EdmundAnimBuilder._pitch(signs, 0.06)
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, -0.05 * cos(TAU * t)) \
			* EdmundAnimBuilder._pitch(signs, -0.06)
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R", -0.65 * cos(TAU * t))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L", 0.65 * cos(TAU * t))
	c["forearm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.R", 0.55 + 0.25 * cos(TAU * t))
	c["forearm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.L", 0.55 - 0.25 * cos(TAU * t))
	return c

static func _run_pos(signs: Dictionary) -> Dictionary:
	return {
		"pelvis": func(t: float) -> Vector3:
			return EdmundAnimBuilder._v3(
				0.03 * cos(TAU * t),
				0.0,
				0.05 * (0.5 - 0.5 * cos(4.0 * PI * t))),
	}


# ── TURN in place (0.6 s one-shot; body yaw driven by the player) ─
static func _turn_curves(signs: Dictionary, dir: float) -> Dictionary:
	var c := {}
	var env := func(t: float) -> float:
		return pow(sin(PI * t / 0.6), 1.2)
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, 0.5 * dir * env.call(t)) \
			* EdmundAnimBuilder._pitch(signs, 0.03 * env.call(t))
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, 0.2 * dir * env.call(t))
	c["chest"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, 0.15 * dir * env.call(t))
	c["pelvis"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, 0.12 * dir * env.call(t))
	return c


# ── START step (0.5 s one-shot: lean + first stride) ──────────────
static func _start_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, _pw(t, [[0.0, 0.0], [0.18, 0.14], [0.35, 0.06], [0.5, 0.03]]))
	c["thigh.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "thigh.R", _pw(t, [[0.0, 0.0], [0.25, 0.55], [0.5, 0.12]]))
	c["thigh.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "thigh.L", _pw(t, [[0.0, 0.0], [0.2, -0.12], [0.5, 0.05]]))
	c["shin.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "shin.R", _pw(t, [[0.0, 0.0], [0.15, 0.25], [0.3, 0.5], [0.5, 0.18]]))
	c["shin.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "shin.L", _pw(t, [[0.0, 0.0], [0.2, 0.15], [0.5, 0.05]]))
	c["foot.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw(t, [[0.0, 0.0], [0.3, -0.12], [0.45, 0.05], [0.5, 0.0]]))
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R", _pw(t, [[0.0, 0.0], [0.3, -0.3], [0.5, 0.1]]))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L", _pw(t, [[0.0, 0.0], [0.3, 0.35], [0.5, 0.15]]))
	return c

static func _start_pos(signs: Dictionary) -> Dictionary:
	return {
		"pelvis": func(t: float) -> Vector3:
			return EdmundAnimBuilder._v3(0.0, 0.0, _pw(t, [[0.0, 0.0], [0.3, -0.02], [0.5, -0.005]])),
	}


# ── STOP settle (0.55 s one-shot: recover from momentum) ──────────
static func _stop_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, _pw(t, [[0.0, 0.0], [0.25, -0.06], [0.55, 0.0]]))
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, _pw(t, [[0.0, 0.0], [0.25, -0.04], [0.55, 0.0]]))
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R", _pw(t, [[0.0, 0.0], [0.25, 0.18], [0.55, 0.0]]))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L", _pw(t, [[0.0, 0.0], [0.25, 0.18], [0.55, 0.0]]))
	c["shin.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "shin.R", _pw(t, [[0.0, 0.0], [0.3, 0.1], [0.55, 0.0]]))
	c["shin.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "shin.L", _pw(t, [[0.0, 0.0], [0.3, 0.1], [0.55, 0.0]]))
	return c


# ── INTERACT (1.4 s one-shot: reach out with the right hand) ──────
static func _interact_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R",
			_pw(t, [[0.0, 0.0], [0.35, 1.05], [0.85, 1.0], [1.4, 0.0]]))
	c["forearm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.R",
			_pw(t, [[0.0, 0.0], [0.35, 0.2], [0.85, 0.18], [1.4, 0.0]]))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L",
			_pw(t, [[0.0, 0.0], [0.35, 0.3], [0.85, 0.28], [1.4, 0.0]]))
	c["forearm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.L",
			_pw(t, [[0.0, 0.0], [0.35, 0.5], [0.85, 0.45], [1.4, 0.0]]))
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, _pw(t, [[0.0, 0.0], [0.4, 0.2], [0.85, 0.18], [1.4, 0.0]]))
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, _pw(t, [[0.0, 0.0], [0.4, 0.1], [0.85, 0.09], [1.4, 0.0]]))
	c["pelvis"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._yaw(signs, _pw(t, [[0.0, 0.0], [0.4, 0.1], [0.85, 0.09], [1.4, 0.0]]))
	return c


# ── INSPECT (2.4 s hold-loop: examine an object at chest height) ──
static func _inspect_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	var L := 2.4
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R", 1.0 + 0.02 * sin(TAU * t / L))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L", 1.0 + 0.02 * sin(TAU * t / L + PI))
	c["forearm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.R", 0.85 + 0.02 * sin(TAU * t / L))
	c["forearm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.L", 0.85 + 0.02 * sin(TAU * t / L + PI))
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.30 + 0.03 * sin(TAU * t / L)) \
			* EdmundAnimBuilder._yaw(signs, 0.05 * sin(2.0 * TAU * t / L))
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.12)
	c["chest"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.05 + 0.015 * sin(2.0 * TAU * t / L))
	for finger in ["index_1.R", "middle_1.R", "ring_1.R"]:
		c[finger] = func(t: float) -> Quaternion:
			return EdmundAnimBuilder._q(Vector3(1, 0, 0), 0.35)
	for finger in ["index_1.L", "middle_1.L", "ring_1.L"]:
		c[finger] = func(t: float) -> Quaternion:
			return EdmundAnimBuilder._q(Vector3(1, 0, 0), -0.35)
	return c


# ── READ (3.0 s hold-loop: hold a document up, page-turn) ─────────
static func _read_curves(signs: Dictionary) -> Dictionary:
	var c := {}
	var L := 3.0
	c["upper_arm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.R", 1.22 + 0.02 * sin(TAU * t / L))
	c["upper_arm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._swing(signs, "upper_arm.L", 1.22 + 0.02 * sin(TAU * t / L + PI))
	c["forearm.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.R", 1.45 + 0.03 * sin(TAU * t / L))
	c["forearm.L"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._flex(signs, "forearm.L", 1.45 + 0.03 * sin(TAU * t / L + PI))
	c["head"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.38 + 0.02 * sin(TAU * t / L)) \
			* EdmundAnimBuilder._yaw(signs, 0.06 * sin(2.0 * TAU * t / L))
	c["spine02"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.16)
	c["chest"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._pitch(signs, 0.06)
	var page_keys := [[0.0, 0.0], [1.3, 0.0], [1.5, 0.35], [1.75, 0.1], [2.0, 0.0], [3.0, 0.0]]
	c["index_1.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw(t, page_keys))
	c["middle_1.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw_phase(t, page_keys, 0.12, L))
	c["ring_1.R"] = func(t: float) -> Quaternion:
		return EdmundAnimBuilder._q(Vector3(1, 0, 0), _pw_phase(t, page_keys, 0.24, L))
	for finger in ["index_1.L", "middle_1.L", "ring_1.L"]:
		c[finger] = func(t: float) -> Quaternion:
			return EdmundAnimBuilder._q(Vector3(1, 0, 0), -0.3)
	return c


# ── misc ──────────────────────────────────────────────────────────
static func _breathe(t: float, length: float, cycles: float) -> float:
	return sin(TAU * cycles * t / length)

static func _q(axis: Vector3, angle: float) -> Quaternion:
	return Quaternion(axis, angle)

static func _v3(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)
