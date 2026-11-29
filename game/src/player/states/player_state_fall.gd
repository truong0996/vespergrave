class_name PlayerStateFall
extends PlayerState
## In the air and not rising. A jump is still allowed during the coyote window;
## abilities add Flicker, wall slide, double jump and glide.


func physics_update(delta: float) -> StringName:
	var just_dropped: bool = (player.drop_through_frame == Engine.get_physics_frames())
	if not just_dropped and player.is_on_floor():
		return &"run" if player.input().move_x != 0.0 else &"idle" # ground states handle a buffered jump
	if not just_dropped and player.jump_buffered() and player.coyote_available():
		return &"jump"
	if player.wants_dash():
		return &"flicker"
	if not just_dropped and player.wall_slide_ready():
		return &"wall_slide"
	if not just_dropped and player.wants_air_jump():
		player.jump_kind = Player.JumpKind.AIR
		return &"jump"
	if not just_dropped and player.wants_glide():
		return &"glide"
	player.move_horizontal(delta, false)
	player.integrate(delta)
	return &""
