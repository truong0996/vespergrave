extends Node
## JSON save/load in user://save_<slot>.json (08 §4). Supports 3 slots and version migration.

const SAVE_VERSION: int = 1
const SLOT_COUNT: int = 3

## Override in unit tests so tests never touch real user:// saves.
var save_dir: String = "user://"


func save_path(slot: int) -> String:
	var clamped: int = clampi(slot, 1, SLOT_COUNT)
	var base: String = save_dir
	if not base.ends_with("/") and not base.ends_with("://"):
		base += "/"
	return "%ssave_%d.json" % [base, clamped]


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(save_path(slot))


func delete_slot(slot: int) -> Error:
	var path: String = save_path(slot)
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func build_save_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(true, false) + "Z", # 08 §4: ISO 8601 UTC
		"play_time_sec": int(round(GameState.play_time_sec)),
		"player": {
			"wax_max": GameState.wax_max,
			"thread_count": GameState.thread_count,
			"pricket_level": GameState.pricket_level,
			"abilities": Array(GameState.abilities),
			"spells": GameState.spells.duplicate(true),
			"wax_shards": GameState.wax_shards,
			"inches": GameState.inches,
			"sigils_owned": Array(GameState.sigils_owned),
			"sigils_equipped": Array(GameState.sigils_equipped),
			"obol": GameState.obol,
			"flame": GameState.flame,
			"soul": GameState.soul,
		},
		"respawn": GameState.respawn.duplicate(true),
		"remnant": GameState.remnant.duplicate(true),
		"flags": GameState.flags.duplicate(true),
		"map": GameState.map_data.duplicate(true),
		"stats": {
			"deaths": GameState.deaths,
		},
	}


func save_slot(slot: int = -1) -> Error:
	var target: int = GameState.active_slot if slot <= 0 else slot
	GameState.active_slot = clampi(target, 1, SLOT_COUNT)
	var path: String = save_path(GameState.active_slot)
	_ensure_dir(path.get_base_dir())
	# Write to a temp file, then swap it in, so a crash mid-write never leaves a truncated save.
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(build_save_dict(), "\t"))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(path))


func read_raw_slot(slot: int) -> Dictionary:
	var path: String = save_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	return migrate(parsed as Dictionary)


func load_slot(slot: int) -> bool:
	var data: Dictionary = read_raw_slot(slot)
	if data.is_empty():
		return false
	apply_save_dict(data, slot)
	return true


func apply_save_dict(data: Dictionary, slot: int = 1) -> void:
	GameState.active_slot = clampi(slot, 1, SLOT_COUNT)
	GameState.play_time_sec = float(data.get("play_time_sec", 0))
	var p: Dictionary = data.get("player", {}) as Dictionary
	GameState.wax_max = maxi(int(p.get("wax_max", GameState.progression.start_wax_max)), 1)
	GameState.wax = GameState.wax_max
	GameState.flame = maxi(int(p.get("flame", 0)), 0)
	GameState.soul = clampi(int(p.get("soul", 0)), 0, GameState.soul_max())
	GameState.thread_count = int(p.get("thread_count", 0))
	GameState.pricket_level = int(p.get("pricket_level", 0))
	GameState.abilities = PackedStringArray(p.get("abilities", []))
	GameState.abilities_changed.emit()
	var loaded_spells: Variant = p.get("spells", {})
	GameState.spells = (loaded_spells as Dictionary).duplicate(true) if loaded_spells is Dictionary else {}
	GameState.wax_shards = int(p.get("wax_shards", 0))
	GameState.inches = int(p.get("inches", GameState.progression.start_inches))
	GameState.sigils_owned = PackedStringArray(p.get("sigils_owned", []))
	GameState.sigils_equipped = PackedStringArray(p.get("sigils_equipped", []))
	GameState.obol = maxi(int(p.get("obol", 0)), 0)

	var resp: Variant = data.get("respawn", {})
	GameState.respawn = (resp as Dictionary).duplicate(true) if resp is Dictionary else {}
	var rem: Variant = data.get("remnant", {})
	GameState.remnant = (rem as Dictionary).duplicate(true) if rem is Dictionary else {}
	var fl: Variant = data.get("flags", {})
	GameState.flags = (fl as Dictionary).duplicate(true) if fl is Dictionary else {}
	var mp: Variant = data.get("map", {})
	GameState.map_data = (mp as Dictionary).duplicate(true) if mp is Dictionary else {"regions_owned": [], "rooms_visited": [], "pins": []}
	var stats: Dictionary = data.get("stats", {}) as Dictionary
	GameState.deaths = int(stats.get("deaths", 0))
	GameState.session_kills.clear()
	GameState.refresh_flame_cap()
	EventBus.wax_changed.emit(GameState.wax, GameState.wax_max)
	EventBus.flame_changed.emit(GameState.flame, GameState.flame_cap)
	EventBus.soul_changed.emit(GameState.soul, GameState.soul_max())
	EventBus.obol_changed.emit(GameState.obol)
	EventBus.remnant_changed.emit(GameState.remnant)


func migrate(data: Dictionary) -> Dictionary:
	var out: Dictionary = data.duplicate(true)
	var ver: int = int(out.get("version", 0))
	if ver < 1:
		out["version"] = 1
		if not out.has("stats"):
			out["stats"] = {"deaths": 0}
		if not out.has("map"):
			out["map"] = {"regions_owned": [], "rooms_visited": [], "pins": []}
		if not out.has("remnant"):
			out["remnant"] = {}
		if not out.has("respawn"):
			out["respawn"] = {}
		if not out.has("flags"):
			out["flags"] = {}
	return out


func get_slot_summary(slot: int) -> Dictionary:
	var data: Dictionary = read_raw_slot(slot)
	if data.is_empty():
		return {"slot": slot, "exists": false}
	var p: Dictionary = data.get("player", {}) as Dictionary
	var resp: Dictionary = data.get("respawn", {}) as Dictionary
	var stats: Dictionary = data.get("stats", {}) as Dictionary
	return {
		"slot": slot,
		"exists": true,
		"saved_at": str(data.get("saved_at", "")),
		"play_time_sec": int(data.get("play_time_sec", 0)),
		"room_id": str(resp.get("room_id", "")),
		"obol": int(p.get("obol", 0)),
		"wax_max": int(p.get("wax_max", 5)),
		"deaths": int(stats.get("deaths", 0)),
	}


func list_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: int in range(1, SLOT_COUNT + 1):
		out.append(get_slot_summary(s))
	return out


func most_recent_slot() -> int:
	var best_slot: int = 0
	var best_time: String = ""
	for s: int in range(1, SLOT_COUNT + 1):
		var summary: Dictionary = get_slot_summary(s)
		if not bool(summary.get("exists", false)):
			continue
		var ts: String = str(summary.get("saved_at", ""))
		if best_slot == 0 or ts >= best_time:
			best_time = ts
			best_slot = s
	return best_slot


func _ensure_dir(dir_path: String) -> void:
	if dir_path == "" or dir_path == "user:" or dir_path == "user://":
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
