class_name EntityFactory
extends RefCounted
## Spawns room entities (Altar, BreakableWall, Lever, Gate, Hatch, Remnant, Enemies) from ASCII Room markers.
## Loaded dynamically by Room._spawn_entities() so `ascii_room_importer.gd` stays autoload-free.


static func spawn_into_room(room: Room, marker: Marker2D) -> void:
	var entity_type: String = str(marker.get_meta(&"entity_type"))
	var pid: String = "%s/%s" % [room.room_id, marker.name]

	if entity_type == "votive_altar":
		var altar: VotiveAltar = VotiveAltar.new()
		altar.name = marker.name
		altar.room_id = room.room_id
		altar.altar_id = marker.name
		altar.persist_id = pid
		altar.position = marker.position
		room.add_child(altar)
		return

	if entity_type == "breakable_wall":
		if GameState.has_flag(pid):
			return
		var wall: BreakableWall = BreakableWall.new()
		wall.name = marker.name
		wall.persist_id = pid
		wall.position = marker.position - Vector2(0.0, 8.0)
		room.add_child(wall)
		return

	if entity_type == "gloam_veil":
		if GameState.has_flag(pid):
			return
		var veil: GloamVeil = GloamVeil.new()
		veil.name = marker.name
		veil.persist_id = pid
		veil.position = marker.position - Vector2(0.0, 8.0)
		room.add_child(veil)
		return

	if entity_type.begins_with("pickup:"):
		if GameState.has_flag(pid):
			return
		var item_id: String = entity_type.trim_prefix("pickup:")
		var pickup: Pickup = Pickup.new()
		pickup.name = marker.name
		pickup.pickup_id = item_id
		pickup.persist_id = pid
		pickup.position = marker.position - Vector2(0.0, 10.0)
		if room.room_id == "r1_07" and item_id == "dash":
			pickup.required_flag = _resolve_gate_flag(room, "E1")
		room.add_child(pickup)
		return

	if entity_type == "lever":
		var lever: Lever = Lever.new()
		lever.name = marker.name
		lever.persist_id = pid
		lever.position = marker.position
		room.add_child(lever)
		return

	if entity_type == "sconce":
		var sconce: Sconce = Sconce.new()
		sconce.name = marker.name
		sconce.position = marker.position
		room.add_child(sconce)
		return

	if entity_type == "coffin_lift" or entity_type.begins_with("coffin_lift:"):
		var lift: CoffinLift = CoffinLift.new()
		lift.name = marker.name
		if entity_type.begins_with("coffin_lift:"):
			var tiles: float = maxf(float(entity_type.trim_prefix("coffin_lift:")), 2.0)
			lift.travel_height = tiles * 16.0
		lift.position = marker.position - Vector2(0.0, 6.0)
		room.add_child(lift)
		return

	if entity_type == "funeral_barge":
		var barge: FuneralBarge = FuneralBarge.new()
		barge.name = marker.name
		barge.room_id = room.room_id
		barge.position = marker.position
		room.add_child(barge)
		return

	if entity_type.begins_with("npc_"):
		var npc: NpcActor = NpcActor.new()
		npc.name = marker.name
		npc.npc_id = entity_type
		npc.position = marker.position
		room.add_child(npc)
		return

	if entity_type.begins_with("hatch:"):
		# Horizontal one-way trapdoor over a 4-wide U/D door; the token sits on its left 2 cells.
		var hatch_flag: String = _resolve_gate_flag(room, entity_type.trim_prefix("hatch:"))
		if GameState.has_flag(hatch_flag):
			return
		var hatch: Gate = Gate.new()
		hatch.name = marker.name
		hatch.required_flag = hatch_flag
		hatch.size = Vector2(64.0, 16.0)
		hatch.position = marker.position + Vector2(24.0, -8.0)
		room.add_child(hatch)
		return

	if entity_type.begins_with("gate:"):
		var flag_ref: String = _resolve_gate_flag(room, entity_type.trim_prefix("gate:"))
		if GameState.has_flag(flag_ref):
			return
		var gate: Gate = Gate.new()
		gate.name = marker.name
		gate.required_flag = flag_ref
		gate.position = marker.position - Vector2(0.0, 16.0)
		room.add_child(gate)
		return

	if GameState.has_flag(pid) or GameState.session_kills.has(pid):
		return
	if entity_type == "gloam_rat":
		# Swarm size/spacing live in gloam_rat.tres `ai` (swarm_size, swarm_spacing).
		var rat_data: EnemyData = load("%s/gloam_rat.tres" % EnemyFactory.DATA_DIR) as EnemyData
		var swarm_size: int = roundi(rat_data.ai_value(&"swarm_size"))
		var swarm_spacing: float = rat_data.ai_value(&"swarm_spacing")
		for i: int in swarm_size:
			var rat_pid: String = "%s_rat_%d" % [pid, i]
			if GameState.session_kills.has(rat_pid):
				continue
			var rat: EnemyBase = EnemyFactory.create("gloam_rat", rat_pid)
			var offset_x: float = (float(i) - float(swarm_size - 1) * 0.5) * swarm_spacing
			rat.position = marker.position + Vector2(offset_x, -rat.data.body_size.y * 0.5)
			rat.facing = -1 if i % 2 == 0 else 1
			room.add_child(rat)
		return
	var enemy: EnemyBase = EnemyFactory.create(entity_type, pid)
	if enemy != null:
		var body_size: Vector2 = enemy.data.body_size if enemy.data != null else Vector2(16.0, 16.0)
		enemy.position = marker.position - Vector2(0.0, body_size.y * 0.5)
		room.add_child(enemy)


static func spawn_remnant_if_needed(room: Room) -> void:
	if GameState.remnant.is_empty():
		return
	if str(GameState.remnant.get("room_id", "")) != room.room_id:
		return
	for existing: Node in room.get_children():
		if existing is GutteredRemnant:
			return
	var rem: GutteredRemnant = GutteredRemnant.new()
	rem.obol_amount = int(GameState.remnant.get("obol", 0))
	rem.position = Vector2(float(GameState.remnant.get("x", 0.0)), float(GameState.remnant.get("y", 0.0)))
	room.add_child(rem)


static func setup_room_mechanics(room: Room) -> void:
	R1GoldenArt.apply_to_room(room)
	if room.has_tag("rain"):
		for child: Node in room.get_children():
			if child is RainZone:
				return
		var rain: RainZone = RainZone.new()
		rain.name = "RainZone"
		rain.area_bounds = room.bounds if room.bounds.size != Vector2.ZERO else Rect2(0.0, 0.0, 640.0, 352.0)
		rain.drain_rate = RoomManager.tuning.rain_drain_rate if RoomManager.tuning != null else (load(RoomTuning.PATH) as RoomTuning).rain_drain_rate
		room.add_child(rain)


static func _resolve_gate_flag(room: Room, ref: String) -> String:
	var holder: Node = room.get_node_or_null("Generated/Entities")
	if holder != null:
		for child: Node in holder.get_children():
			if child.has_meta(&"ascii_token") and str(child.get_meta(&"ascii_token")) == ref:
				return "%s/%s" % [room.room_id, child.name]
	if ref.contains("/"):
		return ref
	return "%s/%s" % [room.room_id, ref]
