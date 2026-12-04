extends Node
## Loads/unloads room scenes, handles doors, fades and hazard respawn (08 §3.4).
## `setup()` is called once by the scene that owns the Player and the CameraRig (Main, or a test).
## Rooms are looked up by id in res://rooms/<region>/<room_id>.tscn (written by the ASCII importer).
##
## Door transition (03 §9): player frozen -> fade out -> swap room -> player placed at the target door's
## `spawn_position` with the SAME velocity -> player released -> fade in.
## Hazard (03 §4): fade out -> nearest SAFE POINT touched in this room, else the room's entry point -> fade in.
## (Damage is added with the health system in M2.)

signal room_entered(room: Room, door_id: String)
signal player_respawned(position: Vector2)
signal safe_point_touched(position: Vector2)
signal _fade_finished

const ROOMS_ROOT: String = "res://rooms"
## Folders under ROOMS_ROOT that hold sources, not scenes.
const SKIPPED_DIRS: PackedStringArray = ["ascii"]

var tuning: RoomTuning
var current_room: Room = null
## True while a door transition or a respawn is running (doors and hazards are ignored meanwhile).
var transitioning: bool = false
## Where the player entered the current room (door arrival or `P`); the fallback respawn point.
var entry_position: Vector2 = Vector2.ZERO
## Safe points touched in the current room (global positions); reset on every room load.
var touched_safe_points: Array[Vector2] = []
var fade_alpha: float:
	get:
		return _fade_rect.color.a

var _world: Node = null
var _player: Player = null
var _camera: CameraRig = null
var _fade_rect: ColorRect
var _fading: bool = false
var _fade_to: float = 0.0
var _fade_rate: float = 0.0 ## alpha per second
## Bumped by teardown(): transitions that were running at that moment stop at their next await.
var _epoch: int = 0
var _paths: Dictionary[String, String] = {}
## When entering a `boss`-tagged room, records the non-boss door arrival outside so death places Remnant there (03 §6).
var last_non_boss_entry: Dictionary = {}


func _ready() -> void:
	tuning = load(RoomTuning.PATH) as RoomTuning
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade_rect)
	set_physics_process(false)


func setup(world: Node, player: Player, camera: CameraRig) -> void:
	_world = world
	_player = player
	_camera = camera
	if _player.get_parent() == null:
		_world.add_child(_player)
	if not _player.death_sequence_finished.is_connected(_on_player_death_finished):
		_player.death_sequence_finished.connect(_on_player_death_finished)
	set_physics_process(true)


## Frees the current room and forgets the world (used by tests and when returning to a menu).
func teardown() -> void:
	Hitstop.clear()
	if current_room != null:
		if current_room.get_parent() != null:
			current_room.get_parent().remove_child(current_room)
		current_room.free()
		current_room = null
	if _player != null:
		if _player.death_sequence_finished.is_connected(_on_player_death_finished):
			_player.death_sequence_finished.disconnect(_on_player_death_finished)
		_set_player_active(true)
	_world = null
	_player = null
	_camera = null
	transitioning = false
	touched_safe_points.clear()
	last_non_boss_entry.clear()
	_epoch += 1
	_fading = false
	_fade_rect.color.a = 0.0
	_fade_finished.emit() # let any running transition resume and notice the new epoch
	set_physics_process(false)
	GameState.reset_combat_state()


## Scene path of a room id, or "" when no such room exists.
func find_room_path(room_id: String) -> String:
	if _paths.is_empty():
		_scan_rooms()
	return _paths.get(room_id, "")


func rescan_rooms() -> void:
	_paths.clear()


## All known room ids, sorted.
func list_room_ids() -> PackedStringArray:
	if _paths.is_empty():
		_scan_rooms()
	var ids: PackedStringArray = PackedStringArray(_paths.keys())
	ids.sort()
	return ids


## Door ids (L/R/U/D) of a room, read from its scene without entering it.
func list_door_ids(room_id: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var path: String = find_room_path(room_id)
	var scene: PackedScene = load(path) as PackedScene if path != "" else null
	if scene == null:
		return out
	var room: Room = scene.instantiate() as Room
	for door: Door in room.get_doors():
		out.append(door.door_id)
	room.free()
	return out


## Loads a room without fading and puts the player at door `door_id` or, when empty, at the room's `P` spawn.
func start(room_id: String, door_id: String = "") -> bool:
	if _player == null or not _load_room(room_id):
		return false
	_place_player(door_id, false)
	room_entered.emit(current_room, door_id)
	return true


## Starts gameplay at the saved Votive Altar (`GameState.respawn`), or `fallback_room` when unset.
func start_at_respawn(fallback_room: String = "t_soulslike") -> bool:
	if _player == null:
		return false
	var target_room: String = str(GameState.respawn.get("room_id", ""))
	var target_altar: String = str(GameState.respawn.get("altar_id", ""))
	if target_room != "" and _load_room(target_room):
		_place_player_at_altar_or_entry(target_altar)
		return true
	return start(fallback_room, "")


## Fast-travels via Funeral Barge between R1 Canal Steps and Lychgate hub (04 §6).
func travel_to_barge(target_room_id: String, instant: bool = false) -> void:
	if transitioning or _player == null or find_room_path(target_room_id) == "":
		return
	if instant:
		if _load_room(target_room_id):
			_place_player_at_barge()
			room_entered.emit(current_room, "")
		return
	Hitstop.clear()
	transitioning = true
	var epoch: int = _epoch
	_set_player_active(false)
	await _fade(1.0, maxf(tuning.fade_out_time, 0.35))
	if epoch != _epoch:
		return
	_load_room(target_room_id)
	_place_player_at_barge()
	_set_player_active(true)
	room_entered.emit(current_room, "")
	await _fade(0.0, maxf(tuning.fade_in_time, 0.35))
	if epoch != _epoch:
		return
	transitioning = false


func _place_player_at_barge() -> void:
	if current_room == null or _player == null:
		return
	for child: Node in current_room.get_children():
		if child is FuneralBarge:
			var barge: FuneralBarge = child as FuneralBarge
			var pos: Vector2 = barge.get_arrival_position()
			entry_position = pos
			_player.teleport(pos, false)
			_camera.follow(_player, _room_bounds())
			return
	_place_player("", false)


## Door transition (see header). Fire and forget; `room_entered` fires when the player is placed.
func enter(room_id: String, door_id: String) -> void:
	if transitioning or _player == null:
		return
	if find_room_path(room_id) == "":
		push_error("RoomManager.enter: unknown room '%s'" % room_id)
		return
	Hitstop.clear()
	transitioning = true
	Sfx.play(&"door")
	var epoch: int = _epoch
	var prev_room_id: String = current_room.room_id if current_room != null else ""
	var prev_is_boss: bool = current_room != null and current_room.has_tag("boss")
	var prev_exit_pos: Vector2 = _find_exit_spawn_for(room_id, door_id)
	_set_player_active(false)
	await _fade(1.0, tuning.fade_out_time)
	if epoch != _epoch:
		return
	_load_room(room_id)
	if current_room.has_tag("boss"):
		if not prev_is_boss and prev_room_id != "":
			last_non_boss_entry = {"room_id": prev_room_id, "x": prev_exit_pos.x, "y": prev_exit_pos.y}
	else:
		last_non_boss_entry.clear()
	_place_player(door_id, true)
	_set_player_active(true)
	room_entered.emit(current_room, door_id)
	await _fade(0.0, tuning.fade_in_time)
	if epoch == _epoch:
		transitioning = false


## Hazard respawn (see header).
func respawn_player() -> void:
	if transitioning or _player == null or current_room == null:
		return
	Hitstop.clear()
	transitioning = true
	var epoch: int = _epoch
	_set_player_active(false)
	await _fade(1.0, tuning.hazard_fade_out_time)
	if epoch != _epoch:
		return
	var target: Vector2 = respawn_position(_player.global_position)
	_player.teleport(target, false)
	_camera.follow(_player, _room_bounds())
	await get_tree().create_timer(tuning.hazard_hold_time, true, true).timeout
	if epoch != _epoch:
		return
	_set_player_active(true)
	player_respawned.emit(target)
	await _fade(0.0, tuning.hazard_fade_in_time)
	if epoch == _epoch:
		transitioning = false


## Death respawn (03 §6): lose Obols -> spawn Guttered Remnant (boss outside door / hazard safe point / death spot),
## restore Wax & clear Flame (cap 66), respawn at rested Votive Altar (or current room entry if none).
func respawn_after_death() -> void:
	if transitioning or _player == null or current_room == null:
		return
	Hitstop.clear()
	transitioning = true
	var epoch: int = _epoch
	var death_room: Room = current_room
	var rem_pos_info: Dictionary = _compute_remnant_location(death_room)
	_set_player_active(false)
	await _fade(1.0, tuning.fade_out_time)
	if epoch != _epoch:
		return
	GameState.deaths += 1
	var lost_obol: int = GameState.obol
	GameState.set_obol(0)
	rem_pos_info["obol"] = lost_obol
	GameState.session_kills.clear()
	GameState.set_wax(GameState.wax_max)
	GameState.set_flame(0)
	var target_room_id: String = str(GameState.respawn.get("room_id", ""))
	var target_altar_id: String = str(GameState.respawn.get("altar_id", ""))
	if target_room_id == "" or find_room_path(target_room_id) == "":
		target_room_id = death_room.room_id
		target_altar_id = ""
	# Load room & move player to the Altar BEFORE spawning Remnant so an in-room death doesn't
	# overlap and auto-collect the Remnant before teleport completes.
	GameState.clear_remnant()
	_load_room(target_room_id)
	_place_player_at_altar_or_entry(target_altar_id)
	GameState.set_remnant(rem_pos_info)
	EntityFactory.spawn_remnant_if_needed(current_room)
	if SaveSystem.has_save(GameState.active_slot):
		SaveSystem.save_slot()
	_set_player_active(true)
	room_entered.emit(current_room, "")
	await _fade(0.0, tuning.fade_in_time)
	if epoch == _epoch:
		transitioning = false


func _compute_remnant_location(death_room: Room) -> Dictionary:
	if death_room.has_tag("boss") and not last_non_boss_entry.is_empty():
		return last_non_boss_entry.duplicate()
	var pos: Vector2 = _player.last_death_pos
	if _player.last_death_was_hazard:
		pos = respawn_position(pos)
	return {"room_id": death_room.room_id, "x": pos.x, "y": pos.y}


func _find_exit_spawn_for(next_room_id: String, next_door_id: String) -> Vector2:
	if current_room == null:
		return Vector2.ZERO
	for door: Door in current_room.get_doors():
		if door.target_room_id == next_room_id and door.target_door_id == next_door_id:
			return current_room.to_global(door.spawn_position)
	return entry_position


func _place_player_at_altar_or_entry(altar_id: String) -> void:
	if altar_id != "" and current_room != null:
		for node: Node in current_room.get_children():
			if node is VotiveAltar and (node as VotiveAltar).altar_id == altar_id:
				var pos: Vector2 = (node as VotiveAltar).get_respawn_position()
				entry_position = pos
				_player.teleport(pos, false)
				_camera.follow(_player, _room_bounds())
				return
	_place_player("", false)


## Nearest touched safe point to `from`, else the room entry point.
func respawn_position(from: Vector2) -> Vector2:
	var best: Vector2 = entry_position
	var best_dist: float = INF
	for p: Vector2 in touched_safe_points:
		var d: float = from.distance_squared_to(p)
		if d < best_dist:
			best_dist = d
			best = p
	return best


func _physics_process(delta: float) -> void:
	_advance_fade(delta)
	if transitioning or current_room == null or _player == null or _player.state_name == &"dead":
		return
	if _check_doors_and_bounds():
		return
	var radius_sq: float = tuning.safe_point_touch_radius * tuning.safe_point_touch_radius
	for node: Node in get_tree().get_nodes_in_group(&"safe_point"):
		var safe: SafePoint = node as SafePoint
		if safe == null or not current_room.is_ancestor_of(safe):
			continue
		var p: Vector2 = safe.global_position
		if _player.global_position.distance_squared_to(p) <= radius_sq and not touched_safe_points.has(p):
			touched_safe_points.append(p)
			safe_point_touched.emit(p)


## Doors and bounds are also polled: a door touched while a transition was running is ignored by its signal,
## and the player would otherwise stand in the open wall gap and walk out of the room.
## Returns true when this started a transition.
func _check_doors_and_bounds() -> bool:
	for door: Door in current_room.get_doors():
		if door.target_room_id != "" and door.overlaps_body(_player):
			enter(door.target_room_id, door.target_door_id)
			return true
	if not _room_bounds().grow(tuning.out_of_bounds_margin).has_point(_player.global_position):
		push_warning("RoomManager: player left room '%s' (at %s); respawning" % [current_room.room_id, _player.global_position])
		respawn_player()
		return true
	return false


func _load_room(room_id: String) -> bool:
	var path: String = find_room_path(room_id)
	var scene: PackedScene = load(path) as PackedScene if path != "" else null
	if scene == null:
		push_error("RoomManager: cannot load room '%s'" % room_id)
		return false
	if current_room != null:
		_world.remove_child(current_room) # leave the tree now so the old tiles cannot collide with the new room
		current_room.queue_free()
	current_room = scene.instantiate() as Room
	_world.add_child(current_room)
	_world.move_child(current_room, 0) # below the player and the camera
	GameState.mark_room_visited(room_id)
	touched_safe_points.clear()
	for door: Door in current_room.get_doors():
		door.player_entered.connect(_on_door_entered)
	for hazard: Hazard in current_room.get_hazards():
		hazard.player_touched.connect(_on_hazard_touched)
	return true


func _place_player(door_id: String, keep_velocity: bool) -> void:
	var door: Door = current_room.get_door(door_id) if door_id != "" else null
	var position: Vector2
	var face: int = 0
	if door != null:
		position = current_room.to_global(door.spawn_position)
		face = 1 if door.door_id == "L" else (-1 if door.door_id == "R" else 0)
	else:
		var spawn: Vector2 = current_room.get_player_spawn()
		if spawn == Vector2.INF:
			push_warning("RoomManager: room '%s' has no P spawn; using its centre" % current_room.room_id)
			spawn = current_room.bounds.get_center()
		position = current_room.to_global(spawn)
	entry_position = position
	_player.teleport(position, keep_velocity, face)
	if keep_velocity and door != null and door.door_id == "D" and _player.velocity.y > -240.0:
		_player.velocity.y = -240.0 # upward pop out of a floor door so Taper clears the opening
	_camera.follow(_player, _room_bounds())


func _room_bounds() -> Rect2:
	return Rect2(current_room.to_global(current_room.bounds.position), current_room.bounds.size)


func _on_door_entered(door: Door) -> void:
	enter(door.target_room_id, door.target_door_id)


func _on_hazard_touched(hazard: Hazard) -> void:
	if transitioning or _player == null or _player.state_name == &"dead":
		return
	var fatal: bool = _player.apply_hazard_damage(hazard)
	if not fatal:
		respawn_player()


func _on_player_death_finished() -> void:
	respawn_after_death()


## Moves the black overlay to `to_alpha` in `time` seconds (physics time) and returns when it got there.
func _fade(to_alpha: float, time: float) -> void:
	if time <= 0.0:
		_fade_rect.color.a = to_alpha
		return
	_fade_to = to_alpha
	_fade_rate = absf(to_alpha - _fade_rect.color.a) / time
	_fading = true
	await _fade_finished


func _advance_fade(delta: float) -> void:
	if not _fading:
		return
	_fade_rect.color.a = move_toward(_fade_rect.color.a, _fade_to, _fade_rate * delta)
	if is_equal_approx(_fade_rect.color.a, _fade_to):
		_fade_rect.color.a = _fade_to
		_fading = false
		_fade_finished.emit()


func _scan_rooms() -> void:
	var root: DirAccess = DirAccess.open(ROOMS_ROOT)
	if root == null:
		return
	for region: String in root.get_directories():
		if SKIPPED_DIRS.has(region):
			continue
		var dir: DirAccess = DirAccess.open("%s/%s" % [ROOMS_ROOT, region])
		if dir == null:
			continue
		for file: String in dir.get_files():
			var scene_file: String = file.trim_suffix(".remap") # exported builds list "x.tscn.remap"
			if scene_file.ends_with(".tscn"):
				_paths[scene_file.get_basename()] = "%s/%s/%s" % [ROOMS_ROOT, region, scene_file]


## Toggles the player during transitions. Any running hitstop is released first: Hitstop restores the
## process_mode it recorded when it froze a node, which would otherwise undo (or re-apply) this change.
func _set_player_active(is_active: bool) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	Hitstop.clear()
	_player.process_mode = Node.PROCESS_MODE_INHERIT if is_active else Node.PROCESS_MODE_DISABLED
