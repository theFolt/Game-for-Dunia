class_name GiantSquadUnit
extends Node3D
## Recruited Big Soldier (Giant Commando) fighting directly inside the player's squad.
##
## Moves with the squad along X and shoots straight forward (-Z) in the exact
## same direction as normal soldiers, using back-facing minigun sprites.

signal expired(unit: GiantSquadUnit)

var archetype: int = 0 # Matches GiantPedestal.Archetype (0=MINIGUN, 1=GRENADIER, 2=LASER)
var target_local_position: Vector3 = Vector3.ZERO
var time_remaining: float = 14.0
var fire_timer: float = 0.05

var _bob_phase: float = 0.0
var _muzzle_toggle: bool = false
var _sprite: Sprite3D

static var _tex_back_idle: Texture2D
static var _tex_back_shoot: Texture2D


func _ready() -> void:
	_ensure_textures()
	_bob_phase = randf() * TAU

	_sprite = Sprite3D.new()
	_sprite.texture = _tex_back_shoot
	_sprite.offset = Vector2(0, 148)
	_sprite.pixel_size = 0.0084
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.shaded = false
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)
	_apply_tint()


static func _ensure_textures() -> void:
	if _tex_back_idle != null:
		return
	_tex_back_idle = load("res://assets/sprites/giant_commando/back_idle.png") as Texture2D
	_tex_back_shoot = load("res://assets/sprites/giant_commando/back_shoot_up.png") as Texture2D


func setup(giant_archetype: int, duration: float = 14.0) -> void:
	archetype = giant_archetype
	time_remaining = duration
	fire_timer = 0.05
	_apply_tint()


func get_fire_interval() -> float:
	match archetype:
		0: # MINIGUN
			return 0.13
		1: # GRENADIER
			return 0.45
		2: # LASER
			return 0.24
	return 0.15


func get_shot_damage() -> float:
	match archetype:
		0: # MINIGUN
			return 3.0
		1: # GRENADIER
			return 8.5
		2: # LASER
			return 6.0
	return 3.0


func get_archetype_name() -> String:
	match archetype:
		0:
			return "MINIGUN"
		1:
			return "GRENADIER"
		2:
			return "LASER"
	return "GIGANT"


func flash_muzzle() -> void:
	_muzzle_toggle = not _muzzle_toggle
	if _sprite != null:
		_sprite.texture = _tex_back_shoot if _muzzle_toggle else _tex_back_idle


func _apply_tint() -> void:
	if _sprite == null:
		return
	match archetype:
		1:
			_sprite.modulate = Color(1.15, 0.88, 0.72, 1.0)
		2:
			_sprite.modulate = Color(0.75, 1.08, 1.25, 1.0)
		_:
			_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-10.0 * delta)
	position = position.lerp(target_local_position, weight)

	_bob_phase += delta * 11.0
	if _sprite != null:
		_sprite.position.y = absf(sin(_bob_phase)) * 0.05

	time_remaining -= delta
	if time_remaining <= 0.0:
		expired.emit(self)
		queue_free()
