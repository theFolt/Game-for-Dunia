class_name GameManager
extends Node
## Main scene coordinator and Stage 2 prototype HUD controller.
##
## Connects the InfiniteHighway, SquadController, and debug HUD controls so
## the 3-lane layout and squad formation can be tested immediately on PC and Android.

@onready var highway: InfiniteHighway = %InfiniteHighway
@onready var squad: SquadController = %Squad
@onready var stats_label: Label = %StatsLabel
@onready var lane_label: Label = %LaneLabel


func _ready() -> void:
	if squad != null and squad.formation != null:
		squad.formation.soldier_count_changed.connect(_on_soldier_count_changed)
	_update_hud()


func _process(_delta: float) -> void:
	_update_hud()


func _update_hud() -> void:
	if stats_label != null and squad != null and squad.formation != null:
		var count := squad.formation.get_soldier_count()
		var dist := highway.distance_traveled if highway != null else 0.0
		var fps := Engine.get_frames_per_second()
		stats_label.text = "Żołnierze: %d   |   Dystans: %d m   |   FPS: %d" % [count, int(dist), fps]

	if lane_label != null and squad != null:
		lane_label.text = "Pas: %s" % squad.get_current_lane_label()


func _on_soldier_count_changed(_new_count: int) -> void:
	_update_hud()


func _on_btn_minus_pressed() -> void:
	if squad != null and squad.formation != null:
		squad.formation.remove_soldiers(1)


func _on_btn_plus_pressed() -> void:
	if squad != null and squad.formation != null:
		squad.formation.add_soldiers(1)


func _on_btn_plus5_pressed() -> void:
	if squad != null and squad.formation != null:
		squad.formation.add_soldiers(5)


func _on_btn_reset_pressed() -> void:
	if squad != null and squad.formation != null:
		squad.formation.set_soldier_count(6)
