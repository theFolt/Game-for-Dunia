class_name AudioManager
extends Node
## Pooled SFX player + looping synthwave BGM player with independent volume,
## mute, pitch randomization, and Android haptics helper.

const POOL_SIZE: int = 12

var is_muted: bool = false
var master_volume: float = 0.85
var music_volume: float = 0.55
var haptics_enabled: bool = true

var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _streams: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _next_player_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%02d" % i
		add_child(p)
		_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)

	_load_sfx("shoot", "res://assets/audio/shoot.wav")
	_load_sfx("minigun", "res://assets/audio/minigun.wav")
	_load_sfx("zombie_hit", "res://assets/audio/zombie_hit.wav")
	_load_sfx("zombie_death", "res://assets/audio/zombie_death.wav")
	_load_sfx("explosion", "res://assets/audio/explosion.wav")
	_load_sfx("gold", "res://assets/audio/gold.wav")
	_load_sfx("gate_good", "res://assets/audio/gate_good.wav")
	_load_sfx("gate_bad", "res://assets/audio/gate_bad.wav")
	_load_sfx("giant_activate", "res://assets/audio/giant_activate.wav")
	_load_sfx("victory", "res://assets/audio/victory.wav")
	_load_sfx("defeat", "res://assets/audio/defeat.wav")
	_load_sfx("ui_click", "res://assets/audio/ui_click.wav")
	_load_sfx("powerup", "res://assets/audio/powerup.wav")
	_load_sfx("boss_warning", "res://assets/audio/boss_warning.wav")

	var bgm := load("res://assets/audio/bgm_loop.wav") as AudioStream
	if bgm != null:
		_bgm_player.stream = bgm
		update_music_state()


func _load_sfx(key: String, path: String) -> void:
	var stream := load(path) as AudioStream
	if stream != null:
		_streams[key] = stream


func update_music_state() -> void:
	if _bgm_player == null or _bgm_player.stream == null:
		return
	if is_muted or music_volume <= 0.01:
		if _bgm_player.playing:
			_bgm_player.stop()
	else:
		_bgm_player.volume_db = -12.0 + linear_to_db(music_volume)
		if not _bgm_player.playing:
			_bgm_player.play()


func _on_bgm_finished() -> void:
	if not is_muted and music_volume > 0.01 and _bgm_player != null:
		_bgm_player.play()


func play(sfx_name: String, volume_db: float = -6.0, pitch_jitter: float = 0.08, min_interval_ms: int = 35) -> void:
	if is_muted or master_volume <= 0.01 or not _streams.has(sfx_name) or _players.is_empty():
		return

	var now := Time.get_ticks_msec()
	var prev: int = _last_played_ms.get(sfx_name, 0)
	if (now - prev) < min_interval_ms:
		return
	_last_played_ms[sfx_name] = now

	var player := _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	player.stream = _streams[sfx_name]
	player.volume_db = volume_db + linear_to_db(master_volume)
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func play_click() -> void:
	play("ui_click", -8.0, 0.05, 25)


var _last_vibrate_ms: int = 0


func vibrate(duration_ms: int = 35, min_interval_ms: int = 140) -> void:
	if not haptics_enabled:
		return
	var now := Time.get_ticks_msec()
	if (now - _last_vibrate_ms) < min_interval_ms:
		return
	_last_vibrate_ms = now
	if OS.has_feature("mobile") or OS.has_feature("android"):
		Input.vibrate_handheld(duration_ms)
