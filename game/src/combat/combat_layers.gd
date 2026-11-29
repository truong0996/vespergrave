class_name CombatLayers
extends RefCounted
## Physics layer bitmasks matching project.godot [layer_names] (08 §3.3).

const LAYER_WORLD: int = 1 << 0
const LAYER_PLAYER_BODY: int = 1 << 1
const LAYER_ENEMY_BODY: int = 1 << 2
const LAYER_PLAYER_HITBOX: int = 1 << 3
const LAYER_PLAYER_HURTBOX: int = 1 << 4
const LAYER_ENEMY_HITBOX: int = 1 << 5
const LAYER_ENEMY_HURTBOX: int = 1 << 6
const LAYER_HAZARD: int = 1 << 7
const LAYER_INTERACTABLE: int = 1 << 8
const LAYER_POGO_SURFACE: int = 1 << 9
const LAYER_LIGHT_SENSOR: int = 1 << 10
