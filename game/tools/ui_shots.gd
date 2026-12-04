extends Node
## Dev tool (M6-4): renders every menu in EN and VI and saves PNGs, to review UI without playing.
##   godot --path game --resolution 1280x720 res://tools/ui_shots.tscn -- --out=/abs/dir
## Output: <out>/<lang>_<menu>.png  (title, pause, settings, shop, sigil, map, dialogue)

const LANGS: PackedStringArray = ["en", "vi"]
const WARMUP_FRAMES: int = 6

var _out_dir: String = "user://ui_shots"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_run.call_deferred()


func _run() -> void:
	GameState.set_wax(3)
	GameState.set_flame(70)
	GameState.add_obol(120)
	# Map sample: R0 + R1 owned and every room walked (worst case for the canvas size).
	GameState.grant_region_map("r0")
	GameState.grant_region_map("r1")
	for room_id: String in MapLayout.CELLS.keys():
		GameState.mark_room_visited(room_id)
	for lang: String in LANGS:
		SettingsConfig.set_language(lang)
		await _shot(lang, "title", TitleMenu.new(), "", [])
		await _shot(lang, "pause", PauseMenu.new(), "open", [])
		await _shot(lang, "settings", SettingsMenu.new(), "open_menu", [])
		await _shot(lang, "shop", ShopMenu.new(), "open_shop", ["npc_scribe"])
		await _shot(lang, "sigil", SigilMenu.new(), "open_menu", [])
		await _shot(lang, "map", MapOverlay.new(), "open_map", [])
		await _shot(lang, "dialogue", DialogueBox.new(), "open_dialogue",
				["npc_sexton", "NPC_SEXTON_NAME", PackedStringArray(["NPC_SEXTON_GREET_1", "NPC_SEXTON_GREET_2"]), false])
	get_tree().quit()


func _shot(lang: String, shot_name: String, node: Node, method: String, args: Array) -> void:
	var holder: CanvasLayer = CanvasLayer.new()
	holder.layer = -10
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color("#1c2230")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(backdrop)
	add_child(holder)
	add_child(node)
	if method != "":
		node.callv(method, args)
	for i: int in WARMUP_FRAMES:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = "%s/%s_%s.png" % [_out_dir, lang, shot_name]
	img.save_png(path)
	print("saved ", path)
	get_tree().paused = false
	node.queue_free()
	holder.queue_free()
	await get_tree().process_frame
