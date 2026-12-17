class_name AudioManager
extends Node
## Lightweight pooled SFX player with pitch randomization and cooldown throttling.
##
## Uses 12 pre-created AudioStreamPlayers so rapid gunfire, minigun bursts, and
## gold pickup chains sound punchy without clipping or allocating nodes.

const POOL_SIZE: int = 12

var is_muted: bool = false
var master_volume: float = 0.85
var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _next_player_idx: int = 0


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%02d" % i
		add_child(p)
		_players.append(p)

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


func _load_sfx(key: String, path: String) -> void:
	var stream := load(path) as AudioStream
	if stream != null:
		_streams[key] = stream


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
