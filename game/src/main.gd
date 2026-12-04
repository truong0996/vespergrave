extends Node2D
## Entry scene: opens TitleMenu (Continue / New Game / 3 slots), or enters `--room=` directly.
## Debug: `-- --room=<room_id> [--door=<L|R|U|D>] [--grant=all]` (08 §7).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

## Room entered on New Game or fallback when no `--room=` is given.
@export var default_room: String = "r0_01"

var _player: Player = null
var _camera: CameraRig = null
var _hud: CombatHud = null
var _pause_menu: PauseMenu = null
var _map_overlay: MapOverlay = null
var _title_menu: TitleMenu = null


func _ready() -> void:
	if DebugTools.start_room != "":
		_start_world(DebugTools.start_room, DebugTools.start_door, false)
	else:
		_show_title_menu()


## F11 or Alt+Enter toggles borderless-style fullscreen in every build (the launch flag `--fullscreen` also works).
func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


static func toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var full: bool = DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _show_title_menu() -> void:
	GameState.track_play_time = false
	_teardown_world()
	Music.play(&"title")
	if _title_menu == null:
		_title_menu = TitleMenu.new()
		_title_menu.start_requested.connect(_on_title_start_requested)
		add_child(_title_menu)
	_title_menu.visible = true
	_title_menu.refresh()


func _on_title_start_requested(_slot: int, _is_new: bool) -> void:
	if _title_menu != null:
		_title_menu.visible = false
	_start_world("", "", true)


func _start_world(room_id: String, door_id: String, use_respawn: bool) -> void:
	_teardown_world()
	_player = PLAYER_SCENE.instantiate() as Player
	add_child(_player)
	_camera = CameraRig.new()
	add_child(_camera)
	_hud = CombatHud.new()
	add_child(_hud)
	_pause_menu = PauseMenu.new()
	_pause_menu.return_to_title_requested.connect(_show_title_menu)
	add_child(_pause_menu)
	_map_overlay = MapOverlay.new()
	add_child(_map_overlay)
	RoomManager.setup(self, _player, _camera)
	if use_respawn:
		RoomManager.start_at_respawn(default_room)
	elif not RoomManager.start(room_id, door_id):
		push_error("Main: cannot start in room '%s'" % room_id)
		RoomManager.start(default_room)
	if DebugTools.start_room != "":
		GameState.apply_debug_start_args()
	_hud.refresh()
	GameState.track_play_time = true


func _teardown_world() -> void:
	RoomManager.teardown()
	if _player != null:
		_player.queue_free()
		_player = null
	if _camera != null:
		_camera.queue_free()
		_camera = null
	if _hud != null:
		_hud.queue_free()
		_hud = null
	if _pause_menu != null:
		_pause_menu.queue_free()
		_pause_menu = null
	if _map_overlay != null:
		_map_overlay.queue_free()
		_map_overlay = null
