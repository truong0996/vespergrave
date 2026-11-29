class_name PlayerTuning
extends Resource
## All player movement numbers from investigate/03-core-mechanics.md §1–§2.
## Units: pixels at the 640x360 internal resolution (tile = 16 px), seconds, 60 Hz physics.
## Y axis points down, so upward velocities are negative.
## Source of truth at runtime: data/tuning/player_tuning.tres (never hardcode these in logic).

const PATH: String = "res://data/tuning/player_tuning.tres"

@export_group("Body (03 §1)")
@export var collision_size: Vector2 = Vector2(12.0, 26.0)
@export var hurtbox_size: Vector2 = Vector2(10.0, 22.0)

@export_group("Ground & air movement (03 §2)")
@export var run_speed: float = 159.0
@export var ground_accel: float = 2800.0
@export var ground_decel: float = 3500.0
@export var air_accel: float = 2600.0
@export var air_decel: float = 2600.0

@export_group("Jump (03 §2)")
## Height reached while holding the button the whole time.
@export var jump_height_max: float = 72.0
@export var jump_time_to_apex: float = 0.33
@export var gravity_fall_multiplier: float = 1.9
@export var max_fall_speed: float = 480.0
## Releasing jump while rising multiplies vy by this.
@export var jump_cut_multiplier: float = 0.4
## While |vy| < apex_hang_threshold the gravity is multiplied by apex_hang_gravity_multiplier.
@export var apex_hang_threshold: float = 40.0
@export var apex_hang_gravity_multiplier: float = 0.85
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.12

@export_group("Flicker / dash (03 §2)")
@export var flicker_duration: float = 0.18
@export var flicker_speed: float = 360.0
@export var flicker_cooldown: float = 0.35

@export_group("Smoke Flicker (03 §2)")
@export var smoke_flicker_iframe_time: float = 0.18
@export var smoke_flicker_cooldown: float = 1.2

@export_group("Hot Wax / wall (03 §2)")
@export var wall_slide_speed: float = 70.0
@export var wall_jump_velocity: Vector2 = Vector2(175.0, -405.0)
@export var wall_jump_input_lock: float = 0.07

@export_group("Ash Wings (03 §2)")
@export var double_jump_velocity: float = -375.0
@export var glide_fall_speed: float = 60.0
@export var glide_horizontal_speed: float = 120.0

@export_group("Glass Lantern (03 §2)")
@export var swim_speed: float = 100.0

@export_group("Censer Chain (03 §2)")
@export var chain_radius: float = 112.0
@export var chain_pull_speed: float = 420.0

@export_group("Comet (03 §2)")
@export var comet_charge_time: float = 0.6
@export var comet_speed: float = 480.0


## Gravity while rising, derived so that the apex is reached at jump_height_max after jump_time_to_apex.
func gravity_up() -> float:
	return 2.0 * jump_height_max / (jump_time_to_apex * jump_time_to_apex)


## Initial jump velocity (negative = upward).
func jump_velocity() -> float:
	return -2.0 * jump_height_max / jump_time_to_apex


func gravity_fall() -> float:
	return gravity_up() * gravity_fall_multiplier
