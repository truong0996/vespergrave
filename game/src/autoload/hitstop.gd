extends Node
## Freezes related nodes for N physics frames on hits; never uses Engine.time_scale (08 §3.3).

signal ended

var frames_left: int = 0
## instance_id (int) -> original Node.ProcessMode before being frozen.
var _frozen_modes: Dictionary[int, int] = {}


func _ready() -> void:
	process_physics_priority = -900 # thaw before gameplay nodes tick on the post-hitstop frame


func is_frozen() -> bool:
	return frames_left > 0


## Freeze `nodes` for `duration_sec` seconds (converted to 60 Hz physics frames).
func freeze(duration_sec: float, nodes: Array[Node]) -> void:
	var frames: int = roundi(duration_sec * Engine.physics_ticks_per_second)
	if frames <= 0:
		return
	frames_left = maxi(frames_left, frames)
	for node: Node in nodes:
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var id: int = node.get_instance_id()
		if _frozen_modes.has(id):
			continue
		_frozen_modes[id] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED


## Convenience: freeze the player, active room (enemies/projectiles), and any extra nodes.
func freeze_combat(duration_sec: float, player: Node, extra_nodes: Array[Node] = []) -> void:
	var nodes: Array[Node] = []
	if player != null and is_instance_valid(player):
		nodes.append(player)
	if RoomManager.current_room != null and is_instance_valid(RoomManager.current_room):
		nodes.append(RoomManager.current_room)
	for extra: Node in extra_nodes:
		if extra != null and is_instance_valid(extra) and not nodes.has(extra):
			nodes.append(extra)
	freeze(duration_sec, nodes)


func clear() -> void:
	for id: int in _frozen_modes.keys():
		if is_instance_id_valid(id):
			var obj: Object = instance_from_id(id)
			if obj is Node and is_instance_valid(obj):
				(obj as Node).process_mode = _frozen_modes[id] as Node.ProcessMode
	_frozen_modes.clear()
	frames_left = 0


func _physics_process(_delta: float) -> void:
	if frames_left <= 0:
		return
	frames_left -= 1
	if frames_left <= 0:
		clear()
		ended.emit()
