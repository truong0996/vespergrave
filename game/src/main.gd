extends Node2D
## Entry scene: builds the player + camera and hands them to RoomManager, then enters the start room.
## Debug: `-- --room=<room_id> [--door=<L|R|U|D>] [--grant=all]` (08 §7).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

## Room entered when no `--room=` is given.
@export var default_room: String = "t_flat"


func _ready() -> void:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	add_child(player)
	var camera: CameraRig = CameraRig.new()
	add_child(camera)
	var hud: CombatHud = CombatHud.new()
	add_child(hud)
	RoomManager.setup(self, player, camera)
	var room_id: String = DebugTools.start_room if DebugTools.start_room != "" else default_room
	if not RoomManager.start(room_id, DebugTools.start_door):
		push_error("Main: cannot start in room '%s'" % room_id)
		RoomManager.start(default_room)
