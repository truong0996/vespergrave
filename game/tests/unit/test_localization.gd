extends GutTest
## AGENTS §2: every player-facing string goes through data/strings/strings.csv (EN + VN).

const CSV_PATH: String = "res://data/strings/strings.csv"
## Literal UI text that is intentionally not translated (proper nouns / logo).
const ALLOWED_LITERALS: PackedStringArray = ["VESPERGRAVE"]


func _csv_rows() -> Dictionary:
	var rows: Dictionary = {}
	var f: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	f.get_csv_line() # header
	while not f.eof_reached():
		var line: PackedStringArray = f.get_csv_line()
		if line.size() >= 3 and line[0] != "":
			rows[line[0]] = line
	return rows


func _gd_files(dir: String, out: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_gd_files(dir.path_join(sub), out)
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))


func _sources() -> Dictionary:
	var files: PackedStringArray = []
	_gd_files("res://src", files)
	var out: Dictionary = {}
	for path: String in files:
		if path.begins_with("res://src/debug/"):
			continue # developer-only overlays
		out[path] = FileAccess.get_file_as_string(path)
	return out


func test_every_row_has_english_and_vietnamese() -> void:
	for key: String in _csv_rows().keys():
		var row: PackedStringArray = _csv_rows()[key]
		assert_ne(row[1].strip_edges(), "", "%s: EN missing" % key)
		assert_ne(row[2].strip_edges(), "", "%s: VN missing" % key)


func test_every_key_used_in_code_exists() -> void:
	var rows: Dictionary = _csv_rows()
	var re: RegEx = RegEx.create_from_string("(?:\\btr|UiText\\.t)\\(\"([A-Z0-9_]+)\"")
	var src: Dictionary = _sources()
	for path: String in src.keys():
		for m: RegExMatch in re.search_all(str(src[path])):
			assert_true(rows.has(m.get_string(1)), "%s uses missing key %s" % [path, m.get_string(1)])
	for boss_key: String in ["BOSS_LYCHGATE_SENTINEL", "BOSS_SNUFFER", "BOSS_GRAVEWARDEN"]:
		assert_true(rows.has(boss_key))


func test_action_placeholders_name_real_input_actions() -> void:
	var re: RegEx = RegEx.create_from_string("\\{act:([a-z_]+)\\}")
	for row: PackedStringArray in _csv_rows().values():
		for col: int in [1, 2]:
			for m: RegExMatch in re.search_all(row[col]):
				assert_true(InputMap.has_action(m.get_string(1)), "%s: unknown action %s" % [row[0], m.get_string(1)])
	assert_false(UiText.t("UI_TALK").contains("{act:"), "placeholders are substituted")


func test_no_hardcoded_player_facing_text_assignments() -> void:
	# `.text = "<letters>"` / `.text = "... %s" % x` bypasses the string table.
	var re: RegEx = RegEx.create_from_string("\\.text\\s*=\\s*\"([^\"]*[A-Za-z][^\"]*)\"")
	var fmt_spec: RegEx = RegEx.create_from_string("%[-0-9.]*[sdfx%]")
	var fmt_re: RegEx = RegEx.create_from_string("[A-Za-z]")
	var src: Dictionary = _sources()
	for path: String in src.keys():
		for m: RegExMatch in re.search_all(str(src[path])):
			var literal: String = m.get_string(1)
			if ALLOWED_LITERALS.has(literal) or not fmt_re.search(fmt_spec.sub(literal, "", true)):
				continue # pure format strings such as "%s: %d" carry no words
			fail_test("%s: hardcoded UI text \"%s\"" % [path, literal])
	pass_test("scanned %d scripts" % src.size())


func test_every_slice_room_has_a_localized_name() -> void:
	for room_id: String in MapLayout.CELLS.keys():
		assert_ne(UiText.room_name(room_id), room_id.to_upper(), "ROOM_%s missing" % room_id.to_upper())
