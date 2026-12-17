class_name LaneObjectSpawner
extends Node3D
## Spawns and tracks Stage 4 tactical 3-lane objects:
## - Left lane: Giant Commando pedestals
## - Center lane: Modifier gates (+X, x2, +fire rate, shootable red -X), destructible barricades, gold ore
## - Left/Center lanes: Gold ore trails

signal giant_activated(pedestal: GiantPedestal)
signal giant_crossfire_shot(origin: Vector3, direction: Vector3, damage: float)
signal barricade_broken_for_gold(amount: int)

const GIANT_SCENE: PackedScene = preload("res://scenes/world/giant_pedestal.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/world/modifier_gate.tscn")
const GOLD_SCENE: PackedScene = preload("res://scenes/world/gold_pickup.tscn")
const BARRICADE_SCENE: PackedScene = preload("res://scenes/world/barricade.tscn")

@export var spawn_z: float = -88.0

var is_active: bool = false
var _highway: InfiniteHighway

var _gate_timer: float = 3.2
var _gold_timer: float = 2.0
var _barricade_timer: float = 6.5
var _giant_timer: float = 9.0

var _gate_interval: float = 6.2
var _giant_interval: float = 17.5
var _barricade_interval: float = 9.5
var _difficulty_scale: float = 1.0

var gates: Array[ModifierGate] = []
var golds: Array[GoldPickup] = []
var barricades: Array[Barricade] = []
var giants: Array[GiantPedestal] = []


func setup(highway: InfiniteHighway) -> void:
	_highway = highway


func start_run(gate_interval: float, giant_interval: float, difficulty: float) -> void:
	clear_all()
	_gate_interval = gate_interval
	_giant_interval = giant_interval
	_difficulty_scale = difficulty
	_gate_timer = 2.6
	_gold_timer = 1.6
	_barricade_timer = 6.0
	_giant_timer = 8.5
	is_active = true


func stop_run() -> void:
	is_active = false


func clear_all() -> void:
	for child in get_children():
		child.queue_free()
	gates.clear()
	golds.clear()
	barricades.clear()
	giants.clear()


func _process(delta: float) -> void:
	_prune_freed()
	if not is_active:
		return

	var road_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED

	_gate_timer -= delta
	if _gate_timer <= 0.0:
		_gate_timer = _gate_interval * randf_range(0.88, 1.15)
		_spawn_modifier_gate(road_speed)

	_gold_timer -= delta
	if _gold_timer <= 0.0:
		_gold_timer = randf_range(2.4, 4.0)
		_spawn_gold_cluster(road_speed)

	_barricade_timer -= delta
	if _barricade_timer <= 0.0:
		_barricade_timer = _barricade_interval * randf_range(0.85, 1.2)
		_spawn_barricade(road_speed)

	_giant_timer -= delta
	if _giant_timer <= 0.0:
		_giant_timer = _giant_interval * randf_range(0.9, 1.15)
		if _get_active_giant_count() == 0:
			_spawn_giant_pedestal(road_speed)


func _spawn_modifier_gate(road_speed: float) -> void:
	var gate := GATE_SCENE.instantiate() as ModifierGate
	gate.position = Vector3(HighwayConfig.CENTER_LANE_X, 0.0, spawn_z)
	add_child(gate)

	var roll := randf()
	if roll < 0.36:
		# Shootable red negative gate that flips positive when shot!
		gate.setup(ModifierGate.GateType.ADD_SOLDIERS, -randi_range(3, 6), road_speed, true)
	elif roll < 0.72:
		# Positive blue reinforcement gate (also upgradable by shooting!)
		gate.setup(ModifierGate.GateType.ADD_SOLDIERS, randi_range(2, 5), road_speed, true)
	elif roll < 0.88:
		# Fire rate boost gate
		gate.setup(ModifierGate.GateType.FIRE_RATE_BOOST, 20, road_speed, false)
	else:
		# Rare x2 multiplier gate
		gate.setup(ModifierGate.GateType.MULTIPLY_SOLDIERS, 2, road_speed, false)

	gates.append(gate)


func _spawn_gold_cluster(road_speed: float) -> void:
	var on_left := randf() < 0.35
	var lane_x := HighwayConfig.LEFT_LANE_X if on_left else HighwayConfig.CENTER_LANE_X
	var count := randi_range(3, 5)
	for i in range(count):
		var gold := GOLD_SCENE.instantiate() as GoldPickup
		gold.position = Vector3(lane_x + randf_range(-0.45, 0.45), 0.0, spawn_z - float(i) * 1.9)
		add_child(gold)
		gold.setup(2, road_speed)
		golds.append(gold)


func _spawn_barricade(road_speed: float) -> void:
	var bar := BARRICADE_SCENE.instantiate() as Barricade
	bar.position = Vector3(HighwayConfig.CENTER_LANE_X + randf_range(-0.35, 0.35), 0.0, spawn_z - 4.0)
	add_child(bar)
	var hp := (6.0 + 3.0 * _difficulty_scale)
	bar.setup(hp, road_speed, randf() < 0.4)
	bar.destroyed.connect(_on_barricade_destroyed)
	barricades.append(bar)


func _spawn_giant_pedestal(road_speed: float) -> void:
	var giant := GIANT_SCENE.instantiate() as GiantPedestal
	giant.position = Vector3(HighwayConfig.LEFT_LANE_X, 0.0, spawn_z)
	add_child(giant)
	var charge_needed := int(round(8.0 + 2.5 * _difficulty_scale))
	giant.setup(charge_needed, road_speed)
	giant.activated.connect(func(p: GiantPedestal) -> void: giant_activated.emit(p))
	giant.crossfire_shot.connect(func(origin: Vector3, dir: Vector3, dmg: float) -> void: giant_crossfire_shot.emit(origin, dir, dmg))
	giants.append(giant)


func _on_barricade_destroyed(barricade: Barricade, by_bullets: bool) -> void:
	if by_bullets:
		barricade_broken_for_gold.emit(barricade.gold_reward)


func _get_active_giant_count() -> int:
	var count := 0
	for g in giants:
		if is_instance_valid(g) and g.state == GiantPedestal.State.ACTIVE:
			count += 1
	return count


func _prune_freed() -> void:
	gates = gates.filter(func(n: ModifierGate) -> bool: return is_instance_valid(n))
	golds = golds.filter(func(n: GoldPickup) -> bool: return is_instance_valid(n))
	barricades = barricades.filter(func(n: Barricade) -> bool: return is_instance_valid(n))
	giants = giants.filter(func(n: GiantPedestal) -> bool: return is_instance_valid(n))
