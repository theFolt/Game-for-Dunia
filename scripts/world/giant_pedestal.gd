class_name GiantPedestal
extends Node3D
## Recruitable Big Soldier pedestal appearing on ANY random lane.
##
## Shoot it to charge (or spend run gold when running close). Once recruited,
## the pedestal disappears and a Big Soldier (GiantSquadUnit) joins the player's
## squad to shoot straight forward alongside normal soldiers!

signal recruited(pedestal: GiantPedestal, archetype: int)

enum Archetype {
	MINIGUN = 0,
	GRENADIER = 1,
	LASER = 2,
}

@export var required_charge: int = 12
@export var gold_activation_cost: int = 10
@export var hit_radius: float = 1.15

var archetype: Archetype = Archetype.MINIGUN
var current_charge: int = 0
var is_recruited: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _flash_timer: float = 0.0

@onready var _sprite: Sprite3D = $Sprite
@onready var _status_label: Label3D = $StatusLabel

static var _tex_idle: Texture2D


func _ready() -> void:
	_ensure_textures()
	_refresh_visuals()


static func _ensure_textures() -> void:
	if _tex_idle != null:
		return
	_tex_idle = load("res://assets/sprites/giant_commando/front_pedestal.png") as Texture2D


func setup(charge_needed: int, highway_speed: float, giant_type: Archetype = Archetype.MINIGUN) -> void:
	_ensure_textures()
	archetype = giant_type
	required_charge = maxi(5, charge_needed)
	current_charge = 0
	is_recruited = false
	scroll_speed_ref = highway_speed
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


func add_charge(amount: int = 1) -> bool:
	if is_recruited:
		return false

	current_charge = mini(required_charge, current_charge + amount)
	_flash_timer = 0.06
	if _sprite != null:
		_sprite.modulate = Color(1.5, 1.9, 2.2, 1.0)

	if current_charge >= required_charge:
		_complete_recruitment()
		return true

	_refresh_visuals()
	return false


func try_recruit_with_gold(available_gold: int) -> int:
	if is_recruited:
		return 0
	if available_gold >= gold_activation_cost:
		current_charge = required_charge
		_complete_recruitment()
		return gold_activation_cost
	return 0


func _complete_recruitment() -> void:
	if is_recruited:
		return
	is_recruited = true
	recruited.emit(self, int(archetype))
	queue_free()


func _process(delta: float) -> void:
	if is_recruited:
		return

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_apply_tint()

	position.z += scroll_speed_ref * 0.65 * delta
	if position.z > 14.0:
		queue_free()


func _apply_tint() -> void:
	if _sprite == null:
		return
	var base := Color(0.86, 0.90, 0.98, 1.0)
	match archetype:
		Archetype.GRENADIER:
			base = Color(1.12, 0.86, 0.72, 1.0)
		Archetype.LASER:
			base = Color(0.76, 1.04, 1.2, 1.0)
	_sprite.modulate = base


func _refresh_visuals() -> void:
	if _sprite != null:
		_sprite.texture = _tex_idle
		_apply_tint()
	if _status_label != null:
		_status_label.text = "+%s\n%d / %d" % [get_archetype_name(), current_charge, required_charge]
		_status_label.modulate = Color(0.45, 0.9, 1.0, 1.0)
