class_name SettingsConfig
extends RefCounted
## Persistent user settings stored in `user://settings.cfg` (09 M4-15):
## audio volumes (Master/Music/SFX/Ambient), screenshake, EN/VI locale, and primary key rebinding.

const SETTINGS_PATH: String = "user://settings.cfg"
## GUT runs never touch the developer's own settings (keybinds/volumes), so tests give the same result on every
## machine (D-099).
const TEST_SETTINGS_PATH: String = "user://gut_settings.cfg"
const REBINDABLE_ACTIONS: PackedStringArray = ["jump", "attack", "dash", "cast", "heal", "interact", "map"]

static var config_path: String = default_config_path()


static func is_test_run() -> bool:
	for arg: String in OS.get_cmdline_args():
		if arg.contains("gut_cmdln"):
			return true
	return false


static func default_config_path() -> String:
	return TEST_SETTINGS_PATH if is_test_run() else SETTINGS_PATH
static var master_volume: float = 1.0
static var music_volume: float = 0.85
static var sfx_volume: float = 1.0
static var ambient_volume: float = 1.0
static var language: String = "en"
## Fullscreen is only forced once the player has chosen it (F11 / Settings), so `--fullscreen` on the command line
## still works on a fresh config.
static var fullscreen: bool = false
static var fullscreen_chosen: bool = false
static var _defaults_captured: bool = false
static var _default_events: Dictionary = {}


static func capture_defaults() -> void:
	if _defaults_captured:
		return
	_defaults_captured = true
	for action: String in REBINDABLE_ACTIONS:
		var evs: Array[InputEvent] = InputMap.action_get_events(action)
		var copy_list: Array[InputEvent] = []
		for e: InputEvent in evs:
			copy_list.append(e.duplicate())
		_default_events[action] = copy_list


static func load_and_apply(path: String = "") -> void:
	capture_defaults()
	var target: String = path if path != "" else config_path
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(target) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master", 1.0)), 0.0, 1.0)
		music_volume = clampf(float(cfg.get_value("audio", "music", 0.85)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
		ambient_volume = clampf(float(cfg.get_value("audio", "ambient", 1.0)), 0.0, 1.0)
		GameState.screenshake_enabled = bool(cfg.get_value("video", "screenshake", true))
		language = str(cfg.get_value("locale", "language", "en"))
		fullscreen_chosen = cfg.has_section_key("video", "fullscreen")
		fullscreen = bool(cfg.get_value("video", "fullscreen", false))
		for action: String in REBINDABLE_ACTIONS:
			if cfg.has_section_key("controls", action):
				var keycode: int = int(cfg.get_value("controls", action, 0))
				if keycode > 0:
					_apply_primary_key(action, keycode)
	apply_runtime()


static func save(path: String = "") -> void:
	var target: String = path if path != "" else config_path
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ambient", ambient_volume)
	cfg.set_value("video", "screenshake", GameState.screenshake_enabled)
	cfg.set_value("locale", "language", language)
	if fullscreen_chosen:
		cfg.set_value("video", "fullscreen", fullscreen)
	for action: String in REBINDABLE_ACTIONS:
		var kc: int = get_primary_keycode(action)
		if kc > 0:
			cfg.set_value("controls", action, kc)
	cfg.save(target)


static func apply_runtime() -> void:
	_apply_bus("Master", master_volume)
	_apply_bus("Music", music_volume)
	_apply_bus("SFX", sfx_volume)
	_apply_bus("Ambient", ambient_volume)
	var loc: String = "vi" if language == "vi" else "en"
	if TranslationServer.get_locale() != loc:
		TranslationServer.set_locale(loc)
	if fullscreen_chosen:
		_apply_window_mode()


## Switches fullscreen on/off, remembers the choice and applies it (no-op on the window when headless).
static func set_fullscreen(on: bool) -> void:
	fullscreen = on
	fullscreen_chosen = true
	_apply_window_mode()


static func is_window_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless":
		return fullscreen
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


static func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


static func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	_apply_bus("Master", master_volume)


static func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	_apply_bus("Music", music_volume)


static func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_bus("SFX", sfx_volume)


static func set_ambient_volume(val: float) -> void:
	ambient_volume = clampf(val, 0.0, 1.0)
	_apply_bus("Ambient", ambient_volume)


static func set_language(loc: String) -> void:
	language = "vi" if loc == "vi" else "en"
	TranslationServer.set_locale(language)


static func rebind_action(action: String, keycode: int) -> bool:
	capture_defaults()
	if not REBINDABLE_ACTIONS.has(action) or keycode <= 0:
		return false
	_apply_primary_key(action, keycode)
	return true


static func get_primary_keycode(action: String) -> int:
	for ev: InputEvent in InputMap.action_get_events(action):
		var kev: InputEventKey = ev as InputEventKey
		if kev != null:
			var code: int = kev.physical_keycode if kev.physical_keycode != 0 else kev.keycode
			if code != 0:
				return code
	return 0


static func get_action_key_label(action: String) -> String:
	var code: int = get_primary_keycode(action)
	if code <= 0:
		return "---"
	return OS.get_keycode_string(code)


static func reset_default_bindings() -> void:
	capture_defaults()
	for action: String in REBINDABLE_ACTIONS:
		InputMap.action_erase_events(action)
		var orig: Array = _default_events.get(action, [])
		for ev: Variant in orig:
			if ev is InputEvent:
				InputMap.action_add_event(action, (ev as InputEvent).duplicate())


static func _apply_primary_key(action: String, keycode: int) -> void:
	var non_keys: Array[InputEvent] = []
	for ev: InputEvent in InputMap.action_get_events(action):
		if not (ev is InputEventKey):
			non_keys.append(ev)
	InputMap.action_erase_events(action)
	var kev: InputEventKey = InputEventKey.new()
	kev.physical_keycode = keycode as Key
	kev.keycode = keycode as Key
	InputMap.action_add_event(action, kev)
	for extra: InputEvent in non_keys:
		InputMap.action_add_event(action, extra)


static func _apply_bus(bus_name: String, linear_val: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear_val <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear_val, 0.0001)))
