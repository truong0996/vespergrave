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

@export_group("Flame (03 §5)")
@export var flame_hit_gain: int = 11

@export_group("Soul & Remelt heal (03 §5.2, D-096)")
## Soul fills by hitting enemies; each heal (hold the Heal key, standing still) spends one third of the gauge
## (`soul_heal_cost`) for `soul_heal_amount` Wax, so a full gauge = 3 heals.
@export var soul_max: int = 99
@export var soul_hit_gain: int = 9
@export var soul_parry_gain: int = 18
@export var soul_heal_amount: int = 1
@export var soul_heal_cost: int = 33
## Soul lost when Taper is hit while channelling (the channel is cancelled).
@export var soul_interrupt_loss: int = 33
@export var remelt_hold_time: float = 2.0

@export_group("Ember Shot (04 §2)")
@export var ember_shot_cost: int = 33
@export var ember_shot_damage_lv1: int = 15
@export var ember_shot_damage_lv2: int = 25
@export var ember_shot_pierce_lv1: int = 1
@export var ember_shot_speed: float = 320.0
@export var ember_shot_lifetime: float = 1.2
@export var ember_shot_size: Vector2 = Vector2(14.0, 10.0)

@export_group("Enemy Reactions (03 §3.2, §3.3)")
## Warm/purple telegraph flash shown this many frames before an enemy attack turns active (~0.10 s).
@export var enemy_telegraph_flash_frames: int = 6
@export var enemy_parry_knockback_speed: float = 90.0
@export var enemy_parry_knockback_duration: float = 0.10
## Enemy hurtbox = body_size + padding; contact hitbox = body_size - inset (never below min).
@export var enemy_hurtbox_padding: float = 2.0
@export var enemy_contact_hitbox_inset: float = 2.0
@export var enemy_contact_hitbox_min: float = 4.0

@export_group("Obol Drops (03 §3.3, §8)")
## Reward is split greedily: chunk value[i] is used while remaining >= threshold[i].
@export var obol_chunk_values: PackedInt32Array = PackedInt32Array([10, 5, 1])
@export var obol_chunk_thresholds: PackedInt32Array = PackedInt32Array([20, 10, 1])
@export var obol_spawn_offset: Vector2 = Vector2(0.0, -4.0)
@export var obol_spread_x: float = 32.0
@export var obol_pop_speed: float = 140.0
## Every other coin pops this much faster for a staggered fountain.
@export var obol_pop_stagger: float = 30.0
@export var obol_magnet_radius: float = 72.0
@export var obol_magnet_speed: float = 240.0
@export var obol_magnet_delay_frames: int = 18
@export var obol_pickup_grace_frames: int = 6
@export var obol_gravity: float = 900.0
@export var obol_max_fall_speed: float = 320.0
@export var obol_floor_friction: float = 400.0
@export var obol_body_size: Vector2 = Vector2(6.0, 6.0)
@export var obol_pickup_size: Vector2 = Vector2(14.0, 14.0)

@export_group("Projectiles (03 §3.2)")
@export var projectile_knockback: float = 80.0
@export var projectile_default_lifetime: float = 1.2
@export var projectile_default_size: Vector2 = Vector2(14.0, 10.0)
@export var projectile_deflect_min_speed: float = 180.0
@export var projectile_deflect_min_lifetime: float = 1.2
@export var projectile_deflect_knockback: float = 120.0


func pricket_damage(level: int) -> int:
	if pricket_damages.is_empty():
		return 4
	var idx: int = clampi(level, 0, pricket_damages.size() - 1)
	return pricket_damages[idx]
