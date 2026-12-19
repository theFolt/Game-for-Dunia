class_name Bullet
extends Node3D
## Pooled projectile supporting straight squad fire, Triple-Shot spread,
## Piercing bullets, Laser Giant beams, and Grenadier Giant explosive shells.

@export var speed: float = 48.0
@export var max_distance_z: float = -95.0
@export var hit_radius: float = 0.45

var damage: float = 1.0
var is_active: bool = false
var is_crossfire: bool = false
var is_explosive: bool = false
var bypass_shield: bool = false
var splash_radius: float = 3.6
var splash_damage: float = 0.0
var chain_count: int = 0
var chain_damage: float = 0.0
var pierce_remaining: int = 0
var hit_targets: Array[int] = []
var velocity: Vector3 = Vector3(0.0, 0.0, -48.0)

var _pool: ObjectPool
@onready var _tracer: MeshInstance3D = $Tracer

static var _mat_normal: StandardMaterial3D
static var _mat_pierce: StandardMaterial3D
static var _mat_explosive: StandardMaterial3D
static var _mat_golden: StandardMaterial3D
static var _mat_electric: StandardMaterial3D


func _ready() -> void:
	_ensure_materials()


static func _ensure_materials() -> void:
	if _mat_normal != null:
		return
	_mat_normal = _make_mat(Color(1.0, 0.88, 0.28, 1.0))
	_mat_pierce = _make_mat(Color(0.28, 0.92, 1.0, 1.0))
	_mat_explosive = _make_mat(Color(1.0, 0.42, 0.16, 1.0))
	_mat_golden = _make_mat(Color(1.0, 0.98, 0.45, 1.0))
	_mat_electric = _make_mat(Color(0.52, 0.78, 1.0, 1.0))


static func _make_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


func activate(
	pool: ObjectPool,
	spawn_pos: Vector3,
	bullet_damage: float = 1.0,
	direction: Vector3 = Vector3.FORWARD,
	crossfire: bool = false,
	pierce_count: int = 0,
	explosive: bool = false,
	max_range_z: float = -22.0,
	golden: bool = false,
	bypasses_shield: bool = false,
	aoe_radius: float = 3.6,
	aoe_damage: float = -1.0,
	chains: int = 0,
	chain_dmg: float = 0.0
) -> void:
	_ensure_materials()
	_pool = pool
	position = spawn_pos
	damage = bullet_damage
	is_crossfire = crossfire
	is_explosive = explosive
	bypass_shield = bypasses_shield
	splash_radius = aoe_radius
	splash_damage = (bullet_damage * 0.85) if aoe_damage < 0.0 else aoe_damage
	chain_count = chains
	chain_damage = chain_dmg
	pierce_remaining = pierce_count
	max_distance_z = max_range_z
	hit_targets.clear()

	var dir := direction.normalized()
	var spd := speed * (1.25 if pierce_count > 0 else (0.85 if explosive else (1.15 if crossfire else 1.0)))
	velocity = dir * spd
	rotation.y = atan2(-dir.x, -dir.z)

	if explosive:
		scale = Vector3(2.2, 2.2, 1.4)
		if _tracer != null:
			_tracer.material_override = _mat_explosive
	elif chains > 0:
		scale = Vector3(1.2, 1.2, 1.8)
		if _tracer != null:
			_tracer.material_override = _mat_electric
	elif pierce_count > 0:
		scale = Vector3(1.25, 1.25, 2.2)
		if _tracer != null:
			_tracer.material_override = _mat_pierce
	elif golden:
		scale = Vector3(1.35, 1.35, 1.65)
		if _tracer != null:
			_tracer.material_override = _mat_golden
	elif crossfire:
		scale = Vector3(1.5, 1.5, 1.4)
		if _tracer != null:
			_tracer.material_override = _mat_normal
	else:
		scale = Vector3.ONE
		if _tracer != null:
			_tracer.material_override = _mat_normal

	is_active = true


func deactivate() -> void:
	if not is_active:
		return
	is_active = false
	if not hit_targets.is_empty():
		hit_targets.clear()
	if _pool != null:
		_pool.release(self)


func _process(delta: float) -> void:
	if not is_active:
		return

	position += velocity * delta
	if position.z <= max_distance_z or absf(position.x) > HighwayConfig.TOTAL_ROAD_WIDTH:
		deactivate()
