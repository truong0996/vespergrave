extends GutTest
## M6-5: Sfx autoload — manifest, pooling, retrigger guard, distance falloff, hooks.


func before_each() -> void:
	Sfx.enabled = true
	Sfx._last_ms.clear()
	Sfx._listener = null
	Sfx.play_count = 0
	Sfx.last_played = &""


func test_manifest_loads_every_sound_with_a_stream() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Sfx.MANIFEST_PATH))
	assert_gt(manifest.size(), 30)
	for key: String in manifest:
		assert_true(Sfx.has_sound(StringName(key)), "loaded %s" % key)


func test_play_known_sound_uses_manifest_bus_and_unknown_is_ignored() -> void:
	assert_true(Sfx.play(&"parry"))
	assert_eq(Sfx.last_played, &"parry")
	var used: AudioStreamPlayer = null
	for p: AudioStreamPlayer in Sfx._pool:
		if p.playing:
			used = p
	assert_not_null(used)
	assert_eq(used.bus, &"SFX")
	assert_false(Sfx.play(&"does_not_exist"))


func test_retrigger_guard_blocks_machine_gun_repeats() -> void:
	assert_true(Sfx.play(&"hit_flesh"))
	assert_false(Sfx.play(&"hit_flesh"), "same id within the guard window is skipped")
	assert_true(Sfx.play(&"hurt"), "other ids are unaffected")


func test_disabled_plays_nothing() -> void:
	Sfx.enabled = false
	assert_false(Sfx.play(&"jump"))
	assert_eq(Sfx.play_count, 0)


func test_distance_falloff_is_monotonic_and_silent_far_away() -> void:
	var listener: Node2D = Node2D.new()
	add_child_autofree(listener)
	listener.global_position = Vector2.ZERO
	Sfx._listener = listener
	assert_eq(Sfx.distance_db(Vector2(Sfx.FULL_VOLUME_DIST - 1.0, 0.0)), 0.0)
	var mid: float = Sfx.distance_db(Vector2(300.0, 0.0))
	var far: float = Sfx.distance_db(Vector2(450.0, 0.0))
	assert_lt(mid, 0.0)
	assert_lt(far, mid)
	assert_eq(Sfx.distance_db(Vector2(Sfx.SILENT_DIST + 10.0, 0.0)), -80.0)
	assert_false(Sfx.play_at(&"enemy_death", Vector2(2000.0, 0.0)), "out of earshot is skipped")
	assert_true(Sfx.play_at(&"enemy_death", Vector2(100.0, 0.0)))


func test_event_bus_hooks_trigger_sounds() -> void:
	EventBus.parry_triggered.emit(true, Vector2.ZERO)
	assert_eq(Sfx.last_played, &"parry")
	await get_tree().create_timer(0.06).timeout
	EventBus.parry_triggered.emit(false, Vector2.ZERO)
	assert_eq(Sfx.last_played, &"clash")
	await get_tree().create_timer(0.06).timeout
	EventBus.player_died.emit()
	assert_eq(Sfx.last_played, &"death")


func test_buttons_get_select_sound_on_press() -> void:
	var button: Button = Button.new()
	add_child_autofree(button)
	button.pressed.emit()
	assert_eq(Sfx.last_played, &"ui_select")


func test_sfx_does_not_consume_global_randomness() -> void:
	seed(1234)
	var expected: int = randi()
	seed(1234)
	Sfx.play(&"jump")
	assert_eq(randi(), expected, "pitch jitter uses its own RNG")


func test_audio_buses_exist_for_the_settings_sliders() -> void:
	for bus_name: String in ["Master", "Music", "SFX", "Ambient"]:
		assert_gte(AudioServer.get_bus_index(bus_name), 0, "bus %s" % bus_name)


func test_no_footsteps_while_idle() -> void:
	var player: Player = Player.new()
	add_child_autofree(player)
	Sfx._listener = player
	player.state_name = &"idle"
	Sfx._step_timer = 0.0
	Sfx._physics_process(Sfx.STEP_INTERVAL * 2.0)
	assert_eq(Sfx.play_count, 0, "no steps while idle")


func test_ambient_rain_fades_in_loops_and_fades_out() -> void:
	assert_true(Sfx.has_sound(&"rain_loop"))
	var stream: AudioStreamWAV = Sfx._streams[&"rain_loop"] as AudioStreamWAV
	assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "rain loops")
	Sfx.set_ambient(&"rain_loop", 1.0)
	assert_eq(Sfx.ambient_level(&"rain_loop"), 1.0)
	var player: AudioStreamPlayer = (Sfx._ambients[&"rain_loop"] as Dictionary)["player"]
	assert_eq(player.bus, &"Ambient")
	var start_db: float = player.volume_db
	Sfx._process(0.25)
	assert_gt(player.volume_db, start_db, "fades in")
	Sfx.set_ambient(&"rain_loop", 0.0)
	for i: int in 20:
		Sfx._process(0.25)
	assert_false(Sfx._ambients.has(&"rain_loop"), "removed once silent")


func test_room_transition_plays_the_door_sound() -> void:
	var world: Node2D = Node2D.new()
	add_child_autofree(world)
	var player: Player = (load("res://src/player/player.tscn") as PackedScene).instantiate() as Player
	var camera: CameraRig = CameraRig.new()
	world.add_child(player)
	world.add_child(camera)
	RoomManager.setup(world, player, camera)
	assert_true(RoomManager.start("r0_01"))
	Sfx.last_played = &""
	Sfx._last_ms.clear()
	RoomManager.enter("r0_02", "L")
	assert_eq(Sfx.last_played, &"door")
	await get_tree().create_timer(1.0).timeout
	RoomManager.teardown()


func test_gate_unlock_is_audible_but_opening_on_room_load_is_silent() -> void:
	GameState.reset_new_game(1)
	var gate: Gate = Gate.new()
	gate.required_flag = "sfx_test_gate"
	add_child_autofree(gate)
	Sfx.last_played = &""
	Sfx._last_ms.clear()
	GameState.set_flag("sfx_test_gate", true)
	assert_eq(Sfx.last_played, &"door", "live unlock plays the door sound")
	assert_true(gate.is_open)
	# a gate whose flag is already set opens in _ready without a sound
	Sfx.last_played = &""
	Sfx._last_ms.clear()
	var late: Gate = Gate.new()
	late.required_flag = "sfx_test_gate"
	add_child_autofree(late)
	assert_true(late.is_open)
	assert_eq(Sfx.last_played, &"", "already-open gate stays silent on load")
	GameState.reset_new_game(1)


func test_coffin_lift_thunks_at_the_end_of_travel() -> void:
	var lift: CoffinLift = CoffinLift.new()
	lift.travel_height = 32.0
	lift.speed = 500.0
	lift.position = Vector2(100.0, 300.0)
	add_child_autofree(lift)
	lift._pause_timer = 0.0
	Sfx.last_played = &""
	Sfx._last_ms.clear()
	lift._physics_process(1.0)
	assert_eq(Sfx.last_played, &"lever")
