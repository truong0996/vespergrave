class_name Door
extends Area2D
## Edge door of a room (`L R U D` in the ASCII). Data only for now; RoomManager implements the
## transition (M1 "chuyển phòng qua cửa cạnh"). Collision: layer interactable, mask player_body.

## Edge letter: L, R, U or D.
@export var door_id: String = ""
@export var target_room_id: String = ""
@export var target_door_id: String = ""
## Where the player appears when ARRIVING through this door (room-local, player origin = box centre).
@export var spawn_position: Vector2 = Vector2.ZERO
