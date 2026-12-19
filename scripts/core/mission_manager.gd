class_name MissionManager
extends Node
## Manages 3 rotating run missions/bounties that award bonus gold.

signal missions_updated
signal challenges_updated

const MISSION_TEMPLATES: Array[Dictionary] = [
	{"type": "flip_red_gates", "title": "Przełącz %d czerwone bramki", "base_target": 2, "reward": 35},
	{"type": "activate_giants", "title": "Aktywuj %d Gigantów", "base_target": 2, "reward": 45},
	{"type": "break_barricades", "title": "Zniszcz %d barykad", "base_target": 3, "reward": 40},
	{"type": "kill_zombies", "title": "Pokonaj %d zombie", "base_target": 40, "reward": 35},
	{"type": "collect_gold", "title": "Zbierz %d złota w biegu", "base_target": 30, "reward": 30},
	{"type": "collect_powerups", "title": "Zbierz %d skrzynie wzmocnień", "base_target": 2, "reward": 40},
]

const CHALLENGE_TEMPLATES: Array[Dictionary] = [
	{"type": "kill_zombies", "title": "Wyzwanie: Pokonaj %d zombie", "target": 150, "reward": 120},
	{"type": "kill_bosses", "title": "Wyzwanie: Pokonaj %d bossów", "target": 2, "reward": 150},
	{"type": "complete_levels", "title": "Wyzwanie: Ukończ %d poziomów", "target": 3, "reward": 140},
	{"type": "collect_gold", "title": "Wyzwanie: Zbierz %d złota", "target": 250, "reward": 110},
	{"type": "break_barricades", "title": "Wyzwanie: Zniszcz %d barykad", "target": 12, "reward": 100},
	{"type": "activate_giants", "title": "Wyzwanie: Aktywuj %d Gigantów", "target": 6, "reward": 110},
	{"type": "flip_red_gates", "title": "Wyzwanie: Przełącz %d czerwone bramki", "target": 8, "reward": 100},
]

var _save: SaveManager


func setup(save_manager: SaveManager) -> void:
	_save = save_manager
	_ensure_three_missions()
	_ensure_daily_challenges()


func _ensure_three_missions() -> void:
	if _save == null:
		return
	var changed := false
	while _save.active_missions.size() < 3:
		_save.active_missions.append(_generate_mission())
		changed = true
	if changed:
		_save.save_data()
		missions_updated.emit()


func _ensure_daily_challenges() -> void:
	if _save == null:
		return
	var today := Time.get_date_string_from_system()
	if _save.challenge_day_key == today and _save.active_challenges.size() >= 3:
		return
	_save.challenge_day_key = today
	_save.active_challenges.clear()
	var pool := CHALLENGE_TEMPLATES.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = today.hash()
	while _save.active_challenges.size() < 3 and not pool.is_empty():
		var idx := rng.randi_range(0, pool.size() - 1)
		var tpl: Dictionary = pool[idx]
		pool.remove_at(idx)
		var target: int = int(tpl["target"])
		_save.active_challenges.append({
			"type": str(tpl["type"]),
			"title": str(tpl["title"]) % target,
			"target": target,
			"progress": 0,
			"reward": int(tpl["reward"]),
			"claimed": false,
		})
	_save.save_data()
	challenges_updated.emit()


func _generate_mission() -> Dictionary:
	var used_types: Array[String] = []
	if _save != null:
		for m in _save.active_missions:
			if typeof(m) == TYPE_DICTIONARY:
				used_types.append(str(m.get("type", "")))

	var candidates: Array[Dictionary] = []
	for tpl in MISSION_TEMPLATES:
		if not used_types.has(str(tpl["type"])):
			candidates.append(tpl)
	if candidates.is_empty():
		candidates = MISSION_TEMPLATES.duplicate()

	var picked: Dictionary = candidates[randi() % candidates.size()]
	var scale_tier := (_save.missions_completed_total / 3) if _save != null else 0
	var target: int = int(picked["base_target"]) + scale_tier * maxi(1, int(picked["base_target"]) / 3)
	var reward: int = int(picked["reward"]) + scale_tier * 12

	return {
		"type": str(picked["type"]),
		"title": str(picked["title"]) % target,
		"target": target,
		"progress": 0,
		"reward": reward,
	}


func record_event(event_type: String, amount: int = 1) -> void:
	if _save == null or amount <= 0:
		return
	_ensure_three_missions()
	_ensure_daily_challenges()
	var missions_dirty := false
	for m in _save.active_missions:
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str(m.get("type", "")) == event_type:
			var cur := int(m.get("progress", 0))
			var tgt := int(m.get("target", 1))
			if cur < tgt:
				m["progress"] = mini(tgt, cur + amount)
				missions_dirty = true

	var challenges_dirty := false
	for c in _save.active_challenges:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		if bool(c.get("claimed", false)):
			continue
		if str(c.get("type", "")) == event_type:
			var cur := int(c.get("progress", 0))
			var tgt := int(c.get("target", 1))
			if cur < tgt:
				c["progress"] = mini(tgt, cur + amount)
				challenges_dirty = true

	if missions_dirty or challenges_dirty:
		_save.save_data()
	if missions_dirty:
		missions_updated.emit()
	if challenges_dirty:
		challenges_updated.emit()


func get_missions() -> Array:
	_ensure_three_missions()
	return _save.active_missions if _save != null else []


func has_claimable_mission() -> bool:
	for m in get_missions():
		if typeof(m) == TYPE_DICTIONARY:
			if int(m.get("progress", 0)) >= int(m.get("target", 1)):
				return true
	return false


func claim_mission(slot_index: int) -> int:
	if _save == null or slot_index < 0 or slot_index >= _save.active_missions.size():
		return 0
	var m = _save.active_missions[slot_index]
	if typeof(m) != TYPE_DICTIONARY:
		return 0
	if int(m.get("progress", 0)) < int(m.get("target", 1)):
		return 0

	var reward := int(m.get("reward", 30))
	_save.missions_completed_total += 1
	_save.active_missions[slot_index] = _generate_mission()
	_save.add_gold(reward)
	missions_updated.emit()
	return reward


func get_challenges() -> Array:
	_ensure_daily_challenges()
	return _save.active_challenges if _save != null else []


func has_claimable_challenge() -> bool:
	for c in get_challenges():
		if typeof(c) == TYPE_DICTIONARY:
			if not bool(c.get("claimed", false)) and int(c.get("progress", 0)) >= int(c.get("target", 1)):
				return true
	return false


func claim_challenge(slot_index: int) -> int:
	if _save == null:
		return 0
	_ensure_daily_challenges()
	if slot_index < 0 or slot_index >= _save.active_challenges.size():
		return 0
	var c = _save.active_challenges[slot_index]
	if typeof(c) != TYPE_DICTIONARY:
		return 0
	if bool(c.get("claimed", false)):
		return 0
	if int(c.get("progress", 0)) < int(c.get("target", 1)):
		return 0

	var reward := int(c.get("reward", 100))
	c["claimed"] = true
	_save.challenges_completed_total += 1
	_save.add_gold(reward)
	challenges_updated.emit()
	return reward
