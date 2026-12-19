class_name PowerUpCrate
extends Node3D
## Tactical lane supply crate, shootable airdrop, specialist token, lane zone/puddle, and 3D weapon pickup:
## - TRIPLE_SHOT: 3-way spread fire
## - PIERCING: shots pierce through up to 3 zombies
## - SHIELD: absorbs the next 2 soldier losses
## - AIRDROP: shootable supply drop granting Gold Magnet, Fire Fever, or Shield
## - SPECIALIST: Medic (+1 shield), Sapper (2x barrel/barricade dmg), Scout (+25% range)
## - BOOST_ZONE: speed/fire-rate boost pad on the lane
## - BIOME_PUDDLE: toxic/lava/ice lane hazard
## - WEAPON_PICKUP: rotating 3D weapon model (1=Strzelba, 2=Laser, 3=Granatnik, 4=Łuk Elektryczny, 5=Minigun)

enum PowerUpType {
	TRIPLE_SHOT = 0,
	PIERCING = 1,
	SHIELD = 2,
	AIRDROP = 3,
	SPECIALIST = 4,
	BOOST_ZONE = 5,
	BIOME_PUDDLE = 6,
	WEAPON_PICKUP = 7,
}

enum AirdropReward {
	GOLD_MAGNET = 0,
	FIRE_FEVER = 1,
	SHIELD = 2,
}

enum SpecialistType {
	MEDIC = 0,
	SAPPER = 1,
	SCOUT = 2,
}

enum PuddleKind {
	TOXIC = 0,
	LAVA = 1,
	ICE = 2,
}

@export var collect_radius: float = 1.35
@export var hit_radius: float = 1.15
@export var zone_half_width: float = 1.55
@export var zone_half_length: float = 2.20

var powerup_type: PowerUpType = PowerUpType.TRIPLE_SHOT
var airdrop_reward: AirdropReward = AirdropReward.GOLD_MAGNET
var specialist_type: SpecialistType = SpecialistType.MEDIC
var puddle_kind: PuddleKind = PuddleKind.TOXIC
var weapon_id: int = 1

var is_shootable: bool = false
var is_hazard: bool = false
var is_zone: bool = false
var max_hp: float = 1.0
var hp: float = 1.0
var collected: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _bob_phase: float = 0.0
var _pulse_timer: float = 0.0
var _base_box_mesh: Mesh
var _chute_mesh: MeshInstance3D

# Upgraded 3D sub-groups
var _boost_group: Node3D
var _boost_chevrons: Array[Node3D] = []
var _boost_pad_mesh: MeshInstance3D

var _puddle_group: Node3D
var _puddle_built_kind: int = -1
var _toxic_bubbles: Array[Dictionary] = []
var _lava_sparks: Array[Dictionary] = []
var _ice_ring_mesh: MeshInstance3D

var _weapon_group: Node3D
var _weapon_pivot: Node3D
var _weapon_ring_mesh: MeshInstance3D
var _weapon_built_id: int = -1

@onready var _box: MeshInstance3D = $CrateMesh
@onready var _label: Label3D = $Label

static var _mats_ready: bool = false
static var _mat_triple: StandardMaterial3D
static var _mat_piercing: StandardMaterial3D
static var _mat_shield: StandardMaterial3D
static var _mat_airdrop: StandardMaterial3D
static var _mat_chute: StandardMaterial3D
static var _mat_medic: StandardMaterial3D
static var _mat_sapper: StandardMaterial3D
static var _mat_scout: StandardMaterial3D

# Boost zone shared materials & meshes
static var _mat_boost_pad: StandardMaterial3D
static var _mat_boost_rail: StandardMaterial3D
static var _mat_boost_chevron: StandardMaterial3D

# Biome puddle shared materials
static var _mat_toxic_pool: StandardMaterial3D
static var _mat_toxic_rim: StandardMaterial3D
static var _mat_toxic_bubble: StandardMaterial3D
static var _mat_lava_pool: StandardMaterial3D
static var _mat_lava_rim: StandardMaterial3D
static var _mat_lava_crust: StandardMaterial3D
static var _mat_lava_spark: StandardMaterial3D
static var _mat_ice_pool: StandardMaterial3D
static var _mat_ice_rim: StandardMaterial3D
static var _mat_ice_shard: StandardMaterial3D

# Weapon pickup shared materials
static var _mat_wp_metal: StandardMaterial3D
static var _mat_wp_dark: StandardMaterial3D
static var _mat_wp_wood: StandardMaterial3D
static var _mat_wp_copper: StandardMaterial3D
static var _mat_wp_white: StandardMaterial3D
static var _mat_wp_olive: StandardMaterial3D
static var _mat_wp_glow_orange: StandardMaterial3D
static var _mat_wp_glow_cyan: StandardMaterial3D
static var _mat_wp_glow_violet: StandardMaterial3D
static var _mat_wp_glow_gold: StandardMaterial3D
static var _mat_wp_ring: StandardMaterial3D

static var _mesh_specialist: CylinderMesh
static var _mesh_chute: SphereMesh
static var _mesh_ring_base: TorusMesh


func _ready() -> void:
	_bob_phase = randf() * TAU
	_ensure_shared_materials()
	if _box != null:
		_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_base_box_mesh = _box.mesh
	_refresh_visuals()


static func _ensure_shared_materials() -> void:
	if _mats_ready:
		return
	_mats_ready = true

	_mat_triple = _make_crate_mat(Color(1.0, 0.56, 0.14, 1.0))
	_mat_piercing = _make_crate_mat(Color(0.22, 0.88, 1.0, 1.0))
	_mat_shield = _make_crate_mat(Color(0.32, 0.96, 0.56, 1.0))
	_mat_airdrop = _make_emissive_mat(Color(1.0, 0.80, 0.20, 1.0), 0.7)
	_mat_chute = _make_crate_mat(Color(0.96, 0.94, 0.88, 1.0))

	_mat_medic = _make_emissive_mat(Color(0.22, 0.96, 0.64, 1.0), 1.1)
	_mat_sapper = _make_emissive_mat(Color(1.0, 0.58, 0.16, 1.0), 1.1)
	_mat_scout = _make_emissive_mat(Color(0.28, 0.82, 1.0, 1.0), 1.1)

	# Boost Zone
	_mat_boost_pad = _make_zone_mat(Color(0.05, 0.72, 0.85, 0.36), Color(0.08, 0.88, 0.95, 1.0), 0.75)
	_mat_boost_rail = _make_emissive_mat(Color(0.10, 0.98, 0.68, 1.0), 1.45)
	_mat_boost_chevron = _make_emissive_mat(Color(0.22, 0.96, 1.0, 1.0), 1.6)

	# Puddles
	_mat_toxic_pool = _make_zone_mat(Color(0.18, 0.85, 0.12, 0.78), Color(0.26, 0.95, 0.16, 1.0), 0.95)
	_mat_toxic_rim = _make_zone_mat(Color(0.46, 1.0, 0.22, 0.86), Color(0.50, 1.0, 0.24, 1.0), 1.35)
	_mat_toxic_bubble = _make_emissive_mat(Color(0.58, 1.0, 0.32, 1.0), 1.55)

	_mat_lava_pool = _make_zone_mat(Color(0.98, 0.24, 0.04, 0.88), Color(1.0, 0.36, 0.06, 1.0), 1.25)
	_mat_lava_rim = _make_zone_mat(Color(1.0, 0.56, 0.10, 0.90), Color(1.0, 0.62, 0.12, 1.0), 1.55)
	_mat_lava_crust = _make_metallic_mat(Color(0.15, 0.09, 0.08, 1.0), 0.85, 0.1)
	_mat_lava_spark = _make_emissive_mat(Color(1.0, 0.74, 0.18, 1.0), 1.8)

	_mat_ice_pool = _make_zone_mat(Color(0.36, 0.82, 0.98, 0.68), Color(0.44, 0.88, 1.0, 1.0), 0.75)
	_mat_ice_rim = _make_zone_mat(Color(0.76, 0.96, 1.0, 0.85), Color(0.82, 0.98, 1.0, 1.0), 1.2)
	_mat_ice_shard = _make_zone_mat(Color(0.68, 0.94, 1.0, 0.76), Color(0.58, 0.92, 1.0, 1.0), 0.95)

	# Weapon Pickup
	_mat_wp_metal = _make_metallic_mat(Color(0.38, 0.42, 0.48, 1.0), 0.32, 0.75)
	_mat_wp_dark = _make_metallic_mat(Color(0.16, 0.18, 0.22, 1.0), 0.42, 0.65)
	_mat_wp_wood = _make_metallic_mat(Color(0.54, 0.32, 0.16, 1.0), 0.68, 0.05)
	_mat_wp_copper = _make_metallic_mat(Color(0.85, 0.52, 0.22, 1.0), 0.28, 0.85)
	_mat_wp_white = _make_metallic_mat(Color(0.88, 0.92, 0.96, 1.0), 0.25, 0.35)
	_mat_wp_olive = _make_metallic_mat(Color(0.28, 0.36, 0.24, 1.0), 0.55, 0.30)
	_mat_wp_glow_orange = _make_emissive_mat(Color(1.0, 0.48, 0.12, 1.0), 1.55)
	_mat_wp_glow_cyan = _make_emissive_mat(Color(0.18, 0.92, 1.0, 1.0), 1.65)
	_mat_wp_glow_violet = _make_emissive_mat(Color(0.58, 0.42, 1.0, 1.0), 1.65)
	_mat_wp_glow_gold = _make_emissive_mat(Color(1.0, 0.80, 0.22, 1.0), 1.45)
	_mat_wp_ring = _make_zone_mat(Color(0.42, 0.88, 1.0, 0.82), Color(0.38, 0.92, 1.0, 1.0), 1.35)

	_mesh_specialist = CylinderMesh.new()
	_mesh_specialist.top_radius = 0.62
	_mesh_specialist.bottom_radius = 0.62
	_mesh_specialist.height = 0.18
	_mesh_specialist.radial_segments = 16

	_mesh_chute = SphereMesh.new()
	_mesh_chute.radius = 0.95
	_mesh_chute.height = 0.90
	_mesh_chute.is_hemisphere = true

	_mesh_ring_base = TorusMesh.new()
	_mesh_ring_base.inner_radius = 0.68
	_mesh_ring_base.outer_radius = 0.86
	_mesh_ring_base.rings = 24
	_mesh_ring_base.ring_segments = 10


static func _make_crate_mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	return mat


static func _make_emissive_mat(col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.28
	return mat


static func _make_metallic_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	return mat


static func _make_zone_mat(col: Color, emit_col: Color, energy: float = 0.85) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = emit_col
	mat.emission_energy_multiplier = energy
	return mat


static func get_weapon_short_name(w_id: int) -> String:
	match w_id:
		0:
			return "KARABIN"
		1:
			return "STRZELBA"
		2:
			return "LASER"
		3:
			return "GRANATNIK"
		4:
			return "ŁUK ELEKTR."
		5:
			return "MINIGUN"
	return "BROŃ #%d" % w_id


func setup(type: PowerUpType, highway_speed: float) -> void:
	powerup_type = type
	scroll_speed_ref = highway_speed
	collected = false
	is_shootable = (type == PowerUpType.AIRDROP)
	is_hazard = (type == PowerUpType.BIOME_PUDDLE)
	is_zone = (type == PowerUpType.BOOST_ZONE or type == PowerUpType.BIOME_PUDDLE)
	if is_shootable and max_hp <= 1.0:
		max_hp = 5.0
		hp = 5.0
	else:
		max_hp = 1.0
		hp = 1.0
	_refresh_visuals()


func setup_airdrop(reward: AirdropReward, crate_hp: float, highway_speed: float) -> void:
	airdrop_reward = reward
	max_hp = maxf(1.0, crate_hp)
	hp = max_hp
	powerup_type = PowerUpType.AIRDROP
	scroll_speed_ref = highway_speed
	collected = false
	is_shootable = true
	is_hazard = false
	is_zone = false
	_refresh_visuals()


func setup_specialist(spec: SpecialistType, highway_speed: float) -> void:
	specialist_type = spec
	setup(PowerUpType.SPECIALIST, highway_speed)


func setup_boost_zone(highway_speed: float) -> void:
	setup(PowerUpType.BOOST_ZONE, highway_speed)


func setup_biome_puddle(kind: PuddleKind, highway_speed: float) -> void:
	puddle_kind = kind
	setup(PowerUpType.BIOME_PUDDLE, highway_speed)


func setup_weapon_pickup(w_id: int, highway_speed: float) -> void:
	weapon_id = clampi(w_id, 1, 5)
	setup(PowerUpType.WEAPON_PICKUP, highway_speed)


func on_bullet_hit(damage: float = 1.0) -> bool:
	if collected or not is_shootable:
		return false
	hp = maxf(0.0, hp - maxf(0.25, damage))
	_pulse_timer = 0.08
	_refresh_visuals()
	if hp <= 0.0:
		collected = true
		return true
	return false


func get_airdrop_reward_name() -> String:
	match airdrop_reward:
		AirdropReward.GOLD_MAGNET:
			return "MAGNES ZŁOTA"
		AirdropReward.FIRE_FEVER:
			return "GORĄCZKA OGNIA"
		AirdropReward.SHIELD:
			return "TARCZA (+2)"
	return "ZRZUT"


func get_specialist_name() -> String:
	match specialist_type:
		SpecialistType.MEDIC:
			return "MEDYK (+1 TARCZA)"
		SpecialistType.SAPPER:
			return "SAPER (2x BARYKADY)"
		SpecialistType.SCOUT:
			return "ZWIADOWCA (+25% ZASIĘG)"
	return "SPECJALISTA"


func get_puddle_name() -> String:
	match puddle_kind:
		PuddleKind.TOXIC:
			return "TOKSYNY!"
		PuddleKind.LAVA:
			return "LAWA!"
		PuddleKind.ICE:
			return "LÓD!"
	return "PRZESZKODA!"


func get_display_name() -> String:
	match powerup_type:
		PowerUpType.TRIPLE_SHOT:
			return "POTRÓJNY STRZAŁ!"
		PowerUpType.PIERCING:
			return "PRZEBICIE!"
		PowerUpType.SHIELD:
			return "TARCZA (+2)!"
		PowerUpType.AIRDROP:
			return "ZRZUT: %s!" % get_airdrop_reward_name()
		PowerUpType.SPECIALIST:
			return get_specialist_name()
		PowerUpType.BOOST_ZONE:
			return "STREFA MOCY! +OGIEŃ"
		PowerUpType.BIOME_PUDDLE:
			return get_puddle_name()
		PowerUpType.WEAPON_PICKUP:
			return "BROŃ: %s!" % get_weapon_short_name(weapon_id)
	return "BONUS!"


func _process(delta: float) -> void:
	position.z += scroll_speed_ref * delta

	if _pulse_timer > 0.0:
		_pulse_timer -= delta
		scale = Vector3(1.10, 1.10, 1.10)
	else:
		scale = scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))

	if not collected:
		_bob_phase += delta * 4.5
		if powerup_type == PowerUpType.BOOST_ZONE:
			_animate_boost_zone()
		elif powerup_type == PowerUpType.BIOME_PUDDLE:
			_animate_puddle(delta)
		elif powerup_type == PowerUpType.WEAPON_PICKUP:
			if _weapon_pivot != null:
				_weapon_pivot.rotate_y(delta * 1.6)
				_weapon_pivot.position.y = 0.88 + sin(_bob_phase) * 0.14
			if _weapon_ring_mesh != null:
				var ring_pulse := 1.0 + 0.06 * sin(_bob_phase * 1.2)
				_weapon_ring_mesh.scale = Vector3(ring_pulse, 1.0, ring_pulse)
		elif _box != null:
			var base_y := 0.85 if powerup_type == PowerUpType.SPECIALIST else 0.65
			_box.position.y = base_y + sin(_bob_phase) * 0.14
			_box.rotation.y += delta * (2.4 if powerup_type == PowerUpType.SPECIALIST else 1.8)
			if _chute_mesh != null and _chute_mesh.visible:
				_chute_mesh.position.y = _box.position.y + 1.15

	if position.z > 12.0:
		queue_free()


func _animate_boost_zone() -> void:
	if _boost_pad_mesh != null:
		var pad_pulse := 1.0 + 0.025 * sin(_bob_phase * 1.1)
		_boost_pad_mesh.scale = Vector3(pad_pulse, 1.0, 1.0)
	for i in range(_boost_chevrons.size()):
		var chev := _boost_chevrons[i]
		if chev == null:
			continue
		var wave := maxf(0.0, sin(_bob_phase * 1.5 + float(i) * 1.25))
		chev.position.y = 0.06 + wave * 0.045
		var s := 1.0 + wave * 0.09
		chev.scale = Vector3(s, 1.0, s)


func _animate_puddle(delta: float) -> void:
	if puddle_kind == PuddleKind.TOXIC:
		for b in _toxic_bubbles:
			var node := b.get("node") as MeshInstance3D
			if node == null:
				continue
			var phase: float = float(b.get("phase", 0.0)) + delta * float(b.get("speed", 1.2))
			if phase > 1.0:
				phase -= 1.0
			b["phase"] = phase
			node.position.y = 0.06 + phase * 0.52
			var pop_scale := float(b.get("base_scale", 1.0)) * sin(phase * PI)
			node.scale = Vector3.ONE * maxf(0.05, pop_scale)
	elif puddle_kind == PuddleKind.LAVA:
		for sp in _lava_sparks:
			var node := sp.get("node") as MeshInstance3D
			if node == null:
				continue
			var phase: float = float(sp.get("phase", 0.0)) + delta * float(sp.get("speed", 1.5))
			if phase > 1.0:
				phase -= 1.0
			sp["phase"] = phase
			node.position.y = 0.08 + phase * 0.72
			node.position.x = float(sp.get("base_x", 0.0)) + sin(phase * TAU + float(sp.get("sway", 0.0))) * 0.14
			var s := maxf(0.1, (1.0 - phase) * 1.15)
			node.scale = Vector3.ONE * s
	elif puddle_kind == PuddleKind.ICE:
		if _ice_ring_mesh != null:
			var pulse := 1.0 + 0.03 * sin(_bob_phase * 0.9)
			_ice_ring_mesh.scale = Vector3(pulse, 1.0, pulse)


func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _ensure_chute() -> void:
	if _chute_mesh != null:
		return
	_chute_mesh = MeshInstance3D.new()
	_chute_mesh.mesh = _mesh_chute
	_chute_mesh.material_override = _mat_chute
	_chute_mesh.position = Vector3(0.0, 1.8, 0.0)
	_chute_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chute_mesh)


func _ensure_boost_group() -> void:
	if _boost_group != null:
		return
	_boost_group = Node3D.new()
	add_child(_boost_group)
	_boost_chevrons.clear()

	# Translucent cyber-cyan pad
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(2.85, 0.04, 4.10)
	_boost_pad_mesh = _add_part(_boost_group, pad_mesh, _mat_boost_pad, Vector3(0.0, 0.025, 0.0))

	# Glowing cyber-cyan / emerald track border rails
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.13, 0.14, 4.24)
	_add_part(_boost_group, rail_mesh, _mat_boost_rail, Vector3(-1.45, 0.08, 0.0))
	_add_part(_boost_group, rail_mesh, _mat_boost_rail, Vector3(1.45, 0.08, 0.0))

	var inner_rail_mesh := BoxMesh.new()
	inner_rail_mesh.size = Vector3(0.06, 0.06, 4.10)
	_add_part(_boost_group, inner_rail_mesh, _mat_boost_chevron, Vector3(-1.26, 0.045, 0.0))
	_add_part(_boost_group, inner_rail_mesh, _mat_boost_chevron, Vector3(1.26, 0.045, 0.0))

	# End-cap rail pylons
	var pylon_mesh := BoxMesh.new()
	pylon_mesh.size = Vector3(0.20, 0.24, 0.20)
	for sx in [-1.45, 1.45]:
		for sz in [-2.05, 2.05]:
			_add_part(_boost_group, pylon_mesh, _mat_boost_rail, Vector3(sx, 0.13, sz))

	# 3 animated/layered forward-pointing (-Z) 3D chevrons
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.95, 0.075, 0.20)
	for z_pos in [1.18, 0.0, -1.18]:
		var chev := Node3D.new()
		chev.position = Vector3(0.0, 0.06, z_pos)
		_boost_group.add_child(chev)
		_add_part(chev, arm_mesh, _mat_boost_chevron, Vector3(-0.34, 0.0, 0.22), Vector3(0.0, 35.0, 0.0))
		_add_part(chev, arm_mesh, _mat_boost_chevron, Vector3(0.34, 0.0, 0.22), Vector3(0.0, -35.0, 0.0))
		_boost_chevrons.append(chev)


func _ensure_puddle_group() -> void:
	if _puddle_group == null:
		_puddle_group = Node3D.new()
		add_child(_puddle_group)
	if _puddle_built_kind == int(puddle_kind):
		return
	_puddle_built_kind = int(puddle_kind)
	for child in _puddle_group.get_children():
		child.queue_free()
	_toxic_bubbles.clear()
	_lava_sparks.clear()
	_ice_ring_mesh = null

	var rim_mat: StandardMaterial3D = _mat_toxic_rim
	var pool_mat: StandardMaterial3D = _mat_toxic_pool
	match puddle_kind:
		PuddleKind.LAVA:
			rim_mat = _mat_lava_rim
			pool_mat = _mat_lava_pool
		PuddleKind.ICE:
			rim_mat = _mat_ice_rim
			pool_mat = _mat_ice_pool

	# Layered irregular/rounded 3D puddle base + glowing outer rim
	var lobes := [
		{"pos": Vector3(0.0, 0.0, 0.0), "r": 1.38, "sx": 1.02, "sz": 1.32},
		{"pos": Vector3(-0.55, 0.0, -0.82), "r": 0.88, "sx": 1.05, "sz": 1.15},
		{"pos": Vector3(0.62, 0.0, -0.58), "r": 0.82, "sx": 0.98, "sz": 1.12},
		{"pos": Vector3(-0.48, 0.0, 0.92), "r": 0.84, "sx": 1.10, "sz": 1.00},
		{"pos": Vector3(0.56, 0.0, 0.78), "r": 0.78, "sx": 1.02, "sz": 1.08},
	]
	for lobe in lobes:
		var r: float = float(lobe["r"])
		var sx: float = float(lobe["sx"])
		var sz: float = float(lobe["sz"])
		var pos: Vector3 = lobe["pos"]

		var rim_disc := CylinderMesh.new()
		rim_disc.top_radius = r + 0.14
		rim_disc.bottom_radius = r + 0.18
		rim_disc.height = 0.03
		rim_disc.radial_segments = 16
		_add_part(_puddle_group, rim_disc, rim_mat, Vector3(pos.x, 0.018, pos.z), Vector3.ZERO, Vector3(sx, 1.0, sz))

		var inner_disc := CylinderMesh.new()
		inner_disc.top_radius = r
		inner_disc.bottom_radius = r + 0.04
		inner_disc.height = 0.045
		inner_disc.radial_segments = 16
		_add_part(_puddle_group, inner_disc, pool_mat, Vector3(pos.x, 0.038, pos.z), Vector3.ZERO, Vector3(sx, 1.0, sz))

	match puddle_kind:
		PuddleKind.TOXIC:
			var bubble_mesh := SphereMesh.new()
			bubble_mesh.radius = 0.14
			bubble_mesh.height = 0.28
			bubble_mesh.radial_segments = 10
			bubble_mesh.rings = 6
			var bubble_coords := [
				Vector2(-0.45, -0.75), Vector2(0.52, -0.45), Vector2(-0.12, 0.15),
				Vector2(0.60, 0.65), Vector2(-0.62, 0.55), Vector2(0.18, -1.05), Vector2(-0.20, 1.02)
			]
			for i in range(bubble_coords.size()):
				var bc: Vector2 = bubble_coords[i]
				var bnode := _add_part(_puddle_group, bubble_mesh, _mat_toxic_bubble, Vector3(bc.x, 0.10, bc.y))
				_toxic_bubbles.append({
					"node": bnode,
					"phase": float(i) / float(bubble_coords.size()),
					"speed": 0.65 + float(i % 3) * 0.22,
					"base_scale": 0.75 + float(i % 3) * 0.25,
				})
		PuddleKind.LAVA:
			# Magma crust chunks
			var crust_mesh := BoxMesh.new()
			crust_mesh.size = Vector3(0.52, 0.09, 0.44)
			var crust_spots := [
				[Vector3(-0.45, 0.07, -0.55), Vector3(4.0, 22.0, -5.0), Vector3(1.1, 1.0, 0.9)],
				[Vector3(0.50, 0.07, -0.20), Vector3(-6.0, -35.0, 4.0), Vector3(0.95, 1.1, 1.15)],
				[Vector3(-0.15, 0.075, 0.38), Vector3(3.0, 48.0, 6.0), Vector3(1.25, 1.0, 0.85)],
				[Vector3(0.38, 0.068, 0.85), Vector3(-4.0, 15.0, -3.0), Vector3(0.85, 0.9, 1.0)],
				[Vector3(-0.62, 0.068, 0.72), Vector3(5.0, -18.0, 4.0), Vector3(0.80, 1.0, 0.95)],
			]
			for cs in crust_spots:
				_add_part(_puddle_group, crust_mesh, _mat_lava_crust, cs[0], cs[1], cs[2])

			# Rising magma sparks
			var spark_mesh := BoxMesh.new()
			spark_mesh.size = Vector3(0.09, 0.14, 0.09)
			var spark_coords := [
				Vector2(-0.35, -0.60), Vector2(0.45, -0.30), Vector2(0.0, 0.10),
				Vector2(-0.50, 0.60), Vector2(0.42, 0.72), Vector2(0.10, -0.95)
			]
			for i in range(spark_coords.size()):
				var sc: Vector2 = spark_coords[i]
				var snode := _add_part(_puddle_group, spark_mesh, _mat_lava_spark, Vector3(sc.x, 0.12, sc.y), Vector3(15.0, float(i) * 40.0, 10.0))
				_lava_sparks.append({
					"node": snode,
					"base_x": sc.x,
					"phase": float(i) / float(spark_coords.size()),
					"speed": 0.75 + float(i % 3) * 0.25,
					"sway": float(i) * 1.1,
				})
		PuddleKind.ICE:
			# Frost ring
			var frost_ring := TorusMesh.new()
			frost_ring.inner_radius = 1.24
			frost_ring.outer_radius = 1.44
			frost_ring.rings = 24
			frost_ring.ring_segments = 8
			_ice_ring_mesh = _add_part(_puddle_group, frost_ring, _mat_ice_rim, Vector3(0.0, 0.055, 0.0), Vector3.ZERO, Vector3(1.02, 0.55, 1.28))

			# Jagged translucent ice shards
			var shard_mesh := CylinderMesh.new()
			shard_mesh.top_radius = 0.0
			shard_mesh.bottom_radius = 0.18
			shard_mesh.height = 0.72
			shard_mesh.radial_segments = 4
			var shard_specs := [
				[Vector3(-0.92, 0.26, -0.88), Vector3(-18.0, 20.0, 22.0), Vector3(0.9, 1.1, 0.9)],
				[Vector3(0.88, 0.24, -0.75), Vector3(-15.0, -30.0, -24.0), Vector3(0.85, 0.95, 0.85)],
				[Vector3(-1.02, 0.22, 0.35), Vector3(12.0, 15.0, 28.0), Vector3(0.80, 0.85, 0.80)],
				[Vector3(0.95, 0.28, 0.58), Vector3(18.0, -20.0, -22.0), Vector3(0.95, 1.15, 0.95)],
				[Vector3(0.12, 0.30, -1.18), Vector3(-25.0, 5.0, 8.0), Vector3(1.0, 1.25, 1.0)],
				[Vector3(-0.22, 0.25, 1.15), Vector3(24.0, -12.0, -6.0), Vector3(0.88, 0.95, 0.88)],
				[Vector3(0.28, 0.20, 0.12), Vector3(-10.0, 40.0, 14.0), Vector3(0.75, 0.75, 0.75)],
			]
			for sh in shard_specs:
				_add_part(_puddle_group, shard_mesh, _mat_ice_shard, sh[0], sh[1], sh[2])


func _ensure_weapon_group() -> void:
	if _weapon_group == null:
		_weapon_group = Node3D.new()
		add_child(_weapon_group)
		_weapon_ring_mesh = _add_part(_weapon_group, _mesh_ring_base, _mat_wp_ring, Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3(1.0, 0.65, 1.0))
		var disc_mesh := CylinderMesh.new()
		disc_mesh.top_radius = 0.66
		disc_mesh.bottom_radius = 0.66
		disc_mesh.height = 0.02
		disc_mesh.radial_segments = 20
		_add_part(_weapon_group, disc_mesh, _mat_boost_pad, Vector3(0.0, 0.03, 0.0))

		_weapon_pivot = Node3D.new()
		_weapon_pivot.position = Vector3(0.0, 0.88, 0.0)
		_weapon_group.add_child(_weapon_pivot)

	if _weapon_built_id == weapon_id:
		return
	_weapon_built_id = weapon_id
	for child in _weapon_pivot.get_children():
		child.queue_free()

	# Build procedural 3D weapon icon oriented along X axis (stock at -X, muzzle at +X)
	match weapon_id:
		1:
			# Strzelba: double-barrel shotgun
			var stock := BoxMesh.new()
			stock.size = Vector3(0.44, 0.16, 0.13)
			_add_part(_weapon_pivot, stock, _mat_wp_wood, Vector3(-0.44, -0.08, 0.0), Vector3(0.0, 0.0, 14.0))
			var receiver := BoxMesh.new()
			receiver.size = Vector3(0.38, 0.18, 0.16)
			_add_part(_weapon_pivot, receiver, _mat_wp_dark, Vector3(-0.10, 0.0, 0.0))
			var barrel := CylinderMesh.new()
			barrel.top_radius = 0.055
			barrel.bottom_radius = 0.055
			barrel.height = 0.86
			barrel.radial_segments = 10
			_add_part(_weapon_pivot, barrel, _mat_wp_metal, Vector3(0.40, 0.04, -0.058), Vector3(0.0, 0.0, 90.0))
			_add_part(_weapon_pivot, barrel, _mat_wp_metal, Vector3(0.40, 0.04, 0.058), Vector3(0.0, 0.0, 90.0))
			var forend := BoxMesh.new()
			forend.size = Vector3(0.36, 0.10, 0.17)
			_add_part(_weapon_pivot, forend, _mat_wp_wood, Vector3(0.28, -0.04, 0.0))
			var tip := BoxMesh.new()
			tip.size = Vector3(0.08, 0.06, 0.22)
			_add_part(_weapon_pivot, tip, _mat_wp_glow_orange, Vector3(0.76, 0.04, 0.0))
		2:
			# Laser: glowing emitter + cooling fins
			var body := BoxMesh.new()
			body.size = Vector3(0.72, 0.22, 0.18)
			_add_part(_weapon_pivot, body, _mat_wp_white, Vector3(-0.18, 0.0, 0.0))
			var grip := BoxMesh.new()
			grip.size = Vector3(0.14, 0.26, 0.12)
			_add_part(_weapon_pivot, grip, _mat_wp_dark, Vector3(-0.34, -0.20, 0.0), Vector3(0.0, 0.0, 15.0))
			var core := CylinderMesh.new()
			core.top_radius = 0.065
			core.bottom_radius = 0.065
			core.height = 0.82
			core.radial_segments = 12
			_add_part(_weapon_pivot, core, _mat_wp_glow_cyan, Vector3(0.32, 0.02, 0.0), Vector3(0.0, 0.0, 90.0))
			var fin := BoxMesh.new()
			fin.size = Vector3(0.06, 0.30, 0.26)
			for fx in [0.10, 0.26, 0.42, 0.58]:
				_add_part(_weapon_pivot, fin, _mat_wp_dark, Vector3(fx, 0.02, 0.0))
			var tip := SphereMesh.new()
			tip.radius = 0.095
			tip.height = 0.19
			_add_part(_weapon_pivot, tip, _mat_wp_glow_cyan, Vector3(0.74, 0.02, 0.0))
		3:
			# Granatnik: revolving drum + wide muzzle
			var frame := BoxMesh.new()
			frame.size = Vector3(0.56, 0.18, 0.16)
			_add_part(_weapon_pivot, frame, _mat_wp_olive, Vector3(-0.22, 0.02, 0.0))
			var stock := BoxMesh.new()
			stock.size = Vector3(0.34, 0.14, 0.12)
			_add_part(_weapon_pivot, stock, _mat_wp_dark, Vector3(-0.56, -0.06, 0.0), Vector3(0.0, 0.0, 10.0))
			var drum := CylinderMesh.new()
			drum.top_radius = 0.22
			drum.bottom_radius = 0.22
			drum.height = 0.28
			drum.radial_segments = 12
			_add_part(_weapon_pivot, drum, _mat_wp_dark, Vector3(0.04, 0.02, 0.0), Vector3(0.0, 0.0, 90.0))
			var barrel := CylinderMesh.new()
			barrel.top_radius = 0.115
			barrel.bottom_radius = 0.115
			barrel.height = 0.48
			barrel.radial_segments = 12
			_add_part(_weapon_pivot, barrel, _mat_wp_metal, Vector3(0.42, 0.04, 0.0), Vector3(0.0, 0.0, 90.0))
			var muzzle := CylinderMesh.new()
			muzzle.top_radius = 0.15
			muzzle.bottom_radius = 0.13
			muzzle.height = 0.12
			muzzle.radial_segments = 12
			_add_part(_weapon_pivot, muzzle, _mat_wp_glow_orange, Vector3(0.68, 0.04, 0.0), Vector3(0.0, 0.0, 90.0))
		4:
			# Łuk Elektryczny: twin tesla coils + glowing arc core
			var rail := BoxMesh.new()
			rail.size = Vector3(0.86, 0.16, 0.22)
			_add_part(_weapon_pivot, rail, _mat_wp_dark, Vector3(0.0, -0.06, 0.0))
			var grip := BoxMesh.new()
			grip.size = Vector3(0.14, 0.26, 0.12)
			_add_part(_weapon_pivot, grip, _mat_wp_dark, Vector3(-0.36, -0.24, 0.0), Vector3(0.0, 0.0, 12.0))
			var coil := CylinderMesh.new()
			coil.top_radius = 0.085
			coil.bottom_radius = 0.105
			coil.height = 0.44
			coil.radial_segments = 12
			_add_part(_weapon_pivot, coil, _mat_wp_copper, Vector3(0.24, 0.14, -0.20), Vector3(-16.0, 0.0, -10.0))
			_add_part(_weapon_pivot, coil, _mat_wp_copper, Vector3(0.24, 0.14, 0.20), Vector3(16.0, 0.0, -10.0))
			var cap := SphereMesh.new()
			cap.radius = 0.095
			cap.height = 0.19
			_add_part(_weapon_pivot, cap, _mat_wp_glow_cyan, Vector3(0.28, 0.36, -0.26))
			_add_part(_weapon_pivot, cap, _mat_wp_glow_cyan, Vector3(0.28, 0.36, 0.26))
			var arc_core := SphereMesh.new()
			arc_core.radius = 0.15
			arc_core.height = 0.30
			_add_part(_weapon_pivot, arc_core, _mat_wp_glow_violet, Vector3(0.32, 0.26, 0.0))
			var arc_bridge := BoxMesh.new()
			arc_bridge.size = Vector3(0.06, 0.06, 0.50)
			_add_part(_weapon_pivot, arc_bridge, _mat_wp_glow_cyan, Vector3(0.28, 0.35, 0.0))
		5:
			# Minigun: heavy housing + multi-barrel cluster
			var housing := BoxMesh.new()
			housing.size = Vector3(0.46, 0.30, 0.28)
			_add_part(_weapon_pivot, housing, _mat_wp_dark, Vector3(-0.26, 0.04, 0.0))
			var handle := BoxMesh.new()
			handle.size = Vector3(0.24, 0.07, 0.20)
			_add_part(_weapon_pivot, handle, _mat_wp_metal, Vector3(-0.24, 0.26, 0.0))
			var ammo := CylinderMesh.new()
			ammo.top_radius = 0.17
			ammo.bottom_radius = 0.17
			ammo.height = 0.26
			ammo.radial_segments = 12
			_add_part(_weapon_pivot, ammo, _mat_wp_olive, Vector3(-0.22, -0.20, 0.0))
			var barrel := CylinderMesh.new()
			barrel.top_radius = 0.032
			barrel.bottom_radius = 0.032
			barrel.height = 0.88
			barrel.radial_segments = 8
			for i in range(6):
				var ang := float(i) * (TAU / 6.0)
				var by := 0.04 + sin(ang) * 0.105
				var bz := cos(ang) * 0.105
				_add_part(_weapon_pivot, barrel, _mat_wp_metal, Vector3(0.38, by, bz), Vector3(0.0, 0.0, 90.0))
			var clamp := CylinderMesh.new()
			clamp.top_radius = 0.145
			clamp.bottom_radius = 0.145
			clamp.height = 0.09
			clamp.radial_segments = 12
			_add_part(_weapon_pivot, clamp, _mat_wp_dark, Vector3(0.32, 0.04, 0.0), Vector3(0.0, 0.0, 90.0))
			_add_part(_weapon_pivot, clamp, _mat_wp_glow_gold, Vector3(0.74, 0.04, 0.0), Vector3(0.0, 0.0, 90.0))


func _refresh_visuals() -> void:
	_ensure_shared_materials()
	var col: Color = Color(1.0, 0.56, 0.14, 1.0)
	var txt: String = ""
	var target_mat: StandardMaterial3D = _mat_triple

	if _chute_mesh != null:
		_chute_mesh.visible = false
	if _boost_group != null:
		_boost_group.visible = false
	if _puddle_group != null:
		_puddle_group.visible = false
	if _weapon_group != null:
		_weapon_group.visible = false

	if _box != null:
		_box.visible = true
		if _base_box_mesh != null:
			_box.mesh = _base_box_mesh
		_box.rotation = Vector3.ZERO
		_box.scale = Vector3.ONE
		_box.position = Vector3(0.0, 0.65, 0.0)

	match powerup_type:
		PowerUpType.TRIPLE_SHOT:
			col = Color(1.0, 0.56, 0.14, 1.0)
			txt = "3x STRZAŁ"
			target_mat = _mat_triple
		PowerUpType.PIERCING:
			col = Color(0.22, 0.88, 1.0, 1.0)
			txt = "PRZEBICIE"
			target_mat = _mat_piercing
		PowerUpType.SHIELD:
			col = Color(0.32, 0.96, 0.56, 1.0)
			txt = "TARCZA"
			target_mat = _mat_shield
		PowerUpType.AIRDROP:
			col = Color(1.0, 0.84, 0.22, 1.0)
			txt = "ZRZUT [%d]\n%s" % [maxi(0, int(ceilf(hp))), get_airdrop_reward_name()]
			target_mat = _mat_airdrop
			_ensure_chute()
			if _chute_mesh != null:
				_chute_mesh.visible = not collected
			if _box != null:
				_box.scale = Vector3(1.25, 1.25, 1.25)
		PowerUpType.SPECIALIST:
			if _box != null:
				_box.mesh = _mesh_specialist
				_box.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				_box.position = Vector3(0.0, 0.85, 0.0)
			match specialist_type:
				SpecialistType.MEDIC:
					col = Color(0.22, 0.96, 0.64, 1.0)
					txt = "MEDYK\n+1 TARCZA"
					target_mat = _mat_medic
				SpecialistType.SAPPER:
					col = Color(1.0, 0.58, 0.16, 1.0)
					txt = "SAPER\n2x BARYKADY"
					target_mat = _mat_sapper
				SpecialistType.SCOUT:
					col = Color(0.28, 0.82, 1.0, 1.0)
					txt = "ZWIADOWCA\n+25% ZASIĘG"
					target_mat = _mat_scout
		PowerUpType.BOOST_ZONE:
			col = Color(0.22, 0.98, 0.92, 1.0)
			txt = "STREFA MOCY\n+OGIEŃ"
			if _box != null:
				_box.visible = false
			_ensure_boost_group()
			_boost_group.visible = true
		PowerUpType.BIOME_PUDDLE:
			if _box != null:
				_box.visible = false
			_ensure_puddle_group()
			_puddle_group.visible = true
			match puddle_kind:
				PuddleKind.TOXIC:
					col = Color(0.35, 1.0, 0.22, 1.0)
					txt = "TOKSYNY!"
				PuddleKind.LAVA:
					col = Color(1.0, 0.36, 0.12, 1.0)
					txt = "LAWA!"
				PuddleKind.ICE:
					col = Color(0.55, 0.92, 1.0, 1.0)
					txt = "LÓD!"
		PowerUpType.WEAPON_PICKUP:
			col = Color(0.45, 0.92, 1.0, 1.0)
			txt = "BROŃ:\n%s" % get_weapon_short_name(weapon_id)
			if _box != null:
				_box.visible = false
			_ensure_weapon_group()
			_weapon_group.visible = true

	if _box != null and _box.visible:
		_box.material_override = target_mat
	if _label != null:
		_label.text = txt
		_label.modulate = col
		if is_zone:
			_label.position.y = 1.45
		elif powerup_type == PowerUpType.AIRDROP:
			_label.position.y = 2.35
		elif powerup_type == PowerUpType.WEAPON_PICKUP:
			_label.position.y = 2.05
		else:
			_label.position.y = 1.95
