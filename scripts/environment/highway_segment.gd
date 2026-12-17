@tool
class_name HighwaySegment
extends Node3D
## Single modular segment of the 3-lane elevated highway (greybox prototype).
##
## Uses HighwayConfig dimensions so all 3 lanes, dashed dividers, guardrails,
## and distant city skyline silhouettes align seamlessly when recycled.

@export var show_lane_zone_tints: bool = true:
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

# Shared materials to keep draw state minimal across recycled segments.
static var _mat_asphalt: StandardMaterial3D
static var _mat_line_white: StandardMaterial3D
static var _mat_guardrail: StandardMaterial3D
static var _mat_concrete_dark: StandardMaterial3D
static var _mat_lane_left: StandardMaterial3D
static var _mat_lane_center: StandardMaterial3D
static var _mat_lane_right: StandardMaterial3D
static var _mat_building: StandardMaterial3D


func _ready() -> void:
	_ensure_shared_materials()
	_rebuild_geometry()


static func _ensure_shared_materials() -> void:
	if _mat_asphalt != null:
		return

	_mat_asphalt = _make_mat(Color(0.16, 0.17, 0.20), 0.92)
	_mat_line_white = _make_mat(Color(0.92, 0.94, 0.96), 0.75)
	_mat_guardrail = _make_mat(Color(0.62, 0.67, 0.73), 0.55, 0.35)
	_mat_concrete_dark = _make_mat(Color(0.24, 0.26, 0.30), 0.95)

	# Subtle tactical color cues for the 3 lanes (Stage 2 greybox readability).
	_mat_lane_left = _make_mat(Color(0.17, 0.23, 0.33), 0.90)    # Support / Giant
	_mat_lane_center = _make_mat(Color(0.20, 0.20, 0.22), 0.90)  # Resources / Gates
	_mat_lane_right = _make_mat(Color(0.27, 0.16, 0.19), 0.90)   # Zombie Horde

	_mat_building = _make_mat(Color(0.14, 0.18, 0.25), 0.95)


static func _make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _rebuild_geometry() -> void:
	if _geometry_root != null and is_instance_valid(_geometry_root):
		_geometry_root.queue_free()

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

	# 2. Optional subtle lane zone tints on the surface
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
		# Concrete curb
		_add_box("Curb_%s" % suffix, Vector3(0.32, 0.35, seg_len), Vector3(side * rail_x, 0.175, 0.0), _mat_concrete_dark)
		# Upper metal barrier beam
		_add_box("RailBeam_%s" % suffix, Vector3(0.16, 0.24, seg_len), Vector3(side * rail_x, 0.65, 0.0), _mat_guardrail)
		# Support posts every 5m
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
			pole.position = Vector3(side * (rail_x + 0.55), 0.0, 0.0)
			_geometry_root.add_child(pole)

	# 8. Randomized road surface decals (drainage grates & lane arrows)
	_build_road_decals()

	# 9. Lightweight distant greybox skyline silhouettes below the highway
	if show_city_silhouettes:
		_add_box("SkyscraperL1", Vector3(6.5, 26.0, 6.5), Vector3(-16.5, -16.0, -4.0), _mat_building)
		_add_box("SkyscraperL2", Vector3(5.0, 20.0, 5.5), Vector3(-23.0, -19.0, 5.5), _mat_building)
		_add_box("SkyscraperR1", Vector3(7.0, 28.0, 6.5), Vector3(17.5, -15.0, 3.5), _mat_building)
		_add_box("SkyscraperR2", Vector3(5.5, 22.0, 5.5), Vector3(24.0, -18.0, -5.5), _mat_building)


func _build_road_decals() -> void:
	var grate_tex := load("res://assets/sprites/props/drainage_grate.png") as Texture2D
	if grate_tex != null:
		var grate := Sprite3D.new()
		grate.name = "RoadGrate"
		grate.texture = grate_tex
		grate.pixel_size = 0.009
		grate.axis = Vector3.AXIS_Y
		grate.shaded = false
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
		arrow.modulate = Color(0.9, 0.94, 1.0, 0.32)
		arrow.position = Vector3(HighwayConfig.CENTER_LANE_X, 0.03, -4.0)
		_geometry_root.add_child(arrow)

	randomize_details()


func randomize_details() -> void:
	if _geometry_root == null:
		return
	var grate := _geometry_root.get_node_or_null("RoadGrate") as Sprite3D
	if grate != null:
		grate.visible = randf() < 0.48
		grate.position.x = randf_range(-4.0, 4.0)
		grate.position.z = randf_range(-6.0, 6.0)
	var arrow := _geometry_root.get_node_or_null("RoadArrow") as Sprite3D
	if arrow != null:
		arrow.visible = randf() < 0.35
		arrow.position.z = randf_range(-5.0, 5.0)


func _add_box(node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	_geometry_root.add_child(mesh_instance)
	return mesh_instance
