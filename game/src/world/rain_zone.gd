class_name RainZone
extends Node2D
## Persistent R1 rainfall & shelter check (03 §5, 05 §1):
## Drains `drain_rate` Flame/s when Taper stands outside shelter (no roof tile above).
## Draws lightweight falling rain streaks inside `area_bounds`.

@export var drain_rate: float = 2.0
## Normal drain for this room; bosses that intensify the rain restore this afterwards.
var base_drain_rate: float = 2.0
@export var area_bounds: Rect2 = Rect2(0.0, 0.0, 640.0, 352.0)

const SHELTERED_RAIN_LEVEL: float = 0.3

var player_sheltered: bool = false
var _drain_accum: float = 0.0
var _drops: Array[Vector2] = []
var _drop_speeds: Array[float] = []


func _exit_tree() -> void:
	Sfx.set_ambient(&"rain_loop", 0.0)


func _ready() -> void:
	base_drain_rate = drain_rate
	z_index = 5
	_init_drops()


func _init_drops() -> void:
	_drops.clear()
	_drop_speeds.clear()
	var view: Rect2 = _visible_rain_rect()
	var count: int = 64
	for i: int in count:
		var x: float = view.position.x + fmod(float(i) * 37.3 + 11.0, maxf(view.size.x, 16.0))
		var y: float = view.position.y + fmod(float(i) * 59.7 + 7.0, maxf(view.size.y, 16.0))
		_drops.append(Vector2(x, y))
		_drop_speeds.append(240.0 + float(i % 4) * 35.0)


func _physics_process(delta: float) -> void:
	var p: Player = get_tree().get_first_node_in_group(&"player") as Player
	if p == null:
		return
	if not area_bounds.has_point(to_local(p.global_position)):
		Sfx.set_ambient(&"rain_loop", 0.0)
		return
	player_sheltered = is_point_sheltered(get_world_2d(), p.global_position, _room_top_global())
	# Rain is loud in the open and muffled under a roof (07 §5.2).
	Sfx.set_ambient(&"rain_loop", SHELTERED_RAIN_LEVEL if player_sheltered else 1.0)
	if player_sheltered or drain_rate <= 0.0:
		_drain_accum = 0.0
		return
	_drain_accum += drain_rate * delta
	if _drain_accum >= 1.0:
		var whole: int = int(_drain_accum)
		_drain_accum -= float(whole)
		GameState.lose_flame(whole)


func _process(delta: float) -> void:
	var view: Rect2 = _visible_rain_rect()
	var top_y: float = view.position.y
	var bot_y: float = view.end.y
	var left_x: float = view.position.x
	var right_x: float = view.end.x
	var span_x: float = maxf(right_x - left_x, 16.0)
	var span_y: float = maxf(bot_y - top_y, 16.0)
	for i: int in _drops.size():
		var pos: Vector2 = _drops[i]
		pos.x -= 28.0 * delta
		pos.y += _drop_speeds[i] * delta
		if not view.has_point(pos):
			pos.x = left_x + fposmod(pos.x - left_x, span_x)
			pos.y = top_y + fposmod(pos.y - top_y, span_y)
		_drops[i] = pos
	queue_redraw()


func _visible_rain_rect() -> Rect2:
	var cam: Camera2D = get_tree().get_first_node_in_group(&"camera_rig") as Camera2D
	if cam != null:
		var center_local: Vector2 = to_local(cam.get_screen_center_position())
		var cam_rect: Rect2 = Rect2(center_local - Vector2(340.0, 200.0), Vector2(680.0, 400.0))
		var clipped: Rect2 = cam_rect.intersection(area_bounds)
		if clipped.size.x >= 16.0 and clipped.size.y >= 16.0:
			return clipped
	return area_bounds


func _draw() -> void:
	var color: Color = Color("#8c96a3", 0.45) if drain_rate <= 2.5 else Color("#b0b7bd", 0.70)
	for pos: Vector2 in _drops:
		draw_line(pos, pos + Vector2(-3.0, 10.0), color, 1.0)


func _room_top_global() -> float:
	var room: Room = get_parent() as Room
	if room != null:
		return room.to_global(room.bounds.position).y
	return to_global(area_bounds.position).y


## Shared roof detection: downward ray starting 20 px below the outer room ceiling
## detects both solid overhangs (#) and one-way shelter roofs (m/=) on LAYER_WORLD at any room height.
static func is_point_sheltered(world_2d: World2D, world_pos: Vector2, room_top_y: float) -> bool:
	var ray_top: Vector2 = Vector2(world_pos.x, room_top_y + 20.0)
	var ray_bottom: Vector2 = Vector2(world_pos.x, world_pos.y - 8.0)
	if ray_bottom.y <= ray_top.y:
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(ray_top, ray_bottom, CombatLayers.LAYER_WORLD)
	var hit: Dictionary = world_2d.direct_space_state.intersect_ray(query)
	return not hit.is_empty()
