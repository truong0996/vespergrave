extends Node
## Builds one InputSnapshot per physics frame (08 §3.2). Runs before every other node
## (process_physics_priority) so the player always sees the current frame's snapshot.
## Supports `--input-script=<path>` (see InputScript): while a script is active, real input is ignored.

signal script_finished

var snapshot: InputSnapshot = InputSnapshot.new()

var _script: InputScript = null
var _finished_emitted: bool = false
var _latched_jump: bool = false
var _latched_attack: bool = false
var _latched_dash: bool = false
var _latched_heal: bool = false
var _latched_cast: bool = false
var _latched_grapple: bool = false
var _latched_interact: bool = false


func _ready() -> void:
	process_physics_priority = -1000
	if OS.is_debug_build() and not DebugTools.input_script_path.is_empty():
		var loaded: InputScript = InputScript.new()
		var err: Error = loaded.load_from_file(DebugTools.input_script_path)
		if err == OK:
			start_script(loaded)
			print("[InputManager] input script loaded: %s (%d frames)" % [DebugTools.input_script_path, loaded.total_frames])
		else:
			push_error("[InputManager] --input-script failed: %s" % loaded.error_message)


func _physics_process(_delta: float) -> void:
	advance()


func start_script(input_script: InputScript) -> void:
	_script = input_script
	_finished_emitted = false


func stop_script() -> void:
	_script = null


func is_script_active() -> bool:
	return _script != null and not _script.is_finished()


## Computes this frame's snapshot. Called every physics frame; public so tests can step manually.
func advance() -> InputSnapshot:
	if _script != null:
		snapshot = _script.step()
		if _script.is_finished() and not _finished_emitted:
			_finished_emitted = true
			print("[InputManager] input script finished")
			script_finished.emit()
	else:
		snapshot = _poll_real_input()
		if Hitstop.is_frozen():
			# Latch button edges during hitstop so inputs are never swallowed (03 §11).
			_latched_jump = _latched_jump or snapshot.jump_pressed
			_latched_attack = _latched_attack or snapshot.attack_pressed
			_latched_dash = _latched_dash or snapshot.dash_pressed
			_latched_cast = _latched_cast or snapshot.cast_pressed
			_latched_heal = _latched_heal or snapshot.heal_pressed
			_latched_grapple = _latched_grapple or snapshot.grapple_pressed
			_latched_interact = _latched_interact or snapshot.interact_pressed
		else:
			snapshot.jump_pressed = snapshot.jump_pressed or _latched_jump
			snapshot.attack_pressed = snapshot.attack_pressed or _latched_attack
			snapshot.dash_pressed = snapshot.dash_pressed or _latched_dash
			snapshot.cast_pressed = snapshot.cast_pressed or _latched_cast
			snapshot.heal_pressed = snapshot.heal_pressed or _latched_heal
			snapshot.grapple_pressed = snapshot.grapple_pressed or _latched_grapple
			snapshot.interact_pressed = snapshot.interact_pressed or _latched_interact
			_clear_latched()
	return snapshot


func _clear_latched() -> void:
	_latched_jump = false
	_latched_attack = false
	_latched_dash = false
	_latched_cast = false
	_latched_heal = false
	_latched_grapple = false
	_latched_interact = false


func _poll_real_input() -> InputSnapshot:
	var s: InputSnapshot = InputSnapshot.new()
	s.move_x = Input.get_axis("move_left", "move_right")
	s.move_y = Input.get_axis("move_up", "move_down")
	s.jump_pressed = Input.is_action_just_pressed("jump")
	s.jump_held = Input.is_action_pressed("jump")
	s.attack_pressed = Input.is_action_just_pressed("attack")
	s.dash_pressed = Input.is_action_just_pressed("dash")
	s.cast_pressed = Input.is_action_just_pressed("cast")
	s.cast_held = Input.is_action_pressed("cast")
	s.heal_pressed = Input.is_action_just_pressed("heal")
	s.heal_held = Input.is_action_pressed("heal")
	s.grapple_pressed = Input.is_action_just_pressed("grapple")
	s.interact_pressed = Input.is_action_just_pressed("interact")
	return s
