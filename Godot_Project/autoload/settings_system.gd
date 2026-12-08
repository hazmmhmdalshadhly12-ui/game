# SettingsSystem — audio / graphics / camera / display settings.
#
# Autoload: registered as "SettingsSystem" in project.godot (before EdmundUI).
# Persists to user://tls_settings.json and applies on load.
#
# Graphics targets the Intel HD 4000 contract: the LOW quality tier disables
# shadows and fog and halves the ambient energy — cheap wins for the
# Compatibility renderer. MEDIUM keeps the world as authored.
extends Node

signal settings_changed

const SETTINGS_PATH := "res://../user://tls_settings.json"  # unused; kept none
const RESOLUTIONS := [
	{"label": "1280 × 720", "size": Vector2i(1280, 720)},
	{"label": "1600 × 900", "size": Vector2i(1600, 900)},
	{"label": "1920 × 1080", "size": Vector2i(1920, 1080)},
]

var master_volume := 0.8      # 0..1 linear, Master bus
var camera_sensitivity := 1.0 # multiplier on the rig's base 0.0025
var graphics_quality := "medium"   # "low" | "medium"
var resolution_index := 0
var fullscreen := false


func _ready() -> void:
	load_settings()
	apply_audio()
	call_deferred("apply_graphics")
	call_deferred("apply_display")


# ── audio ─────────────────────────────────────────────────────────
func apply_audio() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(master_volume, 0.0001, 1.0)))
		AudioServer.set_bus_mute(idx, master_volume <= 0.001)


# ── graphics (Compatibility renderer contract) ────────────────────
func apply_graphics() -> void:
	var world := get_tree().root.get_world_3d()
	if world == null:
		return
	var env := world.environment
	var low := graphics_quality == "low"
	if env:
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.glow_enabled = false
		if low:
			env.fog_enabled = false
			env.ambient_light_energy = 0.35
		else:
			env.fog_enabled = true
			env.ambient_light_energy = 0.5
	# shadows: only medium keeps the single directional shadow
	for node in get_tree().get_nodes_in_group("world_lights"):
		if node is DirectionalLight3D:
			(node as DirectionalLight3D).shadow_enabled = not low
	# village scene light is not grouped; find it once
	var dir := _find_directional(get_tree().current_scene)
	if dir:
		dir.shadow_enabled = not low


func _find_directional(root: Node) -> DirectionalLight3D:
	if root == null:
		return null
	if root is DirectionalLight3D:
		return root
	for c in root.get_children():
		var found := _find_directional(c)
		if found:
			return found
	return null


# ── display ───────────────────────────────────────────────────────
func apply_display() -> void:
	var win := get_window()
	if win == null:
		return
	if fullscreen:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		var size: Vector2i = RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]["size"]
		win.size = size
		var screen_size: Vector2i = DisplayServer.screen_get_size()
		win.position = (screen_size - win.size) / 2


func set_resolution(i: int) -> void:
	resolution_index = i
	apply_display()
	save_settings()
	settings_changed.emit()


func set_graphics(q: String) -> void:
	graphics_quality = q
	apply_graphics()
	save_settings()
	settings_changed.emit()


func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	apply_audio()
	save_settings()
	settings_changed.emit()


func set_camera_sensitivity(v: float) -> void:
	camera_sensitivity = clampf(v, 0.2, 3.0)
	save_settings()
	settings_changed.emit()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply_display()
	save_settings()
	settings_changed.emit()


# ── persistence ───────────────────────────────────────────────────
func save_settings() -> void:
	var payload := {
		"version": 1,
		"master_volume": master_volume,
		"camera_sensitivity": camera_sensitivity,
		"graphics_quality": graphics_quality,
		"resolution_index": resolution_index,
		"fullscreen": fullscreen,
	}
	var f := FileAccess.open("user://tls_settings.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_settings() -> void:
	if not FileAccess.file_exists("user://tls_settings.json"):
		return
	var f := FileAccess.open("user://tls_settings.json", FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var d: Dictionary = parsed
		master_volume = float(d.get("master_volume", 0.8))
		camera_sensitivity = float(d.get("camera_sensitivity", 1.0))
		graphics_quality = String(d.get("graphics_quality", "medium"))
		resolution_index = int(d.get("resolution_index", 0))
		fullscreen = bool(d.get("fullscreen", false))
