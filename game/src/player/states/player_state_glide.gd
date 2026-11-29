class_name PlayerStateGlide
extends PlayerState
## Ash Wings glide (A4): press jump in the air (no double jump left or owned), hold it to
## fall at most `glide_fall_speed` and steer at `glide_horizontal_speed`. Releasing jump ends it.


func physics_update(delta: float) -> StringName:
	if player.is_on_floor():
		return &"run" if player.input().move_x != 0.0 else &"idle"
	if not player.input().jump_held:
		return &"fall"
	if player.wants_dash():
		return &"flicker"
	if player.wall_slide_ready():
		return &"wall_slide"
	player.move_horizontal(delta, false, player.tuning.glide_horizontal_speed)
	player.velocity.y = minf(player.velocity.y + player.gravity_for(player.velocity.y) * delta, player.tuning.glide_fall_speed)
	player.move_and_slide()
	return &""
