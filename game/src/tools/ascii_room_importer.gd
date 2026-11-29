class_name AsciiRoomImporter
extends SceneTree
## Headless ASCII -> room scene importer (08 §6).
##   godot --headless --path game -s res://src/tools/ascii_room_importer.gd -- [src_dir] [out_root]
## Defaults: src_dir = res://rooms/ascii, out_root = res://rooms. Writes <out_root>/<region>/<room_id>.tscn.
## Re-importing replaces ONLY the `Generated` child and the Room header properties; nodes added by hand
## beside `Generated` are kept. Exit code 1 if any source file is invalid.

const DEFAULT_SRC: String = "res://rooms/ascii"
const DEFAULT_OUT: String = "res://rooms"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var src_dir: String = args[0] if args.size() > 0 else DEFAULT_SRC
	var out_root: String = args[1] if args.size() > 1 else DEFAULT_OUT
	var result: Dictionary = import_dir(src_dir, out_root)
	for path: String in result["written"]:
		print("[importer] wrote ", path)
	for message: String in result["errors"]:
		printerr("[importer] ERROR ", message)
	print("[importer] %d room(s) written, %d error(s)" % [result["written"].size(), result["errors"].size()])
	quit(1 if not result["errors"].is_empty() else 0)


## -> {"written": PackedStringArray, "errors": PackedStringArray}
static func import_dir(src_dir: String, out_root: String) -> Dictionary:
	var written: PackedStringArray = PackedStringArray()
	var errors: PackedStringArray = PackedStringArray()
	var files: PackedStringArray = list_ascii_files(src_dir)
	if files.is_empty():
		errors.append("no .txt files under %s" % src_dir)
	for file: String in files:
		var one: Dictionary = import_file(file, out_root)
		if one["errors"].is_empty():
			written.append(str(one["path"]))
		else:
			for message: String in one["errors"]:
				errors.append("%s: %s" % [file, message])
	return {"written": written, "errors": errors}


## -> {"path": String (written scene, "" on failure), "errors": PackedStringArray}
static func import_file(src_path: String, out_root: String) -> Dictionary:
	if not FileAccess.file_exists(src_path):
		return {"path": "", "errors": PackedStringArray(["file not found"])}
	var ascii: AsciiRoom = AsciiRoom.parse(FileAccess.get_file_as_string(src_path))
	if not ascii.is_valid():
		return {"path": "", "errors": ascii.errors}
	var out_path: String = "%s/%s/%s.tscn" % [out_root, ascii.region_id, ascii.room_id]
	var err: Error = write_scene(ascii, out_path)
	if err != OK:
		return {"path": "", "errors": PackedStringArray(["could not save %s (error %d)" % [out_path, err]])}
	return {"path": out_path, "errors": PackedStringArray()}


## Creates the scene, or updates an existing one in place (see class doc).
static func write_scene(ascii: AsciiRoom, out_path: String) -> Error:
	var fresh: Room = RoomBuilder.build(ascii)
	var root: Room = fresh
	if FileAccess.file_exists(out_path):
		var old_scene: PackedScene = ResourceLoader.load(out_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var old_root: Room = old_scene.instantiate() as Room if old_scene != null else null
		if old_root != null:
			var old_generated: Node = old_root.get_node_or_null("Generated")
			if old_generated != null:
				old_root.remove_child(old_generated)
				old_generated.free()
			var generated: Node = fresh.get_node("Generated")
			fresh.remove_child(generated)
			RoomBuilder.own_all(generated, null) # drop the owner `fresh` so the reparent is consistent
			old_root.add_child(generated)
			old_root.move_child(generated, 0)
			RoomBuilder.own_all(generated, old_root)
			old_root.room_id = fresh.room_id
			old_root.region_id = fresh.region_id
			old_root.room_name = fresh.room_name
			old_root.tags = fresh.tags
			old_root.bounds = fresh.bounds
			fresh.free()
			root = old_root
	var packed: PackedScene = PackedScene.new()
	var pack_err: Error = packed.pack(root)
	if pack_err != OK:
		root.free()
		return pack_err
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path.get_base_dir()))
	var save_err: Error = ResourceSaver.save(packed, out_path)
	root.free()
	return save_err


static func list_ascii_files(dir_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return out
	for sub: String in dir.get_directories():
		out.append_array(list_ascii_files("%s/%s" % [dir_path, sub]))
	for file: String in dir.get_files():
		if file.ends_with(".txt"):
			out.append("%s/%s" % [dir_path, file])
	out.sort()
	return out
