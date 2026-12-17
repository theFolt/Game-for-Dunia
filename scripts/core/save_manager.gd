class_name SaveManager
extends Node
## Persistent JSON progression storage (user://save_data.json).
##
## Tracks total gold, unlocked levels (1..8 + Endless), best Endless records,
## audio mute preference, and the 3 permanent meta-upgrades:
## 1. Starting Squad Size (+2 soldiers per level)
## 2. Base Damage (+20% per level)
## 3. Gold Value (+25% per level)

signal data_changed

const SAVE_PATH: String = "user://save_data.json"
const MAX_HANDCRAFTED_LEVEL: int = 8

var total_gold: int = 0
var unlocked_level: int = 1
var selected_level: int = 1
var best_endless_kills: int = 0
var best_endless_distance: int = 0
var is_muted: bool = false

var upgrade_start_squad: int = 0
var upgrade_damage: int = 0
var upgrade_gold_value: int = 0


func _ready() -> void:
	load_data()


func get_starting_soldiers() -> int:
	return 6 + upgrade_start_squad * 2


func get_damage_multiplier() -> float:
	return 1.0 + float(upgrade_damage) * 0.20


func get_gold_multiplier() -> float:
	return 1.0 + float(upgrade_gold_value) * 0.25


func get_upgrade_cost(upgrade_key: String) -> int:
	var lvl := 0
	var base := 25
	match upgrade_key:
		"start_squad":
			lvl = upgrade_start_squad
			base = 30
		"damage":
			lvl = upgrade_damage
			base = 25
		"gold_value":
			lvl = upgrade_gold_value
			base = 25
	return int(round(float(base) * pow(1.55, float(lvl))))


func can_afford_upgrade(upgrade_key: String) -> bool:
	return total_gold >= get_upgrade_cost(upgrade_key)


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
	if level_number >= unlocked_level and unlocked_level <= MAX_HANDCRAFTED_LEVEL:
		unlocked_level = mini(MAX_HANDCRAFTED_LEVEL + 1, level_number + 1)
	save_data()
	data_changed.emit()


func record_endless_result(kills: int, distance_m: int) -> void:
	best_endless_kills = maxi(best_endless_kills, kills)
	best_endless_distance = maxi(best_endless_distance, distance_m)
	save_data()
	data_changed.emit()


func save_data() -> void:
	var payload := {
		"total_gold": total_gold,
		"unlocked_level": unlocked_level,
		"selected_level": selected_level,
		"best_endless_kills": best_endless_kills,
		"best_endless_distance": best_endless_distance,
		"is_muted": is_muted,
		"upgrade_start_squad": upgrade_start_squad,
		"upgrade_damage": upgrade_damage,
		"upgrade_gold_value": upgrade_gold_value,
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
	total_gold = int(d.get("total_gold", 0))
	unlocked_level = clampi(int(d.get("unlocked_level", 1)), 1, MAX_HANDCRAFTED_LEVEL + 1)
	selected_level = clampi(int(d.get("selected_level", 1)), 1, MAX_HANDCRAFTED_LEVEL + 1)
	best_endless_kills = int(d.get("best_endless_kills", 0))
	best_endless_distance = int(d.get("best_endless_distance", 0))
	is_muted = bool(d.get("is_muted", false))
	upgrade_start_squad = maxi(0, int(d.get("upgrade_start_squad", 0)))
	upgrade_damage = maxi(0, int(d.get("upgrade_damage", 0)))
	upgrade_gold_value = maxi(0, int(d.get("upgrade_gold_value", 0)))
	data_changed.emit()
