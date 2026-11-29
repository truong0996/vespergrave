class_name Door
extends Area2D
## Edge door of a room (`L R U D` in the ASCII). Emits `player_entered`; RoomManager performs the transition.
## Collision: layer interactable, mask player_body. Must not reference `Player` (the importer builds doors headless).

signal player_entered(door: Door)

## Edge letter: L, R, U or D.
@export var door_id: String = ""
@export var target_room_id: String = ""
@export var target_door_id: String = ""
## Where the player appears when ARRIVING through this door (room-local, player origin = box centre).
@export var spawn_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		player_entered.emit(self)
