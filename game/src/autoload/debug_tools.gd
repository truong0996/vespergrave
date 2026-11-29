extends Node
## Debug keys and command-line hooks (08 §7). Only active in debug builds.
## Command-line hooks are parsed here; other systems read the public fields below
## (e.g. RoomManager reads start_room/start_door, GameState reads grant) as they get implemented.
## Debug keys: F4 = toggle all abilities (F1/F3/F9 come in later M1 tasks).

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


func _ready() -> void:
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
	set_physics_process(quit_after_frames >= 0)


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F4:
		toggle_all_abilities()


## F4 (08 §7): grant every ability, or take them all away if the player already has them all.
func toggle_all_abilities() -> void:
	if GameState.has_all_abilities():
		GameState.clear_abilities()
	else:
		GameState.grant_all_abilities()
	print("[DebugTools] abilities: ", GameState.abilities)


func _physics_process(_delta: float) -> void:
	_frames += 1
	if _frames >= quit_after_frames:
		get_tree().quit()
