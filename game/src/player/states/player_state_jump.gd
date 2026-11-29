class_name PlayerStateJump
extends PlayerState
## Rising after a jump (ground, double or wall jump — see Player.jump_kind).
## Releasing the button early cuts the jump (once).

var _cut_applied: bool = false
## The press that started this jump is still "pressed" on the entry frame; it must not trigger a double jump.
var _first_frame: bool = true


func enter(_previous: StringName) -> void:
	var tuning: PlayerTuning = player.tuning
	match player.jump_kind:
		Player.JumpKind.AIR:
			player.velocity.y = tuning.double_jump_velocity
			player.air_jump_used = true
		Player.JumpKind.WALL:
			player.velocity = Vector2(-player.wall_side * tuning.wall_jump_velocity.x, tuning.wall_jump_velocity.y)
			player.facing = -player.wall_side
			player.input_lock_frames = roundi(tuning.wall_jump_input_lock * Engine.physics_ticks_per_second)
		_:
			player.velocity.y = tuning.jump_velocity()
	player.jump_kind = Player.JumpKind.GROUND
	player.consume_jump()
	_cut_applied = false
	_first_frame = true


func physics_update(delta: float) -> StringName:
	var first_frame: bool = _first_frame
	_first_frame = false
	if player.velocity.y >= 0.0:
		return &"fall" # apex reached, or a ceiling zeroed our velocity
	if player.wants_dash():
		return &"flicker"
	if not first_frame and player.wants_air_jump():
		player.jump_kind = Player.JumpKind.AIR
		return &"jump"
	if not _cut_applied and not player.input().jump_held:
		player.velocity.y *= player.tuning.jump_cut_multiplier
		_cut_applied = true
	player.move_horizontal(delta, false)
	player.integrate(delta)
	return &""
