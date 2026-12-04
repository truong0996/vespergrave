class_name FxWaxPuddle
extends Node2D
## Enemy death (11 §8: "melts into wax + Gloam smoke, no gore"): a flat wax puddle spreads on the floor, then
## cools and fades. World space, frees itself after `frames`. Origin of `pos` = floor point under the enemy.

var pos: Vector2 = Vector2.ZERO
var half_width: float = 12.0
var frames: int = 50
var wax_color: Color = FxColors.W2
var sheen_color: Color = FxColors.W3

var _t: int = 0


func _init() -> void:
	top_level = true
	z_index = 1 # lies on the floor: above the tiles (z 0), below the hit/parry FX (z 45)


func _ready() -> void:
	global_position = Vector2.ZERO


func _physics_process(_delta: float) -> void:
	step()


## One physics frame (tests call it directly).
func step() -> void:
	_t += 1
	if _t > frames:
		queue_free()
		return
	queue_redraw()


## Spread 0..1 (fast at first, then settles) and opacity 1..0 (holds, then fades) at frame `t`.
static func spread_at(t: int, total: int) -> float:
	var u: float = clampf(float(t) / float(maxi(total, 1)) / 0.45, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)


static func opacity_at(t: int, total: int) -> float:
	var u: float = clampf(float(t) / float(maxi(total, 1)), 0.0, 1.0)
	return 1.0 if u < 0.5 else 1.0 - (u - 0.5) / 0.5


func _draw() -> void:
	var s: float = spread_at(_t, frames)
	var a: float = opacity_at(_t, frames)
	if s <= 0.0 or a <= 0.0:
		return
	var w: float = half_width * (0.25 + 0.75 * s)
	var h: float = maxf(w * 0.16, 0.8)
	draw_colored_polygon(_ellipse(pos + Vector2(0.0, -h * 0.4), w, h), FxColors.with_alpha(wax_color, 0.85 * a))
	# Wet sheen: a smaller lighter lens toward the back of the puddle.
	draw_colored_polygon(_ellipse(pos + Vector2(-w * 0.15, -h * 0.75), w * 0.5, h * 0.45), FxColors.with_alpha(sheen_color, 0.7 * a))


static func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	const N: int = 20
	for i: int in N:
		var ang: float = TAU * float(i) / float(N)
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts
