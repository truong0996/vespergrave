class_name RoomBuilder
extends RefCounted
## AsciiRoom -> Room node tree (08 §6). Everything is created under a `Generated` child so the importer can
## regenerate it without touching hand-made nodes beside it:
##   Room
##   └─ Generated
##      ├─ Tiles      TileMapLayer (graybox tileset; world collision for # = m)
##      ├─ Hazards    Hazard areas (spikes ^, deep water w)
##      ├─ Doors      Door areas (L R U D)
##      ├─ Markers    PlayerSpawn (P)
##      └─ Entities   SafePoint / Marker2D placeholders (S#, E#, % G C H A o)
## Entity markers sit at the bottom-centre of their first cell (feet position); SafePoint sits where the
## player's origin would be when standing there.

const TILE: int = AsciiRoom.TILE
## Collision layers (project.godot [layer_names]) as bit values.
const LAYER_PLAYER_BODY: int = 1 << 1
const LAYER_HAZARD: int = 1 << 7
const LAYER_INTERACTABLE: int = 1 << 8
const LAYER_POGO_SURFACE: int = 1 << 9
const SPIKE_HITBOX_HEIGHT: float = 10.0

const TILE_FOR_CHAR: Dictionary = {
	"#": GrayboxTileSet.SOLID,
	"=": GrayboxTileSet.ONE_WAY,
	"^": GrayboxTileSet.SPIKE,
	"w": GrayboxTileSet.WATER_DEEP,
	"~": GrayboxTileSet.WATER_SHALLOW,
	"m": GrayboxTileSet.COVER,
}


static func build(ascii: AsciiRoom) -> Room:
	var half_height: float = _player_half_height()
	var room: Room = Room.new()
	room.name = ascii.room_id
	room.room_id = ascii.room_id
	room.region_id = ascii.region_id
	room.room_name = ascii.room_name
	room.tags = ascii.tags
	room.bounds = Rect2(0.0, 0.0, ascii.width * TILE, ascii.height * TILE)
	var generated: Node2D = Node2D.new()
	generated.name = "Generated"
	room.add_child(generated)
	generated.add_child(_build_tiles(ascii))
	generated.add_child(_build_hazards(ascii))
	generated.add_child(_build_doors(ascii, half_height))
	generated.add_child(_build_markers(ascii, half_height))
	generated.add_child(_build_entities(ascii, half_height))
	own_all(generated, room)
	return room


## Makes `owner_node` the owner of `node` and everything below it (required for PackedScene.pack).
static func own_all(node: Node, owner_node: Node) -> void:
	node.owner = owner_node
	for child: Node in node.get_children():
		own_all(child, owner_node)


static func _player_half_height() -> float:
	var tuning: PlayerTuning = load(PlayerTuning.PATH) as PlayerTuning
	return tuning.collision_size.y * 0.5


static func _cell_top_left(x: int, y: int) -> Vector2:
	return Vector2(x * TILE, y * TILE)


static func _build_tiles(ascii: AsciiRoom) -> TileMapLayer:
	var layer: TileMapLayer = TileMapLayer.new()
	layer.name = "Tiles"
	layer.tile_set = GrayboxTileSet.load_or_create()
	for y: int in ascii.height:
		for x: int in ascii.width:
			var c: String = ascii.cell(x, y)
			if TILE_FOR_CHAR.has(c):
				layer.set_cell(Vector2i(x, y), 0, Vector2i(int(TILE_FOR_CHAR[c]), 0))
	return layer


static func _build_hazards(ascii: AsciiRoom) -> Node2D:
	var holder: Node2D = Node2D.new()
	holder.name = "Hazards"
	for y: int in ascii.height:
		var x: int = 0
		while x < ascii.width:
			var c: String = ascii.cell(x, y)
			if c != "^" and c != "w":
				x += 1
				continue
			var start: int = x
			while x < ascii.width and ascii.cell(x, y) == c:
				x += 1
			holder.add_child(_make_hazard(c, start, x - start, y))
	return holder


static func _make_hazard(c: String, start_x: int, run: int, y: int) -> Hazard:
	var hazard: Hazard = Hazard.new()
	var is_spike: bool = c == "^"
	hazard.kind = Hazard.KIND_SPIKE if is_spike else Hazard.KIND_WATER_DEEP
	hazard.name = "Hazard_%s_%d_%d" % [hazard.kind, start_x, y]
	hazard.collision_layer = (LAYER_HAZARD | LAYER_POGO_SURFACE) if is_spike else LAYER_HAZARD
	hazard.collision_mask = LAYER_PLAYER_BODY
	var size: Vector2 = Vector2(run * TILE, SPIKE_HITBOX_HEIGHT if is_spike else TILE)
	var top_left: Vector2 = _cell_top_left(start_x, y)
	hazard.position = top_left + Vector2(size.x * 0.5, TILE - size.y * 0.5)
	hazard.add_child(_make_box_shape(size))
	return hazard


static func _make_box_shape(size: Vector2) -> CollisionShape2D:
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "CollisionShape2D"
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	return shape_node


static func _build_doors(ascii: AsciiRoom, half_height: float) -> Node2D:
	var holder: Node2D = Node2D.new()
	holder.name = "Doors"
	for letter: String in ["L", "R", "U", "D"]:
		var cells: Array[Vector2i] = ascii.door_cells(letter)
		if cells.is_empty():
			continue
		var first: Vector2i = cells[0]
		var last: Vector2i = cells[cells.size() - 1]
		var rect: Rect2 = Rect2(_cell_top_left(first.x, first.y), Vector2.ZERO).expand(_cell_top_left(last.x + 1, last.y + 1))
		var door: Door = Door.new()
		door.name = "Door_%s" % letter
		door.door_id = letter
		var target: Dictionary = ascii.doors.get(letter, {})
		door.target_room_id = str(target.get("room", ""))
		door.target_door_id = str(target.get("door", ""))
		door.collision_layer = LAYER_INTERACTABLE
		door.collision_mask = LAYER_PLAYER_BODY
		door.position = rect.get_center()
		door.spawn_position = _door_arrival(letter, rect, ascii, half_height)
		door.add_child(_make_box_shape(rect.size))
		holder.add_child(door)
	return holder


## Where a player arriving through this door stands: one tile inside the room.
static func _door_arrival(letter: String, rect: Rect2, ascii: AsciiRoom, half_height: float) -> Vector2:
	match letter:
		"L":
			return Vector2(TILE * 1.5, rect.end.y - half_height)
		"R":
			return Vector2((ascii.width - 1.5) * TILE, rect.end.y - half_height)
		"U":
			return Vector2(rect.get_center().x, TILE + half_height + 2.0)
		_:
			return Vector2(rect.get_center().x, (ascii.height - 1) * TILE - half_height - 2.0)


static func _build_markers(ascii: AsciiRoom, half_height: float) -> Node2D:
	var holder: Node2D = Node2D.new()
	holder.name = "Markers"
	for y: int in ascii.height:
		for x: int in ascii.width:
			if ascii.cell(x, y) == "P":
				var spawn: Marker2D = Marker2D.new()
				spawn.name = "PlayerSpawn"
				spawn.position = Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE - half_height)
				holder.add_child(spawn)
	return holder


static func _build_entities(ascii: AsciiRoom, half_height: float) -> Node2D:
	var holder: Node2D = Node2D.new()
	holder.name = "Entities"
	for t: Dictionary in ascii.tokens:
		holder.add_child(_make_entity(str(t["type"]), str(t["token"]), int(t["x"]), int(t["y"]), half_height))
	for y: int in ascii.height:
		for x: int in ascii.width:
			var c: String = ascii.cell(x, y)
			if AsciiRoom.CHAR_ENTITY_TYPES.has(c):
				holder.add_child(_make_entity(str(AsciiRoom.CHAR_ENTITY_TYPES[c]), c, x, y, half_height))
	return holder


static func _make_entity(type: String, token: String, x: int, y: int, half_height: float) -> Marker2D:
	var marker: Marker2D
	var feet: Vector2 = Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE)
	if type == "safe_point":
		marker = SafePoint.new()
		marker.position = feet - Vector2(0.0, half_height)
	else:
		marker = Marker2D.new()
		marker.position = feet
	marker.name = "%s_%d_%d" % [type, x, y]
	marker.set_meta(&"entity_type", type)
	marker.set_meta(&"ascii_token", token)
	return marker
