class_name PlayerStateRun
extends PlayerState
## Moving on the floor (accelerating, running, or braking after input stops).


func physics_update(delta: float) -> StringName:
	if not player.is_on_floor():
		return &"fall"
	if player.wants_dash():
		return &"flicker"
	if player.try_drop_through():
		return &"fall"
	if player.jump_buffered():
		return &"jump"
	if player.input().move_x == 0.0 and player.velocity.x == 0.0:
		return &"idle"
	player.move_horizontal(delta, true)
	player.integrate(delta)
	return &""
