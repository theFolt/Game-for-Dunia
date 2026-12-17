class_name PowerUpCrate
extends Node3D
## Center-lane supply crate granting temporary 8-second tactical power-ups:
## - TRIPLE_SHOT: 3-way spread fire
## - PIERCING: shots pierce through up to 3 zombies
## - SHIELD: absorbs the next 2 soldier losses

enum PowerUpType {
	TRIPLE_SHOT = 0,
	PIERCING = 1,
	SHIELD = 2,
}

@export var collect_radius: float = 1.35

var powerup_type: PowerUpType = PowerUpType.TRIPLE_SHOT
var collected: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED
var _bob_phase: float = 0.0

@onready var _box: MeshInstance3D = $CrateMesh
@onready var _label: Label3D = $Label

var _mat: StandardMaterial3D


func _ready() -> void:
	_bob_phase = randf() * TAU
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _box != null:
		_box.material_override = _mat
	_refresh_visuals()


func setup(type: PowerUpType, highway_speed: float) -> void:
	powerup_type = type
	scroll_speed_ref = highway_speed
	collected = false
	_refresh_visuals()


func get_display_name() -> String:
	match powerup_type:
		PowerUpType.TRIPLE_SHOT:
			return "POTRÓJNY STRZAŁ!"
		PowerUpType.PIERCING:
			return "PRZEBICIE!"
		PowerUpType.SHIELD:
			return "TARCZA (+2)!"
	return "BONUS!"


func _process(delta: float) -> void:
	if collected:
		return
	position.z += scroll_speed_ref * 0.65 * delta
	_bob_phase += delta * 4.5
	if _box != null:
		_box.position.y = 0.65 + sin(_bob_phase) * 0.14
		_box.rotation.y += delta * 1.8
	if position.z > 12.0:
		queue_free()


func _refresh_visuals() -> void:
	var col: Color
	var txt: String
	match powerup_type:
		PowerUpType.TRIPLE_SHOT:
			col = Color(1.0, 0.56, 0.14, 1.0)
			txt = "3x STRZAŁ"
		PowerUpType.PIERCING:
			col = Color(0.22, 0.88, 1.0, 1.0)
			txt = "PRZEBICIE"
		PowerUpType.SHIELD:
			col = Color(0.32, 0.96, 0.56, 1.0)
			txt = "TARCZA"
	if _mat != null:
		_mat.albedo_color = col
	if _label != null:
		_label.text = txt
		_label.modulate = col
