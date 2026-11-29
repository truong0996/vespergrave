class_name ValidateMap
extends SceneTree
## Headless map & progression validator (08 §8, 09 M4-14):
##   godot --headless --path game -s res://src/tools/validate_map.gd
## Verifies all 28 R0+R1 rooms: headers, valid reciprocal doors, clear arrivals,
## unique persist_ids, progression BFS (no softlock), and climbable vertical shafts.


func _init() -> void:
	var report: Dictionary = validate_all()
	for msg: String in report["errors"]:
		printerr("[validate_map] ERROR: ", msg)
	print("[validate_map] rooms=%d reachable=%d pickups=%d errors=%d" % [
		int(report["room_count"]),
		(report["reachable_rooms"] as Array).size(),
		(report["reachable_pickups"] as Array).size(),
		(report["errors"] as Array).size(),
	])
	quit(0 if (report["errors"] as Array).is_empty() else 1)


static func validate_all() -> Dictionary:
	var errors: PackedStringArray = PackedStringArray()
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
	var prog: Dictionary = _simulate_progression(asciis, errors)

	return {
		"room_count": asciis.size(),
		"reachable_rooms": prog["rooms"],
		"reachable_pickups": prog["pickups"],
		"abilities": prog["abilities"],
		"errors": errors,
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


static func _simulate_progression(asciis: Dictionary, errors: PackedStringArray) -> Dictionary:
	var abilities: Dictionary = {}
	var flags: Dictionary = {}
	var pickups: Array[String] = []
	var visited: Dictionary = {"r0_01": true}
	var changed: bool = true

	while changed:
		changed = false
		var ids: Array = visited.keys()
		for room_id: String in ids:
			var ascii: AsciiRoom = asciis.get(room_id, null)
			if ascii == null:
				continue
			# Check room internal unlocks: bosses, levers, pickups
			for tok: Variant in ascii.entities.keys():
				var etype: String = str(ascii.entities[tok])
				if etype == "boss_lychgate_sentinel" and not flags.has("defeated_sentinel"):
					flags["defeated_sentinel"] = true
					changed = true
				elif etype == "boss_snuffer_1" and not flags.has("resolved_snuffer_1"):
					flags["resolved_snuffer_1"] = true
					changed = true
				elif etype == "boss_gravewarden" and not flags.has("defeated_gravewarden"):
					flags["defeated_gravewarden"] = true
					changed = true
				elif etype == "lever" and not flags.has("lever_%s" % room_id):
					flags["lever_%s" % room_id] = true
					changed = true
				elif etype.begins_with("pickup:"):
					var item_id: String = etype.trim_prefix("pickup:")
					if room_id == "r1_07" and item_id == "dash" and not flags.has("resolved_snuffer_1"):
						continue
					if not pickups.has(item_id):
						pickups.append(item_id)
						changed = true
					if item_id == "dash" and not abilities.has("dash"):
						abilities["dash"] = true
						changed = true
					elif item_id == "ignite" and not abilities.has("ignite"):
						abilities["ignite"] = true
						changed = true

			# Check outgoing doors with gate/ability checks
			for letter: String in ascii.doors.keys():
				var nxt: String = str(ascii.doors[letter].get("room", ""))
				if nxt == "" or visited.has(nxt):
					continue
				if room_id == "r0_07" and letter == "R" and not flags.has("defeated_sentinel"):
					continue
				if room_id == "r1_07" and letter == "R" and not flags.has("resolved_snuffer_1"):
					continue
				if room_id == "r1_08" and letter == "R" and not abilities.has("dash"):
					continue
				if room_id == "r1_17" and letter == "R" and not flags.has("lever_r1_17"):
					continue
				if room_id == "r1_19" and letter == "R" and not flags.has("defeated_gravewarden"):
					continue
				if room_id == "r1_20" and letter == "R" and not abilities.has("ignite"):
					continue
				visited[nxt] = true
				changed = true

	for id: String in asciis.keys():
		if not visited.has(id):
			errors.append("Progression softlock: room '%s' is unreachable from r0_01" % id)
	for req: String in ["pricket", "wax_shard_1", "dash", "beeswax_ring_1", "spell_shot", "wax_shard_2", "sigil_grave_seer", "bell_shard_1", "ignite"]:
		if not pickups.has(req):
			errors.append("Required progression/slice pickup '%s' is unreachable" % req)

	return {
		"rooms": visited.keys(),
		"pickups": pickups,
		"abilities": abilities.keys(),
	}
