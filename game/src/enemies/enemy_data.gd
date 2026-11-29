class_name EnemyData
extends Resource
## Stats for one enemy archetype (06 §2, 08 §5). Stored in data/enemies/*.tres.

@export var enemy_id: String = ""
@export var max_hp: int = 8
@export var contact_damage: int = 1
@export var attack_damage: int = 1
@export var obol_reward: int = 2
@export var move_speed: float = 40.0
@export var detect_range: float = 120.0
@export var telegraph_time: float = 0.5
@export var swoop_speed: float = 260.0
@export var stun_duration: float = 1.0
@export var body_size: Vector2 = Vector2(14.0, 14.0)
@export var knockback_resist: float = 0.0
@export var has_gravity: bool = true
@export var gravity: float = 1100.0
@export var max_fall_speed: float = 360.0
@export var light_knockback_speed: float = 120.0
@export var light_knockback_time: float = 0.10
## Extra distance past the half body width used when probing for ledges ahead.
@export var ledge_probe_margin: float = 4.0
## Per-archetype AI tuning (state durations, attack geometry, weights, phase thresholds...).
## Keys are read by the matching enemy/boss script via `ai_value()` / `ai_vec()`; the .tres is
## the single source of truth (no code-side defaults).
@export var ai: Dictionary[StringName, float] = {}


## Returns `ai[key]`; logs an error and returns 0.0 if the .tres is missing the key.
func ai_value(key: StringName) -> float:
	if not ai.has(key):
		push_error("EnemyData '%s' is missing ai key '%s'" % [enemy_id, key])
		return 0.0
	return ai[key]


## Reads a Vector2 stored as two ai keys `<key>_x` and `<key>_y`.
func ai_vec(key: StringName) -> Vector2:
	return Vector2(ai_value(StringName(str(key) + "_x")), ai_value(StringName(str(key) + "_y")))


## Seconds-valued ai key converted to physics frames (rounded, unclamped).
func ai_frames(key: StringName) -> int:
	return roundi(ai_value(key) * Engine.physics_ticks_per_second)
