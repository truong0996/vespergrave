class_name FxImpact
extends Node2D
## Impact flash at a hit point: hot core, expanding ring, rays biased along the blow, and one long slash mark.
## World space, short-lived (`frames`), frees itself.

var pos: Vector2 = Vector2.ZERO
var dir: Vector2 = Vector2.RIGHT ## direction of the blow
var frames: int = 8
var ring_radius: float = 24.0
var ray_count: int = 8
var core_color: Color = FxColors.F4
var ring_color: Color = FxColors.F3
var ray_color: Color = FxColors.W3
## Length of the long slash mark through the impact (0 = none).
var mark_length: float = 34.0

var _t: int = 0
var _ray_angles: PackedFloat32Array = PackedFloat32Array()
var _ray_lengths: PackedFloat32Array = PackedFloat32Array()
var _mark_angle: float = 0.0


func _init() -> void:
	top_level = true
	z_index = 45


func _ready() -> void:
	global_position = Vector2.ZERO
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var base: float = dir.angle()
	for i: int in ray_count:
		# Two thirds fan out around the blow direction, the rest anywhere.
		var a: float = base + rng.randf_range(-1.1, 1.1) if i % 3 != 2 else rng.randf_range(0.0, TAU)
		_ray_angles.append(a)
		_ray_lengths.append(rng.randf_range(0.55, 1.0) * ring_radius * 1.1)
	_mark_angle = base + PI * 0.5 + rng.randf_range(-0.55, 0.55)


func _physics_process(_delta: float) -> void:
	step()


## One physics frame (tests call it directly).
func step() -> void:
	_t += 1
	if _t > frames:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var u: float = clampf(float(_t) / float(maxi(frames, 1)), 0.0, 1.0)
	var inv: float = 1.0 - u
	var ease_out: float = 1.0 - inv * inv * inv
	# Core flash: big for the first few frames only.
	if u < 0.55:
		var k: float = 1.0 - u / 0.55
		draw_circle(pos, 3.0 + ring_radius * 0.28 * k, FxColors.with_alpha(core_color, k))
	# Ring.
	var rr: float = lerpf(3.0, ring_radius, ease_out)
	draw_arc(pos, rr, 0.0, TAU, 32, FxColors.with_alpha(ring_color, inv), lerpf(3.2, 0.6, u), true)
	if u < 0.7:
		draw_arc(pos, rr * 0.62, 0.0, TAU, 28, FxColors.with_alpha(core_color, (0.7 - u) * 1.2), 1.0, true)
	# Rays shoot outwards and shrink.
	for i: int in _ray_angles.size():
		var d: Vector2 = Vector2.from_angle(_ray_angles[i])
		var r0: float = rr * 0.55
		var r1: float = r0 + _ray_lengths[i] * ease_out * (0.35 + 0.65 * inv)
		draw_line(pos + d * r0, pos + d * r1, FxColors.with_alpha(ray_color, inv), maxf(1.6 * inv, 0.7), true)
	# Long slash mark through the impact point (tapered diamond).
	if mark_length > 0.0 and u < 0.75:
		var m: float = 1.0 - u / 0.75
		var md: Vector2 = Vector2.from_angle(_mark_angle)
		var mn: Vector2 = md.orthogonal()
		var half_len: float = mark_length * 0.5 * (0.4 + 0.6 * ease_out)
		var half_w: float = 2.4 * m
		draw_colored_polygon(
			PackedVector2Array([pos - md * half_len, pos + mn * half_w, pos + md * half_len, pos - mn * half_w]),
			FxColors.with_alpha(core_color, m))
