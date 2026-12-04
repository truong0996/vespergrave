extends GutTest
## HD combat / movement VFX (D-071): FxRibbon, FxSparks, FxSlashArc, FxImpact, FxDashWind and the `Fx` spawner.
## Effects are stepped by hand (`step()`), so every number is deterministic.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _root: Node2D
var _player: Player


func before_each() -> void:
	Hitstop.clear()
	GameState.clear_abilities()
	GameState.reset_combat_state()
	InputManager.stop_script()
	InputManager.snapshot = InputSnapshot.new()
	_root = Node2D.new()
	add_child_autofree(_root)
	Fx.container_override = _root
	_player = PLAYER_SCENE.instantiate() as Player
	_root.add_child(_player)
	_player.set_physics_process(false)
	_player.position = Vector2(100.0, 100.0)


func after_each() -> void:
	Fx.container_override = null
	InputManager.snapshot = InputSnapshot.new()


func _children_of(type_script: GDScript) -> Array[Node]:
	var out: Array[Node] = []
	for c: Node in _root.get_children():
		if c.get_script() == type_script:
			out.append(c)
	return out


func test_tuning_loads_from_tres_with_sane_values() -> void:
	var t: FxTuning = load(FxTuning.PATH) as FxTuning
	assert_not_null(t)
	assert_gt(t.dash_ribbon_count, 2, "dash wind needs several ribbons")
	assert_gt(t.slash_sweep_frames, 0)
	assert_gt(t.slash_fade_frames, 0)
	assert_gt(t.slash_span_deg, 90.0)
	assert_gt(t.parry_spark_count, t.hit_spark_count, "parry burst is bigger than a normal hit")


func test_ribbon_follows_target_state_then_drains_and_frees() -> void:
	_player.state_name = &"flicker"
	var ribbon: FxRibbon = FxRibbon.new()
	ribbon.target = _player
	ribbon.follow_state = &"flicker"
	ribbon.life_frames = 6
	_root.add_child(ribbon)
	for i: int in 5:
		_player.position.x += 6.0
		ribbon.step()
	assert_eq(ribbon.point_count(), 5, "one sample per frame while the target is dashing")
	assert_false(ribbon.released)
	_player.state_name = &"run" # dash ended
	ribbon.step()
	assert_true(ribbon.released)
	for i: int in 10:
		ribbon.step()
		if ribbon.is_queued_for_deletion():
			break
	assert_true(ribbon.is_queued_for_deletion(), "drained ribbon frees itself")


func test_ribbon_without_follow_state_keeps_sampling_until_target_freed() -> void:
	var ribbon: FxRibbon = FxRibbon.new()
	ribbon.target = _player
	ribbon.life_frames = 20
	_root.add_child(ribbon)
	for i: int in 4:
		ribbon.step()
	assert_eq(ribbon.point_count(), 4)
	assert_false(ribbon.released)


func test_sparks_emit_expire_and_free() -> void:
	var sparks: FxSparks = FxSparks.new()
	var spec: FxSparks.Spec = FxSparks.Spec.new()
	spec.life_min = 3
	spec.life_max = 5
	_root.add_child(sparks)
	sparks.emit(spec, Vector2(10.0, 10.0), 0.0, 12)
	assert_eq(sparks.count(), 12)
	for i: int in 6:
		sparks.step()
	assert_eq(sparks.count(), 0)
	assert_true(sparks.is_queued_for_deletion(), "a non-persistent emitter frees itself when empty")


func test_sparks_persistent_emitter_stays_alive() -> void:
	var sparks: FxSparks = FxSparks.new()
	sparks.persistent = true
	_root.add_child(sparks)
	sparks.step()
	assert_false(sparks.is_queued_for_deletion())


func test_sparks_move_along_emit_direction_and_gravity_pulls_down() -> void:
	var sparks: FxSparks = FxSparks.new()
	var spec: FxSparks.Spec = FxSparks.Spec.new()
	spec.spread = 0.0
	spec.speed_min = 120.0
	spec.speed_max = 120.0
	spec.life_min = 30
	spec.life_max = 30
	spec.drag = 0.0
	spec.gravity = 600.0
	_root.add_child(sparks)
	sparks.emit(spec, Vector2.ZERO, 0.0, 1)
	for i: int in 10:
		sparks.step()
	var p: FxSparks.Particle = sparks._particles[0]
	assert_almost_eq(p.pos.x, 20.0, 0.5, "120 px/s for 10 frames")
	assert_gt(p.pos.y, 3.0, "gravity pulled it down")


func test_slash_arc_head_eases_from_start_to_end() -> void:
	var arc: FxSlashArc = FxSlashArc.new()
	arc.a_start = -1.0
	arc.a_end = 1.0
	arc.sweep_frames = 4
	_root.add_child(arc)
	assert_almost_eq(arc.angle_at(0.0), -1.0, 0.0001)
	assert_almost_eq(arc.angle_at(4.0), 1.0, 0.0001)
	assert_almost_eq(arc.angle_at(99.0), 1.0, 0.0001, "clamped after the sweep")
	assert_gt(arc.angle_at(2.0), 0.0, "ease-out: past the midpoint at half time")
	assert_lt(arc.angle_at(1.0), arc.angle_at(2.0))


func test_slash_arc_lives_its_lifetime_then_frees() -> void:
	var arc: FxSlashArc = FxSlashArc.new()
	arc.sweep_frames = 3
	arc.fade_frames = 4
	arc.embers_per_frame = 2
	_root.add_child(arc)
	for i: int in arc.lifetime_frames() - 2:
		arc.step()
	assert_false(arc.is_queued_for_deletion(), "still visible during the fade")
	for i: int in 30:
		arc.step()
		# Nothing advances physics in this test, so the embers child is stepped by hand too.
		for c: Node in arc.get_children():
			if c is FxSparks:
				(c as FxSparks).step()
	assert_true(arc.is_queued_for_deletion(), "frees once the sweep, the fade and every ember are done")


func test_impact_frees_after_its_frames() -> void:
	var fx: FxImpact = FxImpact.new()
	fx.frames = 5
	_root.add_child(fx)
	for i: int in 5:
		fx.step()
	assert_false(fx.is_queued_for_deletion())
	fx.step()
	assert_true(fx.is_queued_for_deletion())


func test_dash_spawns_wind_ribbons_arcs_and_dust() -> void:
	_player.state_name = &"flicker"
	Fx.dash(_player, 1)
	var winds: Array[Node] = _children_of(FxDashWind)
	assert_eq(winds.size(), 1)
	var wind: FxDashWind = winds[0] as FxDashWind
	assert_eq(wind.get_children().filter(func(n: Node) -> bool: return n is FxRibbon).size(),
			FxTuning.load_default().dash_ribbon_count, "ribbons are children of the wind controller")
	assert_eq(_children_of(FxSlashArc).size(), FxTuning.load_default().dash_start_arcs, "air-displacement arcs")


func test_dash_wind_stops_emitting_and_frees_after_dash() -> void:
	_player.state_name = &"flicker"
	Fx.dash(_player, -1)
	var wind: FxDashWind = _children_of(FxDashWind)[0] as FxDashWind
	for i: int in 4:
		_player.position.x -= 6.0
		wind.step()
		for c: Node in wind.get_children():
			if c is FxRibbon:
				(c as FxRibbon).step()
	assert_false(wind.is_queued_for_deletion())
	_player.state_name = &"run"
	for i: int in 60:
		wind.step()
		for c: Node in wind.get_children():
			if c is FxRibbon:
				(c as FxRibbon).step()
			elif c is FxSparks:
				(c as FxSparks).step()
		if wind.is_queued_for_deletion():
			break
	assert_true(wind.is_queued_for_deletion(), "wind frees itself once the dash is over and the trail drained")


func test_entering_flicker_state_spawns_dash_wind() -> void:
	GameState.grant_ability(Ability.DASH)
	_player.set_physics_process(true)
	InputManager.snapshot.dash_pressed = true
	InputManager.snapshot.move_x = 1.0
	_player.request_state(&"flicker")
	assert_eq(_children_of(FxDashWind).size(), 1, "the Flicker state itself triggers the wind")


func test_slash_spawns_one_arc_per_swing_for_every_direction() -> void:
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		for variant: int in 2:
			var before: int = _children_of(FxSlashArc).size()
			Fx.slash(_player, dir, variant, 40.0)
			assert_eq(_children_of(FxSlashArc).size(), before + 1, "dir %s variant %d" % [dir, variant])


func test_slash_variants_sweep_in_opposite_directions() -> void:
	Fx.slash(_player, Vector2.RIGHT, 0, 40.0)
	Fx.slash(_player, Vector2.RIGHT, 1, 40.0)
	var arcs: Array[Node] = _children_of(FxSlashArc)
	var a: FxSlashArc = arcs[0] as FxSlashArc
	var b: FxSlashArc = arcs[1] as FxSlashArc
	assert_lt(a.a_start, a.a_end, "A sweeps top to bottom")
	assert_gt(b.a_start, b.a_end, "B sweeps bottom to top")


func test_slash_facing_left_is_mirrored_not_reversed() -> void:
	Fx.slash(_player, Vector2.LEFT, 0, 40.0)
	var arc: FxSlashArc = _children_of(FxSlashArc)[0] as FxSlashArc
	# Mirrored about the vertical axis: the arc is centred on PI, still starting at the top (screen y negative).
	assert_almost_eq((arc.a_start + arc.a_end) * 0.5, PI, 0.0001)
	assert_lt(sin(arc.a_start), 0.0, "variant A starts on the upper side whichever way Taper faces")
	assert_gt(sin(arc.a_end), 0.0)


func test_slash_smear_is_flattened_along_the_hitboxs_short_axis() -> void:
	Fx.slash(_player, Vector2.RIGHT, 0, 40.0)
	Fx.slash(_player, Vector2.UP, 0, 40.0)
	var arcs: Array[Node] = _children_of(FxSlashArc)
	var side: FxSlashArc = arcs[0] as FxSlashArc
	var up: FxSlashArc = arcs[1] as FxSlashArc
	assert_eq(side.squash.x, 1.0)
	assert_lt(side.squash.y, 1.0, "sideways swing: hitbox is 26 tall, so the smear is flat")
	assert_eq(up.squash.y, 1.0)
	assert_lt(up.squash.x, 1.0, "upward swing: hitbox is 28 wide, so the smear is narrow")


func test_slash_radius_matches_hitbox_reach() -> void:
	Fx.slash(_player, Vector2.RIGHT, 0, 40.0)
	var arc: FxSlashArc = _children_of(FxSlashArc)[0] as FxSlashArc
	assert_almost_eq(arc.radius, 38.0, 0.001)


func test_combat_slash_activation_spawns_the_smear_with_real_geometry() -> void:
	_player.set_physics_process(true)
	_player.combat.slash_dir = Vector2.RIGHT
	_player.combat._configure_slash_geometry()
	_player.combat._activate_slash(60)
	var arcs: Array[Node] = _children_of(FxSlashArc)
	assert_eq(arcs.size(), 1)
	var expected: float = _player.combat.tuning.slash_horiz_offset + _player.combat.tuning.slash_horiz_size.x * 0.5
	assert_almost_eq((arcs[0] as FxSlashArc).radius, expected - 2.0, 2.0, "smear radius follows the configured hitbox")


func test_hit_parry_and_clang_spawn_expected_layers() -> void:
	Fx.hit(get_tree(), Vector2(50.0, 50.0), Vector2.RIGHT)
	assert_eq(_children_of(FxImpact).size(), 1)
	assert_eq(_children_of(FxSparks).size(), 2, "warm sparks + Gloam smoke")
	Fx.parry(get_tree(), Vector2(50.0, 50.0), Vector2.RIGHT)
	assert_eq(_children_of(FxImpact).size(), 2)
	var before: int = _children_of(FxSparks).size()
	Fx.clang(get_tree(), Vector2(50.0, 50.0), Vector2.RIGHT)
	assert_eq(_children_of(FxSparks).size(), before + 1)


func test_hit_smoke_uses_gloam_colours_and_no_flame_ramp() -> void:
	# 11 §2: enemies never show the warm F ramp; their bleed-out is Gloam (G) and rises.
	Fx.hit(get_tree(), Vector2.ZERO, Vector2.RIGHT)
	var smoke: FxSparks = null
	for s: Node in _children_of(FxSparks):
		var sp: FxSparks = s as FxSparks
		if sp._particles.size() > 0 and sp._particles[0].spec.kind == FxSparks.Kind.DOT:
			smoke = sp
	assert_not_null(smoke)
	var spec: FxSparks.Spec = smoke._particles[0].spec
	assert_eq(spec.color_a, FxColors.G4)
	assert_eq(spec.color_b, FxColors.G1)
	assert_lt(spec.gravity, 0.0, "Gloam smoke climbs")


func test_fx_is_noop_without_container() -> void:
	Fx.container_override = null
	RoomManager.current_room = null
	# current_scene (the GUT runner) exists, so effects fall back to it; clean up what we spawn.
	var scene: Node = get_tree().current_scene
	var before: int = scene.get_child_count() if scene != null else 0
	Fx.hit(get_tree(), Vector2.ZERO, Vector2.RIGHT)
	if scene != null:
		for i: int in range(scene.get_child_count() - 1, before - 1, -1):
			scene.get_child(i).queue_free()
	pass_test("no crash without a RoomManager room")


## Regression: `draw_polygon` logged "Invalid polygon data, triangulation failed" for the zero-area quads at the
## tail of the crescent (profile 0 -> inner edge == outer edge) and for flattened ellipses.
func test_slash_arc_draws_without_degenerate_polygons() -> void:
	var squashes: Array[Vector2] = [Vector2.ONE, Vector2(1.0, 0.5), Vector2(0.5, 1.0), Vector2(1.0, 0.0),
		Vector2(1.0, 0.001), Vector2(0.0, 0.0)]
	for sq: Vector2 in squashes:
		for thick: float in [15.0, 0.0, 0.05]:
			var arc: FxSlashArc = FxSlashArc.new()
			arc.squash = sq
			arc.thickness = thick
			arc.center = Vector2(100.0, 100.0)
			arc.a_start = -1.0
			arc.a_end = 1.0
			_root.add_child(arc)
			for _i: int in arc.lifetime_frames():
				arc.step()
				await get_tree().process_frame
			assert_true(true, "squash %s thickness %s drew all frames" % [sq, thick])
			if is_instance_valid(arc):
				arc.queue_free()



func test_candle_flame_size_follows_flame_fill() -> void:
	var t: FxTuning = FxTuning.load_default()
	var empty: float = FxCandleFlame.scale_for_fill(t, 0.0)
	var half: float = FxCandleFlame.scale_for_fill(t, 0.5)
	var full: float = FxCandleFlame.scale_for_fill(t, 1.0)
	assert_eq(empty, t.candle_flame_min_scale)
	assert_eq(full, t.candle_flame_max_scale)
	assert_gt(half, empty)
	assert_lt(half, full)
	assert_eq(FxCandleFlame.scale_for_fill(t, 5.0), full, "fill is clamped")


func test_candle_flame_burst_peaks_then_eases_back_to_normal() -> void:
	var t: FxTuning = FxTuning.load_default()
	assert_eq(FxCandleFlame.burst_factor(t, 0.0), 1.0, "no burst")
	var start: float = FxCandleFlame.burst_factor(t, t.candle_flame_burst_time)
	var mid: float = FxCandleFlame.burst_factor(t, t.candle_flame_burst_time * 0.5)
	assert_almost_eq(start, t.candle_flame_burst_scale, 0.001)
	assert_gt(mid, 1.0)
	assert_lt(mid, start)


func test_candle_flame_burst_and_tremble_run_down() -> void:
	var flame: FxCandleFlame = FxCandleFlame.new()
	add_child_autofree(flame)
	flame.burst()
	flame.tremble()
	assert_gt(flame._burst_left, 0.0)
	assert_gt(flame._tremble_left, 0.0)
	flame._process(10.0)
	assert_eq(flame._burst_left, 0.0)
	assert_eq(flame._tremble_left, 0.0)


func test_candle_flame_draws_in_every_state_without_errors() -> void:
	var flame: FxCandleFlame = FxCandleFlame.new()
	add_child_autofree(flame)
	for state: int in 4:
		flame.fill = [0.0, 0.5, 1.0, 1.0][state]
		if state == 2:
			flame.burst()
		if state == 3:
			flame.tremble()
		await get_tree().process_frame # the engine runs _process + _draw; draw errors would fail the test
		await get_tree().process_frame
	assert_true(flame.is_inside_tree())


func test_wax_puddle_spreads_then_fades_and_frees() -> void:
	assert_eq(FxWaxPuddle.spread_at(0, 50), 0.0)
	assert_gt(FxWaxPuddle.spread_at(10, 50), FxWaxPuddle.spread_at(3, 50), "spreads quickly at first")
	assert_eq(FxWaxPuddle.spread_at(50, 50), 1.0)
	assert_eq(FxWaxPuddle.opacity_at(10, 50), 1.0, "holds, then cools")
	assert_lt(FxWaxPuddle.opacity_at(40, 50), 1.0)
	assert_eq(FxWaxPuddle.opacity_at(50, 50), 0.0)
	var puddle: FxWaxPuddle = FxWaxPuddle.new()
	puddle.frames = 5
	_root.add_child(puddle)
	for i: int in 6:
		puddle.step()
	assert_true(puddle.is_queued_for_deletion(), "frees after its frames")


func test_enemy_death_spawns_puddle_on_the_floor_wax_drips_and_gloam_smoke() -> void:
	var body: Vector2 = Vector2(20.0, 30.0)
	Fx.enemy_death(get_tree(), Vector2(200.0, 100.0), body)
	var puddles: Array[FxWaxPuddle] = []
	var emitters: Array[FxSparks] = []
	for child: Node in _root.get_children():
		if child is FxWaxPuddle:
			puddles.append(child as FxWaxPuddle)
		elif child is FxSparks:
			emitters.append(child as FxSparks)
	assert_eq(puddles.size(), 1)
	assert_eq(puddles[0].pos, Vector2(200.0, 115.0), "puddle sits at the foot (centre + half body height)")
	assert_gt(puddles[0].half_width, body.x * 0.5, "wider than the body once spread")
	assert_eq(emitters.size(), 2, "wax drips + Gloam smoke")
	for e: FxSparks in emitters:
		assert_gt(e.count(), 0)


func test_enemy_death_uses_wax_and_gloam_colours_only() -> void:
	Fx.enemy_death(get_tree(), Vector2.ZERO, Vector2(14.0, 14.0))
	for child: Node in _root.get_children():
		var sparks: FxSparks = child as FxSparks
		if sparks == null:
			continue
		for part: FxSparks.Particle in sparks._particles:
			for c: Color in [part.spec.color_a, part.spec.color_b]:
				# 11 §2: no Flame ramp (that is the faction colour of Taper), only wax (W) and Gloam (G).
				assert_true(c in [FxColors.W2, FxColors.W3, FxColors.G1, FxColors.G4], "wax/Gloam only: %s" % c)


func test_killing_an_enemy_spawns_the_melt_effect() -> void:
	var enemy: Gutterling = EnemyFactory.create("gutterling", "test/fx_death") as Gutterling
	_root.add_child(enemy)
	enemy.global_position = Vector2(300.0, 200.0)
	var before: int = _root.get_child_count()
	enemy._on_died()
	var puddles: int = 0
	for child: Node in _root.get_children():
		if child is FxWaxPuddle:
			puddles += 1
	assert_eq(puddles, 1, "one puddle per death")
	assert_gt(_root.get_child_count(), before)


func test_land_dust_scales_with_air_time_and_skips_tiny_hops() -> void:
	var t: FxTuning = FxTuning.load_default()
	assert_eq(Fx.land_dust_amount(t, 0), 0)
	assert_eq(Fx.land_dust_amount(t, t.land_min_air_frames - 1), 0, "a tiny hop makes no puff")
	var short_fall: int = Fx.land_dust_amount(t, t.land_min_air_frames)
	var long_fall: int = Fx.land_dust_amount(t, 90)
	assert_gt(short_fall, 0)
	assert_gt(long_fall, short_fall)
	assert_eq(Fx.land_dust_amount(t, 9999), t.land_dust_max, "capped")


func test_landing_spawns_dust_on_both_sides_only_after_real_air_time() -> void:
	_player.air_frames = 30
	var before: int = _root.get_child_count()
	_player.request_state(&"fall")
	_player._enter_state(&"fall")
	_player.air_frames = 30
	_player._enter_state(&"idle")
	var emitters: int = 0
	for child: Node in _root.get_children():
		if child is FxSparks:
			emitters += 1
	assert_gte(emitters, 2, "one emitter per side")
	assert_eq(_player.air_frames, 0, "counter resets after landing")
	var count_after: int = _root.get_child_count()
	_player._enter_state(&"fall")
	_player.air_frames = 2
	_player._enter_state(&"idle")
	assert_eq(_root.get_child_count(), count_after, "a 2-frame hop spawns nothing")
	assert_gte(count_after, before)


func test_remelt_and_wall_dust_spawn_emitters() -> void:
	var before: int = _root.get_child_count()
	Fx.remelt_motes(get_tree(), Vector2.ZERO, false)
	Fx.remelt_motes(get_tree(), Vector2.ZERO, true)
	Fx.wall_dust(get_tree(), Vector2.ZERO, 1)
	assert_eq(_root.get_child_count(), before + 3)


func test_landing_dust_survives_the_floor_tick_resetting_air_frames() -> void:
	# Real order: `_update_timers` sees the floor first (air_frames -> 0), then the fall->idle state change runs.
	_player.air_frames = 25
	_player._enter_state(&"fall")
	_player.air_frames = 25
	_player.landed_air_frames = 25 # what _update_timers stores before zeroing air_frames
	_player.air_frames = 0
	var before: int = _root.get_child_count()
	_player._enter_state(&"idle")
	assert_gt(_root.get_child_count(), before, "dust spawns even though air_frames was already reset")
	assert_eq(_player.landed_air_frames, 0, "consumed")
