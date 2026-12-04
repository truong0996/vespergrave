class_name InputScript
extends RefCounted
## Scripted input for deterministic tests / agent playthroughs (`--input-script=<path>`, 08 §7).
##
## File format (JSON): a list of segments, each holding the given input for `frames` physics frames:
##   [ {"frames": 30, "input": {"move_x": 1}},
##     {"frames": 1,  "input": {"move_x": 1, "jump": true}},
##     {"frames": 20, "input": {"move_x": 1, "jump": true}} ]
## `input` describes what is HELD. Keys: move_x, move_y (-1..1) and jump, attack, dash, cast, heal, grapple,
## interact (bool). Missing keys = not held. `*_pressed` edges are derived by InputSnapshot.from_held().
## After the last segment, step() keeps returning neutral snapshots.

const BUTTONS: PackedStringArray = ["jump", "attack", "dash", "cast", "heal", "grapple", "interact"]
const AXES: PackedStringArray = ["move_x", "move_y"]

var error_message: String = ""
var total_frames: int = 0

var _segments: Array[Dictionary] = []
var _segment_index: int = 0
var _frame_in_segment: int = 0
var _prev_held: Dictionary = {}


func load_from_file(path: String) -> Error:
	if not FileAccess.file_exists(path):
		_reset()
		error_message = "file not found: %s" % path
		return ERR_FILE_NOT_FOUND
	return load_from_text(FileAccess.get_file_as_string(path))


func load_from_text(text: String) -> Error:
	_reset()
	var json: JSON = JSON.new()
	var parse_err: Error = json.parse(text)
	if parse_err != OK:
		error_message = "JSON error at line %d: %s" % [json.get_error_line(), json.get_error_message()]
		return parse_err
	if not (json.data is Array):
		error_message = "root must be a list of segments"
		return ERR_INVALID_DATA
	var data: Array = json.data
	for i: int in data.size():
		var problem: String = _add_segment(data[i])
		if not problem.is_empty():
			_reset()
			error_message = "segment %d: %s" % [i, problem]
			return ERR_INVALID_DATA
	return OK


func is_finished() -> bool:
	return _segment_index >= _segments.size()


## Returns the snapshot for the current physics frame and advances one frame.
func step() -> InputSnapshot:
	var held: Dictionary = {}
	if not is_finished():
		held = _segments[_segment_index]["input"]
		_frame_in_segment += 1
		if _frame_in_segment >= int(_segments[_segment_index]["frames"]):
			_segment_index += 1
			_frame_in_segment = 0
	var snapshot: InputSnapshot = InputSnapshot.from_held(held, _prev_held)
	_prev_held = held
	return snapshot


## Returns an error string, or "" when the segment was valid and stored.
func _add_segment(raw: Variant) -> String:
	if not (raw is Dictionary):
		return "must be an object {frames, input}"
	var seg: Dictionary = raw
	if not seg.has("frames") or not (seg["frames"] is float or seg["frames"] is int):
		return "missing numeric 'frames'"
	var frames: int = int(seg["frames"])
	if frames < 1:
		return "'frames' must be >= 1"
	var input: Dictionary = {}
	if seg.has("input"):
		if not (seg["input"] is Dictionary):
			return "'input' must be an object"
		input = seg["input"]
	for key: Variant in input:
		var name: String = str(key)
		if name in AXES:
			if not (input[key] is float or input[key] is int):
				return "'%s' must be a number" % name
		elif name in BUTTONS:
			if not (input[key] is bool):
				return "'%s' must be true/false" % name
		else:
			return "unknown input key '%s'" % name
	_segments.append({"frames": frames, "input": input})
	total_frames += frames
	return ""


func _reset() -> void:
	error_message = ""
	total_frames = 0
	_segments.clear()
	_segment_index = 0
	_frame_in_segment = 0
	_prev_held = {}
