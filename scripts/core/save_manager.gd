class_name SaveManager
extends Node
## Persistent JSON progression, missions, and settings storage (user://save_data.json).

signal data_changed

const SAVE_PATH: String = "user://save_data.json"
const ENDLESS_UNLOCK_LEVEL: int = 6 # Unlocks after clearing Level 5

# Progression
var total_gold: int = 0
var unlocked_level: int = 1
var selected_level: int = 1
var best_endless_kills: int = 0
var best_endless_distance: int = 0
var missions_completed_total: int = 0
var active_missions: Array = []

# Permanent upgrades (4 tracks: Squad, Damage, Range, Gold Value)
var upgrade_start_squad: int = 0
var upgrade_damage: int = 0
var upgrade_range: int = 0
var upgrade_gold_value: int = 0

# Player settings
var is_muted: bool = false
var sfx_volume: float = 0.85
var music_volume: float = 0.55
var camera_shake_enabled: bool = true
var haptics_enabled: bool = true
var show_fps: bool = false
var drag_sensitivity: float = 1.35


func _ready() -> void:
	load_data()


func is_endless_unlocked() -> bool:
	return unlocked_level >= ENDLESS_UNLOCK_LEVEL


func get_starting_soldiers() -> int:
	return 6 + upgrade_start_squad * 2


func get_damage_multiplier() -> float:
	return 1.0 + float(upgrade_damage) * 0.20


func get_shoot_range() -> float:
	# Starts short (20 m) and grows +3.5 m per Range upgrade level (capped at 68 m).
	return minf(68.0, 20.0 + float(upgrade_range) * 3.5)


func get_gold_multiplier() -> float:
	return 1.0 + float(upgrade_gold_value) * 0.25


func get_upgrade_cost(upgrade_key: String) -> int:
	# Much steeper, long-term upgrade economy.
	var lvl := 0
	var base := 100
	var growth := 1.82
	match upgrade_key:
		"start_squad":
			lvl = upgrade_start_squad
			base = 110
			growth = 1.85
		"damage":
			lvl = upgrade_damage
			base = 90
			growth = 1.80
		"range":
			lvl = upgrade_range
			base = 95
			growth = 1.80
		"gold_value":
			lvl = upgrade_gold_value
			base = 125
			growth = 1.90
	return int(round(float(base) * pow(growth, float(lvl))))


func can_afford_upgrade(upgrade_key: String) -> bool:
	return total_gold >= get_upgrade_cost(upgrade_key)


func has_affordable_upgrade() -> bool:
	return (
		can_afford_upgrade("start_squad")
		or can_afford_upgrade("damage")
		or can_afford_upgrade("range")
		or can_afford_upgrade("gold_value")
	)


func buy_upgrade(upgrade_key: String) -> bool:
	var cost := get_upgrade_cost(upgrade_key)
	if total_gold < cost:
		return false

	total_gold -= cost
	match upgrade_key:
		"start_squad":
			upgrade_start_squad += 1
		"damage":
			upgrade_damage += 1
		"range":
			upgrade_range += 1
		"gold_value":
			upgrade_gold_value += 1
		_:
			return false

	save_data()
	data_changed.emit()
	return true


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	total_gold += amount
	save_data()
	data_changed.emit()


func record_level_victory(level_number: int) -> void:
	if level_number >= unlocked_level:
		unlocked_level = level_number + 1
	save_data()
	data_changed.emit()


func record_endless_result(kills: int, distance_m: int) -> void:
	best_endless_kills = maxi(best_endless_kills, kills)
	best_endless_distance = maxi(best_endless_distance, distance_m)
	save_data()
	data_changed.emit()


func reset_progress() -> void:
	total_gold = 0
	unlocked_level = 1
	selected_level = 1
	best_endless_kills = 0
	best_endless_distance = 0
	missions_completed_total = 0
	active_missions.clear()
	upgrade_start_squad = 0
	upgrade_damage = 0
	upgrade_range = 0
	upgrade_gold_value = 0
	save_data()
	data_changed.emit()


func save_data() -> void:
	var payload := {
		"total_gold": total_gold,
		"unlocked_level": unlocked_level,
		"selected_level": selected_level,
		"best_endless_kills": best_endless_kills,
		"best_endless_distance": best_endless_distance,
		"missions_completed_total": missions_completed_total,
		"active_missions": active_missions,
		"upgrade_start_squad": upgrade_start_squad,
		"upgrade_damage": upgrade_damage,
		"upgrade_range": upgrade_range,
		"upgrade_gold_value": upgrade_gold_value,
		"is_muted": is_muted,
		"sfx_volume": sfx_volume,
		"music_volume": music_volume,
		"camera_shake_enabled": camera_shake_enabled,
		"haptics_enabled": haptics_enabled,
		"show_fps": show_fps,
		"drag_sensitivity": drag_sensitivity,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	var d: Dictionary = parsed
	total_gold = maxi(0, int(d.get("total_gold", 0)))
	unlocked_level = maxi(1, int(d.get("unlocked_level", 1)))
	selected_level = clampi(int(d.get("selected_level", 1)), 1, unlocked_level)
	best_endless_kills = maxi(0, int(d.get("best_endless_kills", 0)))
	best_endless_distance = maxi(0, int(d.get("best_endless_distance", 0)))
	missions_completed_total = maxi(0, int(d.get("missions_completed_total", 0)))
	var saved_m = d.get("active_missions", [])
	if typeof(saved_m) == TYPE_ARRAY:
		active_missions = saved_m
	upgrade_start_squad = maxi(0, int(d.get("upgrade_start_squad", 0)))
	upgrade_damage = maxi(0, int(d.get("upgrade_damage", 0)))
	upgrade_range = maxi(0, int(d.get("upgrade_range", 0)))
	upgrade_gold_value = maxi(0, int(d.get("upgrade_gold_value", 0)))
	is_muted = bool(d.get("is_muted", false))
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", 0.55)), 0.0, 1.0)
	camera_shake_enabled = bool(d.get("camera_shake_enabled", true))
	haptics_enabled = bool(d.get("haptics_enabled", true))
	show_fps = bool(d.get("show_fps", false))
	drag_sensitivity = clampf(float(d.get("drag_sensitivity", 1.35)), 0.7, 2.2)
	data_changed.emit()
