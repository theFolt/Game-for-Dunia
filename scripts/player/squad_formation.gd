class_name SquadFormation
extends Node3D
## Manages normal soldiers (base 1, capped at 30 for clean 3D visibility & 60 FPS),
## converts any units gained past 30 into run DMG bonus, hosts recruited Big Soldiers
## (GiantSquadUnit), and propagates active Shield visibility to every unit.

signal soldier_count_changed(new_count: int)
signal overflow_power_gained(added_mult: float, total_mult: float)

@export var soldier_scene: PackedScene
@export var starting_soldiers: int = 1
@export var max_soldiers: int = 30
@export var max_giants_in_squad: int = 4
@export var column_spacing: float = 0.78
@export var row_spacing: float = 0.82
@export var max_columns: int = 6
@export var soldier_radius: float = 0.34

var overflow_damage_bonus: float = 0.0
var is_shield_active: bool = false
var current_skin_id: int = 0

var _soldiers: Array[SoldierUnit] = []
var _giants: Array[GiantSquadUnit] = []
var _current_half_width: float = 0.0


func _ready() -> void:
	set_soldier_count(starting_soldiers, true)


func get_soldier_count() -> int:
	return _soldiers.size()


func get_soldiers() -> Array[SoldierUnit]:
	return _soldiers


func get_giants() -> Array[GiantSquadUnit]:
	_giants = _giants.filter(func(g: GiantSquadUnit) -> bool: return is_instance_valid(g))
	return _giants


func get_half_width() -> float:
	return _current_half_width


func get_overflow_damage_multiplier() -> float:
	return 1.0 + overflow_damage_bonus


func get_overflow_damage_percent() -> int:
	return int(round(overflow_damage_bonus * 100.0))


func set_shield_active(active: bool) -> void:
	is_shield_active = active
	for s in _soldiers:
		if is_instance_valid(s) and s.has_method("set_shield_active"):
			s.set_shield_active(active)
	for g in get_giants():
		if is_instance_valid(g) and g.has_method("set_shield_active"):
			g.set_shield_active(active)


func reset_run_bonuses() -> void:
	overflow_damage_bonus = 0.0
	set_shield_active(false)
	clear_giants()


func clear_giants() -> void:
	for g in _giants:
		if is_instance_valid(g):
			g.queue_free()
	_giants.clear()


func add_giant_member(archetype: int, duration: float = 14.0) -> GiantSquadUnit:
	_giants = _giants.filter(func(g: GiantSquadUnit) -> bool: return is_instance_valid(g))
	if _giants.size() >= max_giants_in_squad:
		var oldest := _giants[0]
		oldest.setup(archetype, duration)
		if oldest.has_method("set_shield_active"):
			oldest.set_shield_active(is_shield_active)
		return oldest

	var g := GiantSquadUnit.new()
	g.name = "GiantSquad_%d" % (_giants.size() + 1)
	add_child(g)
	g.setup(archetype, duration)
	if g.has_method("set_shield_active"):
		g.set_shield_active(is_shield_active)
	g.expired.connect(_on_giant_expired)
	_giants.append(g)
	_layout_giants()
	return g


func _on_giant_expired(unit: GiantSquadUnit) -> void:
	_giants.erase(unit)
	_layout_giants()


func _layout_giants() -> void:
	_giants = _giants.filter(func(g: GiantSquadUnit) -> bool: return is_instance_valid(g))
	var n := _giants.size()
	if n == 0:
		return
	var spacing := 1.5
	for i in range(n):
		var x := (float(i) - float(n - 1) * 0.5) * spacing
		_giants[i].target_local_position = Vector3(x, 0.0, -0.95)


func add_soldiers(amount: int) -> void:
	if amount <= 0:
		return
	set_soldier_count(_soldiers.size() + amount)


func remove_soldiers(amount: int) -> void:
	if amount <= 0:
		return
	set_soldier_count(_soldiers.size() - amount)


func set_soldier_count(target_count: int, snap_positions: bool = false) -> void:
	# Convert any units gained past 30 into diminishing-returns DMG multiplier!
	if target_count > max_soldiers:
		var overflow := target_count - max_soldiers
		var added := 0.0
		for _i in range(overflow):
			var step_gain := 0.05 / (1.0 + overflow_damage_bonus * 2.2)
			overflow_damage_bonus += step_gain
			added += step_gain
		overflow_power_gained.emit(added, get_overflow_damage_multiplier())

	var clamped_count := clampi(target_count, 0, max_soldiers)

	while _soldiers.size() < clamped_count:
		var unit := _spawn_soldier()
		_soldiers.append(unit)

	while _soldiers.size() > clamped_count:
		var removed: SoldierUnit = _soldiers.pop_back()
		if is_instance_valid(removed):
			removed.queue_free()

	_recalculate_formation(snap_positions)
	soldier_count_changed.emit(_soldiers.size())


func apply_skin(skin_id: int) -> void:
	current_skin_id = clampi(skin_id, 0, 3)
	for s in _soldiers:
		if is_instance_valid(s) and s.has_method("apply_skin"):
			s.apply_skin(current_skin_id)


func _spawn_soldier() -> SoldierUnit:
	var unit: SoldierUnit
	if soldier_scene != null:
		var instance := soldier_scene.instantiate()
		if instance is SoldierUnit:
			unit = instance
		else:
			push_warning("SquadFormation: soldier_scene root is not a SoldierUnit.")
			instance.queue_free()
			unit = SoldierUnit.new()
	else:
		unit = SoldierUnit.new()

	unit.name = "Soldier_%03d" % (_soldiers.size() + 1)
	add_child(unit)
	if unit.has_method("set_shield_active"):
		unit.set_shield_active(is_shield_active)
	if unit.has_method("apply_skin"):
		unit.apply_skin(current_skin_id)
	return unit


func _recalculate_formation(snap_positions: bool = false) -> void:
	var count := _soldiers.size()
	if count == 0:
		_current_half_width = 0.0
		return

	var cols := _compute_columns_for_count(count)
	var rows := ceili(float(count) / float(cols))
	var max_abs_x := 0.0

	for i in range(count):
		var row := i / cols
		var col := i % cols

		var items_in_row := cols
		if row == rows - 1:
			var remainder := count % cols
			if remainder > 0:
				items_in_row = remainder

		var x := (float(col) - float(items_in_row - 1) * 0.5) * column_spacing
		var z := (float(row) - float(rows - 1) * 0.5) * row_spacing

		if count > 6 and (row % 2 == 1) and items_in_row < max_columns:
			x += column_spacing * 0.15

		max_abs_x = maxf(max_abs_x, absf(x))

		var unit := _soldiers[i]
		unit.target_local_position = Vector3(x, 0.0, z)
		if snap_positions:
			unit.snap_to_target()

	_current_half_width = max_abs_x + soldier_radius


func _compute_columns_for_count(count: int) -> int:
	if count <= 1:
		return 1
	if count <= 2:
		return 2
	if count <= 6:
		return 3
	return mini(max_columns, ceili(sqrt(float(count) * 1.25)))
