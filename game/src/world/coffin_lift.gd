class_name CoffinLift
extends AnimatableBody2D
## Vertically oscillating one-way coffin platform in R1 (`coffin_lift`, 05 §1).
## Carries Taper cleanly via AnimatableBody2D physics sync and pauses briefly at endpoints.

@export var travel_height: float = 112.0
@export var speed: float = 56.0
@export var pause_duration: float = 0.65
@export var platform_size: Vector2 = Vector2(44.0, 12.0)

var _bottom_pos: Vector2 = Vector2.ZERO
var _top_pos: Vector2 = Vector2.ZERO
var _moving_up: bool = true
var _pause_timer: float = 0.3


func _ready() -> void:
	sync_to_physics = true
	collision_layer = CombatLayers.LAYER_WORLD
	collision_mask = 0
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = platform_size
	shape_node.shape = rect
	shape_node.one_way_collision = true
	add_child(shape_node)

	var hx: float = platform_size.x * 0.5
	var hy: float = platform_size.y * 0.5
	var hd: Sprite2D = PropArt.make_sprite("coffin_lift") # HD coffin lid (D-092), centre-anchored
	if hd != null:
		hd.position.y += -hy + PropArt.size_units("coffin_lift").y * 0.5 # lid top flush with the platform top
		add_child(hd)
	else:
		var body_poly: Polygon2D = Polygon2D.new()
		body_poly.color = Color("#4d3c28")
		body_poly.polygon = PackedVector2Array([
			Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx - 4.0, hy), Vector2(-hx + 4.0, hy),
		])
		add_child(body_poly)

		var trim: Polygon2D = Polygon2D.new()
		trim.color = Color("#7a6850")
		trim.polygon = PackedVector2Array([
			Vector2(-hx + 2.0, -hy), Vector2(hx - 2.0, -hy), Vector2(hx - 2.0, -hy + 3.0), Vector2(-hx + 2.0, -hy + 3.0),
		])
		add_child(trim)

	_bottom_pos = position
	var room: Room = get_parent() as Room
	var min_y: float = 40.0
	if room != null:
		min_y = room.bounds.position.y + 44.0
	_top_pos = Vector2(position.x, maxf(position.y - travel_height, min_y))


func _physics_process(delta: float) -> void:
	if _pause_timer > 0.0:
		_pause_timer -= delta
		return
	var target: Vector2 = _top_pos if _moving_up else _bottom_pos
	var next_y: float = move_toward(position.y, target.y, speed * delta)
	position.y = next_y
	if is_equal_approx(next_y, target.y):
		_moving_up = not _moving_up
		_pause_timer = pause_duration
		Sfx.play_at(&"lever", global_position) # thunk at each end of travel
