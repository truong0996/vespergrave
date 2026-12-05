extends GutTest
## Tests for M4-15 Menus & Settings (audio volume, key rebinding, screenshake, EN/VI language, ConfigFile round-trip).

const TEST_CFG: String = "user://test_settings.cfg"

var _prev_locale: String = "en"


func before_each() -> void:
	_prev_locale = TranslationServer.get_locale()
	SettingsConfig.capture_defaults()
	SettingsConfig.config_path = TEST_CFG
	if FileAccess.file_exists(TEST_CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	SettingsConfig.reset_default_bindings()
	SettingsConfig.set_master_volume(1.0)
	SettingsConfig.set_music_volume(0.85)
	SettingsConfig.set_sfx_volume(1.0)
	SettingsConfig.set_ambient_volume(1.0)
	SettingsConfig.set_language("en")
	SettingsConfig.fullscreen = false
	SettingsConfig.fullscreen_chosen = false
	GameState.screenshake_enabled = true


func after_each() -> void:
	get_tree().paused = false
	if FileAccess.file_exists(TEST_CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	SettingsConfig.reset_default_bindings()
	SettingsConfig.set_master_volume(1.0)
	SettingsConfig.set_ambient_volume(1.0)
	SettingsConfig.set_language(_prev_locale)
	SettingsConfig.config_path = SettingsConfig.default_config_path()
	SettingsConfig.fullscreen = false
	SettingsConfig.fullscreen_chosen = false
	GameState.screenshake_enabled = true


func test_settings_persist_volume_shake_locale_and_key_rebinding() -> void:
	SettingsConfig.set_master_volume(0.5)
	SettingsConfig.set_music_volume(0.25)
	SettingsConfig.set_sfx_volume(0.75)
	SettingsConfig.set_ambient_volume(0.4)
	GameState.screenshake_enabled = false
	SettingsConfig.set_language("vi")
	assert_eq(TranslationServer.get_locale(), "vi")
	assert_true(SettingsConfig.rebind_action("attack", KEY_F))
	assert_eq(SettingsConfig.get_primary_keycode("attack"), KEY_F)
	SettingsConfig.save(TEST_CFG)

	# Reset in memory, then reload from TEST_CFG
	SettingsConfig.set_master_volume(1.0)
	SettingsConfig.set_ambient_volume(1.0)
	SettingsConfig.set_language("en")
	GameState.screenshake_enabled = true
	SettingsConfig.reset_default_bindings()
	assert_ne(SettingsConfig.get_primary_keycode("attack"), KEY_F)

	SettingsConfig.load_and_apply(TEST_CFG)
	assert_almost_eq(SettingsConfig.master_volume, 0.5, 0.01)
	assert_almost_eq(SettingsConfig.music_volume, 0.25, 0.01)
	assert_almost_eq(SettingsConfig.sfx_volume, 0.75, 0.01)
	assert_almost_eq(SettingsConfig.ambient_volume, 0.4, 0.01)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambient"))), 0.4, 0.02, "Ambient slider drives the Ambient bus")
	assert_false(GameState.screenshake_enabled)
	assert_eq(TranslationServer.get_locale(), "vi")
	assert_eq(SettingsConfig.get_primary_keycode("attack"), KEY_F)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.5, 0.02)

	SettingsConfig.reset_default_bindings()
	assert_ne(SettingsConfig.get_primary_keycode("attack"), KEY_F)


func test_pause_and_title_menus_open_settings_and_localize() -> void:
	var holder: Node = Node.new()
	add_child_autofree(holder)
	var pause_menu: PauseMenu = PauseMenu.new()
	holder.add_child(pause_menu)
	pause_menu.open()
	assert_true(pause_menu.visible)
	assert_true(get_tree().paused)
	assert_eq(pause_menu._resume_btn.text, "Resume")

	var settings: SettingsMenu = pause_menu.open_settings()
	assert_true(settings.visible)
	SettingsConfig.set_language("vi")
	settings.close()
	assert_false(settings.visible)
	assert_eq(pause_menu._resume_btn.text, "Tiếp tục chơi")
	pause_menu.close()
	assert_false(get_tree().paused)


func test_fullscreen_choice_is_saved_and_only_forced_once_chosen() -> void:
	SettingsConfig.save()
	var fresh: ConfigFile = ConfigFile.new()
	assert_eq(fresh.load(TEST_CFG), OK)
	assert_false(fresh.has_section_key("video", "fullscreen"), "untouched config leaves --fullscreen alone")
	SettingsConfig.set_fullscreen(true)
	assert_true(SettingsConfig.fullscreen_chosen)
	SettingsConfig.save()
	SettingsConfig.fullscreen = false
	SettingsConfig.fullscreen_chosen = false
	SettingsConfig.load_and_apply()
	assert_true(SettingsConfig.fullscreen, "saved choice restored")
	assert_true(SettingsConfig.fullscreen_chosen)


func test_settings_menu_has_a_fullscreen_toggle() -> void:
	var menu: SettingsMenu = SettingsMenu.new()
	add_child_autofree(menu)
	menu.open_menu()
	assert_string_contains(menu._fullscreen_btn.text, "F11")
	menu._fullscreen_btn.pressed.emit()
	assert_true(SettingsConfig.fullscreen, "button turns fullscreen on")
	assert_true(SettingsConfig.is_window_fullscreen())


func test_gut_runs_never_use_the_developer_settings_file() -> void:
	assert_true(SettingsConfig.is_test_run(), "GUT command line detected")
	assert_eq(SettingsConfig.default_config_path(), SettingsConfig.TEST_SETTINGS_PATH,
		"saved keybinds/volumes of whoever runs the tests must not leak in (D-099)")
