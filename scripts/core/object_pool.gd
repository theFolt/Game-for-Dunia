class_name ObjectPool
extends Node3D
## Generic zero-allocation Node3D object pool for bullets and zombies.
##
## Pre-instantiates nodes on _ready() so gameplay never allocates or frees
## objects during intense horde waves (locking 60 FPS on Android).

@export var pooled_scene: PackedScene
@export var initial_size: int = 100
@export var allow_expand: bool = true
@export var max_size: int = 320

var _inactive: Array[Node3D] = []
var _active: Array[Node3D] = []


func _ready() -> void:
	if pooled_scene != null and initial_size > 0:
		prewarm(initial_size)


func prewarm(count: int) -> void:
	if pooled_scene == null:
		push_warning("ObjectPool (%s): pooled_scene is not assigned." % name)
		return

	for i in range(count):
		var node := _create_instance()
		_deactivate_node(node)
		_inactive.append(node)


func acquire() -> Node3D:
	var node: Node3D = null
	if not _inactive.is_empty():
		node = _inactive.pop_back()
	elif allow_expand and pooled_scene != null and (_active.size() + _inactive.size()) < max_size:
		node = _create_instance()
	else:
		return null

	node.visible = true
	node.set_process(true)
	node.set_meta(&"_pool_idx", _active.size())
	_active.append(node)
	return node


func release(node: Node3D) -> void:
	if node == null:
		return
	var idx: int = int(node.get_meta(&"_pool_idx", -1))
	if idx >= 0 and idx < _active.size() and _active[idx] == node:
		# O(1) swap-and-pop removal from active array.
		var last_idx := _active.size() - 1
		if idx != last_idx:
			var moved := _active[last_idx]
			_active[idx] = moved
			moved.set_meta(&"_pool_idx", idx)
		_active.pop_back()
	node.set_meta(&"_pool_idx", -1)

	_deactivate_node(node)
	_inactive.append(node)


func release_all() -> void:
	for node in _active:
		node.set_meta(&"_pool_idx", -1)
		_deactivate_node(node)
		_inactive.append(node)
	_active.clear()


func get_active_nodes() -> Array[Node3D]:
	return _active


func get_active_count() -> int:
	return _active.size()


func _create_instance() -> Node3D:
	var instance := pooled_scene.instantiate() as Node3D
	add_child(instance)
	return instance


func _deactivate_node(node: Node3D) -> void:
	node.visible = false
	node.set_process(false)
	node.position = Vector3(0.0, -50.0, 0.0)
