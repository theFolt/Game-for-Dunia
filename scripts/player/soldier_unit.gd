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
var _base_flash_count: int = 0
var _active_gear_nodes: Array[MeshInstance3D] = []
var _built_skin_id: int = -1

static var _hit_flash_material: StandardMaterial3D
static var _skin_materials: Dictionary = {}
static var _skin_meshes: Dictionary = {}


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
	_base_flash_count = _flash_meshes.size()
	if _shield_bubble != null:
		_shield_bubble.visible = _shield_active
	if _muzzle_flash != null:
		_muzzle_flash.visible = false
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


static func _make_mat(
	albedo: Color,
	roughness: float = 0.72,
	metallic: float = 0.0,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


static func _get_box_mesh(key: StringName, size: Vector3) -> BoxMesh:
	if _skin_meshes.has(key):
		return _skin_meshes[key] as BoxMesh
	var mesh := BoxMesh.new()
	mesh.size = size
	_skin_meshes[key] = mesh
	return mesh


static func _get_cylinder_mesh(key: StringName, top_r: float, bottom_r: float, height: float, segments: int = 10) -> CylinderMesh:
	if _skin_meshes.has(key):
		return _skin_meshes[key] as CylinderMesh
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	mesh.radial_segments = segments
	_skin_meshes[key] = mesh
	return mesh


static func _get_sphere_mesh(key: StringName, radius: float, height: float, segments: int = 12, rings: int = 6) -> SphereMesh:
	if _skin_meshes.has(key):
		return _skin_meshes[key] as SphereMesh
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = rings
	_skin_meshes[key] = mesh
	return mesh


static func _ensure_skin_materials() -> void:
	if not _skin_materials.is_empty():
		return

	# 0 = Standard (classic olive/navy tactical)
	_skin_materials[0] = {
		"torso": _make_mat(Color(0.28, 0.34, 0.22, 1.0), 0.78),
		"shorts": _make_mat(Color(0.16, 0.22, 0.34, 1.0), 0.76),
		"boot": _make_mat(Color(0.16, 0.14, 0.13, 1.0), 0.70),
		"helmet": _make_mat(Color(0.24, 0.30, 0.19, 1.0), 0.72),
		"navy": _make_mat(Color(0.14, 0.19, 0.30, 1.0), 0.70),
		"visor": _make_mat(Color(0.08, 0.12, 0.18, 1.0), 0.20, 0.45),
		"pack": _make_mat(Color(0.22, 0.27, 0.18, 1.0), 0.80),
	}

	# 1 = Desert (Pustynny Komandos)
	_skin_materials[1] = {
		"torso": _make_mat(Color(0.84, 0.72, 0.50, 1.0), 0.78),
		"shorts": _make_mat(Color(0.56, 0.48, 0.30, 1.0), 0.75),
		"boot": _make_mat(Color(0.56, 0.42, 0.25, 1.0), 0.72),
		"tan_pad": _make_mat(Color(0.78, 0.65, 0.43, 1.0), 0.74),
		"shemagh": _make_mat(Color(0.68, 0.52, 0.32, 1.0), 0.86),
		"frame": _make_mat(Color(0.22, 0.18, 0.14, 1.0), 0.65),
		"amber_lens": _make_mat(Color(0.95, 0.58, 0.12, 1.0), 0.15, 0.30, Color(0.88, 0.48, 0.06, 1.0), 0.40),
	}

	# 2 = Arctic (Arktyczny Saper)
	_skin_materials[2] = {
		"torso": _make_mat(Color(0.91, 0.95, 0.99, 1.0), 0.56),
		"shorts": _make_mat(Color(0.25, 0.42, 0.58, 1.0), 0.68),
		"boot": _make_mat(Color(0.20, 0.27, 0.36, 1.0), 0.66),
		"slate_armor": _make_mat(Color(0.32, 0.48, 0.65, 1.0), 0.52, 0.15),
		"fur": _make_mat(Color(0.82, 0.87, 0.93, 1.0), 0.94),
		"ice_visor": _make_mat(Color(0.55, 0.92, 1.0, 1.0), 0.12, 0.20, Color(0.32, 0.85, 1.0, 1.0), 1.65),
	}

	# 3 = Cyber (Cyber-Oddział)
	_skin_materials[3] = {
		"torso": _make_mat(Color(0.11, 0.13, 0.18, 1.0), 0.30, 0.65, Color(0.05, 0.72, 0.95, 1.0), 0.25),
		"shorts": _make_mat(Color(0.14, 0.18, 0.25, 1.0), 0.36, 0.50),
		"boot": _make_mat(Color(0.08, 0.10, 0.15, 1.0), 0.32, 0.65),
		"carbon": _make_mat(Color(0.09, 0.11, 0.16, 1.0), 0.26, 0.75),
		"cyan_neon": _make_mat(Color(0.18, 0.96, 1.0, 1.0), 0.12, 0.20, Color(0.06, 0.92, 1.0, 1.0), 2.40),
	}


func _add_gear_mesh(
	parent: Node3D,
	node_name: String,
	mesh: Mesh,
	mat: Material,
	pos: Vector3,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.position = pos
	if rot_deg != Vector3.ZERO:
		inst.rotation_degrees = rot_deg
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.set_surface_override_material(0, mat)
	parent.add_child(inst)
	_active_gear_nodes.append(inst)
	_flash_meshes.append(inst)
	return inst


func _ensure_skin_gear(target_skin_id: int) -> void:
	if _built_skin_id == target_skin_id:
		return
	_ensure_skin_materials()

	for old_gear in _active_gear_nodes:
		if is_instance_valid(old_gear):
			old_gear.queue_free()
	_active_gear_nodes.clear()
	_flash_meshes.resize(_base_flash_count)
	_built_skin_id = target_skin_id

	var head_pivot := get_node_or_null("Visual/TorsoPivot/HeadPivot") as Node3D
	var torso_pivot := _torso_pivot
	var left_arm := _left_arm_pivot
	var right_arm := _right_arm_pivot

	match target_skin_id:
		0:
			# 0 = Standard: olive/navy tactical helmet, visor, chest rig & backpack
			var m0: Dictionary = _skin_materials[0]
			if head_pivot != null:
				_add_gear_mesh(head_pivot, "StdHelmetDome", _get_sphere_mesh(&"std_helmet_dome", 0.182, 0.22), m0["helmet"], Vector3(0.0, 0.205, 0.01))
				_add_gear_mesh(head_pivot, "StdHelmetBrim", _get_box_mesh(&"std_helmet_brim", Vector3(0.30, 0.032, 0.12)), m0["helmet"], Vector3(0.0, 0.19, -0.115))
				_add_gear_mesh(head_pivot, "StdHelmetRim", _get_box_mesh(&"std_helmet_rim", Vector3(0.37, 0.038, 0.18)), m0["navy"], Vector3(0.0, 0.175, 0.02))
				_add_gear_mesh(head_pivot, "StdVisor", _get_box_mesh(&"std_visor", Vector3(0.25, 0.055, 0.055)), m0["visor"], Vector3(0.0, 0.155, -0.165))
			if torso_pivot != null:
				_add_gear_mesh(torso_pivot, "StdChestRig", _get_box_mesh(&"std_chest_rig", Vector3(0.42, 0.25, 0.27)), m0["navy"], Vector3(0.0, 0.24, 0.0))
				_add_gear_mesh(torso_pivot, "StdPouches", _get_box_mesh(&"std_pouches", Vector3(0.34, 0.095, 0.055)), m0["helmet"], Vector3(0.0, 0.16, -0.145))
				_add_gear_mesh(torso_pivot, "StdBelt", _get_box_mesh(&"std_belt", Vector3(0.43, 0.055, 0.275)), m0["navy"], Vector3(0.0, 0.07, 0.0))
				_add_gear_mesh(torso_pivot, "StdBackpack", _get_box_mesh(&"std_backpack", Vector3(0.28, 0.30, 0.14)), m0["pack"], Vector3(0.0, 0.23, 0.185))
				_add_gear_mesh(torso_pivot, "StdBedroll", _get_cylinder_mesh(&"std_bedroll", 0.052, 0.052, 0.28), m0["navy"], Vector3(0.0, 0.39, 0.18), Vector3(0.0, 0.0, 90.0))
		1:
			# 1 = Pustynny Komandos: tan/sand camo, desert shemagh/scarf collar, tinted amber tactical goggles, tan shoulder pads
			var m1: Dictionary = _skin_materials[1]
			if head_pivot != null:
				_add_gear_mesh(head_pivot, "DesertHelmet", _get_sphere_mesh(&"des_helmet", 0.178, 0.20), m1["tan_pad"], Vector3(0.0, 0.205, 0.01))
				_add_gear_mesh(head_pivot, "DesertGogglesFrame", _get_box_mesh(&"des_gog_frame", Vector3(0.28, 0.072, 0.06)), m1["frame"], Vector3(0.0, 0.165, -0.16))
				_add_gear_mesh(head_pivot, "DesertGogglesLens", _get_box_mesh(&"des_gog_lens", Vector3(0.24, 0.05, 0.04)), m1["amber_lens"], Vector3(0.0, 0.165, -0.175))
				_add_gear_mesh(head_pivot, "DesertGogglesStrap", _get_box_mesh(&"des_gog_strap", Vector3(0.35, 0.035, 0.26)), m1["frame"], Vector3(0.0, 0.17, 0.0))
			if torso_pivot != null:
				_add_gear_mesh(torso_pivot, "DesertShemaghCollar", _get_cylinder_mesh(&"des_shemagh", 0.175, 0.215, 0.13), m1["shemagh"], Vector3(0.0, 0.41, -0.01))
				_add_gear_mesh(torso_pivot, "DesertShemaghTail", _get_box_mesh(&"des_shemagh_tail", Vector3(0.16, 0.14, 0.055)), m1["shemagh"], Vector3(0.04, 0.33, -0.135), Vector3(12.0, 0.0, -8.0))
				_add_gear_mesh(torso_pivot, "DesertChestRig", _get_box_mesh(&"des_chest_rig", Vector3(0.415, 0.21, 0.265)), m1["tan_pad"], Vector3(0.0, 0.21, 0.0))
				_add_gear_mesh(torso_pivot, "DesertPack", _get_box_mesh(&"des_pack", Vector3(0.24, 0.23, 0.11)), m1["shemagh"], Vector3(0.0, 0.22, 0.17))
			if left_arm != null:
				_add_gear_mesh(left_arm, "DesertShoulderL", _get_box_mesh(&"des_shoulder", Vector3(0.15, 0.12, 0.17)), m1["tan_pad"], Vector3(-0.02, -0.02, -0.02))
			if right_arm != null:
				_add_gear_mesh(right_arm, "DesertShoulderR", _get_box_mesh(&"des_shoulder", Vector3(0.15, 0.12, 0.17)), m1["tan_pad"], Vector3(0.02, -0.02, -0.02))
		2:
			# 2 = Arktyczny Saper: snow-white & slate-blue armor, arctic fur-trimmed hood/collar, heavy frost backpack, glowing ice-blue visor
			var m2: Dictionary = _skin_materials[2]
			if head_pivot != null:
				_add_gear_mesh(head_pivot, "ArcticHood", _get_sphere_mesh(&"arc_hood", 0.194, 0.27), m2["slate_armor"], Vector3(0.0, 0.165, 0.025))
				_add_gear_mesh(head_pivot, "ArcticFurTrim", _get_cylinder_mesh(&"arc_fur_trim", 0.182, 0.192, 0.075), m2["fur"], Vector3(0.0, 0.21, -0.055), Vector3(18.0, 0.0, 0.0))
				_add_gear_mesh(head_pivot, "ArcticIceVisor", _get_box_mesh(&"arc_visor", Vector3(0.24, 0.054, 0.052)), m2["ice_visor"], Vector3(0.0, 0.155, -0.17))
			if torso_pivot != null:
				_add_gear_mesh(torso_pivot, "ArcticFurCollar", _get_cylinder_mesh(&"arc_fur_collar", 0.205, 0.24, 0.115), m2["fur"], Vector3(0.0, 0.405, 0.0))
				_add_gear_mesh(torso_pivot, "ArcticChestArmor", _get_box_mesh(&"arc_chest_armor", Vector3(0.43, 0.27, 0.28)), m2["slate_armor"], Vector3(0.0, 0.23, 0.0))
				_add_gear_mesh(torso_pivot, "ArcticFrostPack", _get_box_mesh(&"arc_pack", Vector3(0.34, 0.35, 0.17)), m2["torso"], Vector3(0.0, 0.24, 0.20))
				_add_gear_mesh(torso_pivot, "ArcticCryoTankL", _get_cylinder_mesh(&"arc_tank", 0.048, 0.048, 0.29), m2["slate_armor"], Vector3(-0.105, 0.25, 0.275))
				_add_gear_mesh(torso_pivot, "ArcticCryoTankR", _get_cylinder_mesh(&"arc_tank", 0.048, 0.048, 0.29), m2["slate_armor"], Vector3(0.105, 0.25, 0.275))
				_add_gear_mesh(torso_pivot, "ArcticPackCore", _get_box_mesh(&"arc_pack_core", Vector3(0.07, 0.18, 0.03)), m2["ice_visor"], Vector3(0.0, 0.25, 0.29))
		3:
			# 3 = Cyber-Oddział: dark carbon-titanium armor, glowing cyan neon visor strip, glowing shoulder energy fins, cyber power-core backpack
			var m3: Dictionary = _skin_materials[3]
			if head_pivot != null:
				_add_gear_mesh(head_pivot, "CyberHelmet", _get_sphere_mesh(&"cyb_helmet", 0.185, 0.24), m3["carbon"], Vector3(0.0, 0.185, 0.01))
				_add_gear_mesh(head_pivot, "CyberFaceplate", _get_box_mesh(&"cyb_faceplate", Vector3(0.25, 0.11, 0.075)), m3["carbon"], Vector3(0.0, 0.115, -0.145))
				_add_gear_mesh(head_pivot, "CyberNeonVisor", _get_box_mesh(&"cyb_visor", Vector3(0.27, 0.036, 0.048)), m3["cyan_neon"], Vector3(0.0, 0.155, -0.178))
				_add_gear_mesh(head_pivot, "CyberAntenna", _get_box_mesh(&"cyb_antenna", Vector3(0.024, 0.14, 0.024)), m3["cyan_neon"], Vector3(0.165, 0.25, 0.04))
			if torso_pivot != null:
				_add_gear_mesh(torso_pivot, "CyberChestArmor", _get_box_mesh(&"cyb_chest", Vector3(0.43, 0.29, 0.28)), m3["carbon"], Vector3(0.0, 0.24, 0.0))
				_add_gear_mesh(torso_pivot, "CyberChestCore", _get_box_mesh(&"cyb_chest_core", Vector3(0.09, 0.09, 0.03)), m3["cyan_neon"], Vector3(0.0, 0.26, -0.145))
				_add_gear_mesh(torso_pivot, "CyberBackpack", _get_box_mesh(&"cyb_pack", Vector3(0.30, 0.32, 0.15)), m3["carbon"], Vector3(0.0, 0.24, 0.19))
				_add_gear_mesh(torso_pivot, "CyberPowerCore", _get_cylinder_mesh(&"cyb_core", 0.075, 0.075, 0.06, 12), m3["cyan_neon"], Vector3(0.0, 0.24, 0.265), Vector3(90.0, 0.0, 0.0))
			if left_arm != null:
				_add_gear_mesh(left_arm, "CyberShoulderL", _get_box_mesh(&"cyb_shoulder", Vector3(0.15, 0.11, 0.17)), m3["carbon"], Vector3(-0.02, -0.01, -0.01))
				_add_gear_mesh(left_arm, "CyberEnergyFinL", _get_box_mesh(&"cyb_fin", Vector3(0.028, 0.15, 0.11)), m3["cyan_neon"], Vector3(-0.085, 0.07, 0.01), Vector3(0.0, 0.0, 22.0))
			if right_arm != null:
				_add_gear_mesh(right_arm, "CyberShoulderR", _get_box_mesh(&"cyb_shoulder", Vector3(0.15, 0.11, 0.17)), m3["carbon"], Vector3(0.02, -0.01, -0.01))
				_add_gear_mesh(right_arm, "CyberEnergyFinR", _get_box_mesh(&"cyb_fin", Vector3(0.028, 0.15, 0.11)), m3["cyan_neon"], Vector3(0.085, 0.07, 0.01), Vector3(0.0, 0.0, -22.0))


func apply_skin(skin_id: int) -> void:
	_skin_id = clampi(skin_id, 0, 3)
	if not is_inside_tree():
		return
	_ensure_skin_materials()
	_ensure_skin_gear(_skin_id)

	var mats: Dictionary = _skin_materials.get(_skin_id, {})
	var torso_mat: Material = mats.get("torso", null)
	var shorts_mat: Material = mats.get("shorts", null)
	var boot_mat: Material = mats.get("boot", null)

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
