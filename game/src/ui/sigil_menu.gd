class_name SigilMenu
extends CanvasLayer
## Altar-only Sigil engraving menu (04 §3, 03 §7).
## Displays remaining Inches (starts at 3, expandable via Beeswax Rings, no overcharm).

signal closed

var _inches_label: Label
var _list_box: VBoxContainer
var _empty_label: Label


func _init() -> void:
	layer = 38
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group(&"sigil_menu")
	_build_ui()


static func get_or_create(context: Node) -> SigilMenu:
	var tree: SceneTree = context.get_tree()
	var existing: SigilMenu = tree.get_first_node_in_group(&"sigil_menu") as SigilMenu
	if existing != null:
		return existing
	var menu: SigilMenu = SigilMenu.new()
	var parent_target: Node = context.get_parent()
	if parent_target == null:
		parent_target = tree.current_scene
	if parent_target == null:
		parent_target = tree.root
	parent_target.add_child(menu)
	return menu


func open_menu() -> void:
	visible = true
	get_tree().paused = true
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	SaveSystem.save_slot()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	var keep_focus: int = maxi(UiFocus.focused_index(self), 0)
	_inches_label.text = "%s: %d / %d" % [tr("UI_INCHES"), GameState.used_inches(), GameState.inches]
	for child: Node in _list_box.get_children():
		child.queue_free()
	_empty_label.visible = GameState.sigils_owned.is_empty()
	for id: String in GameState.sigils_owned:
		var sd: SigilData = GameState.get_sigil_data(id)
		var title: String = tr(sd.title_key) if sd != null else id
		var desc: String = tr(sd.desc_key) if sd != null else ""
		var cost: int = sd.inch_cost if sd != null else 1
		var equipped: bool = GameState.has_sigil(id)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		_list_box.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var name_lbl: Label = Label.new()
		name_lbl.text = "%s [%d %s]" % [title, cost, tr("UI_INCH_UNIT")]
		name_lbl.add_theme_font_size_override(&"font_size", 9)
		name_lbl.add_theme_color_override(&"font_color", Color("#ffc857") if equipped else Color("#f2ead6"))
		info.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = desc
		desc_lbl.add_theme_font_size_override(&"font_size", 7)
		desc_lbl.add_theme_color_override(&"font_color", Color("#a89f91"))
		info.add_child(desc_lbl)

		var btn: Button = Button.new()
		btn.add_theme_font_size_override(&"font_size", 8)
		btn.text = tr("UI_UNEQUIP") if equipped else tr("UI_EQUIP")
		btn.disabled = not equipped and not GameState.can_equip_sigil(id)
		var bound_id: String = id
		btn.pressed.connect(func() -> void:
			GameState.toggle_sigil(bound_id)
			if GameState.sigils_equipped.has(bound_id):
				Sfx.play(&"sigil") # engraving; unequipping stays on the generic button sound
			_refresh()
		)
		row.add_child(btn)
	UiFocus.focus_button(self, keep_focus)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	UiPanelDecor.attach(panel)

	var root: VBoxContainer = VBoxContainer.new()
	root.custom_minimum_size = Vector2(360.0, 0.0)
	root.add_theme_constant_override(&"separation", 6)
	panel.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)

	var title_lbl: Label = Label.new()
	title_lbl.text = tr("UI_SIGIL_MENU")
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override(&"font_size", 11)
	title_lbl.add_theme_color_override(&"font_color", Color("#ffc857"))
	header.add_child(title_lbl)

	_inches_label = Label.new()
	_inches_label.add_theme_font_size_override(&"font_size", 9)
	_inches_label.add_theme_color_override(&"font_color", Color("#f2ead6"))
	header.add_child(_inches_label)

	_empty_label = Label.new()
	_empty_label.text = tr("UI_NO_SIGILS")
	_empty_label.add_theme_font_size_override(&"font_size", 8)
	_empty_label.add_theme_color_override(&"font_color", Color("#a89f91"))
	root.add_child(_empty_label)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override(&"separation", 5)
	root.add_child(_list_box)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(footer)

	var close_btn: Button = Button.new()
	close_btn.text = tr("UI_CLOSE")
	close_btn.add_theme_font_size_override(&"font_size", 8)
	close_btn.pressed.connect(close)
	footer.add_child(close_btn)
