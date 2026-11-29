extends GutTest
## GameState.abilities, `--grant=` parsing and the F4 toggle (08 §3.5, §7).

var _changes: int = 0


func before_each() -> void:
	GameState.clear_abilities()
	_changes = 0


func after_each() -> void:
	GameState.clear_abilities()


func _on_changed() -> void:
	_changes += 1


func test_starts_with_no_abilities() -> void:
	assert_true(GameState.abilities.is_empty())
	assert_false(GameState.has_ability(Ability.DASH))


func test_grant_and_revoke_emit_once_per_real_change() -> void:
	GameState.abilities_changed.connect(_on_changed)
	GameState.grant_ability(Ability.DASH)
	GameState.grant_ability(Ability.DASH) # duplicate: no change
	assert_true(GameState.has_ability(Ability.DASH))
	assert_eq(GameState.abilities.size(), 1)
	GameState.revoke_ability(Ability.GLIDE) # not owned: no change
	GameState.revoke_ability(Ability.DASH)
	assert_false(GameState.has_ability(Ability.DASH))
	assert_eq(_changes, 2)
	GameState.abilities_changed.disconnect(_on_changed)


func test_grant_arg_all_and_list() -> void:
	GameState.apply_grant_arg("all")
	assert_true(GameState.has_all_abilities())
	GameState.clear_abilities()
	GameState.apply_grant_arg("dash, glide")
	assert_eq(GameState.abilities, PackedStringArray([Ability.DASH, Ability.GLIDE]))
	assert_false(GameState.has_all_abilities())


func test_f4_toggle_grants_all_then_clears() -> void:
	DebugTools.toggle_all_abilities()
	assert_true(GameState.has_all_abilities())
	DebugTools.toggle_all_abilities()
	assert_true(GameState.abilities.is_empty())


func test_f4_with_some_abilities_grants_the_rest() -> void:
	GameState.grant_ability(Ability.DASH)
	DebugTools.toggle_all_abilities()
	assert_true(GameState.has_all_abilities())
