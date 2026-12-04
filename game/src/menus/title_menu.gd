class_name TitleMenu
extends CanvasLayer
## Continue / New Game / 3-slot Save Select UI (09 M3). Built in code for 640x360 viewport.

signal start_requested(slot: int, is_new: bool)

const BG_PATH: String = "res://assets/hd/ui/title_bg.png"
const TITLE_FONT_PATH: String = "res://assets/fonts/LiberationSerif-Bold.ttf"

var _panel: VBoxContainer
var _continue_btn: Button
var _new_btn: Button
var _settings_btn: Button
var _slot_buttons: Array[Button] = []
var _delete_buttons: Array[Button] = []
var _status_label: Label


func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _ready() -> void:
	refresh()
	focus_default()


## Continue when a save exists, otherwise New Game (keyboard/gamepad entry point).
func focus_default() -> void:
	if _continue_btn != null and not _continue_btn.disabled:
		_continue_btn.grab_focus()
	elif _new_btn != null:
		_new_btn.grab_focus()


func refresh() -> void:
	var recent: int = SaveSystem.most_recent_slot()
	_continue_btn.disabled = (recent == 0)
	_continue_btn.text = "%s (%d)" % [tr("MENU_CONTINUE"), recent] if recent > 0 else tr("MENU_NO_SAVE")
	if _new_btn != null:
		_new_btn.text = tr("MENU_NEW_GAME")
	if _settings_btn != null:
		_settings_btn.text = tr("MENU_SETTINGS")
	var slots: Array[Dictionary] = SaveSystem.list_slots()
	for i: int in slots.size():
		var info: Dictionary = slots[i]
		var slot_num: int = int(info["slot"])
		var btn: Button = _slot_buttons[i]
		var del_btn: Button = _delete_buttons[i]
		del_btn.text = tr("UI_DELETE")
		if bool(info.get("exists", false)):
			var secs: int = int(info.get("play_time_sec", 0))
			var mins: int = secs / 60
			var rem: int = secs % 60
			var room_id: String = str(info.get("room_id", ""))
			var room_str: String = UiText.room_name(room_id) if room_id != "" else UiText.t("UI_ROOM_START")
			btn.text = UiText.t("UI_SLOT_SUMMARY", {
				"slot": tr("UI_SLOT"), "n": slot_num, "room": room_str, "obol": int(info.get("obol", 0)),
				"deaths": int(info.get("deaths", 0)), "time": "%02d:%02d" % [mins, rem],
			})
			del_btn.disabled = false
		else:
			btn.text = "%s %d: [%s]" % [tr("UI_SLOT"), slot_num, tr("UI_EMPTY_SLOT")]
			del_btn.disabled = true


func continue_game() -> int:
	var recent: int = SaveSystem.most_recent_slot()
	if recent <= 0:
		return 0
	if load_slot(recent):
		return recent
	return 0


func load_slot(slot: int) -> bool:
	if not SaveSystem.load_slot(slot):
		return false
	start_requested.emit(slot, false)
	return true


func start_new_game(slot: int) -> void:
	GameState.reset_new_game(slot)
	SaveSystem.save_slot(slot)
	start_requested.emit(slot, true)


func first_empty_slot() -> int:
	for s: int in range(1, SaveSystem.SLOT_COUNT + 1):
		if not SaveSystem.has_save(s):
			return s
	return 1


func _on_new_game_pressed() -> void:
	start_new_game(first_empty_slot())


func _on_slot_pressed(slot: int) -> void:
	if SaveSystem.has_save(slot):
		load_slot(slot)
	else:
		start_new_game(slot)


func delete_slot(slot: int) -> void:
	SaveSystem.delete_slot(slot)
	_status_label.text = UiText.t("UI_SLOT_DELETED", {"n": slot})
	refresh()


func _on_delete_pressed(slot: int) -> void:
	delete_slot(slot)


func open_settings() -> SettingsMenu:
	var menu: SettingsMenu = SettingsMenu.get_or_create(self)
	if not menu.closed.is_connected(refresh):
		menu.closed.connect(refresh)
		menu.closed.connect(focus_default)
	menu.open_menu()
	return menu


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0d0b14")
	add_child(bg)

	if ResourceLoader.exists(BG_PATH):
		var art: TextureRect = TextureRect.new()
		art.texture = load(BG_PATH) as Texture2D
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)

	# Menu sits on the left, where the art is dark and empty (the lychgate + candle stay visible on the right).
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 36)
	margin.add_theme_constant_override(&"margin_right", 36)
	add_child(margin)

	var panel_box: PanelContainer = PanelContainer.new()
	panel_box.self_modulate = Color(1.0, 1.0, 1.0, 0.92)
	panel_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	margin.add_child(panel_box)
	UiPanelDecor.attach(panel_box)

	_panel = VBoxContainer.new()
	_panel.custom_minimum_size = Vector2(280.0, 0.0)
	_panel.add_theme_constant_override(&"separation", 6)
	panel_box.add_child(_panel)

	var title: Label = Label.new()
	title.text = "VESPERGRAVE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 24)
	title.add_theme_color_override(&"font_color", Color("#f2ead6"))
	title.add_theme_color_override(&"font_outline_color", Color("#0d0b14"))
	title.add_theme_constant_override(&"outline_size", 3)
	if ResourceLoader.exists(TITLE_FONT_PATH):
		title.add_theme_font_override(&"font", load(TITLE_FONT_PATH) as Font)
	_panel.add_child(title)

	_continue_btn = Button.new()
	_continue_btn.text = tr("MENU_CONTINUE")
	_continue_btn.add_theme_font_size_override(&"font_size", 10)
	_continue_btn.pressed.connect(continue_game)
	_panel.add_child(_continue_btn)

	_new_btn = Button.new()
	_new_btn.text = tr("MENU_NEW_GAME")
	_new_btn.add_theme_font_size_override(&"font_size", 10)
	_new_btn.pressed.connect(_on_new_game_pressed)
	_panel.add_child(_new_btn)

	for s: int in range(1, SaveSystem.SLOT_COUNT + 1):
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		_panel.add_child(row)

		var slot_btn: Button = Button.new()
		slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_btn.add_theme_font_size_override(&"font_size", 9)
		slot_btn.pressed.connect(_on_slot_pressed.bind(s))
		row.add_child(slot_btn)
		_slot_buttons.append(slot_btn)

		var del_btn: Button = Button.new()
		del_btn.text = tr("UI_DELETE")
		del_btn.add_theme_font_size_override(&"font_size", 9)
		del_btn.pressed.connect(_on_delete_pressed.bind(s))
		row.add_child(del_btn)
		_delete_buttons.append(del_btn)

	_settings_btn = Button.new()
	_settings_btn.text = tr("MENU_SETTINGS")
	_settings_btn.add_theme_font_size_override(&"font_size", 9)
	_settings_btn.pressed.connect(open_settings)
	_panel.add_child(_settings_btn)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override(&"font_size", 8)
	_status_label.add_theme_color_override(&"font_color", Color("#a38d72"))
	_panel.add_child(_status_label)
