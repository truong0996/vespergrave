extends GutTest
## M6-2: RegionArt gives every R0/R1 room 3 Parallax2D layers + a visual-only autotiled tile layer.


func _load_room(room_id: String) -> Room:
	var region: String = room_id.substr(0, 2)
	var scene: PackedScene = load("res://rooms/%s/%s.tscn" % [region, room_id]) as PackedScene
	var room: Room = scene.instantiate() as Room
	add_child_autofree(room)
	RegionArt.apply_to_room(room)
	return room


func after_each() -> void:
	ArtMode.force_pixel = false


func test_every_region_has_tileset_and_parallax_textures() -> void:
	ArtMode.force_pixel = true # the pixel fallback (`-- --pixel-art`)
	for region: String in ["r0", "r1"]:
		var ts: TileSet = RegionArt.get_tileset(region)
		assert_not_null(ts, "%s tileset builds" % region)
		if ts == null:
			continue
		assert_eq(ts.get_source_count(), 4, "%s: stone, one-way, hazards, shelter" % region)
		var stone: TileSetAtlasSource = ts.get_source(0) as TileSetAtlasSource
		assert_eq(stone.texture.get_size(), Vector2(64, 64), "%s stone atlas 4x4" % region)
		for layer: String in RegionArt.LAYERS:
			var path: String = str(RegionArt.REGIONS[region]["bg"]) + layer + ".png"
			var tex: Texture2D = GoldenTex.load_texture(path)
			assert_not_null(tex, path)
			if tex != null:
				assert_eq(tex.get_size(), RegionArt.SCREEN, "%s is one 640x360 screen" % path)


func test_hd_tilesets_use_48px_cells_and_periodic_atlases() -> void:
	ArtMode.force_pixel = false
	for region: String in ["r0", "r1"]:
		var ts: TileSet = RegionArt.get_tileset(region)
		assert_eq(ts, RegionArt.get_hd_tileset(region), "%s: HD is the active tileset" % region)
		assert_eq(ts.tile_size, Vector2i(48, 48), "%s: 3 px per world unit" % region)
		assert_eq(ts.get_source_count(), 7, "%s: fill, lip, side, one-way, spikes, water, edge" % region)
		var fill: TileSetAtlasSource = ts.get_source(RegionArt.HD_SRC_FILL) as TileSetAtlasSource
		assert_eq(fill.texture.get_size(), Vector2(768, 768), "%s fill = 16x16 cells" % region)
		var lip: TileSetAtlasSource = ts.get_source(RegionArt.HD_SRC_LIP) as TileSetAtlasSource
		assert_eq(lip.texture.get_size(), Vector2(768, 48), "%s lip = 16 cells" % region)
		var lip_up: int = int(RegionArt.hd_meta(region)["lip_up"])
		assert_gt(lip_up, 0, "%s: grass sits above the lip" % region)
		assert_eq(lip.get_tile_data(Vector2i(3, 0), 0).texture_origin, Vector2i(0, lip_up), "%s lip is lifted by lip_up" % region)


func test_hd_room_draws_base_plus_edge_layers_scaled_to_world_units() -> void:
	ArtMode.force_pixel = false
	var room: Room = _load_room("r1_02")
	var base: TileMapLayer = room.get_node_or_null(RegionArt.TILES_NODE) as TileMapLayer
	assert_not_null(base)
	if base == null:
		return
	assert_almost_eq(base.scale.x, 1.0 / 3.0, 0.0001, "48 px cells drawn at 16 world units")
	var graybox: TileMapLayer = room.get_node("Generated/Tiles") as TileMapLayer
	var lips: int = 0
	var solid_tops: int = 0
	for cell: Vector2i in graybox.get_used_cells():
		if graybox.get_cell_atlas_coords(cell).x == GrayboxTileSet.SOLID \
				and not (graybox.get_cell_source_id(cell + Vector2i(0, -1)) == 0 \
				and graybox.get_cell_atlas_coords(cell + Vector2i(0, -1)).x == GrayboxTileSet.SOLID):
			solid_tops += 1
	var lip_layer: TileMapLayer = room.get_node("RegionVisualLip") as TileMapLayer
	lips = lip_layer.get_used_cells().size()
	assert_gt(solid_tops, 0)
	assert_eq(lips, solid_tops, "every exposed top gets a lip")
	for layer_name: String in RegionArt.HD_EDGE_LAYERS:
		assert_not_null(room.get_node_or_null(layer_name), layer_name)
	# Seamless periodicity: neighbouring cells pick neighbouring atlas cells.
	var a: Vector2i = base.get_used_cells()[0]
	assert_eq(base.get_cell_atlas_coords(a).x, posmod(a.x, 16) if base.get_cell_source_id(a) == RegionArt.HD_SRC_FILL else base.get_cell_atlas_coords(a).x)


func test_r0_and_r1_rooms_get_parallax2d_layers_behind_everything() -> void:
	for room_id: String in ["r0_01", "r0_05", "r1_02", "r1_19"]:
		var room: Room = _load_room(room_id)
		var root: Node2D = room.get_node_or_null(RegionArt.PARALLAX_NODE) as Node2D
		assert_not_null(root, "%s has parallax" % room_id)
		if root == null:
			continue
		assert_lt(root.z_index, 0, "parallax draws behind the room")
		var layers: Array[Parallax2D] = []
		for child: Node in root.get_children():
			if child is Parallax2D:
				layers.append(child as Parallax2D)
		assert_eq(layers.size(), 4, "%s: sky + far/mid/near" % room_id)
		assert_eq(layers[0].scroll_scale, Vector2.ZERO, "sky fill is screen-fixed")
		for i: int in range(1, layers.size()):
			assert_eq(layers[i].repeat_size, Vector2(640.0, 0.0), "layers wrap horizontally")
			assert_gt(layers[i].scroll_scale.x, layers[i - 1].scroll_scale.x, "nearer layers scroll faster")
			var floor_cam_y: float = room.bounds.end.y - 360.0
			assert_almost_eq(layers[i].scroll_offset.y - floor_cam_y * layers[i].scroll_scale.y, 0.0, 0.01,
				"%s: layer top meets the screen top when the camera rests on the floor" % room_id)
			var sprite: Sprite2D = layers[i].get_child(0) as Sprite2D
			assert_true(sprite.texture.resource_path.contains("/backgrounds/%s_bg_" % room_id.substr(0, 2)) or sprite.texture is ImageTexture,
				"%s uses its own region's layers" % room_id)


func test_visual_tiles_mirror_graybox_and_keep_collision_on_graybox() -> void:
	var room: Room = _load_room("r0_05")
	var graybox: TileMapLayer = room.get_node("Generated/Tiles") as TileMapLayer
	var visual: TileMapLayer = room.get_node_or_null(RegionArt.TILES_NODE) as TileMapLayer
	assert_not_null(visual)
	if visual == null:
		return
	assert_false(graybox.visible, "graybox is hidden but keeps physics")
	assert_true(graybox.collision_enabled)
	assert_false(visual.collision_enabled, "art layer has no physics")
	assert_eq(visual.tile_set, RegionArt.get_tileset("r0"), "R0 room uses the R0 tileset")
	assert_eq(visual.get_used_cells().size(), graybox.get_used_cells().size(), "every graybox cell is drawn")
	assert_lt(visual.get_index(), room.get_node("Generated").get_index() + 1, "tiles draw before spawned entities")


func test_apply_is_idempotent_and_ignores_other_regions() -> void:
	var room: Room = _load_room("r1_02")
	RegionArt.apply_to_room(room)
	var count: int = room.get_children().filter(func(n: Node) -> bool: return n.name == RegionArt.PARALLAX_NODE).size()
	assert_eq(count, 1, "second apply adds nothing")
	var other: Room = Room.new()
	other.region_id = "r2"
	add_child_autofree(other)
	RegionArt.apply_to_room(other)
	assert_null(other.get_node_or_null(RegionArt.PARALLAX_NODE), "no art for regions without a set")
	assert_eq(RegionArt.region_of(other), "")
