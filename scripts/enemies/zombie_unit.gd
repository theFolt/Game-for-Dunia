class_name ZombieUnit
extends Node3D
## Pooled stylized 3D zombie enemy supporting 5 distinct archetypes from one ObjectPool:
## BASIC (shambler), RUNNER (crimson sprinter), TANK (hulking spiked brute),
## EXPLODER (bloated molten-blister boomer), and BOSS (towering crimson/dark-armored mutant).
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
}

const DESPAWN_Z: float = 14.0
const HIT_FLASH_DURATION: float = 0.065
const DEATH_LINGER_DURATION: float = 0.45
const BOSS_DEATH_DURATION: float = 1.85
const SHOCKWAVE_DURATION: float = 0.32

var zombie_type: ZombieType = ZombieType.BASIC
var max_hp: float = 2.0
var hp: float = 2.0
var move_speed: float = 6.0
var hit_radius: float = 0.55
var is_alive: bool = false
var is_dying: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _pool: ObjectPool
var _hit_flash_timer: float = 0.0
var _is_flashing: bool = false
var _death_timer: float = 0.0
var _death_duration: float = DEATH_LINGER_DURATION
var _shockwave_timer: float = 0.0
var _anim_phase: float = 0.0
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
var _bloated_belly: MeshInstance3D
var _armor_chest: MeshInstance3D
var _blister_group: Node3D
var _blister_meshes: Array[MeshInstance3D] = []
var _head_mesh: MeshInstance3D
var _jaw_mesh: MeshInstance3D
var _eye_left: MeshInstance3D
var _eye_right: MeshInstance3D
var _horns_group: Node3D
var _horn_left: MeshInstance3D
var _horn_right: MeshInstance3D
var _crown_spike: MeshInstance3D

var _left_arm_mesh: MeshInstance3D
var _left_hand_mesh: MeshInstance3D
var _right_arm_mesh: MeshInstance3D
var _right_hand_mesh: MeshInstance3D
var _left_shoulder_pad: MeshInstance3D
var _right_shoulder_pad: MeshInstance3D
var _left_spike: MeshInstance3D
var _right_spike: MeshInstance3D

var _left_leg_mesh: MeshInstance3D
var _left_foot_mesh: MeshInstance3D
var _right_leg_mesh: MeshInstance3D
var _right_foot_mesh: MeshInstance3D

var _shockwave_sphere: MeshInstance3D

# Tracking arrays for fast zero-allocation hit-flash & death fade.
var _all_meshes: Array[MeshInstance3D] = []
var _flash_meshes: Array[MeshInstance3D] = []
var _normal_materials: Array[Material] = []

# Shared static mesh & material caches (built once for all 150+ pooled zombies).
static var _cache_ready: bool = false
static var _mesh_torso: BoxMesh
static var _mesh_belly: SphereMesh
static var _mesh_armor_chest: BoxMesh
static var _mesh_blister: SphereMesh
static var _mesh_head: BoxMesh
static var _mesh_jaw: BoxMesh
static var _mesh_eye: SphereMesh
static var _mesh_limb: CapsuleMesh
static var _mesh_hand: BoxMesh
static var _mesh_foot: BoxMesh
static var _mesh_shoulder_pad: BoxMesh
static var _mesh_spike: CylinderMesh
static var _mesh_horn: CylinderMesh
static var _mesh_shockwave: SphereMesh

static var _mat_hit_flash: StandardMaterial3D
static var _mat_shockwave: StandardMaterial3D
static var _mat_blister: StandardMaterial3D
static var _mat_eye_basic: StandardMaterial3D
static var _mat_eye_runner: StandardMaterial3D
static var _mat_eye_exploder: StandardMaterial3D
static var _mat_eye_tank: StandardMaterial3D
static var _mat_eye_boss: StandardMaterial3D

# Per-archetype material dictionaries: skin, shirt, pants, armor, spike
static var _archetype_mats: Dictionary = {}


func _ready() -> void:
	_ensure_shared_cache()
	_ensure_rig()


func activate(pool: ObjectPool, type: ZombieType, spawn_pos: Vector3, hp_multiplier: float = 1.0, highway_scroll_speed: float = HighwayConfig.DEFAULT_SCROLL_SPEED) -> void:
	_ensure_shared_cache()
	_ensure_rig()

	_pool = pool
	zombie_type = type
	position = spawn_pos
	scroll_speed_ref = highway_scroll_speed
	is_alive = true
	is_dying = false
	_hit_flash_timer = 0.0
	_is_flashing = false
	_death_timer = 0.0
	_shockwave_timer = 0.0
	_anim_phase = randf() * TAU
	_death_fall_dir = -1.0 if randf() < 0.5 else 1.0

	var shadow_scale := 1.25
	match type:
		ZombieType.BASIC:
			max_hp = 7.0 * hp_multiplier
			move_speed = 6.8
			hit_radius = 0.58
			_base_scale = 1.35
			shadow_scale = 1.25
		ZombieType.RUNNER:
			max_hp = 4.0 * hp_multiplier
			move_speed = 10.6
			hit_radius = 0.52
			_base_scale = 1.25
			shadow_scale = 1.15
		ZombieType.TANK:
			max_hp = 42.0 * hp_multiplier
			move_speed = 4.4
			hit_radius = 0.95
			_base_scale = 1.85
			shadow_scale = 2.10
		ZombieType.EXPLODER:
			max_hp = 16.0 * hp_multiplier
			move_speed = 6.0
			hit_radius = 0.74
			_base_scale = 1.45
			shadow_scale = 1.55
		ZombieType.BOSS:
			max_hp = 240.0 * hp_multiplier
			move_speed = 2.4
			hit_radius = 1.65
			_base_scale = 2.75
			shadow_scale = 3.40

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


func apply_damage(amount: float) -> bool:
	if not is_alive:
		return false

	hp -= amount
	_hit_flash_timer = HIT_FLASH_DURATION
	_set_hit_flash(true)

	# Light knockback along -Z (reduced for Tank and Boss).
	var knockback := 0.08 if (zombie_type == ZombieType.TANK or zombie_type == ZombieType.BOSS) else 0.24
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
	_hit_flash_timer = 0.0
	_set_hit_flash(false)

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
	_hit_flash_timer = 0.0
	_set_hit_flash(false)
	if _shockwave_sphere != null:
		_shockwave_sphere.visible = false
	if _pool != null:
		_pool.release(self)


func _process(delta: float) -> void:
	if is_alive:
		position.z += move_speed * delta
		if _hit_flash_timer > 0.0:
			_hit_flash_timer -= delta
			if _hit_flash_timer <= 0.0:
				_set_hit_flash(false)

		_animate_alive(delta)

		if position.z >= DESPAWN_Z:
			deactivate()

	elif is_dying:
		# Boss stays framed on the highway while kneeling & collapsing; regular zombies slide back.
		var slide_mult := 0.12 if zombie_type == ZombieType.BOSS else 0.75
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
	var is_runner := (type == ZombieType.RUNNER)
	var is_exploder := (type == ZombieType.EXPLODER)
	var is_tank := (type == ZombieType.TANK)
	var is_boss := (type == ZombieType.BOSS)
	var is_heavy := (is_tank or is_boss)

	_bloated_belly.visible = is_exploder
	_blister_group.visible = is_exploder
	_armor_chest.visible = is_heavy
	_left_shoulder_pad.visible = is_heavy
	_right_shoulder_pad.visible = is_heavy
	_left_spike.visible = is_heavy
	_right_spike.visible = is_heavy
	_horns_group.visible = is_boss

	# Proportions per archetype.
	if is_runner:
		_torso_mesh.scale = Vector3(0.86, 1.02, 0.84)
		_left_shoulder.position = Vector3(-0.22, 0.44, 0.0)
		_right_shoulder.position = Vector3(0.22, 0.44, 0.0)
		_left_arm_mesh.scale = Vector3(0.85, 1.02, 0.85)
		_right_arm_mesh.scale = Vector3(0.85, 1.02, 0.85)
		_left_leg_mesh.scale = Vector3(0.88, 1.04, 0.88)
		_right_leg_mesh.scale = Vector3(0.88, 1.04, 0.88)
	elif is_exploder:
		_torso_mesh.scale = Vector3(1.32, 0.96, 1.36)
		_left_shoulder.position = Vector3(-0.31, 0.43, 0.0)
		_right_shoulder.position = Vector3(0.31, 0.43, 0.0)
		_left_arm_mesh.scale = Vector3(1.05, 0.95, 1.05)
		_right_arm_mesh.scale = Vector3(1.05, 0.95, 1.05)
		_left_leg_mesh.scale = Vector3(1.12, 0.94, 1.12)
		_right_leg_mesh.scale = Vector3(1.12, 0.94, 1.12)
		for b in _blister_meshes:
			b.scale = Vector3.ONE
	elif is_boss:
		_torso_mesh.scale = Vector3(1.52, 1.10, 1.34)
		_left_shoulder.position = Vector3(-0.41, 0.48, 0.0)
		_right_shoulder.position = Vector3(0.41, 0.48, 0.0)
		_left_arm_mesh.scale = Vector3(1.42, 1.08, 1.42)
		_right_arm_mesh.scale = Vector3(1.42, 1.08, 1.42)
		_left_leg_mesh.scale = Vector3(1.35, 1.05, 1.35)
		_right_leg_mesh.scale = Vector3(1.35, 1.05, 1.35)
	elif is_tank:
		_torso_mesh.scale = Vector3(1.42, 1.06, 1.26)
		_left_shoulder.position = Vector3(-0.38, 0.47, 0.0)
		_right_shoulder.position = Vector3(0.38, 0.47, 0.0)
		_left_arm_mesh.scale = Vector3(1.32, 1.04, 1.32)
		_right_arm_mesh.scale = Vector3(1.32, 1.04, 1.32)
		_left_leg_mesh.scale = Vector3(1.26, 1.02, 1.26)
		_right_leg_mesh.scale = Vector3(1.26, 1.02, 1.26)
	else:
		# BASIC
		_torso_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_left_shoulder.position = Vector3(-0.24, 0.44, 0.0)
		_right_shoulder.position = Vector3(0.24, 0.44, 0.0)
		_left_arm_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_right_arm_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_left_leg_mesh.scale = Vector3(1.0, 1.0, 1.0)
		_right_leg_mesh.scale = Vector3(1.0, 1.0, 1.0)

	# Assign shared static materials for this archetype.
	var mats: Dictionary = _archetype_mats[type]
	var mat_skin: Material = mats["skin"]
	var mat_shirt: Material = mats["shirt"]
	var mat_pants: Material = mats["pants"]
	var mat_armor: Material = mats["armor"]
	var mat_spike: Material = mats["spike"]
	var mat_eye: Material = mats["eye"]

	_torso_mesh.material_override = mat_shirt
	_bloated_belly.material_override = mat_skin
	_armor_chest.material_override = mat_armor
	_head_mesh.material_override = mat_skin
	_jaw_mesh.material_override = mat_skin
	_left_arm_mesh.material_override = mat_skin
	_left_hand_mesh.material_override = mat_skin
	_right_arm_mesh.material_override = mat_skin
	_right_hand_mesh.material_override = mat_skin
	_left_shoulder_pad.material_override = mat_armor
	_right_shoulder_pad.material_override = mat_armor
	_left_spike.material_override = mat_spike
	_right_spike.material_override = mat_spike
	_horn_left.material_override = mat_spike
	_horn_right.material_override = mat_spike
	_crown_spike.material_override = mat_spike
	_left_leg_mesh.material_override = mat_pants
	_left_foot_mesh.material_override = mat_pants
	_right_leg_mesh.material_override = mat_pants
	_right_foot_mesh.material_override = mat_pants
	_eye_left.material_override = mat_eye
	_eye_right.material_override = mat_eye

	# Cache normal materials for fast hit-flash restore.
	_normal_materials.clear()
	for m in _flash_meshes:
		_normal_materials.append(m.material_override)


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

	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(0.0, 0.04, 0.0)
	_hip_pivot.add_child(_torso_pivot)

	_torso_mesh = _add_mesh(_torso_pivot, "TorsoMesh", _mesh_torso, Vector3(0.0, 0.24, 0.0), Vector3.ZERO, true)
	_bloated_belly = _add_mesh(_torso_pivot, "BloatedBelly", _mesh_belly, Vector3(0.0, 0.19, 0.13), Vector3.ZERO, true)
	_armor_chest = _add_mesh(_torso_pivot, "ArmorChest", _mesh_armor_chest, Vector3(0.0, 0.29, 0.03), Vector3.ZERO, true)

	# Glowing molten-orange blisters for EXPLODER.
	_blister_group = Node3D.new()
	_blister_group.name = "BlisterGroup"
	_torso_pivot.add_child(_blister_group)
	var blister_offsets: Array[Vector3] = [
		Vector3(0.11, 0.25, 0.26),
		Vector3(-0.14, 0.16, 0.24),
		Vector3(0.02, 0.34, 0.20),
		Vector3(0.22, 0.32, 0.05),
		Vector3(-0.20, 0.28, -0.10),
	]
	var blister_scales: Array[float] = [1.15, 0.95, 0.85, 1.0, 0.9]
	for i in range(blister_offsets.size()):
		var bm := _add_mesh(_blister_group, "Blister_%d" % i, _mesh_blister, blister_offsets[i], Vector3.ZERO, false)
		bm.material_override = _mat_blister
		bm.scale = Vector3.ONE * blister_scales[i]
		_blister_meshes.append(bm)

	# Head + glowing eyes + Boss horns.
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.50, 0.04)
	_torso_pivot.add_child(_head_pivot)

	_head_mesh = _add_mesh(_head_pivot, "HeadMesh", _mesh_head, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, true)
	_jaw_mesh = _add_mesh(_head_pivot, "JawMesh", _mesh_jaw, Vector3(0.0, 0.05, 0.04), Vector3.ZERO, true)
	_eye_left = _add_mesh(_head_pivot, "EyeLeft", _mesh_eye, Vector3(-0.072, 0.18, 0.145), Vector3.ZERO, false)
	_eye_right = _add_mesh(_head_pivot, "EyeRight", _mesh_eye, Vector3(0.072, 0.18, 0.145), Vector3.ZERO, false)

	_horns_group = Node3D.new()
	_horns_group.name = "HornsGroup"
	_head_pivot.add_child(_horns_group)
	_horn_left = _add_mesh(_horns_group, "HornLeft", _mesh_horn, Vector3(-0.15, 0.34, 0.0), Vector3(0.22, 0.0, 0.42), true)
	_horn_right = _add_mesh(_horns_group, "HornRight", _mesh_horn, Vector3(0.15, 0.34, 0.0), Vector3(0.22, 0.0, -0.42), true)
	_crown_spike = _add_mesh(_horns_group, "CrownSpike", _mesh_spike, Vector3(0.0, 0.36, -0.02), Vector3(-0.25, 0.0, 0.0), true)

	# Left & Right Arms + Tank/Boss shoulder armor & spikes.
	_left_shoulder = Node3D.new()
	_left_shoulder.name = "LeftShoulderPivot"
	_left_shoulder.position = Vector3(-0.24, 0.44, 0.0)
	_torso_pivot.add_child(_left_shoulder)
	_left_arm_mesh = _add_mesh(_left_shoulder, "LeftArmMesh", _mesh_limb, Vector3(0.0, -0.22, 0.03), Vector3.ZERO, true)
	_left_hand_mesh = _add_mesh(_left_shoulder, "LeftHandMesh", _mesh_hand, Vector3(0.0, -0.45, 0.06), Vector3.ZERO, true)
	_left_shoulder_pad = _add_mesh(_left_shoulder, "LeftShoulderPad", _mesh_shoulder_pad, Vector3(-0.04, 0.04, 0.0), Vector3(0.0, 0.0, 0.16), true)
	_left_spike = _add_mesh(_left_shoulder, "LeftSpike", _mesh_spike, Vector3(-0.10, 0.21, 0.0), Vector3(0.0, 0.0, 0.38), true)

	_right_shoulder = Node3D.new()
	_right_shoulder.name = "RightShoulderPivot"
	_right_shoulder.position = Vector3(0.24, 0.44, 0.0)
	_torso_pivot.add_child(_right_shoulder)
	_right_arm_mesh = _add_mesh(_right_shoulder, "RightArmMesh", _mesh_limb, Vector3(0.0, -0.22, 0.03), Vector3.ZERO, true)
	_right_hand_mesh = _add_mesh(_right_shoulder, "RightHandMesh", _mesh_hand, Vector3(0.0, -0.45, 0.06), Vector3.ZERO, true)
	_right_shoulder_pad = _add_mesh(_right_shoulder, "RightShoulderPad", _mesh_shoulder_pad, Vector3(0.04, 0.04, 0.0), Vector3(0.0, 0.0, -0.16), true)
	_right_spike = _add_mesh(_right_shoulder, "RightSpike", _mesh_spike, Vector3(0.10, 0.21, 0.0), Vector3(0.0, 0.0, -0.38), true)

	# Left & Right Legs.
	_left_leg = Node3D.new()
	_left_leg.name = "LeftLegPivot"
	_left_leg.position = Vector3(-0.12, 0.0, 0.0)
	_hip_pivot.add_child(_left_leg)
	_left_leg_mesh = _add_mesh(_left_leg, "LeftLegMesh", _mesh_limb, Vector3(0.0, -0.27, 0.0), Vector3.ZERO, true)
	_left_foot_mesh = _add_mesh(_left_leg, "LeftFootMesh", _mesh_foot, Vector3(0.0, -0.52, 0.04), Vector3.ZERO, true)

	_right_leg = Node3D.new()
	_right_leg.name = "RightLegPivot"
	_right_leg.position = Vector3(0.12, 0.0, 0.0)
	_hip_pivot.add_child(_right_leg)
	_right_leg_mesh = _add_mesh(_right_leg, "RightLegMesh", _mesh_limb, Vector3(0.0, -0.27, 0.0), Vector3.ZERO, true)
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

	_mesh_belly = SphereMesh.new()
	_mesh_belly.radius = 0.24
	_mesh_belly.height = 0.44
	_mesh_belly.radial_segments = 12
	_mesh_belly.rings = 8

	_mesh_armor_chest = BoxMesh.new()
	_mesh_armor_chest.size = Vector3(0.56, 0.40, 0.34)

	_mesh_blister = SphereMesh.new()
	_mesh_blister.radius = 0.095
	_mesh_blister.height = 0.17
	_mesh_blister.radial_segments = 10
	_mesh_blister.rings = 6

	_mesh_head = BoxMesh.new()
	_mesh_head.size = Vector3(0.28, 0.30, 0.28)

	_mesh_jaw = BoxMesh.new()
	_mesh_jaw.size = Vector3(0.22, 0.10, 0.20)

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

	_mesh_hand = BoxMesh.new()
	_mesh_hand.size = Vector3(0.11, 0.13, 0.12)

	_mesh_foot = BoxMesh.new()
	_mesh_foot.size = Vector3(0.13, 0.10, 0.20)

	_mesh_shoulder_pad = BoxMesh.new()
	_mesh_shoulder_pad.size = Vector3(0.22, 0.20, 0.26)

	_mesh_spike = CylinderMesh.new()
	_mesh_spike.top_radius = 0.005
	_mesh_spike.bottom_radius = 0.055
	_mesh_spike.height = 0.22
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

	# Shared special materials.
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

	_mat_blister = _make_emissive_mat(Color(1.0, 0.52, 0.08, 1.0), Color(1.0, 0.38, 0.04, 1.0), 2.8)
	_mat_eye_basic = _make_emissive_mat(Color(0.75, 1.0, 0.22, 1.0), Color(0.65, 1.0, 0.16, 1.0), 2.6)
	_mat_eye_runner = _make_emissive_mat(Color(1.0, 0.18, 0.15, 1.0), Color(1.0, 0.12, 0.08, 1.0), 3.0)
	_mat_eye_exploder = _make_emissive_mat(Color(1.0, 0.50, 0.08, 1.0), Color(1.0, 0.35, 0.04, 1.0), 2.8)
	_mat_eye_tank = _make_emissive_mat(Color(1.0, 0.16, 0.12, 1.0), Color(1.0, 0.12, 0.08, 1.0), 3.0)
	_mat_eye_boss = _make_emissive_mat(Color(1.0, 0.26, 0.08, 1.0), Color(1.0, 0.18, 0.04, 1.0), 3.6)

	var mat_dark_armor := _make_body_mat(Color(0.14, 0.16, 0.22, 1.0), 0.35, 0.52)
	var mat_boss_armor := _make_body_mat(Color(0.16, 0.07, 0.10, 1.0), 0.45, 0.45)
	var mat_tank_spike := _make_body_mat(Color(0.44, 0.40, 0.36, 1.0), 0.25, 0.55)
	var mat_boss_horn := _make_emissive_mat(Color(0.66, 0.14, 0.14, 1.0), Color(0.45, 0.06, 0.06, 1.0), 0.45)

	_archetype_mats[ZombieType.BASIC] = {
		"skin": _make_body_mat(Color(0.54, 0.68, 0.46, 1.0), 0.0, 0.72),
		"shirt": _make_body_mat(Color(0.16, 0.19, 0.24, 1.0), 0.0, 0.80),
		"pants": _make_body_mat(Color(0.10, 0.13, 0.19, 1.0), 0.0, 0.82),
		"armor": mat_dark_armor,
		"spike": mat_tank_spike,
		"eye": _mat_eye_basic,
	}

	_archetype_mats[ZombieType.RUNNER] = {
		"skin": _make_body_mat(Color(0.48, 0.56, 0.44, 1.0), 0.0, 0.70),
		"shirt": _make_body_mat(Color(0.60, 0.12, 0.14, 1.0), 0.05, 0.72),
		"pants": _make_body_mat(Color(0.10, 0.10, 0.14, 1.0), 0.0, 0.80),
		"armor": mat_dark_armor,
		"spike": mat_tank_spike,
		"eye": _mat_eye_runner,
	}

	_archetype_mats[ZombieType.EXPLODER] = {
		"skin": _make_body_mat(Color(0.44, 0.48, 0.30, 1.0), 0.0, 0.68),
		"shirt": _make_body_mat(Color(0.22, 0.16, 0.14, 1.0), 0.0, 0.78),
		"pants": _make_body_mat(Color(0.13, 0.12, 0.14, 1.0), 0.0, 0.82),
		"armor": mat_dark_armor,
		"spike": mat_tank_spike,
		"eye": _mat_eye_exploder,
	}

	_archetype_mats[ZombieType.TANK] = {
		"skin": _make_body_mat(Color(0.34, 0.42, 0.36, 1.0), 0.05, 0.68),
		"shirt": _make_body_mat(Color(0.18, 0.21, 0.27, 1.0), 0.20, 0.62),
		"pants": _make_body_mat(Color(0.11, 0.13, 0.18, 1.0), 0.10, 0.75),
		"armor": mat_dark_armor,
		"spike": mat_tank_spike,
		"eye": _mat_eye_tank,
	}

	_archetype_mats[ZombieType.BOSS] = {
		"skin": _make_body_mat(Color(0.30, 0.12, 0.15, 1.0), 0.08, 0.62),
		"shirt": _make_body_mat(Color(0.48, 0.08, 0.12, 1.0), 0.25, 0.55),
		"pants": _make_body_mat(Color(0.12, 0.08, 0.11, 1.0), 0.20, 0.65),
		"armor": mat_boss_armor,
		"spike": mat_boss_horn,
		"eye": _mat_eye_boss,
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
