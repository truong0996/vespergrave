class_name SettingsMenu
extends CanvasLayer
## Settings modal accessible from TitleMenu or PauseMenu (09 M4-15):
## Audio volumes (Master/Music/SFX/Ambient), Screenshake toggle, Language (EN/VN), Key Rebinding.

signal closed

var _title_label: Label
var _master_btn: Button
var _music_btn: Button
var _sfx_btn: Button
var _ambient_btn: Button
var _shake_btn: Button
var _lang_btn: Button
var _fullscreen_btn: Button
var _reset_btn: Button
var _back_btn: Button
var _rebind_buttons: Dictionary = {}
var _capturing_action: String = ""


func _init() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group(&"settings_menu")
	_build_ui()


static func get_or_create(context: Node) -> SettingsMenu:
	var tree: SceneTree = context.get_tree()
	var existing: SettingsMenu = tree.get_first_node_in_group(&"settings_menu") as SettingsMenu
	if existing != null:
		return existing
	var menu: SettingsMenu = SettingsMenu.new()
	var parent_target: Node = context.get_parent()
	if parent_target == null:
		parent_target = tree.current_scene
	if parent_target == null:
		parent_target = tree.root
	parent_target.add_child(menu)
	return menu


func open_menu() -> void:
	_capturing_action = ""
	visible = true
	refresh()
	UiFocus.focus_button(self)


func close() -> void:
	if not visible:
		return
	_capturing_action = ""
	SettingsConfig.save()
	visible = false
	closed.emit()


func refresh() -> void:
	_title_label.text = tr("MENU_SETTINGS")
	_master_btn.text = "%s: %d%%" % [tr("SET_MASTER_VOL"), roundi(SettingsConfig.master_volume * 100.0)]
	_music_btn.text = "%s: %d%%" % [tr("SET_MUSIC_VOL"), roundi(SettingsConfig.music_volume * 100.0)]
	_sfx_btn.text = "%s: %d%%" % [tr("SET_SFX_VOL"), roundi(SettingsConfig.sfx_volume * 100.0)]
	_ambient_btn.text = "%s: %d%%" % [tr("SET_AMBIENT_VOL"), roundi(SettingsConfig.ambient_volume * 100.0)]
	_shake_btn.text = "%s: %s" % [tr("SET_SHAKE"), tr("UI_ON") if GameState.screenshake_enabled else tr("UI_OFF")]
	_lang_btn.text = "%s: %s" % [tr("SET_LANGUAGE"), "Tiếng Việt (VI)" if SettingsConfig.language == "vi" else "English (EN)"]
	_fullscreen_btn.text = "%s: %s" % [tr("SET_FULLSCREEN"), tr("UI_ON") if SettingsConfig.is_window_fullscreen() else tr("UI_OFF")]
	_reset_btn.text = tr("SET_RESET_KEYS")
	_back_btn.text = tr("UI_BACK")
	for action: String in SettingsConfig.REBINDABLE_ACTIONS:
		var btn: Button = _rebind_buttons.get(action, null) as Button
		if btn == null:
			continue
		var label_str: String = tr("SET_KEY_%s" % action.to_upper())
		if _capturing_action == action:
			btn.text = "%s: [%s]" % [label_str, tr("SET_PRESS_KEY")]
		else:
			btn.text = "%s: %s" % [label_str, SettingsConfig.get_action_key_label(action)]


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var kev: InputEventKey = event as InputEventKey
	if _capturing_action != "":
		if kev != null and kev.pressed and not kev.is_echo():
			if kev.keycode != KEY_ESCAPE:
				var kc: int = kev.physical_keycode if kev.physical_keycode != 0 else kev.keycode
				SettingsConfig.rebind_action(_capturing_action, kc)
			_capturing_action = ""
			refresh()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()


func _cycle_volume(current: float) -> float:
	var next: float = current + 0.25
	if next > 1.05:
		return 0.0
	return clampf(snappedf(next, 0.25), 0.0, 1.0)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	UiPanelDecor.attach(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(360.0, 0.0)
	vbox.add_theme_constant_override(&"separation", 4)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override(&"font_size", 11)
	_title_label.add_theme_color_override(&"font_color", Color("#ffc857"))
	vbox.add_child(_title_label)

	var master_row: HBoxContainer = HBoxContainer.new()
	master_row.add_theme_constant_override(&"separation", 4)
	vbox.add_child(master_row)

	_master_btn = _make_btn(func() -> void:
		SettingsConfig.set_master_volume(_cycle_volume(SettingsConfig.master_volume))
		refresh()
	)
	_master_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master_row.add_child(_master_btn)

	_ambient_btn = _make_btn(func() -> void:
		SettingsConfig.set_ambient_volume(_cycle_volume(SettingsConfig.ambient_volume))
		refresh()
	)
	_ambient_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master_row.add_child(_ambient_btn)

	var vol_row: HBoxContainer = HBoxContainer.new()
	vol_row.add_theme_constant_override(&"separation", 4)
	vbox.add_child(vol_row)

	_music_btn = _make_btn(func() -> void:
		SettingsConfig.set_music_volume(_cycle_volume(SettingsConfig.music_volume))
		refresh()
	)
	_music_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_row.add_child(_music_btn)

	_sfx_btn = _make_btn(func() -> void:
		SettingsConfig.set_sfx_volume(_cycle_volume(SettingsConfig.sfx_volume))
		refresh()
	)
	_sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_row.add_child(_sfx_btn)

	var opt_row: HBoxContainer = HBoxContainer.new()
	opt_row.add_theme_constant_override(&"separation", 4)
	vbox.add_child(opt_row)

	_shake_btn = _make_btn(func() -> void:
		GameState.screenshake_enabled = not GameState.screenshake_enabled
		refresh()
	)
	_shake_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_row.add_child(_shake_btn)

	_lang_btn = _make_btn(func() -> void:
		SettingsConfig.set_language("vi" if SettingsConfig.language == "en" else "en")
		refresh()
	)
	_lang_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_row.add_child(_lang_btn)

	_fullscreen_btn = _make_btn(func() -> void:
		SettingsConfig.set_fullscreen(not SettingsConfig.is_window_fullscreen())
		refresh()
	)
	_fullscreen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_fullscreen_btn)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 3)
	vbox.add_child(grid)

	for action: String in SettingsConfig.REBINDABLE_ACTIONS:
		var bound_action: String = action
		var rbtn: Button = _make_btn(func() -> void:
			_capturing_action = bound_action
			refresh()
		)
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(rbtn)
		_rebind_buttons[action] = rbtn

	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override(&"separation", 6)
	vbox.add_child(footer)

	_reset_btn = _make_btn(func() -> void:
		SettingsConfig.reset_default_bindings()
		refresh()
	)
	_reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_reset_btn)

	_back_btn = _make_btn(close)
	_back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_back_btn)


func _make_btn(cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.add_theme_font_size_override(&"font_size", 8)
	btn.pressed.connect(cb)
	return btn
