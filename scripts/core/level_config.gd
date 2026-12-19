class_name LevelConfig
extends RefCounted
## Deterministically auto-generated infinite level system with a very slow
## difficulty curve, Mini-Bosses every 5 levels, and unlockable Endless mode.

const SECTOR_NAMES: PackedStringArray = [
	"Dystrykt Północny",
	"Wiadukt Mgły",
	"Aleja Złota",
	"Strefa Cokołów",
	"Nocna Autostrada",
	"Sektor Zrzutu",
	"Stara Estakada",
	"Korytarz Neonów",
]

var level_id: int
var title: String
var sector_name: String
var biome_id: int = 0
var biome_name: String = "Zrujnowane Miasto"
var rng_seed: int
var is_endless: bool = false
var is_boss_rush: bool = false
var has_boss: bool = false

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
	cfg.is_boss_rush = false
	cfg.has_boss = (cfg.level_id % 5 == 0)
	cfg.rng_seed = cfg.level_id * 7919 + 1337
	cfg.biome_id = BiomeConfig.get_biome_for_level(cfg.level_id)
	cfg.biome_name = BiomeConfig.get_biome_name(cfg.biome_id)

	var rng := RandomNumberGenerator.new()
	rng.seed = cfg.rng_seed

	var sectors: PackedStringArray = BiomeConfig.get_sector_names(cfg.biome_id)
	var idx := (cfg.level_id - 1) % sectors.size()
	cfg.sector_name = "STREFA BOSSA" if cfg.has_boss else sectors[idx]
	cfg.title = "LEVEL %d" % cfg.level_id

	var step := float(cfg.level_id - 1)

	# Very slow early ramp, then continuously accelerating difficulty across infinite levels
	cfg.difficulty = 0.75 + step * 0.045 + pow(maxf(0.0, step - 25.0), 1.25) * 0.012
	cfg.target_distance = 120.0 + minf(step * 8.0, 240.0) + rng.randf_range(-5.0, 10.0)
	cfg.target_distance = roundf(cfg.target_distance / 10.0) * 10.0
	cfg.target_distance *= 1.2
	if cfg.level_id >= 3 and (cfg.level_id - 3) % 5 == 0:
		cfg.target_distance *= 2.0
	cfg.scroll_speed = 6.8 + minf(step * 0.08, 2.8)
	cfg.base_spawn_interval = maxf(0.42, 1.55 - step * 0.018)

	cfg.gate_interval = maxf(4.6, 6.2 - minf(step * 0.04, 1.4)) + rng.randf_range(-0.25, 0.25)
	cfg.giant_interval = maxf(13.0, 18.0 - minf(step * 0.10, 4.5)) + rng.randf_range(-0.6, 0.6)

	cfg.victory_bonus_gold = 18 + cfg.level_id * 5 + (35 if cfg.has_boss else 0)
	return cfg


static func get_endless() -> LevelConfig:
	var cfg := LevelConfig.new()
	cfg.level_id = 6
	cfg.is_endless = true
	cfg.is_boss_rush = false
	cfg.has_boss = false
	cfg.rng_seed = randi()
	cfg.sector_name = "PRZETRWANIE ∞"
	cfg.title = "ENDLESS"
	cfg.target_distance = 0.0
	cfg.scroll_speed = 7.5
	cfg.difficulty = 1.0
	cfg.base_spawn_interval = 1.25
	cfg.gate_interval = 5.6
	cfg.giant_interval = 16.0
	cfg.victory_bonus_gold = 0
	return cfg


static func get_boss_rush() -> LevelConfig:
	var cfg := LevelConfig.new()
	cfg.level_id = 10
	cfg.is_endless = false
	cfg.is_boss_rush = true
	cfg.has_boss = true
	cfg.rng_seed = randi()
	cfg.sector_name = "ARENA BOSSÓW"
	cfg.title = "BOSS RUSH"
	cfg.target_distance = 0.0
	cfg.scroll_speed = 7.5
	cfg.difficulty = 1.2
	cfg.base_spawn_interval = 1.35
	cfg.gate_interval = 6.0
	cfg.giant_interval = 14.0
	cfg.victory_bonus_gold = 0
	return cfg
