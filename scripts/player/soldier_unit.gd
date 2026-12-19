class_name SoldierUnit
extends Node3D
## Individual stylized 3D soldier unit inside the player's squad.
##
## Smoothly interpolates toward its assigned local formation slot, drives
## procedural 3D limb/torso animations (&"run", &"shoot", &"idle", &"hit", &"death"),
## muzzle flash, hit flash, death tumble, and translucent ShieldBubble pulse.

@export var slot_follow_speed: float = 12.0
@export var bob_amplitude: float = 0.04
@export var bob_frequency: float = 13.0

var target_local_position: Vector3 = Vector3.ZERO
var is_stationary: bool = false

var _bob_phase: float = 0.0
var _shield_pulse_phase: float = 0.0
var _anim_state: StringName = &"run"
var _previous_anim_state: StringName = &"run"
var _hit_flash_timer: float = 0.0
var _shoot_flash_timer: float = 0.0
var _shoot_flash_on: bool = false
var _recoil_amount: float = 0.0
var _death_progress: float = 0.0
var _shield_active: bool = false
var _skin_id: int = 0

var _visual_root: Node3D
var _shadow: MeshInstance3D
var _shield_bubble: MeshInstance3D
var _torso_pivot: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _rifle_node: Node3D
var _muzzle_flash: MeshInstance3D
var _left_leg_pivot: Node3D
var _right_leg_pivot: Node3D
var _flash_meshes: Array[MeshInstance3D] = []

static var _hit_flash_material: StandardMaterial3D
static var _skin_materials: Dictionary = {}


func _ready() -> void:
	_bob_phase = randf() * TAU
	_shield_pulse_phase = randf() * TAU

	_visual_root = get_node_or_null("Visual") as Node3D
	_shadow = get_node_or_null("Shadow") as MeshInstance3D
	_shield_bubble = get_node_or_null("ShieldBubble") as MeshInstance3D
	_torso_pivot = get_node_or_null("Visual/TorsoPivot") as Node3D
	_left_arm_pivot = get_node_or_null("Visual/TorsoPivot/LeftArmPivot") as Node3D
	_right_arm_pivot = get_node_or_null("Visual/TorsoPivot/RightArmPivot") as Node3D
	_rifle_node = get_node_or_null("Visual/TorsoPivot/RightArmPivot/Rifle") as Node3D
	_muzzle_flash = get_node_or_null("Visual/TorsoPivot/RightArmPivot/Rifle/MuzzleFlash") as MeshInstance3D
	_left_leg_pivot = get_node_or_null("Visual/LeftLegPivot") as Node3D
	_right_leg_pivot = get_node_or_null("Visual/RightLegPivot") as Node3D

	_collect_flash_meshes()
	if _shield_bubble != null:
		_shield_bubble.visible = _shield_active
	if _muzzle_flash != null:
		_muzzle_flash.visible = false
	if _skin_id != 0:
		apply_skin(_skin_id)


func _collect_flash_meshes() -> void:
	_flash_meshes.clear()
	var paths := [
		"Visual/TorsoPivot/Torso",
		"Visual/TorsoPivot/NeckSkin",
		"Visual/TorsoPivot/WaistShorts",
		"Visual/TorsoPivot/HeadPivot/Head",
		"Visual/TorsoPivot/HeadPivot/Hair",
		"Visual/TorsoPivot/HeadPivot/HairTuft",
		"Visual/TorsoPivot/HeadPivot/Beard",
		"Visual/TorsoPivot/HeadPivot/Mustache",
		"Visual/TorsoPivot/HeadPivot/Brows",
		"Visual/TorsoPivot/LeftArmPivot/LeftArm",
		"Visual/TorsoPivot/LeftArmPivot/LeftGlove",
		"Visual/TorsoPivot/LeftArmPivot/LeftFingers",
		"Visual/TorsoPivot/RightArmPivot/RightArm",
		"Visual/TorsoPivot/RightArmPivot/RightGlove",
		"Visual/TorsoPivot/RightArmPivot/RightFingers",
		"Visual/LeftLegPivot/LeftShortsLeg",
		"Visual/LeftLegPivot/LeftLeg",
		"Visual/LeftLegPivot/LeftSock",
		"Visual/LeftLegPivot/LeftBoot",
		"Visual/RightLegPivot/RightShortsLeg",
		"Visual/RightLegPivot/RightLeg",
		"Visual/RightLegPivot/RightSock",
		"Visual/RightLegPivot/RightBoot",
	]
	for path in paths:
		var mesh_inst := get_node_or_null(path) as MeshInstance3D
		if mesh_inst != null:
			_flash_meshes.append(mesh_inst)


static func _get_hit_flash_material() -> StandardMaterial3D:
	if _hit_flash_material == null:
		_hit_flash_material = StandardMaterial3D.new()
		_hit_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hit_flash_material.albedo_color = Color(1.0, 0.35, 0.35, 1.0)
	return _hit_flash_material


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-slot_follow_speed * delta)
	position = position.lerp(target_local_position, weight)

	_update_hit_flash(delta)
	_update_shield_pulse(delta)
	_update_procedural_animation(delta)


func _update_hit_flash(delta: float) -> void:
	if _hit_flash_timer <= 0.0:
		return
	_hit_flash_timer -= delta
	if _hit_flash_timer <= 0.0:
		_hit_flash_timer = 0.0
		_set_hit_flash_enabled(false)
		if _anim_state == &"hit":
			_anim_state = _previous_anim_state if _previous_anim_state != &"hit" else &"run"


func _set_hit_flash_enabled(enabled: bool) -> void:
	var mat: Material = _get_hit_flash_material() if enabled else null
	for mesh_inst in _flash_meshes:
		if is_instance_valid(mesh_inst):
			mesh_inst.material_override = mat


func _update_shield_pulse(delta: float) -> void:
	if _shield_bubble == null or not _shield_bubble.visible:
		return
	_shield_pulse_phase += delta * 5.2
	var pulse := 1.0 + sin(_shield_pulse_phase) * 0.045
	_shield_bubble.scale = Vector3(pulse, pulse, pulse)
	_shield_bubble.rotation.y += delta * 0.9


func _update_procedural_animation(delta: float) -> void:
	if _visual_root == null:
		return

	if _anim_state == &"death":
		_death_progress = minf(1.0, _death_progress + delta * 4.5)
		var eased := 1.0 - pow(1.0 - _death_progress, 2.0)
		_visual_root.rotation.x = lerpf(0.0, PI * 0.48, eased)
		_visual_root.rotation.z = lerpf(0.0, 0.25, eased)
		_visual_root.position.y = lerpf(0.0, 0.14, eased)
		if _shadow != null:
			var s := lerpf(1.0, 0.55, eased)
			_shadow.scale = Vector3(s, 1.0, s)
		if _muzzle_flash != null:
			_muzzle_flash.visible = false
		return

	# Ensure upright visual root when alive
	if not is_zero_approx(_visual_root.rotation.x) or not is_zero_approx(_visual_root.rotation.z):
		var rot_w := minf(1.0, delta * 14.0)
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.0, rot_w)
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, rot_w)
	if _shadow != null and not is_equal_approx(_shadow.scale.x, 1.0):
		_shadow.scale = Vector3.ONE

	if _anim_state == &"idle":
		_bob_phase += delta * 3.2
		_visual_root.position.y = 0.0
		if _torso_pivot != null:
			_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, sin(_bob_phase) * 0.025, minf(1.0, delta * 10.0))
			_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, 0.0, minf(1.0, delta * 10.0))
		if _left_leg_pivot != null:
			_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, 0.0, minf(1.0, delta * 12.0))
		if _right_leg_pivot != null:
			_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, 0.0, minf(1.0, delta * 12.0))
		if _left_arm_pivot != null:
			_left_arm_pivot.rotation.x = lerpf(_left_arm_pivot.rotation.x, 0.28, minf(1.0, delta * 10.0))
		if _right_arm_pivot != null:
			_right_arm_pivot.rotation.x = lerpf(_right_arm_pivot.rotation.x, 0.34, minf(1.0, delta * 10.0))
		if _muzzle_flash != null:
			_muzzle_flash.visible = false
		return

	# Running / Shooting / Hit-while-moving stride (planted legs when stationary in Boss duel)
	_bob_phase += delta * (3.2 if is_stationary else bob_frequency)
	var stride := 0.0 if is_stationary else sin(_bob_phase)
	_visual_root.position.y = absf(stride) * bob_amplitude

	if _left_leg_pivot != null:
		_left_leg_pivot.rotation.x = 0.08 if is_stationary else stride * 0.72
	if _right_leg_pivot != null:
		_right_leg_pivot.rotation.x = -0.08 if is_stationary else -stride * 0.72

	var target_torso_x := -0.08
	if _anim_state == &"hit":
		target_torso_x = 0.28

	if _torso_pivot != null:
		_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, target_torso_x, minf(1.0, delta * 16.0))
		_torso_pivot.rotation.z = stride * 0.04

	if _left_arm_pivot != null:
		_left_arm_pivot.rotation.x = 0.35 - stride * 0.16

	if _anim_state == &"shoot":
		_shoot_flash_timer -= delta
		if _shoot_flash_timer <= 0.0:
			_shoot_flash_timer = 0.055
			_shoot_flash_on = not _shoot_flash_on
			if _shoot_flash_on:
				_recoil_amount = 1.0
		_recoil_amount = maxf(0.0, _recoil_amount - delta * 12.0)

		if _muzzle_flash != null:
			_muzzle_flash.visible = _shoot_flash_on
			if _shoot_flash_on:
				var f := randf_range(0.85, 1.25)
				_muzzle_flash.scale = Vector3(f, f, f * 1.8)
				_muzzle_flash.rotation.z = randf() * TAU
		if _right_arm_pivot != null:
			_right_arm_pivot.rotation.x = 0.42 + stride * 0.08 + _recoil_amount * 0.12
		if _rifle_node != null:
			_rifle_node.position.z = -0.22 + _recoil_amount * 0.05
	else:
		_recoil_amount = maxf(0.0, _recoil_amount - delta * 12.0)
		if _muzzle_flash != null:
			_muzzle_flash.visible = false
		if _right_arm_pivot != null:
			_right_arm_pivot.rotation.x = 0.42 + stride * 0.10
		if _rifle_node != null:
			_rifle_node.position.z = -0.22


func snap_to_target() -> void:
	position = target_local_position


func set_shield_active(active: bool) -> void:
	_shield_active = active
	if _shield_bubble != null:
		_shield_bubble.visible = active
		if not active:
			_shield_bubble.scale = Vector3.ONE


func set_animation_state(anim_name: StringName) -> void:
	if anim_name == &"hit":
		if _anim_state != &"hit" and _anim_state != &"death":
			_previous_anim_state = _anim_state
		_anim_state = &"hit"
		_hit_flash_timer = 0.16
		_set_hit_flash_enabled(true)
		return

	if anim_name == &"death":
		_anim_state = &"death"
		_death_progress = 0.0
		_set_hit_flash_enabled(false)
		return

	if anim_name == &"run" or anim_name == &"shoot" or anim_name == &"idle":
		_anim_state = anim_name
		if anim_name != &"shoot" and _muzzle_flash != null:
			_muzzle_flash.visible = false


static func _ensure_skin_materials() -> void:
	if not _skin_materials.is_empty():
		return
	# 1 = Desert (Pustynny Komandos)
	var desert_torso := StandardMaterial3D.new()
	desert_torso.albedo_color = Color(0.84, 0.72, 0.50, 1.0)
	desert_torso.roughness = 0.78
	var desert_shorts := StandardMaterial3D.new()
	desert_shorts.albedo_color = Color(0.46, 0.44, 0.26, 1.0)
	desert_shorts.roughness = 0.75
	var desert_boot := StandardMaterial3D.new()
	desert_boot.albedo_color = Color(0.52, 0.38, 0.22, 1.0)
	desert_boot.roughness = 0.72
	_skin_materials[1] = {"torso": desert_torso, "shorts": desert_shorts, "boot": desert_boot}

	# 2 = Arctic (Arktyczny Saper)
	var arctic_torso := StandardMaterial3D.new()
	arctic_torso.albedo_color = Color(0.88, 0.94, 0.99, 1.0)
	arctic_torso.roughness = 0.65
	var arctic_shorts := StandardMaterial3D.new()
	arctic_shorts.albedo_color = Color(0.24, 0.44, 0.62, 1.0)
	arctic_shorts.roughness = 0.72
	var arctic_boot := StandardMaterial3D.new()
	arctic_boot.albedo_color = Color(0.22, 0.28, 0.36, 1.0)
	arctic_boot.roughness = 0.70
	_skin_materials[2] = {"torso": arctic_torso, "shorts": arctic_shorts, "boot": arctic_boot}

	# 3 = Cyber (Cyber-Oddział)
	var cyber_torso := StandardMaterial3D.new()
	cyber_torso.albedo_color = Color(0.14, 0.17, 0.24, 1.0)
	cyber_torso.metallic = 0.45
	cyber_torso.roughness = 0.35
	cyber_torso.emission_enabled = true
	cyber_torso.emission = Color(0.08, 0.75, 0.95, 1.0)
	cyber_torso.emission_energy_multiplier = 0.35
	var cyber_shorts := StandardMaterial3D.new()
	cyber_shorts.albedo_color = Color(0.10, 0.62, 0.86, 1.0)
	cyber_shorts.metallic = 0.35
	cyber_shorts.roughness = 0.42
	var cyber_boot := StandardMaterial3D.new()
	cyber_boot.albedo_color = Color(0.10, 0.12, 0.18, 1.0)
	cyber_boot.metallic = 0.5
	cyber_boot.roughness = 0.38
	_skin_materials[3] = {"torso": cyber_torso, "shorts": cyber_shorts, "boot": cyber_boot}


func apply_skin(skin_id: int) -> void:
	_skin_id = clampi(skin_id, 0, 3)
	if not is_inside_tree():
		return
	_ensure_skin_materials()

	var torso_mat: Material = null
	var shorts_mat: Material = null
	var boot_mat: Material = null
	if _skin_id != 0 and _skin_materials.has(_skin_id):
		var mats: Dictionary = _skin_materials[_skin_id]
		torso_mat = mats["torso"]
		shorts_mat = mats["shorts"]
		boot_mat = mats["boot"]

	var torso := get_node_or_null("Visual/TorsoPivot/Torso") as MeshInstance3D
	if torso != null:
		torso.set_surface_override_material(0, torso_mat)

	for path in [
		"Visual/TorsoPivot/WaistShorts",
		"Visual/LeftLegPivot/LeftShortsLeg",
		"Visual/RightLegPivot/RightShortsLeg",
	]:
		var m := get_node_or_null(path) as MeshInstance3D
		if m != null:
			m.set_surface_override_material(0, shorts_mat)

	for path in [
		"Visual/LeftLegPivot/LeftBoot",
		"Visual/RightLegPivot/RightBoot",
	]:
		var m := get_node_or_null(path) as MeshInstance3D
		if m != null:
			m.set_surface_override_material(0, boot_mat)

