class_name PlayerStateRemelt
extends PlayerState
## Channels Remelt (03 §5.2, D-097): hold Heal (S) standing still for 2 s -> spend 33 Soul (a third of the gauge), heal +1 Wax.
## Cancelling early by releasing/moving costs nothing; getting hurt cancels AND loses 33 Soul.

var elapsed_frames: int = 0
var _target_frames: int = 51
var _mote_timer: int = 0


func enter(_previous: StringName) -> void:
	var ct: CombatTuning = player.combat_tuning
	var speed_scale: float = SigilData.combined_mult(&"remelt_time_mult") # Quick Melt 35% faster (04 §3)
	_target_frames = maxi(roundi(ct.remelt_hold_time * speed_scale * Engine.physics_ticks_per_second), 1)
	elapsed_frames = 1
	player.velocity.x = 0.0
	_mote_timer = 0
	_set_glow(true)


func exit() -> void:
	_set_glow(false)


func physics_update(delta: float) -> StringName:
	if not player.is_on_floor():
		return &"fall"
	if player.wants_dash():
		return &"flicker"
	if player.jump_buffered():
		return &"jump"
	var snap: InputSnapshot = player.input()
	if not snap.heal_held or not GameState.can_afford_heal() or GameState.wax >= GameState.wax_max:
		return &"idle"
	if absf(snap.move_x) > 0.5:
		return &"run"
	player.velocity.x = 0.0
	player.integrate(delta)
	elapsed_frames += 1
	_mote_timer += 1
	if _mote_timer >= FxTuning.load_default().remelt_mote_interval_frames:
		_mote_timer = 0
		Fx.remelt_motes(player.get_tree(), player.global_position + Vector2(0.0, -4.0), false)
	if elapsed_frames >= _target_frames:
		if GameState.lose_soul(player.combat_tuning.soul_heal_cost) >= player.combat_tuning.soul_heal_cost:
			GameState.heal_wax(player.combat_tuning.soul_heal_amount)
			Fx.remelt_motes(player.get_tree(), player.global_position + Vector2(0.0, -4.0), true)
		return &"idle"
	return &""


func _set_glow(active: bool) -> void:
	var body: ColorRect = player.get_node_or_null("Visual/Body") as ColorRect
	if body != null:
		body.color = Color("#fff4c2") if active else Color(0.91, 0.875, 0.78, 1.0)
