class_name GameManager
extends Node
## Main scene coordinator for Stages 2 & 3.
##
## Connects InfiniteHighway, SquadController, CombatManager, HUD, and Game Over / Restart.

@onready var highway: InfiniteHighway = %InfiniteHighway
@onready var squad: SquadController = %Squad
@onready var combat: CombatManager = %CombatManager

@onready var stats_label: Label = %StatsLabel
@onready var lane_label: Label = %LaneLabel
@onready var game_over_panel: Control = %GameOverPanel
@onready var game_over_summary: Label = %GameOverSummary

var _is_game_over: bool = false


func _ready() -> void:
	if squad != null and squad.formation != null:
		squad.formation.soldier_count_changed.connect(_on_soldier_count_changed)

	if combat != null:
		combat.game_over.connect(_on_game_over)
		combat.setup(squad, highway)

	if game_over_panel != null:
		game_over_panel.visible = false

	_update_hud()


func _process(_delta: float) -> void:
	_update_hud()


func _update_hud() -> void:
	if stats_label != null and squad != null and squad.formation != null:
		var count := squad.formation.get_soldier_count()
		var wave := combat.current_wave if combat != null else 1
		var kills := combat.total_kills if combat != null else 0
		var fps := Engine.get_frames_per_second()
		stats_label.text = "Oddział: %d   |   Fala: %d   |   Zabici: %d   |   FPS: %d" % [count, wave, kills, fps]

	if lane_label != null and squad != null:
		var dist := int(highway.distance_traveled) if highway != null else 0
		lane_label.text = "Pas: %s   (%d m)" % [squad.get_current_lane_label(), dist]


func _on_soldier_count_changed(_new_count: int) -> void:
	_update_hud()


func _on_game_over(total_kills: int, wave_reached: int) -> void:
	_is_game_over = true
	if highway != null:
		highway.is_scrolling = false
	if squad != null:
		squad.set_process(false)
		squad.set_process_unhandled_input(false)

	var dist := int(highway.distance_traveled) if highway != null else 0
	if game_over_summary != null:
		game_over_summary.text = "Fala: %d\nPokonane zombie: %d\nDystans: %d m" % [wave_reached, total_kills, dist]
	if game_over_panel != null:
		game_over_panel.visible = true


func _on_btn_restart_pressed() -> void:
	_is_game_over = false
	if game_over_panel != null:
		game_over_panel.visible = false

	if highway != null:
		highway.distance_traveled = 0.0
		highway.is_scrolling = true

	if squad != null:
		squad.reset_position()
		squad.set_process(true)
		squad.set_process_unhandled_input(true)
		if squad.formation != null:
			squad.formation.set_soldier_count(squad.formation.starting_soldiers, true)

	if combat != null:
		combat.reset_combat()

	_update_hud()


func _on_btn_minus_pressed() -> void:
	if _is_game_over:
		return
	if squad != null and squad.formation != null:
		squad.formation.remove_soldiers(1)
		if squad.formation.get_soldier_count() <= 0 and combat != null:
			_on_game_over(combat.total_kills, combat.current_wave)


func _on_btn_plus_pressed() -> void:
	if _is_game_over:
		return
	if squad != null and squad.formation != null:
		squad.formation.add_soldiers(1)


func _on_btn_plus5_pressed() -> void:
	if _is_game_over:
		return
	if squad != null and squad.formation != null:
		squad.formation.add_soldiers(5)


func _on_btn_reset_pressed() -> void:
	_on_btn_restart_pressed()
