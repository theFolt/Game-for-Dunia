class_name GiantSquadUnit
extends Node3D
## Recruited Big Soldier (Giant Commando) fighting directly inside the player's squad.
##
## Moves with the squad along X and shoots straight forward (-Z) in the exact
## same direction as normal soldiers, rendered as a chunky stylized 3D commando.

signal expired(unit: GiantSquadUnit)

var archetype: int = 0 # Matches GiantPedestal.Archetype (0=MINIGUN, 1=GRENADIER, 2=LASER)
var target_local_position: Vector3 = Vector3.ZERO
var time_remaining: float = 14.0
var fire_timer: float = 0.05

var _bob_phase: float = 0.0
var _muzzle_timer: float = 0.0
var _recoil_offset: float = 0.0
var _barrel_spin_speed: float = 0.0
var _shield_active: bool = false
var _shield_pulse_phase: float = 0.0

var _rig: Node3D
var _torso: Node3D
var _leg_left: Node3D
var _leg_right: Node3D
var _arm_left: Node3D
var _arm_right: Node3D
var _weapon_pivot: Node3D
var _minigun_node: Node3D
var _minigun_barrels: Node3D
var _grenadier_node: Node3D
var _laser_node: Node3D
var _muzzle_flash: MeshInstance3D
var _shield_bubble: MeshInstance3D

static var _mats_ready: bool = false
static var _unit_box: BoxMesh
static var _unit_cylinder: CylinderMesh
static var _shadow_mesh: CylinderMesh
static var _beret_mesh: CylinderMesh
static var _flash_mesh: SphereMesh
static var _shield_mesh: SphereMesh
static var _muzzle_mat: StandardMaterial3D
static var _muzzle_mats: Array[StandardMaterial3D] = []
static var _shield_mat: StandardMaterial3D
static var _mat_vest_blue: StandardMaterial3D
static var _mat_pants_blue: StandardMaterial3D
static var _mat_beret_blue: StandardMaterial3D
static var _mat_skin: StandardMaterial3D
static var _mat_hair_beard: StandardMaterial3D
static var _mat_gold_armor: StandardMaterial3D
static var _mat_brass_bullet: StandardMaterial3D
static var _mat_leather_dark: StandardMaterial3D
static var _mat_wrist_wrap: StandardMaterial3D
static var _mat_frayed_trim: StandardMaterial3D
static var _mat_silver: StandardMaterial3D
static var _mat_gunmetal: StandardMaterial3D
static var _mat_shadow: StandardMaterial3D
static var _mat_accent_minigun: StandardMaterial3D
static var _mat_accent_grenadier: StandardMaterial3D
static var _mat_accent_laser: StandardMaterial3D


func _ready() -> void:
	_ensure_materials()
	_bob_phase = randf() * TAU
	_build_rig()
	_apply_archetype_visuals()


static func _ensure_materials() -> void:
	if _mats_ready:
		return
	_mats_ready = true

	_mat_vest_blue = StandardMaterial3D.new()
	_mat_vest_blue.albedo_color = Color(0.11, 0.40, 0.76, 1.0)
	_mat_vest_blue.roughness = 0.65
	_mat_vest_blue.metallic = 0.05

	_mat_pants_blue = StandardMaterial3D.new()
	_mat_pants_blue.albedo_color = Color(0.10, 0.33, 0.66, 1.0)
	_mat_pants_blue.roughness = 0.72

	_mat_beret_blue = StandardMaterial3D.new()
	_mat_beret_blue.albedo_color = Color(0.14, 0.28, 0.56, 1.0)
	_mat_beret_blue.roughness = 0.58

	_mat_skin = StandardMaterial3D.new()
	_mat_skin.albedo_color = Color(0.86, 0.63, 0.46, 1.0)
	_mat_skin.roughness = 0.68

	_mat_hair_beard = StandardMaterial3D.new()
	_mat_hair_beard.albedo_color = Color(0.15, 0.10, 0.08, 1.0)
	_mat_hair_beard.roughness = 0.85

	_mat_gold_armor = StandardMaterial3D.new()
	_mat_gold_armor.albedo_color = Color(0.80, 0.57, 0.17, 1.0)
	_mat_gold_armor.roughness = 0.38
	_mat_gold_armor.metallic = 0.52

	_mat_brass_bullet = StandardMaterial3D.new()
	_mat_brass_bullet.albedo_color = Color(0.92, 0.74, 0.24, 1.0)
	_mat_brass_bullet.roughness = 0.26
	_mat_brass_bullet.metallic = 0.80

	_mat_leather_dark = StandardMaterial3D.new()
	_mat_leather_dark.albedo_color = Color(0.14, 0.14, 0.16, 1.0)
	_mat_leather_dark.roughness = 0.76
	_mat_leather_dark.metallic = 0.08

	_mat_wrist_wrap = StandardMaterial3D.new()
	_mat_wrist_wrap.albedo_color = Color(0.78, 0.72, 0.60, 1.0)
	_mat_wrist_wrap.roughness = 0.88

	_mat_frayed_trim = StandardMaterial3D.new()
	_mat_frayed_trim.albedo_color = Color(0.76, 0.79, 0.84, 1.0)
	_mat_frayed_trim.roughness = 0.85

	_mat_silver = StandardMaterial3D.new()
	_mat_silver.albedo_color = Color(0.74, 0.78, 0.84, 1.0)
	_mat_silver.roughness = 0.28
	_mat_silver.metallic = 0.80

	_mat_gunmetal = StandardMaterial3D.new()
	_mat_gunmetal.albedo_color = Color(0.18, 0.21, 0.26, 1.0)
	_mat_gunmetal.roughness = 0.35
	_mat_gunmetal.metallic = 0.70

	_mat_shadow = StandardMaterial3D.new()
	_mat_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_shadow.albedo_color = Color(0.02, 0.03, 0.06, 0.55)

	_mat_accent_minigun = StandardMaterial3D.new()
	_mat_accent_minigun.albedo_color = Color(1.0, 0.76, 0.22, 1.0)
	_mat_accent_minigun.emission_enabled = true
	_mat_accent_minigun.emission = Color(1.0, 0.72, 0.15, 1.0)
	_mat_accent_minigun.emission_energy_multiplier = 1.6

	_mat_accent_grenadier = StandardMaterial3D.new()
	_mat_accent_grenadier.albedo_color = Color(1.0, 0.42, 0.16, 1.0)
	_mat_accent_grenadier.emission_enabled = true
	_mat_accent_grenadier.emission = Color(1.0, 0.36, 0.12, 1.0)
	_mat_accent_grenadier.emission_energy_multiplier = 1.8

	_mat_accent_laser = StandardMaterial3D.new()
	_mat_accent_laser.albedo_color = Color(0.24, 0.92, 1.0, 1.0)
	_mat_accent_laser.emission_enabled = true
	_mat_accent_laser.emission = Color(0.18, 0.88, 1.0, 1.0)
	_mat_accent_laser.emission_energy_multiplier = 2.4

	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE

	_unit_cylinder = CylinderMesh.new()
	_unit_cylinder.top_radius = 0.5
	_unit_cylinder.bottom_radius = 0.5
	_unit_cylinder.height = 1.0
	_unit_cylinder.radial_segments = 12

	_shadow_mesh = CylinderMesh.new()
	_shadow_mesh.top_radius = 0.62
	_shadow_mesh.bottom_radius = 0.62
	_shadow_mesh.height = 0.02
	_shadow_mesh.radial_segments = 16

	_beret_mesh = CylinderMesh.new()
	_beret_mesh.top_radius = 0.23
	_beret_mesh.bottom_radius = 0.19
	_beret_mesh.height = 0.12
	_beret_mesh.radial_segments = 14

	_flash_mesh = SphereMesh.new()
	_flash_mesh.radius = 0.22
	_flash_mesh.height = 0.44
	_flash_mesh.radial_segments = 10
	_flash_mesh.rings = 6

	_shield_mesh = SphereMesh.new()
	_shield_mesh.radius = 0.95
	_shield_mesh.height = 1.90
	_shield_mesh.radial_segments = 16
	_shield_mesh.rings = 10

	_muzzle_mats.clear()
	for col: Color in [
		Color(1.0, 0.85, 0.28, 0.95),
		Color(1.0, 0.52, 0.18, 0.95),
		Color(0.28, 0.95, 1.0, 0.95),
	]:
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm.albedo_color = col
		_muzzle_mats.append(mm)
	_muzzle_mat = _muzzle_mats[0]

	_shield_mat = StandardMaterial3D.new()
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_mat.albedo_color = Color(0.18, 0.78, 1.0, 0.24)


func _build_rig() -> void:
	# Ground shadow disc
	var shadow := MeshInstance3D.new()
	shadow.mesh = _shadow_mesh
	shadow.material_override = _mat_shadow
	shadow.position = Vector3(0.0, 0.015, 0.0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)

	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)

	# Legs (blue cargo pants + gold/tan armored knee-pads & combat boots)
	_leg_left = _create_leg(Vector3(-0.20, 0.58, 0.0), false)
	_leg_right = _create_leg(Vector3(0.20, 0.58, 0.0), true)
	_rig.add_child(_leg_left)
	_rig.add_child(_leg_right)

	# Torso pivot
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.60, 0.0)
	_rig.add_child(_torso)

	# Dark tactical waist belt with pouches & silver buckle
	_add_box(_torso, Vector3(0.68, 0.11, 0.44), Vector3(0.0, 0.06, 0.0), _mat_leather_dark)
	_add_box(_torso, Vector3(0.12, 0.10, 0.04), Vector3(0.0, 0.06, -0.225), _mat_silver)
	_add_box(_torso, Vector3(0.14, 0.12, 0.08), Vector3(-0.22, 0.06, -0.22), _mat_leather_dark)
	_add_box(_torso, Vector3(0.14, 0.12, 0.08), Vector3(0.22, 0.06, -0.22), _mat_leather_dark)

	# Blue sleeveless vest (shadows disabled for mobile performance)
	var vest_mi := _add_box(_torso, Vector3(0.70, 0.52, 0.44), Vector3(0.0, 0.36, 0.0), _mat_vest_blue)
	vest_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tanned muscular chest V-neck & thick neck/traps
	_add_box(_torso, Vector3(0.26, 0.16, 0.06), Vector3(0.0, 0.54, -0.205), _mat_skin)
	_add_box(_torso, Vector3(0.30, 0.14, 0.26), Vector3(0.0, 0.65, 0.0), _mat_skin)
	# Frayed light-grey sleeveless armhole trim
	_add_box(_torso, Vector3(0.05, 0.22, 0.34), Vector3(-0.355, 0.50, 0.0), _mat_frayed_trim)
	_add_box(_torso, Vector3(0.05, 0.22, 0.34), Vector3(0.355, 0.50, 0.0), _mat_frayed_trim)

	# Black left-shoulder harness strap with silver buckle
	_add_box(_torso, Vector3(0.11, 0.30, 0.47), Vector3(-0.21, 0.48, 0.0), _mat_leather_dark)
	_add_box(_torso, Vector3(0.09, 0.06, 0.485), Vector3(-0.21, 0.48, 0.0), _mat_silver)

	# Diagonal gold/brass bullet bandolier across chest (-Z) & back (+Z)
	_build_bandolier(_torso)

	# Head: muscular tanned skin, dark beard & hair, blue beret (no visor/helmet)
	var head := _add_box(_torso, Vector3(0.32, 0.32, 0.32), Vector3(0.0, 0.86, 0.0), _mat_skin)
	# Dark hair on back/sides
	_add_box(head, Vector3(0.34, 0.14, 0.24), Vector3(0.0, 0.05, 0.05), _mat_hair_beard)
	# Thick dark beard, mustache & brow
	_add_box(head, Vector3(0.33, 0.12, 0.21), Vector3(0.0, -0.10, -0.065), _mat_hair_beard)
	_add_box(head, Vector3(0.22, 0.06, 0.05), Vector3(0.0, -0.04, -0.165), _mat_hair_beard)
	_add_box(head, Vector3(0.26, 0.04, 0.04), Vector3(0.0, 0.06, -0.155), _mat_hair_beard)

	# Iconic Blue Beret (tilted slightly)
	var beret := Node3D.new()
	beret.position = Vector3(0.03, 0.19, 0.0)
	beret.rotation = Vector3(0.06, 0.0, -0.18)
	head.add_child(beret)
	var beret_mi := MeshInstance3D.new()
	beret_mi.mesh = _beret_mesh
	beret_mi.material_override = _mat_beret_blue
	beret_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beret.add_child(beret_mi)
	_add_cylinder(beret, 0.185, 0.03, Vector3(0.0, -0.055, 0.0), _mat_leather_dark)
	# Silver beret crest badge
	_add_box(beret, Vector3(0.06, 0.06, 0.04), Vector3(-0.08, 0.0, -0.195), _mat_silver)

	# Muscular bare tanned arms with beige wrist wraps & dark fingerless gloves
	_arm_left = _create_arm(Vector3(-0.44, 0.48, -0.04), 1.0)
	_arm_right = _create_arm(Vector3(0.44, 0.48, -0.04), -1.0)
	_torso.add_child(_arm_left)
	_torso.add_child(_arm_right)

	# Weapon pivot (pointing forward along -Z)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.0, 0.34, -0.36)
	_torso.add_child(_weapon_pivot)

	_build_weapons()

	# Muzzle flash mesh at weapon tip (-Z)
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.mesh = _flash_mesh
	_muzzle_flash.material_override = _muzzle_mat
	_muzzle_flash.position = Vector3(0.0, 0.0, -0.82)
	_muzzle_flash.scale = Vector3(0.95, 0.95, 1.65)
	_muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muzzle_flash.visible = false
	_weapon_pivot.add_child(_muzzle_flash)

	# Translucent glowing cyan/blue ShieldBubble (radius ~0.95, centered at Y=0.95)
	_shield_bubble = MeshInstance3D.new()
	_shield_bubble.name = "ShieldBubble"
	_shield_bubble.mesh = _shield_mesh
	_shield_bubble.material_override = _shield_mat
	_shield_bubble.position = Vector3(0.0, 0.95, 0.0)
	_shield_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_bubble.visible = false
	add_child(_shield_bubble)


func _build_bandolier(torso: Node3D) -> void:
	# Diagonal strap from right shoulder (+X, top) down to left hip (-X, bottom)
	# Front (-Z) and Back (+Z) straps + brass bullets
	for side_z in [-0.23, 0.23]:
		var strap := _add_box(torso, Vector3(0.11, 0.76, 0.03), Vector3(0.0, 0.37, side_z), _mat_leather_dark)
		strap.rotation.z = -0.74
		for i in range(8):
			var t := float(i) / 7.0 - 0.5
			var bx := t * 0.48
			var by := 0.37 + t * 0.42
			var bullet := _add_cylinder(torso, 0.022, 0.11, Vector3(bx, by, side_z + ( -0.015 if side_z < 0.0 else 0.015)), _mat_brass_bullet)
			bullet.rotation.z = -0.74 + PI * 0.5
	# Shoulder cap connecting front & back bandolier
	var cap := _add_box(torso, Vector3(0.13, 0.06, 0.48), Vector3(0.24, 0.61, 0.0), _mat_leather_dark)
	cap.rotation.z = -0.25


func _create_arm(shoulder_pos: Vector3, inward_sign: float) -> Node3D:
	var arm := Node3D.new()
	arm.position = shoulder_pos
	# Muscular tanned bicep & forearm
	_add_box(arm, Vector3(0.22, 0.22, 0.22), Vector3(inward_sign * 0.02, -0.02, -0.04), _mat_skin)
	_add_box(arm, Vector3(0.19, 0.18, 0.22), Vector3(inward_sign * 0.06, -0.11, -0.17), _mat_skin)
	# Beige cloth wrist wrap
	_add_box(arm, Vector3(0.20, 0.19, 0.12), Vector3(inward_sign * 0.08, -0.12, -0.28), _mat_wrist_wrap)
	# Dark fingerless glove + exposed tanned fingers
	_add_box(arm, Vector3(0.19, 0.17, 0.10), Vector3(inward_sign * 0.09, -0.12, -0.36), _mat_leather_dark)
	_add_box(arm, Vector3(0.14, 0.10, 0.05), Vector3(inward_sign * 0.09, -0.13, -0.41), _mat_skin)
	return arm


func _create_leg(hip_pos: Vector3, has_holster: bool) -> Node3D:
	var leg := Node3D.new()
	leg.position = hip_pos
	# Blue cargo pants (upper thigh)
	_add_box(leg, Vector3(0.24, 0.24, 0.26), Vector3(0.0, -0.12, 0.0), _mat_pants_blue)
	if has_holster:
		_add_box(leg, Vector3(0.08, 0.18, 0.12), Vector3(0.13, -0.10, 0.0), _mat_leather_dark)
		_add_box(leg, Vector3(0.085, 0.06, 0.125), Vector3(0.13, -0.17, 0.0), _mat_gold_armor)
	else:
		_add_box(leg, Vector3(0.06, 0.14, 0.14), Vector3(-0.13, -0.10, 0.02), _mat_pants_blue)
	# Gold/tan armored shin & dark knee strap
	_add_box(leg, Vector3(0.25, 0.20, 0.27), Vector3(0.0, -0.33, 0.0), _mat_gold_armor)
	_add_box(leg, Vector3(0.26, 0.05, 0.28), Vector3(0.0, -0.24, 0.01), _mat_leather_dark)
	# Gold/tan knee-pad on front (-Z)
	_add_box(leg, Vector3(0.18, 0.14, 0.07), Vector3(0.0, -0.24, -0.14), _mat_gold_armor)
	# Heavy gold/tan combat boot + dark sole
	_add_box(leg, Vector3(0.26, 0.16, 0.34), Vector3(0.0, -0.49, -0.03), _mat_gold_armor)
	_add_box(leg, Vector3(0.27, 0.04, 0.35), Vector3(0.0, -0.56, -0.03), _mat_leather_dark)
	return leg


func _build_weapons() -> void:
	# 0 = MINIGUN: multi-barrel rotary gun
	_minigun_node = Node3D.new()
	_weapon_pivot.add_child(_minigun_node)
	_add_box(_minigun_node, Vector3(0.28, 0.26, 0.42), Vector3(0.0, 0.0, -0.05), _mat_gunmetal)
	# Underslung ammo drum
	var drum := _add_cylinder(_minigun_node, 0.16, 0.22, Vector3(0.0, -0.18, -0.04), _mat_brass_bullet)
	drum.rotation.z = PI * 0.5
	# Rotary barrel cluster
	_minigun_barrels = Node3D.new()
	_minigun_barrels.position = Vector3(0.0, 0.0, -0.26)
	_minigun_node.add_child(_minigun_barrels)
	var offsets := [
		Vector3(-0.06, 0.06, 0.0),
		Vector3(0.06, 0.06, 0.0),
		Vector3(-0.06, -0.06, 0.0),
		Vector3(0.06, -0.06, 0.0),
	]
	for off in offsets:
		var barrel := _add_cylinder(_minigun_barrels, 0.032, 0.56, Vector3(off.x, off.y, -0.26), _mat_gunmetal)
		barrel.rotation.x = PI * 0.5
	# Barrel clamp ring
	var clamp_ring := _add_cylinder(_minigun_barrels, 0.11, 0.06, Vector3(0.0, 0.0, -0.42), _mat_brass_bullet)
	clamp_ring.rotation.x = PI * 0.5

	# 1 = GRENADIER: heavy launcher
	_grenadier_node = Node3D.new()
	_weapon_pivot.add_child(_grenadier_node)
	_add_box(_grenadier_node, Vector3(0.32, 0.30, 0.46), Vector3(0.0, 0.02, -0.08), _mat_gunmetal)
	var g_drum := _add_cylinder(_grenadier_node, 0.19, 0.22, Vector3(0.0, -0.04, -0.10), _mat_accent_grenadier)
	g_drum.rotation.x = PI * 0.5
	var g_barrel := _add_cylinder(_grenadier_node, 0.11, 0.46, Vector3(0.0, 0.05, -0.46), _mat_leather_dark)
	g_barrel.rotation.x = PI * 0.5
	var g_muzzle := _add_cylinder(_grenadier_node, 0.135, 0.10, Vector3(0.0, 0.05, -0.68), _mat_accent_grenadier)
	g_muzzle.rotation.x = PI * 0.5

	# 2 = LASER: glowing cyan energy cannon
	_laser_node = Node3D.new()
	_weapon_pivot.add_child(_laser_node)
	_add_box(_laser_node, Vector3(0.26, 0.26, 0.50), Vector3(0.0, 0.0, -0.10), _mat_vest_blue)
	_add_box(_laser_node, Vector3(0.30, 0.08, 0.56), Vector3(0.0, 0.0, -0.34), _mat_accent_laser)
	var l_barrel := _add_cylinder(_laser_node, 0.075, 0.48, Vector3(0.0, 0.0, -0.48), _mat_gunmetal)
	l_barrel.rotation.x = PI * 0.5
	var l_emitter := _add_cylinder(_laser_node, 0.095, 0.08, Vector3(0.0, 0.0, -0.72), _mat_accent_laser)
	l_emitter.rotation.x = PI * 0.5


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_box
	mi.scale = size
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_cylinder
	mi.scale = Vector3(radius * 2.0, height, radius * 2.0)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func setup(giant_archetype: int, duration: float = 14.0) -> void:
	archetype = giant_archetype
	time_remaining = duration
	fire_timer = 0.05
	_apply_archetype_visuals()


func set_shield_active(active: bool) -> void:
	_shield_active = active
	if _shield_bubble != null:
		_shield_bubble.visible = active


func get_fire_interval() -> float:
	match archetype:
		0: # MINIGUN
			return 0.13
		1: # GRENADIER
			return 0.45
		2: # LASER
			return 0.24
	return 0.15


func get_shot_damage() -> float:
	match archetype:
		0: # MINIGUN
			return 3.0
		1: # GRENADIER
			return 8.5
		2: # LASER
			return 6.0
	return 3.0


func get_archetype_name() -> String:
	match archetype:
		0:
			return "MINIGUN"
		1:
			return "GRENADIER"
		2:
			return "LASER"
	return "GIGANT"


func flash_muzzle() -> void:
	_muzzle_timer = 0.065
	_recoil_offset = 0.08
	_barrel_spin_speed = 24.0
	if _muzzle_flash != null:
		_muzzle_flash.visible = true
		_muzzle_flash.rotation.z = randf() * TAU
		var s := randf_range(0.85, 1.25)
		_muzzle_flash.scale = Vector3(s, s, s * 1.6)


func _apply_archetype_visuals() -> void:
	if _minigun_node != null:
		_minigun_node.visible = (archetype == 0)
	if _grenadier_node != null:
		_grenadier_node.visible = (archetype == 1)
	if _laser_node != null:
		_laser_node.visible = (archetype == 2)

	if _muzzle_flash != null and not _muzzle_mats.is_empty():
		var idx := clampi(archetype, 0, _muzzle_mats.size() - 1)
		_muzzle_flash.material_override = _muzzle_mats[idx]


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-10.0 * delta)
	position = position.lerp(target_local_position, weight)

	# Heavy stomping march animation
	_bob_phase += delta * 10.5
	if _rig != null:
		_rig.position.y = absf(sin(_bob_phase)) * 0.055
	if _leg_left != null and _leg_right != null:
		var stride := sin(_bob_phase) * 0.34
		_leg_left.rotation.x = stride
		_leg_right.rotation.x = -stride
	if _torso != null:
		_torso.rotation.y = sin(_bob_phase) * 0.05

	# Weapon recoil & muzzle flash decay
	if _recoil_offset > 0.0:
		_recoil_offset = maxf(0.0, _recoil_offset - delta * 0.85)
	if _weapon_pivot != null:
		_weapon_pivot.position.z = -0.36 + _recoil_offset

	if _muzzle_timer > 0.0:
		_muzzle_timer -= delta
		if _muzzle_timer <= 0.0 and _muzzle_flash != null:
			_muzzle_flash.visible = false

	if _minigun_barrels != null and archetype == 0:
		if _barrel_spin_speed > 0.0:
			_minigun_barrels.rotation.z += _barrel_spin_speed * delta
			_barrel_spin_speed = maxf(0.0, _barrel_spin_speed - delta * 36.0)

	# Subtle shield pulse
	if _shield_active and _shield_bubble != null:
		_shield_pulse_phase += delta * 4.5
		var pulse := 1.0 + sin(_shield_pulse_phase) * 0.025
		_shield_bubble.scale = Vector3(pulse, pulse, pulse)
		if _shield_mat != null:
			_shield_mat.albedo_color.a = 0.22 + sin(_shield_pulse_phase * 1.3) * 0.05

	time_remaining -= delta
	if time_remaining <= 0.0:
		expired.emit(self)
		queue_free()
