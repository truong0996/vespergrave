extends GutTest
## Unit tests for SaveSystem JSON round-trip, 3-slot management, migration, and TitleMenu.

const TEST_SAVE_DIR: String = "user://test_saves_m3/"


func before_each() -> void:
	SaveSystem.save_dir = TEST_SAVE_DIR
	for s: int in range(1, SaveSystem.SLOT_COUNT + 1):
		SaveSystem.delete_slot(s)
	GameState.reset_new_game(1)


func after_each() -> void:
	for s: int in range(1, SaveSystem.SLOT_COUNT + 1):
		SaveSystem.delete_slot(s)
	SaveSystem.save_dir = "user://"
	GameState.reset_new_game(1)


func test_save_load_round_trip_preserves_all_08_schema_fields() -> void:
	GameState.active_slot = 2
	GameState.play_time_sec = 456.0
	GameState.wax_max = 7
	GameState.wax = 4
	GameState.thread_count = 3
	GameState.pricket_level = 2
	GameState.abilities = PackedStringArray(["dash", "wall_cling"])
	GameState.spells = {"spell_shot": 2}
	GameState.wax_shards = 3
	GameState.inches = 5
	GameState.sigils_owned = PackedStringArray(["kindling", "quick_melt"])
	GameState.sigils_equipped = PackedStringArray(["kindling"])
	GameState.obol = 340
	GameState.flame = 50
	GameState.soul = 45
	GameState.respawn = {"room_id": "t_soulslike", "altar_id": "votive_altar_5_20"}
	GameState.remnant = {"room_id": "t_soulslike_boss", "x": 120.0, "y": 288.0, "obol": 85}
	GameState.flags = {"t_soulslike/breakable_wall_43_17": true, "t_soulslike/unique_pilgrim_29_20": true}
	GameState.map_data = {"regions_owned": ["r0"], "rooms_visited": ["t_soulslike"], "pins": []}
	GameState.deaths = 4

	assert_eq(SaveSystem.save_slot(2), OK)
	assert_true(SaveSystem.has_save(2))

	# Verify JSON structure on disk matches 08 §4
	var raw: Dictionary = SaveSystem.read_raw_slot(2)
	assert_eq(int(raw["version"]), SaveSystem.SAVE_VERSION)
	assert_true(raw.has("saved_at"))
	assert_eq(int(raw["play_time_sec"]), 456)
	assert_eq(int(raw["stats"]["deaths"]), 4)

	# Wipe runtime state and reload
	GameState.reset_new_game(1)
	assert_eq(GameState.obol, 0)
	assert_true(SaveSystem.load_slot(2))
	assert_eq(GameState.active_slot, 2)
	assert_eq(GameState.wax_max, 7)
	assert_eq(GameState.wax, 7, "load starts at full wax")
	assert_eq(GameState.thread_count, 3)
	assert_eq(GameState.pricket_level, 2)
	assert_eq(GameState.abilities, PackedStringArray(["dash", "wall_cling"]))
	assert_eq(GameState.get_spell_level("spell_shot"), 2)
	assert_eq(GameState.wax_shards, 3)
	assert_eq(GameState.inches, 5)
	assert_eq(GameState.sigils_equipped, PackedStringArray(["kindling"]))
	assert_eq(GameState.obol, 340)
	assert_eq(GameState.flame_cap, 66, "Remnant present caps Flame at 66 on load")
	assert_eq(GameState.soul, 45, "Soul survives save/load (D-096)")
	assert_eq(GameState.respawn["room_id"], "t_soulslike")
	assert_eq(int(GameState.remnant["obol"]), 85)
	assert_true(GameState.has_flag("t_soulslike/breakable_wall_43_17"))
	assert_eq(GameState.deaths, 4)


func test_migrate_upgrades_v0_save() -> void:
	var old: Dictionary = {"version": 0, "player": {"obol": 50}}
	var migrated: Dictionary = SaveSystem.migrate(old)
	assert_eq(int(migrated["version"]), 1)
	assert_true(migrated.has("stats"))
	assert_true(migrated.has("remnant"))
	assert_true(migrated.has("flags"))


func test_three_slots_and_title_menu_flow() -> void:
	var menu: TitleMenu = TitleMenu.new()
	add_child_autofree(menu)
	await get_tree().process_frame
	assert_eq(menu.continue_game(), 0, "no saves -> continue returns 0")

	menu.start_new_game(1)
	GameState.add_obol(100)
	SaveSystem.save_slot(1)

	menu.start_new_game(3)
	GameState.add_obol(250)
	SaveSystem.save_slot(3)

	var slots: Array[Dictionary] = SaveSystem.list_slots()
	assert_true(slots[0]["exists"])
	assert_false(slots[1]["exists"])
	assert_true(slots[2]["exists"])

	menu.load_slot(1)
	assert_eq(GameState.obol, 100)
	menu.delete_slot(1)
	assert_false(SaveSystem.has_save(1))
