class_name ValidateMap
extends SceneTree
## Headless map & progression validator (08 §8, 09 M4-14):
##   godot --headless --path game -s res://src/tools/validate_map.gd
## Verifies all 28 R0+R1 rooms: headers, valid reciprocal doors, clear arrivals, unique persist_ids,
## climbable vertical shafts, and progression: per-room flood fill that honours Gloam Veils and
## boss/lever gates, plus SEQUENCE_RULES (intended gating order cannot be skipped).


func _init() -> void:
	var report: Dictionary = validate_all()
	for msg: String in report["errors"]:
		printerr("[validate_map] ERROR: ", msg)
	for msg: String in report["warnings"]:
		print("[validate_map] WARNING: ", msg)
	print("[validate_map] rooms=%d reachable=%d pickups=%d errors=%d" % [
		int(report["room_count"]),
		(report["reachable_rooms"] as Array).size(),
		(report["reachable_pickups"] as Array).size(),
		(report["errors"] as Array).size(),
	])
	quit(0 if (report["errors"] as Array).is_empty() else 1)


static func validate_all() -> Dictionary:
	var errors: PackedStringArray = PackedStringArray()
	var warnings: PackedStringArray = PackedStringArray()
	var asciis: Dictionary = {}
	for region: String in ["r0", "r1"]:
		var dir_path: String = "res://rooms/ascii/%s" % region
		var files: PackedStringArray = AsciiRoomImporter.list_ascii_files(dir_path)
		for f: String in files:
			var ascii: AsciiRoom = AsciiRoom.parse(FileAccess.get_file_as_string(f))
			if not ascii.is_valid():
				errors.append("Invalid ASCII %s: %s" % [f, ", ".join(ascii.errors)])
				continue
			asciis[ascii.room_id] = ascii

	if asciis.size() != 28:
		errors.append("Expected 28 vertical slice rooms (R0+R1), found %d" % asciis.size())

	_check_doors(asciis, errors)
	_check_scenes_and_persist_ids(asciis, errors)
	var prog: Dictionary = _simulate_progression(asciis, errors, warnings)

	return {
		"room_count": asciis.size(),
		"reachable_rooms": prog["rooms"],
		"reachable_pickups": prog["pickups"],
		"abilities": prog["abilities"],
		"errors": errors,
		"warnings": warnings,
	}


static func _check_doors(asciis: Dictionary, errors: PackedStringArray) -> void:
	for room_id: String in asciis.keys():
		var ascii: AsciiRoom = asciis[room_id]
		for letter: String in ascii.doors.keys():
			var link: Dictionary = ascii.doors[letter]
			var target_room: String = str(link.get("room", ""))
			var target_door: String = str(link.get("door", ""))
			if not asciis.has(target_room):
				errors.append("%s:%s points to missing room '%s'" % [room_id, letter, target_room])
				continue
			var other: AsciiRoom = asciis[target_room]
			if not other.doors.has(target_door):
				errors.append("%s:%s -> %s missing reciprocal door '%s'" % [room_id, letter, target_room, target_door])
				continue
			var back: Dictionary = other.doors[target_door]
			if str(back.get("room", "")) != room_id or str(back.get("door", "")) != letter:
				errors.append("%s:%s reciprocity mismatch with %s:%s" % [room_id, letter, target_room, target_door])


static func _check_scenes_and_persist_ids(asciis: Dictionary, errors: PackedStringArray) -> void:
	var seen_pids: Dictionary = {}
	for room_id: String in asciis.keys():
		var ascii: AsciiRoom = asciis[room_id]
		var scene_path: String = "res://rooms/%s/%s.tscn" % [ascii.region_id, room_id]
		if not ResourceLoader.exists(scene_path):
			errors.append("Missing scene '%s' for %s" % [scene_path, room_id])
			continue
		var packed: PackedScene = ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var room: Room = packed.instantiate() as Room if packed != null else null
		if room == null:
			errors.append("Failed to instantiate %s" % scene_path)
			continue
		var tiles: TileMapLayer = room.get_node_or_null("Generated/Tiles") as TileMapLayer
		var entities_holder: Node = room.get_node_or_null("Generated/Entities")
		if entities_holder != null:
			for child: Node in entities_holder.get_children():
				var pid: String = "%s/%s" % [room_id, child.name]
				if seen_pids.has(pid):
					errors.append("Duplicate persist_id '%s'" % pid)
				seen_pids[pid] = true
		for door: Door in room.get_doors():
			if tiles != null:
				var cell: Vector2i = tiles.local_to_map(door.spawn_position)
				var td: TileData = tiles.get_cell_tile_data(cell)
				if td != null and td.get_collision_polygons_count(0) > 0 and not td.is_collision_polygon_one_way(0, 0):
					errors.append("%s door %s arrival is embedded in solid wall" % [room_id, door.door_id])
			if door.door_id == "U":
				var has_climb: bool = false
				for val: Variant in ascii.entities.values():
					var eval_str: String = str(val)
					if eval_str == "coffin_lift" or eval_str.begins_with("coffin_lift:"):
						has_climb = true
						break
				var u_cells: Array[Vector2i] = ascii.door_cells("U")
				var u_min_x: int = maxi(u_cells[0].x - 5, 1)
				var u_max_x: int = mini(u_cells[-1].x + 5, ascii.width - 2)
				var has_upper_step: bool = false
				for y: int in range(1, mini(6, ascii.height)):
					for x: int in range(u_min_x, u_max_x + 1):
						if ascii.cell(x, y) in ["=", "m", "#"]:
							has_upper_step = true
							break
				if not has_climb and not has_upper_step:
					errors.append("%s has upward door 'U' without climbable platforms or lift nearby" % room_id)
				elif not has_upper_step:
					errors.append("%s has upward door 'U' without landing step within 5 rows below opening" % room_id)
		room.free()


## Door crossings that need an ability because of jump physics (gap width/height), which the
## flood fill below cannot measure. Everything else (Gloam Veils `G`, boss/lever gates) is read
## from the ASCII rooms themselves.
const ABILITY_GAPS: Dictionary = {"r1_08:R": "dash"} ## 7-tile gap, 05 §5 (r1_08–r1_10)
## Intended gating order (05 §5): `item` must be unreachable while `requires` is withheld.
const SEQUENCE_RULES: Array[Dictionary] = [
	{"item": "room:r1_01", "requires": "boss:boss_lychgate_sentinel"},
	{"item": "pickup:dash", "requires": "boss:boss_snuffer_1"},
	{"item": "pickup:ignite", "requires": "boss:boss_gravewarden"},
	{"item": "pickup:bell_shard_1", "requires": "boss:boss_gravewarden"},
	{"item": "pickup:wall_cling", "requires": "boss:boss_gravewarden"},
	# The canal r1_02 D -> r1_12 -> r1_13 -> r1_09 would skip Snuffer #1 + the dash gap: r1_02's floor
	# hatch only opens from the canal side (lever in r1_12), D-066.
	{"item": "room:r1_09", "requires": "ability:dash"},
	{"item": "room:r1_12", "requires": "ability:dash"},
]
const REQUIRED_PICKUPS: PackedStringArray = [
	"pricket", "wax_shard_1", "dash", "beeswax_ring_1", "spell_shot", "wax_shard_2",
	"sigil_grave_seer", "bell_shard_1", "ignite", "wall_cling",
]


static func _simulate_progression(asciis: Dictionary, errors: PackedStringArray, warnings: PackedStringArray) -> Dictionary:
	var result: Dictionary = simulate(asciis)
	for id: String in asciis.keys():
		if not (result["rooms"] as Array).has(id):
			errors.append("Progression softlock: room '%s' is unreachable from r0_01" % id)
	for req: String in REQUIRED_PICKUPS:
		if not (result["pickups"] as Array).has(req):
			errors.append("Required progression/slice pickup '%s' is unreachable" % req)
	for rule: Dictionary in SEQUENCE_RULES:
		var withheld: Dictionary = simulate(asciis, PackedStringArray([str(rule["requires"])]))
		if (withheld["reached"] as Dictionary).has(str(rule["item"])):
			var msg: String = "Sequence break: %s is reachable without %s" % [rule["item"], rule["requires"]]
			if rule.has("pending"):
				warnings.append("%s (known, %s)" % [msg, rule["pending"]])
			else:
				errors.append(msg)
	return result


## Fixpoint over (room, entry door) reachability. Inside a room, a flood fill over non-solid cells
## decides which doors/entities Taper can get to; `G` blocks until Ignite, `gate:E#` blocks until the
## referenced boss/lever is resolved. The fill is optimistic about jump height (see ABILITY_GAPS).
## `withheld` keys (e.g. "boss:boss_gravewarden", "ability:dash") are never granted.
static func simulate(asciis: Dictionary, withheld: PackedStringArray = PackedStringArray()) -> Dictionary:
	var reached: Dictionary = {} ## "room:<id>" / "pickup:<id>" / "boss:<type>" / "ability:<id>" / "flag:<persist_id>"
	var entries: Dictionary = {"r0_01": {"spawn": true}}
	reached["room:r0_01"] = true
	var changed: bool = true
	while changed:
		changed = false
		for room_id: String in entries.keys():
			var ascii: AsciiRoom = asciis.get(room_id, null)
			if ascii == null:
				continue
			var reach: Dictionary = _flood_room(ascii, entries[room_id] as Dictionary, reached)
			# Entities Taper can touch.
			var room_boss_flag: String = ""
			for tok: Dictionary in ascii.tokens:
				if str(tok["type"]).begins_with("boss_") and _token_reached(tok, reach):
					room_boss_flag = "boss:%s" % tok["type"]
			for tok: Dictionary in ascii.tokens:
				if not _token_reached(tok, reach):
					continue
				var etype: String = str(tok["type"])
				var keys: PackedStringArray = []
				if etype.begins_with("boss_"):
					keys.append("boss:%s" % etype)
				elif etype == "lever":
					keys.append("flag:" + marker_flag(room_id, tok))
				elif etype.begins_with("pickup:"):
					# A pickup in a boss arena is only spawned/claimable once that boss is resolved.
					if room_boss_flag != "" and not reached.has(room_boss_flag):
						continue
					var item: String = etype.trim_prefix("pickup:")
					keys.append("pickup:%s" % item)
					if item in ["dash", "ignite"]:
						keys.append("ability:%s" % item)
				for key: String in keys:
					if not withheld.has(key) and not reached.has(key):
						reached[key] = true
						changed = true
			# Doors Taper can get through.
			for letter: String in ascii.doors.keys():
				var cells: Array[Vector2i] = ascii.door_cells(letter)
				var touched: bool = false
				for c: Vector2i in cells:
					if reach.has(c):
						touched = true
						break
				if not touched:
					continue
				var gap_key: String = "%s:%s" % [room_id, letter]
				if ABILITY_GAPS.has(gap_key) and not reached.has("ability:%s" % ABILITY_GAPS[gap_key]):
					continue
				var target: Dictionary = ascii.doors[letter] as Dictionary
				var nxt: String = str(target.get("room", ""))
				var nxt_door: String = str(target.get("door", ""))
				if nxt == "":
					continue
				if not entries.has(nxt):
					entries[nxt] = {}
				if not (entries[nxt] as Dictionary).has(nxt_door):
					(entries[nxt] as Dictionary)[nxt_door] = true
					reached["room:%s" % nxt] = true
					changed = true
	var rooms: Array = []
	var pickups: Array = []
	var abilities: Array = []
	for key: String in reached.keys():
		if key.begins_with("room:"):
			rooms.append(key.trim_prefix("room:"))
		elif key.begins_with("pickup:"):
			pickups.append(key.trim_prefix("pickup:"))
		elif key.begins_with("ability:"):
			abilities.append(key.trim_prefix("ability:"))
	return {"rooms": rooms, "pickups": pickups, "abilities": abilities, "reached": reached}


## Persist id of a token's spawned entity (RoomBuilder names markers `<type>_<x>_<y>`).
static func marker_flag(room_id: String, tok: Dictionary) -> String:
	return "%s/%s_%d_%d" % [room_id, tok["type"], int(tok["x"]), int(tok["y"])]


static func _token_reached(tok: Dictionary, reach: Dictionary) -> bool:
	var x: int = int(tok["x"])
	var y: int = int(tok["y"])
	return reach.has(Vector2i(x, y)) or reach.has(Vector2i(x + 1, y))


static func _flood_room(ascii: AsciiRoom, entry_doors: Dictionary, reached: Dictionary) -> Dictionary:
	var blocked: Dictionary = {}
	for tok: Dictionary in ascii.tokens:
		var etype: String = str(tok["type"])
		var is_hatch: bool = etype.begins_with("hatch:")
		if not etype.begins_with("gate:") and not is_hatch:
			continue
		var ref: String = etype.get_slice(":", 1)
		var open_key: String = "flag:" + ref if ref.contains("/") else ""
		for other: Dictionary in ascii.tokens:
			if str(other["token"]) == ref:
				var otype: String = str(other["type"])
				open_key = "boss:%s" % otype if otype.begins_with("boss_") else "flag:" + marker_flag(ascii.room_id, other)
		if open_key != "" and reached.has(open_key):
			continue
		# Body as spawned by EntityFactory: Gate 16x32 = token cells + row above; hatch 64x16 = 4 cells.
		var body: Array[Vector2i] = []
		if is_hatch:
			for dx: int in 4:
				body.append(Vector2i(dx, 0))
		else:
			body.assign([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1)])
		for off: Vector2i in body:
			blocked[Vector2i(int(tok["x"]), int(tok["y"])) + off] = true
	var has_ignite: bool = reached.has("ability:ignite")
	var queue: Array[Vector2i] = []
	var seen: Dictionary = {}
	for letter: String in entry_doors.keys():
		if letter == "spawn":
			for y: int in ascii.height:
				var x: int = ascii.rows[y].find("P")
				if x >= 0:
					queue.append(Vector2i(x, y))
		else:
			queue.append_array(ascii.door_cells(letter))
	for c: Vector2i in queue:
		seen[c] = true
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = cur + d
			if n.x < 0 or n.y < 0 or n.x >= ascii.width or n.y >= ascii.height or seen.has(n):
				continue
			var ch: String = ascii.cell(n.x, n.y)
			if ch == "#" or blocked.has(n) or (ch == "G" and not has_ignite):
				continue
			seen[n] = true
			queue.append(n)
	return seen
