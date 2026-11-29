class_name PlayerStateFall
extends PlayerState
## In the air and not rising. A jump is still allowed during the coyote window.


func physics_update(delta: float) -> StringName:
	if player.is_on_floor():
		return &"run" if player.input().move_x != 0.0 else &"idle" # ground states handle a buffered jump
	if player.jump_buffered() and player.coyote_available():
		return &"jump"
	player.move_horizontal(delta, false)
	player.integrate(delta)
	return &""
