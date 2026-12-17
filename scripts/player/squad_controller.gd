class_name SquadController
extends Node3D
## Player controller for smooth 3-lane X-axis movement (One-Thumb Control).
##
## Supports:
## - Touch drag on Android (relative horizontal drag, finger never blocks the squad)
## - Mouse drag on PC (for rapid desktop testing)
## - Keyboard A/D or Left/Right arrows (PC fallback)
## - Automatic clamping inside the 3-lane guardrails accounting for formation width

@export var keyboard_move_speed: float = 11.0
@export var drag_sensitivity: float = 1.35
@export var horizontal_smoothing: float = 18.0
@export var max_bank_angle_deg: float = 6.0

@onready var formation: SquadFormation = $Formation
@onready var count_badge: Label3D = get_node_or_null("CountBadge") as Label3D

var _target_x: float = HighwayConfig.CENTER_LANE_X
var _is_mouse_dragging: bool = false
var _active_touch_index: int = -1
var _last_count: int = 0
var _badge_flash_timer: float = 0.0


func _ready() -> void:
	if formation != null:
		formation.soldier_count_changed.connect(_on_soldier_count_changed)
		_last_count = formation.get_soldier_count()
		_update_count_badge(_last_count)
	_clamp_target_x()
	position.x = _target_x


func _unhandled_input(event: InputEvent) -> void:
	# Android / mobile touch drag
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _active_touch_index == -1:
			_active_touch_index = touch.index
		elif not touch.pressed and touch.index == _active_touch_index:
			_active_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _active_touch_index:
			_apply_screen_drag_delta(drag.relative.x)

	# PC mouse drag (works alongside touch when emulate_touch_from_mouse is disabled)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_is_mouse_dragging = mb.pressed

	elif event is InputEventMouseMotion and _is_mouse_dragging:
		var motion := event as InputEventMouseMotion
		_apply_screen_drag_delta(motion.relative.x)

	# Debug shortcuts to test dynamic formation sizing during Stage 2
	if event.is_action_pressed("squad_add") and formation != null:
		formation.add_soldiers(1)
	elif event.is_action_pressed("squad_remove") and formation != null:
		formation.remove_soldiers(1)


func _process(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	if not is_zero_approx(axis):
		_target_x += axis * keyboard_move_speed * delta
		_clamp_target_x()

	var previous_x := position.x
	var weight := 1.0 - exp(-horizontal_smoothing * delta)
	position.x = lerpf(position.x, _target_x, weight)

	# Subtle banking tilt when strafing horizontally for crisp game feel.
	var velocity_x := (position.x - previous_x) / maxf(delta, 0.0001)
	var target_bank := clampf(-velocity_x * 0.015, -1.0, 1.0) * deg_to_rad(max_bank_angle_deg)
	rotation.z = lerpf(rotation.z, target_bank, 1.0 - exp(-12.0 * delta))

	if _badge_flash_timer > 0.0:
		_badge_flash_timer -= delta
		if _badge_flash_timer <= 0.0 and count_badge != null:
			count_badge.modulate = Color(0.45, 0.92, 1.0, 1.0)


func _apply_screen_drag_delta(delta_pixels_x: float) -> void:
	var viewport_width := maxf(get_viewport().get_visible_rect().size.x, 1.0)
	var road_span := HighwayConfig.PLAYABLE_HALF_WIDTH * 2.0
	var world_delta_x := (delta_pixels_x / viewport_width) * road_span * drag_sensitivity
	_target_x += world_delta_x
	_clamp_target_x()


func _clamp_target_x() -> void:
	var half_width := formation.get_half_width() if formation != null else 0.5
	var max_x := maxf(0.0, HighwayConfig.PLAYABLE_HALF_WIDTH - half_width)
	_target_x = clampf(_target_x, -max_x, max_x)


func _on_soldier_count_changed(new_count: int) -> void:
	_clamp_target_x()
	if count_badge != null:
		if new_count > _last_count:
			count_badge.modulate = Color(0.35, 1.0, 0.55, 1.0)
			_badge_flash_timer = 0.22
		elif new_count < _last_count:
			count_badge.modulate = Color(1.0, 0.35, 0.38, 1.0)
			_badge_flash_timer = 0.22
	_last_count = new_count
	_update_count_badge(new_count)


func _update_count_badge(count: int) -> void:
	if count_badge != null:
		var bonus_pct := formation.get_overflow_damage_percent() if formation != null else 0
		if bonus_pct > 0:
			count_badge.text = "%d (+%d%% DMG)" % [count, bonus_pct]
		else:
			count_badge.text = str(count)
		count_badge.visible = count > 0


func reset_position() -> void:
	_target_x = HighwayConfig.CENTER_LANE_X
	_is_mouse_dragging = false
	_active_touch_index = -1
	position.x = _target_x
	rotation.z = 0.0


func get_current_lane_label() -> String:
	var half_width := formation.get_half_width() if formation != null else 0.0
	return HighwayConfig.get_lane_display_name(position.x, half_width)
