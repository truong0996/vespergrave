class_name FxCandleFlame
extends Node2D
## Taper's wick flame drawn at full 1080p resolution (D-071): soft halo + three teardrop layers (F2 -> F3 -> F4),
## flickering and leaning against the motion. Origin = wick tip. Warm = Taper's own light (11 §2).
## Numbers: data/tuning/fx_tuning.tres (`candle_flame_*`).

const SEGMENTS: int = 10

## -1..1, set by the owner each tick (velocity.x / run speed); the tip trails the other way.
var lean: float = 0.0
## 0..1, Flame / full gauge: a low Flame burns small (11 §8).
var fill: float = 1.0
var tuning: FxTuning = null

var _time: float = 0.0
var _lean_smooth: float = 0.0
var _seed: float = 0.0
var _size_smooth: float = 1.0
var _burst_left: float = 0.0
var _tremble_left: float = 0.0


func _ready() -> void:
	if tuning == null:
		tuning = FxTuning.load_default()
	_seed = randf() * 100.0


## Perfect parry: the flame flares up and fades back.
func burst() -> void:
	_burst_left = tuning.candle_flame_burst_time if tuning != null else FxTuning.load_default().candle_flame_burst_time


## Taper was hit: the flame shrinks and shakes for a moment.
func tremble() -> void:
	_tremble_left = tuning.candle_flame_tremble_time if tuning != null else FxTuning.load_default().candle_flame_tremble_time


## Size factor for a gauge fill 0..1 (pure, for tests).
static func scale_for_fill(t: FxTuning, fill_value: float) -> float:
	return lerpf(t.candle_flame_min_scale, t.candle_flame_max_scale, clampf(fill_value, 0.0, 1.0))


## Extra size multiplier of an ongoing burst (1 when none), peaking at the start and easing out.
static func burst_factor(t: FxTuning, time_left: float) -> float:
	if time_left <= 0.0 or t.candle_flame_burst_time <= 0.0:
		return 1.0
	var k: float = clampf(time_left / t.candle_flame_burst_time, 0.0, 1.0)
	return lerpf(1.0, t.candle_flame_burst_scale, k * k)


func _process(delta: float) -> void:
	_time += delta
	_burst_left = maxf(_burst_left - delta, 0.0)
	_tremble_left = maxf(_tremble_left - delta, 0.0)
	_size_smooth = lerpf(_size_smooth, scale_for_fill(tuning, fill), minf(1.0, delta * 6.0))
	_lean_smooth = lerpf(_lean_smooth, clampf(lean, -1.0, 1.0), minf(1.0, delta * 10.0))
	queue_redraw()


func _draw() -> void:
	var t: float = _time + _seed
	var flick: float = 1.0 + tuning.candle_flame_flicker * (0.6 * sin(t * 13.0) + 0.4 * sin(t * 31.0 + 1.3))
	var shrink: float = 1.0 - 0.35 * clampf(_tremble_left / maxf(tuning.candle_flame_tremble_time, 0.001), 0.0, 1.0)
	var size: float = _size_smooth * burst_factor(tuning, _burst_left) * shrink
	var h: float = tuning.candle_flame_height * flick * size
	var w: float = tuning.candle_flame_width * lerpf(1.0, size, 0.7)
	var sway: float = 0.35 * sin(t * 7.0) + 0.2 * sin(t * 17.0 + 0.7)
	var shake: float = 0.0
	if _tremble_left > 0.0:
		shake = tuning.candle_flame_tremble_amount * (_tremble_left / maxf(tuning.candle_flame_tremble_time, 0.001)) * sin(_time * 90.0)
	var tip_dx: float = -_lean_smooth * tuning.candle_flame_lean + sway + shake
	var glow: float = tuning.candle_flame_glow_radius * (0.92 + 0.08 * flick) * lerpf(1.0, size, 0.8)
	draw_circle(Vector2(tip_dx * 0.3, -h * 0.35), glow, FxColors.with_alpha(FxColors.F2, 0.10))
	draw_circle(Vector2(tip_dx * 0.3, -h * 0.35), glow * 0.55, FxColors.with_alpha(FxColors.F3, 0.12))
	draw_colored_polygon(teardrop(h, w, tip_dx), FxColors.with_alpha(FxColors.F2, 0.95))
	draw_colored_polygon(teardrop(h * 0.72, w * 0.68, tip_dx * 0.75), FxColors.F3)
	draw_colored_polygon(teardrop(h * 0.4, w * 0.4, tip_dx * 0.45), FxColors.F4)


## Teardrop standing on (0, 0): bottom half-circle of radius `w` centred at (0, -w), tip at (tip_dx, -h).
static func teardrop(h: float, w: float, tip_dx: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var body: float = maxf(h - w, 0.1) # tip -> equator (y = -w)
	for i: int in range(SEGMENTS + 1): # right flank, tip -> equator
		var k: float = float(i) / float(SEGMENTS)
		pts.append(Vector2(w * pow(sin(k * PI * 0.5), 0.9) + tip_dx * pow(1.0 - k, 2.0), -h + k * body))
	for i: int in range(1, SEGMENTS): # bottom half-circle, right -> left
		var a: float = PI * float(i) / float(SEGMENTS)
		pts.append(Vector2(w * cos(a), -w + w * sin(a)))
	for i: int in range(SEGMENTS, 0, -1): # left flank, equator -> just below the tip (no duplicate point)
		var k: float = float(i) / float(SEGMENTS)
		pts.append(Vector2(-w * pow(sin(k * PI * 0.5), 0.9) + tip_dx * pow(1.0 - k, 2.0), -h + k * body))
	return pts
