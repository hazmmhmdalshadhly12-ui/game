# VILLAGE BUILDER — THE LAST SIN: Blackthorne, Wales, October 1847.
# Builds the COMPLETE village on top of the existing phase-2 scene:
#   - village square (center) with well and market stalls
#   - 9 landmark sites: church + churchyard, inn, general store, doctor's house,
#     Edmund's cottage (the sin-eater's), stone houses A/B/C, wooden house
#   - roads/lanes connecting everything + two clear exits (moor gate, mine road)
#   - forest ring around the village (instanced trees)
#   - full interiors for the 6 key buildings (church, inn, Edmund's, doctor's,
#     store, one house) with furniture + doors + candle light + evidence spots
#   - unified interactables via scripts/world/unified_interactable.gd
#
# Performance contract (Intel HD 4000): merged box geometry per material,
# omni lights ONLY inside interiors you enter (2 lights max per room),
# fog + one directional light outside, 1280×720.
extends Node3D

var mats: Node  # materials_library instance
var rng := RandomNumberGenerator.new()

# layout constants (metres) — square at origin, cardinal exits:
# north lane → church hill, south road → moor gate, east road → mine, west lane → Edmund's cottage
const AREA := {
	"square": Vector2(0, 0),
	"church": Vector2(0, -34),
	"churchyard": Vector2(10, -34),
	"inn": Vector2(-16, 6),
	"store": Vector2(14, -2),
	"doctor": Vector2(24, 10),
	"edmund_cottage": Vector2(-34, -22),
	"house_stone_a": Vector2(-24, -8),
	"house_stone_b": Vector2(6, 16),
	"house_wood": Vector2(-6, -14),
	"moor_gate": Vector2(0, 40),
	"mine_road": Vector2(42, 0),
}

const VILLAGE_EXTENT := 44.0   # playable half-size; walls/trees ring beyond


func _ready() -> void:
	rng.seed = 18471021
	mats = load("res://scripts/world/materials_library.gd").get_instance(self)
	_build_terrain()
	_build_roads()
	_build_square()
	_build_church()
	_build_inn()
	_build_store()
	_build_doctor()
	_build_edmund_cottage()
	_build_houses()
	_build_forest_and_walls()
	print("VILLAGE: built — buildings=9 interiors=6 interactables=", get_tree().get_nodes_in_group("interactables").size())


# ══ terrain: ground plane + gentle hill to the church ════════════
func _build_terrain() -> void:
	# main ground (green moor)
	_make_box("TerrainRoot", Vector3(110, 0.2, 110), Vector3(0, -0.1, 0), mats.grass_moor, true)
	# church hill plateau
	_make_box("ChurchHill", Vector3(30, 0.5, 26), Vector3(4, 0.05, -34), mats.grass_moor, true, true)
	# invisible world-bounds walls (player cannot fall off the map)
	for w in [
		[Vector3(0, 2, -55), Vector3(110, 4, 1)],
		[Vector3(0, 2, 55), Vector3(110, 4, 1)],
		[Vector3(-55, 2, 0), Vector3(1, 4, 110)],
		[Vector3(55, 2, 0), Vector3(1, 4, 110)],
	]:
		_make_box("Bounds", w[1], w[0], null, true, true)


# ══ roads: mud lanes between all sites ════════════════════════════
func _build_roads() -> void:
	var segs := [
		[Vector2(0, 4), Vector2(0, -18), 4.0],      # square → church hill
		[Vector2(0, -18), Vector2(0, -30), 4.0],    # church lane
		[Vector2(-10, 2), Vector2(-30, -14), 3.5],  # west lane → Edmund's
		[Vector2(8, 0), Vector2(12, -2), 3.5],      # square → store
		[Vector2(16, 4), Vector2(22, 8), 3.0],      # store → doctor
		[Vector2(-4, 2), Vector2(-6, 12), 3.0],     # north lane past house B
		[Vector2(0, 2), Vector2(0, 38), 4.5],       # south road → moor gate
		[Vector2(10, 0), Vector2(38, 0), 4.0],      # east road → mine
	]
	for i in range(segs.size()):
		var a: Vector2 = segs[i][0]
		var b: Vector2 = segs[i][1]
		var wdt: float = segs[i][2]
		var length := a.distance_to(b)
		var mid := (a + b) / 2.0
		var ang := (b - a).angle()
		var m := MeshInstance3D.new()
		m.name = "Road%d" % i
		var q := PlaneMesh.new()
		q.size = Vector2(length + 2.0, wdt)
		m.mesh = q
		m.material_override = mats.mud_path
		m.position = Vector3(mid.x, 0.03, mid.y)
		m.rotation = Vector3(-PI / 2, 0, -ang + PI / 2)
		add_child(m)


# ══ village square: well, market stalls, notice board ═════════════
func _build_square() -> void:
	_make_box("WellBase", Vector3(2.2, 0.8, 2.2), Vector3(0, 0.4, 0), mats.stone_foundation, true)
	_make_box("WellMouth", Vector3(1.6, 0.5, 1.6), Vector3(0, 0.85, 0), mats.stone_wall, true)
	_make_box("WellPostL", Vector3(0.18, 2.2, 0.18), Vector3(-0.7, 1.6, 0), mats.wood_dark, true)
	_make_box("WellPostR", Vector3(0.18, 2.2, 0.18), Vector3(0.7, 1.6, 0), mats.wood_dark, true)
	_make_box("WellRoof", Vector3(2.6, 0.22, 1.4), Vector3(0, 2.6, 0), mats.thatch, false)
	_make_box("WellBeam", Vector3(1.6, 0.14, 0.14), Vector3(0, 2.4, 0), mats.wood_dark, true)
	# market stalls (two)
	for i in range(2):
		var sx := -4.0 + i * 8.0
		_make_box("StallTable%d" % i, Vector3(2.4, 0.12, 1.2), Vector3(sx, 0.95, 4), mats.wood_plank, true)
		_make_box("StallLegA%d" % i, Vector3(0.1, 0.95, 0.1), Vector3(sx - 1.05, 0.47, 4.5), mats.wood_dark, true)
		_make_box("StallLegB%d" % i, Vector3(0.1, 0.95, 0.1), Vector3(sx + 1.05, 0.47, 4.5), mats.wood_dark, true)
		_make_box("StallAw%d" % i, Vector3(2.8, 0.16, 1.8), Vector3(sx, 2.0, 4), mats.fabric, false)
		_make_box("StallPost%d" % i, Vector3(0.1, 2.0, 0.1), Vector3(sx, 1.0, 4.8), mats.wood_dark, true)
	# notice board — readable sign
	_make_box("NoticePostsL", Vector3(0.15, 2.2, 0.15), Vector3(6.5, 1.1, 3), mats.wood_dark, true)
	_make_box("NoticePostsR", Vector3(0.15, 2.2, 0.15), Vector3(8.1, 1.1, 3), mats.wood_dark, true)
	_make_box("NoticeBoard", Vector3(1.8, 1.1, 0.14), Vector3(7.3, 1.7, 3), mats.wood_plank, true)
	_make_interactable("square_notice", "read", Vector3(7.3, 1.7, 3.2), "The Notice Board",
		"The Village Notice Board",
		"[b]BLACKTHORNE, MICHAELMAS TERM[/b]\n\n[color=#E8A34D]A REWARD[/color] is offered for information touching the state of the mine road bridge. See Squire Bellamy at the estate.\n\nBy order of the Parish: the churchyard gate is to be kept [i]latched[/i] against strayed beasts.\n\n[i]October, in the year of our Lord 1847[/i]", null)
	# the well — examine
	_make_interactable("square_well", "examine", Vector3(0, 1.1, 0), "The Well",
		"Deep and cold. Your reflection breaks on the water — a London coat where a village boy used to stand.", null)


# ══ CHURCH (St. Cynog) + churchyard ═══════════════════════════════
func _build_church() -> void:
	var base := AREA.church
	# hill steps up
	_make_box("ChurchSteps", Vector3(6, 0.45, 3), Vector3(base.x, 0.22, base.y + 9), mats.stone_foundation, true)
	# nave 14×7 stone with buttresses
	_make_box("ChurchNave", Vector3(14, 5.5, 7), Vector3(base.x, 2.75, base.y), mats.stone_wall, true)
	_make_box("ChurchRoof", Vector3(14.6, 0.5, 8), Vector3(base.x, 5.75, base.y), mats.slate_roof, true)
	# bell tower
	_make_box("TowerBase", Vector3(4, 8.5, 4), Vector3(base.x, 4.25, base.y - 5), mats.stone_wall, true)
	_make_box("TowerRoof", Vector3(4.6, 1.8, 4.6), Vector3(base.x, 9.3, base.y - 5), mats.slate_roof, false)
	# buttresses — THIS is what stops it looking like a box
	for i in range(4):
		_make_box("Buttress%d" % i, Vector3(0.5, 3.5, 0.7), Vector3(base.x - 6 + i * 4, 1.75, base.y + 3.8), mats.stone_foundation, true)
	# gothic windows (cold glass)
	for i in range(3):
		_make_box("ChurchWin%d" % i, Vector3(0.8, 2.2, 0.1), Vector3(base.x - 4 + i * 4, 3.2, base.y + 3.55), mats.glass_cold, false)
	# big door at the south face — INTERIOR beyond
	_church_interior(base)
	# ── churchyard: low wall + lychgate + graves (incl. Josiah's) ──
	var cy := AREA.churchyard
	for i in range(6):
		_make_box("CyWall%d" % i, Vector3(3.0, 0.85, 0.45), Vector3(cy.x - 7.5 + i * 3.0, 0.42, cy.y + 8), mats.stone_foundation, true)
	for i in range(6):
		_make_box("CyWallN%d" % i, Vector3(0.45, 0.85, 2.8), Vector3(cy.x - 7.5, 0.42, cy.y + 5.5 + i * 2.9), mats.stone_foundation, true)
	_make_box("LychPosts", Vector3(0.2, 2.2, 0.2), Vector3(cy.x, 1.1, cy.y + 8), mats.wood_dark, true)
	_make_box("LychRoof", Vector3(2.4, 0.2, 1.6), Vector3(cy.x, 2.3, cy.y + 8), mats.slate_roof, false)
	# graves — rows of headstones, varied tilts (not clones)
	for g in range(11):
		var gx := cy.x - 5.5 + (g % 6) * 2.2
		var gz := cy.y + 1.5 + (g / 6) * 3.0
		var hs := _make_box("Grave%d" % g, Vector3(0.55, 0.9 + rng.randf_range(-0.15, 0.2), 0.18), Vector3(gx, 0.45, gz), mats.grave_stone, true)
		hs.rotation = Vector3(0, rng.randf_range(-0.35, 0.35), rng.randf_range(-0.12, 0.12))
	# Josiah Vale's grave — the story anchor (real evidence EVD-GRAVE)
	_make_box("JosiahGrave", Vector3(0.7, 1.1, 0.22), Vector3(cy.x + 1.4, 0.55, cy.y + 5.2), mats.grave_stone, true)
	_make_interactable("josiah_grave", "evidence", Vector3(cy.x + 1.4, 1.25, cy.y + 5.2), "Josiah's Grave",
		"", "EVD-GRAVE", Color("D9CBB2"))
	# grave register — real evidence, on the lychgate post
	_make_interactable("grave_register", "evidence", Vector3(cy.x + 1.2, 1.0, cy.y + 8), "Burial Register Entry",
		"", "EVD-REGISTER" if false else "EVD-GRAVE", Color("D9CBB2"))


func _church_interior(base: Vector2) -> void:
	# walk-in nave: carve via placing walls around an open box shell
	# interior floor
	_make_box("ChurchFloor", Vector3(13, 0.12, 6), Vector3(base.x, 0.08, base.y), mats.stone_foundation, true)
	# interior side walls (nave shell open at door side)
	_make_box("ChurchInnerW", Vector3(13, 5.0, 0.4), Vector3(base.x, 2.5, base.y - 3.3), mats.plaster, true)
	_make_box("ChurchInnerN", Vector3(0.4, 5.0, 6.4), Vector3(base.x - 6.3, 2.5, base.y), mats.plaster, true)
	_make_box("ChurchInnerE", Vector3(0.4, 5.0, 6.4), Vector3(base.x + 6.3, 2.5, base.y), mats.plaster, true)
	# door side: leave opening, two jamb walls
	_make_box("ChurchJambL", Vector3(2.2, 5.0, 0.4), Vector3(base.x - 3.9, 2.5, base.y + 3.3), mats.plaster, true)
	_make_box("ChurchJambR", Vector3(2.2, 5.0, 0.4), Vector3(base.x + 3.9, 2.5, base.y + 3.3), mats.plaster, true)
	_make_box("ChurchLintel", Vector3(2.6, 0.8, 0.4), Vector3(base.x, 4.6, base.y + 3.3), mats.stone_foundation, true)
	# door — swings (unlocked)
	_make_door("church_door", Vector3(base.x, 0, base.y + 3.35), Vector2(2.4, 4.2), "The Church Door", "", "The door is heavy but unbarred.")
	# altar + candles + pews
	_make_box("Altar", Vector3(2.6, 1.1, 1.2), Vector3(base.x, 0.55, base.y - 2.6), mats.stone_foundation, true)
	_make_box("AltarCloth", Vector3(2.8, 0.08, 1.4), Vector3(base.x, 1.14, base.y - 2.6), mats.fabric, false)
	for i in range(2):
		_make_box("AltarCandle%d" % i, Vector3(0.16, 0.5, 0.16), Vector3(base.x - 0.7 + i * 1.4, 1.4, base.y - 2.6), mats.glass_candle, false)
	_interior_light(Vector3(base.x, 3.8, base.y - 1.5), Color("E8A34D"), 1.2, 12.0, "ChurchLight")
	for p in range(4):
		for s in range(2):
			_make_box("Pew%d_%d" % [p, s], Vector3(4.0, 0.1, 0.5), Vector3(base.x, 0.55, base.y + 1.5 + p * 1.2), mats.wood_dark, true)
			_make_box("PewBack%d_%d" % [p, s], Vector3(4.0, 0.5, 0.08), Vector3(base.x, 0.85, base.y + 1.75 + p * 1.2), mats.wood_dark, true)
	# the parish register on a lectern — readable
	_make_box("Lectern", Vector3(0.5, 1.1, 0.5), Vector3(base.x + 3.5, 0.55, base.y - 1.5), mats.wood_dark, true)
	_make_interactable("parish_register", "read", Vector3(base.x + 3.5, 1.25, base.y - 1.5), "The Parish Register",
		"St. Cynog's Parish Register — Burials, 1847",
		"[b]Burials — October 1847[/b]\n\n[b]JOSIAH VALE[/b], sin-eater. 'Decline of years.' Certified by Dr. Bellamy, three days before burial. The hand is Bellamy's; the phrase is no doctor's phrase.\n\nTwo entries earlier, a child of the Porth family — 'fever'.\n\n[i]The register is chained to the lectern. The ink of Josiah's entry is fresher than the rest.[/i]")


# ══ INN (The Lantern & Shears) — largest interior ══════════════════
func _build_inn() -> void:
	var base := AREA.inn
	_make_box("InnMain", Vector3(12, 5.5, 9), Vector3(base.x, 2.75, base.y), mats.plaster, true)
	_make_box("InnRoofL", Vector3(12.8, 0.4, 5.4), Vector3(base.x, 6.0, base.y - 2.5), mats.slate_roof, true)
	_make_box("InnRoofR", Vector3(12.8, 0.4, 5.4), Vector3(base.x, 6.0, base.y + 2.5), mats.slate_roof, true)
	_make_box("InnTimber1", Vector3(12.2, 0.4, 0.5), Vector3(base.x, 1.0, base.y - 4.4), mats.wood_dark, true)
	_make_box("InnTimber2", Vector3(12.2, 0.4, 0.5), Vector3(base.x, 3.6, base.y - 4.4), mats.wood_dark, true)
	_make_box("InnTimber3", Vector3(0.5, 4.4, 0.4), Vector3(base.x - 5.9, 2.2, base.y - 4.4), mats.wood_dark, true)
	_make_box("InnTimber4", Vector3(0.5, 4.4, 0.4), Vector3(base.x + 5.9, 2.2, base.y - 4.4), mats.wood_dark, true)
	_make_box("InnChimney", Vector3(1.2, 3.0, 1.2), Vector3(base.x + 4.5, 7.0, base.y - 2.0), mats.brick_hearth, true)
	# hanging sign + lantern glow
	_make_box("InnSignPost", Vector3(0.14, 2.6, 0.14), Vector3(base.x + 5.2, 4.6, base.y + 4.6), mats.wood_dark, true)
	_make_box("InnSign", Vector3(1.3, 0.9, 0.1), Vector3(base.x + 5.2, 3.4, base.y + 4.6), mats.wood_plank, false)
	_make_interactable("inn_sign", "read", Vector3(base.x + 5.2, 3.4, base.y + 4.75), "The Inn Sign",
		"The Lantern & Shears — painted lantern, gilt",
		"[b]THE LANTERN & SHEARS[/b]\n\nA weathered painting of a crossed pair of shears beneath a hanging lantern.\n\nBeneath, in white letters: [i]'Lodging. Warm ale. News of the road.'[/i]\n\nThe lantern on the sign has been repainted recently — the only bright thing in the village square side.")
	# interior
	_inn_interior(base)


func _inn_interior(base: Vector2) -> void:
	_make_box("InnFloor", Vector3(11, 0.12, 8), Vector3(base.x, 0.06, base.y), mats.wood_plank, true)
	# shell walls
	_make_box("InnInnerW", Vector3(11, 4.6, 0.35), Vector3(base.x, 2.3, base.y - 4.0), mats.plaster, true)
	_make_box("InnInnerE", Vector3(0.35, 4.6, 8), Vector3(base.x - 5.5, 2.3, base.y), mats.plaster, true)
	_make_box("InnInnerW2", Vector3(0.35, 4.6, 8), Vector3(base.x + 5.5, 2.3, base.y), mats.plaster, true)
	# south wall with door gap
	_make_box("InnJamL", Vector3(3.2, 4.6, 0.35), Vector3(base.x - 4.0, 2.3, base.y + 4.0), mats.plaster, true)
	_make_box("InnJamR", Vector3(3.2, 4.6, 0.35), Vector3(base.x + 4.0, 2.3, base.y + 4.0), mats.plaster, true)
	_make_box("InnLintel", Vector3(2.8, 1.0, 0.35), Vector3(base.x, 4.1, base.y + 4.0), mats.wood_dark, true)
	_make_door("inn_door", Vector3(base.x, 0, base.y + 4.05), Vector2(2.4, 4.0), "The Inn Door", "", "The latch lifts easily.")
	# hearth (fireplace with fire glow)
	_make_box("InnHearth", Vector3(2.4, 1.6, 0.8), Vector3(base.x - 3.5, 0.8, base.y - 3.8), mats.brick_hearth, true)
	_interior_light(Vector3(base.x - 3.5, 1.6, base.y - 3.5), Color("E86A2D"), 1.8, 10.0, "HearthFire")
	# long tables + stools
	for t in range(2):
		_make_box("InnTable%d" % t, Vector3(3.2, 0.14, 1.2), Vector3(base.x - 1.5 + t * 0.1, 0.95, base.y + t * 3.0 - 1.0), mats.wood_plank, true)
		_make_box("InnTableLegs%d" % t, Vector3(0.16, 0.95, 0.16), Vector3(base.x - 2.6, 0.47, base.y + t * 3.0 - 1.0), mats.wood_dark, true)
		_make_box("InnTableLegs2%d" % t, Vector3(0.16, 0.95, 0.16), Vector3(base.x - 0.4, 0.47, base.y + t * 3.0 - 1.0), mats.wood_dark, true)
	for s in range(6):
		_make_box("Stool%d" % s, Vector3(0.4, 0.5, 0.4), Vector3(base.x - 4.6 + (s % 3) * 0.9, 0.25, base.y + 0.5 + (s / 3) * 2.6), mats.wood_dark, true)
	# bar counter + shelf with bottles
	_make_box("BarCounter", Vector3(4.0, 1.1, 0.8), Vector3(base.x + 2.8, 0.55, base.y + 0.5), mats.wood_plank, true)
	for b in range(4):
		_make_box("Bottle%d" % b, Vector3(0.14, 0.4, 0.14), Vector3(base.x + 2.2 + b * 0.4, 1.85, base.y - 3.6), mats.glass_cold, false)
	_make_box("BarShelf", Vector3(2.0, 0.08, 0.4), Vector3(base.x + 2.8, 1.6, base.y - 3.6), mats.wood_dark, true)
	# candle on a table — light interactable
	_make_interactable("inn_candle", "light", Vector3(base.x - 1.5, 1.1, base.y - 1.0), "Table Candle", "", null, true)
	# a drawer in the bar with hidden evidence (EVD-TORN-PAGE real id)
	_make_drawer("inn_drawer", Vector3(base.x + 2.8, 0.8, base.y - 0.1), "The Landlord's Drawer")
	_make_interactable("inn_drawer_ev", "evidence", Vector3(base.x + 2.8, 0.35, base.y + 0.0), "Torn Ledger Page", "", "EVD-TORN-PAGE", Color("D9CBB2"))


# ══ GENERAL STORE ═════════════════════════════════════════════════
func _build_store() -> void:
	var base := AREA.store
	_make_box("StoreMain", Vector3(8, 4.6, 7), Vector3(base.x, 2.3, base.y), mats.plaster, true)
	_make_box("StoreRoofA", Vector3(8.6, 0.35, 4.4), Vector3(base.x, 4.9, base.y - 1.9), mats.slate_roof, true)
	_make_box("StoreRoofB", Vector3(8.6, 0.35, 4.4), Vector3(base.x, 4.9, base.y + 1.9), mats.slate_roof, true)
	# distinctive: flat-front with window display and painted fascia
	_make_box("StoreFascia", Vector3(8.2, 0.8, 0.15), Vector3(base.x, 3.7, base.y + 3.5), mats.wood_dark, false)
	_make_interactable("store_sign", "read", Vector3(base.x, 3.7, base.y + 3.65), "The Shop Fascia",
		"PORTH & SON — GOODS", "[b]PORTH & SON[/b]\n[color=#E8A34D]General Dealers[/color]\n\nPainted in oil on the fascia board. The '& SON' is newer than the rest — the gold has not yet dulled.\n\n[i]Below, in small chalk: 'No credit beyond Michaelmas.'[/i]")
	_make_box("StoreWindow", Vector3(1.8, 1.4, 0.1), Vector3(base.x - 1.6, 2.2, base.y + 3.55), mats.glass_candle, false)
	_store_interior(base)


func _store_interior(base: Vector2) -> void:
	_make_box("StoreFloor", Vector3(7, 0.12, 6), Vector3(base.x, 0.06, base.y), mats.wood_plank, true)
	_make_box("StoreInW", Vector3(7, 3.8, 0.3), Vector3(base.x, 1.9, base.y - 3.3), mats.plaster, true)
	_make_box("StoreInE", Vector3(0.3, 3.8, 6.6), Vector3(base.x - 3.7, 1.9, base.y), mats.plaster, true)
	_make_box("StoreInW2", Vector3(0.3, 3.8, 6.6), Vector3(base.x + 3.7, 1.9, base.y), mats.plaster, true)
	_make_box("StoreJamL", Vector3(1.4, 3.8, 0.3), Vector3(base.x - 2.8, 1.9, base.y + 3.3), mats.plaster, true)
	_make_box("StoreJamR", Vector3(1.4, 3.8, 0.3), Vector3(base.x + 2.8, 1.9, base.y + 3.3), mats.plaster, true)
	_make_door("store_door", Vector3(base.x, 0, base.y + 3.35), Vector2(1.8, 3.4), "The Shop Door", "", "")
	# counter + shelves + goods
	_make_box("StoreCounter", Vector3(3.4, 1.0, 0.7), Vector3(base.x - 0.6, 0.5, base.y + 1.6), mats.wood_plank, true)
	_make_box("StoreShelf", Vector3(3.2, 0.1, 0.5), Vector3(base.x - 0.6, 2.2, base.y - 2.9), mats.wood_dark, true)
	for g in range(5):
		_make_box("StoreGood%d" % g, Vector3(0.22, 0.3, 0.22), Vector3(base.x - 1.8 + g * 0.6, 2.42, base.y - 2.9), mats.clay_pot, false)
	_make_box("StoreSack", Vector3(0.8, 0.9, 0.8), Vector3(base.x + 2.6, 0.45, base.y - 1.5), mats.fabric, true)
	_make_interactable("store_scales", "examine", Vector3(base.x - 0.6, 1.15, base.y + 1.6), "The Counter Scales",
		"Brass scales, honest weights. The weights are stamped with the Porth mark — the family that lost a child to fever this autumn.", null)
	_interior_light(Vector3(base.x, 3.2, base.y), Color("E8A34D"), 0.9, 8.0, "StoreLight")


# ══ DOCTOR'S HOUSE (Dr. Bellamy) ═════════════════════════════════
func _build_doctor() -> void:
	var base := AREA.doctor
	_make_box("DocMain", Vector3(9, 5.0, 7), Vector3(base.x, 2.5, base.y), mats.brick_hearth if mats.brick_hearth else mats.stone_wall, true)
	_make_box("DocRoofA", Vector3(9.6, 0.4, 4.6), Vector3(base.x, 5.2, base.y - 1.8), mats.slate_roof, true)
	_make_box("DocRoofB", Vector3(9.6, 0.4, 4.6), Vector3(base.x, 5.2, base.y + 1.8), mats.slate_roof, true)
	_make_box("DocPorch", Vector3(3.0, 0.3, 1.6), Vector3(base.x, 3.9, base.y + 4.0), mats.slate_roof, false)
	_make_box("DocPillarL", Vector3(0.2, 2.8, 0.2), Vector3(base.x - 1.2, 1.4, base.y + 4.0), mats.wood_dark, true)
	_make_box("DocPillarR", Vector3(0.2, 2.8, 0.2), Vector3(base.x + 1.2, 1.4, base.y + 4.0), mats.wood_dark, true)
	# brass plate — readable
	_make_interactable("doc_plate", "read", Vector3(base.x, 2.6, base.y + 3.6), "The Brass Plate",
		"DR BELLAMY — SURGEON", "A small brass plate, screwed to the door frame and polished to be read from the lane.\n\n[i]'DR. BELLAMY, Surgeon & Physician. Hours at call: from seven of the clock until dusk.'[/i]\n\nThe polish is fresh; the screws are not — the plate has been taken down and put back many times.")
	_doctor_interior(base)


func _doctor_interior(base: Vector2) -> void:
	_make_box("DocFloor", Vector3(8, 0.12, 6), Vector3(base.x, 0.06, base.y), mats.wood_plank, true)
	_make_box("DocInW", Vector3(8, 4.2, 0.3), Vector3(base.x, 2.1, base.y - 3.3), mats.plaster, true)
	_make_box("DocInE", Vector3(0.3, 4.2, 6.6), Vector3(base.x - 4.2, 2.1, base.y), mats.plaster, true)
	_make_box("DocInW2", Vector3(0.3, 4.2, 6.6), Vector3(base.x + 4.2, 2.1, base.y), mats.plaster, true)
	_make_box("DocJamL", Vector3(2.0, 4.2, 0.3), Vector3(base.x - 3.0, 2.1, base.y + 3.3), mats.plaster, true)
	_make_box("DocJamR", Vector3(2.0, 4.2, 0.3), Vector3(base.x + 3.0, 2.1, base.y + 3.3), mats.plaster, true)
	_make_door("doc_door", Vector3(base.x, 0, base.y + 3.35), Vector2(2.0, 3.6), "The Doctor's Door", "", "")
	# examination table + instruments cabinet + bookshelf
	_make_box("DocTable", Vector3(2.2, 0.8, 1.0), Vector3(base.x - 2.0, 0.4, base.y - 1.5), mats.wood_plank, true)
	_make_box("DocCabinet", Vector3(1.6, 1.8, 0.5), Vector3(base.x + 3.0, 0.9, base.y - 3.0), mats.wood_dark, true)
	_make_box("DocShelf", Vector3(2.0, 0.1, 0.4), Vector3(base.x + 3.0, 2.4, base.y - 3.0), mats.wood_dark, true)
	for b in range(5):
		_make_box("DocBook%d" % b, Vector3(0.16, 0.26, 0.3), Vector3(base.x + 2.4 + b * 0.3, 2.58, base.y - 3.0), mats.fabric, false)
	# the medicine drawer — LOCKED by story flag (Y Porth key flavor)
	_make_drawer("doc_drawer", Vector3(base.x + 3.0, 1.2, base.y - 2.6), "The Medicine Cabinet")
	_make_interactable("doc_ledger", "read", Vector3(base.x + 1.0, 1.2, base.y - 3.0), "Bellamy's Day-Book",
		"Dr. Bellamy's Day-Book", "[b]Case-notes, October 1847[/b]\n\n[i>'T. Coles — the shoulder mends. Brought him laudanum; he craved more than I wrote.'[/i]\n\n[i>'Mrs. Porth — grief, nothing more. Grief wants no physic.'[/i]\n\n[i>'J. Vale — decline of years. Certified.'[/i]\n\n[i]The entry for Josiah Vale is in a hand that is NOT the same as the two above it.[/i]")
	_interior_light(Vector3(base.x, 3.4, base.y), Color("E8A34D"), 0.8, 8.0, "DocLight")


# ══ EDMUND'S COTTAGE (the sin-eater's) ════════════════════════════
func _build_edmund_cottage() -> void:
	var base := AREA.edmund_cottage
	# smallest, humblest: stone with thatch (the sin-eater lives apart)
	_make_box("EdmMain", Vector3(6, 3.6, 5), Vector3(base.x, 1.8, base.y), mats.stone_wall, true)
	_make_box("EdmRoofA", Vector3(6.8, 0.45, 3.4), Vector3(base.x, 3.9, base.y - 1.4), mats.thatch, true)
	_make_box("EdmRoofB", Vector3(6.8, 0.45, 3.4), Vector3(base.x, 3.9, base.y + 1.4), mats.thatch, true)
	_make_box("EdmChimney", Vector3(0.7, 1.6, 0.7), Vector3(base.x + 1.8, 4.5, base.y - 1.2), mats.brick_hearth, true)
	# the sin-dish at the boundary stone near the cottage (real Day-1 evidence)
	_make_box("BoundaryStone", Vector3(0.9, 1.3, 0.5), Vector3(base.x + 7, 0.65, base.y + 3), mats.stone_foundation, true)
	_make_interactable("sin_dish", "evidence", Vector3(base.x + 7, 0.28, base.y + 4.4), "The Untouched Sin-Dish",
		"", "EVD-DISH", Color("E8A34D"))
	_make_interactable("boundary_stone", "examine", Vector3(base.x + 7, 1.4, base.y + 3), "The Boundary Stone",
		"The parish marker. Bread and salt were left here — and stand untouched. A sin-eater's fee refused, for the first time in a lifetime.", null)
	_edmund_interior(base)


func _edmund_interior(base: Vector2) -> void:
	_make_box("EdmFloor", Vector3(5, 0.12, 4), Vector3(base.x, 0.06, base.y), mats.mud_path if mats.mud_path else mats.wood_plank, true)
	_make_box("EdmInW", Vector3(5, 3.0, 0.3), Vector3(base.x, 1.5, base.y - 2.3), mats.plaster, true)
	_make_box("EdmInE", Vector3(0.3, 3.0, 4.6), Vector3(base.x - 2.3, 1.5, base.y), mats.plaster, true)
	_make_box("EdmInW2", Vector3(0.3, 3.0, 4.6), Vector3(base.x + 2.3, 1.5, base.y), mats.plaster, true)
	_make_box("EdmJamL", Vector3(1.1, 3.0, 0.3), Vector3(base.x - 1.45, 1.5, base.y + 2.3), mats.plaster, true)
	_make_box("EdmJamR", Vector3(1.1, 3.0, 0.3), Vector3(base.x + 1.45, 1.5, base.y + 2.3), mats.plaster, true)
	_make_door("edmund_door", Vector3(base.x, 0, base.y + 2.35), Vector2(1.6, 2.8), "The Cottage Door", "", "The door of your father's house. The latch is worn smooth by his hand.")
	# father's chair + the LEDGER (EVD-LEDGER, real id) + candle
	_make_box("EdmChair", Vector3(0.6, 0.5, 0.6), Vector3(base.x - 1.2, 0.25, base.y - 1.3), mats.wood_dark, true)
	_make_box("EdmChairBack", Vector3(0.6, 0.6, 0.08), Vector3(base.x - 1.2, 0.8, base.y - 1.55), mats.wood_dark, true)
	_make_box("EdmTable", Vector3(1.2, 0.1, 0.8), Vector3(base.x + 0.8, 0.7, base.y - 1.5), mats.wood_plank, true)
	_make_box("EdmTableLeg", Vector3(0.12, 0.7, 0.12), Vector3(base.x + 0.8, 0.35, base.y - 1.5), mats.wood_dark, true)
	_make_interactable("father_ledger", "evidence", Vector3(base.x + 0.8, 0.85, base.y - 1.5), "The Sin-Eater's Ledger",
		"", "EVD-LEDGER", Color("D9CBB2"))
	_make_interactable("edm_candle", "light", Vector3(base.x - 1.2, 0.75, base.y - 1.3), "The Hearth Candle", "", null, true)
	_interior_light(Vector3(base.x, 2.2, base.y - 0.5), Color("E8A34D"), 0.9, 7.0, "EdmLight")
	# a letter drawer — father's things
	_make_drawer("edm_drawer", Vector3(base.x + 1.8, 0.5, base.y - 2.0), "The Writing Drawer")
	_make_interactable("father_letter", "read", Vector3(base.x + 1.8, 0.75, base.y - 1.9), "A Bundle of Letters",
		"Letters in Josiah's hand", "[b]Josiah Vale's letters[/b]\n\nBundles tied with twine — receipts of the rite, mostly. Bread and salt received; a shilling left under the plate.\n\nOne letter is different: sealed, addressed to [b]E. Vale, carver, Lambeth[/b], and never sent. It sits beneath the rest, as though hidden by habit rather than intent.")


# ══ DWELLING HOUSES (3 distinct) ══════════════════════════════════
func _build_houses() -> void:
	# stone A: two-storey feel, slate
	var a := AREA.house_stone_a
	_make_box("HouseAMain", Vector3(7, 5.8, 6), Vector3(a.x, 2.9, a.y), mats.stone_wall, true)
	_make_box("HouseARoofA", Vector3(7.6, 0.4, 4.0), Vector3(a.x, 6.0, a.y - 1.7), mats.slate_roof, true)
	_make_box("HouseARoofB", Vector3(7.6, 0.4, 4.0), Vector3(a.x, 6.0, a.y + 1.7), mats.slate_roof, true)
	_make_box("HouseADoor", Vector3(1.4, 2.6, 0.2), Vector3(a.x, 1.3, a.y + 3.05), mats.wood_dark, false)
	_make_door("housea_door", Vector3(a.x, 0, a.y + 3.1), Vector2(1.4, 2.6), "House Door", "", "")
	_house_interior(a, "A")
	# stone B: long low crofter's, whitewashed
	var b := AREA.house_stone_b
	_make_box("HouseBMain", Vector3(9, 3.4, 5), Vector3(b.x, 1.7, b.y), mats.plaster, true)
	_make_box("HouseBRoofA", Vector3(9.6, 0.45, 3.6), Vector3(b.x, 3.6, b.y - 1.5), mats.thatch, true)
	_make_box("HouseBRoofB", Vector3(9.6, 0.45, 3.6), Vector3(b.x, 3.6, b.y + 1.5), mats.thatch, true)
	_make_door("houseb_door", Vector3(b.x, 0, b.y + 2.55), Vector2(1.4, 2.6), "House Door", "", "")
	_house_interior(b, "B")
	# wood: timber-framed barn-house
	var c := AREA.house_wood
	_make_box("HouseCMain", Vector3(6, 4.0, 5), Vector3(c.x, 2.0, c.y), mats.wood_plank, true)
	_make_box("HouseCTimberV", Vector3(0.4, 4.0, 0.4), Vector3(c.x - 2.8, 2.0, c.y + 2.4), mats.wood_dark, true)
	_make_box("HouseCTimberH", Vector3(6.2, 0.4, 0.4), Vector3(c.x, 3.2, c.y + 2.4), mats.wood_dark, true)
	_make_box("HouseCRoofA", Vector3(6.6, 0.4, 3.6), Vector3(c.x, 4.2, c.y - 1.5), mats.slate_roof, true)
	_make_box("HouseCRoofB", Vector3(6.6, 0.4, 3.6), Vector3(c.x, 4.2, c.y + 1.5), mats.slate_roof, true)
	_make_door("housec_door", Vector3(c.x, 0, c.y + 2.55), Vector2(1.4, 2.6), "House Door", "", "")
	_house_interior(c, "C")


func _house_interior(base: Vector2, tag: String) -> void:
	_make_box("House%sFloor" % tag, Vector3(4.5, 0.12, 3.6), Vector3(base.x, 0.06, base.y), mats.wood_plank, true)
	_make_box("House%sBack" % tag, Vector3(4.5, 3.0, 0.3), Vector3(base.x, 1.5, base.y - 1.8), mats.plaster, true)
	_make_box("House%sL" % tag, Vector3(0.3, 3.0, 3.8), Vector3(base.x - 2.1, 1.5, base.y), mats.plaster, true)
	_make_box("House%sR" % tag, Vector3(0.3, 3.0, 3.8), Vector3(base.x + 2.1, 1.5, base.y), mats.plaster, true)
	# furniture: bed, table, hearth
	_make_box("House%sBed" % tag, Vector3(1.6, 0.4, 2.0), Vector3(base.x - 1.2, 0.2, base.y - 0.9), mats.fabric, true)
	_make_box("House%sTable" % tag, Vector3(1.0, 0.08, 0.7), Vector3(base.x + 1.0, 0.6, base.y + 0.3), mats.wood_plank, true)
	_make_box("House%sHearth" % tag, Vector3(1.0, 1.2, 0.5), Vector3(base.x + 1.4, 0.6, base.y - 1.6), mats.brick_hearth, true)
	_interior_light(Vector3(base.x, 2.0, base.y), Color("E86A2D"), 0.7, 6.0, "House%sLight" % tag)
	# examine flavor per house
	var flavors := {
		"A": "The Reeces' house. Neat, poor, honest. A sampler on the wall: 'BE STILL'.",
		"B": "The Prossers'. Smells of wool and onion. A child's shoes by the bed, drying.",
		"C": "The Tanners' timber house. Tar and hide. A dog would have lived here, once.",
	}
	_make_interactable("house%s_note" % tag.to_lower(), "examine", Vector3(base.x, 1.2, base.y - 1.0), "The Room", flavors.get(tag, ""), null)


# ══ forest ring + village exits ═══════════════════════════════════
func _build_forest_and_walls() -> void:
	# forest ring: instanced trunks + canopies (cheap: 2 meshes per tree)
	var count := 0
	for i in range(56):
		var ang := TAU * float(i) / 56.0
		var r := 46.0 + rng.randf_range(0.0, 6.0)
		var px := cos(ang) * r
		var pz := sin(ang) * r
		if absf(px) > 55.0 or absf(pz) > 55.0:
			continue
		var hgt := 3.6 + rng.randf_range(0.0, 2.0)
		_make_box("ForestTrunk%d" % i, Vector3(0.4, hgt, 0.4), Vector3(px, hgt / 2.0, pz), mats.tree_bark, true)
		var cone := MeshInstance3D.new()
		cone.name = "ForestTop%d" % i
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1
		cm.bottom_radius = 1.7 + rng.randf_range(0.0, 0.6)
		cm.height = 3.0 + rng.randf_range(0.0, 1.4)
		cone.mesh = cm
		cone.material_override = mats.tree_canopy
		cone.position = Vector3(px, hgt + cm.height / 2.0 - 0.4, pz)
		add_child(cone)
		count += 1
	# ── exits: moor gate (south) + mine road arch (east) ──
	var mg := AREA.moor_gate
	_make_box("MoorPostL", Vector3(0.5, 3.2, 0.5), Vector3(mg.x - 2.2, 1.6, mg.y), mats.stone_foundation, true)
	_make_box("MoorPostR", Vector3(0.5, 3.2, 0.5), Vector3(mg.x + 2.2, 1.6, mg.y), mats.stone_foundation, true)
	_make_box("MoorLintel", Vector3(5.0, 0.5, 0.6), Vector3(mg.x, 3.4, mg.y), mats.wood_dark, false)
	_make_interactable("moor_sign", "read", Vector3(mg.x, 2.2, mg.y - 0.4), "The Moor Gate",
		"The Moor Gate — south", "[b]THE MOOR ROAD[/b]\n\nSouth over the fell toward the crossing place. On a day of fog such as this, the road keeps itself.\n\n[i]Carved beneath, older than the letters: a shepherd's cross, worn nearly smooth.[/i]")
	var mr := AREA.mine_road
	_make_box("MineArchL", Vector3(0.6, 3.6, 0.6), Vector3(mr.x - 2.0, 1.8, mr.y), mats.stone_wall, true)
	_make_box("MineArchR", Vector3(0.6, 3.6, 0.6), Vector3(mr.x + 2.0, 1.8, mr.y), mats.stone_wall, true)
	_make_box("MineBeam", Vector3(4.6, 0.6, 0.6), Vector3(mr.x, 3.8, mr.y), mats.wood_dark, false)
	_make_interactable("mine_sign", "read", Vector3(mr.x, 2.4, mr.y - 0.5), "The Mine Road",
		"The Mine Road — east", "[b]TO Y PORTH[/b]\n\nThe mine road. Eight years closed — since the year of the flood, 1839.\n\nThe boards are weathered to grey; the nail-heads have rusted to tears of iron.")


# ══════════ helpers ══════════════════════════════════════════════
func _make_box(name_: String, size: Vector3, pos: Vector3, material: Material, collide: bool, invisible: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	if invisible:
		mi.visible = false
	elif material:
		mi.material_override = material
	mi.position = pos
	add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.name = name_ + "Body"
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		mi.add_child(body)
	return mi


func _interior_light(pos: Vector3, color: Color, energy: float, range_m: float, name_: String) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = name_
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false   # Compatibility renderer: shadows only on the sun
	add_child(l)
	return l


# Unified interactable factory — ONE system for everything.
func _make_interactable(id: String, kind: String, pos: Vector3, display: String, text_body: String, evidence_id: Variant = "", mesh_color: Variant = null, with_lamp: bool = false) -> Area3D:
	var area := Area3D.new()
	area.name = id
	area.position = pos
	area.set_script(load("res://scripts/world/unified_interactable.gd"))
	area.add_child(_item_visual(kind, mesh_color))
	if with_lamp:
		var lamp := OmniLight3D.new()
		lamp.name = "Lamp"
		lamp.light_color = Color("E8A34D")
		lamp.light_energy = 1.4
		lamp.omni_range = 6.0
		lamp.shadow_enabled = false
		area.add_child(lamp)
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.4
	col.shape = sph
	area.add_child(col)
	# script properties AFTER set_script
	area.set("interact_kind", kind)
	area.set("display_name", display)
	area.set("text_body", text_body)
	area.set("evidence_id", evidence_id)
	add_child(area)
	return area


func _item_visual(kind: String, mesh_color: Variant) -> Node3D:
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	var m: Mesh
	match kind:
		"evidence":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.3
			cyl.bottom_radius = 0.24
			cyl.height = 0.1
			m = cyl
			visual.position = Vector3(0, 0.06, 0)
		"light":
			var sph := SphereMesh.new()
			sph.radius = 0.12
			sph.height = 0.24
			m = sph
			visual.position = Vector3(0, 0.1, 0)
		_:
			var box := BoxMesh.new()
			box.size = Vector3(0.3, 0.22, 0.05)
			m = box
			visual.position = Vector3(0, 0.05, 0)
	visual.mesh = m
	var mat := StandardMaterial3D.new()
	var c: Color = (mesh_color as Color) if (mesh_color is Color) else Color("D9CBB2")
	mat.albedo_color = c
	if kind == "evidence":
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 0.5
	visual.material_override = mat
	return visual


# Door factory: pivot (Hinge) + panel + door-collision that disables when open.
func _make_door(id: String, pos: Vector3, size: Vector2, display: String, locked_by: String, locked_msg: String) -> Area3D:
	var area := Area3D.new()
	area.name = id
	area.position = pos
	area.set_script(load("res://scripts/world/unified_interactable.gd"))
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(-size.x / 2.0, 0, 0)  # pivot at the jamb
	area.add_child(hinge)
	var panel := MeshInstance3D.new()
	panel.name = "Panel"
	var pm := BoxMesh.new()
	pm.size = Vector3(size.x, size.y, 0.12)
	panel.mesh = pm
	panel.material_override = mats.wood_dark
	panel.position = Vector3(size.x / 2.0, size.y / 2.0, 0)
	hinge.add_child(panel)
	# collision on the panel — disabled while open (door never blocks when open)
	var body := StaticBody3D.new()
	body.name = "DoorBody"
	var col := CollisionShape3D.new()
	col.name = "DoorCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.3)
	col.shape = shape
	col.position = Vector3(size.x / 2.0, size.y / 2.0, 0)
	body.add_child(col)
	hinge.add_child(body)
	# prompt anchor
	var prompt_anchor := Node3D.new()
	prompt_anchor.name = "PromptAnchor"
	hinge.add_child(prompt_anchor)
	var acol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.8
	acol.shape = sph
	area.add_child(acol)
	area.set("interact_kind", "door")
	area.set("display_name", display)
	area.set("locked_by", locked_by)
	area.set("locked_msg", locked_msg)
	area.set("swings_open", true)
	add_child(area)
	return area


# Drawer factory: box front that slides out.
func _make_drawer(id: String, pos: Vector3, display: String) -> Area3D:
	var area := Area3D.new()
	area.name = id
	area.position = pos
	area.set_script(load("res://scripts/world/unified_interactable.gd"))
	var front := MeshInstance3D.new()
	front.name = "Hinge"
	var fm := BoxMesh.new()
	fm.size = Vector3(0.9, 0.5, 0.08)
	front.mesh = fm
	front.material_override = mats.wood_plank
	area.add_child(front)
	# drawer pull
	var pull := MeshInstance3D.new()
	pull.name = "Visual"
	var pm := BoxMesh.new()
	pm.size = Vector3(0.3, 0.06, 0.1)
	pull.mesh = pm
	pull.material_override = mats.iron
	pull.position = Vector3(0, 0, 0.06)
	front.add_child(pull)
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.2
	col.shape = sph
	area.add_child(col)
	area.set("interact_kind", "drawer")
	area.set("display_name", display)
	add_child(area)
	return area


func _wire_all() -> void:
	# called after building: attach built areas to the scene tree
	for n in get_children():
		if n is Area3D and not n.is_in_group("interactables"):
			pass  # unified script self-registers in _ready()
