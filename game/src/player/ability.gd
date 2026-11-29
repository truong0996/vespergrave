class_name Ability
extends RefCounted
## Ability ids (04 §ability table, 08 §3.5 `GameState.abilities`). Only movement abilities exist so far;
## add the rest (ignite, dash_phase, swim, chain, comet...) when they are implemented.

const DASH: String = "dash" ## A1 Flicker
const IGNITE: String = "ignite" ## A2 Ignite (burn Gloam Veils)
const WALL_CLING: String = "wall_cling" ## A3 Hot Wax (wall slide + wall jump)
const DOUBLE_JUMP: String = "double_jump" ## A4 Ash Wings, part 1
const GLIDE: String = "glide" ## A4 Ash Wings, part 2

## Everything F4 / `--grant=all` hands out.
const ALL: PackedStringArray = [DASH, IGNITE, WALL_CLING, DOUBLE_JUMP, GLIDE]
