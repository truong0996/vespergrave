class_name WaxDisplay
extends Control
## HD Wax gauge (M6-4): candle niches, 5 per frame (frames stack for wax_max > 5, up to 9).
## Frame art bakes 4 candles + 1 empty niche; each slot is overlaid so it shows the right state.

const FRAME_PATH: String = "res://assets/hd/ui/hud_wax_frame.png"
const EMPTY_PATH: String = "res://assets/hd/ui/hud_wax_niche_empty.png"
const PX_PER_UNIT: float = 3.0
const SLOTS_PER_FRAME: int = 5
const NICHE_FIRST_X: float = 31.0
const NICHE_PITCH: float = 38.0
const NICHE_Y: float = 19.0
const NICHE_SIZE: Vector2 = Vector2(37.0, 82.0)
const FRAME_SIZE: Vector2 = Vector2(252.0, 115.0)

var _frame_tex: Texture2D
var _empty_tex: Texture2D
var _slots: Array[TextureRect] = []
var _full: Array[bool] = []
var _frames: Array[TextureRect] = []
var _inner: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(FRAME_PATH):
		_frame_tex = load(FRAME_PATH) as Texture2D
	if ResourceLoader.exists(EMPTY_PATH):
		_empty_tex = load(EMPTY_PATH) as Texture2D
	_inner = Control.new()
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.scale = Vector2.ONE / PX_PER_UNIT
	add_child(_inner)


func slot_count() -> int:
	return _slots.size()


func is_slot_full(index: int) -> bool:
	return index >= 0 and index < _full.size() and _full[index]


func set_wax(current: int, max_value: int) -> void:
	var frames_needed: int = ceili(float(maxi(max_value, 1)) / float(SLOTS_PER_FRAME))
	while _frames.size() < frames_needed:
		_add_frame(_frames.size())
	while _frames.size() > frames_needed:
		_frames.pop_back().queue_free()
	_slots.clear()
	_full.clear()
	for f: int in _frames.size():
		var frame: TextureRect = _frames[f]
		for child: Node in frame.get_children():
			child.queue_free()
		for s: int in SLOTS_PER_FRAME:
			var index: int = f * SLOTS_PER_FRAME + s
			var slot: TextureRect = _make_slot(index, s, current, max_value)
			frame.add_child(slot)
			_slots.append(slot)
			_full.append(index < current and index < max_value)
	custom_minimum_size = Vector2(FRAME_SIZE.x, FRAME_SIZE.y * _frames.size() - 10.0 * maxi(_frames.size() - 1, 0)) / PX_PER_UNIT
	size = custom_minimum_size


func _add_frame(f: int) -> void:
	var frame: TextureRect = TextureRect.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture = _frame_tex
	frame.position = Vector2(0.0, (FRAME_SIZE.y - 10.0) * f)
	_inner.add_child(frame)
	_frames.append(frame)


func _make_slot(index: int, s: int, current: int, max_value: int) -> TextureRect:
	var slot: TextureRect = TextureRect.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.position = Vector2(NICHE_FIRST_X + NICHE_PITCH * s, NICHE_Y)
	slot.size = NICHE_SIZE
	if index < current and index < max_value:
		# Candle art only exists in niches 0-3; reuse a crop for the 5th.
		if s >= 4 and _frame_tex != null:
			var crop: AtlasTexture = AtlasTexture.new()
			crop.atlas = _frame_tex
			crop.region = Rect2(NICHE_FIRST_X + NICHE_PITCH * float(s - 3), NICHE_Y, NICHE_SIZE.x, NICHE_SIZE.y)
			slot.texture = crop
		else:
			slot.modulate.a = 0.0
	else:
		slot.texture = _empty_tex
		if index >= max_value:
			slot.modulate = Color(0.45, 0.45, 0.5, 0.9)
	return slot
