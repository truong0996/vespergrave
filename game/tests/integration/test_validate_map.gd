extends GutTest
## Integration test wrapping ValidateMap (`res://src/tools/validate_map.gd`, 08 §8, 09 M4-14).


func test_validate_map_reports_zero_errors_all_28_rooms_and_all_pickups_reachable() -> void:
	var report: Dictionary = ValidateMap.validate_all()
	assert_eq(report["errors"], PackedStringArray(), "validate_map must find zero errors or softlocks")
	assert_eq(int(report["room_count"]), 28)
	assert_eq((report["reachable_rooms"] as Array).size(), 28, "all 28 R0+R1 rooms reachable with progression gates")
	assert_true((report["abilities"] as Array).has("dash"))
	assert_true((report["abilities"] as Array).has("ignite"))
