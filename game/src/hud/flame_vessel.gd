class_name FlameVessel
extends Control
## HD Flame gauge (M6-4): glass bell whose inner polygon fills with fire as Flame rises (0..99).
## Coordinates are in sprite pixels (3 px per 640x360 unit), so the node is scaled by 1/3.

const SPRITE_PATH: String = "res://assets/hd/ui/hud_vessel.png"
const PX_PER_UNIT: float = 3.0
const FLAME_MAX: float = 99.0
## Inner edge of the bell (sprite px), top -> bottom. Measured from the 685x842 source (x0.1577).
const LEFT_EDGE: Array[Vector2] = [Vector2(29, 25), Vector2(24, 36), Vector2(21, 50), Vector2(18, 66), Vector2(16, 79), Vector2(17, 88)]
const RIGHT_EDGE: Array[Vector2] = [Vector2(79, 25), Vector2(84, 36), Vector2(88, 50), Vector2(90, 66), Vector2(92, 79), Vector2(91, 88)]
const COLOR_F1: Color = Color("#c4501f")
const COLOR_F2: Color = Color("#f08a2c")
const COLOR_F3: Color = Color("#ffc857")

var level: int = 0
var cap: int = 99
var _fill: Polygon2D
var _locked: Polygon2D
var _surface: Line2D
var _sprite: TextureRect
var _ticks: Array[Line2D] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = Vector2.ONE / PX_PER_UNIT
	# The source art has an opaque interior, so the fire is drawn on top of the glass, semi-transparent.
	_sprite = TextureRect.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SPRITE_PATH):
		_sprite.texture = load(SPRITE_PATH) as Texture2D
	add_child(_sprite)
	_fill = Polygon2D.new()
	add_child(_fill)
	_surface = Line2D.new()
	_surface.width = 2.0
	_surface.default_color = Color("#fff1c2", 0.9)
	add_child(_surface)
	_locked = Polygon2D.new()
	_locked.color = Color("#2b2236", 0.7)
	add_child(_locked)
	for tick_value: int in [33, 66]:
		var tick: Line2D = Line2D.new()
		tick.width = 1.5
		tick.default_color = Color("#0d0b14", 0.6)
		var y: float = y_for(float(tick_value))
		tick.points = PackedVector2Array([Vector2(edge_x(LEFT_EDGE, y), y), Vector2(edge_x(RIGHT_EDGE, y), y)])
		add_child(tick)
		_ticks.append(tick)
	if _sprite.texture != null:
		size = _sprite.texture.get_size()
		custom_minimum_size = size / PX_PER_UNIT
	set_flame(0, 99)


## Y (sprite px) of a flame value: bottom of the bell at 0, top at 99.
static func y_for(value: float) -> float:
	var top: float = LEFT_EDGE[0].y
	var bottom: float = LEFT_EDGE[LEFT_EDGE.size() - 1].y
	return lerpf(bottom, top, clampf(value / FLAME_MAX, 0.0, 1.0))


static func edge_x(edge: Array[Vector2], y: float) -> float:
	if y <= edge[0].y:
		return edge[0].x
	for i: int in range(1, edge.size()):
		if y <= edge[i].y:
			var t: float = (y - edge[i - 1].y) / (edge[i].y - edge[i - 1].y)
			return lerpf(edge[i - 1].x, edge[i].x, t)
	return edge[edge.size() - 1].x


static func color_for(value: int) -> Color:
	if value >= 66:
		return COLOR_F3
	if value >= 33:
		return COLOR_F2
	return COLOR_F1


## Polygon of the bell interior between flame values `from_v` (lower) and `to_v` (upper).
static func band_polygon(from_v: float, to_v: float) -> PackedVector2Array:
	var y_low: float = y_for(from_v)
	var y_high: float = y_for(to_v)
	var steps: int = 10
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	for i: int in steps + 1:
		var y: float = lerpf(y_high, y_low, float(i) / float(steps))
		left.append(Vector2(edge_x(LEFT_EDGE, y), y))
		right.append(Vector2(edge_x(RIGHT_EDGE, y), y))
	right.reverse()
	return left + right


func set_flame(current: int, new_cap: int) -> void:
	level = clampi(current, 0, int(FLAME_MAX))
	cap = clampi(new_cap, 0, int(FLAME_MAX))
	_fill.visible = level > 0
	_surface.visible = level > 0
	if level > 0:
		_fill.polygon = band_polygon(0.0, float(level))
		var tint: Color = color_for(level)
		tint.a = 0.78
		_fill.color = tint
		var y: float = y_for(float(level))
		_surface.points = PackedVector2Array([Vector2(edge_x(LEFT_EDGE, y), y), Vector2(edge_x(RIGHT_EDGE, y), y)])
	_locked.visible = cap < int(FLAME_MAX)
	if _locked.visible:
		_locked.polygon = band_polygon(float(cap), FLAME_MAX)
