class_name LaneObjectSpawner
extends Node3D
## Spawns tactical objects across ALL 3 LANES RANDOMLY so every run is mixed up:
## - Modifier gates (+X, x2, +fire rate, shootable red -X)
## - Recruitable Big Soldier pedestals (Minigun, Grenadier, Laser)
## - Destructible barricades, Power-Up crates, and Gold Ore (disabled in Endless mode)

signal giant_recruited(pedestal: GiantPedestal, archetype: int)
signal barricade_broken_for_gold(barricade: Barricade, amount: int)

const GIANT_SCENE: PackedScene = preload("res://scenes/world/giant_pedestal.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/world/modifier_gate.tscn")
const GOLD_SCENE: PackedScene = preload("res://scenes/world/gold_pickup.tscn")
const BARRICADE_SCENE: PackedScene = preload("res://scenes/world/barricade.tscn")
const POWERUP_SCENE: PackedScene = preload("res://scenes/world/powerup_crate.tscn")
const BARREL_SCENE: PackedScene = preload("res://scenes/world/explosive_barrel.tscn")
const PERK_TOKEN_SCENE: PackedScene = preload("res://scenes/world/perk_token.tscn")

@export var spawn_z: float = -78.0

var is_active: bool = false
var _highway: InfiniteHighway
var _allow_gold: bool = true

var _gate_timer: float = 3.0
var _gold_timer: float = 2.2
var _barricade_timer: float = 6.5
var _giant_timer: float = 9.0
var _powerup_timer: float = 12.0
var _barrel_timer: float = 7.5
var _perk_row_counter: int = 0

var _gate_interval: float = 6.0
var _giant_interval: float = 16.5
var _barricade_interval: float = 9.5
var _difficulty_scale: float = 1.0
var _level_id: int = 1
var _giant_spawn_index: int = 0

var gates: Array[ModifierGate] = []
var golds: Array[GoldPickup] = []
var barricades: Array[Barricade] = []
var giants: Array[GiantPedestal] = []
var powerups: Array[PowerUpCrate] = []
var barrels: Array[ExplosiveBarrel] = []
var perk_tokens: Array[PerkToken] = []


func setup(highway: InfiniteHighway) -> void:
	_highway = highway


func start_run(gate_interval: float, giant_interval: float, difficulty: float, level_id: int = 1, allow_gold: bool = true) -> void:
	clear_all()
	_gate_interval = gate_interval
	_giant_interval = giant_interval
	_difficulty_scale = difficulty
	_level_id = level_id
	_allow_gold = allow_gold
	_giant_spawn_index = 0
	_perk_row_counter = 0
	_gate_timer = 2.4
	_gold_timer = 1.8
	_barricade_timer = 6.0
	_giant_timer = 8.0
	_powerup_timer = 11.0
	_barrel_timer = 7.5
	is_active = true


func stop_run() -> void:
	is_active = false


func freeze_scrolling() -> void:
	is_active = false
	for g in gates:
		if is_instance_valid(g):
			g.scroll_speed_ref = 0.0
	for g in golds:
		if is_instance_valid(g):
			g.scroll_speed_ref = 0.0
	for b in barricades:
		if is_instance_valid(b):
			b.scroll_speed_ref = 0.0
	for p in giants:
		if is_instance_valid(p):
			p.scroll_speed_ref = 0.0
	for c in powerups:
		if is_instance_valid(c):
			c.scroll_speed_ref = 0.0
	for br in barrels:
		if is_instance_valid(br):
			br.scroll_speed_ref = 0.0
	for pt in perk_tokens:
		if is_instance_valid(pt):
			pt.scroll_speed_ref = 0.0


func clear_all() -> void:
	for child in get_children():
		child.queue_free()
	gates.clear()
	golds.clear()
	barricades.clear()
	giants.clear()
	powerups.clear()
	barrels.clear()
	perk_tokens.clear()


func _pick_random_lane_x() -> float:
	var lane := (randi() % 3) as HighwayConfig.Lane
	return HighwayConfig.get_lane_center_x(lane)


func _process(delta: float) -> void:
	_prune_freed()
	if not is_active:
		return

	var road_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED

	_gate_timer -= delta
	if _gate_timer <= 0.0:
		_gate_timer = _gate_interval * randf_range(0.88, 1.15)
		_spawn_modifier_gate(road_speed)

	if _allow_gold:
		_gold_timer -= delta
		if _gold_timer <= 0.0:
			_gold_timer = randf_range(2.8, 4.4)
			_spawn_gold_cluster(road_speed)

	_barricade_timer -= delta
	if _barricade_timer <= 0.0:
		_barricade_timer = _barricade_interval * randf_range(0.85, 1.2)
		_spawn_barricade(road_speed)

	_barrel_timer -= delta
	if _barrel_timer <= 0.0:
		_barrel_timer = randf_range(8.0, 12.5)
		_spawn_explosive_barrel(road_speed)

	_powerup_timer -= delta
	if _powerup_timer <= 0.0:
		_powerup_timer = randf_range(12.5, 17.0)
		_spawn_powerup_crate(road_speed)

	_giant_timer -= delta
	if _giant_timer <= 0.0:
		_giant_timer = _giant_interval * randf_range(0.9, 1.15)
		_spawn_giant_pedestal(road_speed)


func _spawn_modifier_gate(road_speed: float) -> void:
	var gate := GATE_SCENE.instantiate() as ModifierGate
	gate.position = Vector3(_pick_random_lane_x(), 0.0, spawn_z)
	add_child(gate)

	var roll := randf()
	if roll < 0.36:
		gate.setup(ModifierGate.GateType.ADD_SOLDIERS, -randi_range(3, 6), road_speed, true)
	elif roll < 0.72:
		gate.setup(ModifierGate.GateType.ADD_SOLDIERS, randi_range(2, 5), road_speed, true)
	elif roll < 0.88:
		gate.setup(ModifierGate.GateType.FIRE_RATE_BOOST, 20, road_speed, false)
	else:
		gate.setup(ModifierGate.GateType.MULTIPLY_SOLDIERS, 2, road_speed, false)

	gates.append(gate)


func _spawn_gold_cluster(road_speed: float) -> void:
	var lane_x := _pick_random_lane_x()
	var count := randi_range(3, 4)
	for i in range(count):
		var gold := GOLD_SCENE.instantiate() as GoldPickup
		gold.position = Vector3(lane_x + randf_range(-0.4, 0.4), 0.0, spawn_z - float(i) * 1.9)
		add_child(gold)
		gold.setup(2, road_speed)
		golds.append(gold)


func _spawn_barricade(road_speed: float) -> void:
	var bar := BARRICADE_SCENE.instantiate() as Barricade
	bar.position = Vector3(_pick_random_lane_x() + randf_range(-0.3, 0.3), 0.0, spawn_z - 4.0)
	add_child(bar)
	var hp := (12.0 + 5.0 * _difficulty_scale)
	bar.setup(hp, road_speed, randf() < 0.4)
	bar.destroyed.connect(_on_barricade_destroyed)
	barricades.append(bar)


func _spawn_powerup_crate(road_speed: float) -> void:
	var crate := POWERUP_SCENE.instantiate() as PowerUpCrate
	crate.position = Vector3(_pick_random_lane_x() + randf_range(-0.35, 0.35), 0.0, spawn_z - 2.0)
	add_child(crate)
	var ptype: PowerUpCrate.PowerUpType = (randi() % 3) as PowerUpCrate.PowerUpType
	crate.setup(ptype, road_speed)
	powerups.append(crate)


func _spawn_giant_pedestal(road_speed: float) -> void:
	var giant := GIANT_SCENE.instantiate() as GiantPedestal
	giant.position = Vector3(_pick_random_lane_x(), 0.0, spawn_z)
	add_child(giant)

	var archetype := GiantPedestal.Archetype.MINIGUN
	if _level_id >= 4:
		archetype = (_giant_spawn_index % 3) as GiantPedestal.Archetype
	elif _level_id >= 2 and (_giant_spawn_index % 2 == 1):
		archetype = GiantPedestal.Archetype.GRENADIER
	_giant_spawn_index += 1

	var charge_needed := int(round(10.0 + 3.0 * _difficulty_scale))
	giant.setup(charge_needed, road_speed, archetype)
	giant.recruited.connect(func(p: GiantPedestal, arch: int) -> void: giant_recruited.emit(p, arch))
	giants.append(giant)


func _spawn_explosive_barrel(road_speed: float) -> void:
	var barrel := BARREL_SCENE.instantiate() as ExplosiveBarrel
	barrel.position = Vector3(_pick_random_lane_x() + randf_range(-0.25, 0.25), 0.0, spawn_z - 1.5)
	add_child(barrel)
	barrel.setup(_difficulty_scale, road_speed)
	barrels.append(barrel)


func spawn_gold_rush_row(road_speed: float) -> void:
	for lane_idx in range(3):
		var lane := lane_idx as HighwayConfig.Lane
		var gold := GOLD_SCENE.instantiate() as GoldPickup
		gold.position = Vector3(HighwayConfig.get_lane_center_x(lane), 0.0, -48.0 - float(lane_idx) * 1.4)
		add_child(gold)
		gold.setup(3, road_speed)
		golds.append(gold)


func get_active_gold_count() -> int:
	var count := 0
	for g in golds:
		if is_instance_valid(g) and not g.collected:
			count += 1
	return count


func set_gold_scroll_speed(road_speed: float) -> void:
	for g in golds:
		if is_instance_valid(g):
			g.scroll_speed_ref = road_speed


func spawn_perk_token_row(road_speed: float) -> void:
	var target_z := spawn_z - 2.0
	for g in gates:
		if is_instance_valid(g) and absf(g.position.z - target_z) < 10.0:
			target_z = g.position.z - 11.5
	for b in barricades:
		if is_instance_valid(b) and absf(b.position.z - target_z) < 9.0:
			target_z = minf(target_z, b.position.z - 10.0)

	_gate_timer = maxf(_gate_timer, 2.4)
	_barricade_timer = maxf(_barricade_timer, 2.0)

	_perk_row_counter += 1
	var row_id := _perk_row_counter
	var pool := [0, 1, 2, 3, 4, 5]
	pool.shuffle()

	for lane_idx in range(3):
		var tok := PERK_TOKEN_SCENE.instantiate() as PerkToken
		var lane := lane_idx as HighwayConfig.Lane
		tok.position = Vector3(HighwayConfig.get_lane_center_x(lane), 0.0, target_z)
		add_child(tok)
		tok.setup(pool[lane_idx], row_id, road_speed)
		perk_tokens.append(tok)


func _on_barricade_destroyed(barricade: Barricade, by_bullets: bool) -> void:
	if by_bullets and _allow_gold:
		barricade_broken_for_gold.emit(barricade, barricade.gold_reward)


func _prune_freed() -> void:
	_prune_array(gates)
	_prune_array(golds)
	_prune_array(barricades)
	_prune_array(giants)
	_prune_array(powerups)
	_prune_array(barrels)
	_prune_array(perk_tokens)


func _prune_array(arr: Array) -> void:
	for i in range(arr.size() - 1, -1, -1):
		if not is_instance_valid(arr[i]):
			arr.remove_at(i)
