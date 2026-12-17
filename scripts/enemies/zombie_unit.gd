class_name ZombieUnit
extends Node3D
## Pooled 2.5D zombie enemy supporting 4 distinct archetypes from one ObjectPool:
## BASIC (shambler), RUNNER (fast), TANK (heavy brute), and EXPLODER (boomer).
##
## Uses lightweight XZ movement, hit-flash + micro-knockback feedback, and
## cached SpriteFrames so hundreds of zombies run smoothly at 60 FPS on Android.

enum ZombieType {
	BASIC = 0,
	RUNNER = 1,
	TANK = 2,
	EXPLODER = 3,
	BOSS = 4,
}

const DESPAWN_Z: float = 14.0
const HIT_FLASH_DURATION: float = 0.065
const DEATH_LINGER_DURATION: float = 0.45
const BOSS_DEATH_DURATION: float = 1.85

var zombie_type: ZombieType = ZombieType.BASIC
var max_hp: float = 2.0
var hp: float = 2.0
var move_speed: float = 6.0
var hit_radius: float = 0.55
var is_alive: bool = false
var is_dying: bool = false
var scroll_speed_ref: float = HighwayConfig.DEFAULT_SCROLL_SPEED

var _pool: ObjectPool
var _hit_flash_timer: float = 0.0
var _death_timer: float = 0.0
var _death_duration: float = DEATH_LINGER_DURATION

@onready var _sprite: AnimatedSprite3D = $Visual/Sprite
@onready var _shadow: MeshInstance3D = $Shadow

# Shared SpriteFrames cache built once for all pooled zombies.
static var _frames_cache: Dictionary = {}


func _ready() -> void:
	_ensure_frames_cache()


func activate(pool: ObjectPool, type: ZombieType, spawn_pos: Vector3, hp_multiplier: float = 1.0, highway_scroll_speed: float = HighwayConfig.DEFAULT_SCROLL_SPEED) -> void:
	_ensure_frames_cache()
	_pool = pool
	zombie_type = type
	position = spawn_pos
	scroll_speed_ref = highway_scroll_speed
	is_alive = true
	is_dying = false
	_hit_flash_timer = 0.0
	_death_timer = 0.0

	match type:
		ZombieType.BASIC:
			max_hp = 7.0 * hp_multiplier
			move_speed = 6.8
			hit_radius = 0.55
			_configure_visual(ZombieType.BASIC, Vector2(0, 116), 0.0068, 1.0)
		ZombieType.RUNNER:
			max_hp = 4.0 * hp_multiplier
			move_speed = 10.6
			hit_radius = 0.50
			_configure_visual(ZombieType.RUNNER, Vector2(0, 116), 0.0064, 0.92)
		ZombieType.TANK:
			max_hp = 42.0 * hp_multiplier
			move_speed = 4.4
			hit_radius = 0.90
			_configure_visual(ZombieType.TANK, Vector2(0, 148), 0.0080, 1.55)
		ZombieType.EXPLODER:
			max_hp = 16.0 * hp_multiplier
			move_speed = 6.0
			hit_radius = 0.70
			_configure_visual(ZombieType.EXPLODER, Vector2(0, 116), 0.0074, 1.2)
		ZombieType.BOSS:
			max_hp = 240.0 * hp_multiplier
			move_speed = 2.4
			hit_radius = 1.55
			_configure_visual(ZombieType.TANK, Vector2(0, 148), 0.0135, 2.6)

	hp = max_hp
	if _shadow != null:
		_shadow.visible = true
	if _sprite != null:
		_sprite.modulate = Color(1.15, 0.82, 0.82, 1.0) if type == ZombieType.BOSS else Color(1.0, 1.0, 1.0, 1.0)
		_sprite.play(&"move")
		var count := _sprite.sprite_frames.get_frame_count(&"move")
		if count > 0:
			_sprite.frame = randi() % count
			_sprite.frame_progress = randf()


func _configure_visual(type: ZombieType, offset: Vector2, pixel_size: float, shadow_scale: float) -> void:
	if _sprite != null:
		_sprite.sprite_frames = _frames_cache[type]
		_sprite.offset = offset
		_sprite.pixel_size = pixel_size
	if _shadow != null:
		_shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale)


func apply_damage(amount: float) -> bool:
	if not is_alive:
		return false

	hp -= amount
	_hit_flash_timer = HIT_FLASH_DURATION
	if _sprite != null:
		_sprite.modulate = Color(2.2, 0.75, 0.75, 1.0)

	# Light knockback along -Z (reduced for Tank).
	var knockback := 0.08 if zombie_type == ZombieType.TANK else 0.24
	position.z -= knockback

	if hp <= 0.0:
		kill()
		return true
	return false


func kill() -> void:
	if not is_alive:
		return
	is_alive = false
	is_dying = true
	_death_duration = BOSS_DEATH_DURATION if zombie_type == ZombieType.BOSS else DEATH_LINGER_DURATION
	_death_timer = _death_duration
	if _shadow != null:
		_shadow.visible = (zombie_type == ZombieType.BOSS)
	if _sprite != null:
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"death"):
			# Play Boss kneel -> collapse slower so the player clearly sees the boss die!
			_sprite.speed_scale = 0.28 if zombie_type == ZombieType.BOSS else 1.0
			_sprite.play(&"death")


func deactivate() -> void:
	is_alive = false
	is_dying = false
	if _sprite != null:
		_sprite.speed_scale = 1.0
	if _pool != null:
		_pool.release(self)


func _process(delta: float) -> void:
	if is_alive:
		position.z += move_speed * delta
		if _hit_flash_timer > 0.0:
			_hit_flash_timer -= delta
			if _hit_flash_timer <= 0.0 and _sprite != null:
				_sprite.modulate = Color(1.15, 0.82, 0.82, 1.0) if zombie_type == ZombieType.BOSS else Color(1.0, 1.0, 1.0, 1.0)

		if position.z >= DESPAWN_Z:
			deactivate()

	elif is_dying:
		# Boss stays framed on the highway while kneeling & collapsing; regular zombies slide back.
		var slide_mult := 0.12 if zombie_type == ZombieType.BOSS else 0.75
		position.z += scroll_speed_ref * slide_mult * delta
		_death_timer -= delta
		if _sprite != null:
			var alpha := 1.0
			if zombie_type == ZombieType.BOSS:
				# Stay fully opaque while kneeling & falling, fade only in the final 0.45s.
				alpha = clampf(_death_timer / 0.45, 0.0, 1.0)
			else:
				alpha = clampf(_death_timer / maxf(0.01, _death_duration), 0.0, 1.0)
			_sprite.modulate = Color(1.0, 1.0, 1.0, alpha)
		if _death_timer <= 0.0:
			deactivate()


static func _ensure_frames_cache() -> void:
	if not _frames_cache.is_empty():
		return

	_frames_cache[ZombieType.BASIC] = _build_sprite_frames(
		[
			"res://assets/sprites/zombie_basic/front_walk_1.png",
			"res://assets/sprites/zombie_basic/front_walk_2.png",
			"res://assets/sprites/zombie_basic/front_walk_3.png",
		],
		6.0,
		["res://assets/sprites/zombie_basic/death_2.png"],
		6.0
	)

	_frames_cache[ZombieType.RUNNER] = _build_sprite_frames(
		[
			"res://assets/sprites/zombie_runner/front_run_1.png",
			"res://assets/sprites/zombie_runner/front_run_2.png",
			"res://assets/sprites/zombie_runner/front_run_3.png",
			"res://assets/sprites/zombie_runner/front_lunge.png",
		],
		11.0,
		["res://assets/sprites/zombie_runner/death.png"],
		6.0
	)

	_frames_cache[ZombieType.TANK] = _build_sprite_frames(
		[
			"res://assets/sprites/zombie_tank/front_walk_1.png",
			"res://assets/sprites/zombie_tank/front_idle.png",
			"res://assets/sprites/zombie_tank/front_walk_2.png",
			"res://assets/sprites/zombie_tank/front_slam.png",
		],
		5.0,
		[
			"res://assets/sprites/zombie_tank/kneel.png",
			"res://assets/sprites/zombie_tank/death.png",
		],
		7.0
	)

	_frames_cache[ZombieType.EXPLODER] = _build_sprite_frames(
		[
			"res://assets/sprites/zombie_exploder/front_walk_1.png",
			"res://assets/sprites/zombie_exploder/front_walk_2.png",
			"res://assets/sprites/zombie_exploder/front_walk_3.png",
			"res://assets/sprites/zombie_exploder/front_ignite.png",
		],
		6.5,
		[
			"res://assets/sprites/zombie_exploder/explosion_1.png",
			"res://assets/sprites/zombie_exploder/explosion_2.png",
			"res://assets/sprites/zombie_exploder/debris.png",
		],
		10.0
	)


static func _build_sprite_frames(move_paths: PackedStringArray, move_fps: float, death_paths: PackedStringArray, death_fps: float) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")

	sf.add_animation(&"move")
	sf.set_animation_loop(&"move", true)
	sf.set_animation_speed(&"move", move_fps)
	for path in move_paths:
		var tex := load(path) as Texture2D
		if tex != null:
			sf.add_frame(&"move", tex)

	sf.add_animation(&"death")
	sf.set_animation_loop(&"death", false)
	sf.set_animation_speed(&"death", death_fps)
	for path in death_paths:
		var tex := load(path) as Texture2D
		if tex != null:
			sf.add_frame(&"death", tex)

	return sf
