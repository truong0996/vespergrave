class_name TuningPanel
extends CanvasLayer
## F9 (08 §7): edit tuning resources while the game runs (player, camera, room). Pauses the game while open;
## close it to feel the change. "Save" writes the resource back to its .tres, "Revert" reloads it from disk.
## Edits apply to the live shared resource instance. Debug builds only.

const FONT_SIZE: int = 8

var _resources: Dictionary[String, Resource] = {}
var _scroll: ScrollContainer
var _root: VBoxContainer
var _status: Label
var _paused_by_panel: bool = false


func _init() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## Float / int / bool / Vector2 script variables of a resource: [{"name", "type"}].
static func editable_properties(res: Resource) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for info: Dictionary in res.get_property_list():
		if (int(info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var type: int = int(info["type"])
		if type in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL, TYPE_VECTOR2]:
			out.append({"name": str(info["name"]), "type": type})
	return out


## Copies every editable property of `from` into `to` (Revert).
static func copy_values(from: Resource, to: Resource) -> void:
	for prop: Dictionary in editable_properties(to):
		to.set(str(prop["name"]), from.get(str(prop["name"])))


## Writes the resource to `path` (default: its own file). Returns the ResourceSaver error.
static func save_resource(res: Resource, path: String = "") -> Error:
	var target: String = path if path != "" else res.resource_path
	if target == "":
		return ERR_FILE_BAD_PATH
	return ResourceSaver.save(res, target)


func set_resources(resources: Dictionary[String, Resource]) -> void:
	_resources = resources
	_rebuild()


func open() -> void:
	_rebuild()
	visible = true
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_panel = true


func close() -> void:
	visible = false
	if _paused_by_panel:
		get_tree().paused = false
		_paused_by_panel = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _rebuild() -> void:
	if _scroll != null:
		remove_child(_scroll)
		_scroll.queue_free()
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(8.0, 8.0)
	_scroll.size = Vector2(380.0, 344.0)
	add_child(_scroll)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override(&"separation", 1)
	_scroll.add_child(_root)
	_status = _make_label("Tuning (F9/Esc closes). Edits are live; Save writes the .tres.")
	_root.add_child(_status)
	for title: String in _resources:
		_add_resource_section(title, _resources[title])


func _add_resource_section(title: String, res: Resource) -> void:
	var head: HBoxContainer = HBoxContainer.new()
	head.add_child(_make_label("== %s ==" % title))
	head.add_child(_make_button("Save", _on_save.bind(title, res)))
	head.add_child(_make_button("Revert", _on_revert.bind(title, res)))
	_root.add_child(head)
	for prop: Dictionary in editable_properties(res):
		_root.add_child(_make_row(res, str(prop["name"]), int(prop["type"])))


func _make_row(res: Resource, prop: String, type: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = _make_label(prop)
	label.custom_minimum_size = Vector2(190.0, 0.0)
	row.add_child(label)
	var value: Variant = res.get(prop)
	match type:
		TYPE_BOOL:
			var check: CheckBox = CheckBox.new()
			check.button_pressed = bool(value)
			check.toggled.connect(func(on: bool) -> void: res.set(prop, on))
			row.add_child(check)
		TYPE_VECTOR2:
			var vec: Vector2 = value
			var spin_x: SpinBox = _make_spin(vec.x, false)
			var spin_y: SpinBox = _make_spin(vec.y, false)
			spin_x.value_changed.connect(func(v: float) -> void:
				res.set(prop, Vector2(v, (res.get(prop) as Vector2).y)))
			spin_y.value_changed.connect(func(v: float) -> void:
				res.set(prop, Vector2((res.get(prop) as Vector2).x, v)))
			row.add_child(spin_x)
			row.add_child(spin_y)
		_:
			var spin: SpinBox = _make_spin(float(value), type == TYPE_INT)
			spin.value_changed.connect(func(v: float) -> void:
				res.set(prop, int(v) if type == TYPE_INT else v))
			row.add_child(spin)
	return row


func _make_spin(value: float, is_int: bool) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.allow_greater = true
	spin.allow_lesser = true
	var step: float = 1.0
	if not is_int:
		step = 0.001 if absf(value) < 1.0 else (0.01 if absf(value) < 10.0 else 0.1)
	spin.step = step
	spin.value = value
	spin.get_line_edit().add_theme_font_size_override(&"font_size", FONT_SIZE)
	return spin


func _make_label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	return label


func _make_button(text: String, handler: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	button.pressed.connect(handler)
	return button


func _on_save(title: String, res: Resource) -> void:
	var err: Error = save_resource(res)
	if err == OK:
		_status.text = "%s saved to %s" % [title, res.resource_path]
	else:
		_status.text = "%s: save failed (error %d)" % [title, err]


func _on_revert(title: String, res: Resource) -> void:
	var fresh: Resource = ResourceLoader.load(res.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if fresh == null:
		return
	copy_values(fresh, res)
	_rebuild()
	_status.text = "%s reverted to disk values" % title
