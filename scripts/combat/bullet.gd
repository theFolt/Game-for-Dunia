class_name Bullet
extends Node3D
## Pooled projectile supporting straight squad fire (-Z) and diagonal Giant Commando crossfire.

@export var speed: float = 48.0
@export var max_distance_z: float = -95.0
@export var hit_radius: float = 0.45

var damage: float = 1.0
var is_active: bool = false
var is_crossfire: bool = false
var velocity: Vector3 = Vector3(0.0, 0.0, -48.0)

var _pool: ObjectPool


func activate(pool: ObjectPool, spawn_pos: Vector3, bullet_damage: float = 1.0, direction: Vector3 = Vector3.FORWARD, crossfire: bool = false) -> void:
	_pool = pool
	position = spawn_pos
	damage = bullet_damage
	is_crossfire = crossfire
	var dir := direction.normalized()
	velocity = dir * (speed * (1.15 if crossfire else 1.0))
	rotation.y = atan2(-dir.x, -dir.z)
	scale = Vector3(1.5, 1.5, 1.4) if crossfire else Vector3.ONE
	is_active = true


func deactivate() -> void:
	if not is_active:
		return
	is_active = false
	if _pool != null:
		_pool.release(self)


func _process(delta: float) -> void:
	if not is_active:
		return

	position += velocity * delta
	if position.z <= max_distance_z or absf(position.x) > HighwayConfig.TOTAL_ROAD_WIDTH:
		deactivate()
