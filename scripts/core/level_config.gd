class_name LevelConfig
extends RefCounted
## Deterministically auto-generated infinite level system with a very slow,
## approachable difficulty curve.
##
## Every level number (1, 2, 3, ... ∞) generates a repeatable highway sector
## using a deterministic RNG seed so players can replay any unlocked level while
## difficulty, horde density, and rewards scale very gently over dozens of stages.

const SECTOR_NAMES: PackedStringArray = [
	"Dystrykt Północny",
	"Wiadukt Mgły",
	"Aleja Złota",
	"Strefa Cokołów",
	"Nocna Autostrada",
	"Sektor Zrzutu",
	"Stary Estakada",
	"Korytarz Neonów",
]

var level_id: int
var title: String
var sector_name: String
var rng_seed: int
var is_endless: bool = false

var target_distance: float
var scroll_speed: float
var difficulty: float
var base_spawn_interval: float
var gate_interval: float
var giant_interval: float
var victory_bonus_gold: int
var runner_unlock_level: int = 2
var exploder_unlock_level: int = 4
var tank_unlock_level: int = 6


static func get_level(level_id_in: int) -> LevelConfig:
	var cfg := LevelConfig.new()
	cfg.level_id = maxi(1, level_id_in)
	cfg.is_endless = false
	cfg.rng_seed = cfg.level_id * 7919 + 1337

	var rng := RandomNumberGenerator.new()
	rng.seed = cfg.rng_seed

	var idx := (cfg.level_id - 1) % SECTOR_NAMES.size()
	cfg.sector_name = SECTOR_NAMES[idx]
	cfg.title = "LEVEL %d" % cfg.level_id

	var step := float(cfg.level_id - 1)

	# Very slow, smooth difficulty progression across infinite levels:
	# - Difficulty grows by only +4.5% per level (L1 = 0.75, L10 = 1.15, L25 = 1.83)
	# - Target distance grows by +14m/level (capped at 640m for snappy mobile runs)
	# - Scroll speed increases by +0.12/level (capped at 18.5)
	# - Spawn interval tightens very gradually (-0.022s/level, floor 0.58s)
	cfg.difficulty = 0.75 + step * 0.045
	cfg.target_distance = 220.0 + minf(step * 14.0, 420.0) + rng.randf_range(-10.0, 15.0)
	cfg.target_distance = roundf(cfg.target_distance / 10.0) * 10.0
	cfg.scroll_speed = 13.0 + minf(step * 0.12, 5.5)
	cfg.base_spawn_interval = maxf(0.58, 1.55 - step * 0.022)

	# Gentle procedural variation in gate & giant pedestal cadence per level seed
	cfg.gate_interval = maxf(4.4, 6.0 - minf(step * 0.04, 1.4)) + rng.randf_range(-0.25, 0.25)
	cfg.giant_interval = maxf(12.5, 17.5 - minf(step * 0.10, 4.5)) + rng.randf_range(-0.6, 0.6)

	cfg.victory_bonus_gold = 25 + cfg.level_id * 8
	return cfg
