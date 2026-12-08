# AnimPreview — animation test scene (runnable/standalone):
#   godot46 --headless --path Godot_Project res://scenes/edmund/anim_preview.tscn
#
# Edmund stands at the centre. Keys 1..0 and Q/E switch the procedural
# animation set; the two imported FBX captures (low-amplitude test anims)
# play side-by-side on their own rigs for honest comparison.
#   1 idle   2 walk   3 run   4 turn_left   5 turn_right
#   6 start_step   7 stop_settle   8 interact   9 inspect   0 read
class_name AnimPreview
extends Node3D

var _player: CharacterBody3D
var _ap: AnimationPlayer
var _hud: Label
const ORDER := ["idle", "walk", "run", "turn_left", "turn_right",
		"start_step", "stop_settle", "interact", "inspect", "read"]
const KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]


func _ready() -> void:
	_player = get_node("EdmundVale")
	_ap = _player.get_node("AnimationPlayer")
	_setup_hud()
	_spawn_fbx_reference("res://assets/characters/edmund/tls_anm_001_idle_v001.fbx", Vector3(3.5, 0, -1.5), "FBX idle capture")
	_spawn_fbx_reference("res://assets/characters/edmund/tls_anm_002_walk_v001.fbx", Vector3(-3.5, 0, -1.5), "FBX walk capture")


func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(24, 24)
	_hud.text = "ANIMATION PREVIEW\n1 idle  2 walk  3 run  4 turn_L  5 turn_R\n6 start  7 stop  8 interact  9 inspect  0 read\nFBX reference rigs stand beside (their own low-amplitude captures)."
	_hud.add_theme_font_size_override("font_size", 16)
	layer.add_child(_hud)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	for i in KEYS.size():
		if event.physical_keycode == KEYS[i]:
			_play(ORDER[i])
	# rotate preview
	if event.physical_keycode == KEY_Q:
		_player.rotation.y += 0.4
	elif event.physical_keycode == KEY_E:
		_player.rotation.y -= 0.4


func _play(anim: String) -> void:
	if _ap.has_animation("edmund/" + anim):
		_ap.play("edmund/" + anim, 0.25)
		_hud.text = _hud.text.split("\nplaying")[0] + "\nplaying: " + anim


# The imported FBX anim scenes carry their own skeleton + AnimationPlayer
# (their root track bakes the -90°X). They play on THEIR rig untouched.
func _spawn_fbx_reference(path: String, pos: Vector3, caption: String) -> void:
	var scene: PackedScene = load(path)
	var inst: Node3D = scene.instantiate()
	inst.position = pos
	add_child(inst)
	var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		for a in ap.get_animation_list():
			if ap.get_animation(a).length > 1.0:
				ap.play(a)
				ap.speed_scale = 1.0
				ap.loop_mode if false else null  # keep authored loop flags
				break
	var layer := CanvasLayer.new()
	add_child(layer)
	var lbl := Label.new()
	lbl.position = Vector2(24, 140)
	lbl.text = caption + " (reference only)"
	lbl.add_theme_font_size_override("font_size", 12)
	layer.add_child(lbl)
