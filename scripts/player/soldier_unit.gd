class_name SoldierUnit
extends Node3D
## Individual soldier unit inside the player's squad (greybox prototype).
##
## Smoothly interpolates toward its assigned local formation slot and plays
## a subtle procedural running bob animation.

@export var slot_follow_speed: float = 12.0
@export var bob_amplitude: float = 0.06
@export var bob_frequency: float = 13.0

var target_local_position: Vector3 = Vector3.ZERO
var _bob_phase: float = 0.0
var _visual_root: Node3D


func _ready() -> void:
	_bob_phase = randf() * TAU
	_visual_root = get_node_or_null("Visual") as Node3D


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-slot_follow_speed * delta)
	position = position.lerp(target_local_position, weight)

	if _visual_root != null:
		_bob_phase += delta * bob_frequency
		_visual_root.position.y = absf(sin(_bob_phase)) * bob_amplitude


func snap_to_target() -> void:
	position = target_local_position
