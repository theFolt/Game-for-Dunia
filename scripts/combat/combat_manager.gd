class_name CombatManager
extends Node3D
## Complete Stages 3-6 combat & 3-lane interaction loop:
## - Auto-shooting with permanent damage & gate fire-rate multipliers
## - 3-lane zombie wave spawner driven by LevelConfig
## - Bullet hits vs Zombies, Giant Pedestals (charge!), shootable Gates (+1!), and Barricades
## - Giant Commando crossfire minigun bursts + camera shake + SFX
## - Squad interactions with Modifier Gates, Gold Ore (with magnet pull), Barricades, and Zombies

signal kill_count_changed(total_kills: int)
signal wave_changed(wave_number: int)
signal run_gold_changed(run_gold: int)
signal game_over(total_kills: int, wave_reached: int, run_gold: int)

@export var base_fire_interval: float = 0.25
@export var base_bullet_damage: float = 1.0
@export var max_bullets_per_volley: int = 24
@export var bullet_muzzle_height: float = 0.92
@export var bullet_muzzle_forward_z: float = -0.55

@export var spawn_z: float = -88.0
@export var wave_duration: float = 16.0
@export var min_spawn_interval: float = 0.48
@export var soldier_collision_radius: float = 0.36

@onready var bullet_pool: ObjectPool = $BulletPool
@onready var zombie_pool: ObjectPool = $ZombiePool

var is_combat_active: bool = false
var total_kills: int = 0
var current_wave: int = 1
var run_gold: int = 0

var _squad: SquadController
var _highway: InfiniteHighway
var _spawner: LaneObjectSpawner
var _audio: AudioManager
var _camera: CameraController

var _level_cfg: LevelConfig
var _damage_mult: float = 1.0
var _gold_mult: float = 1.0
var _fire_rate_mult: float = 1.0

var _fire_timer: float = 0.0
var _spawn_timer: float = 0.6
var _wave_timer: float = 0.0


func setup(squad: SquadController, highway: InfiniteHighway, spawner: LaneObjectSpawner, audio: AudioManager, camera: CameraController) -> void:
	_squad = squad
	_highway = highway
	_spawner = spawner
	_audio = audio
	_camera = camera

	if _spawner != null:
		_spawner.giant_activated.connect(_on_giant_activated)
		_spawner.giant_crossfire_shot.connect(_on_giant_crossfire_shot)
		_spawner.barricade_broken_for_gold.connect(_on_bonus_gold_earned)


func start_run(level_cfg: LevelConfig, damage_mult: float, gold_mult: float) -> void:
	_level_cfg = level_cfg
	_damage_mult = damage_mult
	_gold_mult = gold_mult
	_fire_rate_mult = 1.0

	if bullet_pool != null:
		bullet_pool.release_all()
	if zombie_pool != null:
		zombie_pool.release_all()

	total_kills = 0
	current_wave = 1
	run_gold = 0
	_fire_timer = 0.0
	_spawn_timer = 0.65
	_wave_timer = 0.0
	is_combat_active = true

	if _spawner != null:
		_spawner.start_run(level_cfg.gate_interval, level_cfg.giant_interval, level_cfg.difficulty)

	kill_count_changed.emit(total_kills)
	wave_changed.emit(current_wave)
	run_gold_changed.emit(run_gold)


func stop_run(clear_world: bool = false) -> void:
	is_combat_active = false
	if _spawner != null:
		_spawner.stop_run()
		if clear_world:
			_spawner.clear_all()
	if clear_world:
		if bullet_pool != null:
			bullet_pool.release_all()
		if zombie_pool != null:
			zombie_pool.release_all()


func _process(delta: float) -> void:
	if not is_combat_active or _squad == null or _squad.formation == null:
		return

	_update_wave_progression(delta)
	_update_zombie_spawner(delta)
	_update_auto_fire(delta)
	_resolve_bullet_collisions()
	_resolve_lane_object_interactions(delta)
	_resolve_squad_zombie_collisions()


func _update_wave_progression(delta: float) -> void:
	_wave_timer += delta
	if _wave_timer >= wave_duration:
		_wave_timer -= wave_duration
		current_wave += 1
		wave_changed.emit(current_wave)


func _update_zombie_spawner(delta: float) -> void:
	if zombie_pool == null or _level_cfg == null:
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	var interval := maxf(min_spawn_interval, _level_cfg.base_spawn_interval - float(current_wave - 1) * 0.10)
	_spawn_timer = interval * randf_range(0.85, 1.15)
	_spawn_zombie_pack()


func _spawn_zombie_pack() -> void:
	var pack_size := mini(9, 2 + int(floor(float(current_wave) * 0.7)) + int(floor(_level_cfg.difficulty * 0.8)) + randi_range(0, 1))
	var hp_mult := _level_cfg.difficulty * (1.0 + float(current_wave - 1) * 0.07)
	var scroll_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED

	# Right lane is primary; Center lane spill begins gently from Wave 3+ (or Wave 2 on Level 5+).
	var spill_wave := 2 if _level_cfg.level_id >= 5 else 3
	var spill_to_center := current_wave >= spill_wave and randf() < minf(0.48, 0.20 + float(current_wave - spill_wave) * 0.07)

	for i in range(pack_size):
		var node := zombie_pool.acquire()
		if node == null or not (node is ZombieUnit):
			break

		var zombie := node as ZombieUnit
		var z_type := _pick_zombie_type()

		var lane_x_min := HighwayConfig.RIGHT_DIVIDER_X + 0.35
		var lane_x_max := HighwayConfig.PLAYABLE_HALF_WIDTH - 0.35
		if spill_to_center and (i % 2 == 0):
			lane_x_min = HighwayConfig.LEFT_DIVIDER_X + 0.35
			lane_x_max = HighwayConfig.RIGHT_DIVIDER_X - 0.35

		var spawn_x := randf_range(lane_x_min, lane_x_max)
		var spawn_pos := Vector3(spawn_x, 0.0, spawn_z - randf_range(0.0, 5.5))
		zombie.activate(zombie_pool, z_type, spawn_pos, hp_mult, scroll_speed)


func _pick_zombie_type() -> ZombieUnit.ZombieType:
	var roll := randf()
	var lvl := _level_cfg.level_id

	if lvl < _level_cfg.runner_unlock_level:
		return ZombieUnit.ZombieType.BASIC
	if lvl < _level_cfg.exploder_unlock_level:
		return ZombieUnit.ZombieType.RUNNER if roll < 0.25 else ZombieUnit.ZombieType.BASIC
	if lvl < _level_cfg.tank_unlock_level:
		if roll < 0.12:
			return ZombieUnit.ZombieType.EXPLODER
		elif roll < 0.36:
			return ZombieUnit.ZombieType.RUNNER
		return ZombieUnit.ZombieType.BASIC

	# Level 6+: all 4 types appear, with Tank & Exploder probabilities ramping very slowly.
	var tank_chance := minf(0.14, 0.05 + float(lvl - 6) * 0.005)
	var exploder_chance := minf(0.18, 0.10 + float(lvl - 4) * 0.004)
	if roll < tank_chance:
		return ZombieUnit.ZombieType.TANK
	elif roll < tank_chance + exploder_chance:
		return ZombieUnit.ZombieType.EXPLODER
	elif roll < tank_chance + exploder_chance + 0.26:
		return ZombieUnit.ZombieType.RUNNER
	return ZombieUnit.ZombieType.BASIC


func _update_auto_fire(delta: float) -> void:
	if bullet_pool == null:
		return

	var soldiers := _squad.formation.get_soldiers()
	var count := soldiers.size()
	if count == 0:
		return

	_fire_timer -= delta
	if _fire_timer > 0.0:
		return
	_fire_timer = maxf(0.09, base_fire_interval / _fire_rate_mult)

	var shots := mini(count, max_bullets_per_volley)
	var damage_per_shot := base_bullet_damage * _damage_mult * (float(count) / float(shots))
	var step := float(count) / float(shots)

	for i in range(shots):
		var soldier_idx := mini(count - 1, int(float(i) * step))
		var soldier := soldiers[soldier_idx]
		if not is_instance_valid(soldier):
			continue

		soldier.set_animation_state(&"shoot")

		var node := bullet_pool.acquire()
		if node == null or not (node is Bullet):
			break
		var bullet := node as Bullet
		var pos := soldier.global_position
		bullet.activate(
			bullet_pool,
			Vector3(pos.x, bullet_muzzle_height, pos.z + bullet_muzzle_forward_z),
			damage_per_shot,
			Vector3.FORWARD,
			false
		)

	if _audio != null:
		_audio.play("shoot", -14.0, 0.10, 75)


func _on_giant_activated(_pedestal: GiantPedestal) -> void:
	if _audio != null:
		_audio.play("giant_activate", -3.0, 0.04, 150)
	if _camera != null:
		_camera.add_shake(0.35)


func _on_giant_crossfire_shot(origin: Vector3, direction: Vector3, damage: float) -> void:
	if not is_combat_active or bullet_pool == null:
		return
	var node := bullet_pool.acquire()
	if node == null or not (node is Bullet):
		return
	var bullet := node as Bullet
	bullet.activate(bullet_pool, origin, damage * _damage_mult, direction, true)
	if _audio != null:
		_audio.play("minigun", -10.0, 0.12, 65)
	if _camera != null:
		_camera.add_shake(0.11)


func _on_bonus_gold_earned(amount: int) -> void:
	_add_run_gold(amount)


func _add_run_gold(raw_amount: int) -> void:
	var gained := maxi(1, int(round(float(raw_amount) * _gold_mult)))
	run_gold += gained
	run_gold_changed.emit(run_gold)
	if _audio != null:
		_audio.play("gold", -8.0, 0.10, 45)


func _resolve_bullet_collisions() -> void:
	if bullet_pool == null:
		return

	var bullets := bullet_pool.get_active_nodes()
	if bullets.is_empty():
		return

	var zombies := zombie_pool.get_active_nodes() if zombie_pool != null else []

	var bi := bullets.size() - 1
	while bi >= 0:
		var bullet := bullets[bi] as Bullet
		bi -= 1
		if bullet == null or not bullet.is_active:
			continue

		var bx := bullet.position.x
		var bz := bullet.position.z
		var br := bullet.hit_radius
		var hit_something := false

		# 1. Bullets vs Living Zombies
		for zi in range(zombies.size()):
			var zombie := zombies[zi] as ZombieUnit
			if zombie == null or not zombie.is_alive:
				continue
			var dz := bz - zombie.position.z
			if absf(dz) > 1.8:
				continue
			var dx := bx - zombie.position.x
			var cr := br + zombie.hit_radius
			if (dx * dx + dz * dz) <= (cr * cr):
				var killed := zombie.apply_damage(bullet.damage)
				bullet.deactivate()
				hit_something = true
				if killed:
					total_kills += 1
					kill_count_changed.emit(total_kills)
					if zombie.zombie_type == ZombieUnit.ZombieType.EXPLODER:
						if _audio != null:
							_audio.play("explosion", -4.0, 0.08, 60)
						if _camera != null:
							_camera.add_shake(0.45)
					elif _audio != null:
						_audio.play("zombie_death", -10.0, 0.14, 50)
				elif _audio != null:
					_audio.play("zombie_hit", -14.0, 0.12, 60)
				break

		if hit_something or bullet.is_crossfire or _spawner == null:
			continue

		# 2. Player Bullets vs Approaching Giant Pedestals (Left lane charging!)
		for giant in _spawner.giants:
			if not is_instance_valid(giant) or giant.state != GiantPedestal.State.APPROACHING:
				continue
			var dz := bz - giant.position.z
			if absf(dz) > 1.8:
				continue
			var dx := bx - giant.position.x
			var cr := br + giant.hit_radius
			if (dx * dx + dz * dz) <= (cr * cr):
				giant.add_charge(1)
				bullet.deactivate()
				hit_something = true
				break

		if hit_something:
			continue

		# 3. Player Bullets vs Shootable Modifier Gates (Center lane red -> blue flip!)
		for gate in _spawner.gates:
			if not is_instance_valid(gate) or gate.consumed or not gate.shootable:
				continue
			if absf(bz - gate.position.z) <= 0.75 and absf(bx - gate.position.x) <= gate.gate_half_width:
				gate.on_bullet_hit()
				bullet.deactivate()
				hit_something = true
				break

		if hit_something:
			continue

		# 4. Player Bullets vs Destructible Barricades (Center lane)
		for bar in _spawner.barricades:
			if not is_instance_valid(bar) or not bar.is_intact:
				continue
			var dz := bz - bar.position.z
			if absf(dz) > 1.6:
				continue
			var dx := bx - bar.position.x
			var cr := br + bar.hit_radius
			if (dx * dx + dz * dz) <= (cr * cr):
				bar.apply_damage(bullet.damage)
				bullet.deactivate()
				break


func _resolve_lane_object_interactions(delta: float) -> void:
	if _spawner == null or _squad == null:
		return

	var sx := _squad.position.x
	var sz := _squad.position.z
	var squad_half_w := _squad.formation.get_half_width()

	# 1. Gold Ore Pickups (with magnetic pull toward squad)
	for gold in _spawner.golds:
		if not is_instance_valid(gold) or gold.collected:
			continue
		var dx := sx - gold.position.x
		var dz := sz - gold.position.z
		var dist_sq := dx * dx + dz * dz
		var magnet_r := gold.magnet_radius + squad_half_w
		if dist_sq <= magnet_r * magnet_r:
			gold.position.x = lerpf(gold.position.x, sx, 1.0 - exp(-10.0 * delta))
			gold.position.z = lerpf(gold.position.z, sz, 1.0 - exp(-10.0 * delta))
		var collect_r := gold.collect_radius + squad_half_w * 0.7
		if dist_sq <= collect_r * collect_r:
			gold.collected = true
			_add_run_gold(gold.gold_amount)
			gold.queue_free()

	# 2. Modifier Gates
	for gate in _spawner.gates:
		if not is_instance_valid(gate) or gate.consumed:
			continue
		if absf(gate.position.z - sz) <= 0.85:
			var overlap_x := absf(sx - gate.position.x) <= (gate.gate_half_width + squad_half_w * 0.65)
			if overlap_x:
				gate.consumed = true
				_apply_gate_effect(gate)
				gate.queue_free()

	# 3. Giant Pedestal Gold Auto-Activation when squad runs near Left lane
	for giant in _spawner.giants:
		if not is_instance_valid(giant) or giant.state != GiantPedestal.State.APPROACHING:
			continue
		if absf(giant.position.z - sz) <= 2.6 and absf(sx - giant.position.x) <= (2.4 + squad_half_w):
			var spent := giant.try_activate_with_gold(run_gold)
			if spent > 0:
				run_gold -= spent
				run_gold_changed.emit(run_gold)

	# 4. Destructible Barricades colliding with squad
	for bar in _spawner.barricades:
		if not is_instance_valid(bar) or not bar.is_intact:
			continue
		if absf(bar.position.z - sz) <= 1.05 and absf(sx - bar.position.x) <= (bar.hit_radius + squad_half_w * 0.7):
			bar.break_barricade(false)
			_squad.formation.remove_soldiers(2)
			if _audio != null:
				_audio.play("gate_bad", -6.0, 0.08, 80)
			if _camera != null:
				_camera.add_shake(0.32)
			if _squad.formation.get_soldier_count() <= 0:
				_trigger_game_over()
				return


func _apply_gate_effect(gate: ModifierGate) -> void:
	var good := gate.is_positive()
	match gate.gate_type:
		ModifierGate.GateType.ADD_SOLDIERS:
			if gate.value > 0:
				_squad.formation.add_soldiers(gate.value)
			elif gate.value < 0:
				_squad.formation.remove_soldiers(absi(gate.value))
		ModifierGate.GateType.MULTIPLY_SOLDIERS:
			var cur := _squad.formation.get_soldier_count()
			_squad.formation.set_soldier_count(cur * gate.value)
		ModifierGate.GateType.FIRE_RATE_BOOST:
			_fire_rate_mult = minf(2.6, _fire_rate_mult + float(gate.value) / 100.0)

	if _audio != null:
		_audio.play("gate_good" if good else "gate_bad", -5.0, 0.06, 50)

	if _squad.formation.get_soldier_count() <= 0:
		_trigger_game_over()


func _resolve_squad_zombie_collisions() -> void:
	if zombie_pool == null:
		return

	var soldiers := _squad.formation.get_soldiers()
	if soldiers.is_empty():
		return

	var zombies := zombie_pool.get_active_nodes()
	var squad_z := _squad.global_position.z

	var zi := zombies.size() - 1
	while zi >= 0:
		var zombie := zombies[zi] as ZombieUnit
		zi -= 1
		if zombie == null or not zombie.is_alive:
			continue

		if absf(zombie.position.z - squad_z) > 4.5:
			continue

		var zx := zombie.position.x
		var zz := zombie.position.z
		var zr := zombie.hit_radius

		for s_idx in range(soldiers.size()):
			var soldier := soldiers[s_idx]
			if not is_instance_valid(soldier):
				continue

			var spos := soldier.global_position
			var dx := zx - spos.x
			var dz := zz - spos.z
			var cr := zr + soldier_collision_radius
			if (dx * dx + dz * dz) <= (cr * cr):
				var loss := 2 if zombie.zombie_type == ZombieUnit.ZombieType.EXPLODER else 1
				if zombie.zombie_type == ZombieUnit.ZombieType.EXPLODER:
					if _audio != null:
						_audio.play("explosion", -4.0, 0.08, 60)
					if _camera != null:
						_camera.add_shake(0.5)
				zombie.kill()
				_squad.formation.remove_soldiers(loss)
				if _squad.formation.get_soldier_count() <= 0:
					_trigger_game_over()
					return
				break


func _trigger_game_over() -> void:
	is_combat_active = false
	if _spawner != null:
		_spawner.stop_run()
	game_over.emit(total_kills, current_wave, run_gold)
