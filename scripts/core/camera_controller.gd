class_name CameraController
extends Camera3D
## 3-lane Portrait camera with subtle trauma-based screen shake for minigun fire and explosions.

@export var max_shake_offset: float = 0.32
@export var shake_decay: float = 4.2

var shake_enabled: bool = true
var _base_position: Vector3
var _trauma: float = 0.0


func _ready() -> void:
	_base_position = position


func add_shake(amount: float) -> void:
	if not shake_enabled:
		return
	_trauma = minf(1.0, _trauma + amount)


func _process(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - shake_decay * delta)
		var shake := _trauma * _trauma * max_shake_offset
		position = _base_position + Vector3(
			randf_range(-shake, shake),
			randf_range(-shake, shake),
			0.0
		)
	elif position != _base_position:
		position = _base_position
