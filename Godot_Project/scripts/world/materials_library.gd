# MATERIALS LIBRARY — THE LAST SIN: Blackthorne village.
# Shared StandardMaterial3D instances, created ONCE and reused by every
# builder (procedural textures generated in code — no external files,
# cheap on Compatibility renderer, distinct per material so buildings do NOT
# look like repeated cubes: stone has courses, wood has planking, thatch
# has rough bands, mud has mottling).
#
# Palette from 05_Narrative/world/blackthorne_blockout.json (source of truth).
extends Node

const PALETTE := {
	"SLT": Color("3A4550"), "MSS": Color("5A6B4A"), "BRF": Color("6E5340"),
	"CDL": Color("E8A34D"), "SBL": Color("7FA8C9"), "INK": Color("1C2226"),
	"PPR": Color("D9CBB2"),
}

# Singleton access
static var _instance: Node = null

static func get_instance(parent: Node) -> Node:
	if _instance == null or not is_instance_valid(_instance):
		var n := Node.new()
		n.name = "MaterialsLibrary"
		n.set_script(load("res://scripts/world/materials_library.gd"))
		parent.add_child(n)
		_instance = n
	return _instance


var stone_wall: StandardMaterial3D
var stone_foundation: StandardMaterial3D
var wood_plank: StandardMaterial3D
var wood_dark: StandardMaterial3D
var thatch: StandardMaterial3D
var slate_roof: StandardMaterial3D
var mud_path: StandardMaterial3D
var grass_moor: StandardMaterial3D
var plaster: StandardMaterial3D
var iron: StandardMaterial3D
var glass_candle: StandardMaterial3D
var glass_cold: StandardMaterial3D
var tree_bark: StandardMaterial3D
var tree_canopy: StandardMaterial3D
var grave_stone: StandardMaterial3D
var paper_mat: StandardMaterial3D
var brick_hearth: StandardMaterial3D
var clay_pot: StandardMaterial3D
var fabric: StandardMaterial3D


func _ready() -> void:
	stone_wall = _make_noise_material(PALETTE.SLT, 0.92, 0.05, 6.0, 4.0)
	stone_foundation = _make_noise_material(PALETTE.SLT.darkened(0.18), 0.95, 0.04, 8.0, 2.0)
	wood_plank = _make_noise_material(Color("5A4632"), 0.75, 0.10, 0.9, 4.5)
	wood_dark = _make_noise_material(PALETTE.BRF.darkened(0.12), 0.7, 0.08, 1.2, 3.0)
	thatch = _make_noise_material(Color("8A7448"), 1.0, 0.6, 1.0, 1.8)
	slate_roof = _make_noise_material(PALETTE.SLT.darkened(0.08), 0.55, 0.2, 3.0, 6.0)
	mud_path = _make_noise_material(Color("6E5E48"), 1.0, 0.02, 12.0, 2.0)
	grass_moor = _make_noise_material(PALETTE.MSS, 1.0, 0.03, 10.0, 3.0)
	plaster = _make_noise_material(Color("9C9184"), 0.9, 0.05, 2.0, 1.5)
	iron = _make_noise_material(Color("2E3238"), 0.35, 0.5, 0.5, 0.8)
	glass_candle = _make_emissive(PALETTE.CDL, 1.6)
	glass_cold = _make_emissive(Color("6B7E8C"), 0.25)
	tree_bark = _make_noise_material(Color("3A342C"), 0.85, 0.05, 0.5, 7.0)
	tree_canopy = _make_noise_material(PALETTE.MSS.darkened(0.25), 1.0, 0.35, 2.5, 1.0)
	grave_stone = _make_noise_material(Color("7A7A74"), 0.8, 0.15, 5.0, 3.0)
	paper_mat = _make_noise_material(PALETTE.PPR, 0.9, 0.0, 0.4, 0.8)
	brick_hearth = _make_noise_material(Color("5E4438"), 0.85, 0.05, 2.2, 1.1)
	clay_pot = _make_noise_material(Color("7A5A44"), 0.8, 0.1, 3.0, 1.5)
	fabric = _make_noise_material(PALETTE.PPR.darkened(0.25), 1.0, 0.0, 0.8, 0.6)


# Procedural noise texture material: value noise on a small ImageTexture.
# freq_x/freq_y control feature scale (planks vs courses vs mottle).
func _make_noise_material(base: Color, rough: float, metal: float, fx: float, fy: float) -> StandardMaterial3D:
	var tex := _make_noise_texture(fx, fy)
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.albedo_texture = tex
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return m


func _make_emissive(base: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.emission_enabled = true
	m.emission = base
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _make_noise_texture(freq_x: float, freq_y: float) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1847
	# low-frequency hash grid (deterministic — same look every open)
	var grid_w := int(ceil(8 * freq_x)) + 2
	var grid_h := int(ceil(8 * freq_y)) + 2
	var grid: Array[float] = []
	grid.resize(grid_w * grid_h)
	for i in range(grid.size()):
		grid[i] = rng.randf()
	for y in range(64):
		for x in range(64):
			var fx := float(x) / 64.0 * freq_x
			var fy := float(y) / 64.0 * freq_y
			var v := _bilinear(grid, grid_w, grid_h, fx, fy)
			var g := int(clampf(v * 255.0, 0.0, 255.0))
			img.set_pixel(x, y, Color8(g, g, g))
	var t := ImageTexture.create_from_image(img)
	return t


static func _bilinear(grid: Array, gw: int, gh: int, fx: float, fy: float) -> float:
	var x0 := int(fx) % (gw - 1)
	var y0 := int(fy) % (gh - 1)
	var tx: float = fx - floorf(fx)
	var ty: float = fy - floorf(fy)
	var a: float = grid[y0 * gw + x0]
	var b: float = grid[y0 * gw + x0 + 1]
	var c: float = grid[(y0 + 1) * gw + x0]
	var d: float = grid[(y0 + 1) * gw + x0 + 1]
	return lerp(lerp(a, b, tx), lerp(c, d, tx), ty)
