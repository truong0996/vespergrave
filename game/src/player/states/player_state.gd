class_name PlayerState
extends RefCounted
## Base class of locomotion states (08 §3.2). One file per state, < 150 lines.

var player: Player


func _init(owner_player: Player) -> void:
	player = owner_player


func enter(_previous: StringName) -> void:
	pass


func exit() -> void:
	pass


## Return the name of the next state to switch to, or &"" to stay.
## Contract: when returning a transition, do NOT move the body this frame —
## the next state's physics_update runs immediately in the same frame and does the movement.
func physics_update(_delta: float) -> StringName:
	return &""
