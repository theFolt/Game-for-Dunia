class_name ExplosiveBarrel
extends Node3D
## Shootable red explosive barrel on highway lanes.
## Detonates in an AoE blast when destroyed, clearing nearby zombies across lanes!

const DESPAWN_Z: float = 12.0

var max_hp: float = 10.0
var hp: float = 10.0
var hit_radius: float = 0.85
var blast_radius: float = 6.2
var blast_damage: float = 28.0
var is_alive: bool = true
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _barrel_mesh: MeshInstance3D
var _band_mesh: MeshInstance3D
var _hp_bar_bg: MeshInstance3D
var _hp_bar_fill: MeshInstance3D
var _flash_timer: float = 0.0

static var _cache_ready: bool = false
static var _mesh_cyl: CylinderMesh
static var _mesh_band: CylinderMesh
static var _mesh_bar_bg: QuadMesh
static var _mesh_bar_fill: QuadMesh
static var _mat_red: StandardMaterial3D
static var _mat_band: StandardMaterial3D
static var _mat_flash: StandardMaterial3D
static var _mat_bar_bg: StandardMaterial3D
static var _mat_bar_fill: StandardMaterial3D


func _ready() -> void:
	_ensure_cache()
	_build_visuals()


static func _ensure_cache() -> void:
	if _cache_ready:
		return
	_cache_ready = true

	_mesh_cyl = CylinderMesh.new()
	_mesh_cyl.top_radius = 0.42
	_mesh_cyl.bottom_radius = 0.42
	_mesh_cyl.height = 1.18
	_mesh_cyl.radial_segments = 10
	_mesh_cyl.rings = 1

	_mesh_band = CylinderMesh.new()
	_mesh_band.top_radius = 0.44
	_mesh_band.bottom_radius = 0.44
	_mesh_band.height = 0.18
	_mesh_band.radial_segments = 10
	_mesh_band.rings = 1

	_mesh_bar_bg = QuadMesh.new()
	_mesh_bar_bg.size = Vector2(1.15, 0.14)
	_mesh_bar_fill = QuadMesh.new()
	_mesh_bar_fill.size = Vector2(1.08, 0.09)

	_mat_red = StandardMaterial3D.new()
	_mat_red.albedo_color = Color(0.88, 0.16, 0.14, 1.0)
	_mat_red.roughness = 0.45

	_mat_band = StandardMaterial3D.new()
	_mat_band.albedo_color = Color(1.0, 0.80, 0.15, 1.0)
	_mat_band.emission_enabled = true
	_mat_band.emission = Color(1.0, 0.65, 0.10, 1.0)
	_mat_band.emission_energy_multiplier = 0.8

	_mat_flash = StandardMaterial3D.new()
	_mat_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_flash.albedo_color = Color(1.0, 0.92, 0.75, 1.0)

	_mat_bar_bg = StandardMaterial3D.new()
	_mat_bar_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_bar_bg.albedo_color = Color(0.08, 0.08, 0.10, 0.85)
	_mat_bar_bg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

	_mat_bar_fill = StandardMaterial3D.new()
	_mat_bar_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_bar_fill.albedo_color = Color(1.0, 0.35, 0.20, 1.0)
	_mat_bar_fill.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED


func _build_visuals() -> void:
	_barrel_mesh = MeshInstance3D.new()
	_barrel_mesh.mesh = _mesh_cyl
	_barrel_mesh.position = Vector3(0.0, 0.59, 0.0)
	_barrel_mesh.material_override = _mat_red
	_barrel_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_barrel_mesh)

	_band_mesh = MeshInstance3D.new()
	_band_mesh.mesh = _mesh_band
	_band_mesh.position = Vector3(0.0, 0.62, 0.0)
	_band_mesh.material_override = _mat_band
	_band_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_band_mesh)

	_hp_bar_bg = MeshInstance3D.new()
	_hp_bar_bg.mesh = _mesh_bar_bg
	_hp_bar_bg.position = Vector3(0.0, 1.52, 0.0)
	_hp_bar_bg.material_override = _mat_bar_bg
	_hp_bar_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hp_bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	_hp_bar_fill.mesh = _mesh_bar_fill
	_hp_bar_fill.position = Vector3(0.0, 1.52, 0.01)
	_hp_bar_fill.material_override = _mat_bar_fill
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hp_bar_fill)


func setup(difficulty_scale: float, highway_speed: float) -> void:
	_ensure_cache()
	scroll_speed_ref = highway_speed
	max_hp = roundf(9.0 * maxf(1.0, difficulty_scale * 0.85))
	hp = max_hp
	blast_damage = 28.0 * maxf(1.0, difficulty_scale)
	is_alive = true
	_update_hp_bar()


func apply_damage(amount: float) -> bool:
	if not is_alive:
		return false
	hp -= amount
	_flash_timer = 0.06
	if _barrel_mesh != null:
		_barrel_mesh.material_override = _mat_flash
	if hp <= 0.0:
		is_alive = false
		return true
	_update_hp_bar()
	return false


func _update_hp_bar() -> void:
	if _hp_bar_fill == null:
		return
	var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_hp_bar_fill.scale.x = maxf(0.01, ratio)


func _process(delta: float) -> void:
	position.z += scroll_speed_ref * delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _barrel_mesh != null:
			_barrel_mesh.material_override = _mat_red
	if position.z >= DESPAWN_Z:
		queue_free()
