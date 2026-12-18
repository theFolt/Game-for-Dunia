class_name CombatManager
extends Node3D
## Complete combat & mixed-lane tactical loop:
## - Short upgradeable shooting range
## - 120-unit overflow DMG scaling
## - Recruited Big Soldiers (GiantSquadUnit) firing straight forward inside the squad
## - Random-lane zombie packs, Exploder AoE chain reactions, Bosses & clear-all-enemies finish
## - No gold earned in Endless mode

signal kill_count_changed(total_kills: int)
signal wave_changed(wave_number: int)
signal run_gold_changed(run_gold: int)
signal squad_damaged
signal boss_spawned(boss: ZombieUnit)
signal boss_duel_started(boss: ZombieUnit)
signal boss_defeated
signal game_over(total_kills: int, wave_reached: int, run_gold: int)

@export var base_fire_interval: float = 0.25
@export var base_bullet_damage: float = 1.0
@export var max_bullets_per_volley: int = 24
@export var bullet_muzzle_height: float = 0.92
@export var bullet_muzzle_forward_z: float = -0.55

@export var spawn_z: float = -78.0
@export var wave_duration: float = 16.0
@export var min_spawn_interval: float = 0.48
@export var soldier_collision_radius: float = 0.36

@onready var bullet_pool: ObjectPool = $BulletPool
@onready var zombie_pool: ObjectPool = $ZombiePool

var is_combat_active: bool = false
var is_spawning_enabled: bool = false
var total_kills: int = 0
var enemies_spawned_total: int = 0
var enemies_cleared_total: int = 0
var expected_total_enemies: int = 1
var current_wave: int = 1
var run_gold: int = 0

# Active tactical buffs
var triple_shot_timer: float = 0.0
var piercing_timer: float = 0.0
var shield_charges: int = 0
var adrenaline: float = 0.0
var fever_timer: float = 0.0

# Mini-Boss state
var active_boss: ZombieUnit = null
var boss_already_spawned: bool = false
var boss_killed: bool = false
var is_boss_dueling: bool = false

var _squad: SquadController
var _highway: InfiniteHighway
var _spawner: LaneObjectSpawner
var _audio: AudioManager
var _camera: CameraController
var _missions: MissionManager

var _level_cfg: LevelConfig
var _damage_mult: float = 1.0
var _gold_mult: float = 1.0
var _shoot_range: float = 20.0
var _fire_rate_mult: float = 1.0
var _weapon_type: int = 0

var _perk_damage_mult: float = 1.0
var _perk_fire_rate_mult: float = 1.0
var _perk_pierce_bonus: int = 0
var _perk_gold_mult: float = 1.0
var _perk_magnet_bonus: float = 0.0

var _lane_hazards: Array[Dictionary] = []
var _hazard_mesh: PlaneMesh
var _hazard_mat: StandardMaterial3D

var _fire_timer: float = 0.0
var _spawn_timer: float = 0.6
var _wave_timer: float = 0.0

const Z_BUCKET_MIN: float = -96.0
const Z_BUCKET_SIZE: float = 12.0
const Z_BUCKET_COUNT: int = 10
var _z_buckets: Array[Array] = []


func setup(
	squad: SquadController,
	highway: InfiniteHighway,
	spawner: LaneObjectSpawner,
	audio: AudioManager,
	camera: CameraController,
	missions: MissionManager
) -> void:
	_squad = squad
	_highway = highway
	_spawner = spawner
	_audio = audio
	_camera = camera
	_missions = missions

	if _spawner != null:
		_spawner.giant_recruited.connect(_on_giant_recruited)
		_spawner.barricade_broken_for_gold.connect(_on_barricade_broken_for_gold)

	if _squad != null and _squad.formation != null:
		_squad.formation.overflow_power_gained.connect(_on_overflow_power_gained)


func start_run(level_cfg: LevelConfig, damage_mult: float, gold_mult: float, shoot_range: float, weapon_type: int = 0) -> void:
	_level_cfg = level_cfg
	_damage_mult = damage_mult
	_gold_mult = gold_mult
	_shoot_range = shoot_range
	_fire_rate_mult = 1.0
	_weapon_type = weapon_type

	_perk_damage_mult = 1.0
	_perk_fire_rate_mult = 1.0
	_perk_pierce_bonus = 0
	_perk_gold_mult = 1.0
	_perk_magnet_bonus = 0.0

	triple_shot_timer = 0.0
	piercing_timer = 0.0
	shield_charges = 0
	adrenaline = 0.0
	fever_timer = 0.0
	active_boss = null
	boss_already_spawned = false
	boss_killed = false
	is_boss_dueling = false
	_clear_lane_hazards()
	if _squad != null and _squad.formation != null:
		for s in _squad.formation.get_soldiers():
			if is_instance_valid(s):
				s.is_stationary = false

	if bullet_pool != null:
		bullet_pool.release_all()
	if zombie_pool != null:
		zombie_pool.release_all()

	total_kills = 0
	enemies_spawned_total = 0
	enemies_cleared_total = 0
	var run_dur := _level_cfg.target_distance / maxf(1.0, _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED)
	var avg_interval := maxf(min_spawn_interval, _level_cfg.base_spawn_interval * 0.85)
	var est_packs := maxi(1, int(round(run_dur / maxf(0.4, avg_interval))))
	var est_pack_size := 3.0 + _level_cfg.difficulty * 0.8
	expected_total_enemies = maxi(5, int(round(float(est_packs) * est_pack_size)) + (1 if _level_cfg.has_boss else 0))
	current_wave = 1
	run_gold = 0
	_fire_timer = 0.0
	_spawn_timer = 0.65
	_wave_timer = 0.0
	is_combat_active = true
	is_spawning_enabled = true

	if _spawner != null:
		_spawner.start_run(
			level_cfg.gate_interval,
			level_cfg.giant_interval,
			level_cfg.difficulty,
			level_cfg.level_id,
			not level_cfg.is_endless
		)

	kill_count_changed.emit(total_kills)
	wave_changed.emit(current_wave)
	run_gold_changed.emit(run_gold)


func stop_spawning() -> void:
	is_spawning_enabled = false
	if _spawner != null:
		_spawner.stop_run()


func stop_run(clear_world: bool = false) -> void:
	is_combat_active = false
	is_spawning_enabled = false
	_clear_lane_hazards()
	if _spawner != null:
		_spawner.stop_run()
		if clear_world:
			_spawner.clear_all()
	if clear_world:
		active_boss = null
		if bullet_pool != null:
			bullet_pool.release_all()
		if zombie_pool != null:
			zombie_pool.release_all()


func get_alive_enemy_count() -> int:
	if zombie_pool == null:
		return 0
	var count := 0
	for node in zombie_pool.get_active_nodes():
		var z := node as ZombieUnit
		if z != null and z.is_alive:
			count += 1
	return count


func spawn_mini_boss() -> void:
	if boss_already_spawned or zombie_pool == null or _level_cfg == null:
		return
	var node := zombie_pool.acquire()
	if node == null or not (node is ZombieUnit):
		return

	boss_already_spawned = true
	var boss := node as ZombieUnit
	var scroll_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED
	var spawn_pos := Vector3(HighwayConfig.CENTER_LANE_X, 0.0, -68.0)
	if not boss.boss_duel_started.is_connected(_on_boss_duel_started):
		boss.boss_duel_started.connect(_on_boss_duel_started)
	if not boss.boss_attack_hit.is_connected(_on_boss_attack_hit):
		boss.boss_attack_hit.connect(_on_boss_attack_hit)
	if not boss.boss_special_attack.is_connected(_on_boss_special_attack):
		boss.boss_special_attack.connect(_on_boss_special_attack)
	boss.activate(zombie_pool, ZombieUnit.ZombieType.BOSS, spawn_pos, _level_cfg.difficulty, scroll_speed)
	_register_spawned_zombie(boss)
	var v_idx := maxi(0, (_level_cfg.level_id / 5) - 1) % 3
	boss.set_boss_variant(v_idx as ZombieUnit.BossVariant)
	active_boss = boss
	boss_spawned.emit(boss)

	FloatingPopup.spawn(self, Vector3(0.0, 1.5, -10.0), "UWAGA: %s!" % boss.get_boss_title(), Color(1.0, 0.25, 0.3, 1.0), 110)
	if _audio != null:
		_audio.play("boss_warning", -2.0, 0.0, 400)
		_audio.vibrate(90)
	if _camera != null:
		_camera.add_shake(0.55)


func _register_spawned_zombie(zombie: ZombieUnit) -> void:
	enemies_spawned_total += 1
	if not zombie.despawned.is_connected(_on_zombie_despawned):
		zombie.despawned.connect(_on_zombie_despawned)


func _on_zombie_despawned(_zombie: ZombieUnit) -> void:
	enemies_cleared_total += 1


func get_enemy_clear_progress() -> float:
	var denom := float(enemies_spawned_total) if not is_spawning_enabled else maxf(float(expected_total_enemies), float(enemies_spawned_total))
	if denom <= 0.0:
		return 0.0
	return clampf(float(enemies_cleared_total) / denom, 0.0, 1.0)


func _on_boss_duel_started(boss: ZombieUnit) -> void:
	if not is_combat_active:
		return
	is_boss_dueling = true
	stop_spawning()
	if _spawner != null:
		_spawner.freeze_scrolling()
	if _highway != null:
		_highway.is_scrolling = false
		_highway.scroll_speed = 0.0
	if zombie_pool != null:
		for node in zombie_pool.get_active_nodes():
			var z := node as ZombieUnit
			if z != null:
				z.scroll_speed_ref = 0.0
	if _squad != null and _squad.formation != null:
		for s in _squad.formation.get_soldiers():
			if is_instance_valid(s):
				s.is_stationary = true
	boss_duel_started.emit(boss)


func _on_boss_attack_hit(boss: ZombieUnit) -> void:
	if not is_combat_active or boss == null or not boss.is_alive:
		return
	if _squad == null or _squad.formation == null:
		return

	var hit_pos := _squad.global_position
	FloatingPopup.spawn(self, Vector3(hit_pos.x, 2.2, -2.0), "CIOS BOSSA!", Color(1.0, 0.30, 0.25, 1.0), 88)
	if _camera != null:
		_camera.add_shake(0.65)
	if _audio != null:
		_audio.play("explosion", -4.0, -0.15, 120)
		_audio.vibrate(85)

	_apply_squad_loss(2, hit_pos)
	if _squad.formation.get_soldier_count() <= 0:
		_trigger_game_over()


func _on_boss_special_attack(boss: ZombieUnit, variant: int) -> void:
	if not is_combat_active or boss == null or not boss.is_alive:
		return
	var lanes := [0, 1, 2]
	lanes.shuffle()
	var zone_count := 2 if boss.boss_enraged else 1

	match variant:
		ZombieUnit.BossVariant.THROWER:
			FloatingPopup.spawn(self, Vector3(0.0, 2.8, -3.5), "RZUT TOKSYNĄ!", Color(0.55, 1.0, 0.25, 1.0), 88)
			for i in range(zone_count):
				_spawn_lane_hazard(lanes[i] as HighwayConfig.Lane, 1.20)
		ZombieUnit.BossVariant.NECROMANCER:
			FloatingPopup.spawn(self, Vector3(0.0, 2.8, -3.5), "PRZYZWANIE HORDY!", Color(0.85, 0.35, 1.0, 1.0), 88)
			if zombie_pool != null and _level_cfg != null:
				for side_lane in [HighwayConfig.Lane.LEFT, HighwayConfig.Lane.RIGHT]:
					var node := zombie_pool.acquire()
					if node != null and node is ZombieUnit:
						var runner := node as ZombieUnit
						var rx := HighwayConfig.get_lane_center_x(side_lane)
						runner.activate(zombie_pool, ZombieUnit.ZombieType.RUNNER, Vector3(rx, 0.0, -14.0), _level_cfg.difficulty * 0.75, 0.0)
						_register_spawned_zombie(runner)
			_spawn_lane_hazard(lanes[0] as HighwayConfig.Lane, 1.30)
		_:
			FloatingPopup.spawn(self, Vector3(0.0, 2.8, -3.5), "UWAGA NA PAS!", Color(1.0, 0.28, 0.22, 1.0), 88)
			for i in range(zone_count):
				_spawn_lane_hazard(lanes[i] as HighwayConfig.Lane, 1.25)


func _spawn_lane_hazard(lane: HighwayConfig.Lane, duration: float) -> void:
	if _hazard_mesh == null:
		_hazard_mesh = PlaneMesh.new()
		_hazard_mesh.size = Vector2(3.35, 7.6)
		_hazard_mat = StandardMaterial3D.new()
		_hazard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hazard_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hazard_mat.albedo_color = Color(1.0, 0.14, 0.12, 0.45)

	var lane_x := HighwayConfig.get_lane_center_x(lane)
	var mi := MeshInstance3D.new()
	mi.mesh = _hazard_mesh
	mi.material_override = _hazard_mat
	mi.position = Vector3(lane_x, 0.04, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_lane_hazards.append({"mesh": mi, "lane_x": lane_x, "timer": duration, "duration": duration})


func _update_lane_hazards(delta: float) -> void:
	if _lane_hazards.is_empty():
		return
	var sx := _squad.position.x if _squad != null else 0.0
	var half_w := _squad.formation.get_half_width() if (_squad != null and _squad.formation != null) else 0.8

	for i in range(_lane_hazards.size() - 1, -1, -1):
		var h: Dictionary = _lane_hazards[i]
		h["timer"] = float(h["timer"]) - delta
		var mi := h["mesh"] as MeshInstance3D
		if is_instance_valid(mi):
			var pulse := 0.85 + 0.15 * sin(float(h["timer"]) * 22.0)
			mi.scale = Vector3(pulse, 1.0, 1.0)
		if float(h["timer"]) <= 0.0:
			var lx := float(h["lane_x"])
			if is_instance_valid(mi):
				mi.queue_free()
			_lane_hazards.remove_at(i)
			if _camera != null:
				_camera.add_shake(0.38)
			if _audio != null:
				_audio.play("explosion", -5.0, 0.1, 80)
			if _squad != null and absf(sx - lx) <= (1.65 + half_w * 0.7):
				FloatingPopup.spawn(self, Vector3(lx, 1.8, -0.5), "TRAFIONY!", Color(1.0, 0.25, 0.2, 1.0), 82)
				_apply_squad_loss(1, _squad.global_position)
				if _squad.formation.get_soldier_count() <= 0:
					_trigger_game_over()
					return


func _clear_lane_hazards() -> void:
	for h in _lane_hazards:
		var mi := h.get("mesh") as MeshInstance3D
		if is_instance_valid(mi):
			mi.queue_free()
	_lane_hazards.clear()


func apply_perk(perk_id: int) -> void:
	match perk_id:
		0:
			_perk_damage_mult *= 1.35
			FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+35% OBRAŻEŃ!", Color(1.0, 0.45, 0.25, 1.0), 96)
		1:
			_perk_fire_rate_mult *= 1.25
			FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+25% SZYBKOSTRZ.!", Color(0.35, 0.92, 1.0, 1.0), 96)
		2:
			_perk_pierce_bonus += 1
			FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "RYKOSZET +1!", Color(0.45, 0.85, 1.0, 1.0), 96)
		3:
			_perk_gold_mult *= 1.25
			_perk_magnet_bonus += 1.6
			FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "MAGNES ZŁOTA!", Color(1.0, 0.86, 0.22, 1.0), 96)
		4:
			if _squad != null and _squad.formation != null:
				_squad.formation.add_soldiers(4)
			FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+4 ŻOŁNIERZY!", Color(0.35, 1.0, 0.55, 1.0), 96)
		5:
			shield_charges = mini(4, shield_charges + 2)
			if _squad != null and _squad.formation != null:
				_squad.formation.set_shield_active(true)
			FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+2 TARCZE!", Color(0.35, 0.95, 0.65, 1.0), 96)
	if _audio != null:
		_audio.play("powerup", -3.0, 0.05, 50)


func _process(delta: float) -> void:
	if not is_combat_active or _squad == null or _squad.formation == null:
		return

	if triple_shot_timer > 0.0:
		triple_shot_timer = maxf(0.0, triple_shot_timer - delta)
	if piercing_timer > 0.0:
		piercing_timer = maxf(0.0, piercing_timer - delta)
	if fever_timer > 0.0:
		fever_timer = maxf(0.0, fever_timer - delta)
	_update_lane_hazards(delta)

	if is_spawning_enabled:
		_update_wave_progression(delta)
		_update_zombie_spawner(delta)

	_update_auto_fire(delta)
	_update_giant_squad_fire(delta)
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

	var interval := maxf(min_spawn_interval, _level_cfg.base_spawn_interval - float(current_wave - 1) * 0.09)
	_spawn_timer = interval * randf_range(0.85, 1.15)
	_spawn_zombie_pack()


func _spawn_zombie_pack() -> void:
	var pack_size := mini(9, 2 + int(floor(float(current_wave) * 0.7)) + int(floor(_level_cfg.difficulty * 0.8)) + randi_range(0, 1))
	var hp_mult := _level_cfg.difficulty * (1.0 + float(current_wave - 1) * 0.10)
	var scroll_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED

	# Pick random primary lane (and optional second random lane in Wave 2+) so enemies mix across all 3 lanes!
	var lane_a := (randi() % 3) as HighwayConfig.Lane
	var lane_b := ((int(lane_a) + randi_range(1, 2)) % 3) as HighwayConfig.Lane
	var split_two_lanes := current_wave >= 2 and randf() < 0.45

	for i in range(pack_size):
		var node := zombie_pool.acquire()
		if node == null or not (node is ZombieUnit):
			break

		var zombie := node as ZombieUnit
		var z_type := _pick_zombie_type()
		var chosen_lane := lane_b if (split_two_lanes and i % 2 == 1) else lane_a
		var lane_center := HighwayConfig.get_lane_center_x(chosen_lane)
		var spawn_x := clampf(lane_center + randf_range(-0.65, 0.65), -HighwayConfig.PLAYABLE_HALF_WIDTH + 0.35, HighwayConfig.PLAYABLE_HALF_WIDTH - 0.35)
		var spawn_pos := Vector3(spawn_x, 0.0, spawn_z - randf_range(0.0, 5.5))
		zombie.activate(zombie_pool, z_type, spawn_pos, hp_mult, scroll_speed)
		_register_spawned_zombie(zombie)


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

	var tank_chance := minf(0.14, 0.05 + float(lvl - 6) * 0.005)
	var exploder_chance := minf(0.18, 0.10 + float(lvl - 4) * 0.004)
	if roll < tank_chance:
		return ZombieUnit.ZombieType.TANK
	elif roll < tank_chance + exploder_chance:
		return ZombieUnit.ZombieType.EXPLODER
	elif roll < tank_chance + exploder_chance + 0.26:
		return ZombieUnit.ZombieType.RUNNER
	return ZombieUnit.ZombieType.BASIC


func _get_total_damage_mult() -> float:
	var overflow_mult := _squad.formation.get_overflow_damage_multiplier() if (_squad != null and _squad.formation != null) else 1.0
	return _damage_mult * _perk_damage_mult * overflow_mult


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

	var fever_rate := 1.65 if fever_timer > 0.0 else 1.0
	var weapon_rate := 1.0
	var weapon_range_mult := 1.0
	var weapon_dmg_mult := 1.0
	var weapon_pierce := 0
	var is_shotgun := (_weapon_type == 1)
	if is_shotgun:
		weapon_rate = 0.77
		weapon_range_mult = 0.68
		weapon_dmg_mult = 0.58
	elif _weapon_type == 2:
		weapon_rate = 0.85
		weapon_range_mult = 1.15
		weapon_dmg_mult = 1.22
		weapon_pierce = 2

	_fire_timer = maxf(0.065, base_fire_interval / (_fire_rate_mult * _perk_fire_rate_mult * fever_rate * weapon_rate))

	var is_triple := triple_shot_timer > 0.0 or is_shotgun
	var pierce_cnt := (2 if piercing_timer > 0.0 else 0) + _perk_pierce_bonus + weapon_pierce
	var cap := (max_bullets_per_volley / 2) if is_triple else max_bullets_per_volley
	var shots := mini(count, maxi(1, cap))
	var damage_per_shot := base_bullet_damage * _get_total_damage_mult() * weapon_dmg_mult * (float(count) / float(shots))
	var step := float(count) / float(shots)
	var max_z := _squad.global_position.z - (_shoot_range * weapon_range_mult)
	var is_fever := fever_timer > 0.0

	var spread_dirs: Array[Vector3] = [Vector3.FORWARD]
	if is_triple:
		var spread_x := 0.14 if is_shotgun else 0.16
		spread_dirs = [
			Vector3(-spread_x, 0.0, -1.0).normalized(),
			Vector3.FORWARD,
			Vector3(spread_x, 0.0, -1.0).normalized(),
		]

	for i in range(shots):
		var soldier_idx := mini(count - 1, int(float(i) * step))
		var soldier := soldiers[soldier_idx]
		if not is_instance_valid(soldier):
			continue

		soldier.set_animation_state(&"shoot")
		var pos := soldier.global_position

		for dir in spread_dirs:
			var node := bullet_pool.acquire()
			if node == null or not (node is Bullet):
				break
			var bullet := node as Bullet
			bullet.activate(
				bullet_pool,
				Vector3(pos.x, bullet_muzzle_height, pos.z + bullet_muzzle_forward_z),
				damage_per_shot,
				dir,
				false,
				pierce_cnt,
				false,
				max_z,
				is_fever
			)

	if _audio != null:
		_audio.play("shoot", -14.0, 0.10, 75)


func _update_giant_squad_fire(delta: float) -> void:
	if bullet_pool == null or _squad == null or _squad.formation == null:
		return

	var giants := _squad.formation.get_giants()
	if giants.is_empty():
		return

	var dmg_mult := _get_total_damage_mult()
	var max_z := _squad.global_position.z - (_shoot_range * 1.18)

	for g in giants:
		if not is_instance_valid(g):
			continue
		g.fire_timer -= delta
		if g.fire_timer > 0.0:
			continue
		g.fire_timer = maxf(0.08, g.get_fire_interval() / _fire_rate_mult)
		g.flash_muzzle()

		var node := bullet_pool.acquire()
		if node == null or not (node is Bullet):
			continue
		var bullet := node as Bullet
		var pos := g.global_position
		var pierce := 4 if g.archetype == 2 else 0
		var explosive := (g.archetype == 1)
		bullet.activate(
			bullet_pool,
			Vector3(pos.x, 1.15, pos.z - 0.75),
			g.get_shot_damage() * dmg_mult,
			Vector3.FORWARD,
			true,
			pierce,
			explosive,
			max_z
		)

		if _audio != null:
			_audio.play("minigun", -10.0, 0.12, 70)
		if _camera != null:
			_camera.add_shake(0.08)


func _on_overflow_power_gained(added_mult: float, total_mult: float) -> void:
	if _squad != null and added_mult > 0.0:
		var mult_text := ("MAX 30! DMG x%.2f" % total_mult).replace(".", ",")
		FloatingPopup.spawn(self, _squad.position, mult_text, Color(1.0, 0.85, 0.25, 1.0), 92)


func _on_giant_recruited(pedestal: GiantPedestal, archetype: int) -> void:
	if _squad != null and _squad.formation != null:
		_squad.formation.add_giant_member(archetype, 14.0)
	FloatingPopup.spawn(self, pedestal.position, "+%s W ODDZIALE!" % pedestal.get_archetype_name(), Color(1.0, 0.85, 0.25, 1.0), 96)
	if _missions != null:
		_missions.record_event("activate_giants", 1)
	if _audio != null:
		_audio.play("giant_activate", -3.0, 0.04, 150)
		_audio.vibrate(55)
	if _camera != null:
		_camera.add_shake(0.32)


func _on_barricade_broken_for_gold(barricade: Barricade, amount: int) -> void:
	_add_run_gold(amount, barricade.position)
	if _missions != null:
		_missions.record_event("break_barricades", 1)


func _add_run_gold(raw_amount: int, popup_pos: Vector3 = Vector3.ZERO) -> void:
	# Endless mode awards NO gold to keep the upgrade economy balanced.
	if _level_cfg != null and _level_cfg.is_endless:
		return

	var gained := maxi(1, int(round(float(raw_amount) * _gold_mult * _perk_gold_mult)))
	run_gold += gained
	run_gold_changed.emit(run_gold)
	if _missions != null:
		_missions.record_event("collect_gold", gained)
	if popup_pos != Vector3.ZERO:
		FloatingPopup.spawn(self, popup_pos, "+%d zł" % gained, Color(1.0, 0.86, 0.22, 1.0), 74)
	if _audio != null:
		_audio.play("gold", -8.0, 0.10, 45)


func _trigger_aoe_explosion(center: Vector3, radius: float, splash_damage: float, depth: int = 0) -> void:
	if zombie_pool == null or depth > 3:
		return

	FloatingPopup.spawn(self, center, "BOOM!", Color(1.0, 0.48, 0.16, 1.0), 92)
	if _audio != null:
		_audio.play("explosion", -4.0, 0.08, 55)
		_audio.vibrate(45)
	if _camera != null:
		_camera.add_shake(0.42)

	var zombies := zombie_pool.get_active_nodes()
	var r_sq := radius * radius
	for zi in range(zombies.size()):
		var other := zombies[zi] as ZombieUnit
		if other == null or not other.is_alive:
			continue
		var dx := other.position.x - center.x
		var dz := other.position.z - center.z
		if (dx * dx + dz * dz) <= r_sq:
			var killed := other.apply_damage(splash_damage)
			if killed:
				_handle_zombie_killed(other, depth + 1)


func _handle_zombie_killed(zombie: ZombieUnit, explosion_depth: int = 0) -> void:
	total_kills += 1
	enemies_cleared_total += 1
	kill_count_changed.emit(total_kills)
	if _missions != null:
		_missions.record_event("kill_zombies", 1)

	if fever_timer <= 0.0:
		adrenaline = minf(100.0, adrenaline + 8.5)
		if adrenaline >= 100.0:
			adrenaline = 0.0
			fever_timer = 5.0
			FloatingPopup.spawn(self, Vector3(0.0, 2.2, -4.0), "GORĄCZKA OGNIA!", Color(1.0, 0.85, 0.18, 1.0), 108)
			if _audio != null:
				_audio.play("powerup", -2.0, 0.15, 60)

	if zombie.zombie_type == ZombieUnit.ZombieType.EXPLODER:
		var splash := 12.0 * (_level_cfg.difficulty if _level_cfg != null else 1.0)
		_trigger_aoe_explosion(zombie.position, 4.2, splash, explosion_depth)
	elif zombie.zombie_type == ZombieUnit.ZombieType.BOSS:
		boss_killed = true
		is_boss_dueling = false
		active_boss = null
		_clear_lane_hazards()
		_add_run_gold(25, zombie.position)
		FloatingPopup.spawn(self, zombie.position, "BOSS POKONANY!", Color(0.32, 1.0, 0.56, 1.0), 108)
		if _audio != null:
			_audio.play("explosion", -2.0, 0.05, 60)
			_audio.vibrate(100)
		if _camera != null:
			_camera.add_shake(0.7)
		boss_defeated.emit()
	elif _audio != null:
		_audio.play("zombie_death", -10.0, 0.14, 50)


func _resolve_bullet_collisions() -> void:
	if bullet_pool == null:
		return

	var bullets := bullet_pool.get_active_nodes()
	if bullets.is_empty():
		return

	var zombies := zombie_pool.get_active_nodes() if zombie_pool != null else []
	var has_living_zombies := false
	if not zombies.is_empty():
		if _z_buckets.is_empty():
			for _i in range(Z_BUCKET_COUNT):
				_z_buckets.append([])
		else:
			for b in _z_buckets:
				b.clear()

		for zi in range(zombies.size()):
			var z_node := zombies[zi] as ZombieUnit
			if z_node != null and z_node.is_alive:
				var b_idx := clampi(int((z_node.position.z - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
				_z_buckets[b_idx].append(z_node)
				has_living_zombies = true

	var bi := bullets.size() - 1
	while bi >= 0:
		var bullet := bullets[bi] as Bullet
		bi -= 1
		if bullet == null or not bullet.is_active:
			continue

		var bx := bullet.position.x
		var bz := bullet.position.z
		var br := bullet.hit_radius
		var hit_and_stopped := false

		# 1. Bullets vs Living Zombies (Z-bucketed broadphase + non-piercing fast path)
		if has_living_zombies:
			var check_pierce_history := not bullet.hit_targets.is_empty()
			var b_min := clampi(int((bz - 2.5 - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
			var b_max := clampi(int((bz + 2.5 - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)

			for b_idx in range(b_min, b_max + 1):
				var bucket: Array = _z_buckets[b_idx]
				for zi in range(bucket.size()):
					var zombie := bucket[zi] as ZombieUnit
					if not zombie.is_alive:
						continue

					var dz := bz - zombie.position.z
					var cr := br + zombie.hit_radius
					if absf(dz) > cr:
						continue
					var dx := bx - zombie.position.x
					if absf(dx) > cr:
						continue

					var zid := 0
					if check_pierce_history:
						zid = zombie.get_instance_id()
						if bullet.hit_targets.has(zid):
							continue

					if (dx * dx + dz * dz) <= (cr * cr):
						if bullet.pierce_remaining > 0:
							if zid == 0:
								zid = zombie.get_instance_id()
							bullet.hit_targets.append(zid)
							check_pierce_history = true

						var killed := zombie.apply_damage(bullet.damage)
						if bullet.is_explosive:
							_trigger_aoe_explosion(zombie.position, 3.6, bullet.damage * 0.85, 0)
						if killed:
							_handle_zombie_killed(zombie, 0)
						elif _audio != null:
							_audio.play("zombie_hit", -14.0, 0.12, 60)

						if bullet.pierce_remaining > 0:
							bullet.pierce_remaining -= 1
						else:
							bullet.deactivate()
							hit_and_stopped = true
							break
				if hit_and_stopped:
					break

		if hit_and_stopped or _spawner == null:
			continue

		# 2. Bullets vs Approaching Recruitable Giant Pedestals (any lane!)
		for giant in _spawner.giants:
			if not is_instance_valid(giant) or giant.is_recruited:
				continue
			var dz := bz - giant.position.z
			if absf(dz) > 1.8:
				continue
			var dx := bx - giant.position.x
			var cr := br + giant.hit_radius
			if (dx * dx + dz * dz) <= (cr * cr):
				giant.add_charge(1)
				bullet.deactivate()
				hit_and_stopped = true
				break

		if hit_and_stopped:
			continue

		# 3. Bullets vs Shootable Modifier Gates (Red -> Blue flip!)
		for gate in _spawner.gates:
			if not is_instance_valid(gate) or gate.consumed or not gate.shootable:
				continue
			if absf(bz - gate.position.z) <= 0.75 and absf(bx - gate.position.x) <= gate.gate_half_width:
				var was_negative := not gate.is_positive()
				gate.on_bullet_hit()
				if was_negative and gate.is_positive():
					FloatingPopup.spawn(self, gate.position, "PRZEŁĄCZONO!", Color(0.35, 0.85, 1.0, 1.0), 82)
					if _missions != null:
						_missions.record_event("flip_red_gates", 1)
				bullet.deactivate()
				hit_and_stopped = true
				break

		if hit_and_stopped:
			continue

		# 4. Bullets vs Destructible Barricades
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
				hit_and_stopped = true
				break

		if hit_and_stopped:
			continue

		# 5. Bullets vs Explosive Barrels
		for barrel in _spawner.barrels:
			if not is_instance_valid(barrel) or not barrel.is_alive:
				continue
			var dz := bz - barrel.position.z
			if absf(dz) > 1.4:
				continue
			var dx := bx - barrel.position.x
			var cr := br + barrel.hit_radius
			if (dx * dx + dz * dz) <= (cr * cr):
				var exploded := barrel.apply_damage(bullet.damage)
				bullet.deactivate()
				if exploded:
					_trigger_aoe_explosion(barrel.position, barrel.blast_radius, barrel.blast_damage, 0)
					barrel.queue_free()
				break


func _resolve_lane_object_interactions(delta: float) -> void:
	if _spawner == null or _squad == null:
		return

	var sx := _squad.position.x
	var sz := _squad.position.z
	var squad_half_w := _squad.formation.get_half_width()

	# 1. Gold Ore Pickups
	for gold in _spawner.golds:
		if not is_instance_valid(gold) or gold.collected:
			continue
		var dx := sx - gold.position.x
		var dz := sz - gold.position.z
		var dist_sq := dx * dx + dz * dz
		var magnet_r := gold.magnet_radius + squad_half_w + _perk_magnet_bonus
		if dist_sq <= magnet_r * magnet_r:
			gold.position.x = lerpf(gold.position.x, sx, 1.0 - exp(-10.0 * delta))
			gold.position.z = lerpf(gold.position.z, sz, 1.0 - exp(-10.0 * delta))
		var collect_r := gold.collect_radius + squad_half_w * 0.7
		if dist_sq <= collect_r * collect_r:
			gold.collected = true
			_add_run_gold(gold.gold_amount, gold.position)
			gold.queue_free()

	# 2. Power-Up Supply Crates
	for crate in _spawner.powerups:
		if not is_instance_valid(crate) or crate.collected:
			continue
		if absf(crate.position.z - sz) <= 1.25 and absf(sx - crate.position.x) <= (crate.collect_radius + squad_half_w * 0.7):
			crate.collected = true
			_apply_powerup(crate)
			crate.queue_free()

	# 3. Modifier Gates
	for gate in _spawner.gates:
		if not is_instance_valid(gate) or gate.consumed:
			continue
		if absf(gate.position.z - sz) <= 0.85:
			var overlap_x := absf(sx - gate.position.x) <= (gate.gate_half_width + squad_half_w * 0.65)
			if overlap_x:
				gate.consumed = true
				_apply_gate_effect(gate)
				gate.queue_free()

	# 4. Giant Pedestal Gold Auto-Recruitment (non-Endless)
	for giant in _spawner.giants:
		if not is_instance_valid(giant) or giant.is_recruited:
			continue
		if absf(giant.position.z - sz) <= 2.4 and absf(sx - giant.position.x) <= (2.1 + squad_half_w):
			var spent := giant.try_recruit_with_gold(run_gold)
			if spent > 0:
				run_gold -= spent
				run_gold_changed.emit(run_gold)

	# 5. Destructible Barricades colliding with squad
	for bar in _spawner.barricades:
		if not is_instance_valid(bar) or not bar.is_intact:
			continue
		if absf(bar.position.z - sz) <= 1.05 and absf(sx - bar.position.x) <= (bar.hit_radius + squad_half_w * 0.7):
			bar.break_barricade(false)
			_apply_squad_loss(2, bar.position)
			if _audio != null:
				_audio.play("gate_bad", -6.0, 0.08, 80)
				_audio.vibrate(50)
			if _camera != null:
				_camera.add_shake(0.32)
			if _squad.formation.get_soldier_count() <= 0:
				_trigger_game_over()
				return

	# 6. Explosive Barrels colliding with squad
	for barrel in _spawner.barrels:
		if not is_instance_valid(barrel) or not barrel.is_alive:
			continue
		if absf(barrel.position.z - sz) <= 1.0 and absf(sx - barrel.position.x) <= (barrel.hit_radius + squad_half_w * 0.65):
			barrel.is_alive = false
			_trigger_aoe_explosion(barrel.position, barrel.blast_radius, barrel.blast_damage, 0)
			_apply_squad_loss(1, barrel.position)
			barrel.queue_free()
			if _squad.formation.get_soldier_count() <= 0:
				_trigger_game_over()
				return

	# 7. 3-Lane Upgrade Perk Tokens (pick 1 of 3, consumes entire row)
	for tok in _spawner.perk_tokens:
		if not is_instance_valid(tok) or tok.collected:
			continue
		if absf(tok.position.z - sz) <= 1.25 and absf(sx - tok.position.x) <= (tok.collect_radius + squad_half_w * 0.7):
			var chosen_row := tok.row_id
			var chosen_perk := tok.perk_id
			for other_tok in _spawner.perk_tokens:
				if is_instance_valid(other_tok) and other_tok.row_id == chosen_row:
					other_tok.collected = true
					other_tok.queue_free()
			apply_perk(chosen_perk)
			break


func _apply_powerup(crate: PowerUpCrate) -> void:
	match crate.powerup_type:
		PowerUpCrate.PowerUpType.TRIPLE_SHOT:
			triple_shot_timer = 8.0
		PowerUpCrate.PowerUpType.PIERCING:
			piercing_timer = 8.0
		PowerUpCrate.PowerUpType.SHIELD:
			shield_charges = mini(4, shield_charges + 2)
			if _squad != null and _squad.formation != null:
				_squad.formation.set_shield_active(shield_charges > 0)

	FloatingPopup.spawn(self, crate.position, crate.get_display_name(), Color(0.35, 0.96, 1.0, 1.0), 90)
	if _missions != null:
		_missions.record_event("collect_powerups", 1)
	if _audio != null:
		_audio.play("powerup", -4.0, 0.05, 50)
		_audio.vibrate(30)


func _apply_gate_effect(gate: ModifierGate) -> void:
	var good := gate.is_positive()
	match gate.gate_type:
		ModifierGate.GateType.ADD_SOLDIERS:
			if gate.value > 0:
				_squad.formation.add_soldiers(gate.value)
				FloatingPopup.spawn(self, gate.position, "+%d" % gate.value, Color(0.32, 0.96, 0.56, 1.0), 96)
			elif gate.value < 0:
				_apply_squad_loss(absi(gate.value), gate.position)
				FloatingPopup.spawn(self, gate.position, "%d" % gate.value, Color(1.0, 0.35, 0.38, 1.0), 96)
		ModifierGate.GateType.MULTIPLY_SOLDIERS:
			var cur := _squad.formation.get_soldier_count()
			_squad.formation.set_soldier_count(cur * gate.value)
			FloatingPopup.spawn(self, gate.position, "x%d!" % gate.value, Color(0.25, 0.95, 0.72, 1.0), 104)
		ModifierGate.GateType.FIRE_RATE_BOOST:
			_fire_rate_mult = minf(2.6, _fire_rate_mult + float(gate.value) / 100.0)
			FloatingPopup.spawn(self, gate.position, "+%d%% OGIEŃ!" % gate.value, Color(1.0, 0.82, 0.22, 1.0), 90)

	if _audio != null:
		_audio.play("gate_good" if good else "gate_bad", -5.0, 0.06, 50)

	if _squad.formation.get_soldier_count() <= 0:
		_trigger_game_over()


func _apply_squad_loss(amount: int, hit_pos: Vector3) -> void:
	var remaining := amount
	while remaining > 0 and shield_charges > 0:
		shield_charges -= 1
		remaining -= 1
		FloatingPopup.spawn(self, hit_pos, "TARCZA!", Color(0.32, 0.96, 0.56, 1.0), 82)

	if _squad != null and _squad.formation != null:
		_squad.formation.set_shield_active(shield_charges > 0)

	if remaining <= 0:
		return

	var road_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED
	for i in range(mini(remaining, 3)):
		FloatingPopup.spawn_soldier_corpse(self, hit_pos + Vector3(randf_range(-0.4, 0.4), 0.0, 0.0), road_speed)

	_squad.formation.remove_soldiers(remaining)
	squad_damaged.emit()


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

		if absf(zombie.position.z - squad_z) > (4.5 + zombie.hit_radius):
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
				var loss := 1
				if zombie.zombie_type == ZombieUnit.ZombieType.EXPLODER:
					loss = 2
					_trigger_aoe_explosion(zombie.position, 4.2, 10.0, 0)
					zombie.kill()
					enemies_cleared_total += 1
				elif zombie.zombie_type == ZombieUnit.ZombieType.BOSS:
					if not zombie.is_boss_dueling:
						zombie.start_boss_duel()
					break
				else:
					zombie.kill()
					enemies_cleared_total += 1

				_apply_squad_loss(loss, spos)
				if _squad.formation.get_soldier_count() <= 0:
					_trigger_game_over()
					return
				break


func _trigger_game_over() -> void:
	is_combat_active = false
	is_spawning_enabled = false
	if _spawner != null:
		_spawner.stop_run()
	game_over.emit(total_kills, current_wave, run_gold)
