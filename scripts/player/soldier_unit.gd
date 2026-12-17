class_name SoldierUnit
extends Node3D
## Individual soldier unit inside the player's squad (2.5D AnimatedSprite3D).
##
## Smoothly interpolates toward its assigned local formation slot, plays the
## running sprite cycle with randomized phase, and exposes helpers for Stage 3
## shooting/hit/death animations.

@export var slot_follow_speed: float = 12.0
@export var bob_amplitude: float = 0.04
@export var bob_frequency: float = 13.0

var target_local_position: Vector3 = Vector3.ZERO
var _bob_phase: float = 0.0
var _visual_root: Node3D
var _sprite: AnimatedSprite3D


func _ready() -> void:
	_bob_phase = randf() * TAU
	_visual_root = get_node_or_null("Visual") as Node3D
	_sprite = get_node_or_null("Visual/Sprite") as AnimatedSprite3D

	if _sprite != null and _sprite.sprite_frames != null:
		_sprite.play(&"run")
		# Desynchronize running frames across squad members so the cluster feels alive.
		var frame_count := _sprite.sprite_frames.get_frame_count(&"run")
		if frame_count > 0:
			_sprite.frame = randi() % frame_count
			_sprite.frame_progress = randf()


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-slot_follow_speed * delta)
	position = position.lerp(target_local_position, weight)

	if _visual_root != null:
		_bob_phase += delta * bob_frequency
		_visual_root.position.y = absf(sin(_bob_phase)) * bob_amplitude


func snap_to_target() -> void:
	position = target_local_position


func set_animation_state(anim_name: StringName) -> void:
	if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(anim_name):
		if _sprite.animation != anim_name:
			_sprite.play(anim_name)
