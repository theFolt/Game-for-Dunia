class_name ModifierGate
extends Node3D
## Center-lane tactical modifier gate (+X soldiers, x2, +fire rate, or red shootable -X gate).
##
## Shooting a shootable gate increments its value (+1 per hit), allowing the
## player to flip red negative gates into positive blue gates before passing through!

enum GateType {
	ADD_SOLDIERS,
	MULTIPLY_SOLDIERS,
	FIRE_RATE_BOOST,
	WEAPON_SWAP, ## Deprecated: replaced by PowerUpCrate.PowerUpType.WEAPON_PICKUP
}

@export var gate_half_width: float = 1.55

var gate_type: GateType = GateType.ADD_SOLDIERS
var value: int = 3
var shootable: bool = true
var consumed: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var is_moving: bool = false
var move_speed: float = 1.55
var move_amplitude: float = HighwayConfig.RIGHT_LANE_X

var _pulse_timer: float = 0.0
var _hit_count: int = 0
var _hit_progress: float = 0.0
var _move_phase: float = 0.0
var _move_center_x: float = 0.0
var _last_label_text: String = ""

@onready var _panel_mesh: MeshInstance3D = $Panel
@onready var _label: Label3D = $Label

static var _mat_blue: StandardMaterial3D
static var _mat_red: StandardMaterial3D
static var _mat_green: StandardMaterial3D
static var _mat_gold: StandardMaterial3D


func _ready() -> void:
	_ensure_shared_materials()
	if _panel_mesh != null:
		_panel_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for pillar_name in ["LeftPillar", "RightPillar"]:
		var pillar := get_node_or_null(pillar_name) as GeometryInstance3D
		if pillar != null:
			pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_refresh_visuals()


static func _ensure_shared_materials() -> void:
	if _mat_blue != null:
		return
	_mat_blue = _make_panel_mat(Color(0.18, 0.66, 1.0, 0.48))
	_mat_red = _make_panel_mat(Color(0.95, 0.22, 0.26, 0.54))
	_mat_green = _make_panel_mat(Color(0.22, 0.92, 0.62, 0.50))
	_mat_gold = _make_panel_mat(Color(1.0, 0.74, 0.16, 0.52))


static func _make_panel_mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	return mat


static func get_weapon_short_name(weapon_id: int) -> String:
	match weapon_id:
		0:
			return "KARABIN"
		1:
			return "STRZELBA"
		2:
			return "LASER"
		3:
			return "GRANATNIK"
		4:
			return "ŁUK ELEKTR."
		5:
			return "MINIGUN"
	return "BROŃ #%d" % weapon_id


func setup(
	type: GateType,
	start_value: int,
	highway_speed: float,
	can_shoot: bool = true,
	moving: bool = false,
	move_spd: float = 1.55
) -> void:
	gate_type = type
	value = start_value
	scroll_speed_ref = highway_speed
	shootable = can_shoot and (type == GateType.ADD_SOLDIERS)
	consumed = false
	_hit_count = 0
	_hit_progress = 0.0
	set_moving(moving, move_spd, 0.0, HighwayConfig.RIGHT_LANE_X)
	_refresh_visuals()


func set_moving(moving: bool, speed: float = 1.55, center_x: float = 0.0, amplitude: float = HighwayConfig.RIGHT_LANE_X) -> void:
	is_moving = moving
	move_speed = speed
	_move_center_x = center_x
	move_amplitude = amplitude
	_move_phase = randf() * TAU
	if is_moving:
		position.x = clampf(_move_center_x + sin(_move_phase) * move_amplitude, HighwayConfig.LEFT_LANE_X, HighwayConfig.RIGHT_LANE_X)


func on_bullet_hit() -> bool:
	if consumed or not shootable:
		return false
	var step_gain := 1.0 / (1.0 + float(_hit_count) * 0.25)
	_hit_count += 1
	_hit_progress += step_gain
	var whole := int(floor(_hit_progress))
	if whole >= 1:
		value += whole
		_hit_progress -= float(whole)
	_pulse_timer = 0.08
	_refresh_visuals()
	return true


func is_positive() -> bool:
	match gate_type:
		GateType.ADD_SOLDIERS:
			return value >= 0
		GateType.MULTIPLY_SOLDIERS:
			return value >= 2
		GateType.FIRE_RATE_BOOST:
			return true
	return true


func _process(delta: float) -> void:
	position.z += scroll_speed_ref * delta

	if is_moving and scroll_speed_ref > 0.0:
		_move_phase += delta * move_speed
		position.x = clampf(_move_center_x + sin(_move_phase) * move_amplitude, HighwayConfig.LEFT_LANE_X, HighwayConfig.RIGHT_LANE_X)

	if _pulse_timer > 0.0:
		_pulse_timer -= delta
		scale = Vector3(1.06, 1.06, 1.06)
	elif not scale.is_equal_approx(Vector3.ONE):
		scale = scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
		if scale.is_equal_approx(Vector3.ONE):
			scale = Vector3.ONE

	if position.z > 12.0:
		queue_free()


func _refresh_visuals() -> void:
	if _label == null:
		return
	_ensure_shared_materials()

	var target_mat: StandardMaterial3D = _mat_blue
	var new_text: String = ""
	match gate_type:
		GateType.ADD_SOLDIERS:
			if value >= 0:
				new_text = "+%d" % value
				target_mat = _mat_blue
			else:
				new_text = "%d" % value
				target_mat = _mat_red
		GateType.MULTIPLY_SOLDIERS:
			new_text = "x%d" % value
			target_mat = _mat_green
		GateType.FIRE_RATE_BOOST:
			new_text = "+%d%%\nOGIEŃ" % value
			target_mat = _mat_gold

	if new_text != _last_label_text:
		_last_label_text = new_text
		_label.text = new_text

	if _panel_mesh != null:
		_panel_mesh.material_override = target_mat
