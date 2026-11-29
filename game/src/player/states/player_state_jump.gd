class_name PlayerStateJump
extends PlayerState
## Rising after a jump. Releasing the button early cuts the jump (once).

var _cut_applied: bool = false


func enter(_previous: StringName) -> void:
	player.velocity.y = player.tuning.jump_velocity()
	player.consume_jump()
	_cut_applied = false


func physics_update(delta: float) -> StringName:
	if player.velocity.y >= 0.0:
		return &"fall" # apex reached, or a ceiling zeroed our velocity
	if not _cut_applied and not player.input().jump_held:
		player.velocity.y *= player.tuning.jump_cut_multiplier
		_cut_applied = true
	player.move_horizontal(delta, false)
	player.integrate(delta)
	return &""
