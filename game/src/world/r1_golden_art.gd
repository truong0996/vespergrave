class_name R1GoldenArt
extends RefCounted
## Runtime visual upgrade for Region 1 rooms using the M5 Golden Set (parallax + 28 R1 tiles).
## Keeps GrayboxTileSet/RoomBuilder intact so graybox tests stay unaffected.

const TILE: int = 16
static var _r1_tileset: TileSet = null


static func apply_to_room(room: Room) -> void:
	if room == null or (room.region_id != "r1" and not room.has_tag("r1")):
		return
	if room.get_node_or_null("R1Parallax") == null:
		_add_parallax(room)
	_upgrade_tiles(room)


static func _add_parallax(room: Room) -> void:
	var bg: ParallaxBackground = ParallaxBackground.new()
	bg.name = "R1Parallax"
	bg.layer = -10

	var sky_layer: ParallaxLayer = ParallaxLayer.new()
	sky_layer.name = "SkyFill"
	sky_layer.motion_scale = Vector2.ZERO
	var sky_fill: ColorRect = ColorRect.new()
	sky_fill.size = Vector2(640.0, 360.0)
	sky_fill.color = Color("#0d0b14")
	sky_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_layer.add_child(sky_fill)
	bg.add_child(sky_layer)

	var specs: Array[Array] = [
		["Far", "res://assets/_golden/r1_bg_far.png", Vector2(0.15, 0.05)],
		["Mid", "res://assets/_golden/r1_bg_mid.png", Vector2(0.35, 0.12)],
		["Near", "res://assets/_golden/r1_bg_near.png", Vector2(0.60, 0.20)],
	]
	for spec: Array in specs:
		var tex: Texture2D = GoldenTex.load_texture(str(spec[1]))
		if tex == null:
			continue
		var layer: ParallaxLayer = ParallaxLayer.new()
		layer.name = str(spec[0])
		layer.motion_scale = spec[2] as Vector2
		layer.motion_mirroring = Vector2(640.0, 0.0)
		var sprite: Sprite2D = Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture = tex
		layer.add_child(sprite)
		# Extend deep shadow below 360px for tall multi-tier R1 rooms.
		var lower_fill: ColorRect = ColorRect.new()
		lower_fill.position = Vector2(0.0, 360.0)
		lower_fill.size = Vector2(640.0, 720.0)
		lower_fill.color = Color("#0d0b14") if str(spec[0]) == "Near" else Color("#1a1726")
		lower_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(lower_fill)
		bg.add_child(layer)

	room.add_child(bg)


static func _upgrade_tiles(room: Room) -> void:
	var tilemap: TileMapLayer = room.get_node_or_null("Generated/Tiles") as TileMapLayer
	if tilemap == null or room.get_node_or_null("R1VisualTiles") != null:
		return
	var ts: TileSet = _get_or_build_tileset()
	if ts == null:
		return

	var cells: Array[Vector2i] = tilemap.get_used_cells()
	var kinds: Dictionary[Vector2i, int] = {}
	for cell: Vector2i in cells:
		if tilemap.get_cell_source_id(cell) == 0:
			kinds[cell] = tilemap.get_cell_atlas_coords(cell).x
	if kinds.is_empty():
		return

	# Keep Generated/Tiles intact (GrayboxTileSet coords + physics collision), hide only its draw,
	# and render the R1 Golden Set visuals on a dedicated non-colliding TileMapLayer.
	tilemap.modulate.a = 0.0

	var visual_tiles: TileMapLayer = TileMapLayer.new()
	visual_tiles.name = "R1VisualTiles"
	visual_tiles.collision_enabled = false
	visual_tiles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual_tiles.tile_set = ts
	visual_tiles.position = tilemap.position

	for cell: Vector2i in cells:
		if not kinds.has(cell):
			continue
		var kind: int = kinds[cell]
		match kind:
			GrayboxTileSet.SOLID:
				var up_solid: bool = kinds.get(cell + Vector2i(0, -1), -1) == GrayboxTileSet.SOLID
				var down_solid: bool = kinds.get(cell + Vector2i(0, 1), -1) == GrayboxTileSet.SOLID
				var left_solid: bool = kinds.get(cell + Vector2i(-1, 0), -1) == GrayboxTileSet.SOLID
				var right_solid: bool = kinds.get(cell + Vector2i(1, 0), -1) == GrayboxTileSet.SOLID
				var coords: Vector2i
				if not up_solid:
					var col: int = 2
					if not left_solid and not right_solid:
						col = 0
					elif not left_solid:
						col = 1
					elif not right_solid:
						col = 3
					coords = Vector2i(col, 0)
				elif not left_solid:
					coords = Vector2i(1, 1)
				elif not right_solid:
					coords = Vector2i(2, 1)
				elif not down_solid:
					coords = Vector2i(0, 3)
				else:
					var variant: int = posmod(cell.x * 7 + cell.y * 13, 11)
					coords = Vector2i(3, 1) if variant == 0 else (Vector2i(3, 2) if variant == 1 else Vector2i(0, 1))
				visual_tiles.set_cell(cell, 0, coords)
			GrayboxTileSet.ONE_WAY:
				visual_tiles.set_cell(cell, 1, _horizontal_variant(kinds, cell, GrayboxTileSet.ONE_WAY))
			GrayboxTileSet.COVER:
				visual_tiles.set_cell(cell, 3, _horizontal_variant(kinds, cell, GrayboxTileSet.COVER))
			GrayboxTileSet.SPIKE:
				visual_tiles.set_cell(cell, 2, Vector2i(0, 0))
			GrayboxTileSet.WATER_DEEP:
				var up_kind: int = kinds.get(cell + Vector2i(0, -1), -1)
				var is_surface: bool = up_kind != GrayboxTileSet.WATER_DEEP and up_kind != GrayboxTileSet.WATER_SHALLOW
				visual_tiles.set_cell(cell, 2, Vector2i(2, 0) if is_surface else Vector2i(1, 0))
			GrayboxTileSet.WATER_SHALLOW:
				visual_tiles.set_cell(cell, 2, Vector2i(3, 0))

	room.add_child(visual_tiles)


static func _horizontal_variant(kinds: Dictionary[Vector2i, int], cell: Vector2i, target_kind: int) -> Vector2i:
	var has_left: bool = kinds.get(cell + Vector2i(-1, 0), -1) == target_kind
	var has_right: bool = kinds.get(cell + Vector2i(1, 0), -1) == target_kind
	if not has_left and not has_right:
		return Vector2i(3, 0)
	if not has_left:
		return Vector2i(0, 0)
	if not has_right:
		return Vector2i(2, 0)
	return Vector2i(1, 0)


static func _get_or_build_tileset() -> TileSet:
	if _r1_tileset != null:
		return _r1_tileset
	var tex_stone: Texture2D = GoldenTex.load_texture("res://assets/_golden/r1_tile_stone.png")
	var tex_oneway: Texture2D = GoldenTex.load_texture("res://assets/_golden/r1_tile_oneway.png")
	var tex_hazards: Texture2D = GoldenTex.load_texture("res://assets/_golden/r1_tile_hazards.png")
	var tex_shelter: Texture2D = GoldenTex.load_texture("res://assets/_golden/r1_tile_shelter.png")
	if tex_stone == null or tex_oneway == null or tex_hazards == null or tex_shelter == null:
		return null

	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var solid_box: PackedVector2Array = PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8),
	])
	var top_strip: PackedVector2Array = PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, -4), Vector2(-8, -4),
	])

	_add_atlas_source(ts, 0, tex_stone, 4, 4, true, solid_box, false)
	_add_atlas_source(ts, 1, tex_oneway, 4, 1, true, top_strip, true)
	_add_atlas_source(ts, 2, tex_hazards, 4, 1, false, PackedVector2Array(), false)
	_add_atlas_source(ts, 3, tex_shelter, 4, 1, true, top_strip, true)

	_r1_tileset = ts
	return _r1_tileset


static func _add_atlas_source(
	ts: TileSet,
	source_id: int,
	tex: Texture2D,
	cols: int,
	rows: int,
	with_collision: bool,
	poly: PackedVector2Array,
	one_way: bool
) -> void:
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = tex
	atlas.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(atlas, source_id)
	for r: int in rows:
		for c: int in cols:
			var coord: Vector2i = Vector2i(c, r)
			atlas.create_tile(coord)
			if with_collision:
				var td: TileData = atlas.get_tile_data(coord, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, poly)
				td.set_collision_polygon_one_way(0, 0, one_way)
