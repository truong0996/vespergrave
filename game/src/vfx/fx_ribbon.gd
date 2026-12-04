class_name FxRibbon
extends Node2D
## Trail ribbon: samples `target.global_position + offset` every physics frame; old samples taper and fade.
## Used as the wind behind a dash. Drawn in world space (top_level at the origin) as a coloured triangle strip.
## While `follow_state` is set, sampling stops (the ribbon is "released") as soon as the target leaves that state;
## the ribbon then drains and frees itself.

var target: Node2D = null
var offset: Vector2 = Vector2.ZERO
var life_frames: int = 12
var width: float = 2.0
var head_color: Color = FxColors.S6
var tail_color: Color = FxColors.S4
var wobble_amp: float = 0.0
var wobble_speed: float = 0.35
var follow_state: StringName = &""
var released: bool = false

var _points: Array[Vector2] = []
var _ages: Array[int] = [] ## frames since each point was sampled; index 0 is the oldest
var _tick: int = 0
var _phase: float = 0.0


func _init() -> void:
	top_level = true
	z_index = 40


func _ready() -> void:
	global_position = Vector2.ZERO
	_phase = randf() * TAU


func _physics_process(_delta: float) -> void:
	step()


## One physics frame (tests call it directly).
func step() -> void:
	_tick += 1
	for i: int in _ages.size():
		_ages[i] += 1
	while not _ages.is_empty() and _ages[0] > life_frames:
		_ages.pop_front()
		_points.pop_front()
	if not released:
		if target == null or not is_instance_valid(target) or (follow_state != &"" and not _in_follow_state()):
			released = true
		else:
			_points.append(target.global_position + offset)
			_ages.append(0)
	if released and _points.is_empty():
		queue_free()
		return
	queue_redraw()


func point_count() -> int:
	return _points.size()


func _in_follow_state() -> bool:
	return StringName(target.get("state_name")) == follow_state


func _draw() -> void:
	var n: int = _points.size()
	if n < 2:
		return
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	for i: int in n:
		var u: float = clampf(float(_ages[i]) / float(maxi(life_frames, 1)), 0.0, 1.0)
		var prev: Vector2 = _points[maxi(i - 1, 0)]
		var next: Vector2 = _points[mini(i + 1, n - 1)]
		var dir: Vector2 = next - prev
		dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
		var nrm: Vector2 = dir.orthogonal()
		var p: Vector2 = _points[i]
		# The streak curls as it ages, so it reads as air, not as a rigid line.
		p.y += sin(_phase + float(i) * 0.9 - float(_tick) * wobble_speed) * wobble_amp * u
		var grow: float = clampf(float(_ages[i]) / 2.5 + 0.3, 0.0, 1.0) # thin where it leaves the body
		var half: float = width * 0.5 * pow(1.0 - u, 1.15) * grow
		left.append(p + nrm * half)
		right.append(p - nrm * half)
		var c: Color = head_color.lerp(tail_color, u)
		c.a *= pow(1.0 - u, 0.8)
		cols.append(c)
	# Two triangles per segment: a quad that folds over itself (tight curl) or collapses to a point
	# makes `draw_polygon` fail triangulation ("Invalid polygon data"), triangles never do.
	for i: int in n - 1:
		_tri(left[i], left[i + 1], right[i + 1], cols[i], cols[i + 1], cols[i + 1])
		_tri(left[i], right[i + 1], right[i], cols[i], cols[i + 1], cols[i])


func _tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	if absf((b - a).cross(c - a)) < 0.001:
		return # degenerate (zero area) — nothing to draw
	draw_polygon(PackedVector2Array([a, b, c]), PackedColorArray([ca, cb, cc]))
