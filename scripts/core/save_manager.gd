class_name SaveManager
extends Node
## Persistent JSON progression, missions, and settings storage with automatic
## multi-location mirroring and version-safe schema migration.
##
## Saves automatically to:
## 1. user://save_data.json (atomic write + user://save_data.bak.json backup)
## 2. <System Documents>/GameForDunia/save_data.json (external persistent mirror
##    so progress survives app updates and reinstalls where permitted by the OS)
##
## Also auto-flushes on Android background/pause/exit lifecycle notifications
## and provides 1-tap Export/Import save codes as a bulletproof fallback.

signal data_changed

const SAVE_SCHEMA_VERSION: int = 2
const SAVE_PATH: String = "user://save_data.json"
const BACKUP_PATH: String = "user://save_data.bak.json"
const TMP_PATH: String = "user://save_data.tmp"
const EXTERNAL_FOLDER_NAME: String = "GameForDunia"
const EXTERNAL_FILE_NAME: String = "save_data.json"
const ENDLESS_UNLOCK_LEVEL: int = 6 # Unlocks after clearing Level 5

# Metadata
var updated_at: int = 0
var last_save_location_status: String = "Zapis lokalny aktywny"

# Progression
var total_gold: int = 0
var unlocked_level: int = 1
var selected_level: int = 1
var best_endless_kills: int = 0
var best_endless_distance: int = 0
var missions_completed_total: int = 0
var active_missions: Array = []
var challenges_completed_total: int = 0
var active_challenges: Array = []
var challenge_day_key: String = ""
var prestige_level: int = 0
var selected_skin: int = 0
var unlocked_skins: Array = [0]
var bestiary_kills: Dictionary = {}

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
var graphics_quality: int = 1 # 0=Low, 1=Medium, 2=High
var fps_limit: int = 60 # Allowed: 30, 45, 60, 0 (Unlimited)
var selected_weapon: int = 0 # 0=Karabin, 1=Strzelba (Lvl 5), 2=Laser (Lvl 10), 3=Granatnik (Lvl 15), 4=Łuk Elektryczny (Lvl 25), 5=Minigun (Lvl 40)
var tutorial_seen: bool = false
var skipped_update_version: String = ""
var dev_mode: bool = false
var dev_backup: Dictionary = {}

const DEV_PASSCODE: String = "7784"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_data()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST:
			save_data()


func is_endless_unlocked() -> bool:
	return dev_mode or unlocked_level >= ENDLESS_UNLOCK_LEVEL


func is_weapon_unlocked(weapon_id: int) -> bool:
	if weapon_id == 3:
		return false
	if dev_mode:
		return weapon_id >= 0 and weapon_id <= 5
	match weapon_id:
		0:
			return true
		1:
			return unlocked_level >= 5
		2:
			return unlocked_level >= 10
		3:
			return false
		4:
			return unlocked_level >= 25
		5:
			return unlocked_level >= 40
		_:
			return false


func get_weapon_name(weapon_id: int) -> String:
	match weapon_id:
		1:
			return "STRZELBA"
		2:
			return "LASER"
		3:
			return "GRANATNIK"
		4:
			return "ŁUK ELEKTRYCZNY"
		5:
			return "MINIGUN"
		_:
			return "KARABIN"


func can_prestige() -> bool:
	return dev_mode or unlocked_level >= 50


func perform_prestige() -> bool:
	if not can_prestige():
		return false
	prestige_level += 1
	unlocked_level = 1
	selected_level = 1
	upgrade_start_squad = 0
	upgrade_damage = 0
	upgrade_range = 0
	upgrade_gold_value = 0
	total_gold = 0
	selected_weapon = 0
	save_data()
	data_changed.emit()
	return true


func get_prestige_multiplier() -> float:
	return 1.0 + float(prestige_level) * 0.25


func get_skin_name(skin_id: int) -> String:
	match skin_id:
		1:
			return "Pustynny Komandos"
		2:
			return "Arktyczny Saper"
		3:
			return "Cyber-Oddział"
		_:
			return "Standard"


func get_skin_cost(skin_id: int) -> int:
	match skin_id:
		1:
			return 1500
		2:
			return 3500
		3:
			return 6000
		_:
			return 0


func is_skin_unlocked(skin_id: int) -> bool:
	if skin_id < 0 or skin_id > 3:
		return false
	if dev_mode or skin_id == 0:
		return true
	for s in unlocked_skins:
		if int(s) == skin_id:
			return true
	return false


func unlock_or_select_skin(skin_id: int) -> bool:
	if skin_id < 0 or skin_id > 3:
		return false
	if is_skin_unlocked(skin_id):
		selected_skin = skin_id
		save_data()
		data_changed.emit()
		return true
	var cost := get_skin_cost(skin_id)
	if total_gold < cost:
		return false
	total_gold -= cost
	if not unlocked_skins.has(skin_id):
		unlocked_skins.append(skin_id)
	selected_skin = skin_id
	save_data()
	data_changed.emit()
	return true


func record_bestiary_kill(key: String, amount: int = 1) -> void:
	if key.is_empty() or amount <= 0:
		return
	bestiary_kills[key] = int(bestiary_kills.get(key, 0)) + amount
	data_changed.emit()


func get_bestiary_kills(key: String) -> int:
	return int(bestiary_kills.get(key, 0))


func get_starting_soldiers() -> int:
	return 1 + upgrade_start_squad


func get_damage_multiplier() -> float:
	return (1.0 + float(upgrade_damage) * 0.20) * get_prestige_multiplier()


func get_shoot_range() -> float:
	# Starts short (20 m) and grows +3.5 m per Range upgrade level (capped at 68 m).
	return minf(68.0, 20.0 + float(upgrade_range) * 3.5)


func get_gold_multiplier() -> float:
	return (1.0 + float(upgrade_gold_value) * 0.25) * get_prestige_multiplier()


func get_upgrade_cost(upgrade_key: String) -> int:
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
	return dev_mode or total_gold >= get_upgrade_cost(upgrade_key)


func has_affordable_upgrade() -> bool:
	return (
		can_afford_upgrade("start_squad")
		or can_afford_upgrade("damage")
		or can_afford_upgrade("range")
		or can_afford_upgrade("gold_value")
	)


func buy_upgrade(upgrade_key: String) -> bool:
	if not dev_mode:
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


func set_dev_mode(enabled: bool) -> void:
	if enabled:
		if not dev_mode:
			dev_backup = {
				"selected_level": selected_level,
				"unlocked_level": unlocked_level,
				"total_gold": total_gold,
				"upgrade_start_squad": upgrade_start_squad,
				"upgrade_damage": upgrade_damage,
				"upgrade_range": upgrade_range,
				"upgrade_gold_value": upgrade_gold_value,
				"selected_weapon": selected_weapon,
			}
		dev_mode = true
	else:
		dev_mode = false
		if not dev_backup.is_empty():
			selected_level = maxi(1, int(dev_backup.get("selected_level", selected_level)))
			unlocked_level = maxi(1, int(dev_backup.get("unlocked_level", unlocked_level)))
			total_gold = maxi(0, int(dev_backup.get("total_gold", total_gold)))
			upgrade_start_squad = maxi(0, int(dev_backup.get("upgrade_start_squad", upgrade_start_squad)))
			upgrade_damage = maxi(0, int(dev_backup.get("upgrade_damage", upgrade_damage)))
			upgrade_range = maxi(0, int(dev_backup.get("upgrade_range", upgrade_range)))
			upgrade_gold_value = maxi(0, int(dev_backup.get("upgrade_gold_value", upgrade_gold_value)))
			selected_weapon = clampi(int(dev_backup.get("selected_weapon", 0)), 0, 5)
			dev_backup = {}
		selected_level = clampi(selected_level, 1, unlocked_level)
		if not is_weapon_unlocked(selected_weapon):
			selected_weapon = 0
		if not is_skin_unlocked(selected_skin):
			selected_skin = 0
	save_data()
	data_changed.emit()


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
	challenges_completed_total = 0
	active_challenges.clear()
	challenge_day_key = ""
	prestige_level = 0
	selected_skin = 0
	unlocked_skins = [0]
	bestiary_kills.clear()
	selected_weapon = 0
	upgrade_start_squad = 0
	upgrade_damage = 0
	upgrade_range = 0
	upgrade_gold_value = 0
	save_data()
	data_changed.emit()


func _get_external_save_path() -> String:
	var docs_dir := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs_dir.is_empty():
		return ""
	return docs_dir.path_join(EXTERNAL_FOLDER_NAME).path_join(EXTERNAL_FILE_NAME)


func _build_payload() -> Dictionary:
	return {
		"save_version": SAVE_SCHEMA_VERSION,
		"updated_at": updated_at,
		"total_gold": total_gold,
		"unlocked_level": unlocked_level,
		"selected_level": selected_level,
		"best_endless_kills": best_endless_kills,
		"best_endless_distance": best_endless_distance,
		"missions_completed_total": missions_completed_total,
		"active_missions": active_missions,
		"challenges_completed_total": challenges_completed_total,
		"active_challenges": active_challenges,
		"challenge_day_key": challenge_day_key,
		"prestige_level": prestige_level,
		"selected_skin": selected_skin,
		"unlocked_skins": unlocked_skins,
		"bestiary_kills": bestiary_kills,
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
		"graphics_quality": graphics_quality,
		"fps_limit": fps_limit,
		"selected_weapon": selected_weapon,
		"tutorial_seen": tutorial_seen,
		"skipped_update_version": skipped_update_version,
		"dev_mode": dev_mode,
		"dev_backup": dev_backup,
	}


func _apply_payload(d: Dictionary) -> void:
	updated_at = int(d.get("updated_at", 0))
	total_gold = maxi(0, int(d.get("total_gold", 0)))
	unlocked_level = maxi(1, int(d.get("unlocked_level", 1)))
	dev_mode = bool(d.get("dev_mode", false))
	var raw_backup = d.get("dev_backup", {})
	dev_backup = raw_backup if typeof(raw_backup) == TYPE_DICTIONARY else {}
	if dev_mode:
		selected_level = maxi(1, int(d.get("selected_level", 1)))
	else:
		selected_level = clampi(int(d.get("selected_level", 1)), 1, unlocked_level)
	best_endless_kills = maxi(0, int(d.get("best_endless_kills", 0)))
	best_endless_distance = maxi(0, int(d.get("best_endless_distance", 0)))
	missions_completed_total = maxi(0, int(d.get("missions_completed_total", 0)))

	var saved_m = d.get("active_missions", [])
	if typeof(saved_m) == TYPE_ARRAY:
		active_missions = saved_m
	else:
		active_missions = []

	challenges_completed_total = maxi(0, int(d.get("challenges_completed_total", 0)))
	var saved_c = d.get("active_challenges", [])
	if typeof(saved_c) == TYPE_ARRAY:
		active_challenges = saved_c
	else:
		active_challenges = []
	challenge_day_key = str(d.get("challenge_day_key", ""))

	prestige_level = maxi(0, int(d.get("prestige_level", 0)))

	unlocked_skins = [0]
	var saved_skins = d.get("unlocked_skins", [0])
	if typeof(saved_skins) == TYPE_ARRAY:
		for s in saved_skins:
			var sid := int(s)
			if sid >= 0 and sid <= 3 and not unlocked_skins.has(sid):
				unlocked_skins.append(sid)
	var raw_skin := clampi(int(d.get("selected_skin", 0)), 0, 3)
	selected_skin = raw_skin if is_skin_unlocked(raw_skin) else 0

	bestiary_kills = {}
	var raw_bestiary = d.get("bestiary_kills", {})
	if typeof(raw_bestiary) == TYPE_DICTIONARY:
		for k in raw_bestiary.keys():
			bestiary_kills[str(k)] = maxi(0, int(raw_bestiary[k]))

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
	graphics_quality = clampi(int(d.get("graphics_quality", 1)), 0, 2)
	var raw_fps := int(d.get("fps_limit", 60))
	fps_limit = raw_fps if raw_fps in [0, 30, 45, 60] else 60
	var raw_w := clampi(int(d.get("selected_weapon", 0)), 0, 5)
	selected_weapon = raw_w if is_weapon_unlocked(raw_w) else 0
	tutorial_seen = bool(d.get("tutorial_seen", false))
	skipped_update_version = str(d.get("skipped_update_version", ""))


func save_data() -> void:
	updated_at = int(Time.get_unix_time_from_system())
	var json_str := JSON.stringify(_build_payload(), "\t")

	# 1. Atomic write to primary user://save_data.json + backup copy
	var tmp := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if tmp != null:
		tmp.store_string(json_str)
		tmp.flush()
		tmp.close()

		var user_dir := DirAccess.open("user://")
		if user_dir != null:
			if FileAccess.file_exists(SAVE_PATH):
				user_dir.copy(SAVE_PATH, BACKUP_PATH)
			user_dir.rename(TMP_PATH, SAVE_PATH)

	# 2. Mirror to external Documents/GameForDunia/save_data.json (survives reinstalls)
	var ext_ok := _write_external_mirror(json_str)
	if ext_ok:
		last_save_location_status = "Auto-zapis: lokalny + kopia w Dokumentach ✓"
	else:
		last_save_location_status = "Auto-zapis: lokalny (user://) ✓"


func _write_external_mirror(json_str: String) -> bool:
	var ext_path := _get_external_save_path()
	if ext_path.is_empty():
		return false

	var folder := ext_path.get_base_dir()
	var err := DirAccess.make_dir_recursive_absolute(folder)
	if err != OK and not DirAccess.dir_exists_absolute(folder):
		return false

	var f := FileAccess.open(ext_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_str)
	f.flush()
	f.close()
	return true


func _read_json_dict(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}


func _score_save(d: Dictionary) -> int:
	if d.is_empty():
		return -1
	var ts := int(d.get("updated_at", 0))
	if ts > 0:
		return ts
	# Fallback score for legacy v1 saves without updated_at
	return (
		int(d.get("unlocked_level", 1)) * 10000
		+ int(d.get("total_gold", 0))
		+ int(d.get("upgrade_start_squad", 0)) * 500
		+ int(d.get("upgrade_damage", 0)) * 500
	)


func load_data() -> void:
	var candidates: Array[Dictionary] = [
		_read_json_dict(SAVE_PATH),
		_read_json_dict(BACKUP_PATH),
		_read_json_dict(_get_external_save_path()),
	]

	var best: Dictionary = {}
	var best_score := -1
	for c in candidates:
		var sc := _score_save(c)
		if sc > best_score:
			best_score = sc
			best = c

	if not best.is_empty():
		_apply_payload(best)
		# Immediately sync the freshest save across all locations (migrates v1 -> v2 too!)
		save_data()
		data_changed.emit()


func export_save_code() -> String:
	updated_at = int(Time.get_unix_time_from_system())
	var raw := JSON.stringify(_build_payload())
	return Marshalls.utf8_to_base64(raw)


func import_save_code(code: String) -> bool:
	var trimmed := code.strip_edges()
	if trimmed.is_empty():
		return false
	var decoded := Marshalls.base64_to_utf8(trimmed)
	if decoded.is_empty():
		return false
	var parsed = JSON.parse_string(decoded)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	if not d.has("unlocked_level") or not d.has("total_gold"):
		return false

	_apply_payload(d)
	save_data()
	data_changed.emit()
	return true
