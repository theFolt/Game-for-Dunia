class_name Bullet
extends Node3D
## Pooled projectile fired forward (-Z) by the player's squad.

@export var speed: float = 48.0
@export var max_distance_z: float = -95.0
@export var hit_radius: float = 0.45

var damage: float = 1.0
var is_active: bool = false
var _pool: ObjectPool


func activate(pool: ObjectPool, spawn_pos: Vector3, bullet_damage: float = 1.0) -> void:
	_pool = pool
	position = spawn_pos
	damage = bullet_damage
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

	position.z -= speed * delta
	if position.z <= max_distance_z:
		deactivate()
