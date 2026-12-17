@tool
class_name HighwaySegment
extends Node3D
## Modular 3-lane elevated highway segment surrounded by a textured night-city skyline.
##
## Uses shared cached StandardMaterial3D textures for asphalt and 5 distinct
## building facades (glass tower, office grid, warm apartments, cyber neon tower,
## industrial block) with rooftop spires & glowing aviation beacons.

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

var _geometry_root: Node3D
var _building_slots: Array[Dictionary] = []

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
static var _building_mats: Array[StandardMaterial3D] = []
static var _unit_box: BoxMesh


func _ready() -> void:
	_ensure_shared_materials()
	_rebuild_geometry()


static func _ensure_shared_materials() -> void:
	if _mat_asphalt != null:
		return

	_mat_asphalt = _make_mat(Color(0.28, 0.28, 0.30), 0.96)
	var asphalt_tex := load("res://assets/textures/road_asphalt.png") as Texture2D
	if asphalt_tex != null:
		_mat_asphalt.albedo_color = Color(0.84, 0.82, 0.80)
		_mat_asphalt.albedo_texture = asphalt_tex
		_mat_asphalt.uv1_scale = Vector3(3.0, 5.0, 1.0)

	# Faded, weathered paint and rusted, oxidized guardrails
	_mat_line_white = _make_mat(Color(0.68, 0.67, 0.62), 0.92)
	_mat_guardrail = _make_mat(Color(0.42, 0.35, 0.30), 0.78, 0.45)
	_mat_concrete_dark = _make_mat(Color(0.24, 0.24, 0.23), 0.97)
	_mat_roof_dark = _make_mat(Color(0.10, 0.11, 0.13), 0.95)

	_mat_beacon_red = StandardMaterial3D.new()
	_mat_beacon_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_beacon_red.albedo_color = Color(1.0, 0.22, 0.25, 1.0)

	_mat_beacon_cyan = StandardMaterial3D.new()
	_mat_beacon_cyan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_beacon_cyan.albedo_color = Color(0.25, 0.88, 1.0, 1.0)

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


static func _make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _rebuild_geometry() -> void:
	if _geometry_root != null and is_instance_valid(_geometry_root):
		_geometry_root.queue_free()
	_building_slots.clear()

	_geometry_root = Node3D.new()
	_geometry_root.name = "Geometry"
	add_child(_geometry_root)

	var seg_len := HighwayConfig.SEGMENT_LENGTH
	var road_w := HighwayConfig.TOTAL_ROAD_WIDTH

	# 1. Main elevated road deck (top surface sits at Y = 0.0)
	_add_box(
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
		_add_box("DashL_%d" % i, Vector3(0.14, 0.025, dash_len), Vector3(HighwayConfig.LEFT_DIVIDER_X, 0.012, z_pos), _mat_line_white)
		_add_box("DashR_%d" % i, Vector3(0.14, 0.025, dash_len), Vector3(HighwayConfig.RIGHT_DIVIDER_X, 0.012, z_pos), _mat_line_white)

	# 4. Solid outer shoulder lines
	var edge_line_x := HighwayConfig.LANE_WIDTH * 1.5
	_add_box("EdgeLineL", Vector3(0.12, 0.025, seg_len), Vector3(-edge_line_x, 0.012, 0.0), _mat_line_white)
	_add_box("EdgeLineR", Vector3(0.12, 0.025, seg_len), Vector3(edge_line_x, 0.012, 0.0), _mat_line_white)

	# 5. Guardrails & posts on both edges
	var rail_x := HighwayConfig.GUARDRAIL_HALF_X
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		_add_box("Curb_%s" % suffix, Vector3(0.32, 0.35, seg_len), Vector3(side * rail_x, 0.175, 0.0), _mat_concrete_dark)
		_add_box("RailBeam_%s" % suffix, Vector3(0.16, 0.24, seg_len), Vector3(side * rail_x, 0.65, 0.0), _mat_guardrail)
		var post_count := 4
		var post_step := seg_len / float(post_count)
		for p in range(post_count):
			var pz := -seg_len * 0.5 + post_step * (float(p) + 0.5)
			_add_box("Post_%s_%d" % [suffix, p], Vector3(0.14, 0.78, 0.14), Vector3(side * rail_x, 0.39, pz), _mat_guardrail)

	# 6. Support bridge girder & central pillar beneath the viaduct
	_add_box("UnderGirder", Vector3(road_w * 0.75, 0.8, seg_len), Vector3(0.0, -1.0, 0.0), _mat_concrete_dark)
	_add_box("Pillar", Vector3(1.8, 18.0, 1.8), Vector3(0.0, -10.4, 0.0), _mat_concrete_dark)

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

	# 9. Multi-layer textured city skyscrapers & varied buildings on both sides
	if show_city_silhouettes:
		_build_city_skyline()

	randomize_details()


func _build_city_skyline() -> void:
	# 6 reusable architectural building slots per segment (near-flank + tall far-skyline)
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
	if _unit_box == null:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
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

	if _building_mats.is_empty():
		return

	for slot in _building_slots:
		var cfg: Dictionary = slot["cfg"]
		var main: MeshInstance3D = slot["main"]
		var crown: MeshInstance3D = slot["crown"]
		var roof: MeshInstance3D = slot["roof"]
		var spire: MeshInstance3D = slot["spire"]
		var beacon: MeshInstance3D = slot["beacon"]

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
		roof.scale = Vector3(rw, 1.1, rd)
		roof.position = Vector3(0.0, top_y + 0.55, 0.0)
		top_y += 1.1

		# Rooftop antenna spire & glowing aviation beacon on taller skyscrapers
		var has_spire := (top_y > 28.0) and (randf() < 0.55)
		spire.visible = has_spire
		beacon.visible = has_spire
		if has_spire:
			var sh := randf_range(4.5, 10.5)
			spire.scale = Vector3(0.24, sh, 0.24)
			spire.position = Vector3(0.0, top_y + sh * 0.5, 0.0)
			beacon.material_override = _mat_beacon_cyan if mat_idx == 3 else _mat_beacon_red
			beacon.scale = Vector3(0.65, 0.65, 0.65)
			beacon.position = Vector3(0.0, top_y + sh + 0.3, 0.0)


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
