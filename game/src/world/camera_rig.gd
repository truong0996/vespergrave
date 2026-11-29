class_name CameraRig
extends Camera2D
## Room camera (03 §9): lerp follow, look-ahead in the facing direction, vertical dead zone,
## look up/down when standing still, clamped to the room (or boss arena) bounds, pixel-snapped.
## All numbers come from `tuning` (data/tuning/camera_tuning.tres).
## Updates in _physics_process (after the player: it is a later node / lower priority) via `step()`,
## which tests call directly.

const TUNING_PATH: String = "res://data/tuning/camera_tuning.tres"

@export var tuning: CameraTuning

var target: Player = null
## Area the camera centre may show, in world px. Boss arenas call `set_bounds()` with the arena rect to lock the frame.
var bounds: Rect2 = Rect2(-100000.0, -100000.0, 200000.0, 200000.0)
var view_size: Vector2 = Vector2(640.0, 360.0)

var _center: Vector2 = Vector2.ZERO ## unsnapped camera centre
var _focus_y: float = 0.0 ## vertical dead-zone tracked height
var _look_hold_frames: int = 0
var _look_dir: int = 0 ## -1 up, +1 down, 0 none; only active once the hold time passed
var _shake_frames_left: int = 0
var _shake_total_frames: int = 0
var _shake_intensity: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO


func _init() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS # moved in _physics_process; set before entering the tree or the engine warns


func _ready() -> void:
	if tuning == null:
		tuning = load(TUNING_PATH) as CameraTuning
	add_to_group(&"camera_rig")
	view_size = Vector2(
		float(ProjectSettings.get_setting("display/window/size/viewport_width", 640)),
		float(ProjectSettings.get_setting("display/window/size/viewport_height", 360)))
	position_smoothing_enabled = false
	process_physics_priority = 100 # after the player moved this frame
	make_current()


static func shake_current(tree: SceneTree, intensity: float, duration: float) -> void:
	if tree == null:
		return
	var rig: CameraRig = tree.get_first_node_in_group(&"camera_rig") as CameraRig
	if rig != null:
		rig.shake(intensity, duration)


func _physics_process(_delta: float) -> void:
	step()


## Follow `new_target` inside `room_bounds` and jump there instantly (room entry, teleport, respawn).
func follow(new_target: Player, room_bounds: Rect2) -> void:
	target = new_target
	bounds = room_bounds
	snap_to_target()


func set_bounds(room_bounds: Rect2) -> void:
	bounds = room_bounds


func snap_to_target() -> void:
	if target == null:
		return
	var p: Vector2 = target.global_position
	_focus_y = p.y
	_look_hold_frames = 0
	_look_dir = 0
	_shake_frames_left = 0
	_shake_intensity = 0.0
	shake_offset = Vector2.ZERO
	_center = _clamp_center(Vector2(p.x + target.facing * tuning.look_ahead, p.y))
	global_position = _center.round()


## Triggers pixel-snapped screenshake (respects GameState.screenshake_enabled).
func shake(intensity: float, duration: float) -> void:
	if not GameState.screenshake_enabled or intensity <= 0.0 or duration <= 0.0:
		return
	var frames: int = maxi(roundi(duration * Engine.physics_ticks_per_second), 1)
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_frames_left = maxi(_shake_frames_left, frames)
	_shake_total_frames = maxi(_shake_total_frames, _shake_frames_left)


func step() -> void:
	_update_shake()
	if target == null:
		return
	var p: Vector2 = target.global_position
	_update_deadzone(p.y)
	_update_look()
	var want: Vector2 = Vector2(p.x + target.facing * tuning.look_ahead, _focus_y + _look_dir * tuning.look_pan)
	_center = _center.lerp(_clamp_center(want), tuning.follow_lerp)
	global_position = (_clamp_center(_center) + shake_offset).round()


func _update_shake() -> void:
	if _shake_frames_left <= 0:
		shake_offset = Vector2.ZERO
		_shake_intensity = 0.0
		_shake_total_frames = 0
		return
	var ratio: float = float(_shake_frames_left) / float(maxi(_shake_total_frames, 1))
	var amp: float = _shake_intensity * ratio
	shake_offset = Vector2(roundf(randf_range(-amp, amp)), roundf(randf_range(-amp, amp)))
	_shake_frames_left -= 1


func _update_deadzone(player_y: float) -> void:
	var half: float = tuning.deadzone_height * 0.5
	if player_y < _focus_y - half:
		_focus_y = player_y + half
	elif player_y > _focus_y + half:
		_focus_y = player_y - half


## Holding up/down on the spot for `look_hold_time` pans the view; any movement or release resets it.
func _update_look() -> void:
	var move_y: float = target.input().move_y
	var dir: int = int(signf(move_y)) if absf(move_y) >= 0.5 else 0
	if target.state_name != &"idle" or dir == 0:
		_look_hold_frames = 0
		_look_dir = 0
		return
	if _look_dir == dir:
		return
	_look_hold_frames += 1
	if _look_hold_frames >= roundi(tuning.look_hold_time * Engine.physics_ticks_per_second):
		_look_dir = dir


func _clamp_center(c: Vector2) -> Vector2:
	var half: Vector2 = view_size * 0.5
	var out: Vector2 = c
	if bounds.size.x <= view_size.x:
		out.x = bounds.get_center().x
	else:
		out.x = clampf(c.x, bounds.position.x + half.x, bounds.end.x - half.x)
	if bounds.size.y <= view_size.y:
		out.y = bounds.get_center().y
	else:
		out.y = clampf(c.y, bounds.position.y + half.y, bounds.end.y - half.y)
	return out
