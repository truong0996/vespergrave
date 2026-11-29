class_name PlayerStateIdle
extends PlayerState
## Standing on the floor without horizontal input.


func physics_update(delta: float) -> StringName:
	if not player.is_on_floor():
		return &"fall"
	if player.wants_dash():
		return &"flicker"
	if player.try_drop_through():
		return &"fall"
	if player.jump_buffered():
		return &"jump"
	if player.input().move_x != 0.0:
		return &"run"
	player.move_horizontal(delta, true)
	player.integrate(delta)
	return &""
