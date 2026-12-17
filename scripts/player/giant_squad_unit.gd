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
var _muzzle_mat: StandardMaterial3D
var _backpack_core: MeshInstance3D
var _shield_bubble: MeshInstance3D
var _shield_mat: StandardMaterial3D

static var _mats_ready: bool = false
static var _mat_armor_blue: StandardMaterial3D
static var _mat_gold_trim: StandardMaterial3D
static var _mat_dark_slate: StandardMaterial3D
static var _mat_beret_blue: StandardMaterial3D
static var _mat_skin: StandardMaterial3D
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

	_mat_armor_blue = StandardMaterial3D.new()
	_mat_armor_blue.albedo_color = Color(0.11, 0.22, 0.46, 1.0)
	_mat_armor_blue.roughness = 0.45
	_mat_armor_blue.metallic = 0.25

	_mat_gold_trim = StandardMaterial3D.new()
	_mat_gold_trim.albedo_color = Color(0.95, 0.74, 0.20, 1.0)
	_mat_gold_trim.roughness = 0.28
	_mat_gold_trim.metallic = 0.75

	_mat_dark_slate = StandardMaterial3D.new()
	_mat_dark_slate.albedo_color = Color(0.08, 0.11, 0.19, 1.0)
	_mat_dark_slate.roughness = 0.65
	_mat_dark_slate.metallic = 0.15

	_mat_beret_blue = StandardMaterial3D.new()
	_mat_beret_blue.albedo_color = Color(0.16, 0.48, 0.96, 1.0)
	_mat_beret_blue.roughness = 0.55

	_mat_skin = StandardMaterial3D.new()
	_mat_skin.albedo_color = Color(0.84, 0.66, 0.54, 1.0)
	_mat_skin.roughness = 0.7

	_mat_gunmetal = StandardMaterial3D.new()
	_mat_gunmetal.albedo_color = Color(0.18, 0.21, 0.27, 1.0)
	_mat_gunmetal.roughness = 0.35
	_mat_gunmetal.metallic = 0.7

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


func _build_rig() -> void:
	# Ground shadow disc
	var shadow := MeshInstance3D.new()
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 0.62
	shadow_mesh.bottom_radius = 0.62
	shadow_mesh.height = 0.02
	shadow_mesh.radial_segments = 16
	shadow.mesh = shadow_mesh
	shadow.material_override = _mat_shadow
	shadow.position = Vector3(0.0, 0.015, 0.0)
	add_child(shadow)

	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)

	# Legs (chunky armored boots + legs)
	_leg_left = _create_leg(Vector3(-0.20, 0.56, 0.0))
	_leg_right = _create_leg(Vector3(0.20, 0.56, 0.0))
	_rig.add_child(_leg_left)
	_rig.add_child(_leg_right)

	# Torso pivot
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.58, 0.0)
	_rig.add_child(_torso)

	# Belt (gold + dark)
	_add_box(_torso, Vector3(0.68, 0.14, 0.44), Vector3(0.0, 0.07, 0.0), _mat_gold_trim)

	# Main armored chestplate
	_add_box(_torso, Vector3(0.76, 0.56, 0.48), Vector3(0.0, 0.40, 0.0), _mat_armor_blue)
	# Gold chest emblem/collar trim
	_add_box(_torso, Vector3(0.46, 0.16, 0.51), Vector3(0.0, 0.54, -0.01), _mat_gold_trim)

	# Shoulder pauldrons
	_add_box(_torso, Vector3(0.24, 0.24, 0.36), Vector3(-0.46, 0.58, 0.0), _mat_armor_blue)
	_add_box(_torso, Vector3(0.26, 0.07, 0.38), Vector3(-0.46, 0.69, 0.0), _mat_gold_trim)
	_add_box(_torso, Vector3(0.24, 0.24, 0.36), Vector3(0.46, 0.58, 0.0), _mat_armor_blue)
	_add_box(_torso, Vector3(0.26, 0.07, 0.38), Vector3(0.46, 0.69, 0.0), _mat_gold_trim)

	# Tactical Backpack (on +Z side, facing camera)
	_add_box(_torso, Vector3(0.50, 0.50, 0.24), Vector3(0.0, 0.42, 0.34), _mat_dark_slate)
	_add_box(_torso, Vector3(0.54, 0.10, 0.26), Vector3(0.0, 0.62, 0.34), _mat_gold_trim)
	_backpack_core = _add_box(_torso, Vector3(0.24, 0.24, 0.08), Vector3(0.0, 0.40, 0.45), _mat_accent_minigun)

	# Head & iconic Blue Beret
	var head := _add_box(_torso, Vector3(0.34, 0.32, 0.34), Vector3(0.0, 0.86, 0.0), _mat_skin)
	# Tactical visor facing -Z
	_add_box(head, Vector3(0.30, 0.10, 0.08), Vector3(0.0, 0.03, -0.16), _mat_dark_slate)
	# Blue Beret tilted slightly
	var beret := Node3D.new()
	beret.position = Vector3(0.03, 0.19, 0.0)
	beret.rotation = Vector3(0.06, 0.0, -0.18)
	head.add_child(beret)
	var beret_mesh := CylinderMesh.new()
	beret_mesh.top_radius = 0.24
	beret_mesh.bottom_radius = 0.20
	beret_mesh.height = 0.13
	beret_mesh.radial_segments = 14
	var beret_mi := MeshInstance3D.new()
	beret_mi.mesh = beret_mesh
	beret_mi.material_override = _mat_beret_blue
	beret.add_child(beret_mi)
	# Gold beret badge
	_add_box(beret, Vector3(0.07, 0.07, 0.04), Vector3(-0.08, 0.0, -0.20), _mat_gold_trim)

	# Arms holding heavy weapon forward (-Z)
	_arm_left = Node3D.new()
	_arm_left.position = Vector3(-0.46, 0.48, -0.06)
	_torso.add_child(_arm_left)
	_add_box(_arm_left, Vector3(0.18, 0.18, 0.46), Vector3(0.08, -0.10, -0.20), _mat_armor_blue)

	_arm_right = Node3D.new()
	_arm_right.position = Vector3(0.46, 0.48, -0.06)
	_torso.add_child(_arm_right)
	_add_box(_arm_right, Vector3(0.18, 0.18, 0.46), Vector3(-0.08, -0.10, -0.20), _mat_armor_blue)

	# Weapon pivot (pointing forward along -Z)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.0, 0.34, -0.34)
	_torso.add_child(_weapon_pivot)

	_build_weapons()

	# Muzzle flash mesh at weapon tip (-Z)
	_muzzle_mat = StandardMaterial3D.new()
	_muzzle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_muzzle_mat.albedo_color = Color(1.0, 0.85, 0.28, 0.95)

	_muzzle_flash = MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.22
	flash_mesh.height = 0.44
	flash_mesh.radial_segments = 10
	flash_mesh.rings = 6
	_muzzle_flash.mesh = flash_mesh
	_muzzle_flash.material_override = _muzzle_mat
	_muzzle_flash.position = Vector3(0.0, 0.0, -0.82)
	_muzzle_flash.scale = Vector3(0.95, 0.95, 1.65)
	_muzzle_flash.visible = false
	_weapon_pivot.add_child(_muzzle_flash)

	# Translucent glowing cyan/blue ShieldBubble (radius ~0.95, centered at Y=0.95)
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_mat.albedo_color = Color(0.18, 0.78, 1.0, 0.24)

	_shield_bubble = MeshInstance3D.new()
	_shield_bubble.name = "ShieldBubble"
	var shield_mesh := SphereMesh.new()
	shield_mesh.radius = 0.95
	shield_mesh.height = 1.90
	shield_mesh.radial_segments = 24
	shield_mesh.rings = 16
	_shield_bubble.mesh = shield_mesh
	_shield_bubble.material_override = _shield_mat
	_shield_bubble.position = Vector3(0.0, 0.95, 0.0)
	_shield_bubble.visible = false
	add_child(_shield_bubble)


func _create_leg(hip_pos: Vector3) -> Node3D:
	var leg := Node3D.new()
	leg.position = hip_pos
	# Thigh/greave
	_add_box(leg, Vector3(0.24, 0.34, 0.26), Vector3(0.0, -0.20, 0.0), _mat_dark_slate)
	# Heavy armored boot
	_add_box(leg, Vector3(0.26, 0.20, 0.34), Vector3(0.0, -0.46, -0.03), _mat_armor_blue)
	return leg


func _build_weapons() -> void:
	# 0 = MINIGUN: multi-barrel rotary gun
	_minigun_node = Node3D.new()
	_weapon_pivot.add_child(_minigun_node)
	_add_box(_minigun_node, Vector3(0.28, 0.26, 0.42), Vector3(0.0, 0.0, -0.05), _mat_gunmetal)
	# Underslung ammo drum
	var drum := _add_cylinder(_minigun_node, 0.16, 0.22, Vector3(0.0, -0.18, -0.04), _mat_gold_trim)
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
	var clamp_ring := _add_cylinder(_minigun_barrels, 0.11, 0.06, Vector3(0.0, 0.0, -0.42), _mat_gold_trim)
	clamp_ring.rotation.x = PI * 0.5

	# 1 = GRENADIER: heavy launcher
	_grenadier_node = Node3D.new()
	_weapon_pivot.add_child(_grenadier_node)
	_add_box(_grenadier_node, Vector3(0.32, 0.30, 0.46), Vector3(0.0, 0.02, -0.08), _mat_gunmetal)
	var g_drum := _add_cylinder(_grenadier_node, 0.19, 0.22, Vector3(0.0, -0.04, -0.10), _mat_accent_grenadier)
	g_drum.rotation.x = PI * 0.5
	var g_barrel := _add_cylinder(_grenadier_node, 0.11, 0.46, Vector3(0.0, 0.05, -0.46), _mat_dark_slate)
	g_barrel.rotation.x = PI * 0.5
	var g_muzzle := _add_cylinder(_grenadier_node, 0.135, 0.10, Vector3(0.0, 0.05, -0.68), _mat_accent_grenadier)
	g_muzzle.rotation.x = PI * 0.5

	# 2 = LASER: glowing cyan energy cannon
	_laser_node = Node3D.new()
	_weapon_pivot.add_child(_laser_node)
	_add_box(_laser_node, Vector3(0.26, 0.26, 0.50), Vector3(0.0, 0.0, -0.10), _mat_armor_blue)
	_add_box(_laser_node, Vector3(0.30, 0.08, 0.56), Vector3(0.0, 0.0, -0.34), _mat_accent_laser)
	var l_barrel := _add_cylinder(_laser_node, 0.075, 0.48, Vector3(0.0, 0.0, -0.48), _mat_gunmetal)
	l_barrel.rotation.x = PI * 0.5
	var l_emitter := _add_cylinder(_laser_node, 0.095, 0.08, Vector3(0.0, 0.0, -0.72), _mat_accent_laser)
	l_emitter.rotation.x = PI * 0.5


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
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

	if _backpack_core != null:
		match archetype:
			1:
				_backpack_core.material_override = _mat_accent_grenadier
			2:
				_backpack_core.material_override = _mat_accent_laser
			_:
				_backpack_core.material_override = _mat_accent_minigun

	if _muzzle_mat != null:
		match archetype:
			1:
				_muzzle_mat.albedo_color = Color(1.0, 0.52, 0.18, 0.95)
			2:
				_muzzle_mat.albedo_color = Color(0.28, 0.95, 1.0, 0.95)
			_:
				_muzzle_mat.albedo_color = Color(1.0, 0.85, 0.28, 0.95)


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
		_weapon_pivot.position.z = -0.34 + _recoil_offset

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
