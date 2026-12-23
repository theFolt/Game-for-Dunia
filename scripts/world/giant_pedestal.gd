class_name GiantPedestal
extends Node3D
## Recruitable Big Soldier pedestal appearing on ANY random lane.
##
## Shoot it to charge (or spend run gold when running close). Once recruited,
## the pedestal disappears and a Big Soldier (GiantSquadUnit) joins the player's
## squad to shoot straight forward alongside normal soldiers!

signal recruited(pedestal: GiantPedestal, archetype: int)

enum Archetype {
	MINIGUN = 0,
	GRENADIER = 1,
	LASER = 2,
}

@export var required_charge: int = 12
@export var gold_activation_cost: int = 10
@export var hit_radius: float = 1.15

var archetype: Archetype = Archetype.MINIGUN
var current_charge: int = 0
var is_recruited: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _flash_timer: float = 0.0
var _pulse_phase: float = 0.0

@onready var _base_glow: MeshInstance3D = get_node_or_null("BaseGlow") as MeshInstance3D
@onready var _pedestal_base: Node3D = get_node_or_null("PedestalBase") as Node3D
@onready var _rune_ring: MeshInstance3D = get_node_or_null("PedestalBase/RuneRing") as MeshInstance3D
@onready var _statue_pivot: Node3D = get_node_or_null("StatuePivot") as Node3D
@onready var _status_label: Label3D = $StatusLabel

var _armor_meshes: Array[MeshInstance3D] = []
var _rune_meshes: Array[MeshInstance3D] = []

var _minigun_node: Node3D
var _grenadier_node: Node3D
var _laser_node: Node3D

static var _mats_ready: bool = false
static var _unit_box: BoxMesh
static var _unit_cylinder: CylinderMesh
static var _beret_mesh: CylinderMesh
static var _mat_leather_dark: StandardMaterial3D
static var _mat_pants_blue: StandardMaterial3D
static var _mat_beret: StandardMaterial3D
static var _mat_skin: StandardMaterial3D
static var _mat_hair_beard: StandardMaterial3D
static var _mat_gold_armor: StandardMaterial3D
static var _mat_wrist_wrap: StandardMaterial3D
static var _mat_frayed_trim: StandardMaterial3D
static var _mat_silver: StandardMaterial3D
static var _mat_gunmetal: StandardMaterial3D
static var _mat_weathered_stone: StandardMaterial3D
static var _statue_trim_mat: StandardMaterial3D
static var _mat_armor_normal: StandardMaterial3D
static var _mat_armor_flash: StandardMaterial3D
static var _mats_accent: Array[StandardMaterial3D] = []
static var _mats_rune: Array[StandardMaterial3D] = []
static var _mats_glow: Array[StandardMaterial3D] = []


func _ready() -> void:
	_ensure_shared_materials()
	_init_instance_materials()
	_build_pedestal_carvings()
	_build_statue()
	_refresh_visuals()


static func _ensure_shared_materials() -> void:
	if _mats_ready:
		return
	_mats_ready = true

	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE

	_unit_cylinder = CylinderMesh.new()
	_unit_cylinder.top_radius = 0.5
	_unit_cylinder.bottom_radius = 0.5
	_unit_cylinder.height = 1.0
	_unit_cylinder.radial_segments = 12
	_unit_cylinder.rings = 1

	_beret_mesh = CylinderMesh.new()
	_beret_mesh.top_radius = 0.23
	_beret_mesh.bottom_radius = 0.19
	_beret_mesh.height = 0.12
	_beret_mesh.radial_segments = 12
	_beret_mesh.rings = 1

	_mat_leather_dark = StandardMaterial3D.new()
	_mat_leather_dark.albedo_color = Color(0.14, 0.14, 0.16, 1.0)
	_mat_leather_dark.roughness = 0.76
	_mat_leather_dark.metallic = 0.08

	_mat_pants_blue = StandardMaterial3D.new()
	_mat_pants_blue.albedo_color = Color(0.10, 0.33, 0.66, 1.0)
	_mat_pants_blue.roughness = 0.72

	_mat_beret = StandardMaterial3D.new()
	_mat_beret.albedo_color = Color(0.14, 0.28, 0.56, 1.0)
	_mat_beret.roughness = 0.58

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

	_mat_weathered_stone = StandardMaterial3D.new()
	_mat_weathered_stone.albedo_color = Color(0.24, 0.22, 0.20, 1.0)
	_mat_weathered_stone.roughness = 0.92
	_mat_weathered_stone.metallic = 0.04

	_statue_trim_mat = StandardMaterial3D.new()
	_statue_trim_mat.albedo_color = Color(0.92, 0.74, 0.24, 1.0)
	_statue_trim_mat.roughness = 0.26
	_statue_trim_mat.metallic = 0.80

	_mat_armor_normal = StandardMaterial3D.new()
	_mat_armor_normal.albedo_color = Color(0.11, 0.40, 0.76, 1.0)
	_mat_armor_normal.roughness = 0.65
	_mat_armor_normal.metallic = 0.05

	_mat_armor_flash = StandardMaterial3D.new()
	_mat_armor_flash.albedo_color = Color(0.11, 0.40, 0.76, 1.0)
	_mat_armor_flash.roughness = 0.65
	_mat_armor_flash.metallic = 0.05
	_mat_armor_flash.emission_enabled = true
	_mat_armor_flash.emission = Color(0.55, 0.90, 1.0, 1.0)
	_mat_armor_flash.emission_energy_multiplier = 2.2

	var accent_cols: Array[Color] = [
		Color(1.0, 0.76, 0.22, 1.0),
		Color(1.0, 0.42, 0.16, 1.0),
		Color(0.24, 0.92, 1.0, 1.0),
	]
	var rune_cols: Array[Color] = [
		Color(0.88, 0.66, 0.24, 1.0),
		Color(1.0, 0.48, 0.18, 1.0),
		Color(0.24, 0.92, 1.0, 1.0),
	]
	_mats_accent.clear()
	_mats_rune.clear()
	_mats_glow.clear()
	for i in range(3):
		var am := StandardMaterial3D.new()
		am.albedo_color = accent_cols[i]
		am.emission_enabled = true
		am.emission = accent_cols[i]
		am.emission_energy_multiplier = 1.8
		_mats_accent.append(am)

		var rm := StandardMaterial3D.new()
		rm.albedo_color = rune_cols[i]
		rm.emission_enabled = true
		rm.emission = rune_cols[i]
		rm.emission_energy_multiplier = 1.6
		_mats_rune.append(rm)

		var gm := StandardMaterial3D.new()
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = Color(rune_cols[i].r, rune_cols[i].g, rune_cols[i].b, 0.35)
		_mats_glow.append(gm)


func _init_instance_materials() -> void:
	_rune_meshes.clear()
	if _rune_ring != null:
		_rune_ring.material_override = _mats_rune[0]
		_rune_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rune_meshes.append(_rune_ring)

	if _base_glow != null:
		_base_glow.material_override = _mats_glow[0]
		_base_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_pedestal_carvings() -> void:
	if _pedestal_base == null:
		return
	# Corner stone pilasters & carved rune glyphs around the weathered stone pedestal
	for i in range(4):
		var angle := float(i) * PI * 0.5 + PI * 0.25
		var px := cos(angle) * 0.96
		var pz := sin(angle) * 0.96
		var pillar := _add_box(_pedestal_base, Vector3(0.26, 0.46, 0.26), Vector3(px, 0.27, pz), _mat_weathered_stone)
		pillar.rotation.y = -angle

	for i in range(8):
		var angle := float(i) * TAU / 8.0
		var rx := cos(angle) * 1.02
		var rz := sin(angle) * 1.02
		var glyph := _add_box(_pedestal_base, Vector3(0.14, 0.06, 0.04), Vector3(rx, 0.28, rz), _mats_rune[0])
		glyph.rotation.y = -angle + PI * 0.5
		_rune_meshes.append(glyph)


func _build_statue() -> void:
	if _statue_pivot == null:
		return
	for child in _statue_pivot.get_children():
		child.queue_free()
	_armor_meshes.clear()

	# Statue faces +Z (toward the approaching player)
	var statue := Node3D.new()
	statue.name = "GiantStatue"
	statue.rotation.y = PI
	_statue_pivot.add_child(statue)

	# Legs: blue cargo pants + gold/tan knee-pads & combat boots
	for side_x in [-0.20, 0.20]:
		_add_box(statue, Vector3(0.24, 0.24, 0.26), Vector3(side_x, 0.46, 0.0), _mat_pants_blue)
		_add_box(statue, Vector3(0.25, 0.20, 0.27), Vector3(side_x, 0.25, 0.0), _mat_gold_armor)
		_add_box(statue, Vector3(0.26, 0.05, 0.28), Vector3(side_x, 0.34, 0.01), _mat_leather_dark)
		_add_box(statue, Vector3(0.18, 0.14, 0.07), Vector3(side_x, 0.34, -0.14), _mat_gold_armor)
		_add_box(statue, Vector3(0.26, 0.16, 0.34), Vector3(side_x, 0.09, -0.03), _mat_gold_armor)
		_add_box(statue, Vector3(0.27, 0.04, 0.35), Vector3(side_x, 0.02, -0.03), _mat_leather_dark)
	# Right thigh holster
	_add_box(statue, Vector3(0.08, 0.18, 0.12), Vector3(0.33, 0.48, 0.0), _mat_leather_dark)
	_add_box(statue, Vector3(0.085, 0.06, 0.125), Vector3(0.33, 0.41, 0.0), _mat_gold_armor)

	# Torso & belt
	var torso := Node3D.new()
	torso.position = Vector3(0.0, 0.58, 0.0)
	statue.add_child(torso)

	_add_box(torso, Vector3(0.68, 0.11, 0.44), Vector3(0.0, 0.06, 0.0), _mat_leather_dark)
	_add_box(torso, Vector3(0.12, 0.10, 0.04), Vector3(0.0, 0.06, -0.225), _mat_silver)
	_add_box(torso, Vector3(0.14, 0.12, 0.08), Vector3(-0.22, 0.06, -0.22), _mat_leather_dark)
	_add_box(torso, Vector3(0.14, 0.12, 0.08), Vector3(0.22, 0.06, -0.22), _mat_leather_dark)

	# Blue sleeveless vest + tanned V-neck & muscular neck
	_armor_meshes.append(_add_box(torso, Vector3(0.70, 0.52, 0.44), Vector3(0.0, 0.36, 0.0), _mat_armor_normal))
	_add_box(torso, Vector3(0.26, 0.16, 0.06), Vector3(0.0, 0.54, -0.205), _mat_skin)
	_add_box(torso, Vector3(0.30, 0.14, 0.26), Vector3(0.0, 0.65, 0.0), _mat_skin)
	_add_box(torso, Vector3(0.05, 0.22, 0.34), Vector3(-0.355, 0.50, 0.0), _mat_frayed_trim)
	_add_box(torso, Vector3(0.05, 0.22, 0.34), Vector3(0.355, 0.50, 0.0), _mat_frayed_trim)

	# Left shoulder harness strap + silver buckle
	_add_box(torso, Vector3(0.11, 0.30, 0.47), Vector3(-0.21, 0.48, 0.0), _mat_leather_dark)
	_add_box(torso, Vector3(0.09, 0.06, 0.485), Vector3(-0.21, 0.48, 0.0), _mat_silver)

	# Diagonal gold/brass bullet bandolier across chest (-Z) & back (+Z)
	for side_z in [-0.23, 0.23]:
		var strap := _add_box(torso, Vector3(0.11, 0.76, 0.03), Vector3(0.0, 0.37, side_z), _mat_leather_dark)
		strap.rotation.z = -0.74
		for i in range(8):
			var t := float(i) / 7.0 - 0.5
			var bx := t * 0.48
			var by := 0.37 + t * 0.42
			var bullet := _add_cylinder(torso, 0.022, 0.11, Vector3(bx, by, side_z + (-0.015 if side_z < 0.0 else 0.015)), _statue_trim_mat)
			bullet.rotation.z = -0.74 + PI * 0.5
	var cap := _add_box(torso, Vector3(0.13, 0.06, 0.48), Vector3(0.24, 0.61, 0.0), _mat_leather_dark)
	cap.rotation.z = -0.25

	# Head: tanned skin, dark beard & hair, blue beret (no visor/helmet)
	var head := _add_box(torso, Vector3(0.32, 0.32, 0.32), Vector3(0.0, 0.86, 0.0), _mat_skin)
	_add_box(head, Vector3(0.34, 0.14, 0.24), Vector3(0.0, 0.05, 0.05), _mat_hair_beard)
	_add_box(head, Vector3(0.33, 0.12, 0.21), Vector3(0.0, -0.10, -0.065), _mat_hair_beard)
	_add_box(head, Vector3(0.22, 0.06, 0.05), Vector3(0.0, -0.04, -0.165), _mat_hair_beard)
	_add_box(head, Vector3(0.26, 0.04, 0.04), Vector3(0.0, 0.06, -0.155), _mat_hair_beard)

	var beret := Node3D.new()
	beret.position = Vector3(0.03, 0.19, 0.0)
	beret.rotation = Vector3(0.06, 0.0, -0.18)
	head.add_child(beret)
	var beret_mi := MeshInstance3D.new()
	beret_mi.mesh = _beret_mesh
	beret_mi.material_override = _mat_beret
	beret_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beret.add_child(beret_mi)
	_add_cylinder(beret, 0.185, 0.03, Vector3(0.0, -0.055, 0.0), _mat_leather_dark)
	_add_box(beret, Vector3(0.06, 0.06, 0.04), Vector3(-0.08, 0.0, -0.195), _mat_silver)

	# Muscular bare tanned arms with beige wrist wraps & dark fingerless gloves
	for side_sign in [-1.0, 1.0]:
		var sx: float = side_sign * 0.44
		var inward: float = -side_sign
		_add_box(torso, Vector3(0.22, 0.22, 0.22), Vector3(sx + inward * 0.02, 0.46, -0.04), _mat_skin)
		_add_box(torso, Vector3(0.19, 0.18, 0.22), Vector3(sx + inward * 0.06, 0.37, -0.21), _mat_skin)
		_add_box(torso, Vector3(0.20, 0.19, 0.12), Vector3(sx + inward * 0.08, 0.36, -0.32), _mat_wrist_wrap)
		_add_box(torso, Vector3(0.19, 0.17, 0.10), Vector3(sx + inward * 0.09, 0.36, -0.40), _mat_leather_dark)
		_add_box(torso, Vector3(0.14, 0.10, 0.05), Vector3(sx + inward * 0.09, 0.35, -0.45), _mat_skin)

	# Archetype weapons on statue
	var weapon_pivot := Node3D.new()
	weapon_pivot.position = Vector3(0.0, 0.34, -0.36)
	torso.add_child(weapon_pivot)

	_minigun_node = Node3D.new()
	weapon_pivot.add_child(_minigun_node)
	_add_box(_minigun_node, Vector3(0.28, 0.26, 0.42), Vector3(0.0, 0.0, -0.05), _mat_gunmetal)
	for off in [Vector3(-0.06, 0.06, 0.0), Vector3(0.06, 0.06, 0.0), Vector3(-0.06, -0.06, 0.0), Vector3(0.06, -0.06, 0.0)]:
		var b := _add_cylinder(_minigun_node, 0.032, 0.56, Vector3(off.x, off.y, -0.52), _mat_gunmetal)
		b.rotation.x = PI * 0.5
	var clamp_ring := _add_cylinder(_minigun_node, 0.11, 0.06, Vector3(0.0, 0.0, -0.68), _statue_trim_mat)
	clamp_ring.rotation.x = PI * 0.5

	_grenadier_node = Node3D.new()
	weapon_pivot.add_child(_grenadier_node)
	_add_box(_grenadier_node, Vector3(0.32, 0.30, 0.46), Vector3(0.0, 0.02, -0.08), _mat_gunmetal)
	var g_drum := _add_cylinder(_grenadier_node, 0.19, 0.22, Vector3(0.0, -0.04, -0.10), _mats_accent[Archetype.GRENADIER])
	g_drum.rotation.x = PI * 0.5
	var g_barrel := _add_cylinder(_grenadier_node, 0.11, 0.46, Vector3(0.0, 0.05, -0.46), _mat_leather_dark)
	g_barrel.rotation.x = PI * 0.5
	var g_muzzle := _add_cylinder(_grenadier_node, 0.135, 0.10, Vector3(0.0, 0.05, -0.68), _mats_accent[Archetype.GRENADIER])
	g_muzzle.rotation.x = PI * 0.5

	_laser_node = Node3D.new()
	weapon_pivot.add_child(_laser_node)
	_armor_meshes.append(_add_box(_laser_node, Vector3(0.26, 0.26, 0.50), Vector3(0.0, 0.0, -0.10), _mat_armor_normal))
	_add_box(_laser_node, Vector3(0.30, 0.08, 0.56), Vector3(0.0, 0.0, -0.34), _mats_accent[Archetype.LASER])
	var l_barrel := _add_cylinder(_laser_node, 0.075, 0.48, Vector3(0.0, 0.0, -0.48), _mat_gunmetal)
	l_barrel.rotation.x = PI * 0.5
	var l_emitter := _add_cylinder(_laser_node, 0.095, 0.08, Vector3(0.0, 0.0, -0.72), _mats_accent[Archetype.LASER])
	l_emitter.rotation.x = PI * 0.5


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_box
	mi.scale = size
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_cylinder
	mi.scale = Vector3(radius * 2.0, height, radius * 2.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	return mi


func setup(charge_needed: int, highway_speed: float, giant_type: Archetype = Archetype.MINIGUN) -> void:
	archetype = giant_type
	required_charge = maxi(5, charge_needed)
	current_charge = 0
	is_recruited = false
	scroll_speed_ref = highway_speed
	_refresh_visuals()


func get_archetype_name() -> String:
	match archetype:
		Archetype.MINIGUN:
			return "MINIGUN"
		Archetype.GRENADIER:
			return "GRENADIER"
		Archetype.LASER:
			return "LASER"
	return "GIGANT"


func add_charge(amount: int = 1) -> bool:
	if is_recruited:
		return false

	current_charge = mini(required_charge, current_charge + amount)
	_flash_timer = 0.06
	for mi in _armor_meshes:
		if is_instance_valid(mi):
			mi.material_override = _mat_armor_flash

	if current_charge >= required_charge:
		_complete_recruitment()
		return true

	_refresh_visuals()
	return false


func try_recruit_with_gold(available_gold: int) -> int:
	if is_recruited:
		return 0
	if available_gold >= gold_activation_cost:
		current_charge = required_charge
		_complete_recruitment()
		return gold_activation_cost
	return 0


func _complete_recruitment() -> void:
	if is_recruited:
		return
	is_recruited = true
	recruited.emit(self, int(archetype))
	queue_free()


func _process(delta: float) -> void:
	if is_recruited:
		return

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_apply_tint()

	_pulse_phase += delta * 3.2
	if _statue_pivot != null:
		_statue_pivot.rotation.y = sin(_pulse_phase * 0.5) * 0.14

	position.z += scroll_speed_ref * delta
	if position.z > 14.0:
		queue_free()


func _apply_tint() -> void:
	var arch_idx := clampi(int(archetype), 0, 2)

	if _flash_timer <= 0.0:
		for mi in _armor_meshes:
			if is_instance_valid(mi):
				mi.material_override = _mat_armor_normal

	var rune_mat := _mats_rune[arch_idx]
	for rmi in _rune_meshes:
		if is_instance_valid(rmi):
			rmi.material_override = rune_mat

	if _base_glow != null:
		_base_glow.material_override = _mats_glow[arch_idx]


func _refresh_visuals() -> void:
	if _minigun_node != null:
		_minigun_node.visible = (archetype == Archetype.MINIGUN)
	if _grenadier_node != null:
		_grenadier_node.visible = (archetype == Archetype.GRENADIER)
	if _laser_node != null:
		_laser_node.visible = (archetype == Archetype.LASER)

	_apply_tint()

	if _status_label != null:
		_status_label.text = "+%s\n%d / %d" % [get_archetype_name(), current_charge, required_charge]
		_status_label.modulate = Color(0.45, 0.9, 1.0, 1.0)
