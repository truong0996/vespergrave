class_name TeleportMenu
extends CanvasLayer
## F3 (08 §7): pick any room / door and jump there instantly (no fade). Pauses the game while open.
## Up/Down + Enter (or double click) to go, Esc or F3 to close. Debug builds only.

signal teleported(room_id: String, door_id: String)

var entries: Array[Dictionary] = []
var _list: ItemList
var _paused_by_menu: bool = false


func _init() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_list = ItemList.new()
	_list.position = Vector2(8.0, 8.0)
	_list.size = Vector2(220.0, 340.0)
	_list.add_theme_font_size_override(&"font_size", 8)
	_list.item_activated.connect(activate)
	add_child(_list)


## One entry per room spawn and per door: {"room", "door" ("" = spawn), "label"}.
static func build_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for room_id: String in RoomManager.list_room_ids():
		out.append({"room": room_id, "door": "", "label": "%s  (spawn)" % room_id})
		for door_id: String in RoomManager.list_door_ids(room_id):
			out.append({"room": room_id, "door": door_id, "label": "%s  door %s" % [room_id, door_id]})
	return out


func open() -> void:
	entries = build_entries()
	_list.clear()
	for entry: Dictionary in entries:
		_list.add_item(str(entry["label"]))
	if not entries.is_empty():
		_list.select(0)
	visible = true
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_menu = true
	_list.grab_focus()


func close() -> void:
	visible = false
	if _paused_by_menu:
		get_tree().paused = false
		_paused_by_menu = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


## Closes the menu and enters entry `index`.
func activate(index: int) -> void:
	if index < 0 or index >= entries.size():
		return
	var entry: Dictionary = entries[index]
	close()
	if RoomManager.start(str(entry["room"]), str(entry["door"])):
		teleported.emit(str(entry["room"]), str(entry["door"]))


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
