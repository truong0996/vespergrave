extends GutTest
## Unit tests for the Vesper 32 master palette files (.json, .gpl, .hex).

const PALETTE_JSON_PATH: String = "res://assets/palette/vesper32.json"
const PALETTE_GPL_PATH: String = "res://assets/palette/vesper32.gpl"
const PALETTE_HEX_PATH: String = "res://assets/palette/vesper32.hex"

const EXPECTED_SPECS: Array[Array] = [
	["N0", "0", "#0d0b14"],
	["N1", "1", "#1a1726"],
	["N2", "2", "#27243a"],
	["N3", "3", "#37344f"],
	["S0", "4", "#3e4657"],
	["S1", "5", "#545e6f"],
	["S2", "6", "#6d7889"],
	["S3", "7", "#8c96a3"],
	["S4", "8", "#b0b7bd"],
	["S5", "9", "#d3d6d2"],
	["W0", "w", "#6b5a4a"],
	["W1", "x", "#a38d72"],
	["W2", "y", "#d4c3a3"],
	["W3", "z", "#f2ead6"],
	["F0", "f", "#7a2a17"],
	["F1", "g", "#c4501f"],
	["F2", "h", "#f08a2c"],
	["F3", "i", "#ffc857"],
	["F4", "j", "#fff4c2"],
	["G0", "p", "#2e2236"],
	["G1", "q", "#4b3754"],
	["G2", "r", "#6e5578"],
	["G3", "s", "#9a84a0"],
	["B0", "b", "#3d3020"],
	["B1", "c", "#6e5634"],
	["B2", "d", "#a8844a"],
	["B3", "e", "#4f7a6a"],
	["T0", "t", "#1d3a40"],
	["T1", "u", "#2f5e5e"],
	["T2", "v", "#5d8f86"],
	["R0", "k", "#8e2c3a"],
	["M0", "m", "#4a5a3a"],
]


func _load_json_dict(path: String) -> Dictionary:
	assert_true(FileAccess.file_exists(path), "Missing file: %s" % path)
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	assert_typeof(parsed, TYPE_DICTIONARY, "Palette JSON must parse to a Dictionary")
	return parsed as Dictionary


func test_json_schema_and_32_colors() -> void:
	var data: Dictionary = _load_json_dict(PALETTE_JSON_PATH)
	assert_eq(str(data.get("name", "")), "vesper32")
	assert_eq(int(data.get("color_count", -1)), 32)
	assert_eq(str(data.get("transparent_symbol", "")), ".")
	assert_eq(str(data.get("outline_id", "")), "N0")
	assert_eq(str(data.get("outline_symbol", "")), "0")

	var colors_var: Variant = data.get("colors", [])
	assert_typeof(colors_var, TYPE_ARRAY)
	var colors: Array = colors_var as Array
	assert_eq(colors.size(), 32)

	var seen_ids: Dictionary = {}
	var seen_symbols: Dictionary = {}
	var seen_hexes: Dictionary = {}

	for i: int in range(32):
		var item_var: Variant = colors[i]
		assert_typeof(item_var, TYPE_DICTIONARY)
		var entry: Dictionary = item_var as Dictionary

		var idx: int = int(entry.get("index", -1))
		var cid: String = str(entry.get("id", ""))
		var sym: String = str(entry.get("symbol", ""))
		var hex: String = str(entry.get("hex", ""))
		var expected: Array = EXPECTED_SPECS[i]

		assert_eq(idx, i)
		assert_eq(cid, str(expected[0]))
		assert_eq(sym, str(expected[1]))
		assert_eq(hex, str(expected[2]))
		assert_ne(sym, ".")
		assert_eq(sym.length(), 1)
		assert_false(seen_ids.has(cid), "Duplicate id: %s" % cid)
		assert_false(seen_symbols.has(sym), "Duplicate symbol: %s" % sym)
		assert_false(seen_hexes.has(hex), "Duplicate hex: %s" % hex)
		seen_ids[cid] = true
		seen_symbols[sym] = true
		seen_hexes[hex] = true

		var rgb_var: Variant = entry.get("rgb", [])
		assert_typeof(rgb_var, TYPE_ARRAY)
		var rgb: Array = rgb_var as Array
		assert_eq(rgb.size(), 3)
		assert_eq(int(rgb[0]), hex.substr(1, 2).hex_to_int())
		assert_eq(int(rgb[1]), hex.substr(3, 2).hex_to_int())
		assert_eq(int(rgb[2]), hex.substr(5, 2).hex_to_int())


func test_ramps_limits_and_faction_rules() -> void:
	var data: Dictionary = _load_json_dict(PALETTE_JSON_PATH)
	var colors: Array = data["colors"] as Array
	var by_id: Dictionary = {}
	for item_var: Variant in colors:
		var entry: Dictionary = item_var as Dictionary
		by_id[str(entry["id"])] = entry

	var expected_counts: Dictionary = {
		"N": 4,
		"S": 6,
		"W": 4,
		"F": 5,
		"G": 4,
		"B": 4,
		"T": 3,
		"R": 1,
		"M": 1,
	}
	var ramps_var: Variant = data.get("ramps", {})
	assert_typeof(ramps_var, TYPE_DICTIONARY)
	var ramps: Dictionary = ramps_var as Dictionary
	assert_eq(ramps.size(), 9)

	var total_in_ramps: int = 0
	for ramp_key_var: Variant in expected_counts.keys():
		var ramp_key: String = str(ramp_key_var)
		assert_true(ramps.has(ramp_key), "Missing ramp: %s" % ramp_key)
		var ramp: Dictionary = ramps[ramp_key] as Dictionary
		var ids: Array = ramp["ids"] as Array
		var syms: Array = ramp["symbols"] as Array
		assert_eq(ids.size(), int(expected_counts[ramp_key]))
		assert_eq(syms.size(), ids.size())
		total_in_ramps += ids.size()
		for j: int in range(ids.size()):
			var cid: String = str(ids[j])
			assert_true(by_id.has(cid))
			var c_entry: Dictionary = by_id[cid] as Dictionary
			assert_eq(str(c_entry["ramp"]), ramp_key)
			assert_eq(str(c_entry["symbol"]), str(syms[j]))
	assert_eq(total_in_ramps, 32)

	var limits: Dictionary = data["limits"] as Dictionary
	assert_eq(int(limits.get("tile", -1)), 6)
	assert_eq(int(limits.get("character", -1)), 8)
	assert_eq(int(limits.get("boss", -1)), 12)
	assert_eq(int(limits.get("parallax_layer", -1)), 6)
	assert_eq(int(limits.get("screen", -1)), 16)

	var rules: Dictionary = data["rules"] as Dictionary
	assert_eq(str(rules.get("outline_color_id", "")), "N0")
	var forbidden: Dictionary = rules["forbidden_ramps_by_tag"] as Dictionary
	assert_eq(forbidden["enemy"] as Array, ["F"])
	assert_eq(forbidden["gloam"] as Array, ["F"])
	assert_eq(forbidden["friendly"] as Array, ["G"])
	assert_eq(forbidden["interactable"] as Array, ["G"])


func test_gpl_matches_json() -> void:
	var data: Dictionary = _load_json_dict(PALETTE_JSON_PATH)
	var colors: Array = data["colors"] as Array
	assert_true(FileAccess.file_exists(PALETTE_GPL_PATH))
	var raw: String = FileAccess.get_file_as_string(PALETTE_GPL_PATH)
	var lines: PackedStringArray = raw.split("\n", false)
	assert_true(lines.size() >= 35)
	assert_eq(lines[0].strip_edges(), "GIMP Palette")
	assert_eq(lines[1].strip_edges(), "Name: Vesper 32")

	var color_lines: Array[String] = []
	for idx: int in range(lines.size()):
		var line: String = lines[idx].strip_edges()
		if line.is_empty() or line.begins_with("#") or line == "GIMP Palette" or line.begins_with("Name:") or line.begins_with("Columns:"):
			continue
		color_lines.append(line)

	assert_eq(color_lines.size(), 32)
	for i: int in range(32):
		var parts: PackedStringArray = color_lines[i].split("\t", false)
		assert_eq(parts.size(), 2, "GPL color line %d should have RGB<tab>label" % i)
		var rgb_tokens: PackedStringArray = parts[0].strip_edges().split(" ", false)
		assert_eq(rgb_tokens.size(), 3)
		var entry: Dictionary = colors[i] as Dictionary
		var expected_rgb: Array = entry["rgb"] as Array
		assert_eq(int(rgb_tokens[0]), int(expected_rgb[0]))
		assert_eq(int(rgb_tokens[1]), int(expected_rgb[1]))
		assert_eq(int(rgb_tokens[2]), int(expected_rgb[2]))
		assert_true(parts[1].begins_with("%s [%s]" % [str(entry["id"]), str(entry["symbol"])]))


func test_hex_matches_json() -> void:
	var data: Dictionary = _load_json_dict(PALETTE_JSON_PATH)
	var colors: Array = data["colors"] as Array
	assert_true(FileAccess.file_exists(PALETTE_HEX_PATH))
	var raw: String = FileAccess.get_file_as_string(PALETTE_HEX_PATH)
	var lines: PackedStringArray = raw.split("\n", false)
	assert_eq(lines.size(), 32)
	for i: int in range(32):
		var line: String = lines[i].strip_edges()
		assert_eq(line.length(), 6)
		assert_eq(line, line.to_lower())
		assert_false(line.begins_with("#"))
		var entry: Dictionary = colors[i] as Dictionary
		assert_eq("#" + line, str(entry["hex"]))
