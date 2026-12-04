class_name FxSlashArc
extends Node2D
## Slash smear: a crescent whose head sweeps from `a_start` to `a_end` (world angles, radians) around `center`,
## trailing a tapered tail, with lagging parallel arcs inside it and embers shed from the tip.
## Layers: soft glow -> coloured body (fades towards the inner edge) -> thin hot core on the outer edge.
## Also used (with stone colours and a short span) for the air-displacement arcs of a dash.

## Twice the minimum triangle area (px^2) worth drawing.
const MIN_TRI_AREA2: float = 0.02

var center: Vector2 = Vector2.ZERO
var a_start: float = -1.0
var a_end: float = 1.0
var radius: float = 34.0
var thickness: float = 15.0
var sweep_frames: int = 4
var fade_frames: int = 8
var afterimages: int = 2
var embers_per_frame: int = 3
var glow_color: Color = FxColors.F2
var body_color: Color = FxColors.F3
var core_color: Color = FxColors.F4
## Squashes the circle into an ellipse so the smear matches the (flat) hitbox: (1, 0.5) for a horizontal swing.
var squash: Vector2 = Vector2.ONE
## Radius added per frame: wind arcs expand outwards as they fade.
var radius_growth: float = 0.0

var _t: int = 0
var _sparks: FxSparks = null
var _ember_spec: FxSparks.Spec = null


func _init() -> void:
	top_level = true
	z_index = 42


func _ready() -> void:
	global_position = Vector2.ZERO
	_sparks = FxSparks.new()
	_sparks.persistent = true
	add_child(_sparks)
	if embers_per_frame > 0:
		_ember_spec = FxSparks.Spec.new()
		_ember_spec.spread = 0.9
		_ember_spec.speed_min = 40.0
		_ember_spec.speed_max = 150.0
		_ember_spec.life_min = 8
		_ember_spec.life_max = 18
		_ember_spec.color_a = core_color
		_ember_spec.color_b = glow_color
		_ember_spec.size = 1.3
		_ember_spec.gravity = 140.0
		_ember_spec.drag = 0.06


func _physics_process(_delta: float) -> void:
	step()


## One physics frame (tests call it directly).
func step() -> void:
	_t += 1
	if _ember_spec != null and _t <= sweep_frames + 1:
		var head: float = angle_at(float(_t))
		var tip: Vector2 = center + Vector2.from_angle(head) * squash * radius
		var tangent: float = head + (PI * 0.5 if a_end >= a_start else -PI * 0.5)
		_sparks.emit(_ember_spec, tip, tangent, embers_per_frame)
	if _t > sweep_frames + fade_frames + 1 and _sparks.count() == 0:
		queue_free()
		return
	queue_redraw()


func lifetime_frames() -> int:
	return sweep_frames + fade_frames + 1


## Head angle `tf` frames after the swing started (eased out: fast start, soft landing).
func angle_at(tf: float) -> float:
	var p: float = clampf(tf / float(maxi(sweep_frames, 1)), 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - p, 2.2)
	return lerpf(a_start, a_end, e)


func _draw() -> void:
	var t: float = float(_t)
	var fade: float = 1.0 - clampf((t - float(sweep_frames)) / float(maxi(fade_frames, 1)), 0.0, 1.0)
	fade = fade * fade
	var r: float = radius + radius_growth * t
	var lag: float = float(sweep_frames) * 0.9
	var tail_t: float = t - lag
	# Lagging inner arcs first, so the main crescent sits on top.
	for k: int in range(afterimages, 0, -1):
		var d: float = float(k) * 1.6
		_crescent(angle_at(tail_t - d), angle_at(t - d), r - 3.2 * float(k), thickness * 0.55,
			FxColors.with_alpha(body_color, 0.5 * fade / float(k)), FxColors.with_alpha(glow_color, 0.0))
	_crescent(angle_at(tail_t), angle_at(t), r, thickness * 1.7,
		FxColors.with_alpha(glow_color, 0.42 * fade), FxColors.with_alpha(glow_color, 0.0))
	_crescent(angle_at(tail_t), angle_at(t), r, thickness,
		FxColors.with_alpha(body_color, 0.95 * fade), FxColors.with_alpha(glow_color, 0.05 * fade))
	_crescent(angle_at(tail_t), angle_at(t), r, thickness * 0.3,
		FxColors.with_alpha(core_color, fade), FxColors.with_alpha(core_color, 0.35 * fade))


## Crescent between two angles: outer edge at `r`, inner edge at `r - thickness * profile`. Colours per edge.
func _crescent(tail: float, head: float, r: float, thick: float, outer: Color, inner: Color) -> void:
	if absf(head - tail) < 0.03 or outer.a <= 0.01:
		return
	const STEPS: int = 20
	var outer_pts: PackedVector2Array = PackedVector2Array()
	var inner_pts: PackedVector2Array = PackedVector2Array()
	var o_cols: PackedColorArray = PackedColorArray()
	var i_cols: PackedColorArray = PackedColorArray()
	for j: int in STEPS + 1:
		var u: float = float(j) / float(STEPS) # 0 tail .. 1 head
		var a: float = lerpf(tail, head, u)
		# Thin at the tail, fullest just behind the head, pinched to a tip at the head.
		var profile: float = pow(u, 0.8) * (1.0 - pow(u, 9.0) * 0.9)
		var dir: Vector2 = Vector2.from_angle(a) * squash
		outer_pts.append(center + dir * r)
		inner_pts.append(center + dir * (r - thick * profile))
		var oc: Color = outer
		oc.a *= 0.25 + 0.75 * u
		o_cols.append(oc)
		i_cols.append(inner)
	for j: int in STEPS:
		# Two triangles per segment: the tail tip (inner == outer), flat ellipses and zero thickness make
		# zero-area quads, which `draw_polygon` cannot triangulate.
		_tri(outer_pts[j], outer_pts[j + 1], inner_pts[j + 1], o_cols[j], o_cols[j + 1], i_cols[j + 1])
		_tri(outer_pts[j], inner_pts[j + 1], inner_pts[j], o_cols[j], i_cols[j + 1], i_cols[j])


## Gouraud triangle; skipped when degenerate (near-zero area or non-finite) instead of erroring in the renderer.
func _tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	var cross: float = (b - a).cross(c - a)
	if not is_finite(cross) or absf(cross) < MIN_TRI_AREA2:
		return
	# `draw_primitive` rasterises the triangle directly; `draw_polygon` would triangulate it first and can
	# still fail on very thin slivers ("Invalid polygon data, triangulation failed").
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([ca, cb, cc]), PackedVector2Array())
