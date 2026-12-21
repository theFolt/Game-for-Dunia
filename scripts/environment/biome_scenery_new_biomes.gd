class_name BiomeSceneryNewBiomes
extends RefCounted
## Low-poly 3D roadside scenery builder for the 3 new biomes:
## 5: Cyberpunk (Neonowa Metropolia)
## 6: Jungle (Zarośnięta Dżungla)
## 7: Crystal Void (Kryształowa Pustka)
##
## Mobile-optimized: all Mesh and StandardMaterial3D resources are cached once
## in static vars via _ensure_cache(), and every MeshInstance3D disables shadows.

const GROUND_Y := -15.1

static var _cache_ready: bool = false

# Shared unit meshes
static var _unit_box: BoxMesh
static var _unit_cyl: CylinderMesh
static var _unit_cone: CylinderMesh
static var _unit_hex_prism: CylinderMesh
static var _unit_sphere: SphereMesh

# Biome 5: Cyberpunk (Neonowa Metropolia) materials
static var _mat_cyber_dark: StandardMaterial3D
static var _mat_cyber_slate: StandardMaterial3D
static var _mat_cyber_metal: StandardMaterial3D
static var _mat_neon_cyan: StandardMaterial3D
static var _mat_neon_magenta: StandardMaterial3D
static var _mat_neon_amber: StandardMaterial3D
static var _mat_holo_cyan: StandardMaterial3D
static var _mat_holo_magenta: StandardMaterial3D

# Biome 6: Jungle (Zarośnięta Dżungla) materials
static var _mat_jungle_bark: StandardMaterial3D
static var _mat_palm_bark: StandardMaterial3D
static var _mat_jungle_deep: StandardMaterial3D
static var _mat_jungle_emerald: StandardMaterial3D
static var _mat_jungle_lime: StandardMaterial3D
static var _mat_temple_stone: StandardMaterial3D
static var _mat_temple_dark: StandardMaterial3D
static var _mat_moss_green: StandardMaterial3D
static var _mat_vine_green: StandardMaterial3D
static var _mat_flower_gold: StandardMaterial3D
static var _mat_flower_magenta: StandardMaterial3D

# Biome 7: Crystal Void (Kryształowa Pustka) materials
static var _mat_obsidian_dark: StandardMaterial3D
static var _mat_regolith_slate: StandardMaterial3D
static var _mat_void_indigo: StandardMaterial3D
static var _mat_alien_metal: StandardMaterial3D
static var _mat_crystal_purple: StandardMaterial3D
static var _mat_crystal_cyan: StandardMaterial3D
static var _mat_crystal_core: StandardMaterial3D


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
	_unit_cone.radial_segments = 6
	_unit_cone.rings = 1

	_unit_hex_prism = CylinderMesh.new()
	_unit_hex_prism.top_radius = 0.14
	_unit_hex_prism.bottom_radius = 0.5
	_unit_hex_prism.height = 1.0
	_unit_hex_prism.radial_segments = 6
	_unit_hex_prism.rings = 1

	_unit_sphere = SphereMesh.new()
	_unit_sphere.radius = 0.5
	_unit_sphere.height = 1.0
	_unit_sphere.radial_segments = 8
	_unit_sphere.rings = 4

	# Biome 5: Cyberpunk palette
	_mat_cyber_dark = _make_mat(Color(0.06, 0.07, 0.12), 0.35, 0.65)
	_mat_cyber_slate = _make_mat(Color(0.11, 0.13, 0.21), 0.42, 0.55)
	_mat_cyber_metal = _make_mat(Color(0.18, 0.20, 0.28), 0.38, 0.72)
	_mat_neon_cyan = _make_emissive_mat(
		Color(0.15, 0.92, 1.00), 0.18, 0.10, Color(0.12, 0.90, 1.00), 1.85
	)
	_mat_neon_magenta = _make_emissive_mat(
		Color(1.00, 0.18, 0.72), 0.18, 0.10, Color(1.00, 0.14, 0.68), 1.85
	)
	_mat_neon_amber = _make_emissive_mat(
		Color(1.00, 0.72, 0.15), 0.22, 0.10, Color(1.00, 0.62, 0.10), 1.40
	)
	_mat_holo_cyan = _make_emissive_mat(
		Color(0.10, 0.58, 0.78), 0.15, 0.05, Color(0.14, 0.85, 1.00), 1.25
	)
	_mat_holo_magenta = _make_emissive_mat(
		Color(0.68, 0.12, 0.52), 0.15, 0.05, Color(0.95, 0.18, 0.70), 1.25
	)

	# Biome 6: Jungle palette
	_mat_jungle_bark = _make_mat(Color(0.32, 0.21, 0.13), 0.92, 0.0)
	_mat_palm_bark = _make_mat(Color(0.42, 0.29, 0.17), 0.90, 0.0)
	_mat_jungle_deep = _make_mat(Color(0.08, 0.34, 0.14), 0.84, 0.0)
	_mat_jungle_emerald = _make_mat(Color(0.14, 0.52, 0.20), 0.80, 0.0)
	_mat_jungle_lime = _make_mat(Color(0.28, 0.68, 0.22), 0.78, 0.0)
	_mat_temple_stone = _make_mat(Color(0.54, 0.50, 0.41), 0.94, 0.02)
	_mat_temple_dark = _make_mat(Color(0.36, 0.34, 0.29), 0.95, 0.04)
	_mat_moss_green = _make_mat(Color(0.18, 0.44, 0.16), 0.92, 0.0)
	_mat_vine_green = _make_mat(Color(0.12, 0.46, 0.16), 0.85, 0.0)
	_mat_flower_gold = _make_emissive_mat(
		Color(1.00, 0.82, 0.22), 0.45, 0.0, Color(0.95, 0.74, 0.12), 1.15
	)
	_mat_flower_magenta = _make_emissive_mat(
		Color(0.98, 0.34, 0.62), 0.45, 0.0, Color(0.95, 0.24, 0.55), 1.10
	)

	# Biome 7: Crystal Void palette
	_mat_obsidian_dark = _make_mat(Color(0.06, 0.05, 0.10), 0.24, 0.48)
	_mat_regolith_slate = _make_mat(Color(0.14, 0.12, 0.22), 0.86, 0.15)
	_mat_void_indigo = _make_mat(Color(0.10, 0.08, 0.18), 0.68, 0.28)
	_mat_alien_metal = _make_mat(Color(0.20, 0.22, 0.34), 0.30, 0.78)
	_mat_crystal_purple = _make_emissive_mat(
		Color(0.62, 0.24, 0.98), 0.16, 0.12, Color(0.66, 0.20, 1.00), 1.75
	)
	_mat_crystal_cyan = _make_emissive_mat(
		Color(0.22, 0.88, 1.00), 0.16, 0.12, Color(0.18, 0.86, 1.00), 1.65
	)
	_mat_crystal_core = _make_emissive_mat(
		Color(0.84, 0.58, 1.00), 0.12, 0.10, Color(0.86, 0.48, 1.00), 2.10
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
		5:
			_build_cyberpunk(parent, seg_len, half_road_w)
		6:
			_build_jungle(parent, seg_len, half_road_w)
		7:
			_build_crystal_void(parent, seg_len, half_road_w)


# ==============================================================================
# BIOME 5: CYBERPUNK (NEONOWA METROPOLIA)
# ==============================================================================

static func _build_cyberpunk(parent: Node3D, seg_len: float, half_road_w: float) -> void:
	var half_z := seg_len * 0.5
	var min_x := half_road_w + 2.5

	# Overhead neon street arch spanning across the highway
	if randf() < 0.65:
		var arch_z := randf_range(-half_z * 0.35, half_z * 0.35)
		_spawn_neon_street_arch(parent, arch_z, half_road_w)

	for side: float in [-1.0, 1.0]:
		# 1. Sleek dark cyber-towers with glowing cyan/magenta neon strips
		var tower_count := 2
		for t in range(tower_count):
			var tz := -half_z * 0.52 + float(t) * (seg_len * 0.52) + randf_range(-1.4, 1.4)
			var tx := side * randf_range(min_x + 5.5, min_x + 15.5)
			_spawn_cyber_tower(parent, Vector3(tx, GROUND_Y, tz), side)

		# 2. Holographic roadside billboards / pylons
		var holo_count := 2
		for h in range(holo_count):
			var hz := -half_z * 0.55 + float(h) * (seg_len * 0.55) + randf_range(-1.2, 1.2)
			var hx := side * randf_range(min_x + 0.8, min_x + 3.8)
			_spawn_holo_billboard(parent, Vector3(hx, 0.0, hz), side)

		# 3. Sleek neon light poles along the road shoulder
		var pole_count := 2
		for p in range(pole_count):
			var pz := -half_z * 0.48 + float(p) * (seg_len * 0.48)
			var px := side * (half_road_w + 0.35)
			_spawn_cyber_light_pole(parent, Vector3(px, 0.0, pz), side, p % 2 == 0)


static func _spawn_cyber_tower(parent: Node3D, base_pos: Vector3, side: float) -> void:
	var root := Node3D.new()
	root.position = base_pos
	parent.add_child(root)

	var w := randf_range(5.5, 8.5)
	var d := randf_range(5.5, 8.5)
	var h := randf_range(22.0, 36.0)
	var primary_neon := _mat_neon_cyan if randf() < 0.5 else _mat_neon_magenta
	var secondary_neon := _mat_neon_magenta if primary_neon == _mat_neon_cyan else _mat_neon_cyan
	var body_mat := _mat_cyber_dark if randf() < 0.55 else _mat_cyber_slate

	# Main tower body
	_add_mesh(root, _unit_box, body_mat, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d))

	# Upper stepped crown
	var cw := w * 0.68
	var cd := d * 0.68
	var ch := randf_range(4.5, 8.5)
	_add_mesh(root, _unit_box, _mat_cyber_metal, Vector3(0.0, h + ch * 0.5, 0.0), Vector3(cw, ch, cd))

	# Vertical neon strips facing the highway
	var road_face_x := -side * (w * 0.5 + 0.08)
	_add_mesh(
		root, _unit_box, primary_neon,
		Vector3(road_face_x, h * 0.55, d * 0.25),
		Vector3(0.18, h * 0.78, 0.28)
	)
	_add_mesh(
		root, _unit_box, secondary_neon,
		Vector3(road_face_x, h * 0.55, -d * 0.25),
		Vector3(0.18, h * 0.78, 0.28)
	)

	# Horizontal neon collar around upper tower
	_add_mesh(
		root, _unit_box, primary_neon,
		Vector3(0.0, h - 0.8, 0.0),
		Vector3(w + 0.25, 0.42, d + 0.25)
	)

	# Rooftop antenna spire with glowing tip
	var spire_h := randf_range(4.0, 7.5)
	_add_mesh(
		root, _unit_cyl, _mat_cyber_metal,
		Vector3(0.0, h + ch + spire_h * 0.5, 0.0),
		Vector3(0.28, spire_h, 0.28)
	)
	_add_mesh(
		root, _unit_sphere, secondary_neon,
		Vector3(0.0, h + ch + spire_h + 0.25, 0.0),
		Vector3(0.65, 0.65, 0.65)
	)


static func _spawn_holo_billboard(parent: Node3D, road_level_pos: Vector3, side: float) -> void:
	var root := Node3D.new()
	root.position = road_level_pos
	parent.add_child(root)

	# Support pylon anchored down to GROUND_Y and rising above road level
	var base_depth := -GROUND_Y
	var post_above := randf_range(3.6, 5.2)
	var total_h := base_depth + post_above
	_add_mesh(
		root, _unit_box, _mat_cyber_metal,
		Vector3(0.0, GROUND_Y + total_h * 0.5, 0.0),
		Vector3(0.45, total_h, 0.45)
	)

	# Holographic billboard panel tilted slightly toward approaching traffic
	var use_cyan := randf() < 0.5
	var frame_mat := _mat_neon_cyan if use_cyan else _mat_neon_magenta
	var screen_mat := _mat_holo_cyan if use_cyan else _mat_holo_magenta
	var panel_w := randf_range(3.4, 4.8)
	var panel_h := randf_range(2.0, 2.8)
	var panel_y := post_above + panel_h * 0.45
	var yaw := side * -18.0

	_add_mesh(
		root, _unit_box, _mat_cyber_dark,
		Vector3(-side * 0.25, panel_y, 0.0),
		Vector3(panel_w + 0.28, panel_h + 0.28, 0.16),
		Vector3(0.0, yaw, 0.0)
	)
	_add_mesh(
		root, _unit_box, screen_mat,
		Vector3(-side * 0.25, panel_y, 0.0),
		Vector3(panel_w, panel_h, 0.22),
		Vector3(0.0, yaw, 0.0)
	)
	# Top and bottom neon trim bars
	_add_mesh(
		root, _unit_box, frame_mat,
		Vector3(-side * 0.25, panel_y + panel_h * 0.52, 0.0),
		Vector3(panel_w + 0.4, 0.16, 0.28),
		Vector3(0.0, yaw, 0.0)
	)
	_add_mesh(
		root, _unit_box, _mat_neon_amber,
		Vector3(-side * 0.25, panel_y - panel_h * 0.52, 0.0),
		Vector3(panel_w + 0.4, 0.14, 0.28),
		Vector3(0.0, yaw, 0.0)
	)


static func _spawn_cyber_light_pole(parent: Node3D, base_pos: Vector3, side: float, is_cyan: bool) -> void:
	var pole_h := 5.2
	_add_mesh(
		parent, _unit_cyl, _mat_cyber_metal,
		base_pos + Vector3(0.0, pole_h * 0.5, 0.0),
		Vector3(0.18, pole_h, 0.18)
	)
	# Angled arm toward road edge
	_add_mesh(
		parent, _unit_box, _mat_cyber_dark,
		base_pos + Vector3(-side * 0.55, pole_h - 0.1, 0.0),
		Vector3(1.2, 0.16, 0.24),
		Vector3(0.0, 0.0, side * 12.0)
	)
	var glow_mat := _mat_neon_cyan if is_cyan else _mat_neon_magenta
	_add_mesh(
		parent, _unit_box, glow_mat,
		base_pos + Vector3(-side * 0.65, pole_h - 0.22, 0.0),
		Vector3(0.95, 0.12, 0.28),
		Vector3(0.0, 0.0, side * 12.0)
	)


static func _spawn_neon_street_arch(parent: Node3D, z_pos: float, half_road_w: float) -> void:
	var span_x := half_road_w + 0.55
	var arch_h := 7.4
	var span_w := span_x * 2.0 + 0.6

	for side: float in [-1.0, 1.0]:
		_add_mesh(
			parent, _unit_box, _mat_cyber_metal,
			Vector3(side * span_x, arch_h * 0.5, z_pos),
			Vector3(0.45, arch_h, 0.55)
		)
		var pillar_neon := _mat_neon_cyan if side < 0.0 else _mat_neon_magenta
		_add_mesh(
			parent, _unit_box, pillar_neon,
			Vector3(side * (span_x - 0.22 * side), arch_h * 0.5, z_pos),
			Vector3(0.14, arch_h * 0.82, 0.26)
		)

	# Overhead gantry beam
	_add_mesh(
		parent, _unit_box, _mat_cyber_dark,
		Vector3(0.0, arch_h + 0.25, z_pos),
		Vector3(span_w, 0.55, 0.65)
	)
	_add_mesh(
		parent, _unit_box, _mat_neon_cyan,
		Vector3(-span_w * 0.22, arch_h + 0.05, z_pos + 0.32),
		Vector3(span_w * 0.38, 0.18, 0.14)
	)
	_add_mesh(
		parent, _unit_box, _mat_neon_magenta,
		Vector3(span_w * 0.22, arch_h + 0.05, z_pos + 0.32),
		Vector3(span_w * 0.38, 0.18, 0.14)
	)


# ==============================================================================
# BIOME 6: JUNGLE (ZAROŚNIĘTA DŻUNGLA)
# ==============================================================================

static func _build_jungle(parent: Node3D, seg_len: float, half_road_w: float) -> void:
	var half_z := seg_len * 0.5
	var min_x := half_road_w + 2.5

	for side: float in [-1.0, 1.0]:
		# 1. Tall tropical palm trees & layered jungle canopy trees
		var tree_count := 3
		for t in range(tree_count):
			var tz := -half_z * 0.68 + float(t) * (seg_len * 0.34) + randf_range(-1.3, 1.3)
			var tx := side * randf_range(min_x + 1.5, min_x + 13.5)
			# Ground mound so trunks & canopies sit nicely relative to highway
			var mound_h := randf_range(5.5, 9.5)
			_add_mesh(
				parent, _unit_sphere, _mat_moss_green,
				Vector3(tx, GROUND_Y + mound_h * 0.45, tz),
				Vector3(5.2, mound_h, 5.2)
			)
			if t % 2 == 0:
				_spawn_tropical_palm(parent, Vector3(tx, GROUND_Y + mound_h * 0.8, tz), randf_range(1.0, 1.35))
			else:
				_spawn_jungle_canopy_tree(parent, Vector3(tx, GROUND_Y + mound_h * 0.8, tz), randf_range(1.0, 1.4))

		# 2. Mossy ruined stone temple pillars / arches
		if randf() < 0.85:
			var rz := randf_range(-half_z * 0.55, half_z * 0.55)
			var rx := side * randf_range(min_x + 1.2, min_x + 6.5)
			_spawn_temple_ruin(parent, Vector3(rx, 0.0, rz), side)

		# 3. Giant ferns / bushes & glow-flower accents along the shoulder
		var fern_count := 3
		for f in range(fern_count):
			var fz := -half_z * 0.72 + float(f) * (seg_len * 0.36) + randf_range(-1.1, 1.1)
			var fx := side * (half_road_w + randf_range(0.75, 1.65))
			_spawn_giant_fern(parent, Vector3(fx, 0.0, fz), randf_range(0.85, 1.25))


static func _spawn_tropical_palm(parent: Node3D, base_pos: Vector3, scale_mul: float) -> void:
	var root := Node3D.new()
	root.position = base_pos
	root.rotation_degrees.y = randf_range(0.0, 360.0)
	parent.add_child(root)

	# Curved segmented trunk (3 segments tilting outward)
	var cur_pos := Vector3.ZERO
	var seg_h := 3.4 * scale_mul
	var lean_dir := Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
	for i in range(3):
		var r := (0.48 - float(i) * 0.08) * scale_mul
		var tilt := Vector3(lean_dir.x * float(i + 1) * 14.0, 0.0, lean_dir.z * float(i + 1) * 14.0)
		_add_mesh(
			root, _unit_cyl, _mat_palm_bark,
			cur_pos + Vector3(0.0, seg_h * 0.5, 0.0),
			Vector3(r, seg_h, r),
			tilt
		)
		cur_pos += Vector3(lean_dir.x * 0.65 * scale_mul, seg_h * 0.92, lean_dir.z * 0.65 * scale_mul)

	# Coconuts under crown
	for c in range(3):
		var ang := float(c) * 120.0
		var rad := deg_to_rad(ang)
		_add_mesh(
			root, _unit_sphere, _mat_jungle_bark,
			cur_pos + Vector3(cos(rad) * 0.45 * scale_mul, -0.25 * scale_mul, sin(rad) * 0.45 * scale_mul),
			Vector3(0.45, 0.45, 0.45) * scale_mul
		)

	# Radiating palm fronds (6 drooping blades)
	for f in range(6):
		var yaw := float(f) * 60.0 + randf_range(-8.0, 8.0)
		var frond_mat := _mat_jungle_emerald if f % 2 == 0 else _mat_jungle_lime
		var frond_len := randf_range(3.2, 4.2) * scale_mul
		var rad := deg_to_rad(yaw)
		var offset := Vector3(sin(rad) * frond_len * 0.45, 0.05 * scale_mul, cos(rad) * frond_len * 0.45)
		_add_mesh(
			root, _unit_box, frond_mat,
			cur_pos + offset,
			Vector3(0.85 * scale_mul, 0.14 * scale_mul, frond_len),
			Vector3(24.0, yaw, 0.0)
		)


static func _spawn_jungle_canopy_tree(parent: Node3D, base_pos: Vector3, scale_mul: float) -> void:
	var root := Node3D.new()
	root.position = base_pos
	parent.add_child(root)

	var trunk_h := 9.5 * scale_mul
	_add_mesh(
		root, _unit_cyl, _mat_jungle_bark,
		Vector3(0.0, trunk_h * 0.5, 0.0),
		Vector3(0.95 * scale_mul, trunk_h, 0.95 * scale_mul)
	)

	# Layered broad canopy clusters
	_add_mesh(
		root, _unit_sphere, _mat_jungle_deep,
		Vector3(0.0, trunk_h + 0.5 * scale_mul, 0.0),
		Vector3(6.8, 3.6, 6.8) * scale_mul
	)
	_add_mesh(
		root, _unit_sphere, _mat_jungle_emerald,
		Vector3(1.4 * scale_mul, trunk_h + 1.9 * scale_mul, -0.8 * scale_mul),
		Vector3(4.8, 2.8, 4.8) * scale_mul
	)
	_add_mesh(
		root, _unit_sphere, _mat_jungle_lime,
		Vector3(-1.3 * scale_mul, trunk_h + 2.3 * scale_mul, 0.9 * scale_mul),
		Vector3(4.2, 2.4, 4.2) * scale_mul
	)

	# Hanging vines from canopy
	for v in range(3):
		var vx := randf_range(-2.2, 2.2) * scale_mul
		var vz := randf_range(-2.2, 2.2) * scale_mul
		var vh := randf_range(3.0, 5.2) * scale_mul
		_add_mesh(
			root, _unit_cyl, _mat_vine_green,
			Vector3(vx, trunk_h - vh * 0.45, vz),
			Vector3(0.14 * scale_mul, vh, 0.14 * scale_mul)
		)


static func _spawn_temple_ruin(parent: Node3D, road_level_pos: Vector3, side: float) -> void:
	var root := Node3D.new()
	root.position = road_level_pos
	root.rotation_degrees.y = side * randf_range(-18.0, 18.0)
	parent.add_child(root)

	# Two mossy stone pillars anchored into GROUND_Y
	var pillar_base := GROUND_Y
	var top_above_road := randf_range(4.2, 5.8)
	var pillar_h := top_above_road - pillar_base
	var spacing := 2.6

	for p_sign: float in [-1.0, 1.0]:
		var pz := p_sign * (spacing * 0.5)
		_add_mesh(
			root, _unit_box, _mat_temple_stone,
			Vector3(0.0, pillar_base + pillar_h * 0.5, pz),
			Vector3(1.1, pillar_h, 1.1)
		)
		# Stepped capital near top
		_add_mesh(
			root, _unit_box, _mat_temple_dark,
			Vector3(0.0, top_above_road - 0.35, pz),
			Vector3(1.45, 0.55, 1.45)
		)
		# Moss patch on pillar
		_add_mesh(
			root, _unit_box, _mat_moss_green,
			Vector3(-side * 0.48, top_above_road * 0.45, pz),
			Vector3(0.24, 2.2, 0.85)
		)

	# Cracked stone lintel beam across the two pillars
	_add_mesh(
		root, _unit_box, _mat_temple_stone,
		Vector3(0.0, top_above_road + 0.45, 0.0),
		Vector3(1.4, 0.9, spacing + 1.8),
		Vector3(randf_range(-4.0, 4.0), 0.0, 0.0)
	)
	# Mossy cap on lintel
	_add_mesh(
		root, _unit_box, _mat_moss_green,
		Vector3(0.0, top_above_road + 0.98, 0.0),
		Vector3(1.2, 0.25, spacing + 1.2)
	)

	# Hanging vines & glow-flower accents on the arch
	for v in range(3):
		var vz := randf_range(-spacing * 0.45, spacing * 0.45)
		var vh := randf_range(1.6, 2.8)
		_add_mesh(
			root, _unit_cyl, _mat_vine_green,
			Vector3(-side * 0.55, top_above_road - vh * 0.5, vz),
			Vector3(0.12, vh, 0.12)
		)
		if v != 1:
			var flower_mat := _mat_flower_gold if v == 0 else _mat_flower_magenta
			_add_mesh(
				root, _unit_sphere, flower_mat,
				Vector3(-side * 0.60, top_above_road - vh, vz),
				Vector3(0.32, 0.32, 0.32)
			)


static func _spawn_giant_fern(parent: Node3D, base_pos: Vector3, scale_mul: float) -> void:
	var root := Node3D.new()
	root.position = base_pos
	root.rotation_degrees.y = randf_range(0.0, 360.0)
	parent.add_child(root)

	# Low bush core
	_add_mesh(
		root, _unit_sphere, _mat_jungle_deep,
		Vector3(0.0, 0.35 * scale_mul, 0.0),
		Vector3(1.3, 0.85, 1.3) * scale_mul
	)

	# 5 radiating fern blades
	for i in range(5):
		var yaw := float(i) * 72.0
		var rad := deg_to_rad(yaw)
		var blade_len := 1.45 * scale_mul
		var blade_mat := _mat_jungle_emerald if i % 2 == 0 else _mat_jungle_lime
		_add_mesh(
			root, _unit_box, blade_mat,
			Vector3(sin(rad) * 0.55 * scale_mul, 0.55 * scale_mul, cos(rad) * 0.55 * scale_mul),
			Vector3(0.38 * scale_mul, 0.08 * scale_mul, blade_len),
			Vector3(-32.0, yaw, 0.0)
		)

	# Small glow-flower accent in the fern
	if randf() < 0.70:
		var f_mat := _mat_flower_gold if randf() < 0.6 else _mat_flower_magenta
		_add_mesh(
			root, _unit_sphere, f_mat,
			Vector3(0.15 * scale_mul, 0.82 * scale_mul, 0.1 * scale_mul),
			Vector3(0.28, 0.28, 0.28) * scale_mul
		)


# ==============================================================================
# BIOME 7: CRYSTAL VOID (KRYSZTAŁOWA PUSTKA)
# ==============================================================================

static func _build_crystal_void(parent: Node3D, seg_len: float, half_road_w: float) -> void:
	var half_z := seg_len * 0.5
	var min_x := half_road_w + 2.5

	for side: float in [-1.0, 1.0]:
		# 1. Towering glowing purple & cyan crystal clusters
		var cluster_count := 3
		for c in range(cluster_count):
			var cz := -half_z * 0.68 + float(c) * (seg_len * 0.34) + randf_range(-1.3, 1.3)
			var cx := side * randf_range(min_x + 2.0, min_x + 14.5)
			var is_purple := (c % 2 == 0)
			_spawn_crystal_cluster(parent, Vector3(cx, GROUND_Y, cz), side, is_purple, randf_range(1.0, 1.45))

		# 2. Dark obsidian / lunar craters and jagged ridges
		var crater_z := randf_range(-half_z * 0.55, half_z * 0.55)
		var crater_x := side * randf_range(min_x + 3.5, min_x + 11.0)
		_spawn_lunar_crater(parent, Vector3(crater_x, GROUND_Y, crater_z), randf_range(3.2, 5.0))

		# Jagged obsidian ridge
		var ridge_z := randf_range(-half_z * 0.70, half_z * 0.70)
		var ridge_x := side * randf_range(min_x + 1.0, min_x + 7.5)
		_add_mesh(
			parent, _unit_cone, _mat_obsidian_dark,
			Vector3(ridge_x, GROUND_Y + 4.5, ridge_z),
			Vector3(4.5, 9.5, 6.5),
			Vector3(randf_range(-10.0, 10.0), randf_range(0.0, 60.0), -side * 14.0)
		)

		# 3. Futuristic / alien obelisk or radar/monolith structure
		if randf() < 0.85:
			var mz := randf_range(-half_z * 0.5, half_z * 0.5)
			var mx := side * randf_range(min_x + 3.0, min_x + 9.0)
			if side < 0.0:
				_spawn_alien_obelisk(parent, Vector3(mx, 0.0, mz), side)
			else:
				_spawn_alien_radar_monolith(parent, Vector3(mx, 0.0, mz), side)

		# 4. Small glowing crystal shards along the road shoulder
		var shard_count := 2
		for s in range(shard_count):
			var sz := -half_z * 0.5 + float(s) * (seg_len * 0.5) + randf_range(-1.2, 1.2)
			var sx := side * (half_road_w + 0.72)
			var s_mat := _mat_crystal_purple if s % 2 == 0 else _mat_crystal_cyan
			_add_mesh(
				parent, _unit_hex_prism, s_mat,
				Vector3(sx, 0.65, sz),
				Vector3(0.45, 1.5, 0.45),
				Vector3(randf_range(-12.0, 12.0), randf_range(0.0, 60.0), -side * 16.0)
			)


static func _spawn_crystal_cluster(
	parent: Node3D,
	base_pos: Vector3,
	side: float,
	is_purple: bool,
	scale_mul: float
) -> void:
	var root := Node3D.new()
	root.position = base_pos
	parent.add_child(root)

	# Dark obsidian rocky mound
	_add_mesh(
		root, _unit_sphere, _mat_obsidian_dark,
		Vector3(0.0, 1.5 * scale_mul, 0.0),
		Vector3(5.5, 3.6, 5.5) * scale_mul
	)

	var main_mat := _mat_crystal_purple if is_purple else _mat_crystal_cyan
	var accent_mat := _mat_crystal_cyan if is_purple else _mat_crystal_purple

	# Central towering crystal spire
	var h_main := randf_range(16.0, 24.0) * scale_mul
	var w_main := randf_range(2.2, 3.2) * scale_mul
	_add_mesh(
		root, _unit_hex_prism, main_mat,
		Vector3(0.0, 1.5 * scale_mul + h_main * 0.5, 0.0),
		Vector3(w_main, h_main, w_main),
		Vector3(randf_range(-8.0, 8.0), randf_range(0.0, 60.0), -side * randf_range(4.0, 12.0))
	)

	# 3 surrounding angled crystal shards
	for i in range(3):
		var ang := deg_to_rad(float(i) * 120.0 + randf_range(-15.0, 15.0))
		var sh := randf_range(9.0, 15.0) * scale_mul
		var sw := randf_range(1.4, 2.2) * scale_mul
		var ox := cos(ang) * 1.6 * scale_mul
		var oz := sin(ang) * 1.6 * scale_mul
		var shard_mat := accent_mat if i == 1 else main_mat
		_add_mesh(
			root, _unit_hex_prism, shard_mat,
			Vector3(ox, 1.2 * scale_mul + sh * 0.45, oz),
			Vector3(sw, sh, sw),
			Vector3(sin(ang) * 22.0, randf_range(0.0, 45.0), -cos(ang) * 22.0)
		)


static func _spawn_lunar_crater(parent: Node3D, base_pos: Vector3, radius: float) -> void:
	var root := Node3D.new()
	root.position = base_pos
	parent.add_child(root)

	# Glowing crater core disc
	_add_mesh(
		root, _unit_cyl, _mat_void_indigo,
		Vector3(0.0, 0.15, 0.0),
		Vector3(radius * 1.5, 0.25, radius * 1.5)
	)
	# 6 low-poly rim segments forming the crater wall
	for i in range(6):
		var ang := deg_to_rad(float(i) * 60.0)
		var rx := cos(ang) * radius * 0.95
		var rz := sin(ang) * radius * 0.95
		_add_mesh(
			root, _unit_box, _mat_regolith_slate,
			Vector3(rx, 0.65, rz),
			Vector3(radius * 0.72, 1.35, radius * 0.48),
			Vector3(0.0, -float(i) * 60.0, 18.0)
		)


static func _spawn_alien_obelisk(parent: Node3D, road_level_pos: Vector3, side: float) -> void:
	var root := Node3D.new()
	root.position = road_level_pos
	parent.add_child(root)

	# Pedestal anchored down to GROUND_Y
	var total_h := -GROUND_Y + 7.5
	_add_mesh(
		root, _unit_hex_prism, _mat_obsidian_dark,
		Vector3(0.0, GROUND_Y + total_h * 0.5, 0.0),
		Vector3(2.2, total_h, 2.2)
	)
	# Glowing purple energy rings around obelisk
	for y_off: float in [2.2, 4.4]:
		_add_mesh(
			root, _unit_box, _mat_crystal_purple,
			Vector3(0.0, y_off, 0.0),
			Vector3(1.6, 0.24, 1.6),
			Vector3(0.0, 45.0, 0.0)
		)
	# Floating crystal diamond above apex
	_add_mesh(
		root, _unit_box, _mat_crystal_core,
		Vector3(-side * 0.05, 8.8, 0.0),
		Vector3(1.05, 1.05, 1.05),
		Vector3(45.0, 25.0, 45.0)
	)


static func _spawn_alien_radar_monolith(parent: Node3D, road_level_pos: Vector3, side: float) -> void:
	var root := Node3D.new()
	root.position = road_level_pos
	parent.add_child(root)

	# Metallic alien pylon anchored to GROUND_Y
	var mast_h := -GROUND_Y + 5.8
	_add_mesh(
		root, _unit_cyl, _mat_alien_metal,
		Vector3(0.0, GROUND_Y + mast_h * 0.5, 0.0),
		Vector3(0.95, mast_h, 0.95)
	)

	# Angled radar dish facing skyward/highway
	var dish_pos := Vector3(0.0, 6.0, 0.0)
	var dish_rot := Vector3(-22.0, side * -35.0, side * 18.0)
	_add_mesh(
		root, _unit_cyl, _mat_regolith_slate,
		dish_pos,
		Vector3(3.4, 0.35, 3.4),
		dish_rot
	)
	# Glowing cyan emitter ring & tip
	_add_mesh(
		root, _unit_cyl, _mat_crystal_cyan,
		dish_pos + Vector3(-side * 0.35, 0.65, 0.0),
		Vector3(0.28, 1.6, 0.28),
		dish_rot
	)
	_add_mesh(
		root, _unit_sphere, _mat_crystal_cyan,
		dish_pos + Vector3(-side * 0.55, 1.35, 0.0),
		Vector3(0.55, 0.55, 0.55)
	)
