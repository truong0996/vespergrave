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
