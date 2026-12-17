class_name CombatManager
extends Node3D
## High-performance combat loop for Stage 3:
## - Auto-shooting from the player's squad using pooled bullets
## - 3-lane-aware zombie wave spawner (Right lane first, spilling into Center)
## - Lightweight XZ distance-squared collision detection (bullets vs zombies, zombies vs soldiers)

signal kill_count_changed(total_kills: int)
signal wave_changed(wave_number: int)
signal game_over(total_kills: int, wave_reached: int)

@export var fire_interval: float = 0.25
@export var base_bullet_damage: float = 1.0
@export var max_bullets_per_volley: int = 24
@export var bullet_muzzle_height: float = 0.92
@export var bullet_muzzle_forward_z: float = -0.55

@export var spawn_z: float = -88.0
@export var wave_duration: float = 16.0
@export var base_spawn_interval: float = 1.35
@export var min_spawn_interval: float = 0.50
@export var soldier_collision_radius: float = 0.36

@onready var bullet_pool: ObjectPool = $BulletPool
@onready var zombie_pool: ObjectPool = $ZombiePool

var is_combat_active: bool = true
var total_kills: int = 0
var current_wave: int = 1

var _squad: SquadController
var _highway: InfiniteHighway
var _fire_timer: float = 0.0
var _spawn_timer: float = 0.5
var _wave_timer: float = 0.0


func setup(squad: SquadController, highway: InfiniteHighway) -> void:
	_squad = squad
	_highway = highway
	reset_combat()


func reset_combat() -> void:
	if bullet_pool != null:
		bullet_pool.release_all()
	if zombie_pool != null:
		zombie_pool.release_all()

	total_kills = 0
	current_wave = 1
	_fire_timer = 0.0
	_spawn_timer = 0.45
	_wave_timer = 0.0
	is_combat_active = true

	kill_count_changed.emit(total_kills)
	wave_changed.emit(current_wave)


func _process(delta: float) -> void:
	if not is_combat_active or _squad == null or _squad.formation == null:
		return

	_update_wave_progression(delta)
	_update_spawner(delta)
	_update_auto_fire(delta)
	_resolve_bullet_collisions()
	_resolve_squad_collisions()


func _update_wave_progression(delta: float) -> void:
	_wave_timer += delta
	if _wave_timer >= wave_duration:
		_wave_timer -= wave_duration
		current_wave += 1
		wave_changed.emit(current_wave)


func _update_spawner(delta: float) -> void:
	if zombie_pool == null:
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	var interval := maxf(min_spawn_interval, base_spawn_interval - float(current_wave - 1) * 0.11)
	_spawn_timer = interval * randf_range(0.85, 1.15)

	_spawn_zombie_pack()


func _spawn_zombie_pack() -> void:
	var pack_size := mini(9, 2 + current_wave + randi_range(0, 2))
	var hp_mult := 1.0 + float(current_wave - 1) * 0.12
	var scroll_speed := _highway.scroll_speed if _highway != null else HighwayConfig.DEFAULT_SCROLL_SPEED

	# Right lane is always the primary threat zone.
	# Starting at Wave 3, hordes begin spilling onto the Center lane.
	var spill_to_center := current_wave >= 3 and randf() < minf(0.55, 0.22 + float(current_wave - 3) * 0.08)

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
	if current_wave == 1:
		return ZombieUnit.ZombieType.BASIC
	elif current_wave == 2:
		return ZombieUnit.ZombieType.RUNNER if roll < 0.30 else ZombieUnit.ZombieType.BASIC
	else:
		if roll < 0.09:
			return ZombieUnit.ZombieType.TANK
		elif roll < 0.21:
			return ZombieUnit.ZombieType.EXPLODER
		elif roll < 0.48:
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
	_fire_timer = fire_interval

	# Cap simultaneous tracer count on very large squads while preserving full DPS.
	var shots := mini(count, max_bullets_per_volley)
	var damage_per_shot := base_bullet_damage * (float(count) / float(shots))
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
			damage_per_shot
		)


func _resolve_bullet_collisions() -> void:
	if bullet_pool == null or zombie_pool == null:
		return

	var bullets := bullet_pool.get_active_nodes()
	var zombies := zombie_pool.get_active_nodes()
	if bullets.is_empty() or zombies.is_empty():
		return

	# Iterate backwards because deactivate() swap-and-pops from the active array.
	var bi := bullets.size() - 1
	while bi >= 0:
		var bullet := bullets[bi] as Bullet
		bi -= 1
		if bullet == null or not bullet.is_active:
			continue

		var bx := bullet.position.x
		var bz := bullet.position.z
		var br := bullet.hit_radius

		for zi in range(zombies.size()):
			var zombie := zombies[zi] as ZombieUnit
			if zombie == null or not zombie.is_alive:
				continue

			# Fast Z-band rejection before computing squared XZ distance.
			var dz := bz - zombie.position.z
			if absf(dz) > 1.8:
				continue

			var dx := bx - zombie.position.x
			var combined_r := br + zombie.hit_radius
			if (dx * dx + dz * dz) <= (combined_r * combined_r):
				var killed := zombie.apply_damage(bullet.damage)
				bullet.deactivate()
				if killed:
					total_kills += 1
					kill_count_changed.emit(total_kills)
				break


func _resolve_squad_collisions() -> void:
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

		# Skip zombies far from the squad's Z band.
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
			var combined_r := zr + soldier_collision_radius
			if (dx * dx + dz * dz) <= (combined_r * combined_r):
				zombie.kill()
				_squad.formation.remove_soldiers(1)
				if _squad.formation.get_soldier_count() <= 0:
					_trigger_game_over()
					return
				break


func _trigger_game_over() -> void:
	is_combat_active = false
	game_over.emit(total_kills, current_wave)
