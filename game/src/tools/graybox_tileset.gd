class_name GrayboxTileSet
extends RefCounted
## Placeholder TileSet for ASCII graybox rooms (09 M1). Real art replaces it in M5/M6 (same tile indices).
## Built in code, saved once to res://assets/tilesets/graybox.tres and then loaded from there.
## Physics: layer 0 = collision layer `world` (bit 1). Hazard tiles (spike, deep water) have NO collision:
## their behaviour comes from Hazard areas that the room builder adds.

const PATH: String = "res://assets/tilesets/graybox.tres"
const TILE: int = 16

## Atlas column of each tile (row 0).
const SOLID: int = 0
const ONE_WAY: int = 1
const SPIKE: int = 2
const WATER_DEEP: int = 3
const WATER_SHALLOW: int = 4
const COVER: int = 5
const TILE_COUNT: int = 6


static func load_or_create() -> TileSet:
	if ResourceLoader.exists(PATH):
		var existing: TileSet = load(PATH) as TileSet
		if existing != null:
			return existing
	var tile_set: TileSet = build()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PATH.get_base_dir()))
	var err: Error = ResourceSaver.save(tile_set, PATH)
	if err != OK:
		push_warning("GrayboxTileSet: could not save %s (error %d); using the in-memory tileset" % [PATH, err])
	return tile_set


static func build() -> TileSet:
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1) # world
	tile_set.set_physics_layer_collision_mask(0, 0)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(_make_image())
	atlas.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(atlas, 0)
	for i: int in TILE_COUNT:
		atlas.create_tile(Vector2i(i, 0))
	_add_collision(atlas, SOLID, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]), false)
	var top_strip: PackedVector2Array = PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, -4), Vector2(-8, -4)])
	_add_collision(atlas, ONE_WAY, top_strip, true)
	_add_collision(atlas, COVER, top_strip, true)
	return tile_set


static func _add_collision(atlas: TileSetAtlasSource, column: int, points: PackedVector2Array, one_way: bool) -> void:
	var data: TileData = atlas.get_tile_data(Vector2i(column, 0), 0)
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0, 0, points)
	data.set_collision_polygon_one_way(0, 0, one_way)


static func _make_image() -> Image:
	var img: Image = Image.create_empty(TILE * TILE_COUNT, TILE, false, Image.FORMAT_RGBA8)
	var solid: Color = Color8(72, 74, 84)
	var edge: Color = Color8(120, 124, 138)
	var wood: Color = Color8(150, 110, 70)
	var cover: Color = Color8(130, 96, 160)
	var spike: Color = Color8(190, 70, 70)
	var deep: Color = Color8(40, 70, 140)
	var shallow: Color = Color8(90, 140, 180, 150)
	for y: int in TILE:
		for x: int in TILE:
			img.set_pixel(SOLID * TILE + x, y, edge if (y == 0 or x == 0) else solid)
			img.set_pixel(ONE_WAY * TILE + x, y, wood if y < 4 else Color(0, 0, 0, 0))
			var spike_height: int = 12 - absi((x % 8) - 4) * 3
			img.set_pixel(SPIKE * TILE + x, y, spike if (TILE - y) <= spike_height else Color(0, 0, 0, 0))
			img.set_pixel(WATER_DEEP * TILE + x, y, deep)
			img.set_pixel(WATER_SHALLOW * TILE + x, y, shallow)
			img.set_pixel(COVER * TILE + x, y, cover if y < 4 else Color(0, 0, 0, 0))
	return img
