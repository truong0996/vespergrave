extends GutTest
## Checks data/tuning/player_tuning.tres against the numbers in investigate/03-core-mechanics.md §1–§2.

const TUNING_PATH: String = "res://data/tuning/player_tuning.tres"

var tuning: PlayerTuning


func before_each() -> void:
	tuning = load(TUNING_PATH) as PlayerTuning


func test_resource_loads_as_player_tuning() -> void:
	assert_not_null(tuning, "player_tuning.tres must load as PlayerTuning")


func test_body_sizes() -> void:
	assert_eq(tuning.collision_size, Vector2(12, 26))
	assert_eq(tuning.hurtbox_size, Vector2(10, 22))


func test_ground_and_air_movement() -> void:
	assert_eq(tuning.run_speed, 159.0)
	assert_eq(tuning.ground_accel, 2800.0)
	assert_eq(tuning.ground_decel, 3500.0)
	assert_eq(tuning.air_accel, 2600.0)
	assert_eq(tuning.air_decel, 2600.0)


func test_jump_parameters() -> void:
	assert_eq(tuning.jump_height_max, 72.0)
	assert_eq(tuning.jump_time_to_apex, 0.33)
	assert_eq(tuning.gravity_fall_multiplier, 1.9)
	assert_eq(tuning.max_fall_speed, 480.0)
	assert_eq(tuning.jump_cut_multiplier, 0.4)
	assert_eq(tuning.apex_hang_threshold, 40.0)
	assert_eq(tuning.apex_hang_gravity_multiplier, 0.85)
	assert_eq(tuning.coyote_time, 0.10)
	assert_eq(tuning.jump_buffer_time, 0.12)


func test_derived_jump_values_match_doc() -> void:
	# 03 §2 (D-038): gravity_up ~ 1322.3, jump_velocity ~ -436.4, gravity_fall ~ 2512.4
	assert_almost_eq(tuning.gravity_up(), 1322.3, 1.0)
	assert_almost_eq(tuning.jump_velocity(), -436.4, 0.5)
	assert_almost_eq(tuning.gravity_fall(), 2512.4, 1.5)


func test_ability_movement_values() -> void:
	assert_eq(tuning.flicker_duration, 0.18)
	assert_eq(tuning.flicker_speed, 360.0)
	assert_eq(tuning.flicker_cooldown, 0.35)
	assert_eq(tuning.smoke_flicker_iframe_time, 0.18)
	assert_eq(tuning.smoke_flicker_cooldown, 1.2)
	assert_eq(tuning.wall_slide_speed, 70.0)
	assert_eq(tuning.wall_jump_velocity, Vector2(175, -405))
	assert_eq(tuning.wall_jump_input_lock, 0.07)
	assert_eq(tuning.double_jump_velocity, -375.0)
	assert_eq(tuning.glide_fall_speed, 60.0)
	assert_eq(tuning.glide_horizontal_speed, 120.0)
	assert_eq(tuning.swim_speed, 100.0)
	assert_eq(tuning.chain_radius, 112.0)
	assert_eq(tuning.chain_pull_speed, 420.0)
	assert_eq(tuning.comet_charge_time, 0.6)
	assert_eq(tuning.comet_speed, 480.0)
