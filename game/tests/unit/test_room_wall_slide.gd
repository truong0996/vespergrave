extends GutTest
## Hot Wax (A3) against the REAL room walls with the region art applied (not the synthetic boxes of
## test_player_abilities): falling beside a wall face while holding towards it must enter `wall_slide`.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const ROOMS: Array[String] = ["r0_01", "r0_05", "r1_02", "r1_04", "r1_10", "r1_19"]
const PER_ROOM: int = 2


func before_each() -> void:
	GameState.clear_abilities()
	InputManager.stop_script()


func after_each() -> void:
	InputManager.stop_script()
	GameState.clear_abilities()


## Left faces of solid wall columns: 8 solid rows, 3 open columns to their left, open air above-left.
func _wall_faces(tm: TileMapLayer) -> Array[Vector2i]:
	var solid: Dictionary[Vector2i, bool] = {}
	for c: Vector2i in tm.get_used_cells():
		if tm.get_cell_source_id(c) == 0 and tm.get_cell_atlas_coords(c).x == 0:
			solid[c] = true
	var out: Array[Vector2i] = []
	for c: Vector2i in solid:
		if c.x < 4 or out.size() >= PER_ROOM:
			continue
		var good: bool = true
		for dy: int in range(-6, 8):
			for dx: int in range(1, 4):
				if tm.get_cell_source_id(c + Vector2i(-dx, dy)) != -1:
					good = false
			if dy >= 0 and not solid.has(c + Vector2i(0, dy)):
				good = false
		if good:
			out.append(c)
	return out


func test_wall_slide_works_on_real_room_walls() -> void:
	GameState.grant_ability(Ability.WALL_CLING)
	var probes: int = 0
	for room_id: String in ROOMS:
		var room: Room = (load("res://rooms/%s/%s.tscn" % [room_id.substr(0, 2), room_id]) as PackedScene).instantiate() as Room
		add_child_autofree(room)
		RegionArt.apply_to_room(room)
		await get_tree().physics_frame
		var tm: TileMapLayer = room.get_node("Generated/Tiles") as TileMapLayer
		for c: Vector2i in _wall_faces(tm):
			var face: Vector2 = tm.to_global(tm.map_to_local(c)) + Vector2(-8.0, 0.0)
			var p: Player = PLAYER_SCENE.instantiate() as Player
			room.add_child(p)
			p.global_position = Vector2(face.x - 7.0, face.y - 60.0)
			var script: InputScript = InputScript.new()
			script.load_from_text('[{"frames": 200, "input": {"move_x": 1}}]')
			InputManager.start_script(script)
			var slid: bool = false
			var max_vy: float = 0.0
			for _i: int in 70:
				await get_tree().physics_frame
				if p.state_name == &"wall_slide":
					slid = true
					max_vy = maxf(max_vy, p.velocity.y)
			assert_true(slid, "%s wall at %s: slides" % [room_id, c])
			assert_lte(max_vy, p.tuning.wall_slide_speed + 0.5, "%s: fall speed capped while sliding" % room_id)
			InputManager.stop_script()
			p.queue_free()
			probes += 1
	assert_gt(probes, 6, "found real walls to test (%d)" % probes)


func test_without_hot_wax_the_player_does_not_slide() -> void:
	# The slice only hands out Dash and Ignite as pickups: wall_cling comes from F4 / --grant until its pickup exists.
	assert_false(GameState.has_ability(Ability.WALL_CLING))
	var p: Player = PLAYER_SCENE.instantiate() as Player
	add_child_autofree(p)
	assert_false(p.wall_slide_ready(), "no ability -> never ready")
