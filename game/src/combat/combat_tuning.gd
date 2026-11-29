class_name CombatTuning
extends Resource
## All combat, parry, Flame, Remelt and Ember Shot numbers from 03 §3–§5 and 04 §2.
## Units: pixels at 640x360, seconds, 60 Hz physics.

const PATH: String = "res://data/tuning/combat_tuning.tres"

@export_group("Pricket Slash (03 §3.1, §3.3)")
@export var slash_startup_time: float = 0.033
@export var slash_active_time: float = 0.083
@export var slash_cooldown: float = 0.36
@export var slash_buffer_time: float = 0.15
@export var slash_horiz_size: Vector2 = Vector2(40.0, 26.0)
@export var slash_vert_size: Vector2 = Vector2(28.0, 40.0)
@export var slash_horiz_offset: float = 20.0
@export var slash_up_offset: float = -22.0
@export var slash_down_offset: float = 22.0
@export var slash_knockback: float = 120.0
@export var slash_knockback_duration: float = 0.10
@export var slash_recoil_speed: float = 60.0
@export var slash_recoil_duration: float = 0.08
@export var pogo_velocity: float = -380.0
@export var pricket_damages: PackedInt32Array = PackedInt32Array([4, 6, 8, 10, 12])

@export_group("Hitstop, Flash & Screenshake (03 §3.3, §3.4)")
@export var hit_enemy_hitstop: float = 0.04
@export var hit_enemy_flash_time: float = 0.06
@export var kill_enemy_hitstop: float = 0.08
@export var kill_screenshake_intensity: float = 2.0
@export var kill_screenshake_duration: float = 0.12

@export_group("Player Hurt & I-frames (03 §3.4)")
@export var player_hurt_hitstop: float = 0.08
@export var player_hurt_screenshake_intensity: float = 3.5
@export var player_hurt_screenshake_duration: float = 0.18
@export var player_hurt_knockback: Vector2 = Vector2(180.0, -200.0)
@export var player_hurt_lock_time: float = 0.15
@export var player_iframe_time: float = 1.0
@export var player_blink_interval_frames: int = 3
@export var player_death_duration: float = 1.2

@export_group("Parry & Clash (03 §3.2)")
@export var parry_window_frames: int = 6
@export var parry_flame_gain: int = 22
@export var parry_hitstop: float = 0.12
@export var parry_screenshake_intensity: float = 3.0
@export var parry_screenshake_duration: float = 0.15
@export var parry_stun_small: float = 1.0
@export var parry_boss_stagger: int = 25
@export var parry_projectile_damage_mult: int = 2
@export var clash_knockback_speed: float = 60.0
@export var clash_knockback_duration: float = 0.10
@export var clash_hitstop: float = 0.05

@export_group("Flame & Remelt (03 §5)")
@export var flame_max: int = 99
@export var flame_hit_gain: int = 11
@export var remelt_cost: int = 33
@export var remelt_hold_time: float = 0.85
@export var remelt_tap_threshold: float = 0.15
@export var remelt_heal_amount: int = 1

@export_group("Ember Shot (04 §2)")
@export var ember_shot_cost: int = 33
@export var ember_shot_damage_lv1: int = 15
@export var ember_shot_damage_lv2: int = 25
@export var ember_shot_pierce_lv1: int = 1
@export var ember_shot_speed: float = 320.0
@export var ember_shot_lifetime: float = 1.2
@export var ember_shot_size: Vector2 = Vector2(14.0, 10.0)


func pricket_damage(level: int) -> int:
	if pricket_damages.is_empty():
		return 4
	var idx: int = clampi(level, 0, pricket_damages.size() - 1)
	return pricket_damages[idx]
