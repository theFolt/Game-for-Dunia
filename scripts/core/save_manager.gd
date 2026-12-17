class_name SaveManager
extends Node
## Persistent JSON progression & settings storage (user://save_data.json).
##
## Tracks total gold, infinite unlocked level number, permanent meta-upgrades,
## and player settings (mute, SFX volume, camera shake, drag sensitivity).

signal data_changed

const SAVE_PATH: String = "user://save_data.json"

# Progression
var total_gold: int = 0
var unlocked_level: int = 1
var selected_level: int = 1

# Permanent upgrades
var upgrade_start_squad: int = 0
var upgrade_damage: int = 0
var upgrade_gold_value: int = 0

# Player settings
var is_muted: bool = false
var sfx_volume: float = 0.85
var camera_shake_enabled: bool = true
var drag_sensitivity: float = 1.35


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
	return int(round(float(base) * pow(1.50, float(lvl))))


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
	if level_number >= unlocked_level:
		unlocked_level = level_number + 1
	save_data()
	data_changed.emit()


func reset_progress() -> void:
	total_gold = 0
	unlocked_level = 1
	selected_level = 1
	upgrade_start_squad = 0
	upgrade_damage = 0
	upgrade_gold_value = 0
	save_data()
	data_changed.emit()


func save_data() -> void:
	var payload := {
		"total_gold": total_gold,
		"unlocked_level": unlocked_level,
		"selected_level": selected_level,
		"upgrade_start_squad": upgrade_start_squad,
		"upgrade_damage": upgrade_damage,
		"upgrade_gold_value": upgrade_gold_value,
		"is_muted": is_muted,
		"sfx_volume": sfx_volume,
		"camera_shake_enabled": camera_shake_enabled,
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
	upgrade_start_squad = maxi(0, int(d.get("upgrade_start_squad", 0)))
	upgrade_damage = maxi(0, int(d.get("upgrade_damage", 0)))
	upgrade_gold_value = maxi(0, int(d.get("upgrade_gold_value", 0)))
	is_muted = bool(d.get("is_muted", false))
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	camera_shake_enabled = bool(d.get("camera_shake_enabled", true))
	drag_sensitivity = clampf(float(d.get("drag_sensitivity", 1.35)), 0.7, 2.2)
	data_changed.emit()
