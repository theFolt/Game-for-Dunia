class_name BiomeSceneryDesertArctic
extends RefCounted
## Low-poly 3D roadside scenery builder for Biome 1 (Desert Canyon) and
## Biome 2 (Arctic Blizzard).
##
## Mobile-optimized: all Mesh and StandardMaterial3D resources are cached once
## in static vars via _ensure_cache(), and every MeshInstance3D disables shadows.

const GROUND_Y := -15.1

static var _cache_ready: bool = false

# Shared unit meshes
static var _unit_box: BoxMesh
static var _unit_cyl: CylinderMesh
static var _unit_cone: CylinderMesh
static var _unit_sphere: SphereMesh
static var _unit_hex_prism: CylinderMesh

# Desert materials (Biome 1)
static var _mat_sand_ochre: StandardMaterial3D
static var _mat_terracotta: StandardMaterial3D
static var _mat_sandstone_light: StandardMaterial3D
static var _mat_dune_sand: StandardMaterial3D
static var _mat_boulder_red: StandardMaterial3D
static var _mat_cactus_green: StandardMaterial3D
static var _mat_scrub_olive: StandardMaterial3D
static var _mat_wood_weathered: StandardMaterial3D
static var _mat_wire_dark: StandardMaterial3D
static var _mat_rust_metal: StandardMaterial3D
static var _mat_sign_yellow: StandardMaterial3D
static var _mat_sign_rust_red: StandardMaterial3D
static var _mat_tire_rubber: StandardMaterial3D

# Arctic materials (Biome 2)
static var _mat_ice_cyan: StandardMaterial3D
static var _mat_ice_deep: StandardMaterial3D
static var _mat_ice_translucent: StandardMaterial3D
static var _mat_snow_white: StandardMaterial3D
static var _mat_snow_drift: StandardMaterial3D
static var _mat_pine_trunk: StandardMaterial3D
static var _mat_pine_green: StandardMaterial3D
static var _mat_pine_frozen: StandardMaterial3D
static var _mat_ice_frost: StandardMaterial3D


static func _ensure_cache() -> void:
	if _cache_ready:
		return
	_cache_ready = true

	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE

	_unit_cyl = CylinderMesh.new()
	_unit_cyl.top_radius = 0.5
	_unit_cyl.bottom_radius = 0.5
	_unit_cyl.height = 1.0
	_unit_cyl.radial_segments = 8
	_unit_cyl.rings = 1

	_unit_cone = CylinderMesh.new()
	_unit_cone.top_radius = 0.0
	_unit_cone.bottom_radius = 0.5
	_unit_cone.height = 1.0
	_unit_cone.radial_segments = 7
	_unit_cone.rings = 1

	_unit_sphere = SphereMesh.new()
	_unit_sphere.radius = 0.5
	_unit_sphere.height = 1.0
	_unit_sphere.radial_segments = 8
	_unit_sphere.rings = 4

	_unit_hex_prism = CylinderMesh.new()
	_unit_hex_prism.top_radius = 0.12
	_unit_hex_prism.bottom_radius = 0.5
	_unit_hex_prism.height = 1.0
	_unit_hex_prism.radial_segments = 6
	_unit_hex_prism.rings = 1

	# Desert Canyon palette
	_mat_sand_ochre = _make_mat(Color(0.80, 0.54, 0.30), 0.94, 0.0)
	_mat_terracotta = _make_mat(Color(0.66, 0.34, 0.21), 0.92, 0.0)
	_mat_sandstone_light = _make_mat(Color(0.87, 0.68, 0.42), 0.95, 0.0)
	_mat_dune_sand = _make_mat(Color(0.85, 0.64, 0.38), 0.96, 0.0)
	_mat_boulder_red = _make_mat(Color(0.56, 0.32, 0.22), 0.93, 0.0)
	_mat_cactus_green = _make_mat(Color(0.22, 0.50, 0.22), 0.85, 0.0)
	_mat_scrub_olive = _make_mat(Color(0.34, 0.45, 0.25), 0.90, 0.0)
	_mat_wood_weathered = _make_mat(Color(0.42, 0.31, 0.21), 0.94, 0.0)
	_mat_wire_dark = _make_mat(Color(0.16, 0.15, 0.14), 0.70, 0.30)
	_mat_rust_metal = _make_mat(Color(0.45, 0.26, 0.16), 0.78, 0.45)
	_mat_sign_yellow = _make_mat(Color(0.82, 0.62, 0.18), 0.82, 0.15)
	_mat_sign_rust_red = _make_mat(Color(0.68, 0.26, 0.16), 0.80, 0.25)
	_mat_tire_rubber = _make_mat(Color(0.14, 0.13, 0.13), 0.92, 0.05)

	# Arctic Blizzard palette
	_mat_ice_cyan = _make_mat(Color(0.56, 0.84, 0.96), 0.28, 0.15)
	_mat_ice_deep = _make_mat(Color(0.30, 0.56, 0.80), 0.32, 0.12)
	_mat_ice_translucent = _make_emissive_mat(
		Color(0.66, 0.92, 1.00, 0.74), 0.14, 0.08,
		Color(0.32, 0.74, 0.96), 0.35
	)
	_mat_ice_translucent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_snow_white = _make_mat(Color(0.92, 0.96, 1.00), 0.82, 0.0)
	_mat_snow_drift = _make_mat(Color(0.82, 0.90, 0.98), 0.76, 0.0)
	_mat_pine_trunk = _make_mat(Color(0.34, 0.22, 0.14), 0.92, 0.0)
	_mat_pine_green = _make_mat(Color(0.13, 0.32, 0.22), 0.88, 0.0)
	_mat_pine_frozen = _make_mat(Color(0.20, 0.40, 0.38), 0.78, 0.05)
	_mat_ice_frost = _make_emissive_mat(
		Color(0.70, 0.92, 1.00), 0.25, 0.10,
		Color(0.22, 0.55, 0.78), 0.20
	)


static func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


static func _make_emissive_mat(
	color: Color,
	roughness: float,
	metallic: float,
	emission: Color,
	energy: float
) -> StandardMaterial3D:
	var mat := _make_mat(color, roughness, metallic)
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	return mat


static func _add_mesh(
	parent: Node3D,
	mesh: Mesh,
	mat: Material,
	pos: Vector3,
	scl: Vector3,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func build_props(parent: Node3D, biome_id: int, seg_len: float, half_road_w: float) -> void:
	if parent == null:
		return
	_ensure_cache()

	match biome_id:
		1:
			_build_desert_canyon(parent, seg_len, half_road_w)
		2:
			_build_arctic_blizzard(parent, seg_len, half_road_w)


static func _build_desert_canyon(parent: Node3D, seg_len: float, half_road_w: float) -> void:
	var half_z := seg_len * 0.5
	var min_x := half_road_w + 2.5

	for side: float in [-1.0, 1.0]:
		# 1. Multi-tiered sandstone mesas / canyon cliffs & layered rock arches/ledges
		var mesa_count := 2
		for m in range(mesa_count):
			var mz := randf_range(-half_z * 0.78, half_z * 0.78)
			var mx := side * randf_range(min_x + 7.5, min_x + 18.0)
			_spawn_sandstone_mesa(parent, Vector3(mx, GROUND_Y, mz))

		if randf() < 0.60:
			var arch_x := side * randf_range(min_x + 4.0, min_x + 12.5)
			var arch_z := randf_range(-half_z * 0.55, half_z * 0.55)
			_spawn_rock_arch(parent, Vector3(arch_x, GROUND_Y, arch_z), side)

		# 2. Sand dunes & desert boulders
		var dune_count := 2
		for d in range(dune_count):
			var dz := -half_z * 0.55 + float(d) * (seg_len * 0.52) + randf_range(-1.5, 1.5)
			var dx := side * randf_range(min_x + 2.0, min_x + 11.0)
			var dw := randf_range(5.5, 9.5)
			var dh := randf_range(2.2, 4.2)
			var dd := randf_range(6.0, 10.0)
			_add_mesh(
				parent, _unit_sphere, _mat_dune_sand,
				Vector3(dx, GROUND_Y + dh * 0.25, dz),
				Vector3(dw, dh, dd),
				Vector3(0.0, randf_range(-25.0, 25.0), 0.0)
			)

		var boulder_count := 3
		for b in range(boulder_count):
			var bz := randf_range(-half_z * 0.85, half_z * 0.85)
			var bx := side * randf_range(min_x + 0.5, min_x + 9.0)
			var bs := randf_range(1.4, 3.2)
			_add_mesh(
				parent, _unit_box, _mat_boulder_red,
				Vector3(bx, GROUND_Y + bs * 0.4, bz),
				Vector3(bs * randf_range(0.9, 1.4), bs, bs * randf_range(0.8, 1.3)),
				Vector3(randf_range(-18.0, 18.0), randf_range(0.0, 90.0), randf_range(-18.0, 18.0))
			)

		# 3. Saguaro cactuses & desert scrub/agave clusters on sandstone outcrops
		var cactus_count := 3
		for c in range(cactus_count):
			var cz := -half_z * 0.72 + float(c) * (seg_len * 0.36) + randf_range(-1.2, 1.2)
			var cx := side * randf_range(min_x + 1.0, min_x + 7.5)
			# Place on a low sandstone outcrop so cactuses are clearly visible from the highway
			var shelf_h := randf_range(5.5, 9.5)
			_add_mesh(
				parent, _unit_box, _mat_sand_ochre,
				Vector3(cx, GROUND_Y + shelf_h * 0.5, cz),
				Vector3(2.8, shelf_h, 2.8),
				Vector3(0.0, randf_range(-15.0, 15.0), 0.0)
			)
			_spawn_saguaro_cactus(parent, Vector3(cx, GROUND_Y + shelf_h, cz), randf_range(0.9, 1.35))
			if c % 2 == 0:
				_spawn_agave_scrub_cluster(
					parent,
					Vector3(cx + side * 0.9, GROUND_Y + shelf_h, cz + randf_range(-0.8, 0.8)),
					randf_range(0.85, 1.2)
				)

		# Shoulder-edge desert scrub / agave clusters
		var scrub_count := 2
		for sc in range(scrub_count):
			var sc_z := -half_z * 0.45 + float(sc) * (seg_len * 0.45) + randf_range(-1.5, 1.5)
			var sc_x := side * (half_road_w + randf_range(1.05, 1.55))
			_spawn_agave_scrub_cluster(parent, Vector3(sc_x, -0.15, sc_z), randf_range(0.75, 1.05))

		# 4. Weathered wooden telephone/power poles with crossarms along the flank
		var pole_x := side * (half_road_w + 1.55)
		var pole_z := randf_range(-half_z * 0.6, half_z * 0.6)
		_spawn_telephone_pole(parent, Vector3(pole_x, GROUND_Y, pole_z), side)

		# 5. Rusted desert road-side signs & tires near the shoulder (±(half_road_w + 0.9))
		var shoulder_x := side * (half_road_w + 0.9)
		if randf() < 0.75:
			_spawn_rusted_signpost(parent, Vector3(shoulder_x, 0.0, randf_range(-half_z * 0.7, half_z * 0.7)), side)
		if randf() < 0.60:
			_spawn_rusted_billboard_sign(parent, Vector3(side * (half_road_w + 1.15), 0.0, randf_range(-half_z * 0.65, half_z * 0.65)), side)
		if randf() < 0.80:
			_spawn_shoulder_tires(parent, Vector3(shoulder_x, 0.0, randf_range(-half_z * 0.75, half_z * 0.75)))


static func _spawn_sandstone_mesa(parent: Node3D, base_pos: Vector3) -> void:
	var w1 := randf_range(8.5, 13.5)
	var d1 := randf_range(7.5, 11.5)
	var h1 := randf_range(9.0, 14.5)
	_add_mesh(
		parent, _unit_box, _mat_terracotta,
		base_pos + Vector3(0.0, h1 * 0.5, 0.0),
		Vector3(w1, h1, d1)
	)

	var w2 := w1 * randf_range(0.68, 0.82)
	var d2 := d1 * randf_range(0.68, 0.82)
	var h2 := randf_range(4.5, 8.5)
	_add_mesh(
		parent, _unit_box, _mat_sand_ochre,
		base_pos + Vector3(randf_range(-0.6, 0.6), h1 + h2 * 0.5, randf_range(-0.6, 0.6)),
		Vector3(w2, h2, d2)
	)

	var w3 := w2 * randf_range(0.65, 0.85)
	var d3 := d2 * randf_range(0.65, 0.85)
	var h3 := randf_range(2.0, 4.0)
	_add_mesh(
		parent, _unit_box, _mat_sandstone_light,
		base_pos + Vector3(0.0, h1 + h2 + h3 * 0.5, 0.0),
		Vector3(w3, h3, d3)
	)


static func _spawn_saguaro_cactus(parent: Node3D, base_pos: Vector3, scale_mul: float) -> void:
	var root := Node3D.new()
	root.position = base_pos
	root.rotation_degrees.y = randf_range(-35.0, 35.0)
	parent.add_child(root)

	var trunk_h := 3.6 * scale_mul
	var trunk_r := 0.36 * scale_mul
	_add_mesh(
		root, _unit_cyl, _mat_cactus_green,
		Vector3(0.0, trunk_h * 0.5, 0.0),
		Vector3(trunk_r, trunk_h, trunk_r)
	)

	# Left bent arm (horizontal elbow + vertical tip)
	var arm_r := trunk_r * 0.72
	var l_y := trunk_h * 0.48
	var l_reach := 0.72 * scale_mul
	var l_up := 1.15 * scale_mul
	_add_mesh(
		root, _unit_cyl, _mat_cactus_green,
		Vector3(-l_reach * 0.5, l_y, 0.0),
		Vector3(arm_r, l_reach, arm_r),
		Vector3(0.0, 0.0, 90.0)
	)
	_add_mesh(
		root, _unit_cyl, _mat_cactus_green,
		Vector3(-l_reach, l_y + l_up * 0.5, 0.0),
		Vector3(arm_r, l_up, arm_r)
	)

	# Right bent arm (slightly higher)
	var r_y := trunk_h * 0.62
	var r_reach := 0.65 * scale_mul
	var r_up := 0.95 * scale_mul
	_add_mesh(
		root, _unit_cyl, _mat_cactus_green,
		Vector3(r_reach * 0.5, r_y, 0.0),
		Vector3(arm_r, r_reach, arm_r),
		Vector3(0.0, 0.0, 90.0)
	)
	_add_mesh(
		root, _unit_cyl, _mat_cactus_green,
		Vector3(r_reach, r_y + r_up * 0.5, 0.0),
		Vector3(arm_r, r_up, arm_r)
	)


static func _spawn_rusted_signpost(parent: Node3D, base_pos: Vector3, side: float) -> void:
	var tilt_z := side * randf_range(4.0, 12.0)
	var post_h := 2.3
	_add_mesh(
		parent, _unit_cyl, _mat_rust_metal,
		base_pos + Vector3(0.0, post_h * 0.5, 0.0),
		Vector3(0.11, post_h, 0.11),
		Vector3(0.0, 0.0, tilt_z)
	)
	_add_mesh(
		parent, _unit_box, _mat_sign_yellow,
		base_pos + Vector3(-side * 0.05, post_h - 0.15, 0.0),
		Vector3(0.75, 0.75, 0.06),
		Vector3(0.0, randf_range(-12.0, 12.0), 45.0 + tilt_z)
	)


static func _spawn_shoulder_tires(parent: Node3D, base_pos: Vector3) -> void:
	# Stacked / leaning rubber tires near the road shoulder
	_add_mesh(
		parent, _unit_cyl, _mat_tire_rubber,
		base_pos + Vector3(0.0, 0.15, 0.0),
		Vector3(0.72, 0.28, 0.72)
	)
	_add_mesh(
		parent, _unit_cyl, _mat_tire_rubber,
		base_pos + Vector3(0.18, 0.42, 0.22),
		Vector3(0.68, 0.26, 0.68),
		Vector3(14.0, 0.0, -10.0)
	)


static func _spawn_telephone_pole(parent: Node3D, base_pos: Vector3, side: float) -> void:
	var pole_h := randf_range(19.2, 20.6)
	var tilt_z := side * randf_range(1.5, 5.5)
	var tilt_x := randf_range(-2.5, 2.5)
	_add_mesh(
		parent, _unit_cyl, _mat_wood_weathered,
		base_pos + Vector3(0.0, pole_h * 0.5, 0.0),
		Vector3(0.28, pole_h, 0.28),
		Vector3(tilt_x, 0.0, tilt_z)
	)
	var top_y := base_pos.y + pole_h - 0.65
	# Primary crossarm
	_add_mesh(
		parent, _unit_box, _mat_wood_weathered,
		Vector3(base_pos.x, top_y, base_pos.z),
		Vector3(2.3, 0.18, 0.18),
		Vector3(0.0, randf_range(-8.0, 8.0), tilt_z * 0.8)
	)
	# Secondary lower crossarm
	_add_mesh(
		parent, _unit_box, _mat_wood_weathered,
		Vector3(base_pos.x, top_y - 0.85, base_pos.z),
		Vector3(1.6, 0.15, 0.15),
		Vector3(0.0, 0.0, tilt_z * 0.8)
	)
	# Insulator pegs on top crossarm
	for ins_x: float in [-0.95, 0.0, 0.95]:
		_add_mesh(
			parent, _unit_cyl, _mat_wire_dark,
			Vector3(base_pos.x + ins_x, top_y + 0.16, base_pos.z),
			Vector3(0.10, 0.18, 0.10)
		)


static func _spawn_rusted_billboard_sign(parent: Node3D, base_pos: Vector3, side: float) -> void:
	var post_h := randf_range(2.2, 2.8)
	var tilt_z := side * randf_range(3.0, 9.0)
	var yaw := randf_range(-18.0, 18.0)
	for px_off: float in [-0.55, 0.55]:
		_add_mesh(
			parent, _unit_cyl, _mat_rust_metal,
			base_pos + Vector3(px_off, post_h * 0.5, 0.0),
			Vector3(0.10, post_h, 0.10),
			Vector3(0.0, 0.0, tilt_z)
		)
	var face_mat := _mat_sign_rust_red if randf() < 0.5 else _mat_sign_yellow
	# Rusted metal backing frame + weathered sign plate
	_add_mesh(
		parent, _unit_box, _mat_rust_metal,
		base_pos + Vector3(0.0, post_h - 0.25, 0.0),
		Vector3(1.65, 0.95, 0.08),
		Vector3(0.0, yaw, tilt_z)
	)
	_add_mesh(
		parent, _unit_box, face_mat,
		base_pos + Vector3(0.0, post_h - 0.25, 0.05),
		Vector3(1.48, 0.78, 0.04),
		Vector3(0.0, yaw, tilt_z)
	)


static func _spawn_rock_arch(parent: Node3D, base_pos: Vector3, side: float) -> void:
	var pillar_h := randf_range(16.0, 21.0)
	var span_z := randf_range(5.0, 7.2)
	# Two stepped sandstone/terracotta pillars
	for end_dir: float in [-1.0, 1.0]:
		var pz := base_pos.z + end_dir * (span_z * 0.5)
		_add_mesh(
			parent, _unit_box, _mat_terracotta,
			Vector3(base_pos.x, base_pos.y + pillar_h * 0.45, pz),
			Vector3(3.6, pillar_h * 0.9, 3.2),
			Vector3(end_dir * -5.0, randf_range(-10.0, 10.0), side * 4.0)
		)
		_add_mesh(
			parent, _unit_box, _mat_sand_ochre,
			Vector3(base_pos.x, base_pos.y + pillar_h * 0.85, pz),
			Vector3(3.0, pillar_h * 0.3, 2.8)
		)
	# Layered horizontal rock arch lintel & ledge cap
	_add_mesh(
		parent, _unit_box, _mat_sand_ochre,
		Vector3(base_pos.x, base_pos.y + pillar_h, base_pos.z),
		Vector3(3.4, 2.2, span_z + 3.4)
	)
	_add_mesh(
		parent, _unit_box, _mat_sandstone_light,
		Vector3(base_pos.x, base_pos.y + pillar_h + 1.45, base_pos.z),
		Vector3(2.8, 1.1, span_z + 2.2)
	)


static func _spawn_agave_scrub_cluster(parent: Node3D, base_pos: Vector3, scale_mul: float) -> void:
	# Low desert scrub mound
	_add_mesh(
		parent, _unit_sphere, _mat_scrub_olive,
		base_pos + Vector3(0.0, 0.25 * scale_mul, 0.0),
		Vector3(1.1 * scale_mul, 0.55 * scale_mul, 1.1 * scale_mul)
	)
	# Radiating agave leaf blades
	for i in range(5):
		var yaw := float(i) * 72.0 + randf_range(-12.0, 12.0)
		var blade_mat := _mat_cactus_green if (i % 2 == 0) else _mat_scrub_olive
		_add_mesh(
			parent, _unit_cone, blade_mat,
			base_pos + Vector3(0.0, 0.45 * scale_mul, 0.0),
			Vector3(0.28 * scale_mul, 1.05 * scale_mul, 0.14 * scale_mul),
			Vector3(38.0, yaw, 0.0)
		)


static func _build_arctic_blizzard(parent: Node3D, seg_len: float, half_road_w: float) -> void:
	var half_z := seg_len * 0.5
	var min_x := half_road_w + 2.5

	for side: float in [-1.0, 1.0]:
		# 1. Jagged glacier spires / icebergs (tilted cyan-white cones & hex spires)
		var spire_count := 3
		for s in range(spire_count):
			var sz := -half_z * 0.70 + float(s) * (seg_len * 0.35) + randf_range(-1.5, 1.5)
			var sx := side * randf_range(min_x + 4.5, min_x + 16.0)
			_spawn_glacier_spire(parent, Vector3(sx, GROUND_Y, sz), side)

		# 2. Snowbanks & multi-lobe snowdrifts flanking the road shoulders
		var drift_count := 2
		for d in range(drift_count):
			var dz := -half_z * 0.5 + float(d) * (seg_len * 0.5) + randf_range(-1.2, 1.2)
			_add_mesh(
				parent, _unit_sphere, _mat_snow_white,
				Vector3(side * (half_road_w + 0.85), 0.12, dz),
				Vector3(1.5, 0.58, randf_range(4.8, 7.8)),
				Vector3(0.0, randf_range(-8.0, 8.0), 0.0)
			)
			_add_mesh(
				parent, _unit_sphere, _mat_snow_drift,
				Vector3(side * (half_road_w + 1.15), -0.05, dz + randf_range(-1.2, 1.2)),
				Vector3(1.8, 0.72, randf_range(3.2, 5.2)),
				Vector3(0.0, randf_range(-14.0, 14.0), side * -10.0)
			)
			# Larger frozen drifts on the ground below
			_add_mesh(
				parent, _unit_sphere, _mat_snow_drift,
				Vector3(side * randf_range(min_x + 1.5, min_x + 9.0), GROUND_Y + 1.1, dz),
				Vector3(randf_range(5.0, 8.5), randf_range(2.5, 4.5), randf_range(6.5, 10.0))
			)

		# 3. Translucent-look icy crystal clusters near shoulders & on ice shelves
		_spawn_ice_crystal_cluster(
			parent,
			Vector3(side * (half_road_w + 1.05), -0.20, randf_range(-half_z * 0.65, half_z * 0.65)),
			side,
			randf_range(0.85, 1.20)
		)

		# 4. Frozen pine variations (tall, wide, frosted blue-green, and ice-encrusted snags)
		var pine_count := 3
		for p in range(pine_count):
			var pz := -half_z * 0.72 + float(p) * (seg_len * 0.36) + randf_range(-1.4, 1.4)
			var px := side * randf_range(min_x + 1.0, min_x + 8.5)
			var bank_h := randf_range(4.5, 8.0)
			_add_mesh(
				parent, _unit_box, _mat_snow_drift,
				Vector3(px, GROUND_Y + bank_h * 0.5, pz),
				Vector3(3.2, bank_h, 3.2)
			)
			if p == 1 and randf() < 0.45:
				_spawn_ice_crystal_cluster(parent, Vector3(px, GROUND_Y + bank_h, pz), side, randf_range(1.4, 1.9))
			else:
				_spawn_snow_pine(parent, Vector3(px, GROUND_Y + bank_h, pz), randf_range(0.95, 1.38))

		# 5. Frosted ice posts along the guardrails
		var post_count := 2
		for ip in range(post_count):
			var ipz := -half_z * 0.5 + float(ip) * (seg_len * 0.5)
			var ipx := side * (half_road_w + 0.15)
			_add_mesh(
				parent, _unit_cone, _mat_ice_frost,
				Vector3(ipx, 0.75, ipz),
				Vector3(0.32, 1.5, 0.32)
			)


static func _spawn_glacier_spire(parent: Node3D, base_pos: Vector3, side: float) -> void:
	var h1 := randf_range(14.0, 24.0)
	var w1 := randf_range(4.5, 8.0)
	var tilt_z := -side * randf_range(8.0, 18.0)
	_add_mesh(
		parent, _unit_hex_prism, _mat_ice_deep,
		base_pos + Vector3(0.0, h1 * 0.5, 0.0),
		Vector3(w1, h1, w1 * 0.9),
		Vector3(randf_range(-10.0, 10.0), randf_range(0.0, 45.0), tilt_z)
	)

	var h2 := randf_range(9.0, 16.0)
	var w2 := randf_range(3.2, 5.5)
	_add_mesh(
		parent, _unit_hex_prism, _mat_ice_cyan,
		base_pos + Vector3(side * 2.2, h2 * 0.45, randf_range(-2.0, 2.0)),
		Vector3(w2, h2, w2 * 0.85),
		Vector3(randf_range(-12.0, 12.0), randf_range(0.0, 45.0), -tilt_z * 0.8)
	)

	var h3 := randf_range(7.0, 13.0)
	var w3 := randf_range(2.2, 3.8)
	_add_mesh(
		parent, _unit_hex_prism, _mat_ice_translucent,
		base_pos + Vector3(-side * 1.4, h3 * 0.45, randf_range(-1.8, 1.8)),
		Vector3(w3, h3, w3 * 0.85),
		Vector3(randf_range(-14.0, 14.0), randf_range(0.0, 60.0), tilt_z * 0.65)
	)


static func _spawn_ice_crystal_cluster(parent: Node3D, base_pos: Vector3, side: float, scale_mul: float) -> void:
	for i in range(5):
		var h := randf_range(1.4, 2.8) * scale_mul
		var w := randf_range(0.32, 0.58) * scale_mul
		var yaw := float(i) * 72.0 + randf_range(-15.0, 15.0)
		var pitch := randf_range(10.0, 32.0)
		var mat := _mat_ice_translucent if (i % 2 == 0) else _mat_ice_cyan
		var offset := Vector3(
			cos(deg_to_rad(yaw)) * 0.32 * scale_mul,
			h * 0.42,
			sin(deg_to_rad(yaw)) * 0.32 * scale_mul
		)
		_add_mesh(
			parent, _unit_hex_prism, mat,
			base_pos + offset,
			Vector3(w, h, w),
			Vector3(pitch, yaw, side * randf_range(-12.0, 12.0))
		)


static func _spawn_snow_pine(parent: Node3D, base_pos: Vector3, scale_mul: float) -> void:
	var trunk_h := 1.8 * scale_mul
	var lean := randf_range(-6.0, 6.0)
	var pine_mat := _mat_pine_frozen if randf() < 0.45 else _mat_pine_green
	_add_mesh(
		parent, _unit_cyl, _mat_pine_trunk,
		base_pos + Vector3(0.0, trunk_h * 0.5, 0.0),
		Vector3(0.45 * scale_mul, trunk_h, 0.45 * scale_mul),
		Vector3(0.0, 0.0, lean)
	)

	# 3 layered pine + snow-white cone tiers with slight height/width variation
	var slim := randf_range(0.85, 1.15)
	var tier_heights := [2.4, 2.0, 1.6]
	var tier_widths := [3.1 * slim, 2.4 * slim, 1.7 * slim]
	var cur_y := trunk_h * 0.85
	for i in range(3):
		var th: float = float(tier_heights[i]) * scale_mul
		var tw: float = float(tier_widths[i]) * scale_mul
		_add_mesh(
			parent, _unit_cone, pine_mat,
			base_pos + Vector3(0.0, cur_y + th * 0.5, 0.0),
			Vector3(tw, th, tw),
			Vector3(0.0, 0.0, lean * 0.6)
		)
		# Snow cap slightly offset upward on each tier
		_add_mesh(
			parent, _unit_cone, _mat_snow_white,
			base_pos + Vector3(0.0, cur_y + th * 0.62, 0.0),
			Vector3(tw * 0.82, th * 0.72, tw * 0.82),
			Vector3(0.0, 0.0, lean * 0.6)
		)
		cur_y += th * 0.52
