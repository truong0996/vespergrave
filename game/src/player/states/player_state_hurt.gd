class_name PlayerStateHurt
extends PlayerState
## Brief knockback + control lock when Taper takes non-fatal damage (03 §3.4).

var _frames_left: int = 0


func enter(_previous: StringName) -> void:
	var ct: CombatTuning = player.combat_tuning
	_frames_left = maxi(roundi(ct.player_hurt_lock_time * Engine.physics_ticks_per_second), 1)
	var dir: float = player.hurt_knockback_dir
	if dir == 0.0:
		dir = -float(player.facing)
	player.velocity = Vector2(dir * ct.player_hurt_knockback.x, ct.player_hurt_knockback.y)


func physics_update(delta: float) -> StringName:
	player.integrate(delta)
	_frames_left -= 1
	if _frames_left <= 0:
		return &"idle" if player.is_on_floor() else &"fall"
	return &""
