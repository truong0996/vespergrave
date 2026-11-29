extends Node
## Debug keys and command-line hooks (08 §7). Only active in debug builds.
## Command-line hooks are parsed here; other systems read the public fields below
## (e.g. RoomManager reads start_room/start_door, GameState reads grant) as they get implemented.
## Debug keys: F1 = overlay (state + hitboxes), F3 = teleport menu, F4 = toggle all abilities, F9 = tuning panel.
## F3/F9 pause the tree while open (their layers run in PROCESS_MODE_ALWAYS).

var args: Dictionary = {}
var start_room: String = ""
var start_door: String = ""
var grant: String = ""
var god_mode: bool = false
var input_script_path: String = ""
var screenshot_path: String = ""
## Quit after this many physics frames; -1 = never.
var quit_after_frames: int = -1

var _frames: int = 0
var _screenshot_taken: bool = false
var _capturing: bool = false
var _overlay: DebugOverlay = null
var _teleport_menu: TeleportMenu = null
var _tuning_panel: TuningPanel = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # F3/F9 must still close their (pausing) windows
	set_physics_process(false)
	if not OS.is_debug_build():
		return
	apply_args(CmdlineArgs.parse(OS.get_cmdline_user_args()))
	if not args.is_empty():
		print("[DebugTools] args: ", args)


## Public so tests can feed arguments without a real command line.
func apply_args(parsed: Dictionary) -> void:
	args = parsed
	start_room = str(args.get("room", ""))
	start_door = str(args.get("door", ""))
	grant = str(args.get("grant", ""))
	god_mode = CmdlineArgs.get_flag(args, "god")
	input_script_path = str(args.get("input_script", ""))
	screenshot_path = str(args.get("screenshot", ""))
	quit_after_frames = CmdlineArgs.get_int(args, "quit_after", -1)
	_frames = 0
	_screenshot_taken = false
	_capturing = false
	set_physics_process(quit_after_frames >= 0 or screenshot_path != "")


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F1:
			toggle_overlay()
		KEY_F2:
			god_mode = not god_mode
			print("[DebugTools] god_mode: ", god_mode)
		KEY_F3:
			_get_teleport_menu().toggle()
		KEY_F4:
			toggle_all_abilities()
		KEY_F5:
			GameState.add_obol(1000)
			GameState.set_flame(GameState.flame_cap)
			print("[DebugTools] obol=%d flame=%d" % [GameState.obol, GameState.flame])
		KEY_F7:
			reset_current_room_flags()
		KEY_F9:
			_get_tuning_panel().toggle()


## F1 (08 §7): player state text + outlines of the player body, hazards and doors.
func toggle_overlay() -> bool:
	if _overlay == null:
		_overlay = DebugOverlay.new()
		add_child(_overlay)
		return true
	_overlay.queue_free()
	_overlay = null
	return false


func _get_teleport_menu() -> TeleportMenu:
	if _teleport_menu == null:
		_teleport_menu = TeleportMenu.new()
		add_child(_teleport_menu)
	return _teleport_menu


func _get_tuning_panel() -> TuningPanel:
	if _tuning_panel == null:
		_tuning_panel = TuningPanel.new()
		add_child(_tuning_panel)
		_tuning_panel.set_resources({
			"player": load(PlayerTuning.PATH) as Resource,
			"combat": load(CombatTuning.PATH) as Resource,
			"camera": load(CameraRig.TUNING_PATH) as Resource,
			"room": load(RoomTuning.PATH) as Resource,
		})
	return _tuning_panel


## F7 (08 §7): clear persistent flags and session kills belonging to the current room, then reload it.
func reset_current_room_flags() -> void:
	if RoomManager.current_room == null:
		return
	var rid: String = RoomManager.current_room.room_id
	var prefix: String = rid + "/"
	for key: String in GameState.flags.keys():
		if key.begins_with(prefix):
			GameState.flags.erase(key)
	for key: String in GameState.session_kills.keys():
		if key.begins_with(prefix):
			GameState.session_kills.erase(key)
	RoomManager.start(rid)
	print("[DebugTools] reset flags for ", rid)


## F4 (08 §7): grant every ability, or take them all away if the player already has them all.
func toggle_all_abilities() -> void:
	if GameState.has_all_abilities():
		GameState.clear_abilities()
	else:
		GameState.grant_all_abilities()
	print("[DebugTools] abilities: ", GameState.abilities)


func _physics_process(_delta: float) -> void:
	if _capturing:
		return
	_frames += 1
	var target_frame: int = quit_after_frames if quit_after_frames >= 0 else 15
	if _frames < target_frame:
		return
	if screenshot_path != "" and not _screenshot_taken:
		_capture_screenshot_then_quit()
		return
	if quit_after_frames >= 0:
		get_tree().quit()


func _capture_screenshot_then_quit() -> void:
	_capturing = true
	await RenderingServer.frame_post_draw
	var vp: Viewport = get_viewport()
	var tex: ViewportTexture = vp.get_texture() if vp != null else null
	var img: Image = tex.get_image() if tex != null else null
	if img != null and not img.is_empty():
		var out_path: String = screenshot_path
		if out_path.begins_with("res://") or out_path.begins_with("user://"):
			out_path = ProjectSettings.globalize_path(out_path)
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		var err: Error = img.save_png(out_path)
		if err == OK:
			print("[DebugTools] saved screenshot: ", out_path)
		else:
			push_warning("[DebugTools] failed to save screenshot %s (err=%d)" % [out_path, err])
	else:
		print("[DebugTools] screenshot skipped (no renderer)")
	_screenshot_taken = true
	_capturing = false
	if quit_after_frames >= 0:
		get_tree().quit()
	else:
		set_physics_process(false)
