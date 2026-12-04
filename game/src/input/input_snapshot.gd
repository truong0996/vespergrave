class_name InputSnapshot
extends RefCounted
## One physics frame of gameplay input (08 §3.2). The player reads only this, never `Input` directly,
## so tests and --input-script runs can drive it deterministically.

## -1 = left, +1 = right.
var move_x: float = 0.0
## -1 = up, +1 = down (Godot Y axis points down).
var move_y: float = 0.0
var jump_pressed: bool = false
var jump_held: bool = false
var attack_pressed: bool = false
var dash_pressed: bool = false
var cast_pressed: bool = false
var cast_held: bool = false
var heal_pressed: bool = false
var heal_held: bool = false
var grapple_pressed: bool = false
var interact_pressed: bool = false


func is_neutral() -> bool:
	return (
		move_x == 0.0 and move_y == 0.0
		and not jump_pressed and not jump_held
		and not attack_pressed and not dash_pressed
		and not cast_pressed and not cast_held
		and not heal_pressed and not heal_held
		and not grapple_pressed and not interact_pressed
	)


## Builds a snapshot from "what is held now" and "what was held last frame".
## `held` keys (all optional): move_x, move_y (numbers) and jump, attack, dash, cast, heal, grapple, interact (bool).
## A `*_pressed` flag is true only on the first frame a button is held.
static func from_held(held: Dictionary, prev_held: Dictionary) -> InputSnapshot:
	var s: InputSnapshot = InputSnapshot.new()
	s.move_x = clampf(float(held.get("move_x", 0.0)), -1.0, 1.0)
	s.move_y = clampf(float(held.get("move_y", 0.0)), -1.0, 1.0)
	s.jump_held = bool(held.get("jump", false))
	s.jump_pressed = s.jump_held and not bool(prev_held.get("jump", false))
	s.attack_pressed = bool(held.get("attack", false)) and not bool(prev_held.get("attack", false))
	s.dash_pressed = bool(held.get("dash", false)) and not bool(prev_held.get("dash", false))
	s.cast_held = bool(held.get("cast", false))
	s.cast_pressed = s.cast_held and not bool(prev_held.get("cast", false))
	s.heal_held = bool(held.get("heal", false))
	s.heal_pressed = s.heal_held and not bool(prev_held.get("heal", false))
	s.grapple_pressed = bool(held.get("grapple", false)) and not bool(prev_held.get("grapple", false))
	s.interact_pressed = bool(held.get("interact", false)) and not bool(prev_held.get("interact", false))
	return s
