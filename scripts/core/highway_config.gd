class_name HighwayConfig
extends RefCounted
## Central geometry and lane configuration for the 3-lane elevated highway.
##
## Coordinate conventions (Godot 3D):
## -X = Left lane (Support / Giant pedestals)
##  0 = Center lane (Gates / Gold / Obstacles)
## +X = Right lane (Main zombie horde)
## -Z = Forward along the highway (incoming segments and waves)
## +Z = Toward the camera / behind the squad

const LANE_COUNT: int = 3
const LANE_WIDTH: float = 3.6
const SHOULDER_WIDTH: float = 0.6

## Total road asphalt width (3 lanes + 2 shoulders).
const TOTAL_ROAD_WIDTH: float = LANE_COUNT * LANE_WIDTH + 2.0 * SHOULDER_WIDTH # 12.0 m

## X centers for each of the 3 lanes.
const LEFT_LANE_X: float = -LANE_WIDTH
const CENTER_LANE_X: float = 0.0
const RIGHT_LANE_X: float = LANE_WIDTH

## X positions of the dashed lane dividers.
const LEFT_DIVIDER_X: float = -LANE_WIDTH * 0.5
const RIGHT_DIVIDER_X: float = LANE_WIDTH * 0.5

## X positions of the outer guardrails.
const GUARDRAIL_HALF_X: float = TOTAL_ROAD_WIDTH * 0.5 - 0.15 # 5.85 m

## Maximum horizontal reach for squad outer edge before hitting guardrails.
const PLAYABLE_HALF_WIDTH: float = TOTAL_ROAD_WIDTH * 0.5 - 0.8 # 5.2 m

## Infinite treadmill defaults.
const SEGMENT_LENGTH: float = 20.0
const SEGMENT_COUNT: int = 13
const DEFAULT_SCROLL_SPEED: float = 14.0

## Enum representing the three tactical highway lanes.
enum Lane {
	LEFT = 0,
	CENTER = 1,
	RIGHT = 2,
}


static func get_lane_center_x(lane: Lane) -> float:
	match lane:
		Lane.LEFT:
			return LEFT_LANE_X
		Lane.CENTER:
			return CENTER_LANE_X
		Lane.RIGHT:
			return RIGHT_LANE_X
	return CENTER_LANE_X


static func get_lane_from_x(world_x: float) -> Lane:
	if world_x < LEFT_DIVIDER_X:
		return Lane.LEFT
	elif world_x > RIGHT_DIVIDER_X:
		return Lane.RIGHT
	return Lane.CENTER


static func get_lane_display_name(world_x: float, squad_half_width: float = 0.0) -> String:
	var left_edge := world_x - squad_half_width
	var right_edge := world_x + squad_half_width
	var on_left := left_edge < LEFT_DIVIDER_X
	var on_center := right_edge >= LEFT_DIVIDER_X and left_edge <= RIGHT_DIVIDER_X
	var on_right := right_edge > RIGHT_DIVIDER_X

	var lanes: PackedStringArray = []
	if on_left:
		lanes.append("LEWY (Wsparcie)")
	if on_center:
		lanes.append("ŚRODKOWY (Zasoby)")
	if on_right:
		lanes.append("PRAWY (Horda)")

	if lanes.is_empty():
		return "ŚRODKOWY"
	return " + ".join(lanes)
