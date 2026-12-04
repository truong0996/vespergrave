extends GutTest
## M6-5: Music autoload — manifest, region themes, boss theme switching, crossfade (07 §5.1, D-079).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	Music.enabled = true
	Music.silence()
	Hitstop.clear()
	GameState.reset_new_game(1)
	DebugTools.god_mode = false
	InputManager.stop_script()
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	InputManager.stop_script()
	RoomManager.teardown()
	Music.silence()
	Music.enabled = DisplayServer.get_name() != "headless"
	Hitstop.clear()
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func test_manifest_has_the_four_tracks_with_streams() -> void:
	for id: StringName in [&"title", &"hub", &"r1", &"boss"]:
		assert_true(Music.has_track(id), "track %s loaded" % id)


func test_region_rooms_pick_their_theme_and_test_rooms_stay_silent() -> void:
	assert_true(RoomManager.start("r0_01"))
	await _frames(4)
	assert_eq(Music.current, &"hub")
	assert_true(RoomManager.start("r1_01", "L"))
	await _frames(4)
	assert_eq(Music.current, &"r1")
	assert_true(RoomManager.start("t_flat"))
	await _frames(4)
	assert_eq(Music.current, &"", "test region has no music")


func test_boss_room_switches_to_boss_theme_and_back_when_defeated() -> void:
	assert_true(RoomManager.start("r1_07", "L"))
	await _frames(4)
	assert_eq(Music.current, &"boss")
	var boss: BossBase = get_tree().get_first_node_in_group(&"bosses") as BossBase
	assert_not_null(boss)
	boss.boss_defeated.emit("boss_snuffer_1")
	assert_eq(Music.current, &"r1", "region theme returns after the boss dies")


func test_play_is_idempotent_and_crossfade_swaps_players() -> void:
	Music.play(&"hub", 0.5)
	var first: AudioStreamPlayer = Music._players[Music._active]
	assert_true(first.playing)
	Music.play(&"hub", 0.5)
	assert_eq(Music._players[Music._active], first, "same track again is a no-op")
	Music.play(&"boss", 0.5)
	assert_ne(Music._players[Music._active], first)
	assert_eq(Music._targets[1 - Music._active], 0.0, "old player fades out")
	for _i: int in 40:
		Music._process(0.05)
	assert_false(first.playing, "faded-out player stops")


func test_track_streams_loop_and_become_audible_while_playing() -> void:
	Music.play(&"hub", 0.2)
	for _i: int in 30:
		await get_tree().process_frame
	var p: AudioStreamPlayer = Music._players[Music._active]
	assert_true(p.playing)
	assert_eq(p.bus, &"Music")
	assert_true(p.stream is AudioStreamOggVorbis)
	assert_true((p.stream as AudioStreamOggVorbis).loop, "music loops")
	assert_gt(p.stream.get_length(), 30.0, "full-length loop, not a stub")
	assert_gt(p.volume_db, -20.0, "faded in from silence")
	assert_gt(p.get_playback_position(), 0.0, "playback advances")


func test_unknown_track_is_ignored() -> void:
	Music.play(&"hub")
	Music.play(&"nope")
	assert_eq(Music.current, &"hub")


func test_disabled_tracks_state_but_plays_nothing() -> void:
	Music.enabled = false
	Music.play(&"hub")
	assert_eq(Music.current, &"hub")
	for p: AudioStreamPlayer in Music._players:
		assert_false(p.playing)


func test_telegraph_and_parry_cues_duck_the_music_then_it_recovers() -> void:
	Sfx.enabled = true
	Sfx._last_ms.clear()
	Music.play(&"hub", 0.01)
	for _i: int in 5:
		Music._process(0.05)
	var normal_db: float = Music._players[Music._active].volume_db
	assert_true(Sfx.play(&"telegraph"))
	assert_lt(Music._duck_db, -1.0, "telegraph ducks the music")
	Music._process(0.01)
	assert_lt(Music._players[Music._active].volume_db, normal_db - 1.0, "ducked volume applied")
	for _i: int in 40:
		Music._process(0.05) # hold (0.35 s) then recover
	assert_eq(Music._duck_db, 0.0, "recovers fully")
	assert_almost_eq(Music._players[Music._active].volume_db, normal_db, 0.5)
	Sfx._last_ms.clear()
	assert_true(Sfx.play(&"jump"))
	assert_eq(Music._duck_db, 0.0, "ordinary sounds do not duck")
