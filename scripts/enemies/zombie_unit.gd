class_name ZombieUnit
extends Node3D
## Pooled stylized 3D zombie enemy supporting 5 distinct archetypes from one ObjectPool:
## BASIC (pale-green shambler in torn grey-beige shirt & blue jeans),
## RUNNER (hunched pale-tan sprinter in crimson shirt & messy brown hair),
## TANK (hulking fleshy-tan spiked brute in dark-olive pants),
## EXPLODER (bloated molten-lava belly mutant in olive-brown shorts), and
## BOSS (massive scarred dark-fleshy mutant with bone spikes/horns).
##
## Uses lightweight XZ movement, shared static cached meshes & materials (zero per-instance
## material duplication across 150 pooled zombies), hit-flash + micro-knockback,
## procedural 3D limb animation, and dramatic death sequences.

enum ZombieType {
	BASIC = 0,
	RUNNER = 1,
	TANK = 2,
	EXPLODER = 3,
	BOSS = 4,
	SHIELD = 5,
	SPITTER = 6,
	CARRIER = 7,
}

enum BossVariant {
	COLOSSUS = 0,
	THROWER = 1,
	NECROMANCER = 2,
	ICE_GOLEM = 3,
	BULLDOZER = 4,
}

signal boss_duel_started(boss: ZombieUnit)
signal boss_attack_hit(boss: ZombieUnit)
signal boss_special_attack(boss: ZombieUnit, variant: int)
signal spitter_attack(lane: int)
signal carrier_died(pos: Vector3)
signal despawned(zombie: ZombieUnit)

const DESPAWN_Z: float = 14.0
const HIT_FLASH_DURATION: float = 0.065
const DEATH_LINGER_DURATION: float = 0.45
const BOSS_DEATH_DURATION: float = 1.85
const SHOCKWAVE_DURATION: float = 0.32
const BOSS_DUEL_Z: float = -3.4
const BOSS_ATTACK_CYCLE_DURATION: float = 1.45
const BOSS_ATTACK_HIT_PHASE: float = 0.50
const SPITTER_STOP_Z: float = -12.5
const SPITTER_ATTACK_INTERVAL: float = 4.8

var zombie_type: ZombieType = ZombieType.BASIC
var boss_variant: BossVariant = BossVariant.COLOSSUS
var boss_enraged: bool = false
var max_hp: float = 2.0
var hp: float = 2.0
var move_speed: float = 6.0
var hit_radius: float = 0.55
var is_alive: bool = false
var is_dying: bool = false
var is_boss_dueling: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _pool: ObjectPool
var _hit_flash_timer: float = 0.0
var _is_flashing: bool = false
var _death_timer: float = 0.0
var _death_duration: float = DEATH_LINGER_DURATION
var _shockwave_timer: float = 0.0
var _boss_attack_timer: float = 0.0
var _boss_attack_hit_fired: bool = false
var _boss_special_timer: float = 2.8
var _spitter_attack_timer: float = SPITTER_ATTACK_INTERVAL
var _is_spitter_stopped: bool = false
var _anim_phase: float = 0.0
var _anim_frame_offset: int = 0
var _accum_anim_delta: float = 0.0
var _base_scale: float = 1.35
var _death_fall_dir: float = 1.0

@onready var _visual: Node3D = $Visual
@onready var _shadow: MeshInstance3D = $Shadow

# Procedural 3D rig nodes (built once per pooled instance, using shared static meshes/materials).
var _rig_built: bool = false
var _rig_root: Node3D
var _hip_pivot: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _left_shoulder: Node3D
var _right_shoulder: Node3D
var _left_leg: Node3D
var _right_leg: Node3D

var _torso_mesh: MeshInstance3D
var _pelvis_mesh: MeshInstance3D
var _bloated_belly: MeshInstance3D
var _scar_group: Node3D
var _scar_chest_a: MeshInstance3D
var _scar_chest_b: MeshInstance3D
var _blister_group: Node3D
var _blister_meshes: Array[MeshInstance3D] = []
var _shield_group: Node3D
var _shield_plate: MeshInstance3D
var _shield_trim: MeshInstance3D
var _shield_visor: MeshInstance3D
var _spitter_sac_group: Node3D
var _spitter_throat_sac: MeshInstance3D
var _spitter_back_sac: MeshInstance3D
var _carrier_sac_group: Node3D
var _carrier_sac_meshes: Array[MeshInstance3D] = []
var _ice_crest_group: Node3D
var _mech_ram_group: Node3D
var _head_mesh: MeshInstance3D
var _jaw_mesh: MeshInstance3D
var _mouth_mesh: MeshInstance3D
var _eye_left: MeshInstance3D
var _eye_right: MeshInstance3D
var _hair_group: Node3D
var _hair_cap: MeshInstance3D
var _hair_tuft_left: MeshInstance3D
var _hair_tuft_right: MeshInstance3D
var _horns_group: Node3D
var _horn_left: MeshInstance3D
var _horn_right: MeshInstance3D
var _crown_spike: MeshInstance3D

var _left_arm_mesh: MeshInstance3D
var _left_sleeve_mesh: MeshInstance3D
var _left_hand_mesh: MeshInstance3D
var _right_arm_mesh: MeshInstance3D
var _right_sleeve_mesh: MeshInstance3D
var _right_hand_mesh: MeshInstance3D
var _left_spike: MeshInstance3D
var _left_spike_outer: MeshInstance3D
var _right_spike: MeshInstance3D
var _right_spike_outer: MeshInstance3D
var _back_spike_left: MeshInstance3D
var _back_spike_right: MeshInstance3D

var _left_leg_mesh: MeshInstance3D
var _left_shorts_mesh: MeshInstance3D
var _left_foot_mesh: MeshInstance3D
var _right_leg_mesh: MeshInstance3D
var _right_shorts_mesh: MeshInstance3D
var _right_foot_mesh: MeshInstance3D

var _shockwave_sphere: MeshInstance3D
var _hp_bar_bg: MeshInstance3D
var _hp_bar_fill: MeshInstance3D

# Tracking arrays for fast zero-allocation hit-flash & death fade.
var _all_meshes: Array[MeshInstance3D] = []
var _flash_meshes: Array[MeshInstance3D] = []
var _normal_materials: Array[Material] = []

# Shared static mesh & material caches (built once for all 150+ pooled zombies).
static var _cache_ready: bool = false
static var _mesh_torso: BoxMesh
static var _mesh_pelvis: BoxMesh
static var _mesh_belly: SphereMesh
static var _mesh_scar: BoxMesh
static var _mesh_blister: SphereMesh
static var _mesh_shield_plate: BoxMesh
static var _mesh_shield_trim: BoxMesh
static var _mesh_shield_visor: BoxMesh
static var _mesh_bio_sac: SphereMesh
static var _mesh_mech_plow: BoxMesh
static var _mesh_head: BoxMesh
static var _mesh_jaw: BoxMesh
static var _mesh_mouth: BoxMesh
static var _mesh_hair_cap: BoxMesh
static var _mesh_hair_tuft: BoxMesh
static var _mesh_eye: SphereMesh
static var _mesh_limb: CapsuleMesh
static var _mesh_sleeve: BoxMesh
static var _mesh_shorts_leg: CylinderMesh
static var _mesh_hand: BoxMesh
static var _mesh_foot: BoxMesh
static var _mesh_spike: CylinderMesh
static var _mesh_horn: CylinderMesh
static var _mesh_shockwave: SphereMesh
static var _mesh_hp_bg: QuadMesh
static var _mesh_hp_fill: QuadMesh

static var _mat_hit_flash: StandardMaterial3D
static var _mat_shockwave: StandardMaterial3D
static var _mat_hp_bg: StandardMaterial3D
static var _mat_hp_fill: StandardMaterial3D
static var _mat_blister: StandardMaterial3D
static var _mat_molten_belly: StandardMaterial3D
static var _mat_shield_metal: StandardMaterial3D
static var _mat_shield_trim: StandardMaterial3D
static var _mat_shield_visor: StandardMaterial3D
static var _mat_toxic_acid: StandardMaterial3D
static var _mat_bio_sac: StandardMaterial3D
static var _mat_ice_crystal: StandardMaterial3D
static var _mat_mech_armor: StandardMaterial3D
static var _mat_mech_hazard: StandardMaterial3D
static var _mat_mouth: StandardMaterial3D
static var _mat_hair_runner: StandardMaterial3D
static var _mat_boss_scar: StandardMaterial3D
static var _mat_eye_basic: StandardMaterial3D
static var _mat_eye_runner: StandardMaterial3D
static var _mat_eye_exploder: StandardMaterial3D
static var _mat_eye_tank: StandardMaterial3D
static var _mat_eye_boss: StandardMaterial3D
static var _mat_eye_spitter: StandardMaterial3D
static var _mat_eye_carrier: StandardMaterial3D
static var _mat_eye_ice: StandardMaterial3D
static var _mat_eye_mech: StandardMaterial3D

# Per-archetype material dictionaries: skin, torso, pants, spike, eye
static var _archetype_mats: Dictionary = {}
static var _boss_variant_mats: Dictionary = {}


func _ready() -> void:
	_ensure_shared_cache()
	_ensure_rig()


func activate(pool: ObjectPool, type: ZombieType, spawn_pos: Vector3, hp_multiplier: float = 1.0, highway_scroll_speed: float = HighwayConfig.DEFAULT_SCROLL_SPEED) -> void:
	_ensure_shared_cache()
	_ensure_rig()

	_pool = pool
	zombie_type = type
	boss_variant = BossVariant.COLOSSUS
	boss_enraged = false
	position = spawn_pos
	scroll_speed_ref = highway_scroll_speed
	is_alive = true
	is_dying = false
	is_boss_dueling = false
	_hit_flash_timer = 0.0
	_is_flashing = false
	_death_timer = 0.0
	_shockwave_timer = 0.0
	_boss_attack_timer = 0.0
	_boss_attack_hit_fired = false
	_boss_special_timer = 3.2
	_spitter_attack_timer = 2.2
	_is_spitter_stopped = false
	_anim_phase = randf() * TAU
	_anim_frame_offset = randi() % 3
	_accum_anim_delta = 0.0
	_death_fall_dir = -1.0 if randf() < 0.5 else 1.0

	var shadow_scale := 1.25
	match type:
		ZombieType.BASIC:
			max_hp = 7.0 * hp_multiplier
			move_speed = 2.6
			hit_radius = 0.58
			_base_scale = 1.35
			shadow_scale = 1.25
		ZombieType.RUNNER:
			max_hp = 4.0 * hp_multiplier
			move_speed = 5.4
			hit_radius = 0.52
			_base_scale = 1.25
			shadow_scale = 1.15
		ZombieType.TANK:
			max_hp = 42.0 * hp_multiplier
			move_speed = 1.6
			hit_radius = 0.95
			_base_scale = 1.85
			shadow_scale = 2.10
		ZombieType.EXPLODER:
			max_hp = 16.0 * hp_multiplier
			move_speed = 2.2
			hit_radius = 0.74
			_base_scale = 1.45
			shadow_scale = 1.55
		ZombieType.BOSS:
			max_hp = 240.0 * hp_multiplier
			move_speed = 1.2
			hit_radius = 1.65
			_base_scale = 2.75
			shadow_scale = 3.40
		ZombieType.SHIELD:
			max_hp = 20.0 * hp_multiplier
			move_speed = 2.0
			hit_radius = 0.72
			_base_scale = 1.48
			shadow_scale = 1.50
		ZombieType.SPITTER:
			max_hp = 9.0 * hp_multiplier
			move_speed = 2.4
			hit_radius = 0.56
			_base_scale = 1.32
			shadow_scale = 1.25
		ZombieType.CARRIER:
			max_hp = 22.0 * hp_multiplier
			move_speed = 1.85
			hit_radius = 0.80
			_base_scale = 1.52
			shadow_scale = 1.65

	hp = max_hp
	if _shadow != null:
		_shadow.visible = true
		_shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale)
		_shadow.transparency = 0.0

	if _shockwave_sphere != null:
		_shockwave_sphere.visible = false
		_shockwave_sphere.scale = Vector3.ONE * 0.4
		_shockwave_sphere.transparency = 0.0

	_configure_rig_for_type(type)
	_update_tank_hp_bar()


func set_boss_variant(variant: BossVariant) -> void:
	boss_variant = variant
	if zombie_type != ZombieType.BOSS:
		return
	if variant == BossVariant.COLOSSUS:
		max_hp *= 1.15
		hp = max_hp
	elif variant == BossVariant.ICE_GOLEM:
		max_hp *= 1.10
		hp = max_hp
	elif variant == BossVariant.BULLDOZER:
		max_hp *= 1.20
		hp = max_hp
	_apply_boss_variant_visuals()


func get_boss_title() -> String:
	match boss_variant:
		BossVariant.THROWER:
			return "BOSS MIOTACZ"
		BossVariant.NECROMANCER:
			return "BOSS NEKROMANTA"
		BossVariant.ICE_GOLEM:
			return "BOSS LODOWY GOLEM"
		BossVariant.BULLDOZER:
			return "BOSS MECHANICZNY BULDOŻER"
		_:
			return "BOSS KOLOS"


func _update_tank_hp_bar() -> void:
	if _hp_bar_bg == null or _hp_bar_fill == null:
		return
	var show_bar := is_alive and (position.z >= -42.0 or hp < max_hp)
	_hp_bar_bg.visible = show_bar
	_hp_bar_fill.visible = show_bar
	if show_bar:
		var ratio := clampf(hp / maxf(0.01, max_hp), 0.0, 1.0)
		var bar_y := _base_scale * 1.47
		var bar_scale_x := clampf(_base_scale / 1.85, 0.65, 1.35)
		var fill_ratio := maxf(0.01, ratio)
		_hp_bar_bg.position = Vector3(0.0, bar_y, 0.0)
		_hp_bar_fill.position = Vector3(-0.69 * (1.0 - fill_ratio) * bar_scale_x, bar_y, 0.03)
		_hp_bar_bg.scale = Vector3(bar_scale_x, 1.0, 1.0)
		_hp_bar_fill.scale = Vector3(fill_ratio * bar_scale_x, 1.0, 1.0)


func take_damage(amount: float, bypass_shield: bool = false) -> bool:
	return apply_damage(amount, bypass_shield)


func apply_damage(amount: float, bypass_shield: bool = false) -> bool:
	if not is_alive:
		return false

	var final_amount := amount
	if zombie_type == ZombieType.SHIELD and not bypass_shield:
		final_amount *= 0.40

	hp -= final_amount
	_hit_flash_timer = HIT_FLASH_DURATION
	_set_hit_flash(true)

	if zombie_type == ZombieType.TANK:
		_update_tank_hp_bar()
	elif zombie_type == ZombieType.BOSS and not boss_enraged and hp <= max_hp * 0.40 and hp > 0.0:
		boss_enraged = true

	# Light knockback along -Z (disabled for dueling Boss and stopped Spitter so they stay planted).
	var knockback := 0.0
	if not ((zombie_type == ZombieType.BOSS and is_boss_dueling) or (zombie_type == ZombieType.SPITTER and _is_spitter_stopped)):
		knockback = 0.08 if (zombie_type == ZombieType.TANK or zombie_type == ZombieType.BOSS or zombie_type == ZombieType.SHIELD) else 0.24
	position.z -= knockback

	if hp <= 0.0:
		kill()
		return true
	return false


func kill() -> void:
	if not is_alive:
		return
	is_alive = false
	is_dying = true
	is_boss_dueling = false
	_is_spitter_stopped = false
	_hit_flash_timer = 0.0
	_set_hit_flash(false)
	_update_tank_hp_bar()

	if zombie_type == ZombieType.CARRIER:
		carrier_died.emit(position)

	_death_duration = BOSS_DEATH_DURATION if zombie_type == ZombieType.BOSS else DEATH_LINGER_DURATION
	_death_timer = _death_duration
	if _shadow != null:
		_shadow.visible = (zombie_type == ZombieType.BOSS)

	if zombie_type == ZombieType.EXPLODER and _shockwave_sphere != null:
		_shockwave_timer = SHOCKWAVE_DURATION
		_shockwave_sphere.visible = true
		_shockwave_sphere.scale = Vector3.ONE * 0.45
		_shockwave_sphere.transparency = 0.0


func deactivate() -> void:
	is_alive = false
	is_dying = false
	is_boss_dueling = false
	_is_spitter_stopped = false
	boss_enraged = false
	_hit_flash_timer = 0.0
	_set_hit_flash(false)
	_update_tank_hp_bar()
	if _shockwave_sphere != null:
		_shockwave_sphere.visible = false
	if _pool != null:
		_pool.release(self)


func start_boss_duel() -> void:
	if zombie_type != ZombieType.BOSS or not is_alive or is_boss_dueling:
		return
	is_boss_dueling = true
	scroll_speed_ref = 0.0
	position.z = BOSS_DUEL_Z
	_boss_attack_timer = 0.0
	_boss_attack_hit_fired = false
	_boss_special_timer = 3.2
	boss_duel_started.emit(self)


func _process(delta: float) -> void:
	if is_alive:
		if _hit_flash_timer > 0.0:
			_hit_flash_timer -= delta
			if _hit_flash_timer <= 0.0:
				_set_hit_flash(false)

		if zombie_type == ZombieType.BOSS and is_boss_dueling:
			position.x = lerpf(position.x, HighwayConfig.CENTER_LANE_X, 1.0 - exp(-8.0 * delta))
			position.z = BOSS_DUEL_Z
			var cycle_dur := BOSS_ATTACK_CYCLE_DURATION * (0.72 if boss_enraged else 1.0)
			_boss_attack_timer += delta
			var phase := _boss_attack_timer / cycle_dur
			if not _boss_attack_hit_fired and phase >= BOSS_ATTACK_HIT_PHASE:
				_boss_attack_hit_fired = true
				boss_attack_hit.emit(self)
			if _boss_attack_timer >= cycle_dur:
				_boss_attack_timer -= cycle_dur
				_boss_attack_hit_fired = false
				phase = _boss_attack_timer / cycle_dur

			_boss_special_timer -= delta
			if _boss_special_timer <= 0.0:
				_boss_special_timer = 3.6 if boss_enraged else 4.8
				boss_special_attack.emit(self, int(boss_variant))

			_animate_boss_attack(phase)
			return

		if zombie_type == ZombieType.SPITTER and (_is_spitter_stopped or position.z >= SPITTER_STOP_Z):
			_is_spitter_stopped = true
			position.z = SPITTER_STOP_Z
			_spitter_attack_timer -= delta
			if _spitter_attack_timer <= 0.0:
				_spitter_attack_timer = SPITTER_ATTACK_INTERVAL
				spitter_attack.emit(int(HighwayConfig.get_lane_from_x(position.x)))
			_animate_alive(delta + _accum_anim_delta)
			_accum_anim_delta = 0.0
			return

		# Move toward player at road speed + zombie's own forward ground speed.
		position.z += (scroll_speed_ref + move_speed) * delta
		if _hp_bar_bg != null and not _hp_bar_bg.visible and position.z >= -42.0:
			_update_tank_hp_bar()

		if zombie_type == ZombieType.BOSS:
			position.x = lerpf(position.x, HighwayConfig.CENTER_LANE_X, 1.0 - exp(-4.0 * delta))
			if position.z >= BOSS_DUEL_Z:
				start_boss_duel()
				return

		if position.z < -55.0:
			_accum_anim_delta = 0.0
		elif position.z < -35.0:
			_accum_anim_delta += delta
			if (Engine.get_process_frames() + _anim_frame_offset) % 3 == 0:
				_animate_alive(_accum_anim_delta)
				_accum_anim_delta = 0.0
		else:
			_animate_alive(delta + _accum_anim_delta)
			_accum_anim_delta = 0.0

		if position.z >= DESPAWN_Z:
			despawned.emit(self)
			deactivate()

	elif is_dying:
		# Boss stays framed while collapsing; regular zombie corpses stay planted on the road.
		var slide_mult := 0.15 if zombie_type == ZombieType.BOSS else 1.0
		position.z += scroll_speed_ref * slide_mult * delta
		_death_timer -= delta

		if _shockwave_timer > 0.0 and _shockwave_sphere != null:
			_shockwave_timer -= delta
			var sw_t := clampf(1.0 - (_shockwave_timer / SHOCKWAVE_DURATION), 0.0, 1.0)
			var sw_scale := lerpf(0.45, 4.4, sw_t)
			_shockwave_sphere.scale = Vector3.ONE * sw_scale
			_shockwave_sphere.transparency = clampf(sw_t * sw_t, 0.0, 1.0)
			if _shockwave_timer <= 0.0:
				_shockwave_sphere.visible = false

		_animate_death()

		if _death_timer <= 0.0:
			deactivate()


func _animate_alive(delta: float) -> void:
	var freq := 7.5
	match zombie_type:
		ZombieType.RUNNER:
			freq = 15.0
		ZombieType.EXPLODER:
			freq = 6.8
		ZombieType.TANK:
			freq = 5.2
		ZombieType.BOSS:
			freq = 3.8
		ZombieType.SHIELD:
			freq = 6.0
		ZombieType.SPITTER:
			freq = 8.2
		ZombieType.CARRIER:
			freq = 5.8

	_anim_phase += delta * freq
	var s := sin(_anim_phase)
	var c := cos(_anim_phase)
	var abs_s := absf(s)

	match zombie_type:
		ZombieType.BASIC:
			# Shambling lurch with outstretched zombie arms.
			_hip_pivot.position.y = 0.56 + abs_s * 0.04
			_torso_pivot.rotation = Vector3(0.20 + abs_s * 0.05, s * 0.08, c * 0.09)
			_head_pivot.rotation = Vector3(-0.08 + c * 0.07, s * 0.08, 0.12)
			_left_shoulder.rotation = Vector3(-1.22 + s * 0.22, 0.0, -0.08)
			_right_shoulder.rotation = Vector3(-1.14 - s * 0.22, 0.0, 0.08)
			_left_leg.rotation = Vector3(s * 0.52, 0.0, 0.0)
			_right_leg.rotation = Vector3(-s * 0.52, 0.0, 0.0)

		ZombieType.RUNNER:
			# Hunched forward aggressive crimson sprint.
			_hip_pivot.position.y = 0.53 + abs_s * 0.09
			_torso_pivot.rotation = Vector3(0.52 + abs_s * 0.08, s * 0.16, c * 0.06)
			_head_pivot.rotation = Vector3(-0.36 + c * 0.06, -s * 0.10, 0.0)
			_left_shoulder.rotation = Vector3(-0.55 + s * 0.95, 0.0, -0.14)
			_right_shoulder.rotation = Vector3(-0.55 - s * 0.95, 0.0, 0.14)
			_left_leg.rotation = Vector3(-s * 0.92, 0.0, 0.0)
			_right_leg.rotation = Vector3(s * 0.92, 0.0, 0.0)

		ZombieType.EXPLODER:
			# Heavy waddle + pulsing molten-orange blisters.
			_hip_pivot.position.y = 0.55 + abs_s * 0.05
			_torso_pivot.rotation = Vector3(0.14, s * 0.10, c * 0.14)
			_head_pivot.rotation = Vector3(0.05, -s * 0.08, -c * 0.08)
			_left_shoulder.rotation = Vector3(-0.85 + s * 0.30, 0.0, -0.26)
			_right_shoulder.rotation = Vector3(-0.85 - s * 0.30, 0.0, 0.26)
			_left_leg.rotation = Vector3(s * 0.44, 0.0, -0.05)
			_right_leg.rotation = Vector3(-s * 0.44, 0.0, 0.05)
			var pulse := 1.0 + 0.18 * sin(_anim_phase * 1.4)
			for b in _blister_meshes:
				b.scale = Vector3.ONE * pulse

		ZombieType.TANK:
			# Hulking broad-shouldered stomp.
			_hip_pivot.position.y = 0.56 + abs_s * 0.06
			_torso_pivot.rotation = Vector3(0.18 + abs_s * 0.04, s * 0.12, c * 0.08)
			_head_pivot.rotation = Vector3(-0.08, -s * 0.06, 0.0)
			_left_shoulder.rotation = Vector3(-0.68 + s * 0.46, 0.0, -0.18)
			_right_shoulder.rotation = Vector3(-0.68 - s * 0.46, 0.0, 0.18)
			_left_leg.rotation = Vector3(-s * 0.56, 0.0, 0.0)
			_right_leg.rotation = Vector3(s * 0.56, 0.0, 0.0)

		ZombieType.BOSS:
			# Towering menacing stride.
			_hip_pivot.position.y = 0.57 + abs_s * 0.05
			_torso_pivot.rotation = Vector3(0.14 + abs_s * 0.03, s * 0.10, c * 0.06)
			_head_pivot.rotation = Vector3(-0.06, -s * 0.05, 0.0)
			_left_shoulder.rotation = Vector3(-0.75 + s * 0.38, 0.0, -0.20)
			_right_shoulder.rotation = Vector3(-0.75 - s * 0.38, 0.0, 0.20)
			_left_leg.rotation = Vector3(-s * 0.48, 0.0, 0.0)
			_right_leg.rotation = Vector3(s * 0.48, 0.0, 0.0)

		ZombieType.SHIELD:
			# Braced riot-shield march with steady forward stance.
			_hip_pivot.position.y = 0.55 + abs_s * 0.03
			_torso_pivot.rotation = Vector3(0.10 + abs_s * 0.03, s * 0.04, c * 0.04)
			_head_pivot.rotation = Vector3(-0.04, s * 0.04, 0.0)
			_left_shoulder.rotation = Vector3(-1.05 + s * 0.10, 0.0, 0.25)
			_right_shoulder.rotation = Vector3(-0.90 - s * 0.25, 0.0, 0.10)
			_left_leg.rotation = Vector3(s * 0.44, 0.0, 0.0)
			_right_leg.rotation = Vector3(-s * 0.44, 0.0, 0.0)

		ZombieType.SPITTER:
			# Hunched toxic spitter with pulsing acid sac (sways in place when stopped).
			if _is_spitter_stopped:
				_hip_pivot.position.y = 0.54 + abs_s * 0.02
				_torso_pivot.rotation = Vector3(0.28 + s * 0.06, c * 0.08, 0.0)
				_head_pivot.rotation = Vector3(-0.20 + s * 0.12, 0.0, 0.0)
				_left_shoulder.rotation = Vector3(-0.95 + s * 0.14, 0.0, -0.18)
				_right_shoulder.rotation = Vector3(-0.95 + s * 0.14, 0.0, 0.18)
				_left_leg.rotation = Vector3(-0.12, 0.0, 0.0)
				_right_leg.rotation = Vector3(0.12, 0.0, 0.0)
			else:
				_hip_pivot.position.y = 0.54 + abs_s * 0.05
				_torso_pivot.rotation = Vector3(0.32 + abs_s * 0.05, s * 0.10, c * 0.07)
				_head_pivot.rotation = Vector3(-0.22 + c * 0.06, -s * 0.08, 0.0)
				_left_shoulder.rotation = Vector3(-0.85 + s * 0.42, 0.0, -0.15)
				_right_shoulder.rotation = Vector3(-0.85 - s * 0.42, 0.0, 0.15)
				_left_leg.rotation = Vector3(s * 0.62, 0.0, 0.0)
				_right_leg.rotation = Vector3(-s * 0.62, 0.0, 0.0)
			var acid_pulse := 1.0 + 0.16 * sin(_anim_phase * 1.5)
			if _spitter_throat_sac != null:
				_spitter_throat_sac.scale = Vector3.ONE * acid_pulse
			if _spitter_back_sac != null:
				_spitter_back_sac.scale = Vector3.ONE * (1.15 * acid_pulse)

		ZombieType.CARRIER:
			# Heavy hunched waddle under swollen pulsing bio-sacs.
			_hip_pivot.position.y = 0.54 + abs_s * 0.05
			_torso_pivot.rotation = Vector3(0.24 + abs_s * 0.04, s * 0.09, c * 0.12)
			_head_pivot.rotation = Vector3(-0.10, -s * 0.06, -c * 0.06)
			_left_shoulder.rotation = Vector3(-0.92 + s * 0.28, 0.0, -0.24)
			_right_shoulder.rotation = Vector3(-0.92 - s * 0.28, 0.0, 0.24)
			_left_leg.rotation = Vector3(s * 0.46, 0.0, -0.05)
			_right_leg.rotation = Vector3(-s * 0.46, 0.0, 0.05)
			var bio_pulse := 1.0 + 0.15 * sin(_anim_phase * 1.3)
			for sac in _carrier_sac_meshes:
				sac.scale = Vector3.ONE * bio_pulse


func _animate_boss_attack(phase: float) -> void:
	var p := clampf(phase, 0.0, 1.0)
	if p < 0.42:
		# Phase 1: Wind-up & roar (raise both arms overhead, lean back).
		var t := p / 0.42
		var e := 1.0 - pow(1.0 - t, 2.0)
		_hip_pivot.position.y = lerpf(0.57, 0.66, e)
		_torso_pivot.rotation = Vector3(lerpf(0.14, -0.34, e), 0.0, 0.0)
		_head_pivot.rotation = Vector3(lerpf(-0.06, -0.45, e), 0.0, 0.0)
		_left_shoulder.rotation = Vector3(lerpf(-0.75, -2.35, e), 0.0, lerpf(-0.20, -0.36, e))
		_right_shoulder.rotation = Vector3(lerpf(-0.75, -2.35, e), 0.0, lerpf(0.20, 0.36, e))
		_left_leg.rotation = Vector3(lerpf(0.0, -0.22, e), 0.0, 0.0)
		_right_leg.rotation = Vector3(lerpf(0.0, 0.22, e), 0.0, 0.0)
	elif p < 0.58:
		# Phase 2: Heavy forward slam into the squad!
		var t := (p - 0.42) / 0.16
		var e := t * t
		_hip_pivot.position.y = lerpf(0.66, 0.42, e)
		_torso_pivot.rotation = Vector3(lerpf(-0.34, 0.62, e), 0.0, 0.0)
		_head_pivot.rotation = Vector3(lerpf(-0.45, 0.24, e), 0.0, 0.0)
		_left_shoulder.rotation = Vector3(lerpf(-2.35, -0.30, e), 0.0, lerpf(-0.36, -0.16, e))
		_right_shoulder.rotation = Vector3(lerpf(-2.35, -0.30, e), 0.0, lerpf(0.36, 0.16, e))
		_left_leg.rotation = Vector3(lerpf(-0.22, -0.36, e), 0.0, 0.0)
		_right_leg.rotation = Vector3(lerpf(0.22, 0.32, e), 0.0, 0.0)
	else:
		# Phase 3: Recover back to menacing ready stance for next slam.
		var t := (p - 0.58) / 0.42
		var e := 1.0 - pow(1.0 - t, 2.0)
		_hip_pivot.position.y = lerpf(0.42, 0.57, e)
		_torso_pivot.rotation = Vector3(lerpf(0.62, 0.14, e), 0.0, 0.0)
		_head_pivot.rotation = Vector3(lerpf(0.24, -0.06, e), 0.0, 0.0)
		_left_shoulder.rotation = Vector3(lerpf(-0.30, -0.75, e), 0.0, lerpf(-0.16, -0.20, e))
		_right_shoulder.rotation = Vector3(lerpf(-0.30, -0.75, e), 0.0, lerpf(0.16, 0.20, e))
		_left_leg.rotation = Vector3(lerpf(-0.36, 0.0, e), 0.0, 0.0)
		_right_leg.rotation = Vector3(lerpf(0.32, 0.0, e), 0.0, 0.0)


func _animate_death() -> void:
	var progress := clampf(1.0 - (_death_timer / maxf(0.01, _death_duration)), 0.0, 1.0)

	if zombie_type == ZombieType.BOSS:
		# Dramatic 1.85s 3D kneel-then-collapse death animation.
		if progress < 0.42:
			# Phase 1: Kneel down heavily.
			var k := clampf(progress / 0.42, 0.0, 1.0)
			var ease_k := 1.0 - pow(1.0 - k, 2.0)
			_hip_pivot.position.y = lerpf(0.57, 0.24, ease_k)
			_torso_pivot.rotation = Vector3(lerpf(0.14, 0.62, ease_k), 0.0, 0.0)
			_head_pivot.rotation = Vector3(lerpf(-0.06, 0.48, ease_k), 0.0, 0.0)
			_left_shoulder.rotation = Vector3(lerpf(-0.75, -0.15, ease_k), 0.0, -0.22)
			_right_shoulder.rotation = Vector3(lerpf(-0.75, -0.15, ease_k), 0.0, 0.22)
			_left_leg.rotation = Vector3(lerpf(0.0, -0.85, ease_k), 0.0, 0.0)
			_right_leg.rotation = Vector3(lerpf(0.0, 0.65, ease_k), 0.0, 0.0)
			_rig_root.position.y = 0.0
			_rig_root.rotation = Vector3.ZERO
			_set_mesh_transparency(0.0)
		elif progress < 0.78:
			# Phase 2: Collapse forward onto the highway.
			var f := clampf((progress - 0.42) / 0.36, 0.0, 1.0)
			var ease_f := f * f
			_hip_pivot.position.y = 0.24
			_torso_pivot.rotation = Vector3(0.62, 0.0, 0.0)
			_head_pivot.rotation = Vector3(0.48, 0.0, 0.0)
			_rig_root.rotation = Vector3(lerpf(0.0, 1.44, ease_f), 0.0, lerpf(0.0, 0.20 * _death_fall_dir, ease_f))
			_rig_root.position.y = lerpf(0.0, -0.16 * _base_scale, ease_f)
			_set_mesh_transparency(0.0)
		else:
			# Phase 3: Final fade and sink into the asphalt.
			var s := clampf((progress - 0.78) / 0.22, 0.0, 1.0)
			_rig_root.rotation = Vector3(1.44, 0.0, 0.20 * _death_fall_dir)
			_rig_root.position.y = lerpf(-0.16 * _base_scale, -0.72 * _base_scale, s)
			_set_mesh_transparency(s)
			if _shadow != null:
				_shadow.transparency = s
	else:
		# Regular zombies: quick collapse, sink, and fade out.
		var fall_t := clampf(progress / 0.48, 0.0, 1.0)
		var ease_fall := 1.0 - pow(1.0 - fall_t, 2.0)
		_rig_root.rotation = Vector3(lerpf(0.0, 1.38, ease_fall), 0.0, lerpf(0.0, 0.32 * _death_fall_dir, ease_fall))
		_rig_root.position.y = lerpf(0.0, -0.68 * _base_scale, progress)

		var fade_t := clampf((progress - 0.35) / 0.65, 0.0, 1.0)
		_set_mesh_transparency(fade_t)
		var shrink := lerpf(_base_scale, _base_scale * 0.72, fade_t)
		_rig_root.scale = Vector3.ONE * shrink


func _configure_rig_for_type(type: ZombieType) -> void:
	_rig_root.position = Vector3.ZERO
	_rig_root.rotation = Vector3.ZERO
	_rig_root.scale = Vector3.ONE * _base_scale

	_hip_pivot.position = Vector3(0.0, 0.56, 0.0)
	_torso_pivot.rotation = Vector3.ZERO
	_head_pivot.rotation = Vector3.ZERO
	_left_shoulder.rotation = Vector3.ZERO
	_right_shoulder.rotation = Vector3.ZERO
	_left_leg.rotation = Vector3.ZERO
	_right_leg.rotation = Vector3.ZERO
	_set_mesh_transparency(0.0)

	# Archetype-specific part visibility & proportions.
	var is_basic := (type == ZombieType.BASIC)
	var is_runner := (type == ZombieType.RUNNER)
	var is_exploder := (type == ZombieType.EXPLODER)
	var is_tank := (type == ZombieType.TANK)
	var is_boss := (type == ZombieType.BOSS)
	var is_shield := (type == ZombieType.SHIELD)
	var is_spitter := (type == ZombieType.SPITTER)
	var is_carrier := (type == ZombieType.CARRIER)
	var has_shirt := (is_basic or is_runner or is_shield)
	var has_spikes := (is_tank or is_boss)

	_bloated_belly.visible = is_exploder
	_blister_group.visible = is_exploder
	_shield_group.visible = is_shield
	_spitter_sac_group.visible = is_spitter
	_carrier_sac_group.visible = is_carrier
	_ice_crest_group.visible = false
	_mech_ram_group.visible = false
	_hair_group.visible = is_runner
	_left_sleeve_mesh.visible = has_shirt
	_right_sleeve_mesh.visible = has_shirt
	_left_shorts_mesh.visible = is_exploder
	_right_shorts_mesh.visible = is_exploder
	_scar_group.visible = is_boss

	_left_spike.visible = has_spikes
	_left_spike_outer.visible = has_spikes
	_right_spike.visible = has_spikes
	_right_spike_outer.visible = has_spikes
	_back_spike_left.visible = has_spikes
	_back_spike_right.visible = has_spikes
	_horns_group.visible = is_boss

	# Proportions per archetype.
	if is_runner:
		_torso_mesh.scale = Vector3(0.88, 1.00, 0.84)
		_pelvis_mesh.scale = Vector3(0.90, 1.0, 0.88)
		_left_shoulder.position = Vector3(-0.22, 0.44, 0.0)
		_right_shoulder.position = Vector3(0.22, 0.44, 0.0)
		_left_arm_mesh.scale = Vector3(0.86, 1.02, 0.86)
		_right_arm_mesh.scale = Vector3(0.86, 1.02, 0.86)
		_left_leg_mesh.scale = Vector3(0.88, 1.04, 0.88)
		_right_leg_mesh.scale = Vector3(0.88, 1.04, 0.88)
	elif is_exploder:
		_torso_mesh.scale = Vector3(1.36, 0.96, 1.38)
		_pelvis_mesh.scale = Vector3(1.34, 1.10, 1.32)
		_left_shoulder.position = Vector3(-0.32, 0.43, 0.0)
		_right_shoulder.position = Vector3(0.32, 0.43, 0.0)
		_left_arm_mesh.scale = Vector3(1.16, 0.96, 1.16)
		_right_arm_mesh.scale = Vector3(1.16, 0.96, 1.16)
		_left_leg_mesh.scale = Vector3(1.15, 0.94, 1.15)
		_right_leg_mesh.scale = Vector3(1.15, 0.94, 1.15)
		for b in _blister_meshes:
			b.scale = Vector3.ONE
	elif is_shield:
		_torso_mesh.scale = Vector3(1.20, 1.04, 1.14)
		_pelvis_mesh.scale = Vector3(1.14, 1.02, 1.08)
		_left_shoulder.position = Vector3(-0.28, 0.45, 0.0)
		_right_shoulder.position = Vector3(0.28, 0.45, 0.0)
		_left_arm_mesh.scale = Vector3(1.12, 1.0, 1.12)
		_right_arm_mesh.scale = Vector3(1.12, 1.0, 1.12)
		_left_leg_mesh.scale = Vector3(1.12, 1.0, 1.12)
		_right_leg_mesh.scale = Vector3(1.12, 1.0, 1.12)
	elif is_spitter:
		_torso_mesh.scale = Vector3(0.92, 0.98, 0.94)
		_pelvis_mesh.scale = Vector3(0.92, 1.0, 0.92)
		_left_shoulder.position = Vector3(-0.23, 0.43, 0.0)
		_right_shoulder.position = Vector3(0.23, 0.43, 0.0)
		_left_arm_mesh.scale = Vector3(0.88, 1.04, 0.88)
		_right_arm_mesh.scale = Vector3(0.88, 1.04, 0.88)
		_left_leg_mesh.scale = Vector3(0.92, 1.02, 0.92)
		_right_leg_mesh.scale = Vector3(0.92, 1.02, 0.92)
		if _spitter_throat_sac != null:
			_spitter_throat_sac.scale = Vector3.ONE
		if _spitter_back_sac != null:
			_spitter_back_sac.scale = Vector3.ONE * 1.15
	elif is_carrier:
		_torso_mesh.scale = Vector3(1.28, 1.02, 1.24)
		_pelvis_mesh.scale = Vector3(1.22, 1.04, 1.18)
		_left_shoulder.position = Vector3(-0.31, 0.44, 0.0)
		_right_shoulder.position = Vector3(0.31, 0.44, 0.0)
		_left_arm_mesh.scale = Vector3(1.10, 0.98, 1.10)
		_right_arm_mesh.scale = Vector3(1.10, 0.98, 1.10)
		_left_leg_mesh.scale = Vector3(1.10, 0.96, 1.10)
		_right_leg_mesh.scale = Vector3(1.10, 0.96, 1.10)
		for sac in _carrier_sac_meshes:
			sac.scale = Vector3.ONE
	elif is_boss:
		_torso_mesh.scale = Vector3(1.56, 1.10, 1.36)
		_pelvis_mesh.scale = Vector3(1.44, 1.05, 1.24)
		_left_shoulder.position = Vector3(-0.42, 0.48, 0.0)
		_right_shoulder.position = Vector3(0.42, 0.48, 0.0)
		_left_arm_mesh.scale = Vector3(1.44, 1.08, 1.44)
		_right_arm_mesh.scale = Vector3(1.44, 1.08, 1.44)
		_left_leg_mesh.scale = Vector3(1.36, 1.05, 1.36)
		_right_leg_mesh.scale = Vector3(1.36, 1.05, 1.36)
	elif is_tank:
		_torso_mesh.scale = Vector3(1.48, 1.08, 1.28)
		_pelvis_mesh.scale = Vector3(1.36, 1.02, 1.18)
		_left_shoulder.position = Vector3(-0.39, 0.47, 0.0)
		_right_shoulder.position = Vector3(0.39, 0.47, 0.0)
		_left_arm_mesh.scale = Vector3(1.36, 1.04, 1.36)
		_right_arm_mesh.scale = Vector3(1.36, 1.04, 1.36)
		_left_leg_mesh.scale = Vector3(1.28, 1.02, 1.28)
		_right_leg_mesh.scale = Vector3(1.28, 1.02, 1.28)
	else:
		# BASIC
		_torso_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_pelvis_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_left_shoulder.position = Vector3(-0.24, 0.44, 0.0)
		_right_shoulder.position = Vector3(0.24, 0.44, 0.0)
		_left_arm_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_right_arm_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_left_leg_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_right_leg_mesh.scale = Vector3(1.0, 1.0, 1.0)

	_apply_archetype_materials(_archetype_mats[type], is_exploder)


func _apply_archetype_materials(mats: Dictionary, is_exploder: bool) -> void:
	var mat_skin: Material = mats["skin"]
	var mat_torso: Material = mats["torso"]
	var mat_pants: Material = mats["pants"]
	var mat_spike: Material = mats["spike"]
	var mat_eye: Material = mats["eye"]

	_torso_mesh.material_override = mat_torso
	_pelvis_mesh.material_override = mat_pants
	_bloated_belly.material_override = _mat_molten_belly
	_scar_chest_a.material_override = _mat_boss_scar
	_scar_chest_b.material_override = _mat_boss_scar
	_head_mesh.material_override = mat_skin
	_jaw_mesh.material_override = mat_skin
	_mouth_mesh.material_override = _mat_mouth
	_hair_cap.material_override = _mat_hair_runner
	_hair_tuft_left.material_override = _mat_hair_runner
	_hair_tuft_right.material_override = _mat_hair_runner
	_left_arm_mesh.material_override = mat_skin
	_left_sleeve_mesh.material_override = mat_torso
	_left_hand_mesh.material_override = mat_skin
	_right_arm_mesh.material_override = mat_skin
	_right_sleeve_mesh.material_override = mat_torso
	_right_hand_mesh.material_override = mat_skin
	_left_spike.material_override = mat_spike
	_left_spike_outer.material_override = mat_spike
	_right_spike.material_override = mat_spike
	_right_spike_outer.material_override = mat_spike
	_back_spike_left.material_override = mat_spike
	_back_spike_right.material_override = mat_spike
	_horn_left.material_override = mat_spike
	_horn_right.material_override = mat_spike
	_crown_spike.material_override = mat_spike
	# EXPLODER wears olive-brown shorts over bare legs; all other archetypes wear torn pants to the ankle with bare feet.
	_left_leg_mesh.material_override = mat_skin if is_exploder else mat_pants
	_left_shorts_mesh.material_override = mat_pants
	_left_foot_mesh.material_override = mat_skin
	_right_leg_mesh.material_override = mat_skin if is_exploder else mat_pants
	_right_shorts_mesh.material_override = mat_pants
	_right_foot_mesh.material_override = mat_skin
	_eye_left.material_override = mat_eye
	_eye_right.material_override = mat_eye

	# Cache normal materials for fast hit-flash restore.
	_normal_materials.clear()
	for m in _flash_meshes:
		_normal_materials.append(m.material_override)


func _apply_boss_variant_visuals() -> void:
	if zombie_type != ZombieType.BOSS:
		return
	var is_ice := (boss_variant == BossVariant.ICE_GOLEM)
	var is_mech := (boss_variant == BossVariant.BULLDOZER)
	_ice_crest_group.visible = is_ice
	_mech_ram_group.visible = is_mech
	_scar_group.visible = not is_ice and not is_mech
	if _boss_variant_mats.has(boss_variant):
		_apply_archetype_materials(_boss_variant_mats[boss_variant], false)
	else:
		_apply_archetype_materials(_archetype_mats[ZombieType.BOSS], false)


func _set_hit_flash(active: bool) -> void:
	if _is_flashing == active:
		return
	_is_flashing = active
	if active:
		for m in _flash_meshes:
			m.material_override = _mat_hit_flash
	else:
		var count := mini(_flash_meshes.size(), _normal_materials.size())
		for i in range(count):
			_flash_meshes[i].material_override = _normal_materials[i]


func _set_mesh_transparency(t: float) -> void:
	for m in _all_meshes:
		m.transparency = t


func _ensure_rig() -> void:
	if _rig_built:
		return
	_rig_built = true

	var parent_node: Node3D = _visual if _visual != null else self

	_rig_root = Node3D.new()
	_rig_root.name = "RigRoot"
	parent_node.add_child(_rig_root)

	_hip_pivot = Node3D.new()
	_hip_pivot.name = "HipPivot"
	_hip_pivot.position = Vector3(0.0, 0.56, 0.0)
	_rig_root.add_child(_hip_pivot)

	_pelvis_mesh = _add_mesh(_hip_pivot, "PelvisMesh", _mesh_pelvis, Vector3(0.0, 0.0, 0.0), Vector3.ZERO, true)

	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(0.0, 0.04, 0.0)
	_hip_pivot.add_child(_torso_pivot)

	_torso_mesh = _add_mesh(_torso_pivot, "TorsoMesh", _mesh_torso, Vector3(0.0, 0.24, 0.0), Vector3.ZERO, true)
	_bloated_belly = _add_mesh(_torso_pivot, "BloatedBelly", _mesh_belly, Vector3(0.0, 0.19, 0.14), Vector3.ZERO, true)

	# Dark scarred ridges on chest/shoulder for BOSS.
	_scar_group = Node3D.new()
	_scar_group.name = "ScarGroup"
	_torso_pivot.add_child(_scar_group)
	_scar_chest_a = _add_mesh(_scar_group, "ScarChestA", _mesh_scar, Vector3(-0.08, 0.28, 0.16), Vector3(0.0, 0.0, 0.42), true)
	_scar_chest_b = _add_mesh(_scar_group, "ScarChestB", _mesh_scar, Vector3(0.10, 0.22, 0.16), Vector3(0.0, 0.0, -0.55), true)

	# Back bone spikes for TANK and BOSS.
	_back_spike_left = _add_mesh(_torso_pivot, "BackSpikeLeft", _mesh_spike, Vector3(-0.16, 0.46, -0.14), Vector3(-0.42, 0.0, 0.22), true)
	_back_spike_right = _add_mesh(_torso_pivot, "BackSpikeRight", _mesh_spike, Vector3(0.16, 0.46, -0.14), Vector3(-0.42, 0.0, -0.22), true)

	# Glowing yellow-orange molten blisters for EXPLODER.
	_blister_group = Node3D.new()
	_blister_group.name = "BlisterGroup"
	_torso_pivot.add_child(_blister_group)
	var blister_offsets: Array[Vector3] = [
		Vector3(0.12, 0.25, 0.27),
		Vector3(-0.14, 0.16, 0.26),
		Vector3(0.02, 0.35, 0.21),
		Vector3(0.24, 0.34, 0.05),
		Vector3(-0.22, 0.30, -0.10),
	]
	var blister_scales: Array[float] = [1.18, 0.96, 0.88, 1.05, 0.92]
	for i in range(blister_offsets.size()):
		var bm := _add_mesh(_blister_group, "Blister_%d" % i, _mesh_blister, blister_offsets[i], Vector3.ZERO, false)
		bm.material_override = _mat_blister
		bm.scale = Vector3.ONE * blister_scales[i]
		_blister_meshes.append(bm)

	# Metallic riot shield on front for SHIELD (Tarczownik).
	_shield_group = Node3D.new()
	_shield_group.name = "ShieldGroup"
	_torso_pivot.add_child(_shield_group)
	_shield_plate = _add_mesh(_shield_group, "ShieldPlate", _mesh_shield_plate, Vector3(0.0, 0.16, 0.28), Vector3(-0.06, 0.0, 0.0), true)
	_shield_plate.material_override = _mat_shield_metal
	_shield_trim = _add_mesh(_shield_group, "ShieldTrim", _mesh_shield_trim, Vector3(0.0, 0.34, 0.29), Vector3(-0.06, 0.0, 0.0), true)
	_shield_trim.material_override = _mat_shield_trim
	_shield_visor = _add_mesh(_shield_group, "ShieldVisor", _mesh_shield_visor, Vector3(0.0, 0.42, 0.295), Vector3(-0.06, 0.0, 0.0), false)
	_shield_visor.material_override = _mat_shield_visor

	# Glowing toxic/acid sacs for SPITTER (Plujka).
	_spitter_sac_group = Node3D.new()
	_spitter_sac_group.name = "SpitterSacGroup"
	_torso_pivot.add_child(_spitter_sac_group)
	_spitter_throat_sac = _add_mesh(_spitter_sac_group, "SpitterThroatSac", _mesh_bio_sac, Vector3(0.0, 0.36, 0.15), Vector3.ZERO, false)
	_spitter_throat_sac.material_override = _mat_toxic_acid
	_spitter_back_sac = _add_mesh(_spitter_sac_group, "SpitterBackSac", _mesh_bio_sac, Vector3(0.0, 0.28, -0.17), Vector3.ZERO, false)
	_spitter_back_sac.material_override = _mat_toxic_acid

	# Swollen bio-sacs for CARRIER (Nosiciel).
	_carrier_sac_group = Node3D.new()
	_carrier_sac_group.name = "CarrierSacGroup"
	_torso_pivot.add_child(_carrier_sac_group)
	var carrier_offsets: Array[Vector3] = [
		Vector3(0.0, 0.30, -0.19),
		Vector3(-0.20, 0.26, 0.04),
		Vector3(0.20, 0.26, 0.04),
	]
	var carrier_scales: Array[float] = [1.35, 1.05, 1.05]
	for i in range(carrier_offsets.size()):
		var cs := _add_mesh(_carrier_sac_group, "CarrierSac_%d" % i, _mesh_bio_sac, carrier_offsets[i], Vector3.ZERO, false)
		cs.material_override = _mat_bio_sac
		cs.scale = Vector3.ONE * carrier_scales[i]
		_carrier_sac_meshes.append(cs)

	# Crystalline ice shards for ICE_GOLEM boss variant.
	_ice_crest_group = Node3D.new()
	_ice_crest_group.name = "IceCrestGroup"
	_torso_pivot.add_child(_ice_crest_group)
	var ice_a := _add_mesh(_ice_crest_group, "IceShardCenter", _mesh_horn, Vector3(0.0, 0.42, -0.18), Vector3(-0.55, 0.0, 0.0), false)
	ice_a.material_override = _mat_ice_crystal
	var ice_b := _add_mesh(_ice_crest_group, "IceShardLeft", _mesh_horn, Vector3(-0.24, 0.38, -0.14), Vector3(-0.45, 0.0, 0.45), false)
	ice_b.material_override = _mat_ice_crystal
	var ice_c := _add_mesh(_ice_crest_group, "IceShardRight", _mesh_horn, Vector3(0.24, 0.38, -0.14), Vector3(-0.45, 0.0, -0.45), false)
	ice_c.material_override = _mat_ice_crystal

	# Armored mech-ram plow for BULLDOZER boss variant.
	_mech_ram_group = Node3D.new()
	_mech_ram_group.name = "MechRamGroup"
	_torso_pivot.add_child(_mech_ram_group)
	var ram_plow := _add_mesh(_mech_ram_group, "MechRamPlow", _mesh_mech_plow, Vector3(0.0, 0.14, 0.25), Vector3(0.18, 0.0, 0.0), true)
	ram_plow.material_override = _mat_mech_armor
	var ram_trim := _add_mesh(_mech_ram_group, "MechRamTrim", _mesh_shield_trim, Vector3(0.0, 0.28, 0.27), Vector3(0.18, 0.0, 0.0), true)
	ram_trim.material_override = _mat_mech_hazard
	ram_trim.scale = Vector3(1.25, 1.0, 1.1)

	# Head + screaming mouth + glowing eyes + Runner messy hair + Boss horns.
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.50, 0.04)
	_torso_pivot.add_child(_head_pivot)

	_head_mesh = _add_mesh(_head_pivot, "HeadMesh", _mesh_head, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, true)
	_jaw_mesh = _add_mesh(_head_pivot, "JawMesh", _mesh_jaw, Vector3(0.0, 0.05, 0.04), Vector3.ZERO, true)
	_mouth_mesh = _add_mesh(_head_pivot, "MouthMesh", _mesh_mouth, Vector3(0.0, 0.075, 0.138), Vector3.ZERO, true)
	_eye_left = _add_mesh(_head_pivot, "EyeLeft", _mesh_eye, Vector3(-0.072, 0.18, 0.145), Vector3.ZERO, false)
	_eye_right = _add_mesh(_head_pivot, "EyeRight", _mesh_eye, Vector3(0.072, 0.18, 0.145), Vector3.ZERO, false)

	_hair_group = Node3D.new()
	_hair_group.name = "HairGroup"
	_head_pivot.add_child(_hair_group)
	_hair_cap = _add_mesh(_hair_group, "HairCap", _mesh_hair_cap, Vector3(0.0, 0.30, -0.02), Vector3(-0.08, 0.0, 0.0), true)
	_hair_tuft_left = _add_mesh(_hair_group, "HairTuftLeft", _mesh_hair_tuft, Vector3(-0.10, 0.33, 0.04), Vector3(0.25, 0.0, 0.35), true)
	_hair_tuft_right = _add_mesh(_hair_group, "HairTuftRight", _mesh_hair_tuft, Vector3(0.09, 0.34, 0.02), Vector3(0.18, 0.0, -0.32), true)

	_horns_group = Node3D.new()
	_horns_group.name = "HornsGroup"
	_head_pivot.add_child(_horns_group)
	_horn_left = _add_mesh(_horns_group, "HornLeft", _mesh_horn, Vector3(-0.15, 0.34, 0.0), Vector3(0.22, 0.0, 0.42), true)
	_horn_right = _add_mesh(_horns_group, "HornRight", _mesh_horn, Vector3(0.15, 0.34, 0.0), Vector3(0.22, 0.0, -0.42), true)
	_crown_spike = _add_mesh(_horns_group, "CrownSpike", _mesh_spike, Vector3(0.0, 0.36, -0.02), Vector3(-0.25, 0.0, 0.0), true)

	# Left & Right Arms + short sleeves (BASIC/RUNNER) + Tank/Boss shoulder bone spikes.
	_left_shoulder = Node3D.new()
	_left_shoulder.name = "LeftShoulderPivot"
	_left_shoulder.position = Vector3(-0.24, 0.44, 0.0)
	_torso_pivot.add_child(_left_shoulder)
	_left_arm_mesh = _add_mesh(_left_shoulder, "LeftArmMesh", _mesh_limb, Vector3(0.0, -0.22, 0.03), Vector3.ZERO, true)
	_left_sleeve_mesh = _add_mesh(_left_shoulder, "LeftSleeveMesh", _mesh_sleeve, Vector3(0.0, -0.06, 0.02), Vector3(0.0, 0.0, 0.08), true)
	_left_hand_mesh = _add_mesh(_left_shoulder, "LeftHandMesh", _mesh_hand, Vector3(0.0, -0.45, 0.06), Vector3.ZERO, true)
	_left_spike = _add_mesh(_left_shoulder, "LeftSpike", _mesh_spike, Vector3(-0.04, 0.16, 0.0), Vector3(0.0, 0.0, 0.32), true)
	_left_spike_outer = _add_mesh(_left_shoulder, "LeftSpikeOuter", _mesh_spike, Vector3(-0.14, 0.09, 0.02), Vector3(0.10, 0.0, 0.72), true)

	_right_shoulder = Node3D.new()
	_right_shoulder.name = "RightShoulderPivot"
	_right_shoulder.position = Vector3(0.24, 0.44, 0.0)
	_torso_pivot.add_child(_right_shoulder)
	_right_arm_mesh = _add_mesh(_right_shoulder, "RightArmMesh", _mesh_limb, Vector3(0.0, -0.22, 0.03), Vector3.ZERO, true)
	_right_sleeve_mesh = _add_mesh(_right_shoulder, "RightSleeveMesh", _mesh_sleeve, Vector3(0.0, -0.06, 0.02), Vector3(0.0, 0.0, -0.08), true)
	_right_hand_mesh = _add_mesh(_right_shoulder, "RightHandMesh", _mesh_hand, Vector3(0.0, -0.45, 0.06), Vector3.ZERO, true)
	_right_spike = _add_mesh(_right_shoulder, "RightSpike", _mesh_spike, Vector3(0.04, 0.16, 0.0), Vector3(0.0, 0.0, -0.32), true)
	_right_spike_outer = _add_mesh(_right_shoulder, "RightSpikeOuter", _mesh_spike, Vector3(0.14, 0.09, 0.02), Vector3(0.10, 0.0, -0.72), true)

	# Left & Right Legs + shorts cuffs (EXPLODER) + bare feet.
	_left_leg = Node3D.new()
	_left_leg.name = "LeftLegPivot"
	_left_leg.position = Vector3(-0.12, 0.0, 0.0)
	_hip_pivot.add_child(_left_leg)
	_left_leg_mesh = _add_mesh(_left_leg, "LeftLegMesh", _mesh_limb, Vector3(0.0, -0.27, 0.0), Vector3.ZERO, true)
	_left_shorts_mesh = _add_mesh(_left_leg, "LeftShortsMesh", _mesh_shorts_leg, Vector3(0.0, -0.14, 0.0), Vector3.ZERO, true)
	_left_foot_mesh = _add_mesh(_left_leg, "LeftFootMesh", _mesh_foot, Vector3(0.0, -0.52, 0.04), Vector3.ZERO, true)

	_right_leg = Node3D.new()
	_right_leg.name = "RightLegPivot"
	_right_leg.position = Vector3(0.12, 0.0, 0.0)
	_hip_pivot.add_child(_right_leg)
	_right_leg_mesh = _add_mesh(_right_leg, "RightLegMesh", _mesh_limb, Vector3(0.0, -0.27, 0.0), Vector3.ZERO, true)
	_right_shorts_mesh = _add_mesh(_right_leg, "RightShortsMesh", _mesh_shorts_leg, Vector3(0.0, -0.14, 0.0), Vector3.ZERO, true)
	_right_foot_mesh = _add_mesh(_right_leg, "RightFootMesh", _mesh_foot, Vector3(0.0, -0.52, 0.04), Vector3.ZERO, true)

	# Expanding 3D orange shockwave sphere for EXPLODER kill().
	_shockwave_sphere = MeshInstance3D.new()
	_shockwave_sphere.name = "ShockwaveSphere"
	_shockwave_sphere.mesh = _mesh_shockwave
	_shockwave_sphere.material_override = _mat_shockwave
	_shockwave_sphere.position = Vector3(0.0, 0.9, 0.0)
	_shockwave_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shockwave_sphere.visible = false
	parent_node.add_child(_shockwave_sphere)

	# Lightweight 3D HP bar for Tank zombies.
	_hp_bar_bg = MeshInstance3D.new()
	_hp_bar_bg.name = "TankHpBg"
	_hp_bar_bg.mesh = _mesh_hp_bg
	_hp_bar_bg.material_override = _mat_hp_bg
	_hp_bar_bg.position = Vector3(0.0, 2.72, 0.0)
	_hp_bar_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_bg.visible = false
	parent_node.add_child(_hp_bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	_hp_bar_fill.name = "TankHpFill"
	_hp_bar_fill.mesh = _mesh_hp_fill
	_hp_bar_fill.material_override = _mat_hp_fill
	_hp_bar_fill.position = Vector3(0.0, 2.72, 0.01)
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_fill.visible = false
	parent_node.add_child(_hp_bar_fill)


func _add_mesh(parent: Node3D, node_name: String, mesh_res: Mesh, pos: Vector3, rot: Vector3, flashable: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh_res
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_all_meshes.append(mi)
	if flashable:
		_flash_meshes.append(mi)
	return mi


static func _ensure_shared_cache() -> void:
	if _cache_ready:
		return
	_cache_ready = true

	# Shared primitive meshes.
	_mesh_torso = BoxMesh.new()
	_mesh_torso.size = Vector3(0.38, 0.50, 0.24)

	_mesh_pelvis = BoxMesh.new()
	_mesh_pelvis.size = Vector3(0.36, 0.14, 0.24)

	_mesh_belly = SphereMesh.new()
	_mesh_belly.radius = 0.26
	_mesh_belly.height = 0.46
	_mesh_belly.radial_segments = 12
	_mesh_belly.rings = 8

	_mesh_scar = BoxMesh.new()
	_mesh_scar.size = Vector3(0.28, 0.045, 0.05)

	_mesh_blister = SphereMesh.new()
	_mesh_blister.radius = 0.095
	_mesh_blister.height = 0.17
	_mesh_blister.radial_segments = 10
	_mesh_blister.rings = 6

	_mesh_shield_plate = BoxMesh.new()
	_mesh_shield_plate.size = Vector3(0.56, 0.76, 0.07)

	_mesh_shield_trim = BoxMesh.new()
	_mesh_shield_trim.size = Vector3(0.60, 0.09, 0.08)

	_mesh_shield_visor = BoxMesh.new()
	_mesh_shield_visor.size = Vector3(0.32, 0.07, 0.085)

	_mesh_bio_sac = SphereMesh.new()
	_mesh_bio_sac.radius = 0.155
	_mesh_bio_sac.height = 0.27
	_mesh_bio_sac.radial_segments = 10
	_mesh_bio_sac.rings = 6

	_mesh_mech_plow = BoxMesh.new()
	_mesh_mech_plow.size = Vector3(0.78, 0.36, 0.16)

	_mesh_head = BoxMesh.new()
	_mesh_head.size = Vector3(0.28, 0.30, 0.28)

	_mesh_jaw = BoxMesh.new()
	_mesh_jaw.size = Vector3(0.22, 0.10, 0.20)

	_mesh_mouth = BoxMesh.new()
	_mesh_mouth.size = Vector3(0.13, 0.075, 0.04)

	_mesh_hair_cap = BoxMesh.new()
	_mesh_hair_cap.size = Vector3(0.30, 0.08, 0.30)

	_mesh_hair_tuft = BoxMesh.new()
	_mesh_hair_tuft.size = Vector3(0.11, 0.09, 0.14)

	_mesh_eye = SphereMesh.new()
	_mesh_eye.radius = 0.042
	_mesh_eye.height = 0.075
	_mesh_eye.radial_segments = 8
	_mesh_eye.rings = 6

	_mesh_limb = CapsuleMesh.new()
	_mesh_limb.radius = 0.078
	_mesh_limb.height = 0.48
	_mesh_limb.radial_segments = 8
	_mesh_limb.rings = 4

	_mesh_sleeve = BoxMesh.new()
	_mesh_sleeve.size = Vector3(0.18, 0.18, 0.18)

	_mesh_shorts_leg = CylinderMesh.new()
	_mesh_shorts_leg.top_radius = 0.125
	_mesh_shorts_leg.bottom_radius = 0.135
	_mesh_shorts_leg.height = 0.22
	_mesh_shorts_leg.radial_segments = 8

	_mesh_hand = BoxMesh.new()
	_mesh_hand.size = Vector3(0.11, 0.13, 0.12)

	_mesh_foot = BoxMesh.new()
	_mesh_foot.size = Vector3(0.13, 0.10, 0.20)

	_mesh_spike = CylinderMesh.new()
	_mesh_spike.top_radius = 0.005
	_mesh_spike.bottom_radius = 0.055
	_mesh_spike.height = 0.24
	_mesh_spike.radial_segments = 8

	_mesh_horn = CylinderMesh.new()
	_mesh_horn.top_radius = 0.005
	_mesh_horn.bottom_radius = 0.065
	_mesh_horn.height = 0.28
	_mesh_horn.radial_segments = 8

	_mesh_shockwave = SphereMesh.new()
	_mesh_shockwave.radius = 0.5
	_mesh_shockwave.height = 1.0
	_mesh_shockwave.radial_segments = 16
	_mesh_shockwave.rings = 10

	_mesh_hp_bg = QuadMesh.new()
	_mesh_hp_bg.size = Vector2(1.45, 0.16)

	_mesh_hp_fill = QuadMesh.new()
	_mesh_hp_fill.size = Vector2(1.38, 0.10)

	# Shared special materials.
	_mat_hp_bg = StandardMaterial3D.new()
	_mat_hp_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_hp_bg.albedo_color = Color(0.08, 0.08, 0.10, 1.0)
	_mat_hp_bg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat_hp_bg.billboard_keep_scale = true

	_mat_hp_fill = StandardMaterial3D.new()
	_mat_hp_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_hp_fill.albedo_color = Color(0.96, 0.18, 0.16, 1.0)
	_mat_hp_fill.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat_hp_fill.billboard_keep_scale = true
	_mat_hit_flash = StandardMaterial3D.new()
	_mat_hit_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_hit_flash.albedo_color = Color(1.0, 0.42, 0.42, 1.0)
	_mat_hit_flash.emission_enabled = true
	_mat_hit_flash.emission = Color(1.0, 0.65, 0.65, 1.0)
	_mat_hit_flash.emission_energy_multiplier = 2.2

	_mat_shockwave = StandardMaterial3D.new()
	_mat_shockwave.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_shockwave.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_shockwave.albedo_color = Color(1.0, 0.46, 0.08, 0.65)
	_mat_shockwave.emission_enabled = true
	_mat_shockwave.emission = Color(1.0, 0.36, 0.05, 1.0)
	_mat_shockwave.emission_energy_multiplier = 3.2

	_mat_blister = _make_emissive_mat(Color(1.0, 0.82, 0.22, 1.0), Color(1.0, 0.55, 0.08, 1.0), 3.0)
	_mat_molten_belly = _make_emissive_mat(Color(0.96, 0.66, 0.20, 1.0), Color(1.0, 0.45, 0.06, 1.0), 1.2)
	_mat_shield_metal = _make_body_mat(Color(0.24, 0.28, 0.34, 1.0), 0.78, 0.32)
	_mat_shield_trim = _make_body_mat(Color(0.86, 0.64, 0.14, 1.0), 0.45, 0.38)
	_mat_shield_visor = _make_emissive_mat(Color(0.32, 0.82, 1.0, 1.0), Color(0.18, 0.68, 0.96, 1.0), 1.8)
	_mat_toxic_acid = _make_emissive_mat(Color(0.36, 0.96, 0.18, 1.0), Color(0.22, 0.92, 0.10, 1.0), 2.6)
	_mat_bio_sac = _make_emissive_mat(Color(0.76, 0.24, 0.82, 1.0), Color(0.64, 0.14, 0.78, 1.0), 2.1)
	_mat_ice_crystal = _make_emissive_mat(Color(0.66, 0.92, 1.0, 1.0), Color(0.28, 0.78, 1.0, 1.0), 2.2)
	_mat_mech_armor = _make_body_mat(Color(0.30, 0.33, 0.38, 1.0), 0.84, 0.30)
	_mat_mech_hazard = _make_body_mat(Color(0.94, 0.64, 0.10, 1.0), 0.50, 0.36)
	_mat_mouth = _make_body_mat(Color(0.14, 0.04, 0.05, 1.0), 0.0, 0.90)
	_mat_hair_runner = _make_body_mat(Color(0.28, 0.18, 0.12, 1.0), 0.0, 0.85)
	_mat_boss_scar = _make_body_mat(Color(0.25, 0.09, 0.11, 1.0), 0.05, 0.65)

	_mat_eye_basic = _make_emissive_mat(Color(0.98, 0.97, 0.68, 1.0), Color(0.92, 0.90, 0.45, 1.0), 2.4)
	_mat_eye_runner = _make_emissive_mat(Color(1.0, 0.20, 0.15, 1.0), Color(1.0, 0.12, 0.08, 1.0), 3.2)
	_mat_eye_exploder = _make_emissive_mat(Color(1.0, 0.72, 0.18, 1.0), Color(1.0, 0.52, 0.06, 1.0), 3.0)
	_mat_eye_tank = _make_emissive_mat(Color(1.0, 0.18, 0.12, 1.0), Color(1.0, 0.12, 0.08, 1.0), 3.2)
	_mat_eye_boss = _make_emissive_mat(Color(1.0, 0.20, 0.10, 1.0), Color(1.0, 0.12, 0.06, 1.0), 3.6)
	_mat_eye_spitter = _make_emissive_mat(Color(0.45, 1.0, 0.22, 1.0), Color(0.30, 0.96, 0.14, 1.0), 3.2)
	_mat_eye_carrier = _make_emissive_mat(Color(0.94, 0.36, 1.0, 1.0), Color(0.82, 0.20, 0.95, 1.0), 3.0)
	_mat_eye_ice = _make_emissive_mat(Color(0.75, 0.96, 1.0, 1.0), Color(0.35, 0.85, 1.0, 1.0), 3.6)
	_mat_eye_mech = _make_emissive_mat(Color(1.0, 0.38, 0.08, 1.0), Color(1.0, 0.26, 0.04, 1.0), 3.8)

	var mat_bone_spike := _make_body_mat(Color(0.84, 0.80, 0.68, 1.0), 0.05, 0.55)
	var mat_boss_spike := _make_body_mat(Color(0.82, 0.77, 0.65, 1.0), 0.05, 0.55)

	_archetype_mats[ZombieType.BASIC] = {
		"skin": _make_body_mat(Color(0.56, 0.67, 0.46, 1.0), 0.0, 0.72),
		"torso": _make_body_mat(Color(0.58, 0.54, 0.47, 1.0), 0.0, 0.82),
		"pants": _make_body_mat(Color(0.24, 0.35, 0.48, 1.0), 0.0, 0.82),
		"spike": mat_bone_spike,
		"eye": _mat_eye_basic,
	}

	_archetype_mats[ZombieType.RUNNER] = {
		"skin": _make_body_mat(Color(0.65, 0.59, 0.47, 1.0), 0.0, 0.70),
		"torso": _make_body_mat(Color(0.60, 0.16, 0.15, 1.0), 0.0, 0.76),
		"pants": _make_body_mat(Color(0.25, 0.20, 0.17, 1.0), 0.0, 0.82),
		"spike": mat_bone_spike,
		"eye": _mat_eye_runner,
	}

	_archetype_mats[ZombieType.EXPLODER] = {
		"skin": _make_body_mat(Color(0.56, 0.32, 0.22, 1.0), 0.0, 0.68),
		"torso": _mat_molten_belly,
		"pants": _make_body_mat(Color(0.27, 0.24, 0.17, 1.0), 0.0, 0.82),
		"spike": mat_bone_spike,
		"eye": _mat_eye_exploder,
	}

	var mat_tank_skin := _make_body_mat(Color(0.66, 0.49, 0.43, 1.0), 0.0, 0.68)
	_archetype_mats[ZombieType.TANK] = {
		"skin": mat_tank_skin,
		"torso": mat_tank_skin,
		"pants": _make_body_mat(Color(0.26, 0.25, 0.16, 1.0), 0.0, 0.78),
		"spike": mat_bone_spike,
		"eye": _mat_eye_tank,
	}

	var mat_boss_skin := _make_body_mat(Color(0.44, 0.21, 0.21, 1.0), 0.05, 0.65)
	_archetype_mats[ZombieType.BOSS] = {
		"skin": mat_boss_skin,
		"torso": mat_boss_skin,
		"pants": _make_body_mat(Color(0.18, 0.16, 0.14, 1.0), 0.05, 0.75),
		"spike": mat_boss_spike,
		"eye": _mat_eye_boss,
	}

	_archetype_mats[ZombieType.SHIELD] = {
		"skin": _make_body_mat(Color(0.48, 0.56, 0.46, 1.0), 0.05, 0.68),
		"torso": _make_body_mat(Color(0.22, 0.26, 0.34, 1.0), 0.45, 0.48),
		"pants": _make_body_mat(Color(0.18, 0.20, 0.26, 1.0), 0.15, 0.68),
		"spike": mat_bone_spike,
		"eye": _mat_eye_tank,
	}

	_archetype_mats[ZombieType.SPITTER] = {
		"skin": _make_body_mat(Color(0.46, 0.66, 0.32, 1.0), 0.0, 0.64),
		"torso": _make_body_mat(Color(0.22, 0.38, 0.18, 1.0), 0.0, 0.72),
		"pants": _make_body_mat(Color(0.18, 0.24, 0.16, 1.0), 0.0, 0.78),
		"spike": mat_bone_spike,
		"eye": _mat_eye_spitter,
	}

	_archetype_mats[ZombieType.CARRIER] = {
		"skin": _make_body_mat(Color(0.56, 0.46, 0.58, 1.0), 0.0, 0.68),
		"torso": _make_body_mat(Color(0.36, 0.20, 0.40, 1.0), 0.0, 0.72),
		"pants": _make_body_mat(Color(0.22, 0.18, 0.24, 1.0), 0.0, 0.80),
		"spike": mat_bone_spike,
		"eye": _mat_eye_carrier,
	}

	var mat_ice_skin := _make_body_mat(Color(0.42, 0.74, 0.95, 1.0), 0.25, 0.24)
	_boss_variant_mats[BossVariant.ICE_GOLEM] = {
		"skin": mat_ice_skin,
		"torso": mat_ice_skin,
		"pants": _make_body_mat(Color(0.18, 0.34, 0.52, 1.0), 0.25, 0.30),
		"spike": _mat_ice_crystal,
		"eye": _mat_eye_ice,
	}

	_boss_variant_mats[BossVariant.BULLDOZER] = {
		"skin": _mat_mech_armor,
		"torso": _mat_mech_armor,
		"pants": _make_body_mat(Color(0.16, 0.18, 0.22, 1.0), 0.75, 0.36),
		"spike": _mat_mech_hazard,
		"eye": _mat_eye_mech,
	}


static func _make_body_mat(color: Color, metallic_val: float, rough_val: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic_val
	m.roughness = rough_val
	m.rim_enabled = true
	m.rim = 0.32
	m.rim_tint = 0.55
	return m


static func _make_emissive_mat(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = energy
	m.roughness = 0.35
	return m
