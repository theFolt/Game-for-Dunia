class_name InfiniteHighway
extends Node3D
## Infinite Treadmill controller for the 3-lane highway.
##
## Moves highway segments toward the player (+Z) and seamlessly recycles
## segments that pass behind the camera back to the front of the queue (-Z).

signal segment_recycled(segment: HighwaySegment)

@export var segment_scene: PackedScene
@export var segment_count: int = HighwayConfig.SEGMENT_COUNT
@export var scroll_speed: float = HighwayConfig.DEFAULT_SCROLL_SPEED
@export var is_scrolling: bool = true

## Distance behind Z = 0 at which a segment is recycled to the front.
@export var recycle_z_threshold: float = HighwayConfig.SEGMENT_LENGTH * 1.4

var distance_traveled: float = 0.0
var current_biome_id: int = 0
var _segments: Array[HighwaySegment] = []


func _ready() -> void:
	_spawn_initial_segments()


func set_biome(biome_id: int) -> void:
	var target_biome := clampi(biome_id, 0, HighwaySegment.BIOME_COUNT - 1)
	if target_biome == current_biome_id and not _segments.is_empty():
		return
	current_biome_id = target_biome
	for segment in _segments:
		if is_instance_valid(segment) and segment.position.z >= -95.0:
			segment.set_biome(current_biome_id)


func _process(delta: float) -> void:
	if not is_scrolling or _segments.is_empty():
		return

	var move_step := scroll_speed * delta
	distance_traveled += move_step

	for segment in _segments:
		segment.position.z += move_step

	_recycle_passed_segments()


func _spawn_initial_segments() -> void:
	_segments.clear()

	# Start one segment behind Z = 0 so the road stays visible beneath the camera.
	var seg_len := HighwayConfig.SEGMENT_LENGTH
	for i in range(segment_count):
		var segment := _create_segment_instance()
		segment.name = "HighwaySegment_%02d" % i
		segment.position = Vector3(0.0, 0.0, seg_len - float(i) * seg_len)
		add_child(segment)
		segment.set_biome(current_biome_id)
		_segments.append(segment)


func _create_segment_instance() -> HighwaySegment:
	if segment_scene != null:
		var instance := segment_scene.instantiate()
		if instance is HighwaySegment:
			return instance
		push_warning("InfiniteHighway: segment_scene root is not a HighwaySegment; falling back to default.")
		instance.queue_free()

	return HighwaySegment.new()


func _recycle_passed_segments() -> void:
	var seg_len := HighwayConfig.SEGMENT_LENGTH

	# Find the frontmost (most negative Z) segment to avoid floating-point gap drift.
	var frontmost_z := _get_frontmost_z()

	for segment in _segments:
		if segment.position.z > recycle_z_threshold:
			frontmost_z -= seg_len
			segment.position.z = frontmost_z
			if segment.current_biome_id != current_biome_id:
				segment.set_biome(current_biome_id)
			else:
				segment.randomize_details()
			segment_recycled.emit(segment)


func _get_frontmost_z() -> float:
	var min_z := INF
	for segment in _segments:
		if segment.position.z < min_z:
			min_z = segment.position.z
	return min_z
