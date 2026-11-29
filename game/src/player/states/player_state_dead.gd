class_name PlayerStateDead
extends PlayerState
## Taper's flame goes out (~1.2 s) before respawning (03 §6).

var _frames_left: int = 0


func enter(_previous: StringName) -> void:
	var ct: CombatTuning = player.combat_tuning
	_frames_left = maxi(roundi(ct.player_death_duration * Engine.physics_ticks_per_second), 1)
	player.velocity = Vector2.ZERO
	player.combat.set_hurtbox_invulnerable(true)
	var flame: Node2D = player.get_node_or_null("Visual/Flame") as Node2D
	if flame != null:
		flame.visible = false
	EventBus.player_died.emit()


func exit() -> void:
	var flame: Node2D = player.get_node_or_null("Visual/Flame") as Node2D
	if flame != null:
		flame.visible = true


func physics_update(_delta: float) -> StringName:
	_frames_left -= 1
	if _frames_left == 0:
		player.death_sequence_finished.emit()
	return &""
