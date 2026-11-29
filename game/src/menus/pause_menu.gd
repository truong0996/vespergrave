class_name PauseMenu
extends CanvasLayer
## Lightweight M3 pause menu (Esc): Resume, Save & Quit to Title, Quit Game.

signal return_to_title_requested

var _panel: PanelContainer


func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		if not visible and get_tree().paused:
			return # another modal (F3/F9) owns the pause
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


func close() -> void:
	visible = false
	get_tree().paused = false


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

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(160.0, 0.0)
	vbox.add_theme_constant_override(&"separation", 5)
	_panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 11)
	vbox.add_child(title)

	var resume_btn: Button = Button.new()
	resume_btn.text = "Resume"
	resume_btn.add_theme_font_size_override(&"font_size", 9)
	resume_btn.pressed.connect(close)
	vbox.add_child(resume_btn)

	var title_btn: Button = Button.new()
	title_btn.text = "Save & Title"
	title_btn.add_theme_font_size_override(&"font_size", 9)
	title_btn.pressed.connect(_on_save_and_title)
	vbox.add_child(title_btn)

	var quit_btn: Button = Button.new()
	quit_btn.text = "Quit Game"
	quit_btn.add_theme_font_size_override(&"font_size", 9)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	vbox.add_child(quit_btn)
