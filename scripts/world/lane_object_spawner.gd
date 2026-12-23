class_name LaneObjectSpawner
extends Node3D
## Spawns tactical objects across ALL 3 LANES RANDOMLY so every run is mixed up:
## - Modifier gates (+X, x2, +fire rate, shootable red -X)
## - Recruitable Big Soldier pedestals (Minigun, Grenadier, Laser)
## - Destructible barricades, Power-Up crates, and Gold Ore (disabled in Endless mode)

signal giant_recruited(pedestal: GiantPedestal, archetype: int)
signal barricade_broken_for_gold(barricade: Barricade, amount: int)
signal airdrop_opened(crate: PowerUpCrate, reward: int)
signal specialist_collected(crate: PowerUpCrate, specialist_type: int)
signal boost_zone_entered(zone: PowerUpCrate)
signal biome_puddle_entered(puddle: PowerUpCrate, puddle_kind: int)
signal weapon_pickup_collected(crate: PowerUpCrate, weapon_id: int)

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
var _airdrop_timer: float = 15.0
var _specialist_timer: float = 19.0
var _boost_zone_timer: float = 13.5
var _puddle_timer: float = 10.5
var _weapon_pickup_timer: float = 14.0
var _perk_row_counter: int = 0
var _prune_timer: float = 0.25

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
var airdrops: Array[PowerUpCrate] = []
var specialists: Array[PowerUpCrate] = []
var boost_zones: Array[PowerUpCrate] = []
var biome_puddles: Array[PowerUpCrate] = []
var weapon_pickups: Array[PowerUpCrate] = []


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
	_airdrop_timer = 14.5
	_specialist_timer = 18.0
	_boost_zone_timer = 13.0
	_puddle_timer = 9.5
	_weapon_pickup_timer = 13.5
	is_active = true


func stop_run() -> void:
	is_active = false


func freeze_scrolling() -> void:
	is_active = false
	for arr in [gates, golds, barricades, giants, powerups, barrels, perk_tokens, airdrops, specialists, boost_zones, biome_puddles, weapon_pickups]:
		for obj in arr:
			if is_instance_valid(obj):
				obj.scroll_speed_ref = 0.0


func unfreeze_scrolling(road_speed: float) -> void:
	is_active = true
	for arr in [gates, golds, barricades, giants, powerups, barrels, perk_tokens, airdrops, specialists, boost_zones, biome_puddles, weapon_pickups]:
		for obj in arr:
			if is_instance_valid(obj):
				obj.scroll_speed_ref = road_speed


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
	airdrops.clear()
	specialists.clear()
	boost_zones.clear()
	biome_puddles.clear()
	weapon_pickups.clear()


func _pick_random_lane_x() -> float:
	var lane := (randi() % 3) as HighwayConfig.Lane
	return HighwayConfig.get_lane_center_x(lane)


func _is_spot_clear(x: float, z: float, min_z_gap: float, min_x_gap: float = 2.1, check_all_lanes: bool = false, is_ground_zone: bool = false) -> bool:
	var zone_z_gap := maxf(min_z_gap, 6.5) if is_ground_zone else maxf(min_z_gap, 4.5)
	for zone_arr in [boost_zones, biome_puddles]:
		for obj in zone_arr:
			if not is_instance_valid(obj):
				continue
			if absf(obj.position.z - z) < zone_z_gap:
				if is_ground_zone or check_all_lanes or absf(obj.position.x - x) < maxf(min_x_gap, 2.4):
					return false

	var obs_z_gap := maxf(min_z_gap, 4.5) if not is_ground_zone else 4.5
	for g in gates:
		if not is_instance_valid(g):
			continue
		if absf(g.position.z - z) < obs_z_gap:
			if check_all_lanes or g.is_moving or absf(g.position.x - x) < (min_x_gap + 0.8):
				return false
	for pt in perk_tokens:
		if is_instance_valid(pt) and absf(pt.position.z - z) < obs_z_gap:
			return false
	for arr in [giants, powerups, airdrops, specialists, weapon_pickups, golds, barricades, barrels]:
		for obj in arr:
			if not is_instance_valid(obj):
				continue
			if absf(obj.position.z - z) < obs_z_gap:
				if check_all_lanes or absf(obj.position.x - x) < min_x_gap:
					return false
	return true


func _find_clear_lane_pos(base_z: float, min_z_gap: float, min_x_gap: float = 2.1, check_all_lanes: bool = false, is_ground_zone: bool = false) -> Dictionary:
	var lane_indices := [0, 1, 2]
	lane_indices.shuffle()
	for z_offset in [0.0, -5.5]:
		var test_z: float = base_z + float(z_offset)
		for lane_idx in lane_indices:
			var lx := HighwayConfig.get_lane_center_x(lane_idx as HighwayConfig.Lane)
			if _is_spot_clear(lx, test_z, min_z_gap, min_x_gap, check_all_lanes, is_ground_zone):
				return {"ok": true, "pos": Vector3(lx, 0.0, test_z)}
	return {"ok": false}


func _process(delta: float) -> void:
	_prune_timer -= delta
	if _prune_timer <= 0.0:
		_prune_timer = 0.25
		_prune_freed()
	if not is_active:
		return

	var road_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED

	_gate_timer -= delta
	if _gate_timer <= 0.0:
		if _spawn_modifier_gate(road_speed):
			_gate_timer = _gate_interval * randf_range(0.88, 1.15)
		else:
			_gate_timer = 1.2

	if _allow_gold:
		_gold_timer -= delta
		if _gold_timer <= 0.0:
			if _spawn_gold_cluster(road_speed):
				_gold_timer = randf_range(2.8, 4.4)
			else:
				_gold_timer = 1.0

	_barricade_timer -= delta
	if _barricade_timer <= 0.0:
		if _spawn_barricade(road_speed):
			_barricade_timer = _barricade_interval * randf_range(0.85, 1.2)
		else:
			_barricade_timer = 1.2

	_barrel_timer -= delta
	if _barrel_timer <= 0.0:
		if _spawn_explosive_barrel(road_speed):
			_barrel_timer = randf_range(8.0, 12.5)
		else:
			_barrel_timer = 1.4

	_powerup_timer -= delta
	if _powerup_timer <= 0.0:
		if _spawn_powerup_crate(road_speed):
			_powerup_timer = randf_range(12.5, 17.0)
		else:
			_powerup_timer = 1.5

	_airdrop_timer -= delta
	if _airdrop_timer <= 0.0:
		if _spawn_airdrop(road_speed):
			_airdrop_timer = randf_range(16.0, 22.0)
		else:
			_airdrop_timer = 1.6

	_specialist_timer -= delta
	if _specialist_timer <= 0.0:
		if _spawn_specialist_token(road_speed):
			_specialist_timer = randf_range(18.0, 25.0)
		else:
			_specialist_timer = 1.8

	_weapon_pickup_timer -= delta
	if _weapon_pickup_timer <= 0.0:
		if _spawn_weapon_pickup(road_speed):
			_weapon_pickup_timer = randf_range(13.0, 18.0)
		else:
			_weapon_pickup_timer = 1.5

	_boost_zone_timer -= delta
	if _boost_zone_timer <= 0.0:
		if _spawn_boost_zone(road_speed):
			_boost_zone_timer = randf_range(13.0, 18.5)
		else:
			_boost_zone_timer = 1.4

	_puddle_timer -= delta
	if _puddle_timer <= 0.0:
		if _spawn_biome_puddle(road_speed):
			_puddle_timer = randf_range(10.0, 15.0)
		else:
			_puddle_timer = 1.4

	_giant_timer -= delta
	if _giant_timer <= 0.0:
		if _spawn_giant_pedestal(road_speed):
			_giant_timer = _giant_interval * randf_range(0.9, 1.15)
		else:
			_giant_timer = 1.6


func _spawn_modifier_gate(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z, 7.5, 2.4, true)
	if not spot.get("ok", false):
		return false

	var gate := GATE_SCENE.instantiate() as ModifierGate
	gate.position = spot["pos"]
	add_child(gate)

	var moving_chance := minf(0.32, 0.14 + float(_level_id) * 0.01) if _level_id >= 2 else 0.0
	var should_move := randf() < moving_chance

	var roll := randf()
	if roll < 0.36:
		gate.setup(ModifierGate.GateType.ADD_SOLDIERS, -randi_range(2, 4), road_speed, true, should_move)
	elif roll < 0.74:
		gate.setup(ModifierGate.GateType.ADD_SOLDIERS, randi_range(1, 3), road_speed, true, should_move)
	elif roll < 0.90:
		gate.setup(ModifierGate.GateType.FIRE_RATE_BOOST, 10, road_speed, false, should_move)
	else:
		gate.setup(ModifierGate.GateType.MULTIPLY_SOLDIERS, 2, road_speed, false, should_move)

	gates.append(gate)
	return true


func _spawn_gold_cluster(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z, 5.5, 2.2, false)
	if not spot.get("ok", false):
		return false
	var pos: Vector3 = spot["pos"]
	var lane_x := pos.x
	var count := randi_range(3, 4)
	for i in range(count):
		var gold := GOLD_SCENE.instantiate() as GoldPickup
		gold.position = Vector3(lane_x + randf_range(-0.4, 0.4), 0.0, pos.z - float(i) * 1.9)
		add_child(gold)
		gold.setup(2, road_speed)
		golds.append(gold)
	return true


func _spawn_barricade(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 4.0, 5.5, 2.2, false)
	if not spot.get("ok", false):
		return false
	var bar := BARRICADE_SCENE.instantiate() as Barricade
	var pos: Vector3 = spot["pos"]
	bar.position = Vector3(pos.x + randf_range(-0.25, 0.25), 0.0, pos.z)
	add_child(bar)
	var hp := (12.0 + 5.0 * _difficulty_scale)
	bar.setup(hp, road_speed, randf() < 0.4)
	bar.destroyed.connect(_on_barricade_destroyed)
	barricades.append(bar)
	return true


func _spawn_powerup_crate(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 2.0, 5.5, 2.2, false)
	if not spot.get("ok", false):
		return false
	var crate := POWERUP_SCENE.instantiate() as PowerUpCrate
	var pos: Vector3 = spot["pos"]
	crate.position = Vector3(pos.x + randf_range(-0.25, 0.25), 0.0, pos.z)
	add_child(crate)
	var ptype: PowerUpCrate.PowerUpType = (randi() % 3) as PowerUpCrate.PowerUpType
	crate.setup(ptype, road_speed)
	powerups.append(crate)
	return true


func _spawn_airdrop(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 2.5, 6.5, 2.3, false)
	if not spot.get("ok", false):
		return false
	var crate := POWERUP_SCENE.instantiate() as PowerUpCrate
	crate.position = spot["pos"]
	add_child(crate)
	var reward := (randi() % 3) as PowerUpCrate.AirdropReward
	var crate_hp := 4.0 + 2.0 * _difficulty_scale
	crate.setup_airdrop(reward, crate_hp, road_speed)
	airdrops.append(crate)
	return true


func _spawn_specialist_token(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 1.5, 6.0, 2.2, false)
	if not spot.get("ok", false):
		return false
	var tok := POWERUP_SCENE.instantiate() as PowerUpCrate
	tok.position = spot["pos"]
	add_child(tok)
	var spec := (randi() % 3) as PowerUpCrate.SpecialistType
	tok.setup_specialist(spec, road_speed)
	specialists.append(tok)
	return true


func _spawn_weapon_pickup(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 1.5, 6.0, 2.2, false)
	if not spot.get("ok", false):
		return false
	var pickup := POWERUP_SCENE.instantiate() as PowerUpCrate
	pickup.position = spot["pos"]
	add_child(pickup)
	var allowed_weapons := [1, 2, 4, 5]
	var w_id: int = allowed_weapons[randi() % allowed_weapons.size()]
	pickup.setup_weapon_pickup(w_id, road_speed)
	weapon_pickups.append(pickup)
	return true


func _spawn_boost_zone(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 3.0, 6.5, 2.4, false, true)
	if not spot.get("ok", false):
		return false
	var zone := POWERUP_SCENE.instantiate() as PowerUpCrate
	zone.position = spot["pos"]
	add_child(zone)
	zone.setup_boost_zone(road_speed)
	boost_zones.append(zone)
	return true


func _spawn_biome_puddle(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 3.0, 6.5, 2.4, false, true)
	if not spot.get("ok", false):
		return false
	var puddle := POWERUP_SCENE.instantiate() as PowerUpCrate
	puddle.position = spot["pos"]
	add_child(puddle)
	var kind := _get_puddle_kind_for_level(_level_id)
	puddle.setup_biome_puddle(kind, road_speed)
	biome_puddles.append(puddle)
	return true


func _get_puddle_kind_for_level(level_id: int) -> PowerUpCrate.PuddleKind:
	var biome := BiomeConfig.get_biome_for_level(level_id)
	match biome:
		BiomeConfig.BiomeId.ARCTIC:
			return PowerUpCrate.PuddleKind.ICE
		BiomeConfig.BiomeId.VOLCANIC, BiomeConfig.BiomeId.DESERT:
			return PowerUpCrate.PuddleKind.LAVA
		BiomeConfig.BiomeId.CYBERPUNK:
			return PowerUpCrate.PuddleKind.ICE if (level_id % 2 == 0) else PowerUpCrate.PuddleKind.TOXIC
		BiomeConfig.BiomeId.JUNGLE:
			return PowerUpCrate.PuddleKind.TOXIC
		BiomeConfig.BiomeId.CRYSTAL_VOID:
			return PowerUpCrate.PuddleKind.ICE if (level_id % 2 == 0) else PowerUpCrate.PuddleKind.LAVA
	return PowerUpCrate.PuddleKind.TOXIC


func _spawn_giant_pedestal(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z, 6.5, 2.3, false)
	if not spot.get("ok", false):
		return false
	var giant := GIANT_SCENE.instantiate() as GiantPedestal
	giant.position = spot["pos"]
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
	return true


func _spawn_explosive_barrel(road_speed: float) -> bool:
	var spot := _find_clear_lane_pos(spawn_z - 1.5, 5.0, 2.0, false)
	if not spot.get("ok", false):
		return false
	var barrel := BARREL_SCENE.instantiate() as ExplosiveBarrel
	var pos: Vector3 = spot["pos"]
	barrel.position = Vector3(pos.x + randf_range(-0.2, 0.2), 0.0, pos.z)
	add_child(barrel)
	barrel.setup(_difficulty_scale, road_speed)
	barrels.append(barrel)
	return true


func resolve_airdrop_bullet_hit(bullet_pos: Vector3, bullet_radius: float, damage: float) -> Dictionary:
	for crate in airdrops:
		if not is_instance_valid(crate) or crate.collected or not crate.is_shootable:
			continue
		var dz := bullet_pos.z - crate.position.z
		if absf(dz) > 1.5:
			continue
		var dx := bullet_pos.x - crate.position.x
		var cr := bullet_radius + crate.hit_radius
		if (dx * dx + dz * dz) <= (cr * cr):
			var opened := crate.on_bullet_hit(damage)
			var reward := int(crate.airdrop_reward)
			if opened:
				airdrop_opened.emit(crate, reward)
				crate.queue_free()
			return {"hit": true, "opened": opened, "reward": reward, "crate": crate}
	return {"hit": false}


func resolve_squad_specialists(squad_x: float, squad_z: float, squad_half_w: float) -> Array[PowerUpCrate]:
	var triggered: Array[PowerUpCrate] = []
	for tok in specialists:
		if not is_instance_valid(tok) or tok.collected:
			continue
		if absf(tok.position.z - squad_z) <= 1.25 and absf(squad_x - tok.position.x) <= (tok.collect_radius + squad_half_w * 0.7):
			tok.collected = true
			specialist_collected.emit(tok, int(tok.specialist_type))
			triggered.append(tok)
			tok.queue_free()
	return triggered


func resolve_squad_boost_zones(squad_x: float, squad_z: float, squad_half_w: float) -> Array[PowerUpCrate]:
	var triggered: Array[PowerUpCrate] = []
	for zone in boost_zones:
		if not is_instance_valid(zone) or zone.collected:
			continue
		if absf(zone.position.z - squad_z) <= zone.zone_half_length and absf(squad_x - zone.position.x) <= (zone.zone_half_width + squad_half_w * 0.65):
			zone.collected = true
			boost_zone_entered.emit(zone)
			triggered.append(zone)
	return triggered


func resolve_squad_biome_puddles(squad_x: float, squad_z: float, squad_half_w: float) -> Array[PowerUpCrate]:
	var triggered: Array[PowerUpCrate] = []
	for puddle in biome_puddles:
		if not is_instance_valid(puddle) or puddle.collected:
			continue
		if absf(puddle.position.z - squad_z) <= puddle.zone_half_length and absf(squad_x - puddle.position.x) <= (puddle.zone_half_width + squad_half_w * 0.65):
			puddle.collected = true
			biome_puddle_entered.emit(puddle, int(puddle.puddle_kind))
			triggered.append(puddle)
	return triggered


func resolve_squad_weapon_pickups(squad_x: float, squad_z: float, squad_half_w: float) -> Array[PowerUpCrate]:
	var triggered: Array[PowerUpCrate] = []
	for pickup in weapon_pickups:
		if not is_instance_valid(pickup) or pickup.collected:
			continue
		if absf(pickup.position.z - squad_z) <= 1.25 and absf(squad_x - pickup.position.x) <= (pickup.collect_radius + squad_half_w * 0.7):
			pickup.collected = true
			weapon_pickup_collected.emit(pickup, pickup.weapon_id)
			triggered.append(pickup)
			pickup.queue_free()
	return triggered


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
	for zone_arr in [boost_zones, biome_puddles]:
		for z_obj in zone_arr:
			if is_instance_valid(z_obj) and absf(z_obj.position.z - target_z) < 7.0:
				target_z = minf(target_z, z_obj.position.z - 7.5)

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
	_prune_array(airdrops)
	_prune_array(specialists)
	_prune_array(boost_zones)
	_prune_array(biome_puddles)
	_prune_array(weapon_pickups)


func _prune_array(arr: Array) -> void:
	var i := arr.size() - 1
	while i >= 0:
		if not is_instance_valid(arr[i]):
			var last_idx := arr.size() - 1
			if i != last_idx:
				arr[i] = arr[last_idx]
			arr.pop_back()
		i -= 1
