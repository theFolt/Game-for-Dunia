class_name SquadFormation
extends Node3D
## Manages the list of active soldiers and computes their compact cluster positions.
##
## Defaults to 6 starting soldiers arranged in a clean 2x3 grid (3 columns x 2 rows)
## and automatically expands into a tight centered cluster as the squad grows.

signal soldier_count_changed(new_count: int)

@export var soldier_scene: PackedScene
@export var starting_soldiers: int = 6
@export var max_soldiers: int = 120
@export var column_spacing: float = 0.72
@export var row_spacing: float = 0.78
@export var max_columns: int = 7
@export var soldier_radius: float = 0.30

var _soldiers: Array[SoldierUnit] = []
var _current_half_width: float = 0.0


func _ready() -> void:
	set_soldier_count(starting_soldiers, true)


func get_soldier_count() -> int:
	return _soldiers.size()


func get_soldiers() -> Array[SoldierUnit]:
	return _soldiers


func get_half_width() -> float:
	return _current_half_width


func add_soldiers(amount: int) -> void:
	if amount <= 0:
		return
	set_soldier_count(_soldiers.size() + amount)


func remove_soldiers(amount: int) -> void:
	if amount <= 0:
		return
	set_soldier_count(_soldiers.size() - amount)


func set_soldier_count(target_count: int, snap_positions: bool = false) -> void:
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
	return unit


func _recalculate_formation(snap_positions: bool = false) -> void:
	var count := _soldiers.size()
	if count == 0:
		_current_half_width = 0.0
		return

	# For 6 starting soldiers this yields 3 columns x 2 rows (clean 2x3 formation).
	var cols := _compute_columns_for_count(count)
	var rows := ceili(float(count) / float(cols))
	var max_abs_x := 0.0

	for i in range(count):
		var row := i / cols
		var col := i % cols

		# Center the last row if it is not completely full.
		var items_in_row := cols
		if row == rows - 1:
			var remainder := count % cols
			if remainder > 0:
				items_in_row = remainder

		var x := (float(col) - float(items_in_row - 1) * 0.5) * column_spacing
		var z := (float(row) - float(rows - 1) * 0.5) * row_spacing

		# Subtle alternating stagger on larger squads for a denser, organic cluster.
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
	# Grow width gently with square root, capped so the squad fits cleanly on the highway.
	return mini(max_columns, ceili(sqrt(float(count) * 1.25)))
