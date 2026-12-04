class_name MapOverlay
extends CanvasLayer
## Graphite Map Overlay (`Tab` / `map` action, 04 §5):
## - Unowned region: rough charcoal sketch of visited rooms only
## - Owned region: full room network (visited filled, unvisited outlined) + landmarks
## - Player position always visible; supports Graphite Pins (`pins_owned`) and Grave-Seer secret hints.

var _panel: PanelContainer
var _canvas: Control
var _title_label: Label
var _hint_label: Label
var _pin_btn: Button


func _init() -> void:
	layer = 36
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group(&"map_overlay")
	_build_ui()


func toggle() -> void:
	if visible:
		close()
	else:
		open_map()


func open_map() -> void:
	visible = true
	get_tree().paused = true
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false


func refresh() -> void:
	var current_id: String = RoomManager.current_room.room_id if RoomManager.current_room != null else ""
	var has_pins: bool = GameState.has_flag("pins_owned")
	_title_label.text = "%s — %s" % [tr("UI_MAP_TITLE"), UiText.room_name(current_id)]
	_pin_btn.visible = has_pins and current_id != ""
	_pin_btn.text = tr("UI_UNPIN") if GameState.has_pin(current_id) else tr("UI_PIN")
	_hint_label.text = UiText.t("UI_MAP_HINT")
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and not event.is_echo():
		if not visible and get_tree().paused:
			return # Do not steal input while Pause/Dialogue/Shop modal is open
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_P:
		_on_toggle_pin()
		get_viewport().set_input_as_handled()


func _on_toggle_pin() -> void:
	var current_id: String = RoomManager.current_room.room_id if RoomManager.current_room != null else ""
	if current_id != "":
		GameState.toggle_pin(current_id)
		refresh()


func _draw_map() -> void:
	var unit_scale: Vector2 = Vector2(9.2, 13.5)
	var origin: Vector2 = Vector2(12.0, 10.0)
	var current_id: String = RoomManager.current_room.room_id if RoomManager.current_room != null else ""
	var remnant_room: String = str(GameState.remnant.get("room_id", ""))
	var seer_active: bool = GameState.has_sigil("sigil_grave_seer")

	for tunnel: Dictionary in MapLayout.TUNNELS:
		if not MapLayout.is_tunnel_visible(tunnel):
			continue
		var pts: Array = tunnel["points"]
		for i: int in range(pts.size() - 1):
			var a: Vector2 = origin + (pts[i] as Vector2) * unit_scale
			var b: Vector2 = origin + (pts[i + 1] as Vector2) * unit_scale
			_canvas.draw_dashed_line(a, b, Color("#a89f91"), 1.0, 3.0)

	for room_id: String in MapLayout.CELLS.keys():
		if not MapLayout.is_room_visible(room_id):
			continue
		var info: Dictionary = MapLayout.get_cell(room_id)
		var base_rect: Rect2 = info["rect"] as Rect2
		var rect: Rect2 = Rect2(
			origin + Vector2(base_rect.position.x * unit_scale.x, base_rect.position.y * unit_scale.y),
			Vector2(maxf(base_rect.size.x * unit_scale.x, 12.0), maxf(base_rect.size.y * unit_scale.y, 12.0))
		)
		var visited: bool = GameState.has_room_visited(room_id)
		var owned: bool = GameState.has_region_map(str(info["region"]))

		# Fill & border distinguish unowned sketch vs owned chart vs unvisited outline
		var fill: Color
		if visited:
			fill = Color("#5f5a64") if not owned else (Color("#7c7062") if info["region"] == "r0" else Color("#4b5b6b"))
		else:
			fill = Color("#1e1b29")
		_canvas.draw_rect(rect, fill, true)
		var border: Color = Color("#ffc857") if room_id == current_id else (Color("#d9d0c1") if owned else Color("#78707a"))
		_canvas.draw_rect(rect, border, false, 1.0)

		# Door stubs only shown when region map is purchased
		if owned:
			var links: Array = info["links"]
			for d: Variant in links:
				match str(d):
					"L":
						_canvas.draw_line(Vector2(rect.position.x - 3.0, rect.get_center().y), Vector2(rect.position.x, rect.get_center().y), Color("#d9d0c1"), 1.0)
					"R":
						_canvas.draw_line(Vector2(rect.end.x, rect.get_center().y), Vector2(rect.end.x + 3.0, rect.get_center().y), Color("#d9d0c1"), 1.0)
					"U":
						_canvas.draw_line(Vector2(rect.get_center().x, rect.position.y - 4.0), Vector2(rect.get_center().x, rect.position.y), Color("#d9d0c1"), 1.0)
					"D":
						_canvas.draw_line(Vector2(rect.get_center().x, rect.end.y), Vector2(rect.get_center().x, rect.end.y + 4.0), Color("#d9d0c1"), 1.0)

		# Landmarks (Altar, Boss, NPC, Barge, Remnant, Secret via Grave-Seer, Custom Pin)
		var c: Vector2 = rect.get_center()
		if visited:
			var marks: Array = info["marks"]
			if marks.has("altar"):
				_canvas.draw_circle(rect.position + Vector2(4.0, 4.0), 2.2, Color("#f08a2c"))
			if marks.has("boss"):
				_canvas.draw_circle(rect.position + Vector2(rect.size.x - 4.0, 4.0), 2.2, Color("#9a84a0"))
			if marks.has("npc"):
				_canvas.draw_circle(rect.position + Vector2(4.0, rect.size.y - 4.0), 2.0, Color("#f2ead6"))
			if marks.has("barge"):
				_canvas.draw_circle(rect.position + Vector2(rect.size.x - 4.0, rect.size.y - 4.0), 2.2, Color("#6fa8b8"))
		if seer_active and (info["marks"] as Array).has("secret"):
			_canvas.draw_rect(Rect2(c - Vector2(3.0, -4.0), Vector2(6.0, 2.0)), Color("#c284d4"), true)
		if room_id == remnant_room:
			_canvas.draw_circle(c + Vector2(5.0, 0.0), 2.5, Color("#e05a2b"))
		if GameState.has_pin(room_id):
			_canvas.draw_circle(c + Vector2(-5.0, 0.0), 2.5, Color("#ffd970"))
		if room_id == current_id:
			var marker_pos: Vector2 = _player_marker_pos(rect)
			_canvas.draw_circle(marker_pos, 3.0, Color("#ffc857"))


func _player_marker_pos(rect: Rect2) -> Vector2:
	var room: Room = RoomManager.current_room
	var p: Player = get_tree().get_first_node_in_group(&"player") as Player
	if room == null or p == null or room.bounds.size.x <= 0.0 or room.bounds.size.y <= 0.0:
		return rect.get_center()
	var rel: Vector2 = (p.global_position - room.to_global(room.bounds.position)) / room.bounds.size
	var nx: float = clampf(rel.x, 0.1, 0.9)
	var ny: float = clampf(rel.y, 0.12, 0.88)
	return Vector2(rect.position.x + rect.size.x * nx, rect.position.y + rect.size.y * ny)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.08, 0.78)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	center.add_child(_panel)
	UiPanelDecor.attach(_panel)

	var root: VBoxContainer = VBoxContainer.new()
	root.custom_minimum_size = Vector2(540.0, 180.0)
	root.add_theme_constant_override(&"separation", 4)
	_panel.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override(&"font_size", 10)
	_title_label.add_theme_color_override(&"font_color", Color("#ffc857"))
	header.add_child(_title_label)

	_pin_btn = Button.new()
	_pin_btn.add_theme_font_size_override(&"font_size", 8)
	_pin_btn.pressed.connect(_on_toggle_pin)
	header.add_child(_pin_btn)

	var close_btn: Button = Button.new()
	close_btn.text = tr("UI_CLOSE")
	close_btn.add_theme_font_size_override(&"font_size", 8)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(530.0, 125.0)
	_canvas.draw.connect(_draw_map)
	root.add_child(_canvas)

	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override(&"font_size", 7)
	_hint_label.add_theme_color_override(&"font_color", Color("#a89f91"))
	root.add_child(_hint_label)
