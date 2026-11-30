class_name RegionArt
extends RefCounted
## Runtime art for R0/R1 rooms (M6-2): 3 parallax layers (`Parallax2D`) + visual-only autotiled tile layer.
## Keeps GrayboxTileSet/RoomBuilder (collision) intact so graybox tests stay unaffected.
## Both regions share one atlas layout (stone 4x4, one-way/hazards/shelter 4x1), so one rule set autotiles both.

const TILE: int = 16
const SCREEN: Vector2 = Vector2(640.0, 360.0)
const PARALLAX_NODE: String = "RegionParallax"
const TILES_NODE: String = "RegionVisualTiles"
## Draw order behind everything spawned in the room (entities use z 0..100).
const PARALLAX_Z: int = -100
const SKY_COLOR: Color = Color("#0d0b14")

## Region id -> tile PNG prefix (+ stone|oneway|hazards|shelter.png), parallax PNG prefix (+ far|mid|near.png),
## and the colour that fills below each layer's 360 px for tall multi-tier rooms.
const REGIONS: Dictionary[String, Dictionary] = {
	"r0": {
		"tiles": "res://assets/tiles/r0_tile_",
		"bg": "res://assets/backgrounds/r0_bg_",
		"lower_fill": {"far": Color("#27243a"), "mid": Color("#1a1726"), "near": Color("#0d0b14")},
	},
	"r1": {
		"tiles": "res://assets/_golden/r1_tile_",
		"bg": "res://assets/backgrounds/r1_bg_",
		"lower_fill": {"far": Color("#1a1726"), "mid": Color("#1a1726"), "near": Color("#0d0b14")},
	},
}
## Layer name -> Parallax2D.scroll_scale (far moves least).
const LAYERS: Dictionary[String, Vector2] = {
	"far": Vector2(0.15, 0.05),
	"mid": Vector2(0.35, 0.12),
	"near": Vector2(0.60, 0.20),
}

static var _tilesets: Dictionary[String, TileSet] = {}


static func region_of(room: Room) -> String:
	if room == null:
		return ""
	if REGIONS.has(room.region_id):
		return room.region_id
	for region: String in REGIONS:
		if room.has_tag(region):
			return region
	return ""


static func apply_to_room(room: Room) -> void:
	var region: String = region_of(room)
	if region.is_empty():
		return
	if room.get_node_or_null(PARALLAX_NODE) == null:
		_add_parallax(room, region)
	_upgrade_tiles(room, region)


static func _add_parallax(room: Room, region: String) -> void:
	var cfg: Dictionary = REGIONS[region]
	var root: Node2D = Node2D.new()
	root.name = PARALLAX_NODE
	root.z_index = PARALLAX_Z

	var sky: Parallax2D = Parallax2D.new()
	sky.name = "Sky"
	sky.scroll_scale = Vector2.ZERO
	var sky_fill: ColorRect = ColorRect.new()
	sky_fill.size = SCREEN
	sky_fill.color = SKY_COLOR
	sky_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(sky_fill)
	root.add_child(sky)

	var lower: Dictionary = cfg["lower_fill"]
	var anchor_y: float = bottom_anchor(room)
	for layer_name: String in LAYERS:
		var tex_path: String = ArtMode.file_for(str(cfg["bg"]) + layer_name + ".png")
		var tex: Texture2D = GoldenTex.load_texture(tex_path)
		if tex == null:
			continue
		var layer: Parallax2D = Parallax2D.new()
		layer.name = layer_name.capitalize()
		layer.scroll_scale = LAYERS[layer_name]
		layer.repeat_size = Vector2(SCREEN.x, 0.0)
		# Parallax2D draws at screen y = scroll_offset.y - camera_y * scroll_scale.y: pin each layer's ground
		# to the screen bottom when the camera rests on the room floor (tall rooms reveal the N0 sky above).
		layer.scroll_offset = Vector2(0.0, anchor_y * layer.scroll_scale.y)
		var sprite: Sprite2D = Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture = tex
		if ArtMode.is_hd_path(tex_path):
			# HD layer (D-071): 1920x1080 texture drawn over the same 640x360 world span.
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sprite.scale = SCREEN / tex.get_size()
		layer.add_child(sprite)
		# Safety fill below the layer (camera limits never show it when bounds are set).
		var lower_fill: ColorRect = ColorRect.new()
		lower_fill.position = Vector2(0.0, SCREEN.y)
		lower_fill.size = Vector2(SCREEN.x, SCREEN.y * 2.0)
		lower_fill.color = lower[layer_name] as Color
		lower_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(lower_fill)
		root.add_child(layer)

	room.add_child(root)


## Camera top (world y) when the view rests on the room floor.
static func bottom_anchor(room: Room) -> float:
	var bottom: float = room.bounds.end.y if room.bounds.size != Vector2.ZERO else SCREEN.y
	return maxf(0.0, room.position.y + bottom - SCREEN.y)


static func _upgrade_tiles(room: Room, region: String) -> void:
	var tilemap: TileMapLayer = room.get_node_or_null("Generated/Tiles") as TileMapLayer
	if tilemap == null or room.get_node_or_null(TILES_NODE) != null:
		return
	var ts: TileSet = get_tileset(region)
	if ts == null:
		return

	var cells: Array[Vector2i] = tilemap.get_used_cells()
	var kinds: Dictionary[Vector2i, int] = {}
	for cell: Vector2i in cells:
		if tilemap.get_cell_source_id(cell) == 0:
			kinds[cell] = tilemap.get_cell_atlas_coords(cell).x
	if kinds.is_empty():
		return

	# Keep Generated/Tiles intact (GrayboxTileSet coords + physics collision) but stop drawing it
	# (hidden CanvasItems keep their physics), and render the region tileset on a visual-only layer.
	tilemap.visible = false

	var visual_tiles: TileMapLayer = TileMapLayer.new()
	visual_tiles.name = TILES_NODE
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

	# Draw in the graybox layer's slot: behind entities/pickups spawned later under Generated.
	var generated: Node = tilemap.get_parent()
	room.add_child(visual_tiles)
	if generated != null and generated.get_parent() == room:
		room.move_child(visual_tiles, generated.get_index())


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


static func get_tileset(region: String) -> TileSet:
	if _tilesets.has(region):
		return _tilesets[region]
	if not REGIONS.has(region):
		return null
	var prefix: String = str(REGIONS[region]["tiles"])
	var tex_stone: Texture2D = GoldenTex.load_texture(prefix + "stone.png")
	var tex_oneway: Texture2D = GoldenTex.load_texture(prefix + "oneway.png")
	var tex_hazards: Texture2D = GoldenTex.load_texture(prefix + "hazards.png")
	var tex_shelter: Texture2D = GoldenTex.load_texture(prefix + "shelter.png")
	if tex_stone == null or tex_oneway == null or tex_hazards == null or tex_shelter == null:
		return null

	# Visual only: collision stays on the graybox Generated/Tiles layer.
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	_add_atlas_source(ts, 0, tex_stone, 4, 4)
	_add_atlas_source(ts, 1, tex_oneway, 4, 1)
	_add_atlas_source(ts, 2, tex_hazards, 4, 1)
	_add_atlas_source(ts, 3, tex_shelter, 4, 1)

	_tilesets[region] = ts
	return ts


static func _add_atlas_source(ts: TileSet, source_id: int, tex: Texture2D, cols: int, rows: int) -> void:
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = tex
	atlas.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(atlas, source_id)
	for r: int in rows:
		for c: int in cols:
			atlas.create_tile(Vector2i(c, r))
