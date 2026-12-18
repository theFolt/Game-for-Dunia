class_name PerkToken
extends Node3D
## Collectible 3D upgrade token spawned in a 3-lane row (one per lane) early/mid-level.
## Collecting one applies the perk and consumes the entire row.

const DESPAWN_Z: float = 12.0

var perk_id: int = 0
var row_id: int = 0
var collect_radius: float = 1.15
var collected: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _disc: MeshInstance3D
var _ring: MeshInstance3D
var _label: Label3D
var _spin_phase: float = 0.0

static var _cache_ready: bool = false
static var _mesh_disc: CylinderMesh
static var _mesh_ring: TorusMesh
static var _mats: Array[StandardMaterial3D] = []
static var _mat_ring: StandardMaterial3D

const SHORT_NAMES: Array[String] = [
	"+35% DMG",
	"+25% SZYBKOŚĆ",
	"RYKOSZET +1",
	"MAGNES ZŁOTA",
	"+4 ŻOŁNIERZY",
	"+2 TARCZE",
]


func _ready() -> void:
	_ensure_cache()
	_build_visuals()


static func _ensure_cache() -> void:
	if _cache_ready:
		return
	_cache_ready = true

	_mesh_disc = CylinderMesh.new()
	_mesh_disc.top_radius = 0.62
	_mesh_disc.bottom_radius = 0.62
	_mesh_disc.height = 0.16
	_mesh_disc.radial_segments = 16
	_mesh_disc.rings = 1

	_mesh_ring = TorusMesh.new()
	_mesh_ring.inner_radius = 0.64
	_mesh_ring.outer_radius = 0.78
	_mesh_ring.rings = 14
	_mesh_ring.ring_segments = 8

	var colors: Array[Color] = [
		Color(1.0, 0.38, 0.22, 1.0), # DMG (orange-red)
		Color(0.25, 0.88, 1.0, 1.0), # Fire rate (cyan)
		Color(0.55, 0.45, 1.0, 1.0), # Ricochet (violet)
		Color(1.0, 0.84, 0.18, 1.0), # Gold magnet (gold)
		Color(0.28, 0.96, 0.52, 1.0), # +4 Soldiers (green)
		Color(0.32, 0.78, 1.0, 1.0), # +2 Shields (sky blue)
	]
	for col in colors:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.15
		m.roughness = 0.25
		_mats.append(m)

	_mat_ring = StandardMaterial3D.new()
	_mat_ring.albedo_color = Color(1.0, 0.96, 0.75, 1.0)
	_mat_ring.emission_enabled = true
	_mat_ring.emission = Color(1.0, 0.90, 0.45, 1.0)
	_mat_ring.emission_energy_multiplier = 1.4


func _build_visuals() -> void:
	_disc = MeshInstance3D.new()
	_disc.mesh = _mesh_disc
	_disc.position = Vector3(0.0, 0.95, 0.0)
	_disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_disc)

	_ring = MeshInstance3D.new()
	_ring.mesh = _mesh_ring
	_ring.position = Vector3(0.0, 0.95, 0.0)
	_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_ring.material_override = _mat_ring
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 2.05, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 64
	_label.outline_size = 14
	_label.modulate = Color(1.0, 0.96, 0.72, 1.0)
	add_child(_label)


func setup(p_id: int, r_id: int, highway_speed: float) -> void:
	_ensure_cache()
	perk_id = clampi(p_id, 0, SHORT_NAMES.size() - 1)
	row_id = r_id
	scroll_speed_ref = highway_speed
	collected = false
	_spin_phase = randf() * TAU
	if _disc != null:
		_disc.material_override = _mats[perk_id]
	if _label != null:
		_label.text = SHORT_NAMES[perk_id]


func _process(delta: float) -> void:
	position.z += scroll_speed_ref * delta
	_spin_phase += delta * 2.8
	if _disc != null:
		_disc.rotation.y = _spin_phase
		_disc.position.y = 0.95 + sin(_spin_phase * 1.4) * 0.10
	if _ring != null:
		_ring.rotation.y = _spin_phase
		_ring.position.y = _disc.position.y if _disc != null else 0.95
	if position.z >= DESPAWN_Z:
		queue_free()
