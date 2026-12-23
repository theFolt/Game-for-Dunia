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
signal weapon_swap_offered(new_weapon_id: int)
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
const MAX_ALIVE_ZOMBIES: int = 54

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
var gold_magnet_timer: float = 0.0

# Mini-Boss & Boss Rush state
var active_boss: ZombieUnit = null
var boss_already_spawned: bool = false
var boss_killed: bool = false
var is_boss_dueling: bool = false
var boss_rush_wave: int = 0
var _boss_rush_respawn_timer: float = -1.0

var _squad: SquadController
var _highway: InfiniteHighway
var _spawner: LaneObjectSpawner
var _audio: AudioManager
var _camera: CameraController
var _missions: MissionManager
var _save_manager: SaveManager = null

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

# Specialist & lane hazard/boost run modifiers
var _specialist_range_mult: float = 1.0
var _specialist_structure_dmg_mult: float = 1.0
var _slow_timer: float = 0.0
var _boost_timer: float = 0.0

var _lane_hazards: Array[Dictionary] = []
var _spitter_hazard_cooldown: float = 0.0
var _hazard_mesh: PlaneMesh
var _hazard_mat: StandardMaterial3D

var _fire_timer: float = 0.0
var _spawn_timer: float = 0.6
var _wave_timer: float = 0.0
var _aoe_fx_cooldown: float = 0.0
var _aoe_calls_this_frame: int = 0

const Z_BUCKET_MIN: float = -96.0
const Z_BUCKET_SIZE: float = 12.0
const Z_BUCKET_COUNT: int = 10
var _z_buckets: Array[Array] = []
var _has_living_zombies_cache: bool = false
var _alive_enemy_count_cache: int = 0
var _soldier_pos_cache: Array[Vector3] = []

static var _SINGLE_DIR: Array[Vector3] = [Vector3.FORWARD]
static var _TRIPLE_DIRS_SHOTGUN: Array[Vector3] = [
	Vector3(-0.14, 0.0, -1.0).normalized(),
	Vector3.FORWARD,
	Vector3(0.14, 0.0, -1.0).normalized(),
]
static var _TRIPLE_DIRS_NORMAL: Array[Vector3] = [
	Vector3(-0.16, 0.0, -1.0).normalized(),
	Vector3.FORWARD,
	Vector3(0.16, 0.0, -1.0).normalized(),
]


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
	_weapon_type = 0 if weapon_type == 3 else clampi(weapon_type, 0, 5)

	_perk_damage_mult = 1.0
	_perk_fire_rate_mult = 1.0
	_perk_pierce_bonus = 0
	_perk_gold_mult = 1.0
	_perk_magnet_bonus = 0.0
	_specialist_range_mult = 1.0
	_specialist_structure_dmg_mult = 1.0
	_slow_timer = 0.0
	_boost_timer = 0.0

	if _save_manager == null and get_tree() != null and get_tree().root != null:
		_save_manager = get_tree().root.find_child("SaveManager", true, false) as SaveManager

	triple_shot_timer = 0.0
	piercing_timer = 0.0
	shield_charges = 0
	adrenaline = 0.0
	fever_timer = 0.0
	gold_magnet_timer = 0.0
	active_boss = null
	boss_already_spawned = false
	boss_killed = false
	is_boss_dueling = false
	boss_rush_wave = 1 if (_level_cfg != null and _level_cfg.get("is_boss_rush") == true) else 0
	_boss_rush_respawn_timer = 0.8 if boss_rush_wave > 0 else -1.0
	_spitter_hazard_cooldown = 0.0
	_clear_lane_hazards()
	if _squad != null and _squad.formation != null:
		for s in _squad.formation.get_soldiers():
			if is_instance_valid(s):
				s.is_stationary = false

	if bullet_pool != null:
		bullet_pool.release_all()
	if zombie_pool != null:
		zombie_pool.release_all()
	_alive_enemy_count_cache = 0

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
	is_spawning_enabled = (boss_rush_wave == 0)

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


func set_weapon_type(weapon_type: int) -> void:
	_weapon_type = 0 if weapon_type == 3 else clampi(weapon_type, 0, 5)


func get_weapon_type() -> int:
	return _weapon_type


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
		_alive_enemy_count_cache = 0


func get_alive_enemy_count() -> int:
	if zombie_pool == null:
		return 0
	return _alive_enemy_count_cache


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
	var boss_diff := _level_cfg.difficulty * (1.0 + float(maxi(0, boss_rush_wave - 1)) * 0.25)
	if _level_cfg.is_endless:
		var end_scale := 1.0 + float(current_wave - 1) * 0.16
		if current_wave > 8:
			end_scale *= pow(1.13, float(current_wave - 8))
		boss_diff = _level_cfg.difficulty * minf(1000000.0, end_scale)
	boss.activate(zombie_pool, ZombieUnit.ZombieType.BOSS, spawn_pos, boss_diff, scroll_speed)
	_register_spawned_zombie(boss)
	var v_idx := ((boss_rush_wave - 1) % 5) if boss_rush_wave > 0 else (((maxi(1, current_wave / 5) - 1) % 5) if _level_cfg.is_endless else (maxi(0, (_level_cfg.level_id / 5) - 1) % 5))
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
	_alive_enemy_count_cache += 1
	if not zombie.despawned.is_connected(_on_zombie_despawned):
		zombie.despawned.connect(_on_zombie_despawned)
	if not zombie.spitter_attack.is_connected(_on_spitter_attack):
		zombie.spitter_attack.connect(_on_spitter_attack)
	if not zombie.carrier_died.is_connected(_on_carrier_died):
		zombie.carrier_died.connect(_on_carrier_died)


func _on_spitter_attack(lane: int) -> void:
	if not is_combat_active or _spitter_hazard_cooldown > 0.0:
		return
	if _lane_hazards.size() >= 1:
		return
	_spitter_hazard_cooldown = 2.8
	_spawn_lane_hazard(clampi(lane, 0, 2) as HighwayConfig.Lane, 1.55)


func _on_carrier_died(pos: Vector3) -> void:
	if not is_combat_active or zombie_pool == null or _level_cfg == null:
		return
	var scroll_speed := 0.0 if is_boss_dueling else (_highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED)
	for offset_x in [-0.65, 0.65]:
		var node := zombie_pool.acquire()
		if node == null or not (node is ZombieUnit):
			break
		var runner := node as ZombieUnit
		var rx := clampf(pos.x + offset_x, -HighwayConfig.PLAYABLE_HALF_WIDTH + 0.35, HighwayConfig.PLAYABLE_HALF_WIDTH - 0.35)
		runner.activate(zombie_pool, ZombieUnit.ZombieType.RUNNER, Vector3(rx, 0.0, pos.z), _level_cfg.difficulty * 0.65, scroll_speed)
		_register_spawned_zombie(runner)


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
		ZombieUnit.BossVariant.ICE_GOLEM:
			_slow_timer = 3.2
			FloatingPopup.spawn(self, Vector3(0.0, 2.8, -3.5), "LODOWY MRÓZ! SPOWOLNIENIE", Color(0.55, 0.92, 1.0, 1.0), 88)
			for i in range(zone_count):
				_spawn_lane_hazard(lanes[i] as HighwayConfig.Lane, 1.30)
		ZombieUnit.BossVariant.BULLDOZER:
			FloatingPopup.spawn(self, Vector3(0.0, 2.8, -3.5), "TARAN BULDOŻERA!", Color(1.0, 0.62, 0.14, 1.0), 92)
			for i in range(zone_count):
				_spawn_lane_hazard(lanes[i] as HighwayConfig.Lane, 1.05)
		_:
			FloatingPopup.spawn(self, Vector3(0.0, 2.8, -3.5), "UWAGA NA PAS!", Color(1.0, 0.28, 0.22, 1.0), 88)
			for i in range(zone_count):
				_spawn_lane_hazard(lanes[i] as HighwayConfig.Lane, 1.25)


func _spawn_lane_hazard(lane: HighwayConfig.Lane, duration: float) -> void:
	if _lane_hazards.size() >= 2:
		return
	var lane_x := HighwayConfig.get_lane_center_x(lane)
	for existing in _lane_hazards:
		if absf(float(existing.get("lane_x", 999.0)) - lane_x) < 0.5:
			return

	if _hazard_mesh == null:
		_hazard_mesh = PlaneMesh.new()
		_hazard_mesh.size = Vector2(3.35, 7.6)
		_hazard_mat = StandardMaterial3D.new()
		_hazard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hazard_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hazard_mat.albedo_color = Color(1.0, 0.14, 0.12, 0.45)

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
	var is_endless := _level_cfg != null and _level_cfg.is_endless
	match perk_id:
		0:
			if is_endless:
				_perk_damage_mult *= 1.22
				FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+22% OBRAŻEŃ!", Color(1.0, 0.45, 0.25, 1.0), 96)
			else:
				_perk_damage_mult *= 1.35
				FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+35% OBRAŻEŃ!", Color(1.0, 0.45, 0.25, 1.0), 96)
		1:
			if is_endless:
				_perk_fire_rate_mult *= 1.15
				FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+15% SZYBKOSTRZ.!", Color(0.35, 0.92, 1.0, 1.0), 96)
			else:
				_perk_fire_rate_mult *= 1.25
				FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+25% SZYBKOSTRZ.!", Color(0.35, 0.92, 1.0, 1.0), 96)
		2:
			if _perk_pierce_bonus >= 4:
				_perk_damage_mult *= 1.15
				FloatingPopup.spawn(self, Vector3(0.0, 2.0, -2.0), "+15% OBRAŻEŃ!", Color(1.0, 0.45, 0.25, 1.0), 96)
			else:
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
	if gold_magnet_timer > 0.0:
		gold_magnet_timer = maxf(0.0, gold_magnet_timer - delta)
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
	if _boost_timer > 0.0:
		_boost_timer = maxf(0.0, _boost_timer - delta)
	_aoe_calls_this_frame = 0
	if _aoe_fx_cooldown > 0.0:
		_aoe_fx_cooldown = maxf(0.0, _aoe_fx_cooldown - delta)
	if _spitter_hazard_cooldown > 0.0:
		_spitter_hazard_cooldown = maxf(0.0, _spitter_hazard_cooldown - delta)
	if _boss_rush_respawn_timer > 0.0:
		_boss_rush_respawn_timer -= delta
		if _boss_rush_respawn_timer <= 0.0:
			_boss_rush_respawn_timer = -1.0
			boss_already_spawned = false
			spawn_mini_boss()
	_update_lane_hazards(delta)

	if is_spawning_enabled:
		_update_wave_progression(delta)
		_update_zombie_spawner(delta)

	_update_auto_fire(delta)
	_update_giant_squad_fire(delta)
	_rebuild_z_buckets()
	_resolve_bullet_collisions()
	_resolve_lane_object_interactions(delta)
	_resolve_squad_zombie_collisions()


func _update_wave_progression(delta: float) -> void:
	_wave_timer += delta
	if _wave_timer >= wave_duration:
		_wave_timer -= wave_duration
		current_wave += 1
		wave_changed.emit(current_wave)
		if _level_cfg != null and _level_cfg.is_endless:
			if _highway != null and not is_boss_dueling:
				_highway.scroll_speed = minf(11.5, 7.5 + float(current_wave - 1) * 0.12)
			if current_wave % 5 == 0 and not is_boss_dueling and active_boss == null:
				boss_already_spawned = false
				spawn_mini_boss()


func _update_zombie_spawner(delta: float) -> void:
	if zombie_pool == null or _level_cfg == null:
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	if get_alive_enemy_count() >= MAX_ALIVE_ZOMBIES:
		_spawn_timer = 0.35
		return

	var interval := maxf(min_spawn_interval, _level_cfg.base_spawn_interval - float(current_wave - 1) * 0.09)
	_spawn_timer = interval * randf_range(0.85, 1.15)
	_spawn_zombie_pack()


func _spawn_zombie_pack() -> void:
	if get_alive_enemy_count() >= MAX_ALIVE_ZOMBIES:
		return
	var pack_size := mini(9, 2 + int(floor(float(current_wave) * 0.7)) + int(floor(_level_cfg.difficulty * 0.8)) + randi_range(0, 1))
	var hp_mult := _level_cfg.difficulty * (1.0 + float(current_wave - 1) * 0.10)
	if _level_cfg.is_endless:
		var base_scale := 1.0 + float(current_wave - 1) * 0.16
		if current_wave > 8:
			base_scale *= pow(1.13, float(current_wave - 8))
		hp_mult = _level_cfg.difficulty * minf(1000000.0, base_scale)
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
	var exploder_chance := minf(0.16, 0.09 + float(lvl - 4) * 0.004)
	var shield_chance := 0.10 if lvl >= 3 else 0.0
	var spitter_chance := 0.05 if lvl >= 5 else 0.0
	var carrier_chance := 0.08 if (lvl >= 7 or (_level_cfg != null and _level_cfg.is_endless and current_wave >= 4)) else 0.0

	var acc := tank_chance
	if roll < acc:
		return ZombieUnit.ZombieType.TANK
	acc += exploder_chance
	if roll < acc:
		return ZombieUnit.ZombieType.EXPLODER
	acc += shield_chance
	if roll < acc:
		return ZombieUnit.ZombieType.SHIELD
	acc += spitter_chance
	if roll < acc:
		return ZombieUnit.ZombieType.SPITTER
	acc += carrier_chance
	if roll < acc:
		return ZombieUnit.ZombieType.CARRIER
	acc += 0.24
	if roll < acc:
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
	var slow_rate := 0.65 if _slow_timer > 0.0 else 1.0
	var boost_rate := 1.35 if _boost_timer > 0.0 else 1.0
	var weapon_rate := 1.0
	var weapon_range_mult := 1.0
	var weapon_dmg_mult := 1.0
	var weapon_pierce := 0
	var weapon_bypass_shield := false
	var weapon_explosive := false
	var weapon_splash_radius := 3.6
	var weapon_splash_mult := 0.0
	var weapon_chains := 0
	var weapon_chain_mult := 0.0
	var is_shotgun := (_weapon_type == 1)
	var is_minigun := (_weapon_type == 5)

	match _weapon_type:
		1: # Strzelba: 3 pellets x 0.36 dmg, 0.78x range, 0.85x fire rate
			weapon_rate = 0.85
			weapon_range_mult = 0.78
			weapon_dmg_mult = 0.36
		2: # Laser: pierces up to 3 enemies & bypasses SHIELD, 0.65x dmg, 0.88x fire rate
			weapon_rate = 0.88
			weapon_range_mult = 1.0
			weapon_dmg_mult = 0.65
			weapon_pierce = 2
			weapon_bypass_shield = true
		3: # Granatnik: 0.48x fire rate, 1.15x direct dmg + 2.6m AoE splash (0.60x dmg, bypasses SHIELD)
			weapon_rate = 0.48
			weapon_range_mult = 1.0
			weapon_dmg_mult = 1.15
			weapon_explosive = true
			weapon_splash_radius = 2.6
			weapon_splash_mult = 0.60
			weapon_bypass_shield = true
		4: # Łuk Elektryczny: 0.70x dmg, 0.90x fire rate, chains to 2 nearby enemies for 0.50x dmg, bypasses SHIELD
			weapon_rate = 0.90
			weapon_range_mult = 1.0
			weapon_dmg_mult = 0.70
			weapon_chains = 2
			weapon_chain_mult = 0.50
			weapon_bypass_shield = true
		5: # Minigun: 1.70x fire rate, 0.54x dmg, slight horizontal spread
			weapon_rate = 1.70
			weapon_range_mult = 1.0
			weapon_dmg_mult = 0.54
		_: # 0 Karabin: baseline
			weapon_rate = 1.0
			weapon_range_mult = 1.0
			weapon_dmg_mult = 1.0

	_fire_timer = maxf(0.055, base_fire_interval / (_fire_rate_mult * _perk_fire_rate_mult * fever_rate * weapon_rate * slow_rate * boost_rate))

	var is_triple := triple_shot_timer > 0.0 or is_shotgun
	var pierce_cnt := (2 if piercing_timer > 0.0 else 0) + _perk_pierce_bonus + weapon_pierce
	var cap := (max_bullets_per_volley / 2) if is_triple else max_bullets_per_volley
	var shots := mini(count, maxi(1, cap))
	var base_shot_dmg := base_bullet_damage * _get_total_damage_mult() * (float(count) / float(shots))
	var damage_per_shot := base_shot_dmg * weapon_dmg_mult
	var splash_dmg := base_shot_dmg * weapon_splash_mult if weapon_explosive else -1.0
	var chain_dmg := base_shot_dmg * weapon_chain_mult if weapon_chains > 0 else 0.0
	var step := float(count) / float(shots)
	var max_z := _squad.global_position.z - (_shoot_range * _specialist_range_mult * weapon_range_mult)
	var is_fever := fever_timer > 0.0

	var spread_dirs: Array[Vector3] = _SINGLE_DIR
	if is_triple:
		spread_dirs = _TRIPLE_DIRS_SHOTGUN if is_shotgun else _TRIPLE_DIRS_NORMAL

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
			var final_dir := dir
			if is_minigun:
				final_dir = Vector3(dir.x + randf_range(-0.08, 0.08), 0.0, dir.z).normalized()
			bullet.activate(
				bullet_pool,
				Vector3(pos.x, bullet_muzzle_height, pos.z + bullet_muzzle_forward_z),
				damage_per_shot,
				final_dir,
				false,
				pierce_cnt,
				weapon_explosive,
				max_z,
				is_fever,
				weapon_bypass_shield,
				weapon_splash_radius,
				splash_dmg,
				weapon_chains,
				chain_dmg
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


func apply_specialist(specialist_id: int) -> void:
	match specialist_id:
		0: # Medic: +1 shield charge
			shield_charges = mini(4, shield_charges + 1)
			if _squad != null and _squad.formation != null:
				_squad.formation.set_shield_active(shield_charges > 0)
			FloatingPopup.spawn(self, Vector3(0.0, 2.1, -2.0), "MEDYK: +1 TARCZA!", Color(0.35, 1.0, 0.65, 1.0), 94)
		1: # Sapper: 2x barrel/barricade dmg for run
			_specialist_structure_dmg_mult = 2.0
			FloatingPopup.spawn(self, Vector3(0.0, 2.1, -2.0), "SAPER: 2x DMG BARIER!", Color(1.0, 0.72, 0.25, 1.0), 94)
		2: # Scout: +25% shoot range for run
			_specialist_range_mult = 1.25
			FloatingPopup.spawn(self, Vector3(0.0, 2.1, -2.0), "ZWIADOWCA: +25% ZASIĘG!", Color(0.35, 0.88, 1.0, 1.0), 94)
	if _audio != null:
		_audio.play("powerup", -3.0, 0.08, 50)


func _trigger_aoe_explosion(center: Vector3, radius: float, splash_damage: float, depth: int = 0, bypass_shield: bool = false) -> void:
	if zombie_pool == null or depth > 3 or _z_buckets.is_empty():
		return
	if _aoe_calls_this_frame >= 6:
		return
	_aoe_calls_this_frame += 1

	if _aoe_fx_cooldown <= 0.0:
		_aoe_fx_cooldown = 0.12
		FloatingPopup.spawn(self, center, "BOOM!", Color(1.0, 0.48, 0.16, 1.0), 92)
		if _audio != null:
			_audio.play("explosion", -4.0, 0.08, 70)
			_audio.vibrate(45, 140)
		if _camera != null:
			_camera.add_shake(0.38)

	var r_sq := radius * radius
	var b_min := clampi(int((center.z - radius - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
	var b_max := clampi(int((center.z + radius - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
	for b_idx in range(b_min, b_max + 1):
		var bucket: Array = _z_buckets[b_idx]
		for zi in range(bucket.size()):
			var other := bucket[zi] as ZombieUnit
			if other == null or not other.is_alive:
				continue
			var dx := other.position.x - center.x
			var dz := other.position.z - center.z
			if (dx * dx + dz * dz) <= r_sq:
				var killed := other.apply_damage(splash_damage, bypass_shield)
				if killed:
					_handle_zombie_killed(other, depth + 1)


func _trigger_chain_lightning(origin_zombie: ZombieUnit, center: Vector3, max_chains: int, chain_dmg: float, bypass_shield: bool = true) -> void:
	if zombie_pool == null or max_chains <= 0 or chain_dmg <= 0.0 or _z_buckets.is_empty():
		return

	var k := mini(max_chains, 3)
	var best_z0: ZombieUnit = null
	var best_z1: ZombieUnit = null
	var best_z2: ZombieUnit = null
	var best_d0 := INF
	var best_d1 := INF
	var best_d2 := INF

	var max_r := 6.5
	var max_r_sq := max_r * max_r
	var b_min := clampi(int((center.z - max_r - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
	var b_max := clampi(int((center.z + max_r - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
	for b_idx in range(b_min, b_max + 1):
		var bucket: Array = _z_buckets[b_idx]
		for zi in range(bucket.size()):
			var other := bucket[zi] as ZombieUnit
			if other == null or not other.is_alive or other == origin_zombie:
				continue
			var dx := other.position.x - center.x
			var dz := other.position.z - center.z
			var d_sq := dx * dx + dz * dz
			if d_sq > max_r_sq:
				continue
			if d_sq < best_d0:
				best_d2 = best_d1
				best_z2 = best_z1
				best_d1 = best_d0
				best_z1 = best_z0
				best_d0 = d_sq
				best_z0 = other
			elif d_sq < best_d1:
				best_d2 = best_d1
				best_z2 = best_z1
				best_d1 = d_sq
				best_z1 = other
			elif d_sq < best_d2:
				best_d2 = d_sq
				best_z2 = other

	for ci in range(k):
		var target: ZombieUnit = best_z0 if ci == 0 else (best_z1 if ci == 1 else best_z2)
		if target == null or not target.is_alive:
			continue
		FloatingPopup.spawn(self, target.position + Vector3(0.0, 1.1, 0.0), "⚡", Color(0.55, 0.85, 1.0, 1.0), 72)
		var killed := target.apply_damage(chain_dmg, bypass_shield)
		if killed:
			_handle_zombie_killed(target, 0)


func _get_bestiary_key(zombie: ZombieUnit) -> String:
	match zombie.zombie_type:
		ZombieUnit.ZombieType.BASIC:
			return "basic"
		ZombieUnit.ZombieType.RUNNER:
			return "runner"
		ZombieUnit.ZombieType.TANK:
			return "tank"
		ZombieUnit.ZombieType.EXPLODER:
			return "exploder"
		ZombieUnit.ZombieType.SHIELD:
			return "shield"
		ZombieUnit.ZombieType.SPITTER:
			return "spitter"
		ZombieUnit.ZombieType.CARRIER:
			return "carrier"
		ZombieUnit.ZombieType.BOSS:
			match zombie.boss_variant:
				ZombieUnit.BossVariant.THROWER:
					return "boss_thrower"
				ZombieUnit.BossVariant.NECROMANCER:
					return "boss_necromancer"
				ZombieUnit.BossVariant.ICE_GOLEM:
					return "boss_ice_golem"
				ZombieUnit.BossVariant.BULLDOZER:
					return "boss_bulldozer"
				_:
					return "boss_colossus"
	return "basic"


func _handle_zombie_killed(zombie: ZombieUnit, explosion_depth: int = 0) -> void:
	total_kills += 1
	enemies_cleared_total += 1
	kill_count_changed.emit(total_kills)
	if _missions != null:
		_missions.record_event("kill_zombies", 1)
	if _save_manager != null:
		_save_manager.record_bestiary_kill(_get_bestiary_key(zombie), 1)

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
		is_boss_dueling = false
		active_boss = null
		_clear_lane_hazards()
		if _audio != null:
			_audio.play("explosion", -2.0, 0.05, 60)
			_audio.vibrate(100)
		if _camera != null:
			_camera.add_shake(0.7)

		if _level_cfg != null and _level_cfg.get("is_boss_rush") == true:
			_add_run_gold(25 + boss_rush_wave * 10, zombie.position)
			if _squad != null and _squad.formation != null:
				if _squad.formation.get_soldier_count() < _squad.formation.max_soldiers:
					_squad.formation.add_soldiers(2)
				else:
					shield_charges = mini(4, shield_charges + 1)
					_squad.formation.set_shield_active(true)
				for s in _squad.formation.get_soldiers():
					if is_instance_valid(s):
						s.is_stationary = false
			if _highway != null:
				_highway.is_scrolling = true
				_highway.scroll_speed = _level_cfg.scroll_speed
			boss_rush_wave += 1
			current_wave = boss_rush_wave
			wave_changed.emit(current_wave)
			_boss_rush_respawn_timer = 2.0
			FloatingPopup.spawn(self, zombie.position, "FALA %d POKONANA!" % (boss_rush_wave - 1), Color(0.32, 1.0, 0.56, 1.0), 104)
		elif _level_cfg != null and _level_cfg.is_endless:
			var road_spd := minf(11.5, 7.5 + float(current_wave - 1) * 0.12)
			if _squad != null and _squad.formation != null:
				for s in _squad.formation.get_soldiers():
					if is_instance_valid(s):
						s.is_stationary = false
			if _highway != null:
				_highway.is_scrolling = true
				_highway.scroll_speed = road_spd
			if zombie_pool != null:
				for node in zombie_pool.get_active_nodes():
					var z := node as ZombieUnit
					if z != null and z.is_alive:
						z.scroll_speed_ref = road_spd
			is_spawning_enabled = true
			if _spawner != null:
				_spawner.unfreeze_scrolling(road_spd)
			FloatingPopup.spawn(self, zombie.position, "BOSS POKONANY!", Color(0.32, 1.0, 0.56, 1.0), 108)
			boss_defeated.emit()
		else:
			boss_killed = true
			_add_run_gold(25, zombie.position)
			FloatingPopup.spawn(self, zombie.position, "BOSS POKONANY!", Color(0.32, 1.0, 0.56, 1.0), 108)
			boss_defeated.emit()
	elif _audio != null:
		_audio.play("zombie_death", -10.0, 0.14, 50)


func _rebuild_z_buckets() -> void:
	_has_living_zombies_cache = false
	_alive_enemy_count_cache = 0
	if _z_buckets.is_empty():
		for _i in range(Z_BUCKET_COUNT):
			_z_buckets.append([])
	else:
		for b in _z_buckets:
			b.clear()

	if zombie_pool == null:
		return
	var zombies := zombie_pool.get_active_nodes()
	if zombies.is_empty():
		return

	for zi in range(zombies.size()):
		var z_node := zombies[zi] as ZombieUnit
		if z_node != null and z_node.is_alive:
			var b_idx := clampi(int((z_node.position.z - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
			_z_buckets[b_idx].append(z_node)
			_has_living_zombies_cache = true
			_alive_enemy_count_cache += 1


func _resolve_bullet_collisions() -> void:
	if bullet_pool == null:
		return

	var bullets := bullet_pool.get_active_nodes()
	if bullets.is_empty():
		return

	var has_living_zombies := _has_living_zombies_cache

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

						var killed := zombie.apply_damage(bullet.damage, bullet.bypass_shield)
						if bullet.is_explosive:
							_trigger_aoe_explosion(zombie.position, bullet.splash_radius, bullet.splash_damage, 0, bullet.bypass_shield)
						if bullet.chain_count > 0:
							_trigger_chain_lightning(zombie, zombie.position, bullet.chain_count, bullet.chain_damage, bullet.bypass_shield)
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
				bar.apply_damage(bullet.damage * _specialist_structure_dmg_mult)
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
				var exploded := barrel.apply_damage(bullet.damage * _specialist_structure_dmg_mult)
				bullet.deactivate()
				if exploded:
					_trigger_aoe_explosion(barrel.position, barrel.blast_radius, barrel.blast_damage, 0)
					barrel.queue_free()
				hit_and_stopped = true
				break

		if hit_and_stopped:
			continue

		# 6. Bullets vs Shootable Airdrop Crates
		if _spawner.has_method("resolve_airdrop_bullet_hit"):
			var airdrop_res := _spawner.resolve_airdrop_bullet_hit(bullet.position, br, bullet.damage)
			if bool(airdrop_res.get("hit", false)):
				bullet.deactivate()
				if bool(airdrop_res.get("opened", false)):
					var reward_id := int(airdrop_res.get("reward", 0))
					var crate_node := airdrop_res.get("crate") as Node3D
					var pop_pos := crate_node.position if is_instance_valid(crate_node) else bullet.position
					_apply_airdrop_reward(reward_id, pop_pos)
				hit_and_stopped = true


func _apply_airdrop_reward(reward_id: int, pop_pos: Vector3) -> void:
	match reward_id:
		PowerUpCrate.AirdropReward.GOLD_MAGNET:
			gold_magnet_timer = 10.0
			FloatingPopup.spawn(self, pop_pos, "ZRZUT: MAGNES ZŁOTA!", Color(1.0, 0.86, 0.22, 1.0), 94)
		PowerUpCrate.AirdropReward.FIRE_FEVER:
			fever_timer = 6.0
			FloatingPopup.spawn(self, pop_pos, "ZRZUT: GORĄCZKA OGNIA!", Color(1.0, 0.55, 0.18, 1.0), 94)
		PowerUpCrate.AirdropReward.SHIELD:
			shield_charges = mini(4, shield_charges + 2)
			if _squad != null and _squad.formation != null:
				_squad.formation.set_shield_active(shield_charges > 0)
			FloatingPopup.spawn(self, pop_pos, "ZRZUT: +2 TARCZE!", Color(0.32, 0.96, 0.56, 1.0), 94)
	if _audio != null:
		_audio.play("powerup", -3.0, 0.06, 50)
		_audio.vibrate(35)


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
		if gold_magnet_timer > 0.0:
			magnet_r = maxf(magnet_r, 18.0 + squad_half_w)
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

	# 8. Specialist Tokens (Medic, Sapper, Scout)
	if _spawner.has_method("resolve_squad_specialists"):
		var picked_specs := _spawner.resolve_squad_specialists(sx, sz, squad_half_w)
		for spec_crate in picked_specs:
			apply_specialist(int(spec_crate.specialist_type))

	# 9. Boost Zones (+35% fire rate for 4.5s)
	if _spawner.has_method("resolve_squad_boost_zones"):
		var hit_boosts := _spawner.resolve_squad_boost_zones(sx, sz, squad_half_w)
		if not hit_boosts.is_empty():
			_boost_timer = 4.5
			FloatingPopup.spawn(self, Vector3(sx, 1.9, sz - 0.5), "STREFA MOCY! +35% OGIEŃ", Color(0.25, 0.96, 1.0, 1.0), 86)
			if _audio != null:
				_audio.play("powerup", -5.0, 0.12, 60)

	# 10. Biome Puddles (Toxic, Lava, Ice)
	if _spawner.has_method("resolve_squad_biome_puddles"):
		var hit_puddles := _spawner.resolve_squad_biome_puddles(sx, sz, squad_half_w)
		for puddle in hit_puddles:
			match puddle.puddle_kind:
				PowerUpCrate.PuddleKind.TOXIC:
					FloatingPopup.spawn(self, puddle.position, "TOKSYNA! -1", Color(0.55, 1.0, 0.25, 1.0), 82)
					_apply_squad_loss(1, _squad.global_position)
				PowerUpCrate.PuddleKind.LAVA:
					FloatingPopup.spawn(self, puddle.position, "LAWA! -2", Color(1.0, 0.35, 0.15, 1.0), 86)
					_apply_squad_loss(2, _squad.global_position)
				PowerUpCrate.PuddleKind.ICE:
					_slow_timer = 3.0
					FloatingPopup.spawn(self, puddle.position, "LÓD! SPOWOLNIENIE", Color(0.55, 0.90, 1.0, 1.0), 82)
			if _squad.formation.get_soldier_count() <= 0:
				_trigger_game_over()
				return

	# 11. 3D Rotating Weapon Pickups
	if _spawner.has_method("resolve_squad_weapon_pickups"):
		var picked_weapons := _spawner.resolve_squad_weapon_pickups(sx, sz, squad_half_w)
		for wp in picked_weapons:
			var offered_id := 0 if wp.weapon_id == 3 else clampi(wp.weapon_id, 0, 5)
			if offered_id == _weapon_type:
				FloatingPopup.spawn(self, wp.position, "TA SAMA BROŃ", Color(0.75, 0.85, 1.0, 1.0), 84)
			else:
				weapon_swap_offered.emit(offered_id)
			if _audio != null:
				_audio.play("powerup", -3.0, 0.08, 50)
				_audio.vibrate(30)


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
	if not _has_living_zombies_cache:
		return

	var soldiers := _squad.formation.get_soldiers()
	if soldiers.is_empty():
		return

	_soldier_pos_cache.clear()
	for s_idx in range(soldiers.size()):
		var soldier := soldiers[s_idx]
		if is_instance_valid(soldier):
			_soldier_pos_cache.append(soldier.global_position)
	if _soldier_pos_cache.is_empty():
		return

	var squad_z := _squad.global_position.z
	var b_min := clampi(int((squad_z - 6.5 - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)
	var b_max := clampi(int((squad_z + 6.5 - Z_BUCKET_MIN) / Z_BUCKET_SIZE), 0, Z_BUCKET_COUNT - 1)

	for b_idx in range(b_min, b_max + 1):
		var bucket: Array = _z_buckets[b_idx]
		for zi in range(bucket.size()):
			var zombie := bucket[zi] as ZombieUnit
			if zombie == null or not zombie.is_alive:
				continue

			if absf(zombie.position.z - squad_z) > (4.5 + zombie.hit_radius):
				continue

			var zx := zombie.position.x
			var zz := zombie.position.z
			var cr := zombie.hit_radius + soldier_collision_radius
			var cr_sq := cr * cr

			for s_pos in _soldier_pos_cache:
				var dx := zx - s_pos.x
				var dz := zz - s_pos.z
				if (dx * dx + dz * dz) <= cr_sq:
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

					_apply_squad_loss(loss, s_pos)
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
