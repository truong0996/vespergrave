extends GutTest
## Soul gauge (D-096): GameState API, events, HUD gauge, input snapshot.


func before_each() -> void:
	GameState.reset_new_game(1)


func after_each() -> void:
	GameState.reset_new_game(1)


func test_soul_gains_clamp_at_max_and_emit_events() -> void:
	var seen: Array[int] = []
	var cb: Callable = func(cur: int, _max: int) -> void: seen.append(cur)
	EventBus.soul_changed.connect(cb)
	assert_eq(GameState.add_soul(9), 9)
	assert_eq(GameState.add_soul(200), 90, "only the room left in the gauge is gained")
	assert_true(GameState.is_soul_full())
	assert_eq(GameState.add_soul(9), 0, "full gauge gains nothing")
	assert_eq(GameState.lose_soul(33), 33)
	assert_eq(GameState.soul, 66)
	assert_eq(GameState.lose_soul(500), 66)
	assert_eq(GameState.soul, 0)
	EventBus.soul_changed.disconnect(cb)
	assert_eq(seen, [9, 99, 66, 0] as Array[int])


func test_combat_reset_empties_soul() -> void:
	GameState.set_soul(50)
	GameState.reset_combat_state()
	assert_eq(GameState.soul, 0, "dying/respawning starts with an empty gauge, like Flame")


func test_hud_gauge_tracks_soul_and_shows_the_heal_key_when_full_and_hurt() -> void:
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	GameState.set_wax(3)
	GameState.set_soul(20)
	assert_almost_eq(hud._soul_gauge.fill_ratio(), 20.0 / 99.0, 0.001)
	assert_false(hud._soul_key.visible, "less than one segment: no prompt")
	GameState.set_soul(33)
	assert_true(hud._soul_key.visible, "one segment is enough for a heal")
	GameState.set_soul(GameState.soul_max())
	assert_true(hud._soul_gauge.is_full())
	assert_true(hud._soul_key.visible, "a ready segment + missing Wax shows the heal key")
	assert_string_contains(hud._soul_key.text, "S")
	GameState.set_wax(GameState.wax_max)
	assert_false(hud._soul_key.visible, "nothing to heal -> no prompt")


func test_input_snapshot_has_heal_edge_and_hold() -> void:
	var f1: InputSnapshot = InputSnapshot.from_held({"heal": true}, {})
	var f2: InputSnapshot = InputSnapshot.from_held({"heal": true}, {"heal": true})
	assert_true(f1.heal_pressed and f1.heal_held)
	assert_true(f2.heal_held and not f2.heal_pressed)
	assert_false(f1.is_neutral())
	assert_true(SettingsConfig.REBINDABLE_ACTIONS.has("heal"), "heal is rebindable in Settings")
