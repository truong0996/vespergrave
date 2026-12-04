class_name DialogueBox
extends CanvasLayer
## Modal bottom dialogue box supporting localized strings (`tr(key)`) and optional NPC shop button (08 §5, 02 §8).

signal dialogue_closed(npc_id: String)

var _npc_id: String = ""
var _speaker_key: String = ""
var _line_keys: PackedStringArray = PackedStringArray()
var _index: int = 0
var _just_opened_frames: int = 0
var _has_shop: bool = false

var _panel: PanelContainer
var _speaker_label: Label
var _body_label: Label
var _page_label: Label
var _shop_btn: Button
var _next_btn: Button


func _init() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group(&"dialogue_box")
	_build_ui()


static func get_or_create(context: Node) -> DialogueBox:
	var tree: SceneTree = context.get_tree()
	var existing: DialogueBox = tree.get_first_node_in_group(&"dialogue_box") as DialogueBox
	if existing != null:
		return existing
	var box: DialogueBox = DialogueBox.new()
	var parent_target: Node = context.get_parent()
	if parent_target == null:
		parent_target = tree.current_scene
	if parent_target == null:
		parent_target = tree.root
	parent_target.add_child(box)
	return box


func open_dialogue(npc_id: String, speaker_key: String, line_keys: PackedStringArray, has_shop: bool = false) -> void:
	if line_keys.is_empty():
		return
	_npc_id = npc_id
	_speaker_key = speaker_key
	_line_keys = line_keys
	_index = 0
	_has_shop = has_shop
	_just_opened_frames = 2
	visible = true
	get_tree().paused = true
	_refresh()


func is_open() -> bool:
	return visible


func advance() -> void:
	if not visible:
		return
	if _index + 1 < _line_keys.size():
		_index += 1
		_refresh()
	else:
		close()


func close() -> void:
	if not visible:
		return
	var closed_npc: String = _npc_id
	visible = false
	get_tree().paused = false
	dialogue_closed.emit(closed_npc)


func _process(_delta: float) -> void:
	if _just_opened_frames > 0:
		_just_opened_frames -= 1


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _just_opened_frames > 0:
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()
		return
	if (event.is_action_pressed("jump") or event.is_action_pressed("attack") or event.is_action_pressed("interact")) and not event.is_echo():
		if _shop_btn.visible and _shop_btn.has_focus():
			_on_shop_pressed() # ←/→ moves focus to the Shop button (keyboard/gamepad)
		else:
			advance()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	_speaker_label.text = tr(_speaker_key)
	_body_label.text = tr(_line_keys[_index])
	_page_label.text = "%d / %d" % [_index + 1, _line_keys.size()]
	_shop_btn.visible = _has_shop
	_shop_btn.text = tr("UI_SHOP")
	_next_btn.text = UiText.t("UI_NEXT") if _index + 1 < _line_keys.size() else tr("UI_CLOSE")
	_next_btn.grab_focus()


func _on_shop_pressed() -> void:
	var target_npc: String = _npc_id
	close()
	EventBus.shop_requested.emit(target_npc)
	ShopMenu.get_or_create(self).open_shop(target_npc)


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_top = -96.0
	margin.offset_left = 40.0
	margin.offset_right = -40.0
	margin.offset_bottom = -12.0
	add_child(margin)

	_panel = PanelContainer.new()
	margin.add_child(_panel)
	UiPanelDecor.attach(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 4)
	_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header)

	_speaker_label = Label.new()
	_speaker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speaker_label.add_theme_font_size_override(&"font_size", 10)
	_speaker_label.add_theme_color_override(&"font_color", Color("#ffc857"))
	header.add_child(_speaker_label)

	_page_label = Label.new()
	_page_label.add_theme_font_size_override(&"font_size", 8)
	_page_label.add_theme_color_override(&"font_color", Color("#a89f91"))
	header.add_child(_page_label)

	_body_label = Label.new()
	_body_label.custom_minimum_size = Vector2(0.0, 34.0)
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_font_size_override(&"font_size", 9)
	_body_label.add_theme_color_override(&"font_color", Color("#f2ead6"))
	vbox.add_child(_body_label)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override(&"separation", 6)
	vbox.add_child(footer)

	_shop_btn = Button.new()
	_shop_btn.add_theme_font_size_override(&"font_size", 8)
	_shop_btn.pressed.connect(_on_shop_pressed)
	footer.add_child(_shop_btn)

	_next_btn = Button.new()
	_next_btn.add_theme_font_size_override(&"font_size", 8)
	_next_btn.pressed.connect(advance)
	footer.add_child(_next_btn)
