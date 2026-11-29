extends GutTest
## Integration test wrapping ValidateMap (`res://src/tools/validate_map.gd`, 08 §8, 09 M4-14).


func test_validate_map_reports_zero_errors_all_28_rooms_and_all_pickups_reachable() -> void:
	var report: Dictionary = ValidateMap.validate_all()
	assert_eq(report["errors"], PackedStringArray(), "validate_map must find zero errors or softlocks")
	assert_eq(int(report["room_count"]), 28)
	assert_eq((report["reachable_rooms"] as Array).size(), 28, "all 28 R0+R1 rooms reachable with progression gates")
	assert_true((report["abilities"] as Array).has("dash"))
	assert_true((report["abilities"] as Array).has("ignite"))


func test_withholding_a_gate_key_blocks_what_it_guards() -> void:
	# Negative checks: the simulation really models gates/veils instead of walking every door.
	var asciis: Dictionary = {}
	for region: String in ["r0", "r1"]:
		for f: String in AsciiRoomImporter.list_ascii_files("res://rooms/ascii/%s" % region):
			var a: AsciiRoom = AsciiRoom.parse(FileAccess.get_file_as_string(f))
			asciis[a.room_id] = a
	var no_sentinel: Dictionary = ValidateMap.simulate(asciis, PackedStringArray(["boss:boss_lychgate_sentinel"]))
	assert_false((no_sentinel["rooms"] as Array).has("r1_01"), "Sentinel gate in r0_07 blocks R1")
	var no_warden: Dictionary = ValidateMap.simulate(asciis, PackedStringArray(["boss:boss_gravewarden"]))
	assert_false((no_warden["pickups"] as Array).has("ignite"), "Ignite is behind the Gravewarden")


func test_canal_is_a_one_way_shortcut_after_dash() -> void:
	# D-066: r1_02's floor hatch only opens from the canal, so the canal cannot skip Snuffer #1 + the dash gap.
	var asciis: Dictionary = {}
	for region: String in ["r0", "r1"]:
		for f: String in AsciiRoomImporter.list_ascii_files("res://rooms/ascii/%s" % region):
			var a: AsciiRoom = AsciiRoom.parse(FileAccess.get_file_as_string(f))
			asciis[a.room_id] = a
	var no_dash: Dictionary = ValidateMap.simulate(asciis, PackedStringArray(["ability:dash"]))
	assert_false((no_dash["rooms"] as Array).has("r1_12"))
	assert_false((no_dash["rooms"] as Array).has("r1_09"))
	var report: Dictionary = ValidateMap.validate_all()
	assert_eq((report["warnings"] as PackedStringArray).size(), 0, "\n".join(report["warnings"] as PackedStringArray))
