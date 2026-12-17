class_name GameManager
extends Node
## Top-level game flow controller (Main Menu -> Settings / Credits -> Active Run -> Victory / Defeat).
##
## Coordinates SaveManager, AudioManager, LevelConfig (auto-generated infinite levels
## with very slow difficulty ramp), InfiniteHighway, SquadController, LaneObjectSpawner,
## CombatManager, CameraController, and UI.

enum GameState {
	MENU,
	PLAYING,
	VICTORY,
	DEFEAT,
}

@onready var save_manager: SaveManager = %SaveManager
@onready var audio_manager: AudioManager = %AudioManager
@onready var camera: CameraController = %Camera3D
@onready var highway: InfiniteHighway = %InfiniteHighway
@onready var squad: SquadController = %Squad
@onready var lane_spawner: LaneObjectSpawner = %LaneObjectSpawner
@onready var combat: CombatManager = %CombatManager

# In-Game HUD
@onready var hud_top: Control = %TopPanel
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var progress_label: Label = %ProgressLabel
@onready var stats_label: Label = %StatsLabel
@onready var hud_gold_label: Label = %HudGoldLabel
@onready var btn_mute_hud: Button = %BtnMuteHud

# Main Menu
@onready var menu_panel: Control = %MainMenuPanel
@onready var menu_gold_label: Label = %MenuGoldLabel
@onready var menu_level_label: Label = %MenuLevelLabel
@onready var menu_level_info: Label = %MenuLevelInfo
@onready var btn_upg_squad: Button = %BtnUpgSquad
@onready var btn_upg_damage: Button = %BtnUpgDamage
@onready var btn_upg_gold: Button = %BtnUpgGold

# Settings & Credits
@onready var settings_panel: Control = %SettingsPanel
@onready var btn_settings_mute: Button = %BtnSettingsMute
@onready var volume_label: Label = %VolumeLabel
@onready var volume_slider: HSlider = %VolumeSlider
@onready var btn_settings_shake: Button = %BtnSettingsShake
@onready var sens_label: Label = %SensLabel
@onready var sens_slider: HSlider = %SensSlider
@onready var btn_reset_save: Button = %BtnResetSave
@onready var credits_panel: Control = %CreditsPanel

# End Screen (Victory / Defeat)
@onready var end_panel: Control = %EndScreenPanel
@onready var end_title: Label = %EndTitle
@onready var end_summary: Label = %EndSummary
@onready var btn_end_primary: Button = %BtnEndPrimary

var state: GameState = GameState.MENU
var _current_level: LevelConfig
var _reset_confirm_pending: bool = false


func _ready() -> void:
	_apply_saved_settings()

	if lane_spawner != null:
		lane_spawner.setup(highway)

	if combat != null:
		combat.setup(squad, highway, lane_spawner, audio_manager, camera)
		combat.game_over.connect(_on_combat_game_over)

	if save_manager != null:
		save_manager.data_changed.connect(_refresh_menu_ui)

	_enter_menu()


func _apply_saved_settings() -> void:
	if save_manager == null:
		return
	if audio_manager != null:
		audio_manager.is_muted = save_manager.is_muted
		audio_manager.master_volume = save_manager.sfx_volume
	if camera != null:
		camera.shake_enabled = save_manager.camera_shake_enabled
	if squad != null:
		squad.drag_sensitivity = save_manager.drag_sensitivity


func _process(_delta: float) -> void:
	if state != GameState.PLAYING:
		return

	_update_hud()

	if _current_level != null and highway != null:
		if highway.distance_traveled >= _current_level.target_distance:
			_trigger_victory()


func _enter_menu() -> void:
	state = GameState.MENU
	_reset_confirm_pending = false

	if highway != null:
		highway.is_scrolling = true
		highway.scroll_speed = 6.0
		highway.distance_traveled = 0.0

	if combat != null:
		combat.stop_run(true)

	if squad != null:
		squad.reset_position()
		squad.set_process(false)
		squad.set_process_unhandled_input(false)
		if squad.formation != null:
			var start_cnt := save_manager.get_starting_soldiers() if save_manager != null else 6
			squad.formation.set_soldier_count(start_cnt, true)

	if menu_panel != null:
		menu_panel.visible = true
	if settings_panel != null:
		settings_panel.visible = false
	if credits_panel != null:
		credits_panel.visible = false
	if hud_top != null:
		hud_top.visible = false
	if end_panel != null:
		end_panel.visible = false

	_refresh_menu_ui()


func _start_selected_level() -> void:
	var level_id := save_manager.selected_level if save_manager != null else 1
	_current_level = LevelConfig.get_level(level_id)
	state = GameState.PLAYING

	_apply_saved_settings()

	if menu_panel != null:
		menu_panel.visible = false
	if settings_panel != null:
		settings_panel.visible = false
	if credits_panel != null:
		credits_panel.visible = false
	if end_panel != null:
		end_panel.visible = false
	if hud_top != null:
		hud_top.visible = true

	if highway != null:
		highway.distance_traveled = 0.0
		highway.scroll_speed = _current_level.scroll_speed
		highway.is_scrolling = true

	if squad != null:
		squad.reset_position()
		squad.set_process(true)
		squad.set_process_unhandled_input(true)
		if squad.formation != null:
			var start_cnt := save_manager.get_starting_soldiers() if save_manager != null else 6
			squad.formation.set_soldier_count(start_cnt, true)

	if combat != null:
		var dmg_mult := save_manager.get_damage_multiplier() if save_manager != null else 1.0
		var gold_mult := save_manager.get_gold_multiplier() if save_manager != null else 1.0
		combat.start_run(_current_level, dmg_mult, gold_mult)

	_update_hud()


func _trigger_victory() -> void:
	state = GameState.VICTORY
	if highway != null:
		highway.is_scrolling = false
	if squad != null:
		squad.set_process(false)
		squad.set_process_unhandled_input(false)
	if combat != null:
		combat.stop_run(false)

	var kills := combat.total_kills if combat != null else 0
	var run_gold := combat.run_gold if combat != null else 0
	var bonus := _current_level.victory_bonus_gold if _current_level != null else 25
	var total_earned := run_gold + bonus

	if save_manager != null:
		save_manager.add_gold(total_earned)
		if _current_level != null:
			save_manager.record_level_victory(_current_level.level_id)
			save_manager.selected_level = _current_level.level_id + 1
			save_manager.save_data()

	if audio_manager != null:
		audio_manager.play("victory", -3.0, 0.0, 200)

	if end_title != null:
		end_title.text = "ZWYCIĘSTWO!"
		end_title.add_theme_color_override("font_color", Color(0.32, 0.96, 0.56, 1.0))
	if end_summary != null:
		end_summary.text = "%s (%s) ukończony!\nPokonane zombie: %d\nZłoto z biegu: +%d   |   Premia: +%d\nRazem zdobyto: +%d złota" % [
			_current_level.title, _current_level.sector_name, kills, run_gold, bonus, total_earned
		]
	if btn_end_primary != null:
		btn_end_primary.text = "LEVEL %d  ▶" % (_current_level.level_id + 1)
	if end_panel != null:
		end_panel.visible = true


func _on_combat_game_over(total_kills: int, wave_reached: int, run_gold: int) -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.DEFEAT

	if highway != null:
		highway.is_scrolling = false
	if squad != null:
		squad.set_process(false)
		squad.set_process_unhandled_input(false)

	var dist := int(highway.distance_traveled) if highway != null else 0
	if save_manager != null:
		save_manager.add_gold(run_gold)

	if audio_manager != null:
		audio_manager.play("defeat", -4.0, 0.0, 200)

	if end_title != null:
		end_title.text = "PORAŻKA"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.38, 1.0))
	if end_summary != null:
		end_summary.text = "%s (Fala %d)\nPokonane zombie: %d   |   Dystans: %d m\nZachowane złoto: +%d" % [
			_current_level.title if _current_level != null else "Bieg",
			wave_reached, total_kills, dist, run_gold
		]
	if btn_end_primary != null:
		btn_end_primary.text = "SPRÓBUJ PONOWNIE"
	if end_panel != null:
		end_panel.visible = true


func _update_hud() -> void:
	if _current_level == null:
		return

	var dist := highway.distance_traveled if highway != null else 0.0
	if progress_bar != null:
		progress_bar.max_value = _current_level.target_distance
		progress_bar.value = minf(dist, _current_level.target_distance)

	if progress_label != null:
		var pct := int(clampf(dist / maxf(1.0, _current_level.target_distance), 0.0, 1.0) * 100.0)
		progress_label.text = "%s (%s)  •  %d%% (%d / %d m)" % [
			_current_level.title, _current_level.sector_name, pct, int(dist), int(_current_level.target_distance)
		]

	if hud_gold_label != null and combat != null:
		hud_gold_label.text = "ZŁOTO: %d" % combat.run_gold

	if stats_label != null and combat != null and squad != null and squad.formation != null:
		var fps := Engine.get_frames_per_second()
		stats_label.text = "Oddział: %d   |   Fala: %d   |   Zabici: %d   |   FPS: %d" % [
			squad.formation.get_soldier_count(), combat.current_wave, combat.total_kills, fps
		]


func _refresh_menu_ui() -> void:
	if save_manager == null:
		return

	var cfg := LevelConfig.get_level(save_manager.selected_level)

	if menu_gold_label != null:
		menu_gold_label.text = "ZŁOTO: %d" % save_manager.total_gold
	if menu_level_label != null:
		menu_level_label.text = "LEVEL %d" % cfg.level_id
	if menu_level_info != null:
		menu_level_info.text = "%s  •  Cel: %d m  •  Trudność: %.2fx  •  +%d zł" % [
			cfg.sector_name, int(cfg.target_distance), cfg.difficulty, cfg.victory_bonus_gold
		]

	if btn_upg_squad != null:
		var cost := save_manager.get_upgrade_cost("start_squad")
		btn_upg_squad.text = "ODDZIAŁ STARTOWY (Poz. %d → %d jedn.)  •  %d zł" % [
			save_manager.upgrade_start_squad, save_manager.get_starting_soldiers() + 2, cost
		]
		btn_upg_squad.disabled = not save_manager.can_afford_upgrade("start_squad")

	if btn_upg_damage != null:
		var cost := save_manager.get_upgrade_cost("damage")
		btn_upg_damage.text = "OBRAŻENIA (Poz. %d → +%d%%)  •  %d zł" % [
			save_manager.upgrade_damage, int((save_manager.upgrade_damage + 1) * 20), cost
		]
		btn_upg_damage.disabled = not save_manager.can_afford_upgrade("damage")

	if btn_upg_gold != null:
		var cost := save_manager.get_upgrade_cost("gold_value")
		btn_upg_gold.text = "WARTOŚĆ ZŁOTA (Poz. %d → +%d%%)  •  %d zł" % [
			save_manager.upgrade_gold_value, int((save_manager.upgrade_gold_value + 1) * 25), cost
		]
		btn_upg_gold.disabled = not save_manager.can_afford_upgrade("gold_value")

	_refresh_settings_ui()


func _refresh_settings_ui() -> void:
	if save_manager == null:
		return

	if btn_mute_hud != null:
		btn_mute_hud.text = "🔇" if save_manager.is_muted else "🔊"
	if btn_settings_mute != null:
		btn_settings_mute.text = "DŹWIĘK (SFX): WYŁ." if save_manager.is_muted else "DŹWIĘK (SFX): WŁ."
	if volume_slider != null:
		volume_slider.set_value_no_signal(save_manager.sfx_volume * 100.0)
	if volume_label != null:
		volume_label.text = "Głośność SFX: %d%%" % int(round(save_manager.sfx_volume * 100.0))
	if btn_settings_shake != null:
		btn_settings_shake.text = "WSTRZĄSY KAMERY: WŁ." if save_manager.camera_shake_enabled else "WSTRZĄSY KAMERY: WYŁ."
	if sens_slider != null:
		sens_slider.set_value_no_signal(save_manager.drag_sensitivity)
	if sens_label != null:
		sens_label.text = "Czułość sterowania: %.2fx" % save_manager.drag_sensitivity
	if btn_reset_save != null:
		btn_reset_save.text = "KLIKNIJ PONOWNIE, ABY POTWIERDZIĆ!" if _reset_confirm_pending else "RESETUJ POSTĘP"


# --- Main Menu & Run Callbacks ---

func _on_btn_start_pressed() -> void:
	_start_selected_level()


func _on_btn_prev_level_pressed() -> void:
	if save_manager == null:
		return
	save_manager.selected_level = maxi(1, save_manager.selected_level - 1)
	save_manager.save_data()
	_refresh_menu_ui()


func _on_btn_next_level_pressed() -> void:
	if save_manager == null:
		return
	save_manager.selected_level = mini(save_manager.unlocked_level, save_manager.selected_level + 1)
	save_manager.save_data()
	_refresh_menu_ui()


func _on_btn_upg_squad_pressed() -> void:
	if save_manager != null and save_manager.buy_upgrade("start_squad"):
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)
		if squad != null and squad.formation != null:
			squad.formation.set_soldier_count(save_manager.get_starting_soldiers(), true)


func _on_btn_upg_damage_pressed() -> void:
	if save_manager != null and save_manager.buy_upgrade("damage"):
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)


func _on_btn_upg_gold_pressed() -> void:
	if save_manager != null and save_manager.buy_upgrade("gold_value"):
		if audio_manager != null:
			audio_manager.play("gold", -5.0, 0.05, 50)


func _on_btn_back_to_menu_pressed() -> void:
	_enter_menu()


func _on_btn_end_primary_pressed() -> void:
	_start_selected_level()


# --- Settings & Credits Callbacks ---

func _on_btn_open_settings_pressed() -> void:
	_reset_confirm_pending = false
	if settings_panel != null:
		settings_panel.visible = true
	if credits_panel != null:
		credits_panel.visible = false
	_refresh_settings_ui()


func _on_btn_close_settings_pressed() -> void:
	_reset_confirm_pending = false
	if settings_panel != null:
		settings_panel.visible = false


func _on_btn_open_credits_pressed() -> void:
	_reset_confirm_pending = false
	if settings_panel != null:
		settings_panel.visible = false
	if credits_panel != null:
		credits_panel.visible = true


func _on_btn_close_credits_pressed() -> void:
	if credits_panel != null:
		credits_panel.visible = false
	if settings_panel != null:
		settings_panel.visible = true


func _on_btn_toggle_mute_pressed() -> void:
	if save_manager == null:
		return
	save_manager.is_muted = not save_manager.is_muted
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_volume_slider_changed(value: float) -> void:
	if save_manager == null:
		return
	save_manager.sfx_volume = clampf(value / 100.0, 0.0, 1.0)
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_btn_toggle_shake_pressed() -> void:
	if save_manager == null:
		return
	save_manager.camera_shake_enabled = not save_manager.camera_shake_enabled
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_sens_slider_changed(value: float) -> void:
	if save_manager == null:
		return
	save_manager.drag_sensitivity = clampf(value, 0.7, 2.2)
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_btn_reset_save_pressed() -> void:
	if save_manager == null:
		return
	if not _reset_confirm_pending:
		_reset_confirm_pending = true
		_refresh_settings_ui()
		return

	_reset_confirm_pending = false
	save_manager.reset_progress()
	if squad != null and squad.formation != null:
		squad.formation.set_soldier_count(save_manager.get_starting_soldiers(), true)
	_refresh_menu_ui()
