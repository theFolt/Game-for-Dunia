class_name GiantPedestal
extends Node3D
## Left-lane tactical Giant Commando pedestal supporting 3 archetypes:
## - MINIGUN: rapid crossfire bursts across Center & Right lanes
## - GRENADIER: heavy explosive shells dealing AoE splash damage
## - LASER: high-damage piercing energy beams slicing through hordes

signal activated(pedestal: GiantPedestal)
signal crossfire_shot(origin: Vector3, direction: Vector3, damage: float, pierce_count: int, explosive: bool)

enum State {
	APPROACHING,
	ACTIVE,
	DEPARTING,
}

enum Archetype {
	MINIGUN = 0,
	GRENADIER = 1,
	LASER = 2,
}

@export var required_charge: int = 10
@export var gold_activation_cost: int = 8
@export var active_duration: float = 8.5
@export var hit_radius: float = 1.15

var archetype: Archetype = Archetype.MINIGUN
var state: State = State.APPROACHING
var current_charge: int = 0
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _fire_interval: float = 0.11
var _crossfire_damage: float = 1.6
var _active_timer: float = 0.0
var _fire_timer: float = 0.0
var _flash_timer: float = 0.0
var _muzzle_toggle: bool = false

@onready var _sprite: Sprite3D = $Sprite
@onready var _status_label: Label3D = $StatusLabel

static var _tex_idle: Texture2D
static var _tex_aim: Texture2D
static var _tex_shoot: Texture2D


func _ready() -> void:
	_ensure_textures()
	_refresh_visuals()


static func _ensure_textures() -> void:
	if _tex_idle != null:
		return
	_tex_idle = load("res://assets/sprites/giant_commando/front_pedestal.png") as Texture2D
	_tex_aim = load("res://assets/sprites/giant_commando/front_aim_right.png") as Texture2D
	_tex_shoot = load("res://assets/sprites/giant_commando/front_shoot_right.png") as Texture2D


func setup(charge_needed: int, highway_speed: float, giant_type: Archetype = Archetype.MINIGUN) -> void:
	_ensure_textures()
	archetype = giant_type
	required_charge = maxi(4, charge_needed)
	current_charge = 0
	state = State.APPROACHING
	scroll_speed_ref = highway_speed
	_active_timer = 0.0
	_fire_timer = 0.0

	match archetype:
		Archetype.MINIGUN:
			_fire_interval = 0.11
			_crossfire_damage = 1.6
		Archetype.GRENADIER:
			_fire_interval = 0.42
			_crossfire_damage = 4.2
		Archetype.LASER:
			_fire_interval = 0.22
			_crossfire_damage = 2.8

	_refresh_visuals()


func get_archetype_name() -> String:
	match archetype:
		Archetype.MINIGUN:
			return "MINIGUN"
		Archetype.GRENADIER:
			return "GRENADIER"
		Archetype.LASER:
			return "LASER"
	return "GIGANT"


func get_active_time_remaining() -> float:
	return maxf(0.0, _active_timer) if state == State.ACTIVE else 0.0


func add_charge(amount: int = 1) -> bool:
	if state != State.APPROACHING:
		return false

	current_charge = mini(required_charge, current_charge + amount)
	_flash_timer = 0.06
	if _sprite != null:
		_sprite.modulate = Color(1.4, 1.8, 2.2, 1.0)

	if current_charge >= required_charge:
		_activate_giant()
		return true

	_refresh_visuals()
	return false


func try_activate_with_gold(available_gold: int) -> int:
	if state != State.APPROACHING:
		return 0
	if available_gold >= gold_activation_cost:
		current_charge = required_charge
		_activate_giant()
		return gold_activation_cost
	return 0


func _activate_giant() -> void:
	state = State.ACTIVE
	_active_timer = active_duration
	_fire_timer = 0.05
	_refresh_visuals()
	activated.emit(self)


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _sprite != null:
			_apply_tint()

	match state:
		State.APPROACHING:
			position.z += scroll_speed_ref * 0.65 * delta
			if position.z > 14.0:
				queue_free()

		State.ACTIVE:
			position.z = lerpf(position.z, -2.2, 1.0 - exp(-6.0 * delta))
			_active_timer -= delta
			_fire_timer -= delta

			if _fire_timer <= 0.0:
				_fire_timer = _fire_interval
				_muzzle_toggle = not _muzzle_toggle
				if _sprite != null:
					_sprite.texture = _tex_shoot if _muzzle_toggle else _tex_aim

				var muzzle_origin := Vector3(position.x + 1.15, 1.25, position.z - 0.1)
				var dir := Vector3(0.84, 0.0, randf_range(-0.62, -0.34)).normalized()
				var pierce := 4 if archetype == Archetype.LASER else 0
				var explosive := (archetype == Archetype.GRENADIER)
				crossfire_shot.emit(muzzle_origin, dir, _crossfire_damage, pierce, explosive)

			_refresh_visuals()
			if _active_timer <= 0.0:
				state = State.DEPARTING
				_refresh_visuals()

		State.DEPARTING:
			position.z += scroll_speed_ref * delta
			if position.z > 16.0:
				queue_free()


func _apply_tint() -> void:
	if _sprite == null:
		return
	var base := Color(1.0, 1.0, 1.0, 1.0)
	match archetype:
		Archetype.GRENADIER:
			base = Color(1.12, 0.88, 0.72, 1.0)
		Archetype.LASER:
			base = Color(0.76, 1.05, 1.2, 1.0)
	if state == State.APPROACHING:
		_sprite.modulate = base * Color(0.84, 0.88, 0.96, 1.0)
	elif state == State.DEPARTING:
		_sprite.modulate = Color(0.7, 0.7, 0.75, 0.75)
	else:
		_sprite.modulate = base


func _refresh_visuals() -> void:
	if _sprite != null:
		match state:
			State.APPROACHING, State.DEPARTING:
				_sprite.texture = _tex_idle
			State.ACTIVE:
				_sprite.texture = _tex_shoot if _muzzle_toggle else _tex_aim
		_apply_tint()

	if _status_label != null:
		match state:
			State.APPROACHING:
				_status_label.text = "%s\n%d / %d" % [get_archetype_name(), current_charge, required_charge]
				_status_label.modulate = Color(0.45, 0.88, 1.0, 1.0)
			State.ACTIVE:
				_status_label.text = "%s %.1fs" % [get_archetype_name(), maxf(0.0, _active_timer)]
				_status_label.modulate = Color(1.0, 0.85, 0.25, 1.0)
			State.DEPARTING:
				_status_label.text = ""
