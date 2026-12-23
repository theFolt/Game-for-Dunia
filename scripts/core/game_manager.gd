class_name GameManager
extends Node
## Top-level game flow & mobile UI controller.
##
## Features:
## - Live 3D highway & squad visible behind the Main Menu
## - Android Notch / Safe Area top inset handling
## - Separate Upgrades, Missions (Bounties), Level Jump Grid, Settings, Credits & Pause modals
## - Mini-Boss battles every 5 levels + unlockable Endless mode
## - Contextual HUD pills (Giant timer, Power-Up / Shield), red damage vignette & first-run swipe hint

enum GameState {
	MENU,
	PLAYING,
	PAUSED,
	ENDING,
	GOLD_RUSH,
	VICTORY,
	DEFEAT,
}

@onready var save_manager: SaveManager = %SaveManager
@onready var mission_manager: MissionManager = %MissionManager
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
@onready var hud_gold_label: Label = %HudGoldLabel
@onready var hud_fps_label: Label = %HudFpsLabel
@onready var boss_bar_container: Control = %BossBarContainer
@onready var boss_hp_bar: ProgressBar = %BossHpBar
@onready var boss_hp_label: Label = %BossHpLabel
@onready var status_pills_row: Control = %StatusPillsRow
@onready var giant_pill: Label = %GiantPill
@onready var powerup_pill: Label = %PowerUpPill
@onready var shield_pill: Label = %ShieldPill
@onready var adrenaline_pill: Label = %AdrenalinePill
@onready var swipe_hint_label: Label = %SwipeHintLabel
@onready var boss_warning_overlay: Control = %BossWarningOverlay
@onready var boss_warning_timer_bar: ProgressBar = %BossWarningTimerBar
@onready var perk_select_overlay: Control = %PerkSelectOverlay
@onready var btn_perk_0: Button = %BtnPerk0
@onready var btn_perk_1: Button = %BtnPerk1
@onready var btn_perk_2: Button = %BtnPerk2
@onready var tutorial_overlay: Control = %TutorialOverlay
@onready var tutorial_header: Label = %TutorialHeader
@onready var tutorial_image: TextureRect = %TutorialImage
@onready var tutorial_title: Label = %TutorialTitle
@onready var tutorial_body: Label = %TutorialBody
@onready var tutorial_dots: Label = %TutorialDots
@onready var btn_tut_prev: Button = %BtnTutPrev
@onready var btn_tut_next: Button = %BtnTutNext
@onready var damage_vignette: ColorRect = %DamageVignette

# Live-3D Main Menu
@onready var menu_panel: Control = %MainMenuPanel
@onready var menu_top_bar: Control = %MenuTopBar
@onready var menu_gold_label: Label = %MenuGoldLabel
@onready var menu_level_btn: Button = %BtnLevelBadge
@onready var menu_level_info: Label = %MenuLevelInfo
@onready var btn_start: Button = %BtnStart
@onready var btn_open_upgrades: Button = %BtnOpenUpgrades
@onready var btn_open_missions: Button = %BtnOpenMissions
@onready var btn_endless: Button = %BtnEndless
@onready var btn_weapon_select: Button = %BtnWeaponSelect

# Modals: Upgrades, Missions, Level Grid, Pause, Settings, Credits, End Screen
@onready var upgrades_panel: Control = %UpgradesPanel
@onready var upg_gold_label: Label = %UpgGoldLabel
@onready var btn_upg_squad: Button = %BtnUpgSquad
@onready var btn_upg_damage: Button = %BtnUpgDamage
@onready var btn_upg_range: Button = %BtnUpgRange
@onready var btn_upg_gold: Button = %BtnUpgGold

@onready var missions_panel: Control = %MissionsPanel
@onready var missions_list_vbox: VBoxContainer = %MissionsListVBox

@onready var level_select_panel: Control = %LevelSelectPanel
@onready var level_grid: GridContainer = %LevelGrid

@onready var pause_panel: Control = %PausePanel

@onready var settings_panel: Control = %SettingsPanel
@onready var btn_settings_mute: Button = %BtnSettingsMute
@onready var volume_label: Label = %VolumeLabel
@onready var volume_slider: HSlider = %VolumeSlider
@onready var music_label: Label = %MusicLabel
@onready var music_slider: HSlider = %MusicSlider
@onready var btn_settings_shake: Button = %BtnSettingsShake
@onready var btn_settings_haptics: Button = %BtnSettingsHaptics
@onready var btn_settings_fps: Button = %BtnSettingsFps
@onready var btn_settings_graphics: Button = %BtnSettingsGraphics
@onready var btn_settings_fps_limit: Button = %BtnSettingsFpsLimit
@onready var sens_label: Label = %SensLabel
@onready var sens_slider: HSlider = %SensSlider
@onready var save_status_label: Label = %SaveStatusLabel
@onready var btn_reset_save: Button = %BtnResetSave

@onready var world_environment: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
@onready var directional_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D") as DirectionalLight3D
@onready var day_night_cycle: DayNightCycle = get_node_or_null("DayNightCycle") as DayNightCycle

@onready var credits_panel: Control = %CreditsPanel
@onready var btn_exit_dev_credits: Button = %BtnExitDevCredits
@onready var btn_exit_dev_settings: Button = %BtnExitDevSettings
@onready var dev_passcode_panel: Control = %DevPasscodePanel
@onready var dev_code_input: LineEdit = %DevCodeInput
@onready var dev_code_error: Label = %DevCodeError
@onready var patch_notes_panel: Control = %PatchNotesPanel
@onready var patch_notes_body: Label = %PatchNotesBody

@onready var end_panel: Control = %EndScreenPanel
@onready var end_card: Control = %EndCard
@onready var end_title: Label = %EndTitle
@onready var end_summary: Label = %EndSummary
@onready var btn_end_primary: Button = %BtnEndPrimary

var state: GameState = GameState.MENU
var _current_level: LevelConfig
var _reset_confirm_pending: bool = false
var _settings_opened_from_pause: bool = false
var _vignette_alpha: float = 0.0
var _swipe_hint_timer: float = 0.0
var _boss_warning_timer: float = 0.0
var _pulse_time: float = 0.0
var _end_delay_timer: float = 0.0
var _pending_end_is_victory: bool = false
var _pending_defeat_kills: int = 0
var _pending_defeat_wave: int = 1
var _pending_defeat_gold: int = 0
var _slow_mo_timer: float = 0.0
var _gold_rush_timer: float = 0.0
var _gold_rush_spawn_timer: float = 0.0
var _pending_gold_rush: bool = false
var _perk_triggered: bool = false
var _perk_next_endless_wave: int = 3
var _offered_perks: Array[int] = []
var _hud_update_timer: float = 0.0
var _last_hud_gold: int = -999
var _last_hud_fps: int = -1
var _last_progress_text: String = ""
var _last_boss_hp_text: String = ""
var _last_giant_text: String = ""
var _last_powerup_text: String = ""
var _last_shield_charges: int = -1
var _last_adrenaline_text: String = ""

const WEAPON_COUNT: int = 6
const WEAPON_INFO: Array[Dictionary] = [
	{
		"id": 0,
		"name": "KARABIN",
		"unlock_lvl": 1,
		"desc": "Zbalansowana broń bazowa (1.0x obr., 1.0x szybk., 1.0x zasięg).",
	},
	{
		"id": 1,
		"name": "STRZELBA",
		"unlock_lvl": 5,
		"desc": "3 śruciny x 0.36x obr., 0.78x zasięg, 0.85x szybk. — niszczycielska z bliska!",
	},
	{
		"id": 2,
		"name": "LASER",
		"unlock_lvl": 10,
		"desc": "Przebija do 3 wrogów i omija tarcze (0.65x obr., 0.88x szybk.).",
	},
	{
		"id": 3,
		"name": "GRANATNIK",
		"unlock_lvl": 15,
		"desc": "Tymczasowo wyłączony dla wydajności Androida.",
	},
	{
		"id": 4,
		"name": "ŁUK ELEKTRYCZNY",
		"unlock_lvl": 25,
		"desc": "0.70x obr., 0.90x szybk., przeskakuje na 2 pobliskich wrogów (0.50x, omija tarcze).",
	},
	{
		"id": 5,
		"name": "MINIGUN",
		"unlock_lvl": 40,
		"desc": "Ekstremalna szybkostrzelność (1.70x szybk., 0.54x obr.), lekki rozrzut poziomy.",
	},
]

const BESTIARY_ENTRIES: Array[Dictionary] = [
	{"key": "basic", "name": "Zombie Zwykły", "desc": "Podstawowy przeciwnik hordy.", "is_boss": false},
	{"key": "runner", "name": "Biegacz", "desc": "Szybki zombie szarżujący na oddział.", "is_boss": false},
	{"key": "tank", "name": "Tank", "desc": "Ciężko opancerzony zombie o dużym HP.", "is_boss": false},
	{"key": "exploder", "name": "Wybuchowy", "desc": "Eksploduje przy śmierci i rani pobliskich.", "is_boss": false},
	{"key": "shield", "name": "Tarczownik", "desc": "Tarcza blokuje 60% obrażeń (omijana przez Laser/Granatnik/Łuk).", "is_boss": false},
	{"key": "spitter", "name": "Plujka", "desc": "Zatrzymuje się na dystans i pluje kwasem na pasy.", "is_boss": false},
	{"key": "carrier", "name": "Nosiciel", "desc": "Po śmierci wypuszcza 2 szybkich Biegaczy.", "is_boss": false},
	{"key": "boss_colossus", "name": "Boss: Kolos", "desc": "Potężny mutant o miażdżących atakach.", "is_boss": true},
	{"key": "boss_thrower", "name": "Boss: Miotacz", "desc": "Zasypuje pasy pociskami z dystansu.", "is_boss": true},
	{"key": "boss_necromancer", "name": "Boss: Nekromanta", "desc": "Przyzywa wsparcie i rzuca klątwy na pasy.", "is_boss": true},
	{"key": "boss_ice_golem", "name": "Boss: Lodowy Golem", "desc": "Spowalnia szybkostrzelność i mrozi pasy.", "is_boss": true},
	{"key": "boss_bulldozer", "name": "Boss: Mechaniczny Buldożer", "desc": "Opancerzona maszyna wykonująca ciężkie uderzenia pasów.", "is_boss": true},
]

# Dynamic UI nodes (built in code under UI/RootControl)
var _btn_boss_rush: Button
var _btn_open_skins: Button
var _btn_open_bestiary: Button
var _prestige_badge_label: Label
var _weapon_grid_buttons: Array[Button] = []
var _weapon_desc_label: Label
var _btn_prestige: Button
var _skins_panel: Control
var _skins_gold_label: Label
var _skins_list_vbox: VBoxContainer
var _bestiary_panel: Control
var _bestiary_list_vbox: VBoxContainer
var _prestige_panel: Control
var _prestige_info_label: Label
var _weapon_swap_panel: Control
var _weapon_swap_info_label: Label
var _btn_weapon_swap_take: Button
var _btn_weapon_swap_keep: Button
var _pending_swap_weapon_id: int = -1
var _missions_tab_idx: int = 0 # 0=Missions, 1=Daily Challenges
var _btn_tab_missions: Button
var _btn_tab_challenges: Button

const PERK_TITLES: Array[String] = [
	"🔥 POCISKI ZAPALAJĄCE\n+35% Obrażeń w tej rundzie",
	"⚡ SZYBKI SPUST\n+25% Szybkostrzelności w tej rundzie",
	"💠 RYKOSZET\n+1 Przebicie pocisków",
	"🧲 MAGNES NA ZŁOTO\n+25% Złota i większy zasięg zbierania",
	"🪖 WSPARCIE ODDZIAŁU\n+4 Żołnierzy (lub +DMG przy limicie)",
	"🛡 TARCZA TAKTYCZNA\n+2 Tarcze ochronne natychmiast",
]

var _tutorial_page: int = 0
var _tutorial_drag_start_x: float = 0.0
var _tutorial_dragging: bool = false

const TUTORIAL_PAGES: Array[Dictionary] = [
	{
		"title": "STEROWANIE I 3 PASY",
		"body": "Przesuwaj palcem w lewo i w prawo, aby ustawiać oddział na 3 pasach autostrady.\nŻołnierze strzelają automatycznie — unikaj barykad i hordy zombie!",
		"image": "res://assets/sprites/player_soldier/front_idle.png",
	},
	{
		"title": "BRAMKI, ŻETONY I GIGANCI",
		"body": "Wbijaj w niebieskie bramki (+żołnierze / x2) i ostrzeliwuj czerwone, by zmienić je na plus.\nNa pasach pojawią się też 3 żetony ulepszeń oraz cokoły Gigantów do naładowania!",
		"image": "res://assets/sprites/giant_commando/front_idle.png",
	},
	{
		"title": "ZŁOTO, BECZKI I GORĄCZKA",
		"body": "Zbieraj złote bryłki na ulepszenia oraz odblokowanie nowych broni (Lvl 5 – 40).\nStrzelaj w czerwone beczki, by wysadzić całe fale, i ładuj Adrenalinę do trybu Gorączki!",
		"image": "res://assets/sprites/props/gold_ore.png",
	},
	{
		"title": "POJEDYNKI Z BOSSAMI",
		"body": "Co 5 poziomów na środku autostrady czeka Boss (Kolos, Miotacz, Nekromanta, Lodowy Golem lub Buldożer).\nGdy Boss się zatrzyma, unikaj czerwonych stref na pasach — po wygranej czeka Gorączka Złota!",
		"image": "res://assets/sprites/zombie_tank/front_idle.png",
	},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_safe_area_insets()

	if mission_manager != null:
		mission_manager.setup(save_manager)
		mission_manager.missions_updated.connect(_refresh_menu_ui)
		mission_manager.challenges_updated.connect(_refresh_menu_ui)

	_apply_saved_settings()

	if lane_spawner != null:
		lane_spawner.setup(highway)

	if combat != null:
		combat.setup(squad, highway, lane_spawner, audio_manager, camera, mission_manager)
		combat.game_over.connect(_on_combat_game_over)
		combat.squad_damaged.connect(_on_squad_damaged)
		combat.boss_spawned.connect(_on_boss_spawned)
		combat.boss_defeated.connect(_on_boss_defeated)
		combat.weapon_swap_offered.connect(_on_weapon_swap_offered)

	if save_manager != null:
		save_manager.data_changed.connect(_refresh_menu_ui)

	_setup_dynamic_ui()
	_setup_update_checker()
	_enter_menu()


func _setup_update_checker() -> void:
	var ui_root := get_node_or_null("UI/RootControl") as Control
	var checker_script := preload("res://scripts/core/update_checker.gd")
	var checker := checker_script.new()
	checker.name = "UpdateChecker"
	add_child(checker)
	checker.setup(ui_root, save_manager)
	checker.status_message.connect(_on_update_status_message)
	set_meta("_update_checker", checker)

	# Add manual update check button + status label to SettingsPanel
	var settings_vbox := settings_panel.get_node_or_null("Center/Card/VBox") as VBoxContainer if settings_panel != null else null
	if settings_vbox != null:
		var btn_check := Button.new()
		btn_check.name = "BtnCheckUpdate"
		btn_check.custom_minimum_size = Vector2(0, 62)
		btn_check.add_theme_font_size_override("font_size", 23)
		btn_check.text = "SPRAWDŹ AKTUALIZACJĘ (%s)" % checker.get_current_version()
		btn_check.pressed.connect(func() -> void:
			_click()
			checker.check_manual()
		)
		var info_row := settings_vbox.get_node_or_null("InfoRow")
		settings_vbox.add_child(btn_check)
		if info_row != null:
			settings_vbox.move_child(btn_check, info_row.get_index() + 1)

		var status_lbl := Label.new()
		status_lbl.name = "UpdateStatusLabel"
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 20)
		status_lbl.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0, 1.0))
		status_lbl.visible = false
		settings_vbox.add_child(status_lbl)
		settings_vbox.move_child(status_lbl, btn_check.get_index() + 1)
		set_meta("_update_status_label", status_lbl)

	# Silent background check 1.2s after launch
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(checker):
			checker.check_auto()
	)


func _on_update_status_message(text: String) -> void:
	var lbl := get_meta("_update_status_label", null) as Label
	if lbl != null:
		lbl.text = text
		lbl.visible = not text.is_empty()


func _apply_safe_area_insets() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var win_size := DisplayServer.window_get_size()
	if win_size.y <= 0:
		return
	# Convert pixel top inset to 1920-height viewport units
	var top_inset := (float(safe.position.y) / float(win_size.y)) * 1920.0
	var pad := maxf(24.0, top_inset + 12.0)
	if hud_top != null:
		hud_top.offset_top = pad
		hud_top.offset_bottom = pad + 150.0
	if menu_top_bar != null:
		menu_top_bar.offset_top = pad
		menu_top_bar.offset_bottom = pad + 88.0


func _apply_saved_settings() -> void:
	if save_manager == null:
		return
	if audio_manager != null:
		audio_manager.is_muted = save_manager.is_muted
		audio_manager.master_volume = save_manager.sfx_volume
		audio_manager.music_volume = save_manager.music_volume
		audio_manager.haptics_enabled = save_manager.haptics_enabled
		audio_manager.update_music_state()
	if camera != null:
		camera.shake_enabled = save_manager.camera_shake_enabled
	if squad != null:
		squad.drag_sensitivity = save_manager.drag_sensitivity

	Engine.max_fps = save_manager.fps_limit
	if OS.has_feature("mobile") or DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_DISABLED if save_manager.fps_limit > 0 else DisplayServer.VSYNC_ENABLED
		)

	var vp := get_viewport()
	var env := world_environment.environment if world_environment != null else null
	match save_manager.graphics_quality:
		0: # Low
			if vp != null:
				vp.scaling_3d_scale = 0.65
				vp.msaa_3d = Viewport.MSAA_DISABLED
			if directional_light != null:
				directional_light.shadow_enabled = false
			if env != null:
				env.fog_enabled = false
				env.glow_enabled = false
		1: # Medium
			if vp != null:
				vp.scaling_3d_scale = 0.85
				vp.msaa_3d = Viewport.MSAA_DISABLED
			if directional_light != null:
				directional_light.shadow_enabled = true
				directional_light.directional_shadow_max_distance = 55.0
				directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			if env != null:
				env.fog_enabled = true
				env.glow_enabled = false
		2: # High
			if vp != null:
				vp.scaling_3d_scale = 1.0
				vp.msaa_3d = Viewport.MSAA_2X
			if directional_light != null:
				directional_light.shadow_enabled = true
				directional_light.directional_shadow_max_distance = 90.0
				directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			if env != null:
				env.fog_enabled = true
				env.glow_enabled = true


func _process(delta: float) -> void:
	# Gentle breathing scale pulse on START button while in Main Menu
	if state == GameState.MENU and btn_start != null and menu_panel != null and menu_panel.visible:
		_pulse_time += delta * 3.2
		var s := 1.0 + sin(_pulse_time) * 0.022
		btn_start.pivot_offset = btn_start.size * 0.5
		btn_start.scale = Vector2(s, s)

	# Fade damage vignette smoothly
	if _vignette_alpha > 0.0 and damage_vignette != null:
		_vignette_alpha = maxf(0.0, _vignette_alpha - delta * 2.4)
		damage_vignette.color = Color(0.95, 0.12, 0.16, _vignette_alpha)

	# Boss kill slow-motion recovery (unscaled real-time)
	if _slow_mo_timer > 0.0:
		var real_dt := delta / maxf(0.05, Engine.time_scale)
		_slow_mo_timer -= real_dt
		if _slow_mo_timer <= 0.0:
			Engine.time_scale = 1.0

	if state == GameState.ENDING:
		if highway != null:
			highway.scroll_speed = lerpf(highway.scroll_speed, 0.0, 1.0 - exp(-3.5 * delta))
		_end_delay_timer -= delta
		if _end_delay_timer <= 0.0:
			if _pending_end_is_victory:
				if _pending_gold_rush:
					_begin_gold_rush()
				else:
					_show_victory_popup()
			else:
				_show_defeat_popup(_pending_defeat_kills, _pending_defeat_wave, _pending_defeat_gold)
		return

	if state == GameState.GOLD_RUSH:
		if _gold_rush_timer > 0.0:
			_gold_rush_timer -= delta
			_gold_rush_spawn_timer -= delta
			if _gold_rush_spawn_timer <= 0.0 and lane_spawner != null:
				_gold_rush_spawn_timer = 0.58
				lane_spawner.spawn_gold_rush_row(13.5)
		if combat != null:
			combat._resolve_lane_object_interactions(delta)
		var gold_left := lane_spawner.get_active_gold_count() if lane_spawner != null else 0
		if progress_label != null:
			if _gold_rush_timer > 0.0:
				progress_label.text = "GORĄCZKA ZŁOTA!  %.1fs" % maxf(0.0, _gold_rush_timer)
			else:
				progress_label.text = "ZBIERZ ZŁOTO! (%d)" % gold_left
		if hud_gold_label != null and combat != null:
			hud_gold_label.text = "%d" % combat.run_gold
		if _gold_rush_timer <= 0.0 and gold_left == 0:
			_show_victory_popup()
		return

	if state != GameState.PLAYING:
		return

	# Boss round pre-start warning countdown (auto-dismisses after <= 5s or on tap)
	if _boss_warning_timer > 0.0:
		_boss_warning_timer -= delta
		if boss_warning_timer_bar != null:
			boss_warning_timer_bar.value = maxf(0.0, _boss_warning_timer)
		if _boss_warning_timer <= 0.0:
			_dismiss_boss_warning()

	# First-run swipe control hint animation
	if _swipe_hint_timer > 0.0 and swipe_hint_label != null:
		_swipe_hint_timer -= delta
		swipe_hint_label.visible = true
		var alpha := clampf(_swipe_hint_timer / 1.0, 0.0, 1.0)
		swipe_hint_label.modulate = Color(1.0, 1.0, 1.0, alpha * (0.7 + 0.3 * sin(_swipe_hint_timer * 8.0)))
		if _swipe_hint_timer <= 0.0:
			swipe_hint_label.visible = false

	_hud_update_timer -= delta
	if _hud_update_timer <= 0.0:
		_hud_update_timer = 0.10
		_update_hud()

	# Early/mid-run 3-lane Upgrade Perk Tokens (at 28% progress in Campaign, or every 2 waves in Endless/Boss Rush)
	if _current_level != null and highway != null and combat != null and lane_spawner != null and _boss_warning_timer <= 0.0:
		if not _current_level.is_endless and not _current_level.is_boss_rush and not _perk_triggered and highway.distance_traveled >= _current_level.target_distance * 0.28:
			_perk_triggered = true
			lane_spawner.spawn_perk_token_row(highway.scroll_speed)
		elif (_current_level.is_endless or _current_level.is_boss_rush) and combat.current_wave >= _perk_next_endless_wave:
			if _current_level.is_endless and combat.current_wave >= 8:
				_perk_next_endless_wave += 4
			else:
				_perk_next_endless_wave += 2
			lane_spawner.spawn_perk_token_row(highway.scroll_speed)

	# Campaign stage completion: stop spawning at target distance, then finish ONLY when ALL enemies & gold are cleared!
	if _current_level != null and not _current_level.is_endless and not _current_level.is_boss_rush and highway != null and combat != null:
		if _current_level.has_boss and not combat.boss_already_spawned and highway.distance_traveled >= _current_level.target_distance * 0.85:
			combat.spawn_mini_boss()

		var boss_duel_won := _current_level.has_boss and combat.boss_killed
		if highway.distance_traveled >= _current_level.target_distance or boss_duel_won:
			if combat.is_spawning_enabled:
				combat.stop_spawning()
			var boss_ok := (not _current_level.has_boss) or combat.boss_killed
			var gold_ok := _current_level.has_boss or (lane_spawner == null) or (lane_spawner.get_active_gold_count() == 0)
			if boss_ok and combat.get_alive_enemy_count() == 0 and gold_ok:
				_begin_victory_sequence()


func _hide_all_modals() -> void:
	for panel in [upgrades_panel, missions_panel, level_select_panel, pause_panel, settings_panel, credits_panel, dev_passcode_panel, patch_notes_panel, end_panel, boss_warning_overlay, perk_select_overlay, tutorial_overlay, _skins_panel, _bestiary_panel, _prestige_panel, _weapon_swap_panel]:
		if panel != null:
			panel.visible = false
	_boss_warning_timer = 0.0


func _enter_menu() -> void:
	Engine.time_scale = 1.0
	_slow_mo_timer = 0.0
	get_tree().paused = false
	state = GameState.MENU
	_reset_confirm_pending = false
	_settings_opened_from_pause = false
	_hide_all_modals()

	if highway != null:
		highway.is_scrolling = true
		highway.scroll_speed = 7.0
		highway.distance_traveled = 0.0

	if combat != null:
		combat.stop_run(true)

	if squad != null:
		squad.reset_position()
		squad.set_process(false)
		squad.set_process_unhandled_input(false)
		if squad.formation != null:
			squad.formation.reset_run_bonuses()
			var start_cnt := save_manager.get_starting_soldiers() if save_manager != null else 1
			squad.formation.set_soldier_count(start_cnt, true)
			if save_manager != null:
				squad.formation.apply_skin(save_manager.selected_skin)

	if menu_panel != null:
		menu_panel.visible = true
	if hud_top != null:
		hud_top.visible = false
	if status_pills_row != null:
		status_pills_row.visible = false
	if boss_bar_container != null:
		boss_bar_container.visible = false
	if swipe_hint_label != null:
		swipe_hint_label.visible = false

	_refresh_menu_ui()
	if save_manager != null and not save_manager.tutorial_seen:
		_open_tutorial()


func _start_run_with_config(cfg: LevelConfig) -> void:
	get_tree().paused = false
	_current_level = cfg
	state = GameState.PLAYING
	_hide_all_modals()
	_apply_saved_settings()

	if menu_panel != null:
		menu_panel.visible = false
	if hud_top != null:
		hud_top.visible = true
	if status_pills_row != null:
		status_pills_row.visible = true
	if boss_bar_container != null:
		boss_bar_container.visible = false

	# Show first-run swipe hint on Level 1
	_swipe_hint_timer = 3.8 if (cfg.level_id == 1 and not cfg.is_endless and not cfg.is_boss_rush) else 0.0
	if swipe_hint_label != null:
		swipe_hint_label.visible = _swipe_hint_timer > 0.0

	if highway != null:
		highway.set_biome(cfg.biome_id)
		highway.distance_traveled = 0.0
		highway.scroll_speed = _current_level.scroll_speed
		highway.is_scrolling = true

	if day_night_cycle != null:
		day_night_cycle.set_biome(cfg.biome_id)

	if squad != null:
		squad.reset_position()
		squad.set_process(true)
		squad.set_process_unhandled_input(true)
		if squad.formation != null:
			squad.formation.reset_run_bonuses()
			var start_cnt := save_manager.get_starting_soldiers() if save_manager != null else 1
			squad.formation.set_soldier_count(start_cnt, true)
			if save_manager != null:
				squad.formation.apply_skin(save_manager.selected_skin)

	if combat != null:
		var dmg_mult := save_manager.get_damage_multiplier() if save_manager != null else 1.0
		var gold_mult := save_manager.get_gold_multiplier() if save_manager != null else 1.0
		var shoot_range := save_manager.get_shoot_range() if save_manager != null else 20.0
		var w_type := save_manager.selected_weapon if save_manager != null else 0
		combat.start_run(_current_level, dmg_mult, gold_mult, shoot_range, w_type)

	_perk_triggered = false
	_perk_next_endless_wave = 3
	_pending_gold_rush = false
	_gold_rush_timer = 0.0
	_slow_mo_timer = 0.0
	Engine.time_scale = 1.0

	# Show pre-round Boss warning popup (tap to skip or auto-dismisses after <= 4.5s)
	if cfg.has_boss and boss_warning_overlay != null:
		_boss_warning_timer = 4.5
		boss_warning_overlay.visible = true
		if boss_warning_timer_bar != null:
			boss_warning_timer_bar.max_value = 4.5
			boss_warning_timer_bar.value = 4.5
		if combat != null:
			combat.stop_spawning()
		if audio_manager != null:
			audio_manager.play("boss_warning", -3.0, 0.0, 400)
	else:
		_boss_warning_timer = 0.0
		if boss_warning_overlay != null:
			boss_warning_overlay.visible = false

	_update_hud()


func _dismiss_boss_warning() -> void:
	_boss_warning_timer = 0.0
	if boss_warning_overlay != null:
		boss_warning_overlay.visible = false
	if state == GameState.PLAYING and combat != null and not combat.is_boss_dueling:
		combat.is_spawning_enabled = true
		if lane_spawner != null:
			lane_spawner.is_active = true


func _on_boss_warning_gui_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
		_dismiss_boss_warning()
		get_viewport().set_input_as_handled()


func _open_perk_selection() -> void:
	if perk_select_overlay == null:
		return
	var pool := [0, 1, 2, 3, 4, 5]
	pool.shuffle()
	_offered_perks = [pool[0], pool[1], pool[2]]
	if btn_perk_0 != null:
		btn_perk_0.text = PERK_TITLES[_offered_perks[0]]
	if btn_perk_1 != null:
		btn_perk_1.text = PERK_TITLES[_offered_perks[1]]
	if btn_perk_2 != null:
		btn_perk_2.text = PERK_TITLES[_offered_perks[2]]
	perk_select_overlay.visible = true
	get_tree().paused = true


func _on_btn_perk_pressed(slot_idx: int) -> void:
	if perk_select_overlay != null:
		perk_select_overlay.visible = false
	get_tree().paused = false
	if combat != null and slot_idx >= 0 and slot_idx < _offered_perks.size():
		combat.apply_perk(_offered_perks[slot_idx])


func _begin_victory_sequence() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.ENDING
	_pending_end_is_victory = true
	var is_boss_lvl := (_current_level != null and _current_level.has_boss)
	_pending_gold_rush = is_boss_lvl
	# If a Boss was just defeated, wait 1.9s so the player watches the full Boss death animation!
	_end_delay_timer = 1.9 if is_boss_lvl else 0.55

	if squad != null:
		squad.set_process(false)
		squad.set_process_unhandled_input(false)
	if combat != null:
		combat.stop_run(false)


func _begin_gold_rush() -> void:
	state = GameState.GOLD_RUSH
	_pending_gold_rush = false
	_gold_rush_timer = 3.8
	_gold_rush_spawn_timer = 0.05
	if highway != null:
		highway.scroll_speed = 13.5
		highway.is_scrolling = true
	if lane_spawner != null:
		lane_spawner.set_gold_scroll_speed(13.5)
	if squad != null:
		squad.set_process(true)
		squad.set_process_unhandled_input(true)
		if squad.formation != null:
			for s in squad.formation.get_soldiers():
				if is_instance_valid(s):
					s.is_stationary = false
					s.set_animation_state(&"run")
	if combat != null:
		FloatingPopup.spawn(combat, Vector3(0.0, 2.5, -6.0), "GORĄCZKA ZŁOTA!", Color(1.0, 0.88, 0.2, 1.0), 116)
	if audio_manager != null:
		audio_manager.play("powerup", -2.0, 0.1, 100)


func _show_victory_popup() -> void:
	state = GameState.VICTORY
	if highway != null:
		highway.is_scrolling = false

	var kills := combat.total_kills if combat != null else 0
	var run_gold := combat.run_gold if combat != null else 0
	var bonus := _current_level.victory_bonus_gold if _current_level != null else 25
	var total_earned := run_gold + bonus

	if save_manager != null:
		save_manager.add_gold(total_earned)
		if _current_level != null and not _current_level.is_endless:
			save_manager.record_level_victory(_current_level.level_id)
			save_manager.selected_level = _current_level.level_id + 1
			save_manager.save_data()

	if audio_manager != null:
		audio_manager.play("victory", -3.0, 0.0, 200)
		audio_manager.vibrate(60)

	if end_title != null:
		end_title.text = "ZWYCIĘSTWO!"
		end_title.add_theme_color_override("font_color", Color(0.32, 0.96, 0.56, 1.0))
	if end_summary != null:
		end_summary.text = "%s (%s) ukończony!\nPokonane zombie: %d\nZłoto z biegu: +%d   |   Premia: +%d\nRazem zdobyto: +%d złota" % [
			_current_level.title, _current_level.sector_name, kills, run_gold, bonus, total_earned
		]
	if btn_end_primary != null:
		btn_end_primary.text = "NASTĘPNY POZIOM (LEVEL %d)  ▶" % (_current_level.level_id + 1)

	_present_end_popup()


func _on_combat_game_over(total_kills: int, wave_reached: int, run_gold: int) -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.ENDING
	_pending_end_is_victory = false
	_pending_defeat_kills = total_kills
	_pending_defeat_wave = wave_reached
	_pending_defeat_gold = run_gold
	_end_delay_timer = 0.65

	if squad != null:
		squad.set_process(false)
		squad.set_process_unhandled_input(false)


func _show_defeat_popup(total_kills: int, wave_reached: int, run_gold: int) -> void:
	state = GameState.DEFEAT
	if highway != null:
		highway.is_scrolling = false

	var dist := int(highway.distance_traveled) if highway != null else 0
	var is_endless := _current_level != null and _current_level.is_endless
	var is_boss_rush := _current_level != null and _current_level.is_boss_rush
	if save_manager != null:
		if is_endless:
			save_manager.record_endless_result(total_kills, dist)
		else:
			save_manager.add_gold(run_gold)

	if audio_manager != null:
		audio_manager.play("defeat", -4.0, 0.0, 200)
		audio_manager.vibrate(80)

	if end_title != null:
		end_title.text = "PORAŻKA"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.38, 1.0))
	if end_summary != null:
		if is_endless:
			end_summary.text = "ENDLESS (Fala %d)\nPokonane zombie: %d   |   Dystans: %d m\nTryb Endless: gra o rekord (bez złota)" % [
				wave_reached, total_kills, dist
			]
		elif is_boss_rush:
			var b_wave := combat.boss_rush_wave if combat != null else 1
			end_summary.text = "BOSS RUSH (Boss #%d)\nPokonane cele: %d   |   Dystans: %d m\nZdobyte złoto: +%d" % [
				b_wave, total_kills, dist, run_gold
			]
		else:
			end_summary.text = "%s (Fala %d)\nPokonane zombie: %d   |   Dystans: %d m\nZachowane złoto: +%d" % [
				_current_level.title if _current_level != null else "Bieg",
				wave_reached, total_kills, dist, run_gold
			]
	if btn_end_primary != null:
		btn_end_primary.text = "SPRÓBUJ PONOWNIE"

	_present_end_popup()


func _present_end_popup() -> void:
	if end_panel == null:
		return
	end_panel.visible = true
	end_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(end_panel, "modulate:a", 1.0, 0.22)
	if end_card != null:
		end_card.pivot_offset = end_card.size * 0.5
		end_card.scale = Vector2(0.84, 0.84)
		tween.tween_property(end_card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_squad_damaged() -> void:
	_vignette_alpha = 0.42
	if audio_manager != null:
		audio_manager.vibrate(30)


func _on_boss_spawned(boss: ZombieUnit) -> void:
	if boss_bar_container != null:
		boss_bar_container.visible = true
	if boss_hp_bar != null:
		boss_hp_bar.max_value = boss.max_hp
		boss_hp_bar.value = boss.hp


func _on_boss_defeated() -> void:
	if boss_bar_container != null:
		boss_bar_container.visible = false
	Engine.time_scale = 0.35
	_slow_mo_timer = 0.45


func _update_hud() -> void:
	if _current_level == null:
		return

	var dist := highway.distance_traveled if highway != null else 0.0
	if progress_bar != null:
		if _current_level.is_endless or _current_level.is_boss_rush:
			progress_bar.max_value = 100.0
			progress_bar.value = fmod(dist, 100.0)
		else:
			var clear_prog := combat.get_enemy_clear_progress() if combat != null else 0.0
			progress_bar.max_value = 100.0
			progress_bar.value = clear_prog * 100.0

	if progress_label != null:
		var prog_text: String = ""
		if _current_level.is_endless:
			prog_text = "ENDLESS  •  %d m  •  Fala %d" % [int(dist), combat.current_wave if combat != null else 1]
		elif _current_level.is_boss_rush:
			var b_wave := combat.boss_rush_wave if combat != null else 1
			prog_text = "BOSS RUSH  •  Boss #%d  •  %d m" % [b_wave, int(dist)]
		elif combat != null and not combat.is_spawning_enabled:
			var rem := combat.get_alive_enemy_count()
			var gold_rem := lane_spawner.get_active_gold_count() if lane_spawner != null else 0
			if rem == 0 and gold_rem > 0:
				prog_text = "ZBIERZ ZŁOTO! (Pozostało: %d)" % gold_rem
			else:
				prog_text = "WYCZYŚĆ HORDĘ! (Pozostało: %d)" % rem
		else:
			var pct := int(round((combat.get_enemy_clear_progress() if combat != null else 0.0) * 100.0))
			prog_text = "%s  •  %d%%" % [_current_level.title, pct]
		if prog_text != _last_progress_text:
			_last_progress_text = prog_text
			progress_label.text = prog_text

	if hud_gold_label != null and combat != null:
		var gold_key: int = -1 if _current_level.is_endless else combat.run_gold
		if gold_key != _last_hud_gold:
			_last_hud_gold = gold_key
			hud_gold_label.text = "—" if _current_level.is_endless else "%d" % combat.run_gold

	if hud_fps_label != null and save_manager != null:
		hud_fps_label.visible = save_manager.show_fps
		if save_manager.show_fps:
			var fps_val := Engine.get_frames_per_second()
			if fps_val != _last_hud_fps:
				_last_hud_fps = fps_val
				hud_fps_label.text = "%d FPS" % fps_val

	# Boss HP bar live update
	if boss_bar_container != null and combat != null and combat.active_boss != null and combat.active_boss.is_alive:
		boss_bar_container.visible = true
		if boss_hp_bar != null:
			boss_hp_bar.max_value = combat.active_boss.max_hp
			boss_hp_bar.value = maxf(0.0, combat.active_boss.hp)
		if boss_hp_label != null:
			var enrage_tag := " (SZAŁ!)" if combat.active_boss.boss_enraged else ""
			var boss_txt := "%s%s  %d / %d" % [combat.active_boss.get_boss_title(), enrage_tag, ceili(maxf(0.0, combat.active_boss.hp)), ceili(combat.active_boss.max_hp)]
			if boss_txt != _last_boss_hp_text:
				_last_boss_hp_text = boss_txt
				boss_hp_label.text = boss_txt
	elif boss_bar_container != null:
		boss_bar_container.visible = false

	# Contextual status pills (Giant squad units, Power-Up timer, Shield, Adrenaline)
	if giant_pill != null and squad != null and squad.formation != null:
		var squad_giants := squad.formation.get_giants()
		if not squad_giants.is_empty():
			var max_t := 0.0
			for g in squad_giants:
				max_t = maxf(max_t, g.time_remaining)
			giant_pill.visible = true
			var giant_txt := " GIGANT x%d: %.1fs " % [squad_giants.size(), max_t]
			if giant_txt != _last_giant_text:
				_last_giant_text = giant_txt
				giant_pill.text = giant_txt
		else:
			giant_pill.visible = false

	if powerup_pill != null and combat != null:
		if combat.triple_shot_timer > 0.0:
			powerup_pill.visible = true
			var p_txt := " 3x STRZAŁ: %.1fs " % combat.triple_shot_timer
			if p_txt != _last_powerup_text:
				_last_powerup_text = p_txt
				powerup_pill.text = p_txt
		elif combat.piercing_timer > 0.0:
			powerup_pill.visible = true
			var p_txt := " PRZEBICIE: %.1fs " % combat.piercing_timer
			if p_txt != _last_powerup_text:
				_last_powerup_text = p_txt
				powerup_pill.text = p_txt
		else:
			powerup_pill.visible = false

	if shield_pill != null and combat != null:
		shield_pill.visible = combat.shield_charges > 0
		if combat.shield_charges > 0 and combat.shield_charges != _last_shield_charges:
			_last_shield_charges = combat.shield_charges
			shield_pill.text = " TARCZA x%d " % combat.shield_charges

	if adrenaline_pill != null and combat != null:
		if combat.fever_timer > 0.0:
			adrenaline_pill.visible = true
			var adr_txt := " 🔥 GORĄCZKA: %.1fs " % combat.fever_timer
			if adr_txt != _last_adrenaline_text:
				_last_adrenaline_text = adr_txt
				adrenaline_pill.text = adr_txt
		elif combat.adrenaline > 0.0:
			adrenaline_pill.visible = true
			var adr_txt := " ADRENALINA: %d%% " % int(combat.adrenaline)
			if adr_txt != _last_adrenaline_text:
				_last_adrenaline_text = adr_txt
				adrenaline_pill.text = adr_txt
		else:
			adrenaline_pill.visible = false


func _refresh_menu_ui() -> void:
	if save_manager == null:
		return

	var cfg := LevelConfig.get_level(save_manager.selected_level)

	if state == GameState.MENU:
		if highway != null and highway.current_biome_id != cfg.biome_id:
			highway.set_biome(cfg.biome_id)
		if day_night_cycle != null and day_night_cycle.current_biome_id != cfg.biome_id:
			day_night_cycle.set_biome(cfg.biome_id)

	if menu_gold_label != null:
		menu_gold_label.text = "∞ DEV" if save_manager.dev_mode else "%d" % save_manager.total_gold
	if upg_gold_label != null:
		var prestige_txt := ""
		if save_manager.prestige_level > 0:
			prestige_txt = "  •  ★ PRESTIŻ %d (+%d%%)" % [save_manager.prestige_level, save_manager.prestige_level * 25]
		upg_gold_label.text = ("TWOJE ZŁOTO: ∞ (TRYB DEV)" if save_manager.dev_mode else "TWOJE ZŁOTO: %d" % save_manager.total_gold) + prestige_txt
	if menu_level_btn != null:
		var boss_tag := "  ☠ BOSS" if cfg.has_boss else ""
		var dev_tag := "  [DEV]" if save_manager.dev_mode else ""
		menu_level_btn.text = "LEVEL %d%s%s  ▾" % [cfg.level_id, boss_tag, dev_tag]
	if menu_level_info != null:
		menu_level_info.text = "%s (%s)  •  Cel: %d m  •  Trudność: %.2fx" % [
			cfg.biome_name, cfg.sector_name, int(cfg.target_distance), cfg.difficulty
		]

	if _prestige_badge_label != null:
		_prestige_badge_label.visible = save_manager.prestige_level > 0
		if save_manager.prestige_level > 0:
			_prestige_badge_label.text = "★ PRESTIŻ %d (+%d%% DMG i Złota)" % [save_manager.prestige_level, save_manager.prestige_level * 25]

	if btn_open_upgrades != null:
		btn_open_upgrades.text = "ULEPSZENIA  ●" if save_manager.has_affordable_upgrade() else "ULEPSZENIA"

	if btn_open_missions != null and mission_manager != null:
		var has_claim := mission_manager.has_claimable_mission() or mission_manager.has_claimable_challenge()
		btn_open_missions.text = "MISJE  ●" if has_claim else "MISJE"

	if btn_weapon_select != null:
		var w_name := save_manager.get_weapon_name(save_manager.selected_weapon)
		var next_hint := ""
		for w_info in WEAPON_INFO:
			var wid := int(w_info["id"])
			if not save_manager.is_weapon_unlocked(wid):
				next_hint = "  (%s: Lvl %d)" % [str(w_info["name"]).capitalize(), int(w_info["unlock_lvl"])]
				break
		btn_weapon_select.text = "BROŃ: %s%s" % [w_name, next_hint]

	if btn_endless != null:
		if save_manager.is_endless_unlocked():
			btn_endless.disabled = false
			btn_endless.text = "ENDLESS ∞ (%dm)" % save_manager.best_endless_distance
		else:
			btn_endless.disabled = true
			btn_endless.text = "ENDLESS (Odblokuj na Lvl 5)"

	if _btn_boss_rush != null:
		var br_unlocked := save_manager.dev_mode or save_manager.unlocked_level >= 10
		_btn_boss_rush.disabled = not br_unlocked
		_btn_boss_rush.text = "BOSS RUSH ☠" if br_unlocked else "BOSS RUSH (Lvl 10)"

	if _btn_open_skins != null:
		_btn_open_skins.text = "SKINY (%s)" % save_manager.get_skin_name(save_manager.selected_skin).split(" ")[0].to_upper()

	if btn_upg_squad != null:
		var cost := save_manager.get_upgrade_cost("start_squad")
		btn_upg_squad.text = "ODDZIAŁ STARTOWY (Poz. %d → %d jedn.)  •  %d zł" % [
			save_manager.upgrade_start_squad, save_manager.get_starting_soldiers() + 1, cost
		]
		btn_upg_squad.disabled = not save_manager.can_afford_upgrade("start_squad")

	if btn_upg_damage != null:
		var cost := save_manager.get_upgrade_cost("damage")
		btn_upg_damage.text = "OBRAŻENIA (Poz. %d → +%d%%)  •  %d zł" % [
			save_manager.upgrade_damage, int((save_manager.upgrade_damage + 1) * 20), cost
		]
		btn_upg_damage.disabled = not save_manager.can_afford_upgrade("damage")

	if btn_upg_range != null:
		var cost := save_manager.get_upgrade_cost("range")
		var cur_r := save_manager.get_shoot_range()
		var next_r := minf(68.0, cur_r + 3.5)
		btn_upg_range.text = "ZASIĘG STRZAŁU (%.0fm → %.0fm)  •  %d zł" % [cur_r, next_r, cost]
		btn_upg_range.disabled = (cur_r >= 68.0) or (not save_manager.can_afford_upgrade("range"))

	if btn_upg_gold != null:
		var cost := save_manager.get_upgrade_cost("gold_value")
		btn_upg_gold.text = "WARTOŚĆ ZŁOTA (Poz. %d → +%d%%)  •  %d zł" % [
			save_manager.upgrade_gold_value, int((save_manager.upgrade_gold_value + 1) * 25), cost
		]
		btn_upg_gold.disabled = not save_manager.can_afford_upgrade("gold_value")

	_refresh_upgrades_weapons_and_prestige()
	_refresh_settings_ui()
	if missions_panel != null and missions_panel.visible:
		_rebuild_missions_ui()
	if _skins_panel != null and _skins_panel.visible:
		_rebuild_skins_ui()
	if _bestiary_panel != null and _bestiary_panel.visible:
		_rebuild_bestiary_ui()


func _on_btn_weapon_select_pressed() -> void:
	if save_manager == null:
		return
	var next_w := (save_manager.selected_weapon + 1) % WEAPON_COUNT
	for _i in range(WEAPON_COUNT):
		if save_manager.is_weapon_unlocked(next_w):
			save_manager.selected_weapon = next_w
			save_manager.save_data()
			_refresh_menu_ui()
			if audio_manager != null:
				audio_manager.play("ui_click", -6.0, 0.04, 40)
			return
		next_w = (next_w + 1) % WEAPON_COUNT


func _refresh_settings_ui() -> void:
	if save_manager == null:
		return

	if btn_exit_dev_settings != null:
		btn_exit_dev_settings.visible = save_manager.dev_mode
	if btn_exit_dev_credits != null:
		btn_exit_dev_credits.visible = save_manager.dev_mode

	if btn_settings_mute != null:
		btn_settings_mute.text = "DŹWIĘK: WYŁ." if save_manager.is_muted else "DŹWIĘK: WŁ."
	if volume_slider != null:
		volume_slider.set_value_no_signal(save_manager.sfx_volume * 100.0)
	if volume_label != null:
		volume_label.text = "Głośność efektów (SFX): %d%%" % int(round(save_manager.sfx_volume * 100.0))
	if music_slider != null:
		music_slider.set_value_no_signal(save_manager.music_volume * 100.0)
	if music_label != null:
		music_label.text = "Głośność muzyki (BGM): %d%%" % int(round(save_manager.music_volume * 100.0))
	if btn_settings_shake != null:
		btn_settings_shake.text = "WSTRZĄSY KAMERY: WŁ." if save_manager.camera_shake_enabled else "WSTRZĄSY KAMERY: WYŁ."
	if btn_settings_haptics != null:
		btn_settings_haptics.text = "WIBRACJE (ANDROID): WŁ." if save_manager.haptics_enabled else "WIBRACJE (ANDROID): WYŁ."
	if btn_settings_fps != null:
		btn_settings_fps.text = "POKAŻ FPS: WŁ." if save_manager.show_fps else "POKAŻ FPS: WYŁ."
	if btn_settings_graphics != null:
		match save_manager.graphics_quality:
			0:
				btn_settings_graphics.text = "GRAFIKA: NISKA"
			2:
				btn_settings_graphics.text = "GRAFIKA: WYSOKA"
			_:
				btn_settings_graphics.text = "GRAFIKA: ŚREDNIA"
	if btn_settings_fps_limit != null:
		btn_settings_fps_limit.text = "LIMIT FPS: BEZ LIMITU" if save_manager.fps_limit <= 0 else "LIMIT FPS: %d" % save_manager.fps_limit
	if sens_slider != null:
		sens_slider.set_value_no_signal(save_manager.drag_sensitivity)
	if sens_label != null:
		sens_label.text = "Czułość sterowania: %.2fx" % save_manager.drag_sensitivity
	if save_status_label != null:
		save_status_label.text = save_manager.last_save_location_status
	if btn_reset_save != null:
		btn_reset_save.text = "KLIKNIJ PONOWNIE, ABY POTWIERDZIĆ!" if _reset_confirm_pending else "RESETUJ POSTĘP"


func _rebuild_missions_ui() -> void:
	if missions_list_vbox == null or mission_manager == null:
		return
	for child in missions_list_vbox.get_children():
		child.queue_free()

	if _btn_tab_missions != null:
		var m_dot := " ●" if mission_manager.has_claimable_mission() else ""
		_btn_tab_missions.text = "MISJE%s" % m_dot
		_btn_tab_missions.disabled = (_missions_tab_idx == 0)
	if _btn_tab_challenges != null:
		var c_dot := " ●" if mission_manager.has_claimable_challenge() else ""
		_btn_tab_challenges.text = "WYZWANIA DNIA%s" % c_dot
		_btn_tab_challenges.disabled = (_missions_tab_idx == 1)

	if _missions_tab_idx == 1:
		var challenges := mission_manager.get_challenges()
		for i in range(challenges.size()):
			var c: Dictionary = challenges[i]
			var prog := int(c.get("progress", 0))
			var tgt := int(c.get("target", 1))
			var reward := int(c.get("reward", 80))
			var claimed := bool(c.get("claimed", false))
			var done := (prog >= tgt) and (not claimed)

			var row := VBoxContainer.new()
			row.add_theme_constant_override("separation", 8)

			var lbl := Label.new()
			lbl.text = "%s   (%d / %d)" % [str(c.get("title", "Wyzwanie")), prog, tgt]
			lbl.add_theme_font_size_override("font_size", 26)
			row.add_child(lbl)

			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(0, 20)
			bar.max_value = tgt
			bar.value = prog
			bar.show_percentage = false
			row.add_child(bar)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 62)
			btn.add_theme_font_size_override("font_size", 24)
			btn.disabled = not done
			if claimed:
				btn.text = "ODEBRANO ✓"
			elif done:
				btn.text = "ODBIERZ +%d zł" % reward
			else:
				btn.text = "Nagroda dzienna: +%d zł" % reward
			var slot_idx := i
			btn.pressed.connect(func() -> void: _on_claim_challenge_pressed(slot_idx))
			row.add_child(btn)

			missions_list_vbox.add_child(row)
		return

	var missions := mission_manager.get_missions()
	for i in range(missions.size()):
		var m: Dictionary = missions[i]
		var prog := int(m.get("progress", 0))
		var tgt := int(m.get("target", 1))
		var reward := int(m.get("reward", 30))
		var done := prog >= tgt

		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		lbl.text = "%s   (%d / %d)" % [str(m.get("title", "Misja")), prog, tgt]
		lbl.add_theme_font_size_override("font_size", 26)
		row.add_child(lbl)

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 20)
		bar.max_value = tgt
		bar.value = prog
		bar.show_percentage = false
		row.add_child(bar)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 62)
		btn.add_theme_font_size_override("font_size", 24)
		btn.disabled = not done
		btn.text = "ODBIERZ +%d zł" % reward if done else "Nagroda: +%d zł" % reward
		var slot_idx := i
		btn.pressed.connect(func() -> void: _on_claim_mission_pressed(slot_idx))
		row.add_child(btn)

		missions_list_vbox.add_child(row)


var _lvl_keypad_root: VBoxContainer
var _lvl_limit_label: Label
var _lvl_input_label: Label
var _lvl_preview_label: Label
var _lvl_error_label: Label
var _lvl_input_str: String = "1"
var _lvl_replace_on_digit: bool = true


func _rebuild_level_grid() -> void:
	if level_select_panel == null or save_manager == null:
		return
	if level_grid != null and level_grid.get_parent() != null:
		(level_grid.get_parent() as Control).visible = false
	_ensure_level_keypad_ui()
	_lvl_input_str = str(maxi(1, save_manager.selected_level))
	_lvl_replace_on_digit = true
	if _lvl_error_label != null:
		_lvl_error_label.visible = false
	_refresh_level_keypad_display()


func _ensure_level_keypad_ui() -> void:
	if _lvl_keypad_root != null:
		return
	var card_vbox := level_select_panel.get_node_or_null("Center/Card/VBox") as VBoxContainer
	if card_vbox == null:
		return

	_lvl_keypad_root = VBoxContainer.new()
	_lvl_keypad_root.name = "LevelKeypadRoot"
	_lvl_keypad_root.add_theme_constant_override("separation", 16)
	card_vbox.add_child(_lvl_keypad_root)

	var close_btn := card_vbox.get_node_or_null("BtnCloseLevelGrid")
	if close_btn != null:
		card_vbox.move_child(_lvl_keypad_root, close_btn.get_index())

	_lvl_limit_label = Label.new()
	_lvl_limit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lvl_limit_label.add_theme_font_size_override("font_size", 24)
	_lvl_limit_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))
	_lvl_keypad_root.add_child(_lvl_limit_label)

	var display_box := PanelContainer.new()
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0.035, 0.055, 0.10, 0.96)
	box_style.border_color = Color(0.22, 0.72, 1.0, 0.85)
	box_style.set_border_width_all(3)
	box_style.set_corner_radius_all(14)
	box_style.set_content_margin_all(18)
	display_box.add_theme_stylebox_override("panel", box_style)
	_lvl_keypad_root.add_child(display_box)

	var display_vbox := VBoxContainer.new()
	display_vbox.add_theme_constant_override("separation", 4)
	display_box.add_child(display_vbox)

	_lvl_input_label = Label.new()
	_lvl_input_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lvl_input_label.add_theme_font_size_override("font_size", 54)
	_lvl_input_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35, 1.0))
	display_vbox.add_child(_lvl_input_label)

	_lvl_preview_label = Label.new()
	_lvl_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lvl_preview_label.add_theme_font_size_override("font_size", 22)
	display_vbox.add_child(_lvl_preview_label)

	_lvl_error_label = Label.new()
	_lvl_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lvl_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lvl_error_label.add_theme_font_size_override("font_size", 22)
	_lvl_error_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.34, 1.0))
	_lvl_error_label.visible = false
	_lvl_keypad_root.add_child(_lvl_error_label)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_lvl_keypad_root.add_child(grid)

	var keys: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "⌫"]
	for k in keys:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(215, 90)
		btn.add_theme_font_size_override("font_size", 34)
		btn.text = k
		var key_val: String = k
		btn.pressed.connect(func() -> void: _on_level_keypad_key(key_val))
		grid.add_child(btn)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 14)
	_lvl_keypad_root.add_child(action_row)

	var btn_max := Button.new()
	btn_max.custom_minimum_size = Vector2(180, 84)
	btn_max.add_theme_font_size_override("font_size", 28)
	btn_max.text = "MAX"
	btn_max.pressed.connect(_on_level_keypad_max_pressed)
	action_row.add_child(btn_max)

	var btn_confirm := Button.new()
	btn_confirm.custom_minimum_size = Vector2(0, 84)
	btn_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_confirm.add_theme_font_size_override("font_size", 32)
	btn_confirm.text = "ZATWIERDŹ"
	var ok_style := StyleBoxFlat.new()
	ok_style.bg_color = Color(0.10, 0.72, 0.40, 1.0)
	ok_style.set_corner_radius_all(12)
	btn_confirm.add_theme_stylebox_override("normal", ok_style)
	btn_confirm.pressed.connect(_on_level_keypad_confirm_pressed)
	action_row.add_child(btn_confirm)


func _on_level_keypad_key(key_val: String) -> void:
	_click()
	if _lvl_error_label != null:
		_lvl_error_label.visible = false
	match key_val:
		"C":
			_lvl_input_str = ""
			_lvl_replace_on_digit = false
		"⌫":
			_lvl_replace_on_digit = false
			if _lvl_input_str.length() > 0:
				_lvl_input_str = _lvl_input_str.substr(0, _lvl_input_str.length() - 1)
		_:
			if _lvl_replace_on_digit:
				_lvl_input_str = ""
				_lvl_replace_on_digit = false
			if _lvl_input_str == "0":
				_lvl_input_str = key_val
			elif _lvl_input_str.length() < 6:
				_lvl_input_str += key_val
	_refresh_level_keypad_display()


func _on_level_keypad_max_pressed() -> void:
	_click()
	if save_manager == null:
		return
	if _lvl_error_label != null:
		_lvl_error_label.visible = false
	_lvl_replace_on_digit = false
	if save_manager.dev_mode:
		_lvl_input_str = "999999"
	else:
		_lvl_input_str = str(maxi(1, save_manager.unlocked_level))
	_refresh_level_keypad_display()


func _on_level_keypad_confirm_pressed() -> void:
	if save_manager == null:
		return
	var lvl := int(_lvl_input_str) if not _lvl_input_str.is_empty() else 0
	if lvl < 1:
		_click()
		if _lvl_error_label != null:
			_lvl_error_label.text = "Wpisz numer poziomu (minimum 1)."
			_lvl_error_label.visible = true
		return
	if not save_manager.dev_mode and lvl > save_manager.unlocked_level:
		_click()
		if _lvl_error_label != null:
			_lvl_error_label.text = "Poziom %d jest jeszcze zablokowany! Maksymalny: %d." % [lvl, save_manager.unlocked_level]
			_lvl_error_label.visible = true
		return
	_on_pick_level_from_grid(lvl)


func _refresh_level_keypad_display() -> void:
	if save_manager == null:
		return
	if _lvl_limit_label != null:
		if save_manager.dev_mode:
			_lvl_limit_label.text = "TRYB DEV: Wpisz dowolny poziom (1 – 999999)"
		else:
			_lvl_limit_label.text = "Odblokowane poziomy: 1 – %d" % save_manager.unlocked_level

	if _lvl_input_label != null:
		_lvl_input_label.text = _lvl_input_str if not _lvl_input_str.is_empty() else "—"

	if _lvl_preview_label != null:
		var lvl := int(_lvl_input_str) if not _lvl_input_str.is_empty() else 0
		if lvl < 1:
			_lvl_preview_label.text = "Wpisz numer poziomu na klawiaturze"
			_lvl_preview_label.add_theme_color_override("font_color", Color(0.7, 0.78, 0.9, 1.0))
		elif not save_manager.dev_mode and lvl > save_manager.unlocked_level:
			_lvl_preview_label.text = "Zablokowany (max odblokowany: %d)" % save_manager.unlocked_level
			_lvl_preview_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38, 1.0))
		else:
			var biome := BiomeConfig.get_biome_name(BiomeConfig.get_biome_for_level(lvl))
			var boss := "  •  ☠ POZIOM BOSSA!" if (lvl % 5 == 0) else ""
			_lvl_preview_label.text = "%s%s" % [biome, boss]
			_lvl_preview_label.add_theme_color_override("font_color", Color(0.42, 0.95, 0.65, 1.0) if (lvl % 5 != 0) else Color(1.0, 0.55, 0.42, 1.0))


func _unhandled_key_input(event: InputEvent) -> void:
	if level_select_panel == null or not level_select_panel.visible:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := (event as InputEventKey).keycode
		if k >= KEY_0 and k <= KEY_9:
			_on_level_keypad_key(str(k - KEY_0))
			get_viewport().set_input_as_handled()
		elif k >= KEY_KP_0 and k <= KEY_KP_9:
			_on_level_keypad_key(str(k - KEY_KP_0))
			get_viewport().set_input_as_handled()
		elif k == KEY_BACKSPACE:
			_on_level_keypad_key("⌫")
			get_viewport().set_input_as_handled()
		elif k == KEY_ENTER or k == KEY_KP_ENTER:
			_on_level_keypad_confirm_pressed()
			get_viewport().set_input_as_handled()


# --- Button Callbacks ---

func _click() -> void:
	if audio_manager != null:
		audio_manager.play_click()


func _on_btn_start_pressed() -> void:
	_click()
	var lvl_id := save_manager.selected_level if save_manager != null else 1
	_start_run_with_config(LevelConfig.get_level(lvl_id))


func _on_btn_endless_pressed() -> void:
	_click()
	if save_manager != null and save_manager.is_endless_unlocked():
		_start_run_with_config(LevelConfig.get_endless())


func _on_btn_prev_level_pressed() -> void:
	_click()
	if save_manager == null:
		return
	save_manager.selected_level = maxi(1, save_manager.selected_level - 1)
	save_manager.save_data()
	_refresh_menu_ui()


func _on_btn_next_level_pressed() -> void:
	_click()
	if save_manager == null:
		return
	if save_manager.dev_mode:
		save_manager.selected_level += 1
	else:
		save_manager.selected_level = mini(save_manager.unlocked_level, save_manager.selected_level + 1)
	save_manager.save_data()
	_refresh_menu_ui()


func _on_btn_level_badge_pressed() -> void:
	_click()
	_rebuild_level_grid()
	if level_select_panel != null:
		level_select_panel.visible = true


func _on_pick_level_from_grid(lvl: int) -> void:
	_click()
	if save_manager != null:
		save_manager.selected_level = lvl
		save_manager.save_data()
	if level_select_panel != null:
		level_select_panel.visible = false
	_refresh_menu_ui()


func _on_btn_close_level_grid_pressed() -> void:
	_click()
	if level_select_panel != null:
		level_select_panel.visible = false


func _on_btn_open_upgrades_pressed() -> void:
	_click()
	if upgrades_panel != null:
		upgrades_panel.visible = true
	_refresh_menu_ui()


func _on_btn_close_upgrades_pressed() -> void:
	_click()
	if upgrades_panel != null:
		upgrades_panel.visible = false


func _on_btn_open_missions_pressed() -> void:
	_click()
	_rebuild_missions_ui()
	if missions_panel != null:
		missions_panel.visible = true


func _on_btn_close_missions_pressed() -> void:
	_click()
	if missions_panel != null:
		missions_panel.visible = false


func _on_claim_mission_pressed(slot_idx: int) -> void:
	if mission_manager == null:
		return
	var reward := mission_manager.claim_mission(slot_idx)
	if reward > 0:
		if audio_manager != null:
			audio_manager.play("gold", -4.0, 0.05, 40)
			audio_manager.vibrate(35)
		_rebuild_missions_ui()
		_refresh_menu_ui()


func _on_claim_challenge_pressed(slot_idx: int) -> void:
	if mission_manager == null:
		return
	var reward := mission_manager.claim_challenge(slot_idx)
	if reward > 0:
		if audio_manager != null:
			audio_manager.play("gold", -4.0, 0.05, 40)
			audio_manager.vibrate(35)
		_rebuild_missions_ui()
		_refresh_menu_ui()


func _on_btn_upg_squad_pressed() -> void:
	if save_manager != null and save_manager.buy_upgrade("start_squad"):
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)
			audio_manager.vibrate(25)
		if squad != null and squad.formation != null:
			squad.formation.set_soldier_count(save_manager.get_starting_soldiers(), false)


func _on_btn_upg_damage_pressed() -> void:
	if save_manager != null and save_manager.buy_upgrade("damage"):
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)
			audio_manager.vibrate(25)


func _on_btn_upg_range_pressed() -> void:
	if save_manager != null and save_manager.buy_upgrade("range"):
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)
			audio_manager.vibrate(25)


func _on_btn_upg_gold_pressed() -> void:
	if save_manager != null and save_manager.buy_upgrade("gold_value"):
		if audio_manager != null:
			audio_manager.play("gold", -5.0, 0.05, 50)
			audio_manager.vibrate(25)


# --- Pause Overlay ---

func _on_btn_pause_pressed() -> void:
	if state != GameState.PLAYING:
		return
	_click()
	state = GameState.PAUSED
	get_tree().paused = true
	if pause_panel != null:
		pause_panel.visible = true


func _on_btn_resume_pressed() -> void:
	_click()
	get_tree().paused = false
	state = GameState.PLAYING
	if pause_panel != null:
		pause_panel.visible = false


func _on_btn_pause_restart_pressed() -> void:
	_click()
	if _current_level != null:
		_start_run_with_config(_current_level)
	else:
		_on_btn_start_pressed()


func _on_btn_pause_settings_pressed() -> void:
	_click()
	_settings_opened_from_pause = true
	if pause_panel != null:
		pause_panel.visible = false
	if settings_panel != null:
		settings_panel.visible = true
	_refresh_settings_ui()


func _on_btn_back_to_menu_pressed() -> void:
	_click()
	_enter_menu()


func _on_btn_end_primary_pressed() -> void:
	_click()
	if _current_level != null and _current_level.is_endless:
		_start_run_with_config(LevelConfig.get_endless())
	elif _current_level != null and _current_level.is_boss_rush:
		_start_run_with_config(LevelConfig.get_boss_rush())
	else:
		var lvl_id := save_manager.selected_level if save_manager != null else 1
		_start_run_with_config(LevelConfig.get_level(lvl_id))


# --- Settings & Credits ---

func _on_btn_open_settings_pressed() -> void:
	_click()
	_reset_confirm_pending = false
	_settings_opened_from_pause = false
	if settings_panel != null:
		settings_panel.visible = true
	if credits_panel != null:
		credits_panel.visible = false
	_refresh_settings_ui()


func _on_btn_close_settings_pressed() -> void:
	_click()
	_reset_confirm_pending = false
	if settings_panel != null:
		settings_panel.visible = false
	if _settings_opened_from_pause and pause_panel != null:
		pause_panel.visible = true
		_settings_opened_from_pause = false


func _on_btn_open_credits_pressed() -> void:
	_click()
	_reset_confirm_pending = false
	if settings_panel != null:
		settings_panel.visible = false
	if credits_panel != null:
		credits_panel.visible = true


func _on_btn_close_credits_pressed() -> void:
	_click()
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
	_click()
	_refresh_settings_ui()


func _on_volume_slider_changed(value: float) -> void:
	if save_manager == null:
		return
	save_manager.sfx_volume = clampf(value / 100.0, 0.0, 1.0)
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_music_slider_changed(value: float) -> void:
	if save_manager == null:
		return
	save_manager.music_volume = clampf(value / 100.0, 0.0, 1.0)
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_btn_toggle_shake_pressed() -> void:
	_click()
	if save_manager == null:
		return
	save_manager.camera_shake_enabled = not save_manager.camera_shake_enabled
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_btn_toggle_haptics_pressed() -> void:
	_click()
	if save_manager == null:
		return
	save_manager.haptics_enabled = not save_manager.haptics_enabled
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_btn_toggle_fps_pressed() -> void:
	_click()
	if save_manager == null:
		return
	save_manager.show_fps = not save_manager.show_fps
	save_manager.save_data()
	_refresh_settings_ui()


func _on_btn_settings_graphics_pressed() -> void:
	_click()
	if save_manager == null:
		return
	save_manager.graphics_quality = (save_manager.graphics_quality + 1) % 3
	save_manager.save_data()
	_apply_saved_settings()
	_refresh_settings_ui()


func _on_btn_settings_fps_limit_pressed() -> void:
	_click()
	if save_manager == null:
		return
	const FPS_CYCLE := [30, 45, 60, 0]
	var idx := FPS_CYCLE.find(save_manager.fps_limit)
	save_manager.fps_limit = FPS_CYCLE[(idx + 1) % FPS_CYCLE.size()]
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
	_click()
	if save_manager == null:
		return
	if not _reset_confirm_pending:
		_reset_confirm_pending = true
		_refresh_settings_ui()
		return

	_reset_confirm_pending = false
	save_manager.reset_progress()
	if mission_manager != null:
		mission_manager.setup(save_manager)
	if squad != null and squad.formation != null:
		squad.formation.set_soldier_count(save_manager.get_starting_soldiers(), true)
		squad.formation.apply_skin(save_manager.selected_skin)
	_refresh_menu_ui()


func _on_btn_export_save_pressed() -> void:
	_click()
	if save_manager == null:
		return
	var code := save_manager.export_save_code()
	DisplayServer.clipboard_set(code)
	if save_status_label != null:
		save_status_label.text = "Skopiowano kod zapisu do schowka! ✓"


func _on_btn_import_save_pressed() -> void:
	_click()
	if save_manager == null:
		return
	var clip := DisplayServer.clipboard_get()
	if save_manager.import_save_code(clip):
		_apply_saved_settings()
		if mission_manager != null:
			mission_manager.setup(save_manager)
		if squad != null and squad.formation != null:
			squad.formation.set_soldier_count(save_manager.get_starting_soldiers(), true)
			squad.formation.apply_skin(save_manager.selected_skin)
		_refresh_menu_ui()
		if save_status_label != null:
			save_status_label.text = "Wczytano zapis ze schowka! ✓"
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)
	else:
		if save_status_label != null:
			save_status_label.text = "Brak poprawnego kodu zapisu w schowku."
		if audio_manager != null:
			audio_manager.play("gate_bad", -6.0, 0.05, 50)


func _open_tutorial() -> void:
	if tutorial_overlay == null:
		return
	_tutorial_page = 0
	_refresh_tutorial_page()
	tutorial_overlay.visible = true


func _close_tutorial() -> void:
	if tutorial_overlay != null:
		tutorial_overlay.visible = false
	if save_manager != null and not save_manager.tutorial_seen:
		save_manager.tutorial_seen = true
		save_manager.save_data()


func _refresh_tutorial_page() -> void:
	var total := TUTORIAL_PAGES.size()
	_tutorial_page = clampi(_tutorial_page, 0, total - 1)
	var page: Dictionary = TUTORIAL_PAGES[_tutorial_page]

	if tutorial_header != null:
		tutorial_header.text = "SAMOUCZEK  (%d / %d)" % [_tutorial_page + 1, total]
	if tutorial_title != null:
		tutorial_title.text = str(page.get("title", ""))
	if tutorial_body != null:
		tutorial_body.text = str(page.get("body", ""))
	if tutorial_image != null:
		var img_path := str(page.get("image", ""))
		if not img_path.is_empty():
			tutorial_image.texture = load(img_path) as Texture2D

	if tutorial_dots != null:
		var dots := ""
		for i in range(total):
			dots += ("●" if i == _tutorial_page else "○")
			if i < total - 1:
				dots += "   "
		tutorial_dots.text = dots

	if btn_tut_prev != null:
		btn_tut_prev.disabled = (_tutorial_page == 0)
	if btn_tut_next != null:
		btn_tut_next.text = "ZACZNIJ GRĘ! ✓" if (_tutorial_page == total - 1) else "DALEJ ▶"


func _on_btn_tut_prev_pressed() -> void:
	if _tutorial_page > 0:
		_tutorial_page -= 1
		_refresh_tutorial_page()
		if audio_manager != null:
			audio_manager.play("ui_click", -6.0, 0.04, 40)


func _on_btn_tut_next_pressed() -> void:
	if _tutorial_page < TUTORIAL_PAGES.size() - 1:
		_tutorial_page += 1
		_refresh_tutorial_page()
		if audio_manager != null:
			audio_manager.play("ui_click", -6.0, 0.04, 40)
	else:
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)
		_close_tutorial()


func _on_btn_tut_skip_pressed() -> void:
	if audio_manager != null:
		audio_manager.play("ui_click", -6.0, 0.04, 40)
	_close_tutorial()


func _on_tutorial_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_tutorial_drag_start_x = t.position.x
			_tutorial_dragging = true
		elif _tutorial_dragging:
			_tutorial_dragging = false
			var dx := t.position.x - _tutorial_drag_start_x
			if dx < -60.0:
				_on_btn_tut_next_pressed()
			elif dx > 60.0:
				_on_btn_tut_prev_pressed()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_tutorial_drag_start_x = mb.position.x
				_tutorial_dragging = true
			elif _tutorial_dragging:
				_tutorial_dragging = false
				var dx := mb.position.x - _tutorial_drag_start_x
				if dx < -60.0:
					_on_btn_tut_next_pressed()
				elif dx > 60.0:
					_on_btn_tut_prev_pressed()


func _on_btn_open_patch_notes_pressed() -> void:
	_click()
	if settings_panel != null:
		settings_panel.visible = false
	if patch_notes_body != null:
		patch_notes_body.text = PatchNotes.get_formatted_text()
	if patch_notes_panel != null:
		patch_notes_panel.visible = true


func _on_btn_close_patch_notes_pressed() -> void:
	_click()
	if patch_notes_panel != null:
		patch_notes_panel.visible = false
	if settings_panel != null:
		settings_panel.visible = true


func _on_dev_author_gui_input(event: InputEvent) -> void:
	var tapped := (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if not tapped:
		return
	_click()
	if save_manager != null and save_manager.dev_mode:
		_on_btn_exit_dev_pressed()
		return
	if credits_panel != null:
		credits_panel.visible = false
	if dev_code_error != null:
		dev_code_error.visible = false
	if dev_code_input != null:
		dev_code_input.text = ""
	if dev_passcode_panel != null:
		dev_passcode_panel.visible = true
		if dev_code_input != null:
			dev_code_input.grab_focus()


func _on_btn_dev_cancel_pressed() -> void:
	_click()
	if dev_passcode_panel != null:
		dev_passcode_panel.visible = false
	if credits_panel != null:
		credits_panel.visible = true


func _on_dev_code_submitted(_text: String) -> void:
	_on_btn_dev_unlock_pressed()


func _on_btn_dev_unlock_pressed() -> void:
	if save_manager == null or dev_code_input == null:
		return
	var entered := dev_code_input.text.strip_edges()
	if entered == SaveManager.DEV_PASSCODE:
		save_manager.set_dev_mode(true)
		if dev_passcode_panel != null:
			dev_passcode_panel.visible = false
		if dev_code_error != null:
			dev_code_error.visible = false
		_refresh_menu_ui()
		if credits_panel != null:
			credits_panel.visible = true
		if audio_manager != null:
			audio_manager.play("gate_good", -4.0, 0.05, 50)
	else:
		if dev_code_error != null:
			dev_code_error.visible = true
		if audio_manager != null:
			audio_manager.play("gate_bad", -6.0, 0.05, 50)


func _on_btn_exit_dev_pressed() -> void:
	_click()
	if save_manager != null:
		save_manager.set_dev_mode(false)
		if squad != null and squad.formation != null:
			squad.formation.set_soldier_count(save_manager.get_starting_soldiers(), true)
	_refresh_menu_ui()


# --- Dynamic UI (Built under UI/RootControl without touching scenes/main.tscn) ---

func _setup_dynamic_ui() -> void:
	var ui_root := get_node_or_null("UI/RootControl") as Control
	if ui_root == null:
		return
	_setup_menu_extra_ui()
	_setup_upgrades_weapons_and_prestige()
	_setup_missions_tabs()
	_setup_skins_modal(ui_root)
	_setup_bestiary_modal(ui_root)
	_setup_prestige_modal(ui_root)
	_setup_weapon_swap_modal(ui_root)


func _make_card_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.055, 0.08, 0.14, 0.94)
	st.border_color = Color(0.28, 0.65, 0.95, 0.75)
	st.set_border_width_all(3)
	st.set_corner_radius_all(22)
	st.set_content_margin_all(26)
	return st


func _setup_menu_extra_ui() -> void:
	if menu_panel == null:
		return
	var title_banner := menu_panel.get_node_or_null("TitleBanner") as VBoxContainer
	if title_banner != null:
		_prestige_badge_label = Label.new()
		_prestige_badge_label.name = "PrestigeBadgeLabel"
		_prestige_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prestige_badge_label.add_theme_font_size_override("font_size", 24)
		_prestige_badge_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25, 1.0))
		_prestige_badge_label.visible = false
		title_banner.add_child(_prestige_badge_label)

	var bottom_dock := menu_panel.get_node_or_null("BottomDock") as Control
	var dock_vbox := menu_panel.get_node_or_null("BottomDock/VBox") as VBoxContainer
	if bottom_dock != null:
		bottom_dock.offset_top = -556.0
	if dock_vbox != null:
		var extra_row := HBoxContainer.new()
		extra_row.name = "MenuExtraRow"
		extra_row.add_theme_constant_override("separation", 12)
		dock_vbox.add_child(extra_row)

		_btn_boss_rush = Button.new()
		_btn_boss_rush.name = "BtnBossRush"
		_btn_boss_rush.custom_minimum_size = Vector2(0, 68)
		_btn_boss_rush.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_boss_rush.add_theme_font_size_override("font_size", 22)
		_btn_boss_rush.text = "BOSS RUSH ☠"
		_btn_boss_rush.pressed.connect(_on_btn_boss_rush_pressed)
		extra_row.add_child(_btn_boss_rush)

		_btn_open_skins = Button.new()
		_btn_open_skins.name = "BtnOpenSkins"
		_btn_open_skins.custom_minimum_size = Vector2(0, 68)
		_btn_open_skins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_open_skins.add_theme_font_size_override("font_size", 22)
		_btn_open_skins.text = "SKINY"
		_btn_open_skins.pressed.connect(_on_btn_open_skins_pressed)
		extra_row.add_child(_btn_open_skins)

		_btn_open_bestiary = Button.new()
		_btn_open_bestiary.name = "BtnOpenBestiary"
		_btn_open_bestiary.custom_minimum_size = Vector2(0, 68)
		_btn_open_bestiary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_open_bestiary.add_theme_font_size_override("font_size", 22)
		_btn_open_bestiary.text = "BESTIARIUSZ"
		_btn_open_bestiary.pressed.connect(_on_btn_open_bestiary_pressed)
		extra_row.add_child(_btn_open_bestiary)


func _setup_upgrades_weapons_and_prestige() -> void:
	if upgrades_panel == null:
		return
	var vbox := upgrades_panel.get_node_or_null("Center/Card/VBox") as VBoxContainer
	if vbox == null:
		return
	vbox.add_theme_constant_override("separation", 14)

	var close_btn := vbox.get_node_or_null("BtnCloseUpgrades")
	var insert_idx := close_btn.get_index() if close_btn != null else vbox.get_child_count()

	var w_header := Label.new()
	w_header.text = "WYBÓR BRONI (TAKTYCZNE SIDEGRADE'Y)"
	w_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w_header.add_theme_font_size_override("font_size", 24)
	w_header.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0, 1.0))
	vbox.add_child(w_header)
	vbox.move_child(w_header, insert_idx)
	insert_idx += 1

	var w_grid := GridContainer.new()
	w_grid.name = "WeaponSelectorGrid"
	w_grid.columns = 3
	w_grid.add_theme_constant_override("h_separation", 10)
	w_grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(w_grid)
	vbox.move_child(w_grid, insert_idx)
	insert_idx += 1

	_weapon_grid_buttons.clear()
	for w_info in WEAPON_INFO:
		var wid := int(w_info["id"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 64)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 19)
		btn.pressed.connect(func() -> void: _on_select_weapon_from_upgrades(wid))
		w_grid.add_child(btn)
		_weapon_grid_buttons.append(btn)

	_weapon_desc_label = Label.new()
	_weapon_desc_label.name = "WeaponDescLabel"
	_weapon_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_desc_label.custom_minimum_size = Vector2(0, 52)
	_weapon_desc_label.add_theme_font_size_override("font_size", 20)
	_weapon_desc_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 0.95))
	vbox.add_child(_weapon_desc_label)
	vbox.move_child(_weapon_desc_label, insert_idx)
	insert_idx += 1

	_btn_prestige = Button.new()
	_btn_prestige.name = "BtnPrestige"
	_btn_prestige.custom_minimum_size = Vector2(0, 68)
	_btn_prestige.add_theme_font_size_override("font_size", 22)
	_btn_prestige.text = "★ ODRODZENIE / PRESTIŻ (Odblokuj na Lvl 50)"
	_btn_prestige.pressed.connect(_on_btn_prestige_pressed)
	vbox.add_child(_btn_prestige)
	vbox.move_child(_btn_prestige, insert_idx)


func _refresh_upgrades_weapons_and_prestige() -> void:
	if save_manager == null:
		return
	for i in range(mini(_weapon_grid_buttons.size(), WEAPON_INFO.size())):
		var btn := _weapon_grid_buttons[i]
		var w_info: Dictionary = WEAPON_INFO[i]
		var wid := int(w_info["id"])
		if wid == 3:
			btn.disabled = true
			btn.text = "GRANATNIK (WYŁĄCZONY)"
			btn.remove_theme_color_override("font_color")
			continue
		var unlocked := save_manager.is_weapon_unlocked(wid)
		var is_sel := (save_manager.selected_weapon == wid)
		btn.disabled = not unlocked
		if is_sel:
			btn.text = "✓ %s" % str(w_info["name"])
			btn.add_theme_color_override("font_color", Color(0.35, 1.0, 0.60, 1.0))
		elif unlocked:
			btn.text = str(w_info["name"])
			btn.remove_theme_color_override("font_color")
		else:
			btn.text = "🔒 %s (Lvl %d)" % [str(w_info["name"]), int(w_info["unlock_lvl"])]
			btn.remove_theme_color_override("font_color")

	if _weapon_desc_label != null:
		var sel := clampi(save_manager.selected_weapon, 0, WEAPON_INFO.size() - 1)
		if sel == 3:
			sel = 0
		var info: Dictionary = WEAPON_INFO[sel]
		_weapon_desc_label.text = "%s: %s" % [str(info["name"]), str(info["desc"])]

	if _btn_prestige != null:
		var can_p := save_manager.can_prestige()
		_btn_prestige.disabled = not can_p
		if can_p:
			_btn_prestige.text = "★ ODRODZENIE (PRESTIŻ %d → %d: +%d%% DMG i Złota)" % [
				save_manager.prestige_level, save_manager.prestige_level + 1, (save_manager.prestige_level + 1) * 25
			]
		else:
			_btn_prestige.text = "★ ODRODZENIE / PRESTIŻ (Odblokuj na Lvl 50)"


func _on_select_weapon_from_upgrades(weapon_id: int) -> void:
	if weapon_id == 3 or save_manager == null or not save_manager.is_weapon_unlocked(weapon_id):
		return
	save_manager.selected_weapon = weapon_id
	save_manager.save_data()
	if audio_manager != null:
		audio_manager.play("ui_click", -6.0, 0.04, 40)
	_refresh_menu_ui()


func _setup_missions_tabs() -> void:
	if missions_panel == null:
		return
	var vbox := missions_panel.get_node_or_null("Center/Card/VBox") as VBoxContainer
	if vbox == null or missions_list_vbox == null:
		return
	var tab_row := HBoxContainer.new()
	tab_row.name = "MissionsTabsRow"
	tab_row.add_theme_constant_override("separation", 12)
	vbox.add_child(tab_row)
	vbox.move_child(tab_row, missions_list_vbox.get_index())

	_btn_tab_missions = Button.new()
	_btn_tab_missions.custom_minimum_size = Vector2(0, 62)
	_btn_tab_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_missions.add_theme_font_size_override("font_size", 24)
	_btn_tab_missions.text = "MISJE"
	_btn_tab_missions.pressed.connect(func() -> void:
		_click()
		_missions_tab_idx = 0
		_rebuild_missions_ui()
	)
	tab_row.add_child(_btn_tab_missions)

	_btn_tab_challenges = Button.new()
	_btn_tab_challenges.custom_minimum_size = Vector2(0, 62)
	_btn_tab_challenges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_challenges.add_theme_font_size_override("font_size", 24)
	_btn_tab_challenges.text = "WYZWANIA DNIA"
	_btn_tab_challenges.pressed.connect(func() -> void:
		_click()
		_missions_tab_idx = 1
		_rebuild_missions_ui()
	)
	tab_row.add_child(_btn_tab_challenges)


func _build_modal_shell(panel_name: String, title_text: String, title_color: Color, card_width: float = 900.0) -> Dictionary:
	var panel := Control.new()
	panel.name = panel_name
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.08, 0.72)
	panel.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(card_width, 0)
	card.add_theme_stylebox_override("panel", _make_card_style())
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	card.add_child(vbox)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", title_color)
	vbox.add_child(title)

	return {"panel": panel, "vbox": vbox}


func _setup_skins_modal(ui_root: Control) -> void:
	var shell := _build_modal_shell("SkinsPanel", "SKINY ODDZIAŁU", Color(0.42, 0.92, 1.0, 1.0), 880.0)
	_skins_panel = shell["panel"]
	var vbox: VBoxContainer = shell["vbox"]
	ui_root.add_child(_skins_panel)

	_skins_gold_label = Label.new()
	_skins_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skins_gold_label.add_theme_font_size_override("font_size", 30)
	_skins_gold_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
	vbox.add_child(_skins_gold_label)

	_skins_list_vbox = VBoxContainer.new()
	_skins_list_vbox.add_theme_constant_override("separation", 14)
	vbox.add_child(_skins_list_vbox)

	var btn_close := Button.new()
	btn_close.custom_minimum_size = Vector2(0, 78)
	btn_close.add_theme_font_size_override("font_size", 30)
	btn_close.text = "ZAMKNIJ"
	btn_close.pressed.connect(func() -> void:
		_click()
		if _skins_panel != null:
			_skins_panel.visible = false
	)
	vbox.add_child(btn_close)


func _rebuild_skins_ui() -> void:
	if _skins_list_vbox == null or save_manager == null:
		return
	if _skins_gold_label != null:
		_skins_gold_label.text = "TWOJE ZŁOTO: ∞ (TRYB DEV)" if save_manager.dev_mode else "TWOJE ZŁOTO: %d" % save_manager.total_gold
	for child in _skins_list_vbox.get_children():
		child.queue_free()

	for sid in range(4):
		var s_name := save_manager.get_skin_name(sid)
		var cost := save_manager.get_skin_cost(sid)
		var unlocked := save_manager.is_skin_unlocked(sid)
		var is_sel := (save_manager.selected_skin == sid)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 82)
		btn.add_theme_font_size_override("font_size", 26)
		if is_sel:
			btn.text = "✓ %s  (AKTYWNY)" % s_name.to_upper()
			btn.disabled = true
		elif unlocked:
			btn.text = "%s  •  WYBIERZ" % s_name.to_upper()
		else:
			btn.text = "🔒 %s  •  ODBLOKUJ ZA %d zł" % [s_name.to_upper(), cost]
			btn.disabled = (not save_manager.dev_mode) and (save_manager.total_gold < cost)
		var skin_id := sid
		btn.pressed.connect(func() -> void: _on_skin_button_pressed(skin_id))
		_skins_list_vbox.add_child(btn)


func _on_skin_button_pressed(skin_id: int) -> void:
	if save_manager == null:
		return
	if save_manager.unlock_or_select_skin(skin_id):
		if squad != null and squad.formation != null:
			squad.formation.apply_skin(save_manager.selected_skin)
		if audio_manager != null:
			audio_manager.play("gate_good", -5.0, 0.05, 50)
		_rebuild_skins_ui()
		_refresh_menu_ui()


func _setup_bestiary_modal(ui_root: Control) -> void:
	var shell := _build_modal_shell("BestiaryPanel", "BESTIARIUSZ", Color(1.0, 0.62, 0.35, 1.0), 920.0)
	_bestiary_panel = shell["panel"]
	var vbox: VBoxContainer = shell["vbox"]
	ui_root.add_child(_bestiary_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 860)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_bestiary_list_vbox = VBoxContainer.new()
	_bestiary_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bestiary_list_vbox.add_theme_constant_override("separation", 12)
	scroll.add_child(_bestiary_list_vbox)

	var btn_close := Button.new()
	btn_close.custom_minimum_size = Vector2(0, 78)
	btn_close.add_theme_font_size_override("font_size", 30)
	btn_close.text = "ZAMKNIJ"
	btn_close.pressed.connect(func() -> void:
		_click()
		if _bestiary_panel != null:
			_bestiary_panel.visible = false
	)
	vbox.add_child(btn_close)


func _rebuild_bestiary_ui() -> void:
	if _bestiary_list_vbox == null or save_manager == null:
		return
	for child in _bestiary_list_vbox.get_children():
		child.queue_free()

	for entry in BESTIARY_ENTRIES:
		var key := str(entry["key"])
		var kills := save_manager.get_bestiary_kills(key)
		var is_boss := bool(entry.get("is_boss", false))

		var card := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.10, 0.08, 0.14, 0.90) if is_boss else Color(0.08, 0.12, 0.18, 0.90)
		st.border_color = Color(0.95, 0.45, 0.35, 0.7) if is_boss else Color(0.30, 0.55, 0.85, 0.55)
		st.set_border_width_all(2)
		st.set_corner_radius_all(12)
		st.set_content_margin_all(14)
		card.add_theme_stylebox_override("panel", st)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", 2)
		row.add_child(left)

		var name_lbl := Label.new()
		name_lbl.text = str(entry["name"])
		name_lbl.add_theme_font_size_override("font_size", 24)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.45, 1.0) if is_boss else Color(0.85, 0.95, 1.0, 1.0))
		left.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(entry["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 18)
		desc_lbl.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90, 0.9))
		left.add_child(desc_lbl)

		var count_lbl := Label.new()
		count_lbl.text = "%d" % kills
		count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count_lbl.add_theme_font_size_override("font_size", 32)
		count_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0) if kills > 0 else Color(0.5, 0.55, 0.65, 0.8))
		row.add_child(count_lbl)

		_bestiary_list_vbox.add_child(card)


func _setup_prestige_modal(ui_root: Control) -> void:
	var shell := _build_modal_shell("PrestigePanel", "★ ODRODZENIE (PRESTIŻ) ★", Color(1.0, 0.84, 0.25, 1.0), 880.0)
	_prestige_panel = shell["panel"]
	var vbox: VBoxContainer = shell["vbox"]
	ui_root.add_child(_prestige_panel)

	_prestige_info_label = Label.new()
	_prestige_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prestige_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prestige_info_label.add_theme_font_size_override("font_size", 24)
	_prestige_info_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	vbox.add_child(_prestige_info_label)

	var btn_confirm := Button.new()
	btn_confirm.custom_minimum_size = Vector2(0, 82)
	btn_confirm.add_theme_font_size_override("font_size", 28)
	btn_confirm.text = "POTWIERDŹ ODRODZENIE ★"
	var ok_st := StyleBoxFlat.new()
	ok_st.bg_color = Color(0.75, 0.45, 0.10, 1.0)
	ok_st.set_corner_radius_all(14)
	btn_confirm.add_theme_stylebox_override("normal", ok_st)
	btn_confirm.pressed.connect(_on_confirm_prestige_pressed)
	vbox.add_child(btn_confirm)

	var btn_cancel := Button.new()
	btn_cancel.custom_minimum_size = Vector2(0, 74)
	btn_cancel.add_theme_font_size_override("font_size", 28)
	btn_cancel.text = "ANULUJ"
	btn_cancel.pressed.connect(func() -> void:
		_click()
		if _prestige_panel != null:
			_prestige_panel.visible = false
	)
	vbox.add_child(btn_cancel)


func _on_btn_boss_rush_pressed() -> void:
	_click()
	if save_manager != null and (save_manager.dev_mode or save_manager.unlocked_level >= 10):
		_start_run_with_config(LevelConfig.get_boss_rush())


func _on_btn_open_skins_pressed() -> void:
	_click()
	_rebuild_skins_ui()
	if _skins_panel != null:
		_skins_panel.visible = true


func _on_btn_open_bestiary_pressed() -> void:
	_click()
	_rebuild_bestiary_ui()
	if _bestiary_panel != null:
		_bestiary_panel.visible = true


func _on_btn_prestige_pressed() -> void:
	_click()
	if save_manager == null or not save_manager.can_prestige():
		return
	if _prestige_info_label != null:
		var next_p := save_manager.prestige_level + 1
		_prestige_info_label.text = (
			"Czy na pewno chcesz dokonać Odrodzenia na Prestiż %d?\n\n"
			+ "ZYSKASZ NA STAŁE:\n"
			+ "• +%d%% Obrażeń i +%d%% Złota (łącznie)\n\n"
			+ "ZACHOWASZ:\n"
			+ "• Odblokowane Skiny i Bestiariusz\n\n"
			+ "ZRESETUJE SIĘ:\n"
			+ "• Poziomy (powrót do Level 1), Złoto, Stałe Ulepszenia i Wybrana Broń."
		) % [next_p, next_p * 25, next_p * 25]
	if _prestige_panel != null:
		_prestige_panel.visible = true


func _on_confirm_prestige_pressed() -> void:
	if save_manager == null:
		return
	if save_manager.perform_prestige():
		if _prestige_panel != null:
			_prestige_panel.visible = false
		if upgrades_panel != null:
			upgrades_panel.visible = false
		if squad != null and squad.formation != null:
			squad.formation.set_soldier_count(save_manager.get_starting_soldiers(), true)
			squad.formation.apply_skin(save_manager.selected_skin)
		if audio_manager != null:
			audio_manager.play("victory", -3.0, 0.0, 150)
			audio_manager.vibrate(60)
		_refresh_menu_ui()


func _setup_weapon_swap_modal(ui_root: Control) -> void:
	var shell := _build_modal_shell("WeaponSwapPanel", "ZNALEZIONO NOWĄ BROŃ!", Color(0.75, 0.48, 1.0, 1.0), 860.0)
	_weapon_swap_panel = shell["panel"]
	_weapon_swap_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var vbox: VBoxContainer = shell["vbox"]
	ui_root.add_child(_weapon_swap_panel)

	_weapon_swap_info_label = Label.new()
	_weapon_swap_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_swap_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_swap_info_label.add_theme_font_size_override("font_size", 24)
	_weapon_swap_info_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	vbox.add_child(_weapon_swap_info_label)

	_btn_weapon_swap_take = Button.new()
	_btn_weapon_swap_take.custom_minimum_size = Vector2(0, 82)
	_btn_weapon_swap_take.add_theme_font_size_override("font_size", 28)
	_btn_weapon_swap_take.text = "WEŹ NOWĄ BROŃ"
	var take_st := StyleBoxFlat.new()
	take_st.bg_color = Color(0.16, 0.56, 0.34, 1.0)
	take_st.set_corner_radius_all(14)
	_btn_weapon_swap_take.add_theme_stylebox_override("normal", take_st)
	_btn_weapon_swap_take.pressed.connect(_on_weapon_swap_take_pressed)
	vbox.add_child(_btn_weapon_swap_take)

	_btn_weapon_swap_keep = Button.new()
	_btn_weapon_swap_keep.custom_minimum_size = Vector2(0, 74)
	_btn_weapon_swap_keep.add_theme_font_size_override("font_size", 26)
	_btn_weapon_swap_keep.text = "ZOSTAW OBECNĄ"
	_btn_weapon_swap_keep.pressed.connect(_on_weapon_swap_keep_pressed)
	vbox.add_child(_btn_weapon_swap_keep)


func _on_weapon_swap_offered(new_weapon_id: int) -> void:
	if state != GameState.PLAYING or combat == null:
		return
	if new_weapon_id == 3 or new_weapon_id == combat.get_weapon_type():
		return

	var cur_id := clampi(combat.get_weapon_type(), 0, WEAPON_INFO.size() - 1)
	var new_id := clampi(new_weapon_id, 0, WEAPON_INFO.size() - 1)
	_pending_swap_weapon_id = new_id

	var cur_info: Dictionary = WEAPON_INFO[cur_id]
	var new_info: Dictionary = WEAPON_INFO[new_id]
	var cur_name := str(cur_info["name"])
	var new_name := str(new_info["name"])

	if _weapon_swap_info_label != null:
		_weapon_swap_info_label.text = (
			"OBECNA BROŃ: %s\n%s\n\n"
			+ "NOWA BROŃ: %s\n%s"
		) % [cur_name, str(cur_info["desc"]), new_name, str(new_info["desc"])]
	if _btn_weapon_swap_take != null:
		_btn_weapon_swap_take.text = "WEŹ %s" % new_name
	if _btn_weapon_swap_keep != null:
		_btn_weapon_swap_keep.text = "ZOSTAW %s" % cur_name
	if _weapon_swap_panel != null:
		_weapon_swap_panel.visible = true
	get_tree().paused = true


func _on_weapon_swap_take_pressed() -> void:
	_click()
	if combat != null and _pending_swap_weapon_id >= 0 and _pending_swap_weapon_id != 3:
		combat.set_weapon_type(_pending_swap_weapon_id)
		var w_name := str(WEAPON_INFO[clampi(_pending_swap_weapon_id, 0, WEAPON_INFO.size() - 1)]["name"])
		if squad != null:
			FloatingPopup.spawn(combat, squad.position + Vector3(0.0, 1.5, -1.5), "BROŃ: %s!" % w_name, Color(0.75, 0.42, 1.0, 1.0), 96)
	_pending_swap_weapon_id = -1
	if _weapon_swap_panel != null:
		_weapon_swap_panel.visible = false
	get_tree().paused = false


func _on_weapon_swap_keep_pressed() -> void:
	_click()
	_pending_swap_weapon_id = -1
	if _weapon_swap_panel != null:
		_weapon_swap_panel.visible = false
	get_tree().paused = false


