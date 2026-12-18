@tool
class_name HighwaySegment
extends Node3D
## Modular 3-lane elevated highway segment with 5 switchable visual biomes:
## 0: Ruined City, 1: Desert Canyon, 2: Arctic Blizzard,
## 3: Toxic Wasteland, 4: Volcanic Hellscape.
##
## Uses shared cached StandardMaterial3D resources & static meshes across all
## recycled segments for mobile thermal efficiency (no per-segment material churn,
## no shadows, no uv1_triplanar).

const BIOME_COUNT := 5

@export var show_lane_zone_tints: bool = false:
	set(value):
		show_lane_zone_tints = value
		if is_inside_tree():
			_rebuild_geometry()

@export var show_city_silhouettes: bool = true:
	set(value):
		show_city_silhouettes = value
		if is_inside_tree():
			_rebuild_geometry()

var current_biome_id: int = 0

var _geometry_root: Node3D
var _biome_props_root: Node3D
var _built_biome_props_id: int = -1
var _building_slots: Array[Dictionary] = []
var _flank_strips: Array[MeshInstance3D] = []
var _road_deck: MeshInstance3D
var _curb_meshes: Array[MeshInstance3D] = []
var _rail_meshes: Array[MeshInstance3D] = []
var _line_meshes: Array[MeshInstance3D] = []
var _support_meshes: Array[MeshInstance3D] = []

# Shared cached materials across all recycled segments (keeps draw state minimal).
static var _mat_asphalt: StandardMaterial3D
static var _mat_line_white: StandardMaterial3D
static var _mat_guardrail: StandardMaterial3D
static var _mat_concrete_dark: StandardMaterial3D
static var _mat_lane_left: StandardMaterial3D
static var _mat_lane_center: StandardMaterial3D
static var _mat_lane_right: StandardMaterial3D
static var _mat_roof_dark: StandardMaterial3D
static var _mat_beacon_red: StandardMaterial3D
static var _mat_beacon_cyan: StandardMaterial3D
static var _mat_beacon_toxic: StandardMaterial3D
static var _mat_beacon_ember: StandardMaterial3D
static var _building_mats: Array[StandardMaterial3D] = []
static var _desert_mats: Array[StandardMaterial3D] = []
static var _arctic_mats: Array[StandardMaterial3D] = []
static var _toxic_mats: Array[StandardMaterial3D] = []
static var _volcanic_mats: Array[StandardMaterial3D] = []

static var _biome_road_mats: Array[StandardMaterial3D] = []
static var _biome_curb_mats: Array[StandardMaterial3D] = []
static var _biome_rail_mats: Array[StandardMaterial3D] = []
static var _biome_line_mats: Array[StandardMaterial3D] = []
static var _biome_flank_mats: Array[StandardMaterial3D] = []

static var _unit_box: BoxMesh
static var _unit_cylinder: CylinderMesh


func _ready() -> void:
	_ensure_shared_materials()
	_rebuild_geometry()


func set_biome(biome_id: int) -> void:
	var target_biome := clampi(biome_id, 0, BIOME_COUNT - 1)
	var changed := (target_biome != current_biome_id)
	current_biome_id = target_biome
	if not is_inside_tree() or _geometry_root == null:
		return
	_ensure_shared_materials()
	_apply_biome_materials()
	if changed:
		randomize_details()


static func _ensure_shared_materials() -> void:
	if _mat_asphalt != null:
		return

	var asphalt_tex := load("res://assets/textures/road_asphalt.png") as Texture2D

	_mat_asphalt = _make_road_mat(Color(0.84, 0.82, 0.80), Color(0.28, 0.28, 0.30), 0.96, 0.0, asphalt_tex)
	var mat_road_desert := _make_road_mat(Color(0.92, 0.72, 0.48), Color(0.58, 0.42, 0.26), 0.94, 0.0, asphalt_tex)
	var mat_road_arctic := _make_road_mat(Color(0.76, 0.88, 0.98), Color(0.56, 0.72, 0.88), 0.48, 0.08, asphalt_tex)
	var mat_road_toxic := _make_road_mat(Color(0.32, 0.38, 0.28), Color(0.18, 0.24, 0.16), 0.68, 0.10, asphalt_tex)
	var mat_road_volcanic := _make_road_mat(Color(0.24, 0.20, 0.20), Color(0.14, 0.11, 0.12), 0.88, 0.12, asphalt_tex)
	_biome_road_mats = [_mat_asphalt, mat_road_desert, mat_road_arctic, mat_road_toxic, mat_road_volcanic]

	# Faded, weathered paint and rusted, oxidized guardrails (Biome 0) + biome variants
	_mat_line_white = _make_mat(Color(0.68, 0.67, 0.62), 0.92)
	var mat_line_desert := _make_mat(Color(0.90, 0.82, 0.64), 0.90)
	var mat_line_arctic := _make_mat(Color(0.88, 0.95, 1.00), 0.55)
	var mat_line_toxic := _make_emissive_mat(Color(0.45, 0.95, 0.32), 0.70, 0.0, Color(0.25, 0.85, 0.15), 0.45)
	var mat_line_volcanic := _make_emissive_mat(Color(0.98, 0.48, 0.14), 0.75, 0.0, Color(0.95, 0.32, 0.04), 0.45)
	_biome_line_mats = [_mat_line_white, mat_line_desert, mat_line_arctic, mat_line_toxic, mat_line_volcanic]

	_mat_guardrail = _make_mat(Color(0.42, 0.35, 0.30), 0.78, 0.45)
	var mat_rail_desert := _make_mat(Color(0.58, 0.42, 0.26), 0.72, 0.35)
	var mat_rail_arctic := _make_mat(Color(0.62, 0.76, 0.88), 0.45, 0.40)
	var mat_rail_toxic := _make_emissive_mat(Color(0.24, 0.44, 0.20), 0.60, 0.45, Color(0.12, 0.55, 0.10), 0.30)
	var mat_rail_volcanic := _make_emissive_mat(Color(0.26, 0.16, 0.14), 0.65, 0.45, Color(0.75, 0.22, 0.04), 0.30)
	_biome_rail_mats = [_mat_guardrail, mat_rail_desert, mat_rail_arctic, mat_rail_toxic, mat_rail_volcanic]

	_mat_concrete_dark = _make_mat(Color(0.24, 0.24, 0.23), 0.97)
	var mat_curb_desert := _make_mat(Color(0.68, 0.46, 0.30), 0.92)
	var mat_curb_arctic := _make_mat(Color(0.72, 0.85, 0.95), 0.42, 0.05)
	var mat_curb_toxic := _make_mat(Color(0.18, 0.22, 0.17), 0.90)
	var mat_curb_volcanic := _make_mat(Color(0.14, 0.12, 0.13), 0.92)
	_biome_curb_mats = [_mat_concrete_dark, mat_curb_desert, mat_curb_arctic, mat_curb_toxic, mat_curb_volcanic]

	var mat_flank_desert := _make_mat(Color(0.76, 0.54, 0.32), 0.95)
	var mat_flank_arctic := _make_mat(Color(0.82, 0.91, 0.98), 0.65)
	var mat_flank_toxic := StandardMaterial3D.new()
	mat_flank_toxic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_flank_toxic.albedo_color = Color(0.22, 0.92, 0.16, 1.0)
	var mat_flank_volcanic := StandardMaterial3D.new()
	mat_flank_volcanic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_flank_volcanic.albedo_color = Color(1.0, 0.32, 0.05, 1.0)
	_biome_flank_mats = [null, mat_flank_desert, mat_flank_arctic, mat_flank_toxic, mat_flank_volcanic]

	_mat_roof_dark = _make_mat(Color(0.10, 0.11, 0.13), 0.95)

	_mat_beacon_red = StandardMaterial3D.new()
	_mat_beacon_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_beacon_red.albedo_color = Color(1.0, 0.22, 0.25, 1.0)

	_mat_beacon_cyan = StandardMaterial3D.new()
	_mat_beacon_cyan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_beacon_cyan.albedo_color = Color(0.25, 0.88, 1.0, 1.0)

	_mat_beacon_toxic = StandardMaterial3D.new()
	_mat_beacon_toxic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_beacon_toxic.albedo_color = Color(0.30, 1.0, 0.20, 1.0)

	_mat_beacon_ember = StandardMaterial3D.new()
	_mat_beacon_ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_beacon_ember.albedo_color = Color(1.0, 0.38, 0.06, 1.0)

	_mat_lane_left = _make_mat(Color(0.17, 0.23, 0.33), 0.90)
	_mat_lane_center = _make_mat(Color(0.20, 0.20, 0.22), 0.90)
	_mat_lane_right = _make_mat(Color(0.27, 0.16, 0.19), 0.90)

	var facade_paths := [
		"res://assets/textures/buildings/glass_tower.png",
		"res://assets/textures/buildings/office_grid.png",
		"res://assets/textures/buildings/apartments_warm.png",
		"res://assets/textures/buildings/cyber_neon_tower.png",
		"res://assets/textures/buildings/industrial_block.png",
	]
	_building_mats.clear()
	for p in facade_paths:
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.72
		mat.metallic = 0.18
		mat.uv1_triplanar = false
		mat.uv1_scale = Vector3(2.0, 4.0, 1.0)
		var tex := load(p) as Texture2D
		if tex != null:
			mat.albedo_texture = tex
			mat.emission_enabled = true
			mat.emission_texture = tex
			mat.emission_energy_multiplier = 0.55
		else:
			mat.albedo_color = Color(0.16, 0.20, 0.28)
		_building_mats.append(mat)

	# Biome 1: Desert Canyon sandstone/terracotta strata
	_desert_mats = [
		_make_mat(Color(0.78, 0.53, 0.31), 0.94),
		_make_mat(Color(0.66, 0.36, 0.22), 0.92),
		_make_mat(Color(0.84, 0.65, 0.40), 0.95),
	]

	# Biome 2: Arctic Blizzard iceberg & snowbank materials
	_arctic_mats = [
		_make_emissive_mat(Color(0.42, 0.72, 0.92), 0.25, 0.15, Color(0.14, 0.34, 0.55), 0.25),
		_make_mat(Color(0.26, 0.48, 0.72), 0.30, 0.10),
		_make_mat(Color(0.86, 0.93, 0.99), 0.78),
	]

	# Biome 3: Toxic Wasteland industrial silos & rusted metal
	_toxic_mats = [
		_make_mat(Color(0.22, 0.25, 0.22), 0.65, 0.55),
		_make_mat(Color(0.26, 0.32, 0.22), 0.58, 0.40),
		_building_mats[4] if _building_mats.size() > 4 else _make_mat(Color(0.20, 0.22, 0.18), 0.75, 0.35),
	]

	# Biome 4: Volcanic Hellscape obsidian & charred basalt
	_volcanic_mats = [
		_make_mat(Color(0.08, 0.07, 0.10), 0.22, 0.42),
		_make_mat(Color(0.15, 0.12, 0.13), 0.85, 0.15),
		_make_emissive_mat(Color(0.12, 0.09, 0.10), 0.40, 0.30, Color(0.85, 0.24, 0.03), 0.22),
	]

	if _unit_box == null:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE

	if _unit_cylinder == null:
		_unit_cylinder = CylinderMesh.new()
		_unit_cylinder.top_radius = 0.5
		_unit_cylinder.bottom_radius = 0.5
		_unit_cylinder.height = 1.0
		_unit_cylinder.radial_segments = 10
		_unit_cylinder.rings = 1


static func _make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


static func _make_emissive_mat(color: Color, roughness: float, metallic: float, emission: Color, energy: float) -> StandardMaterial3D:
	var mat := _make_mat(color, roughness, metallic)
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	return mat


static func _make_road_mat(tex_tint: Color, fallback_color: Color, roughness: float, metallic: float, asphalt_tex: Texture2D) -> StandardMaterial3D:
	var mat := _make_mat(fallback_color, roughness, metallic)
	if asphalt_tex != null:
		mat.albedo_color = tex_tint
		mat.albedo_texture = asphalt_tex
		mat.uv1_scale = Vector3(3.0, 5.0, 1.0)
	return mat


func _rebuild_geometry() -> void:
	if _geometry_root != null and is_instance_valid(_geometry_root):
		_geometry_root.queue_free()
	_building_slots.clear()
	_flank_strips.clear()
	_curb_meshes.clear()
	_rail_meshes.clear()
	_line_meshes.clear()
	_support_meshes.clear()
	_road_deck = null
	_biome_props_root = null
	_built_biome_props_id = -1

	_geometry_root = Node3D.new()
	_geometry_root.name = "Geometry"
	add_child(_geometry_root)

	_biome_props_root = Node3D.new()
	_biome_props_root.name = "BiomeProps"
	_geometry_root.add_child(_biome_props_root)

	var seg_len := HighwayConfig.SEGMENT_LENGTH
	var road_w := HighwayConfig.TOTAL_ROAD_WIDTH

	# 1. Main elevated road deck (top surface sits at Y = 0.0)
	_road_deck = _add_box(
		"RoadDeck",
		Vector3(road_w, 0.6, seg_len),
		Vector3(0.0, -0.3, 0.0),
		_mat_asphalt
	)

	# 2. Optional subtle lane zone tints
	if show_lane_zone_tints:
		var strip_w := HighwayConfig.LANE_WIDTH - 0.25
		_add_box("LeftLaneTint", Vector3(strip_w, 0.02, seg_len), Vector3(HighwayConfig.LEFT_LANE_X, 0.005, 0.0), _mat_lane_left)
		_add_box("CenterLaneTint", Vector3(strip_w, 0.02, seg_len), Vector3(HighwayConfig.CENTER_LANE_X, 0.005, 0.0), _mat_lane_center)
		_add_box("RightLaneTint", Vector3(strip_w, 0.02, seg_len), Vector3(HighwayConfig.RIGHT_LANE_X, 0.005, 0.0), _mat_lane_right)

	# 3. Dashed lane dividers between Left|Center and Center|Right
	var dash_count := 4
	var dash_step := seg_len / float(dash_count)
	var dash_len := dash_step * 0.52
	for i in range(dash_count):
		var z_pos := -seg_len * 0.5 + dash_step * (float(i) + 0.5)
		_line_meshes.append(_add_box("DashL_%d" % i, Vector3(0.14, 0.025, dash_len), Vector3(HighwayConfig.LEFT_DIVIDER_X, 0.012, z_pos), _mat_line_white))
		_line_meshes.append(_add_box("DashR_%d" % i, Vector3(0.14, 0.025, dash_len), Vector3(HighwayConfig.RIGHT_DIVIDER_X, 0.012, z_pos), _mat_line_white))

	# 4. Solid outer shoulder lines
	var edge_line_x := HighwayConfig.LANE_WIDTH * 1.5
	_line_meshes.append(_add_box("EdgeLineL", Vector3(0.12, 0.025, seg_len), Vector3(-edge_line_x, 0.012, 0.0), _mat_line_white))
	_line_meshes.append(_add_box("EdgeLineR", Vector3(0.12, 0.025, seg_len), Vector3(edge_line_x, 0.012, 0.0), _mat_line_white))

	# 5. Guardrails & posts on both edges
	var rail_x := HighwayConfig.GUARDRAIL_HALF_X
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		_curb_meshes.append(_add_box("Curb_%s" % suffix, Vector3(0.32, 0.35, seg_len), Vector3(side * rail_x, 0.175, 0.0), _mat_concrete_dark))
		_rail_meshes.append(_add_box("RailBeam_%s" % suffix, Vector3(0.16, 0.24, seg_len), Vector3(side * rail_x, 0.65, 0.0), _mat_guardrail))
		var post_count := 4
		var post_step := seg_len / float(post_count)
		for p in range(post_count):
			var pz := -seg_len * 0.5 + post_step * (float(p) + 0.5)
			_rail_meshes.append(_add_box("Post_%s_%d" % [suffix, p], Vector3(0.14, 0.78, 0.14), Vector3(side * rail_x, 0.39, pz), _mat_guardrail))

	# 6. Support bridge girder & central pillar beneath the viaduct
	_support_meshes.append(_add_box("UnderGirder", Vector3(road_w * 0.75, 0.8, seg_len), Vector3(0.0, -1.0, 0.0), _mat_concrete_dark))
	_support_meshes.append(_add_box("Pillar", Vector3(1.8, 18.0, 1.8), Vector3(0.0, -10.4, 0.0), _mat_concrete_dark))

	# 7. Highway street light poles along the shoulders
	var pole_tex := load("res://assets/sprites/props/light_pole.png") as Texture2D
	if pole_tex != null:
		for side in [-1.0, 1.0]:
			var pole := Sprite3D.new()
			pole.name = "LightPole_%s" % ("L" if side < 0.0 else "R")
			pole.texture = pole_tex
			pole.pixel_size = 0.017
			pole.offset = Vector2(0, 118)
			pole.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			pole.shaded = false
			pole.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
			pole.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pole.position = Vector3(side * (rail_x + 0.55), 0.0, 0.0)
			_geometry_root.add_child(pole)

	# 8. Road surface decals (drainage grates & lane arrows)
	_build_road_decals()

	# 9. Multi-layer roadside skyline / terrain slots & flank strips
	if show_city_silhouettes:
		_build_city_skyline()

	_apply_biome_materials()
	randomize_details()


func _apply_biome_materials() -> void:
	if _biome_road_mats.is_empty():
		return

	var idx := clampi(current_biome_id, 0, BIOME_COUNT - 1)
	var road_mat := _biome_road_mats[idx]
	var curb_mat := _biome_curb_mats[idx]
	var rail_mat := _biome_rail_mats[idx]
	var line_mat := _biome_line_mats[idx]
	var flank_mat := _biome_flank_mats[idx]

	if _road_deck != null:
		_road_deck.material_override = road_mat
	for m in _curb_meshes:
		m.material_override = curb_mat
	for m in _support_meshes:
		m.material_override = curb_mat
	for m in _rail_meshes:
		m.material_override = rail_mat
	for m in _line_meshes:
		m.material_override = line_mat

	for strip in _flank_strips:
		if flank_mat == null:
			strip.visible = false
		else:
			strip.visible = true
			strip.material_override = flank_mat

	_update_biome_scenery()


func _update_biome_scenery() -> void:
	var is_city := (current_biome_id == 0)
	for slot in _building_slots:
		var root := slot.get("root") as Node3D
		if root != null and is_instance_valid(root):
			root.visible = is_city

	if _biome_props_root == null or not is_instance_valid(_biome_props_root):
		return

	if is_city:
		_clear_biome_props()
		_biome_props_root.visible = false
		_built_biome_props_id = -1
		return

	_biome_props_root.visible = true
	if _built_biome_props_id == current_biome_id:
		return

	_clear_biome_props()
	var seg_len := HighwayConfig.SEGMENT_LENGTH
	var half_road_w := HighwayConfig.TOTAL_ROAD_WIDTH * 0.5
	if current_biome_id == 1 or current_biome_id == 2:
		BiomeSceneryDesertArctic.build_props(_biome_props_root, current_biome_id, seg_len, half_road_w)
	elif current_biome_id == 3 or current_biome_id == 4:
		BiomeSceneryToxicVolcanic.build_props(_biome_props_root, current_biome_id, seg_len, half_road_w)
	_built_biome_props_id = current_biome_id


func _clear_biome_props() -> void:
	if _biome_props_root == null or not is_instance_valid(_biome_props_root):
		return
	for child in _biome_props_root.get_children():
		_biome_props_root.remove_child(child)
		child.queue_free()


func _build_city_skyline() -> void:
	var seg_len := HighwayConfig.SEGMENT_LENGTH

	# Ground-level flank strips (dunes, snowbanks, acid pools, lava rivers; hidden in Biome 0)
	for side in [-1.0, 1.0]:
		var strip := _add_unit_box(_geometry_root, "FlankStrip_%s" % ("L" if side < 0.0 else "R"))
		strip.position = Vector3(side * 22.0, -15.5, 0.0)
		strip.scale = Vector3(26.0, 0.8, seg_len)
		strip.visible = false
		_flank_strips.append(strip)

	# 6 reusable architectural / terrain slots per segment (near-flank + tall far-skyline)
	var configs := [
		{"name": "NearL", "x": -15.5, "z": -3.5, "base_w": 8.0, "base_d": 8.5, "min_h": 18.0, "max_h": 34.0, "y_floor": -16.0},
		{"name": "MidL",  "x": -24.0, "z": 5.0,  "base_w": 9.5, "base_d": 9.5, "min_h": 28.0, "max_h": 48.0, "y_floor": -18.0},
		{"name": "FarL",  "x": -34.0, "z": -4.0, "base_w": 11.0,"base_d": 11.0,"min_h": 38.0, "max_h": 62.0, "y_floor": -20.0},
		{"name": "NearR", "x": 15.5,  "z": 3.5,  "base_w": 8.0, "base_d": 8.5, "min_h": 18.0, "max_h": 34.0, "y_floor": -16.0},
		{"name": "MidR",  "x": 24.0,  "z": -5.0, "base_w": 9.5, "base_d": 9.5, "min_h": 28.0, "max_h": 48.0, "y_floor": -18.0},
		{"name": "FarR",  "x": 34.0,  "z": 4.0,  "base_w": 11.0,"base_d": 11.0,"min_h": 38.0, "max_h": 62.0, "y_floor": -20.0},
	]

	for cfg in configs:
		var root := Node3D.new()
		root.name = "Bldg_%s" % cfg["name"]
		root.position = Vector3(cfg["x"], cfg["y_floor"], cfg["z"])
		_geometry_root.add_child(root)

		var main_body := _add_unit_box(root, "MainBody")
		var upper_crown := _add_unit_box(root, "UpperCrown")
		var roof_cap := _add_unit_box(root, "RoofCap")
		var spire := _add_unit_box(root, "Spire")
		var beacon := _add_unit_box(root, "Beacon")

		roof_cap.material_override = _mat_roof_dark
		spire.material_override = _mat_guardrail
		beacon.material_override = _mat_beacon_red

		_building_slots.append({
			"root": root,
			"main": main_body,
			"crown": upper_crown,
			"roof": roof_cap,
			"spire": spire,
			"beacon": beacon,
			"cfg": cfg,
		})


func _add_unit_box(parent: Node3D, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _unit_box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_road_decals() -> void:
	var grate_tex := load("res://assets/sprites/props/drainage_grate.png") as Texture2D
	if grate_tex != null:
		var grate := Sprite3D.new()
		grate.name = "RoadGrate"
		grate.texture = grate_tex
		grate.pixel_size = 0.009
		grate.axis = Vector3.AXIS_Y
		grate.shaded = false
		grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grate.modulate = Color(0.85, 0.88, 0.92, 0.72)
		grate.position = Vector3(HighwayConfig.RIGHT_LANE_X * 0.8, 0.03, 0.0)
		_geometry_root.add_child(grate)

	var arrow_tex := load("res://assets/sprites/props/lane_arrows.png") as Texture2D
	if arrow_tex != null:
		var arrow := Sprite3D.new()
		arrow.name = "RoadArrow"
		arrow.texture = arrow_tex
		arrow.pixel_size = 0.011
		arrow.axis = Vector3.AXIS_Y
		arrow.shaded = false
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow.modulate = Color(0.75, 0.74, 0.68, 0.24)
		arrow.position = Vector3(HighwayConfig.CENTER_LANE_X, 0.03, -4.0)
		_geometry_root.add_child(arrow)

	var debris_tex := load("res://assets/sprites/props/road_debris.png") as Texture2D
	if debris_tex != null:
		for side in [-1.0, 1.0]:
			var deb := Sprite3D.new()
			deb.name = "RoadDebris_%s" % ("L" if side < 0.0 else "R")
			deb.texture = debris_tex
			deb.pixel_size = 0.0085
			deb.offset = Vector2(0, 70)
			deb.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			deb.shaded = false
			deb.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
			deb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			deb.modulate = Color(0.82, 0.80, 0.76, 0.92)
			deb.position = Vector3(side * (HighwayConfig.GUARDRAIL_HALF_X - 0.65), 0.02, 0.0)
			_geometry_root.add_child(deb)


func randomize_details() -> void:
	if _geometry_root == null:
		return

	var grate := _geometry_root.get_node_or_null("RoadGrate") as Sprite3D
	if grate != null:
		grate.visible = randf() < 0.55
		grate.position.x = randf_range(-4.0, 4.0)
		grate.position.z = randf_range(-6.0, 6.0)

	var arrow := _geometry_root.get_node_or_null("RoadArrow") as Sprite3D
	if arrow != null:
		arrow.visible = randf() < 0.28
		arrow.position.z = randf_range(-5.0, 5.0)

	for s_name in ["RoadDebris_L", "RoadDebris_R"]:
		var deb := _geometry_root.get_node_or_null(s_name) as Sprite3D
		if deb != null:
			deb.visible = randf() < 0.65
			deb.position.z = randf_range(-7.5, 7.5)

	if _building_mats.is_empty() or current_biome_id != 0:
		return

	for slot in _building_slots:
		var root := slot.get("root") as Node3D
		if root == null or not is_instance_valid(root) or not root.visible:
			continue
		_randomize_city_slot(slot)


func _randomize_city_slot(slot: Dictionary) -> void:
	var cfg: Dictionary = slot["cfg"]
	var main: MeshInstance3D = slot["main"]
	var crown: MeshInstance3D = slot["crown"]
	var roof: MeshInstance3D = slot["roof"]
	var spire: MeshInstance3D = slot["spire"]
	var beacon: MeshInstance3D = slot["beacon"]

	main.mesh = _unit_box
	crown.mesh = _unit_box
	roof.mesh = _unit_box
	spire.mesh = _unit_box

	# Pick one of 5 building facade textures (industrial more likely on Near slots)
	var mat_idx := randi() % _building_mats.size()
	if cfg["min_h"] > 25.0 and mat_idx == 4:
		mat_idx = randi() % 4 # Tall far skyscrapers use glass/office/apt/cyber facades
	var mat := _building_mats[mat_idx]

	var bw: float = float(cfg["base_w"]) * randf_range(0.82, 1.18)
	var bd: float = float(cfg["base_d"]) * randf_range(0.82, 1.18)
	var bh: float = randf_range(float(cfg["min_h"]), float(cfg["max_h"]))
	if mat_idx == 4: # Industrial block is wider and shorter
		bh = randf_range(12.0, 20.0)
		bw *= 1.15

	main.material_override = mat
	main.scale = Vector3(bw, bh, bd)
	main.position = Vector3(0.0, bh * 0.5, 0.0)

	var top_y := bh

	# Architectural variety: ~60% get a stepped upper crown tower
	var has_crown := (mat_idx != 4) and (randf() < 0.62)
	crown.visible = has_crown
	if has_crown:
		var cw := bw * randf_range(0.55, 0.74)
		var cd := bd * randf_range(0.55, 0.74)
		var ch := randf_range(4.5, 11.0)
		crown.material_override = mat
		crown.scale = Vector3(cw, ch, cd)
		crown.position = Vector3(0.0, top_y + ch * 0.5, 0.0)
		top_y += ch

	# Rooftop parapet / HVAC cap
	var rw := (crown.scale.x if has_crown else bw) * 0.78
	var rd := (crown.scale.z if has_crown else bd) * 0.78
	roof.visible = true
	roof.material_override = _mat_roof_dark
	roof.scale = Vector3(rw, 1.1, rd)
	roof.position = Vector3(0.0, top_y + 0.55, 0.0)
	top_y += 1.1

	# Rooftop antenna spire & glowing aviation beacon on taller skyscrapers
	var has_spire := (top_y > 28.0) and (randf() < 0.55)
	spire.visible = has_spire
	beacon.visible = has_spire
	if has_spire:
		var sh := randf_range(4.5, 10.5)
		spire.material_override = _mat_guardrail
		spire.scale = Vector3(0.24, sh, 0.24)
		spire.position = Vector3(0.0, top_y + sh * 0.5, 0.0)
		beacon.material_override = _mat_beacon_cyan if mat_idx == 3 else _mat_beacon_red
		beacon.scale = Vector3(0.65, 0.65, 0.65)
		beacon.position = Vector3(0.0, top_y + sh + 0.3, 0.0)


func _randomize_desert_slot(slot: Dictionary) -> void:
	var cfg: Dictionary = slot["cfg"]
	var main: MeshInstance3D = slot["main"]
	var crown: MeshInstance3D = slot["crown"]
	var roof: MeshInstance3D = slot["roof"]
	var spire: MeshInstance3D = slot["spire"]
	var beacon: MeshInstance3D = slot["beacon"]

	main.mesh = _unit_box
	crown.mesh = _unit_box
	roof.mesh = _unit_box
	spire.visible = false
	beacon.visible = false

	var is_near := float(cfg["min_h"]) < 20.0
	var bw: float = float(cfg["base_w"]) * randf_range(1.15, 1.55)
	var bd: float = float(cfg["base_d"]) * randf_range(1.05, 1.40)
	var bh: float = randf_range(8.0, 16.0) if is_near else randf_range(20.0, 40.0)

	var mat_idx := randi() % _desert_mats.size()
	main.material_override = _desert_mats[mat_idx]
	main.scale = Vector3(bw, bh, bd)
	main.position = Vector3(0.0, bh * 0.5, 0.0)

	var top_y := bh
	var has_crown := randf() < 0.72
	crown.visible = has_crown
	if has_crown:
		var cw := bw * randf_range(0.62, 0.80)
		var cd := bd * randf_range(0.62, 0.80)
		var ch := randf_range(3.5, 8.5)
		crown.material_override = _desert_mats[(mat_idx + 1) % _desert_mats.size()]
		crown.scale = Vector3(cw, ch, cd)
		crown.position = Vector3(0.0, top_y + ch * 0.5, 0.0)
		top_y += ch

	# Flat sandstone plateau cap
	var rw := (crown.scale.x if has_crown else bw) * 0.86
	var rd := (crown.scale.z if has_crown else bd) * 0.86
	roof.visible = true
	roof.material_override = _desert_mats[(mat_idx + 2) % _desert_mats.size()]
	roof.scale = Vector3(rw, 1.4, rd)
	roof.position = Vector3(0.0, top_y + 0.7, 0.0)


func _randomize_arctic_slot(slot: Dictionary) -> void:
	var cfg: Dictionary = slot["cfg"]
	var main: MeshInstance3D = slot["main"]
	var crown: MeshInstance3D = slot["crown"]
	var roof: MeshInstance3D = slot["roof"]
	var spire: MeshInstance3D = slot["spire"]
	var beacon: MeshInstance3D = slot["beacon"]

	main.mesh = _unit_box
	crown.mesh = _unit_box
	roof.mesh = _unit_box
	spire.mesh = _unit_box
	beacon.visible = false

	var is_near := float(cfg["min_h"]) < 20.0
	if is_near:
		# Low snowbanks & ice ridges
		var bw: float = float(cfg["base_w"]) * randf_range(1.10, 1.45)
		var bd: float = float(cfg["base_d"]) * randf_range(1.00, 1.30)
		var bh: float = randf_range(7.0, 14.0)
		main.material_override = _arctic_mats[2]
		main.scale = Vector3(bw, bh, bd)
		main.position = Vector3(0.0, bh * 0.5, 0.0)
		crown.visible = randf() < 0.5
		if crown.visible:
			var ch := randf_range(3.0, 6.0)
			crown.material_override = _arctic_mats[0]
			crown.scale = Vector3(bw * 0.55, ch, bd * 0.55)
			crown.position = Vector3(0.0, bh + ch * 0.5, 0.0)
		roof.visible = false
		spire.visible = false
	else:
		# Tall jagged iceberg spires
		var bw: float = float(cfg["base_w"]) * randf_range(0.65, 0.92)
		var bd: float = float(cfg["base_d"]) * randf_range(0.65, 0.92)
		var bh: float = randf_range(26.0, 52.0)
		var mat_idx := randi() % 2
		main.material_override = _arctic_mats[mat_idx]
		main.scale = Vector3(bw, bh, bd)
		main.position = Vector3(0.0, bh * 0.5, 0.0)

		var top_y := bh
		crown.visible = true
		var cw := bw * randf_range(0.48, 0.65)
		var cd := bd * randf_range(0.48, 0.65)
		var ch := randf_range(7.0, 15.0)
		crown.material_override = _arctic_mats[0]
		crown.scale = Vector3(cw, ch, cd)
		crown.position = Vector3(0.0, top_y + ch * 0.5, 0.0)
		top_y += ch

		roof.visible = false
		var has_spire := randf() < 0.75
		spire.visible = has_spire
		if has_spire:
			var sh := randf_range(6.0, 13.0)
			spire.material_override = _arctic_mats[2]
			spire.scale = Vector3(cw * 0.35, sh, cd * 0.35)
			spire.position = Vector3(0.0, top_y + sh * 0.5, 0.0)


func _randomize_toxic_slot(slot: Dictionary) -> void:
	var cfg: Dictionary = slot["cfg"]
	var main: MeshInstance3D = slot["main"]
	var crown: MeshInstance3D = slot["crown"]
	var roof: MeshInstance3D = slot["roof"]
	var spire: MeshInstance3D = slot["spire"]
	var beacon: MeshInstance3D = slot["beacon"]

	var is_near := float(cfg["min_h"]) < 20.0
	if is_near:
		# Cylindrical industrial chemical silos
		main.mesh = _unit_cylinder
		crown.mesh = _unit_cylinder
		roof.mesh = _unit_cylinder
		spire.mesh = _unit_cylinder

		var bw: float = float(cfg["base_w"]) * randf_range(0.75, 1.05)
		var bh: float = randf_range(13.0, 23.0)
		main.material_override = _toxic_mats[randi() % 2]
		main.scale = Vector3(bw, bh, bw)
		main.position = Vector3(0.0, bh * 0.5, 0.0)

		var top_y := bh
		crown.visible = randf() < 0.65
		if crown.visible:
			var cw := bw * 0.68
			var ch := randf_range(3.0, 6.0)
			crown.material_override = _toxic_mats[0]
			crown.scale = Vector3(cw, ch, cw)
			crown.position = Vector3(0.0, top_y + ch * 0.5, 0.0)
			top_y += ch

		roof.visible = true
		var rw := (crown.scale.x if crown.visible else bw) * 0.85
		roof.material_override = _mat_roof_dark
		roof.scale = Vector3(rw, 0.8, rw)
		roof.position = Vector3(0.0, top_y + 0.4, 0.0)
		top_y += 0.8

		var has_pipe := randf() < 0.70
		spire.visible = has_pipe
		beacon.visible = has_pipe
		if has_pipe:
			var sh := randf_range(4.0, 8.0)
			spire.material_override = _toxic_mats[1]
			spire.scale = Vector3(0.7, sh, 0.7)
			spire.position = Vector3(0.0, top_y + sh * 0.5, 0.0)
			beacon.material_override = _mat_beacon_toxic
			beacon.scale = Vector3(0.8, 0.8, 0.8)
			beacon.position = Vector3(0.0, top_y + sh + 0.4, 0.0)
	else:
		# Industrial blocks & smokestacks
		main.mesh = _unit_box
		crown.mesh = _unit_cylinder
		roof.mesh = _unit_box
		spire.mesh = _unit_cylinder

		var bw: float = float(cfg["base_w"]) * randf_range(0.85, 1.15)
		var bd: float = float(cfg["base_d"]) * randf_range(0.85, 1.15)
		var bh: float = randf_range(22.0, 42.0)
		main.material_override = _toxic_mats[2]
		main.scale = Vector3(bw, bh, bd)
		main.position = Vector3(0.0, bh * 0.5, 0.0)

		var top_y := bh
		crown.visible = randf() < 0.60
		if crown.visible:
			var cw := bw * 0.55
			var ch := randf_range(5.0, 10.0)
			crown.material_override = _toxic_mats[0]
			crown.scale = Vector3(cw, ch, cw)
			crown.position = Vector3(0.0, top_y + ch * 0.5, 0.0)
			top_y += ch

		roof.visible = true
		roof.material_override = _mat_roof_dark
		roof.scale = Vector3(bw * 0.7, 1.0, bd * 0.7)
		roof.position = Vector3(0.0, top_y + 0.5, 0.0)
		top_y += 1.0

		var has_stack := randf() < 0.65
		spire.visible = has_stack
		beacon.visible = has_stack
		if has_stack:
			var sh := randf_range(6.0, 11.0)
			spire.material_override = _toxic_mats[0]
			spire.scale = Vector3(0.85, sh, 0.85)
			spire.position = Vector3(0.0, top_y + sh * 0.5, 0.0)
			beacon.material_override = _mat_beacon_toxic
			beacon.scale = Vector3(0.85, 0.85, 0.85)
			beacon.position = Vector3(0.0, top_y + sh + 0.4, 0.0)


func _randomize_volcanic_slot(slot: Dictionary) -> void:
	var cfg: Dictionary = slot["cfg"]
	var main: MeshInstance3D = slot["main"]
	var crown: MeshInstance3D = slot["crown"]
	var roof: MeshInstance3D = slot["roof"]
	var spire: MeshInstance3D = slot["spire"]
	var beacon: MeshInstance3D = slot["beacon"]

	main.mesh = _unit_box
	crown.mesh = _unit_box
	roof.mesh = _unit_box
	spire.mesh = _unit_box

	var is_near := float(cfg["min_h"]) < 20.0
	var bw: float = float(cfg["base_w"]) * (randf_range(0.80, 1.10) if is_near else randf_range(0.55, 0.82))
	var bd: float = float(cfg["base_d"]) * (randf_range(0.80, 1.10) if is_near else randf_range(0.55, 0.82))
	var bh: float = randf_range(10.0, 20.0) if is_near else randf_range(28.0, 56.0)

	main.material_override = _volcanic_mats[randi() % _volcanic_mats.size()]
	main.scale = Vector3(bw, bh, bd)
	main.position = Vector3(0.0, bh * 0.5, 0.0)

	var top_y := bh
	crown.visible = true
	var cw := bw * randf_range(0.45, 0.62)
	var cd := bd * randf_range(0.45, 0.62)
	var ch := randf_range(4.0, 8.0) if is_near else randf_range(9.0, 16.0)
	crown.material_override = _volcanic_mats[0]
	crown.scale = Vector3(cw, ch, cd)
	crown.position = Vector3(0.0, top_y + ch * 0.5, 0.0)
	top_y += ch

	roof.visible = false
	var has_spire := (not is_near) or (randf() < 0.60)
	spire.visible = has_spire
	beacon.visible = has_spire
	if has_spire:
		var sh := randf_range(5.0, 13.0)
		spire.material_override = _volcanic_mats[0]
		spire.scale = Vector3(cw * 0.32, sh, cd * 0.32)
		spire.position = Vector3(0.0, top_y + sh * 0.5, 0.0)
		beacon.material_override = _mat_beacon_ember
		beacon.scale = Vector3(0.75, 0.75, 0.75)
		beacon.position = Vector3(0.0, top_y + sh + 0.35, 0.0)


func _add_box(node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = mat
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.position = pos
	_geometry_root.add_child(mesh_instance)
	return mesh_instance
