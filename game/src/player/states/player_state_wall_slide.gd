class_name PlayerStateWallSlide
extends PlayerState
## Hot Wax (A3): holding towards a wall while falling slows the fall to `wall_slide_speed`.
## Jump kicks off the wall (see Player.JumpKind.WALL). Touching a wall refills the air dash.


var _dust_timer: int = 0


func enter(_previous: StringName) -> void:
	_dust_timer = 0
	player.wall_side = int(signf(-player.get_wall_normal().x))
	player.facing = player.wall_side
	player.air_dash_used = false


func physics_update(delta: float) -> StringName:
	if player.is_on_floor():
		return &"run" if player.input().move_x != 0.0 else &"idle"
	if player.jump_buffered():
		player.jump_kind = Player.JumpKind.WALL
		return &"jump"
	if player.wants_dash():
		return &"flicker"
	var holding: bool = signf(player.input().move_x) == float(player.wall_side)
	if not player.is_on_wall() or not holding:
		return &"fall"
	# A small push into the wall keeps is_on_wall() true while sliding.
	player.velocity.x = player.wall_side * 10.0
	player.velocity.y = minf(player.velocity.y + player.gravity_for(player.velocity.y) * delta, player.tuning.wall_slide_speed)
	player.move_and_slide()
	_dust_timer += 1
	if _dust_timer >= FxTuning.load_default().wall_dust_interval_frames and player.velocity.y > 20.0:
		_dust_timer = 0
		Fx.wall_dust(player.get_tree(), player.global_position + Vector2(float(player.wall_side) * 5.0, -2.0), player.wall_side)
	return &""
