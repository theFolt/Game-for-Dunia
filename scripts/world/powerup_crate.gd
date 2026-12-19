class_name PowerUpCrate
extends Node3D
## Tactical lane supply crate, shootable airdrop, specialist token, and lane zone/puddle:
## - TRIPLE_SHOT: 3-way spread fire
## - PIERCING: shots pierce through up to 3 zombies
## - SHIELD: absorbs the next 2 soldier losses
## - AIRDROP: shootable supply drop granting Gold Magnet, Fire Fever, or Shield
## - SPECIALIST: Medic (+1 shield), Sapper (2x barrel/barricade dmg), Scout (+25% range)
## - BOOST_ZONE: speed/fire-rate boost pad on the lane
## - BIOME_PUDDLE: toxic/lava/ice lane hazard

enum PowerUpType {
	TRIPLE_SHOT = 0,
	PIERCING = 1,
	SHIELD = 2,
	AIRDROP = 3,
	SPECIALIST = 4,
	BOOST_ZONE = 5,
	BIOME_PUDDLE = 6,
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
static var _mat_boost_zone: StandardMaterial3D
static var _mat_puddle_toxic: StandardMaterial3D
static var _mat_puddle_lava: StandardMaterial3D
static var _mat_puddle_ice: StandardMaterial3D

static var _mesh_specialist: CylinderMesh
static var _mesh_zone_pad: BoxMesh
static var _mesh_chute: SphereMesh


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

	_mat_boost_zone = _make_zone_mat(Color(0.18, 0.92, 1.0, 0.64), Color(0.22, 0.95, 1.0, 1.0))
	_mat_puddle_toxic = _make_zone_mat(Color(0.32, 0.95, 0.18, 0.66), Color(0.35, 1.0, 0.20, 1.0))
	_mat_puddle_lava = _make_zone_mat(Color(1.0, 0.30, 0.08, 0.72), Color(1.0, 0.42, 0.12, 1.0))
	_mat_puddle_ice = _make_zone_mat(Color(0.48, 0.88, 1.0, 0.68), Color(0.55, 0.92, 1.0, 1.0))

	_mesh_specialist = CylinderMesh.new()
	_mesh_specialist.top_radius = 0.62
	_mesh_specialist.bottom_radius = 0.62
	_mesh_specialist.height = 0.18
	_mesh_specialist.radial_segments = 16

	_mesh_zone_pad = BoxMesh.new()
	_mesh_zone_pad.size = Vector3(3.0, 0.06, 4.2)

	_mesh_chute = SphereMesh.new()
	_mesh_chute.radius = 0.95
	_mesh_chute.height = 0.90
	_mesh_chute.is_hemisphere = true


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


static func _make_zone_mat(col: Color, emit_col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = emit_col
	mat.emission_energy_multiplier = 0.85
	return mat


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
		if is_zone:
			if _box != null:
				var pulse := 1.0 + 0.04 * sin(_bob_phase)
				_box.scale = Vector3(pulse, 1.0, pulse)
		elif _box != null:
			var base_y := 0.85 if powerup_type == PowerUpType.SPECIALIST else 0.65
			_box.position.y = base_y + sin(_bob_phase) * 0.14
			_box.rotation.y += delta * (2.4 if powerup_type == PowerUpType.SPECIALIST else 1.8)
			if _chute_mesh != null and _chute_mesh.visible:
				_chute_mesh.position.y = _box.position.y + 1.15

	if position.z > 12.0:
		queue_free()


func _ensure_chute() -> void:
	if _chute_mesh != null:
		return
	_chute_mesh = MeshInstance3D.new()
	_chute_mesh.mesh = _mesh_chute
	_chute_mesh.material_override = _mat_chute
	_chute_mesh.position = Vector3(0.0, 1.8, 0.0)
	_chute_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chute_mesh)


func _refresh_visuals() -> void:
	_ensure_shared_materials()
	var col: Color = Color(1.0, 0.56, 0.14, 1.0)
	var txt: String = ""
	var target_mat: StandardMaterial3D = _mat_triple

	if _chute_mesh != null:
		_chute_mesh.visible = false

	if _box != null:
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
			col = Color(0.22, 0.95, 1.0, 1.0)
			txt = "STREFA MOCY\n+OGIEŃ"
			target_mat = _mat_boost_zone
			if _box != null:
				_box.mesh = _mesh_zone_pad
				_box.position = Vector3(0.0, 0.04, 0.0)
		PowerUpType.BIOME_PUDDLE:
			if _box != null:
				_box.mesh = _mesh_zone_pad
				_box.position = Vector3(0.0, 0.04, 0.0)
			match puddle_kind:
				PuddleKind.TOXIC:
					col = Color(0.35, 1.0, 0.22, 1.0)
					txt = "TOKSYNY!"
					target_mat = _mat_puddle_toxic
				PuddleKind.LAVA:
					col = Color(1.0, 0.36, 0.12, 1.0)
					txt = "LAWA!"
					target_mat = _mat_puddle_lava
				PuddleKind.ICE:
					col = Color(0.55, 0.92, 1.0, 1.0)
					txt = "LÓD!"
					target_mat = _mat_puddle_ice

	if _box != null:
		_box.material_override = target_mat
	if _label != null:
		_label.text = txt
		_label.modulate = col
		_label.position.y = 1.45 if is_zone else (2.35 if powerup_type == PowerUpType.AIRDROP else 1.95)
