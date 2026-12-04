class_name SoulGauge
extends Control
## Soul bar (D-096): three segments = three Wax. Fills as Taper hits enemies; when full it pulses and the HUD
## shows the Heal key. Drawn in code (cool pale-cyan = "spirit", distinct from the warm Flame vessel).

const BAR_SIZE: Vector2 = Vector2(36.0, 6.0)
const COLOR_FILL: Color = Color("#8fd3e8")
const COLOR_FULL: Color = Color("#dff6ff")
const COLOR_BACK: Color = Color("#10131c")
const COLOR_EDGE: Color = Color("#4a5a70")

var soul: int = 0
var max_soul: int = 99
var _pulse: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = BAR_SIZE + Vector2(2.0, 2.0)


func set_soul(current: int, max_value: int) -> void:
	soul = clampi(current, 0, maxi(max_value, 1))
	max_soul = maxi(max_value, 1)
	queue_redraw()


func is_full() -> bool:
	return soul >= max_soul


func fill_ratio() -> float:
	return float(soul) / float(max_soul)


func _process(delta: float) -> void:
	if is_full():
		_pulse += delta * 6.0
		queue_redraw()


func _draw() -> void:
	var origin: Vector2 = Vector2(1.0, 1.0)
	draw_rect(Rect2(origin - Vector2.ONE, BAR_SIZE + Vector2(2.0, 2.0)), COLOR_EDGE)
	draw_rect(Rect2(origin, BAR_SIZE), COLOR_BACK)
	var color: Color = COLOR_FILL
	if is_full():
		color = COLOR_FILL.lerp(COLOR_FULL, 0.5 + 0.5 * sin(_pulse))
	draw_rect(Rect2(origin, Vector2(BAR_SIZE.x * fill_ratio(), BAR_SIZE.y)), color)
	for i: int in [1, 2]:
		var x: float = origin.x + BAR_SIZE.x * float(i) / 3.0
		draw_line(Vector2(x, origin.y), Vector2(x, origin.y + BAR_SIZE.y), COLOR_BACK, 1.0)
