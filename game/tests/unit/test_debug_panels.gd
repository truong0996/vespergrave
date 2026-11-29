extends GutTest
## Debug F1 overlay, F3 teleport menu and F9 tuning panel (08 §7): the logic behind them, not the pixels.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	GameState.clear_abilities()
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	get_tree().paused = false
	RoomManager.teardown()


func test_room_manager_lists_rooms_and_doors() -> void:
	var ids: PackedStringArray = RoomManager.list_room_ids()
	for id: String in ["t_flat", "t_steps", "t_gaps", "t_wall", "t_hazards"]:
		assert_true(ids.has(id), "lists %s" % id)
	assert_false(ids.has("ascii"))
	var doors: PackedStringArray = RoomManager.list_door_ids("t_steps")
	assert_true(doors.has("L") and doors.has("R"), "t_steps has L and R: %s" % str(doors))
	assert_eq(RoomManager.list_door_ids("nope").size(), 0)


func test_teleport_entries_cover_every_room_and_door() -> void:
	var entries: Array[Dictionary] = TeleportMenu.build_entries()
	var spawns: int = 0
	for entry: Dictionary in entries:
		if entry["door"] == "":
			spawns += 1
	assert_eq(spawns, RoomManager.list_room_ids().size(), "one spawn entry per room")
	assert_gt(entries.size(), spawns, "door entries exist")


func test_teleport_menu_activate_enters_room_and_door_then_unpauses() -> void:
	var menu: TeleportMenu = TeleportMenu.new()
	add_child_autofree(menu)
	menu.open()
	assert_true(menu.visible)
	assert_true(get_tree().paused, "game paused while the menu is open")
	var index: int = -1
	for i: int in menu.entries.size():
		if menu.entries[i]["room"] == "t_steps" and menu.entries[i]["door"] == "R":
			index = i
	assert_gt(index, -1, "t_steps door R is listed")
	watch_signals(menu)
	menu.activate(index)
	assert_signal_emitted_with_parameters(menu, "teleported", ["t_steps", "R"])
	assert_eq(RoomManager.current_room.room_id, "t_steps")
	assert_eq(_player.global_position, RoomManager.current_room.get_door("R").spawn_position)
	assert_false(menu.visible)
	assert_false(get_tree().paused, "unpaused on close")


func test_teleport_menu_ignores_bad_index() -> void:
	var menu: TeleportMenu = TeleportMenu.new()
	add_child_autofree(menu)
	menu.open()
	menu.activate(9999)
	assert_null(RoomManager.current_room)
	menu.close()


func test_menu_does_not_unpause_a_game_it_did_not_pause() -> void:
	get_tree().paused = true
	var menu: TeleportMenu = TeleportMenu.new()
	add_child_autofree(menu)
	menu.open()
	menu.close()
	assert_true(get_tree().paused)


func test_overlay_describes_the_player() -> void:
	assert_eq(DebugOverlay.describe(null), "no player")
	RoomManager.start("t_flat")
	var text: String = DebugOverlay.describe(_player)
	assert_string_contains(text, "state fall")
	assert_string_contains(text, "room t_flat")


func test_overlay_toggles_and_draws_without_errors() -> void:
	var first: bool = DebugTools.toggle_overlay()
	assert_true(first, "opened")
	RoomManager.start("t_hazards")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_not_null(_player.find_children("*", "Node2D", false, false).filter(
		func(n: Node) -> bool: return n is DebugOverlay.ShapeDrawer), "outline drawer attached to the player")
	assert_false(DebugTools.toggle_overlay(), "closed")


func test_tuning_editable_properties_and_copy() -> void:
	var tuning: PlayerTuning = load(PlayerTuning.PATH) as PlayerTuning
	var names: Array[String] = []
	for prop: Dictionary in TuningPanel.editable_properties(tuning):
		names.append(str(prop["name"]))
	assert_true(names.has("run_speed"), "run_speed is editable")
	assert_false(names.has("resource_path"), "built-in resource props are skipped")
	var copy: PlayerTuning = PlayerTuning.new()
	copy.run_speed = 1.0
	TuningPanel.copy_values(tuning, copy)
	assert_eq(copy.run_speed, tuning.run_speed)


func test_tuning_panel_edit_is_live_and_save_round_trips() -> void:
	var tuning: PlayerTuning = PlayerTuning.new()
	tuning.run_speed = 123.0
	var path: String = "user://test_tuning_panel.tres"
	assert_eq(TuningPanel.save_resource(tuning, path), OK)
	var loaded: PlayerTuning = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerTuning
	assert_eq(loaded.run_speed, 123.0)
	assert_eq(TuningPanel.save_resource(PlayerTuning.new()), ERR_FILE_BAD_PATH, "no path -> refused")
	DirAccess.remove_absolute(path)


func test_tuning_panel_builds_rows_and_changes_the_resource() -> void:
	var tuning: PlayerTuning = PlayerTuning.new()
	var panel: TuningPanel = TuningPanel.new()
	add_child_autofree(panel)
	panel.set_resources({"player": tuning})
	var spins: Array[Node] = panel.find_children("*", "SpinBox", true, false)
	assert_gt(spins.size(), 10, "one spin box per number")
	var before: Dictionary = _snapshot(tuning)
	(spins[0] as SpinBox).value += 5.0
	assert_ne(_snapshot(tuning), before, "editing a spin box changes the live resource")


func _snapshot(res: Resource) -> Dictionary:
	var out: Dictionary = {}
	for prop: Dictionary in TuningPanel.editable_properties(res):
		out[prop["name"]] = res.get(str(prop["name"]))
	return out
