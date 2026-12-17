class_name GoldPickup
extends Node3D
## Collectible gold ore nugget on the Center and Left lanes.

@export var gold_amount: int = 2
@export var collect_radius: float = 1.45
@export var magnet_radius: float = 2.6

var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED
var collected: bool = false
var _bob_phase: float = 0.0

@onready var _sprite: Sprite3D = $Sprite


func _ready() -> void:
	_bob_phase = randf() * TAU
	if _sprite != null:
		_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := get_node_or_null("Glow") as GeometryInstance3D
	if glow != null:
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func setup(amount: int, highway_speed: float) -> void:
	gold_amount = maxi(1, amount)
	scroll_speed_ref = highway_speed
	collected = false


func _process(delta: float) -> void:
	if collected:
		return

	position.z += scroll_speed_ref * delta
	_bob_phase += delta * 5.0
	if _sprite != null:
		_sprite.position.y = 0.15 + sin(_bob_phase) * 0.12

	if position.z > 12.0:
		queue_free()
