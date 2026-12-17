class_name LevelConfig
extends RefCounted
## Defines the 8 handcrafted campaign levels plus Endless mode (level_id = 0 or 9).
##
## Each level specifies target distance, difficulty multiplier, spawn pacing,
## gate/giant cadence, and victory bonus gold.

const ENDLESS_LEVEL_ID: int = 9

var level_id: int
var title: String
var is_endless: bool
var target_distance: float
var scroll_speed: float
var difficulty: float
var base_spawn_interval: float
var gate_interval: float
var giant_interval: float
var victory_bonus_gold: int


static func get_level(level_id_in: int) -> LevelConfig:
	var cfg := LevelConfig.new()
	cfg.level_id = clampi(level_id_in, 1, ENDLESS_LEVEL_ID)
	cfg.is_endless = (cfg.level_id == ENDLESS_LEVEL_ID)

	if cfg.is_endless:
		cfg.title = "TRYB ENDLESS (∞)"
		cfg.target_distance = 0.0
		cfg.scroll_speed = 15.0
		cfg.difficulty = 1.25
		cfg.base_spawn_interval = 1.15
		cfg.gate_interval = 5.6
		cfg.giant_interval = 16.0
		cfg.victory_bonus_gold = 0
		return cfg

	var lvl := float(cfg.level_id)
	cfg.title = "ETAP %d" % cfg.level_id
	cfg.target_distance = 240.0 + (lvl - 1.0) * 65.0
	cfg.scroll_speed = 13.5 + (lvl - 1.0) * 0.45
	cfg.difficulty = 0.85 + (lvl - 1.0) * 0.25
	cfg.base_spawn_interval = maxf(0.68, 1.42 - (lvl - 1.0) * 0.09)
	cfg.gate_interval = maxf(4.6, 6.2 - (lvl - 1.0) * 0.18)
	cfg.giant_interval = maxf(13.0, 18.5 - (lvl - 1.0) * 0.65)
	cfg.victory_bonus_gold = 25 + cfg.level_id * 15
	return cfg
