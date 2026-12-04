class_name PauseMenu
extends CanvasLayer
## Pause menu (Esc): Resume, Settings (audio/keys/shake/EN-VN), Save & Title, Quit Game.

signal return_to_title_requested

var _panel: PanelContainer
var _title_label: Label
var _resume_btn: Button
var _settings_btn: Button
var _title_btn: Button
var _quit_btn: Button


func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		var settings: SettingsMenu = get_tree().get_first_node_in_group(&"settings_menu") as SettingsMenu
		if settings != null and settings.visible:
			return # Let SettingsMenu handle Esc first
		if not visible and get_tree().paused:
			return # Another modal (F3/F9/Dialogue/Shop/Map) owns the pause
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	visible = true
	get_tree().paused = true
	refresh()
	_resume_btn.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func refresh() -> void:
	_title_label.text = tr("MENU_PAUSED")
	_resume_btn.text = tr("MENU_RESUME")
	_settings_btn.text = tr("MENU_SETTINGS")
	_title_btn.text = tr("MENU_SAVE_TITLE")
	_quit_btn.text = tr("MENU_QUIT")


func open_settings() -> SettingsMenu:
	var menu: SettingsMenu = SettingsMenu.get_or_create(self)
	if not menu.closed.is_connected(refresh):
		menu.closed.connect(refresh)
		menu.closed.connect(_settings_btn.grab_focus)
	menu.open_menu()
	return menu


func _on_save_and_title() -> void:
	SaveSystem.save_slot()
	close()
	return_to_title_requested.emit()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	center.add_child(_panel)
	UiPanelDecor.attach(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(180.0, 0.0)
	vbox.add_theme_constant_override(&"separation", 5)
	_panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override(&"font_size", 11)
	vbox.add_child(_title_label)

	_resume_btn = Button.new()
	_resume_btn.add_theme_font_size_override(&"font_size", 9)
	_resume_btn.pressed.connect(close)
	vbox.add_child(_resume_btn)

	_settings_btn = Button.new()
	_settings_btn.add_theme_font_size_override(&"font_size", 9)
	_settings_btn.pressed.connect(open_settings)
	vbox.add_child(_settings_btn)

	_title_btn = Button.new()
	_title_btn.add_theme_font_size_override(&"font_size", 9)
	_title_btn.pressed.connect(_on_save_and_title)
	vbox.add_child(_title_btn)

	_quit_btn = Button.new()
	_quit_btn.add_theme_font_size_override(&"font_size", 9)
	_quit_btn.pressed.connect(func() -> void: get_tree().quit())
	vbox.add_child(_quit_btn)
	refresh()
