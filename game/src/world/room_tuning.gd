class_name RoomTuning
extends Resource
## Room transition / respawn numbers (03 §9 "Chuyển phòng: fade đen 0.25 s, giữ vận tốc"; 03 §4 hazard -> safe point).
## Source of truth at runtime: data/tuning/room_tuning.tres.

const PATH: String = "res://data/tuning/room_tuning.tres"

@export_group("Door transition")
## Fade to black before the old room is replaced (seconds). Out + in = 0.25 s total (03 §9).
@export var fade_out_time: float = 0.125
## Fade back in once the player stands at the target door.
@export var fade_in_time: float = 0.125

@export_group("Hazard respawn")
@export var hazard_fade_out_time: float = 0.2
## Black screen time before the player reappears.
@export var hazard_hold_time: float = 0.1
@export var hazard_fade_in_time: float = 0.2

@export_group("Out of bounds")
## Safety net: a player further than this (px) outside the room bounds is sent back to the respawn point.
@export var out_of_bounds_margin: float = 32.0

@export_group("Safe points")
## A safe point counts as touched when the player's origin is within this distance (px).
@export var safe_point_touch_radius: float = 24.0

@export_group("Rain (03 §5, 05 §1)")
## Flame drained per second while Taper stands outside shelter in a `rain` room.
@export var rain_drain_rate: float = 2.0

@export_group("Votive Altar (03 §7)")
## Player respawns this many px above the Altar origin.
@export var altar_respawn_height: float = 13.0
## How long the "Saved" status (and the Sigil-menu window) stays up after resting (frames).
@export var altar_saved_display_frames: int = 90
