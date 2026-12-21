class_name FloatingPopup
extends Label3D
## Rising 3D floating combat/reward popup (+3, x2!, +4 zł, BOOM!, GIGANT!)
## plus static helper for spawning a brief soldier death corpse on loss.

const MAX_ACTIVE_POPUPS: int = 18

var _lifetime: float = 0.85
var _elapsed: float = 0.0
var _rise_speed: float = 2.6
var _base_color: Color = Color.WHITE

static var _soldier_death_tex: Texture2D
static var _active_popups: Array[FloatingPopup] = []
static var _pool: Array[FloatingPopup] = []


static func spawn(parent: Node, world_pos: Vector3, popup_text: String, color: Color = Color.WHITE, size_px: int = 86) -> void:
	if parent == null:
		return

	# Prune any popups freed externally (e.g., on scene reload)
	var i := _active_popups.size() - 1
	while i >= 0:
		if not is_instance_valid(_active_popups[i]):
			_active_popups.remove_at(i)
		i -= 1

	if popup_text == "BOOM!" and _active_popups.size() >= 6:
		return

	var p: FloatingPopup = null
	if _active_popups.size() >= MAX_ACTIVE_POPUPS:
		p = _active_popups.pop_front()
	else:
		while not _pool.is_empty():
			var candidate := _pool.pop_back() as FloatingPopup
			if is_instance_valid(candidate):
				p = candidate
				break
		if p == null:
			p = FloatingPopup.new()
			p.outline_size = 16
			p.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			p.no_depth_test = true

	p.text = popup_text
	p.font_size = size_px
	p._base_color = color
	p._elapsed = 0.0
	p.modulate = color
	p.position = world_pos + Vector3(randf_range(-0.35, 0.35), 2.1, 0.0)
	p.visible = true
	p.set_process(true)

	if p.get_parent() != parent:
		if p.get_parent() != null:
			p.get_parent().remove_child(p)
		parent.add_child(p)

	_active_popups.append(p)


func _release() -> void:
	visible = false
	set_process(false)
	_active_popups.erase(self)
	if _pool.size() < MAX_ACTIVE_POPUPS:
		_pool.append(self)
	else:
		queue_free()


func _process(delta: float) -> void:
	_elapsed += delta
	position.y += _rise_speed * delta
	var alpha := clampf(1.0 - (_elapsed / _lifetime), 0.0, 1.0)
	modulate = Color(_base_color.r, _base_color.g, _base_color.b, alpha)
	if _elapsed >= _lifetime:
		_release()


static func spawn_soldier_corpse(parent: Node, world_pos: Vector3, highway_speed: float) -> void:
	if parent == null:
		return
	if _soldier_death_tex == null:
		_soldier_death_tex = load("res://assets/sprites/player_soldier/death.png") as Texture2D
	if _soldier_death_tex == null:
		return

	var corpse := Sprite3D.new()
	corpse.texture = _soldier_death_tex
	corpse.pixel_size = 0.0068
	corpse.offset = Vector2(0, 116)
	corpse.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	corpse.shaded = false
	corpse.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	corpse.position = Vector3(world_pos.x, 0.02, world_pos.z)
	parent.add_child(corpse)

	var tween := corpse.create_tween()
	tween.set_parallel(true)
	tween.tween_property(corpse, "position:z", world_pos.z + highway_speed * 0.45, 0.55)
	tween.tween_property(corpse, "modulate:a", 0.0, 0.55)
	tween.chain().tween_callback(corpse.queue_free)
