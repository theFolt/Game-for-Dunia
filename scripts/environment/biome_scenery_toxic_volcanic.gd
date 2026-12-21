class_name BiomeSceneryToxicVolcanic
extends RefCounted
## Procedural low-poly 3D scenery builder for Toxic Wasteland (biome_id == 3)
## and Volcanic Hellscape (biome_id == 4), optimized for Godot 4.3 Mobile renderer.
## All meshes and StandardMaterial3D resources are cached statically and shared.

const GROUND_Y := -15.1
const SHOULDER_LEDGE_Y := -0.45

static var _cache_ready: bool = false

# Cached primitive meshes
static var _mesh_box: BoxMesh
static var _mesh_cyl: CylinderMesh
static var _mesh_hex_spire: CylinderMesh
static var _mesh_cone: CylinderMesh
static var _mesh_sphere_low: SphereMesh

# Cached Toxic Wasteland materials (biome_id == 3)
static var _mat_acid_glow: StandardMaterial3D
static var _mat_acid_deep: StandardMaterial3D
static var _mat_sludge_rim: StandardMaterial3D
static var _mat_metal_dark: StandardMaterial3D
static var _mat_metal_rust: StandardMaterial3D
static var _mat_pipe_olive: StandardMaterial3D
static var _mat_hazard_band: StandardMaterial3D
static var _mat_barrel_yellow: StandardMaterial3D
static var _mat_barrel_dark: StandardMaterial3D
static var _mat_dead_wood: StandardMaterial3D
static var _mat_catwalk_grate: StandardMaterial3D
static var _mat_smoke_toxic: StandardMaterial3D

# Cached Volcanic Hellscape materials (biome_id == 4)
static var _mat_lava_bright: StandardMaterial3D
static var _mat_lava_deep: StandardMaterial3D
static var _mat_obsidian: StandardMaterial3D
static var _mat_basalt: StandardMaterial3D
static var _mat_charred_ruin: StandardMaterial3D
static var _mat_ember_crust: StandardMaterial3D
static var _mat_smoke_ash: StandardMaterial3D


static func _ensure_cache() -> void:
	if _cache_ready:
		return

	_mesh_box = BoxMesh.new()
	_mesh_box.size = Vector3.ONE

	_mesh_cyl = CylinderMesh.new()
	_mesh_cyl.top_radius = 0.5
	_mesh_cyl.bottom_radius = 0.5
	_mesh_cyl.height = 1.0
	_mesh_cyl.radial_segments = 10
	_mesh_cyl.rings = 1

	_mesh_hex_spire = CylinderMesh.new()
	_mesh_hex_spire.top_radius = 0.08
	_mesh_hex_spire.bottom_radius = 0.5
	_mesh_hex_spire.height = 1.0
	_mesh_hex_spire.radial_segments = 6
	_mesh_hex_spire.rings = 1

	_mesh_cone = CylinderMesh.new()
	_mesh_cone.top_radius = 0.18
	_mesh_cone.bottom_radius = 0.55
	_mesh_cone.height = 1.0
	_mesh_cone.radial_segments = 8
	_mesh_cone.rings = 1

	_mesh_sphere_low = SphereMesh.new()
	_mesh_sphere_low.radius = 0.5
	_mesh_sphere_low.height = 1.0
	_mesh_sphere_low.radial_segments = 8
	_mesh_sphere_low.rings = 4

	# Toxic Wasteland materials
	_mat_acid_glow = _make_emissive_mat(
		Color(0.20, 0.94, 0.14), 0.16, 0.05, Color(0.25, 1.0, 0.15), 1.55
	)
	_mat_acid_deep = _make_emissive_mat(
		Color(0.08, 0.36, 0.06), 0.28, 0.05, Color(0.12, 0.65, 0.08), 0.75
	)
	_mat_sludge_rim = _make_mat(Color(0.12, 0.15, 0.10), 0.92, 0.05)
	_mat_metal_dark = _make_mat(Color(0.16, 0.18, 0.17), 0.62, 0.58)
	_mat_metal_rust = _make_mat(Color(0.25, 0.21, 0.16), 0.75, 0.42)
	_mat_pipe_olive = _make_mat(Color(0.20, 0.27, 0.18), 0.58, 0.48)
	_mat_hazard_band = _make_emissive_mat(
		Color(0.32, 0.96, 0.20), 0.40, 0.10, Color(0.28, 1.0, 0.18), 1.25
	)
	_mat_barrel_yellow = _make_mat(Color(0.84, 0.68, 0.10), 0.55, 0.25)
	_mat_barrel_dark = _make_mat(Color(0.14, 0.16, 0.14), 0.65, 0.40)
	_mat_dead_wood = _make_mat(Color(0.13, 0.11, 0.10), 0.95, 0.0)
	_mat_catwalk_grate = _make_mat(Color(0.22, 0.24, 0.21), 0.68, 0.55)
	_mat_smoke_toxic = _make_emissive_mat(
		Color(0.42, 0.96, 0.30, 0.56), 0.35, 0.0, Color(0.28, 1.0, 0.18), 0.75
	)
	_mat_smoke_toxic.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Volcanic Hellscape materials
	_mat_lava_bright = _make_emissive_mat(
		Color(1.0, 0.46, 0.06), 0.20, 0.0, Color(1.0, 0.38, 0.04), 1.85
	)
	_mat_lava_deep = _make_emissive_mat(
		Color(0.75, 0.16, 0.02), 0.35, 0.05, Color(0.92, 0.20, 0.02), 1.15
	)
	_mat_obsidian = _make_mat(Color(0.06, 0.05, 0.08), 0.22, 0.45)
	_mat_basalt = _make_mat(Color(0.15, 0.12, 0.13), 0.88, 0.12)
	_mat_charred_ruin = _make_mat(Color(0.19, 0.16, 0.16), 0.92, 0.08)
	_mat_ember_crust = _make_emissive_mat(
		Color(0.14, 0.09, 0.08), 0.65, 0.18, Color(0.95, 0.25, 0.03), 0.65
	)
	_mat_smoke_ash = _make_mat(Color(0.20, 0.17, 0.18, 0.62), 0.95, 0.0)
	_mat_smoke_ash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_cache_ready = true


static func build_props(parent: Node3D, biome_id: int, seg_len: float, half_road_w: float) -> void:
	if parent == null:
		return
	if biome_id != 3 and biome_id != 4:
		return

	_ensure_cache()

	var safe_x := half_road_w + 2.2
	var half_z := seg_len * 0.5

	if biome_id == 3:
		_build_toxic_wasteland(parent, seg_len, half_z, safe_x)
	else:
		_build_volcanic_hellscape(parent, seg_len, half_z, safe_x)


static func _build_toxic_wasteland(parent: Node3D, seg_len: float, half_z: float, safe_x: float) -> void:
	for side: float in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"

		# 1. Glowing neon-green acid pools / sludge lakes on ground flank
		var pool_w := randf_range(7.5, 11.5)
		var pool_d := clampf(seg_len * randf_range(0.55, 0.82), 4.0, seg_len - 1.2)
		var pool_x := side * (safe_x + pool_w * 0.5 + randf_range(2.5, 7.5))
		var pool_z := randf_range(-half_z + pool_d * 0.5 + 0.3, half_z - pool_d * 0.5 - 0.3)

		_spawn_mesh(
			parent,
			"AcidRim_%s" % tag,
			_mesh_cyl,
			_mat_sludge_rim,
			Vector3(pool_x, GROUND_Y + 0.08, pool_z),
			Vector3(pool_w + 1.4, 0.22, pool_d + 1.4)
		)
		_spawn_mesh(
			parent,
			"AcidPool_%s" % tag,
			_mesh_cyl,
			_mat_acid_glow,
			Vector3(pool_x, GROUND_Y + 0.16, pool_z),
			Vector3(pool_w, 0.16, pool_d)
		)
		# Inner deep acid core + bubbling toxic domes
		_spawn_mesh(
			parent,
			"AcidCore_%s" % tag,
			_mesh_cyl,
			_mat_acid_deep,
			Vector3(pool_x + side * 0.6, GROUND_Y + 0.20, pool_z),
			Vector3(pool_w * 0.55, 0.14, pool_d * 0.55)
		)
		for b in range(3):
			var bx := pool_x + randf_range(-pool_w * 0.3, pool_w * 0.3)
			var bz := pool_z + randf_range(-pool_d * 0.3, pool_d * 0.3)
			var br := randf_range(0.45, 0.95)
			_spawn_mesh(
				parent,
				"AcidBubble_%s_%d" % [tag, b],
				_mesh_sphere_low,
				_mat_acid_glow,
				Vector3(bx, GROUND_Y + 0.24, bz),
				Vector3(br, br * 0.55, br)
			)

		# 2. Industrial chemical silos with glowing green hazard bands & side pipes
		var silo_r := randf_range(2.6, 3.6)
		var silo_h := randf_range(18.0, 24.0)
		var silo_x := side * (safe_x + silo_r + randf_range(4.5, 9.0))
		var silo_z := randf_range(-half_z + silo_r + 0.8, half_z - silo_r - 0.8)
		var silo_mat := _mat_metal_dark if randf() < 0.6 else _mat_metal_rust

		_spawn_mesh(
			parent,
			"ChemSilo_%s" % tag,
			_mesh_cyl,
			silo_mat,
			Vector3(silo_x, GROUND_Y + silo_h * 0.5, silo_z),
			Vector3(silo_r * 2.0, silo_h, silo_r * 2.0)
		)
		# Silo dome cap
		_spawn_mesh(
			parent,
			"ChemSiloCap_%s" % tag,
			_mesh_sphere_low,
			_mat_metal_dark,
			Vector3(silo_x, GROUND_Y + silo_h, silo_z),
			Vector3(silo_r * 1.9, silo_r * 0.85, silo_r * 1.9)
		)
		# Glowing green hazard bands around the silo
		for band_idx in range(2):
			var band_y := GROUND_Y + silo_h * (0.62 if band_idx == 0 else 0.86)
			_spawn_mesh(
				parent,
				"SiloHazardBand_%s_%d" % [tag, band_idx],
				_mesh_cyl,
				_mat_hazard_band,
				Vector3(silo_x, band_y, silo_z),
				Vector3(silo_r * 2.08, 0.55, silo_r * 2.08)
			)

		# Elevated side pipe rack running parallel to highway & branching to silo
		var pipe_x := side * (safe_x + randf_range(1.4, 2.6))
		var pipe_y := randf_range(1.2, 2.8)
		var pipe_len := clampf(seg_len * 0.88, 4.0, seg_len - 0.6)
		_spawn_mesh(
			parent,
			"SidePipeMain_%s" % tag,
			_mesh_cyl,
			_mat_pipe_olive,
			Vector3(pipe_x, pipe_y, 0.0),
			Vector3(0.55, pipe_len, 0.55),
			Vector3(90.0, 0.0, 0.0)
		)
		_spawn_mesh(
			parent,
			"SidePipeSub_%s" % tag,
			_mesh_cyl,
			_mat_metal_rust,
			Vector3(pipe_x + side * 0.65, pipe_y - 0.55, 0.0),
			Vector3(0.36, pipe_len, 0.36),
			Vector3(90.0, 0.0, 0.0)
		)
		# Pipe glowing junction ring + vertical support strut down to ground
		_spawn_mesh(
			parent,
			"PipeValve_%s" % tag,
			_mesh_cyl,
			_mat_hazard_band,
			Vector3(pipe_x, pipe_y, randf_range(-half_z * 0.4, half_z * 0.4)),
			Vector3(0.72, 0.45, 0.72),
			Vector3(90.0, 0.0, 0.0)
		)
		var strut_z := randf_range(-half_z * 0.4, half_z * 0.4)
		var strut_h := pipe_y - GROUND_Y
		_spawn_mesh(
			parent,
			"PipeStrut_%s" % tag,
			_mesh_box,
			_mat_metal_dark,
			Vector3(pipe_x, GROUND_Y + strut_h * 0.5, strut_z),
			Vector3(0.45, strut_h, 0.45)
		)
		# Cross-pipe connecting side pipe rack toward the chemical silo
		var cross_dx := absf(silo_x - pipe_x)
		if cross_dx > 0.8:
			_spawn_mesh(
				parent,
				"CrossPipe_%s" % tag,
				_mesh_cyl,
				_mat_pipe_olive,
				Vector3((pipe_x + silo_x) * 0.5, pipe_y, silo_z),
				Vector3(0.42, cross_dx, 0.42),
				Vector3(0.0, 0.0, 90.0)
			)

		# 3. Hazard barrels stacked outside the guardrails on a shoulder catwalk ledge
		var ledge_x := side * (safe_x + 0.85)
		var ledge_z := randf_range(-half_z + 2.5, half_z - 2.5)
		_spawn_mesh(
			parent,
			"ShoulderLedge_%s" % tag,
			_mesh_box,
			_mat_metal_dark,
			Vector3(ledge_x, SHOULDER_LEDGE_Y, ledge_z),
			Vector3(2.1, 0.3, 3.2)
		)
		var barrel_r := 0.34
		var barrel_h := 0.88
		var barrel_base_y := SHOULDER_LEDGE_Y + 0.15
		# Bottom pair of barrels
		for bi in range(2):
			var bx := ledge_x + (bi - 0.5) * 0.78
			var bz := ledge_z + randf_range(-0.35, 0.35)
			var bmat := _mat_barrel_yellow if bi == 0 else _mat_barrel_dark
			_spawn_mesh(
				parent,
				"Barrel_%s_%d" % [tag, bi],
				_mesh_cyl,
				bmat,
				Vector3(bx, barrel_base_y + barrel_h * 0.5, bz),
				Vector3(barrel_r * 2.0, barrel_h, barrel_r * 2.0)
			)
			_spawn_mesh(
				parent,
				"BarrelBand_%s_%d" % [tag, bi],
				_mesh_cyl,
				_mat_hazard_band,
				Vector3(bx, barrel_base_y + barrel_h * 0.55, bz),
				Vector3(barrel_r * 2.08, 0.14, barrel_r * 2.08)
			)
		# Top stacked barrel + spilled acid puddle
		_spawn_mesh(
			parent,
			"BarrelTop_%s" % tag,
			_mesh_cyl,
			_mat_barrel_yellow,
			Vector3(ledge_x, barrel_base_y + barrel_h * 1.45, ledge_z),
			Vector3(barrel_r * 1.95, barrel_h, barrel_r * 1.95),
			Vector3(0.0, 0.0, side * 6.0)
		)
		_spawn_mesh(
			parent,
			"BarrelSpill_%s" % tag,
			_mesh_cyl,
			_mat_acid_glow,
			Vector3(ledge_x - side * 0.3, barrel_base_y + 0.03, ledge_z + 0.75),
			Vector3(1.1, 0.05, 1.1)
		)

		# 4. Dead twisted dark trees outside the guardrails
		var tree_x := side * (safe_x + randf_range(2.2, 4.8))
		var tree_z := -ledge_z * 0.75
		if absf(tree_z - ledge_z) < 2.2:
			tree_z = clampf(ledge_z + 3.4, -half_z + 1.5, half_z - 1.5)
		var tree_h := randf_range(16.0, 20.5)
		var lean_z := randf_range(-10.0, 10.0)
		_spawn_mesh(
			parent,
			"DeadTreeTrunk_%s" % tag,
			_mesh_cone,
			_mat_dead_wood,
			Vector3(tree_x, GROUND_Y + tree_h * 0.5, tree_z),
			Vector3(1.15, tree_h, 1.15),
			Vector3(lean_z, randf_range(0.0, 180.0), side * randf_range(4.0, 12.0))
		)
		# Twisted crooked branches near road height
		var branch_base_y := GROUND_Y + tree_h * 0.85
		for br in range(3):
			var br_len := randf_range(2.4, 4.0)
			var br_yaw := float(br) * 115.0 + randf_range(-20.0, 20.0)
			var br_tilt := randf_range(38.0, 62.0)
			_spawn_mesh(
				parent,
				"DeadTreeBranch_%s_%d" % [tag, br],
				_mesh_cone,
				_mat_dead_wood,
				Vector3(tree_x + side * 0.6, branch_base_y + float(br) * 0.55, tree_z),
				Vector3(0.42, br_len, 0.42),
				Vector3(br_tilt, br_yaw, side * 28.0)
			)

		# 5. Glowing green hazmat drum cluster near the flank/pool rim
		_spawn_hazmat_drum_cluster(parent, side, half_z, safe_x, tag)

		# 6. Broken industrial catwalks & sheared dangling pipes
		if randf() < 0.75:
			_spawn_broken_catwalk(parent, side, half_z, safe_x, tag)

		# 7. Bubbling acid vents near the shoulder/flank
		_spawn_acid_vent(parent, side, half_z, safe_x, tag)


static func _spawn_hazmat_drum_cluster(parent: Node3D, side: float, half_z: float, safe_x: float, tag: String) -> void:
	var drum_x := side * (safe_x + randf_range(1.8, 3.6))
	var drum_z := randf_range(-half_z * 0.65, half_z * 0.65)
	var drum_r := 0.42
	var drum_h := 1.15
	# Standing glowing green hazmat drum
	_spawn_mesh(
		parent, "HazmatDrum_%s_0" % tag, _mesh_cyl, _mat_barrel_dark,
		Vector3(drum_x, GROUND_Y + drum_h * 0.5, drum_z),
		Vector3(drum_r * 2.0, drum_h, drum_r * 2.0)
	)
	_spawn_mesh(
		parent, "HazmatDrumGlow_%s_0" % tag, _mesh_cyl, _mat_acid_glow,
		Vector3(drum_x, GROUND_Y + drum_h * 0.55, drum_z),
		Vector3(drum_r * 2.1, 0.24, drum_r * 2.1)
	)
	# Tipped leaking drum + glowing ooze puddle
	_spawn_mesh(
		parent, "HazmatDrumTipped_%s" % tag, _mesh_cyl, _mat_barrel_yellow,
		Vector3(drum_x + side * 0.85, GROUND_Y + drum_r, drum_z + 0.65),
		Vector3(drum_r * 1.9, drum_h, drum_r * 1.9),
		Vector3(78.0, randf_range(0.0, 60.0), side * 12.0)
	)
	_spawn_mesh(
		parent, "HazmatOoze_%s" % tag, _mesh_cyl, _mat_acid_glow,
		Vector3(drum_x + side * 1.1, GROUND_Y + 0.06, drum_z + 1.1),
		Vector3(2.2, 0.08, 1.8)
	)


static func _spawn_broken_catwalk(parent: Node3D, side: float, half_z: float, safe_x: float, tag: String) -> void:
	var cw_x := side * (safe_x + randf_range(2.6, 4.4))
	var cw_z := randf_range(-half_z * 0.45, half_z * 0.45)
	var cw_y := randf_range(-1.4, 0.2)
	var cw_len := randf_range(5.2, 7.6)
	var tilt_x := randf_range(-12.0, 12.0)
	var tilt_z := side * randf_range(4.0, 14.0)

	# Tilted grating deck
	_spawn_mesh(
		parent, "CatwalkDeck_%s" % tag, _mesh_box, _mat_catwalk_grate,
		Vector3(cw_x, cw_y, cw_z),
		Vector3(2.2, 0.18, cw_len),
		Vector3(tilt_x, 0.0, tilt_z)
	)
	# Support legs down to ground
	for leg_i in range(2):
		var lz := cw_z + (-1.0 if leg_i == 0 else 1.0) * (cw_len * 0.36)
		var leg_h := cw_y - GROUND_Y
		_spawn_mesh(
			parent, "CatwalkLeg_%s_%d" % [tag, leg_i], _mesh_box, _mat_metal_rust,
			Vector3(cw_x, GROUND_Y + leg_h * 0.5, lz),
			Vector3(0.28, leg_h, 0.28)
		)
	# Broken guardrail posts along inner edge
	for post_i in range(3):
		var pz := cw_z + (float(post_i) - 1.0) * (cw_len * 0.34)
		_spawn_mesh(
			parent, "CatwalkPost_%s_%d" % [tag, post_i], _mesh_box, _mat_metal_dark,
			Vector3(cw_x - side * 0.95, cw_y + 0.55, pz),
			Vector3(0.10, 1.05, 0.10),
			Vector3(tilt_x, 0.0, tilt_z + side * randf_range(-8.0, 8.0))
		)
	# Sheared dangling industrial pipe underneath
	_spawn_mesh(
		parent, "CatwalkPipe_%s" % tag, _mesh_cyl, _mat_pipe_olive,
		Vector3(cw_x + side * 0.55, cw_y - 0.65, cw_z + 0.4),
		Vector3(0.42, cw_len * 0.68, 0.42),
		Vector3(90.0 + tilt_x * 1.4, 0.0, tilt_z)
	)


static func _spawn_acid_vent(parent: Node3D, side: float, half_z: float, safe_x: float, tag: String) -> void:
	var vent_x := side * (safe_x + randf_range(1.4, 3.0))
	var vent_z := randf_range(-half_z * 0.72, half_z * 0.72)
	var vent_h := -GROUND_Y + randf_range(-0.4, 0.4)
	_spawn_mesh(
		parent, "AcidVentCone_%s" % tag, _mesh_cone, _mat_sludge_rim,
		Vector3(vent_x, GROUND_Y + vent_h * 0.5, vent_z),
		Vector3(2.4, vent_h, 2.4)
	)
	var top_y := GROUND_Y + vent_h
	_spawn_mesh(
		parent, "AcidVentPool_%s" % tag, _mesh_cyl, _mat_acid_glow,
		Vector3(vent_x, top_y + 0.04, vent_z),
		Vector3(0.95, 0.16, 0.95)
	)
	# Rising glowing acid bubbles & toxic vapor puffs
	for b in range(3):
		var by := top_y + 0.45 + float(b) * 0.72
		var br := 0.46 - float(b) * 0.07
		var bmat := _mat_acid_glow if b == 0 else _mat_smoke_toxic
		_spawn_mesh(
			parent, "AcidVentBubble_%s_%d" % [tag, b], _mesh_sphere_low, bmat,
			Vector3(vent_x + randf_range(-0.32, 0.32), by, vent_z + randf_range(-0.32, 0.32)),
			Vector3(br, br * 0.9, br)
		)


static func _build_volcanic_hellscape(parent: Node3D, seg_len: float, half_z: float, safe_x: float) -> void:
	for side: float in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"

		# 1. Glowing molten lava rivers / magma pools flanking the highway
		var river_w := randf_range(7.0, 10.5)
		var river_d := clampf(seg_len * 0.94, 4.0, seg_len - 0.3)
		var river_x := side * (safe_x + river_w * 0.5 + randf_range(3.2, 6.5))

		_spawn_mesh(
			parent,
			"LavaRiverDeep_%s" % tag,
			_mesh_box,
			_mat_lava_deep,
			Vector3(river_x, GROUND_Y + 0.10, 0.0),
			Vector3(river_w, 0.18, river_d)
		)
		_spawn_mesh(
			parent,
			"LavaRiverBright_%s" % tag,
			_mesh_box,
			_mat_lava_bright,
			Vector3(river_x + side * randf_range(-0.8, 0.8), GROUND_Y + 0.16, 0.0),
			Vector3(river_w * 0.48, 0.14, river_d)
		)
		# Floating cooling basalt crust slabs in the lava river
		for c in range(2):
			var cz := randf_range(-half_z + 2.5, half_z - 2.5)
			var cx := river_x + randf_range(-river_w * 0.28, river_w * 0.28)
			_spawn_mesh(
				parent,
				"LavaCrust_%s_%d" % [tag, c],
				_mesh_box,
				_mat_ember_crust,
				Vector3(cx, GROUND_Y + 0.26, cz),
				Vector3(randf_range(1.8, 3.0), 0.32, randf_range(2.0, 3.8)),
				Vector3(0.0, randf_range(0.0, 45.0), 0.0)
			)

		# 2. Jagged obsidian/basalt spires & volcanic rock formations
		var cluster_x := side * (safe_x + randf_range(4.0, 8.5))
		var cluster_z := randf_range(-half_z + 3.2, half_z - 3.2)
		for s in range(4):
			var spire_h := randf_range(18.0, 29.0) if s < 2 else randf_range(12.0, 19.0)
			var spire_w := randf_range(2.2, 4.2)
			var sx := cluster_x + randf_range(-2.6, 2.6)
			sx = side * maxf(absf(sx), safe_x + spire_w * 0.5)
			var sz := clampf(cluster_z + randf_range(-2.8, 2.8), -half_z + 1.5, half_z - 1.5)
			var spire_mat := _mat_obsidian if (s % 2 == 0) else _mat_basalt
			_spawn_mesh(
				parent,
				"ObsidianSpire_%s_%d" % [tag, s],
				_mesh_hex_spire,
				spire_mat,
				Vector3(sx, GROUND_Y + spire_h * 0.5, sz),
				Vector3(spire_w, spire_h, spire_w),
				Vector3(randf_range(-14.0, 14.0), randf_range(0.0, 180.0), side * randf_range(-18.0, 16.0))
			)

		# 3. Glowing magma vents near the shoulders
		var vent_x := side * (safe_x + randf_range(1.2, 2.5))
		var vent_z := randf_range(-half_z + 2.2, half_z - 2.2)
		var vent_col_h := -GROUND_Y - 0.1
		_spawn_mesh(
			parent,
			"MagmaVentBase_%s" % tag,
			_mesh_cone,
			_mat_basalt,
			Vector3(vent_x, GROUND_Y + vent_col_h * 0.5, vent_z),
			Vector3(2.8, vent_col_h, 2.8)
		)
		_spawn_mesh(
			parent,
			"MagmaVentCore_%s" % tag,
			_mesh_cyl,
			_mat_lava_bright,
			Vector3(vent_x, -0.15, vent_z),
			Vector3(0.95, 0.35, 0.95)
		)
		# Floating glowing ember chunks & rising volcanic ash smoke puffs above the basalt vent
		for e in range(2):
			_spawn_mesh(
				parent,
				"VentEmber_%s_%d" % [tag, e],
				_mesh_box,
				_mat_lava_bright,
				Vector3(vent_x + randf_range(-0.4, 0.4), 0.75 + float(e) * 0.85, vent_z + randf_range(-0.4, 0.4)),
				Vector3(0.28, 0.28, 0.28),
				Vector3(randf_range(0.0, 45.0), randf_range(0.0, 45.0), randf_range(0.0, 45.0))
			)
		for sm in range(3):
			var sm_r := 0.85 + float(sm) * 0.42
			_spawn_mesh(
				parent,
				"VentSmoke_%s_%d" % [tag, sm],
				_mesh_sphere_low,
				_mat_smoke_ash,
				Vector3(vent_x + randf_range(-0.35, 0.35), 1.1 + float(sm) * 1.15, vent_z + randf_range(-0.35, 0.35)),
				Vector3(sm_r, sm_r * 0.78, sm_r)
			)

		# 4. Charred ruins near the shoulders (broken pillars & scorched slabs)
		var ruin_x := side * (safe_x + randf_range(1.1, 2.4))
		var ruin_z := -vent_z * 0.8
		if absf(ruin_z - vent_z) < 2.5:
			ruin_z = clampf(vent_z + 3.6, -half_z + 1.5, half_z - 1.5)
		var ruin_h := -GROUND_Y + randf_range(1.4, 3.2)
		_spawn_mesh(
			parent,
			"CharredPillar_%s" % tag,
			_mesh_box,
			_mat_charred_ruin,
			Vector3(ruin_x, GROUND_Y + ruin_h * 0.5, ruin_z),
			Vector3(1.15, ruin_h, 1.15),
			Vector3(randf_range(-6.0, 6.0), randf_range(-15.0, 15.0), side * randf_range(4.0, 12.0))
		)
		_spawn_mesh(
			parent,
			"CharredWall_%s" % tag,
			_mesh_box,
			_mat_ember_crust,
			Vector3(ruin_x + side * 0.9, GROUND_Y + (-GROUND_Y + 1.1) * 0.5, ruin_z + 0.8),
			Vector3(0.65, -GROUND_Y + 1.1, 2.2),
			Vector3(0.0, randf_range(-20.0, 20.0), side * -8.0)
		)

		# 5. Glowing magma fissures/cracks on the flanks
		_spawn_magma_fissures(parent, side, half_z, safe_x, tag)

		# 6. Obsidian rock arches/pillars
		if randf() < 0.60:
			_spawn_obsidian_arch(parent, side, half_z, safe_x, tag)


static func _spawn_magma_fissures(parent: Node3D, side: float, half_z: float, safe_x: float, tag: String) -> void:
	for f in range(3):
		var fx := side * (safe_x + randf_range(1.6, 5.5))
		var fz := -half_z * 0.65 + float(f) * (half_z * 0.65) + randf_range(-1.0, 1.0)
		var f_len := randf_range(3.2, 5.5)
		var f_yaw := randf_range(-42.0, 42.0)
		_spawn_mesh(
			parent, "MagmaFissureRim_%s_%d" % [tag, f], _mesh_box, _mat_basalt,
			Vector3(fx, GROUND_Y + 0.14, fz),
			Vector3(1.15, 0.28, f_len + 0.6),
			Vector3(0.0, f_yaw, 0.0)
		)
		_spawn_mesh(
			parent, "MagmaFissureCore_%s_%d" % [tag, f], _mesh_box, _mat_lava_bright,
			Vector3(fx, GROUND_Y + 0.22, fz),
			Vector3(0.42, 0.22, f_len),
			Vector3(0.0, f_yaw, 0.0)
		)


static func _spawn_obsidian_arch(parent: Node3D, side: float, half_z: float, safe_x: float, tag: String) -> void:
	var arch_x := side * (safe_x + randf_range(5.0, 10.5))
	var arch_z := randf_range(-half_z * 0.45, half_z * 0.45)
	var arch_h := randf_range(17.5, 22.5)
	var span_z := randf_range(4.8, 6.8)

	for end_dir: float in [-1.0, 1.0]:
		var pz := arch_z + end_dir * (span_z * 0.5)
		_spawn_mesh(
			parent, "ObsidianArchPillar_%s_%s" % [tag, "F" if end_dir > 0.0 else "B"],
			_mesh_hex_spire, _mat_obsidian,
			Vector3(arch_x, GROUND_Y + arch_h * 0.5, pz),
			Vector3(3.2, arch_h, 3.2),
			Vector3(end_dir * -6.0, randf_range(0.0, 45.0), side * 5.0)
		)
	_spawn_mesh(
		parent, "ObsidianArchSpan_%s" % tag, _mesh_box, _mat_obsidian,
		Vector3(arch_x, GROUND_Y + arch_h * 0.94, arch_z),
		Vector3(2.8, 2.2, span_z + 2.6),
		Vector3(0.0, 0.0, side * 6.0)
	)
	_spawn_mesh(
		parent, "ObsidianArchEmber_%s" % tag, _mesh_box, _mat_ember_crust,
		Vector3(arch_x, GROUND_Y + arch_h * 0.94 + 1.15, arch_z),
		Vector3(2.2, 0.9, span_z + 1.6),
		Vector3(0.0, 0.0, side * 6.0)
	)


static func _spawn_mesh(
	parent: Node3D,
	node_name: String,
	mesh_res: Mesh,
	mat: Material,
	pos: Vector3,
	scl: Vector3,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh_res
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = scl
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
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
