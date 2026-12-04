extends GutTest
## Unit tests for CombatTuning, DamageInfo, Hitbox, Hurtbox, and Health.


func _make_box_shape(size: Vector2) -> CollisionShape2D:
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	return shape_node


func test_combat_tuning_loads_doc_values() -> void:
	var tuning: CombatTuning = load(CombatTuning.PATH) as CombatTuning
	assert_not_null(tuning)
	assert_almost_eq(tuning.slash_startup_time, 0.033, 0.001)
	assert_almost_eq(tuning.slash_active_time, 0.083, 0.001)
	assert_almost_eq(tuning.slash_cooldown, 0.36, 0.001)
	assert_almost_eq(tuning.slash_buffer_time, 0.15, 0.001)
	assert_eq(tuning.slash_horiz_size, Vector2(40, 26))
	assert_eq(tuning.slash_vert_size, Vector2(28, 40))
	assert_eq(tuning.pricket_damage(0), 4)
	assert_eq(tuning.pricket_damage(4), 12)
	assert_eq(tuning.parry_window_frames, 6)
	assert_eq(tuning.parry_flame_gain, 22)
	assert_eq(tuning.flame_hit_gain, 11)
	assert_almost_eq(tuning.remelt_hold_time, 2.0, 0.001)
	assert_eq(tuning.soul_max, 99)
	assert_eq(tuning.soul_hit_gain, 9)
	assert_eq(tuning.soul_parry_gain, 18)
	assert_eq(tuning.soul_heal_amount, 1)
	assert_eq(tuning.soul_heal_cost, 33)
	assert_eq(tuning.soul_interrupt_loss, 33)


func test_attack_id_deduplicates_hits_on_hurtbox() -> void:
	var hb: Hitbox = Hitbox.new()
	hb.collision_layer = CombatLayers.LAYER_PLAYER_HITBOX
	hb.collision_mask = CombatLayers.LAYER_ENEMY_HURTBOX
	hb.add_child(_make_box_shape(Vector2(20, 20)))
	add_child_autofree(hb)

	var hurt: Hurtbox = Hurtbox.new()
	hurt.collision_layer = CombatLayers.LAYER_ENEMY_HURTBOX
	hurt.collision_mask = CombatLayers.LAYER_PLAYER_HITBOX
	hurt.add_child(_make_box_shape(Vector2(20, 20)))
	add_child_autofree(hurt)

	var hits: Array[DamageInfo] = []
	hurt.hit_received.connect(func(info: DamageInfo, _box: Hitbox) -> void: hits.append(info))
	await get_tree().physics_frame

	var info: DamageInfo = DamageInfo.create(4, self, Vector2.RIGHT, 120.0, DamageInfo.Kind.SLASH)
	hb.activate(info)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(hits.size(), 1, "same attack_id must only damage once across multiple frames")

	# New attack_id delivers a new hit
	hb.deactivate()
	await get_tree().physics_frame
	var info2: DamageInfo = DamageInfo.create(4, self, Vector2.RIGHT, 120.0, DamageInfo.Kind.SLASH)
	hb.activate(info2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(hits.size(), 2, "new attack_id should deliver a second hit")


func test_invulnerable_hurtbox_ignores_hits() -> void:
	var hurt: Hurtbox = Hurtbox.new()
	add_child_autofree(hurt)
	hurt.invulnerable = true
	var info: DamageInfo = DamageInfo.create(1, self, Vector2.LEFT)
	assert_false(hurt.receive_hit(null, info))


func test_health_damage_heal_and_death() -> void:
	var hp: Health = Health.new()
	hp.max_hp = 8
	add_child_autofree(hp)
	hp.reset()
	watch_signals(hp)

	assert_eq(hp.apply_damage(DamageInfo.create(4, self, Vector2.RIGHT)), 4)
	assert_eq(hp.current_hp, 4)
	assert_eq(hp.heal(2), 2)
	assert_eq(hp.current_hp, 6)
	assert_eq(hp.heal(99), 2, "heal clamps at max_hp")
	assert_eq(hp.apply_damage(DamageInfo.create(10, self, Vector2.RIGHT)), 8)
	assert_true(hp.is_dead())
	assert_signal_emit_count(hp, "died", 1)
	assert_eq(hp.apply_damage(DamageInfo.create(4, self, Vector2.RIGHT)), 0, "dead entity ignores extra damage")


func test_parry_window_lasts_exact_six_frames() -> void:
	var hb: Hitbox = Hitbox.new()
	add_child_autofree(hb)
	var info: DamageInfo = DamageInfo.create(1, self, Vector2.LEFT, 0.0, DamageInfo.Kind.SLASH, true)
	hb.activate(info)
	for f: int in 6:
		assert_true(hb.is_in_parry_window(6), "frame %d should be inside 6f parry window" % f)
		await get_tree().physics_frame
	assert_false(hb.is_in_parry_window(6), "frame 6+ should be outside parry window (clash only)")
