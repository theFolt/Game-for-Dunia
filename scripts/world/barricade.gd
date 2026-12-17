class_name Barricade
extends Node3D
## Destructible Center-lane hazard barricade.
##
## Players can shoot through it for bonus gold or dodge around it. Colliding
## with an intact barricade destroys it and costs 2 squad soldiers.

signal destroyed(barricade: Barricade, by_bullets: bool)

@export var max_hp: float = 8.0
@export var hit_radius: float = 1.15
@export var gold_reward: int = 4

var hp: float = 8.0
var is_intact: bool = true
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _flash_timer: float = 0.0
var _debris_timer: float = 0.0

@onready var _sprite: Sprite3D = $Sprite
@onready var _hp_label: Label3D = $HpLabel

static var _tex_hazard: Texture2D
static var _tex_jersey: Texture2D
static var _tex_debris: Texture2D


func _ready() -> void:
	_ensure_textures()
	if _sprite != null:
		_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_refresh_visuals()


static func _ensure_textures() -> void:
	if _tex_hazard != null:
		return
	_tex_hazard = load("res://assets/sprites/props/barrier_hazard.png") as Texture2D
	_tex_jersey = load("res://assets/sprites/props/barrier_jersey.png") as Texture2D
	_tex_debris = load("res://assets/sprites/props/road_debris.png") as Texture2D


func setup(target_hp: float, highway_speed: float, use_jersey: bool = false) -> void:
	_ensure_textures()
	max_hp = maxf(3.0, target_hp)
	hp = max_hp
	scroll_speed_ref = highway_speed
	is_intact = true
	if _sprite != null:
		_sprite.texture = _tex_jersey if use_jersey else _tex_hazard
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_refresh_visuals()


func apply_damage(amount: float) -> bool:
	if not is_intact:
		return false

	hp -= amount
	_flash_timer = 0.06
	if _sprite != null:
		_sprite.modulate = Color(2.0, 0.8, 0.7, 1.0)

	if hp <= 0.0:
		break_barricade(true)
		return true

	_refresh_visuals()
	return false


func break_barricade(by_bullets: bool) -> void:
	if not is_intact:
		return
	is_intact = false
	_debris_timer = 0.55
	if _sprite != null:
		_sprite.texture = _tex_debris
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _hp_label != null:
		_hp_label.visible = false
	destroyed.emit(self, by_bullets)


func _process(delta: float) -> void:
	position.z += scroll_speed_ref * delta

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _sprite != null and is_intact:
			_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if not is_intact:
		_debris_timer -= delta
		if _sprite != null:
			_sprite.modulate = Color(1.0, 1.0, 1.0, clampf(_debris_timer / 0.55, 0.0, 1.0))
		if _debris_timer <= 0.0:
			queue_free()
			return

	if position.z > 12.0:
		queue_free()


func _refresh_visuals() -> void:
	if _hp_label != null and is_intact:
		_hp_label.visible = true
		_hp_label.text = "%d HP" % ceili(hp)
