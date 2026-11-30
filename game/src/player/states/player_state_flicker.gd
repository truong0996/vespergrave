class_name PlayerStateFlicker
extends PlayerState
## Flicker (dash, A1): fixed-length horizontal burst, gravity off. One per airborne period,
## cooldown counted from the start of the dash. Not invincible (Smoke Flicker adds that later).

var _direction: int = 1
var _frames_left: int = 0


func enter(previous: StringName) -> void:
	var tuning: PlayerTuning = player.tuning
	var move_x: float = player.input().move_x
	_direction = (1 if move_x > 0.0 else -1) if move_x != 0.0 else player.facing
	if previous == &"wall_slide":
		_direction = -player.wall_side # always away from the wall
	player.facing = _direction
	_frames_left = roundi(tuning.flicker_duration * Engine.physics_ticks_per_second)
	player.dash_cooldown_frames = roundi(tuning.flicker_cooldown * Engine.physics_ticks_per_second)
	if not player.is_on_floor():
		player.air_dash_used = true
	player.velocity = Vector2(_direction * tuning.flicker_speed, 0.0)
	Fx.dash(player, _direction)


func exit() -> void:
	# Keep run-speed momentum (0 if we hit a wall), never the 360 px/s burst.
	player.velocity.x = signf(player.velocity.x) * minf(absf(player.velocity.x), player.tuning.run_speed)
	player.velocity.y = 0.0


func physics_update(_delta: float) -> StringName:
	if _frames_left <= 0 or (player.is_on_wall() and signf(-player.get_wall_normal().x) == _direction):
		return &"run" if player.is_on_floor() else &"fall"
	_frames_left -= 1
	player.velocity = Vector2(_direction * player.tuning.flicker_speed, 0.0)
	player.move_and_slide()
	return &""
