class_name CameraTuning
extends Resource
## Camera numbers from investigate/03-core-mechanics.md §9 (px at 640x360, 60 physics ticks/s).
## Source of truth at runtime: data/tuning/camera_tuning.tres.

## Fraction of the remaining distance covered per physics frame.
@export var follow_lerp: float = 0.12
## The camera is pushed this far ahead of the player in the facing direction.
@export var look_ahead: float = 48.0
## Total height of the vertical dead zone: the player may move this much before the camera follows.
@export var deadzone_height: float = 32.0
## Standing still and holding up/down for this long pans the view.
@export var look_hold_time: float = 0.5
@export var look_pan: float = 64.0
