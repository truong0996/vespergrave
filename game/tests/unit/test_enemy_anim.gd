extends GutTest
## M6 Task 3: EnemyAnim — the 6 new enemies and 3 bosses show the strip of their AI state, the foot pixel is
## pinned to the body's bottom-centre, windups freeze until the attack goes live, and boss flames follow the art.

var _world: Node2D


func before_each() -> void:
	Hitstop.clear()
	GameState.reset_new_game(1)
	_world = Node2D.new()
	add_child_autofree(_world)


func after_each() -> void:
	Hitstop.clear()
	GameState.reset_new_game(1)


func _spawn(id: String) -> EnemyBase:
	var e: EnemyBase = EnemyFactory.create(id)
	assert_not_null(e, "factory knows %s" % id)
	_world.add_child(e)
	return e


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func test_every_new_creature_gets_a_sprite_and_hides_its_placeholder() -> void:
	for id: String in ["gloam_crow", "gloam_rat", "pilgrim", "weeping_statue", "coffin_crawler", "censer_bearer",
			"boss_lychgate_sentinel", "boss_snuffer_1", "boss_gravewarden"]:
		var e: EnemyBase = _spawn(id)
		assert_not_null(e.anim, "%s has EnemyAnim" % id)
		assert_eq(e.sprite_node, e.anim.sprite, "%s: HitFlash targets the sprite" % id)
		assert_false(e.body_poly.visible, "%s: placeholder body hidden" % id)
		assert_not_null(e.anim.sprite.texture, "%s: texture loaded" % id)


func test_foot_pixel_sits_on_the_body_bottom() -> void:
	var first_strip: Dictionary[String, StringName] = {
		"gloam_crow": &"fly", "pilgrim": &"walk", "coffin_crawler": &"crawl",
		"boss_lychgate_sentinel": &"idle", "boss_gravewarden": &"idle",
	}
	for id: String in first_strip:
		var e: EnemyBase = _spawn(id)
		var a: EnemyAnim = e.anim
		a.play(first_strip[id], true)
		var foot: Array = (a._entry().get("anchor_foot") as Array)[0] as Array
		var bottom: float = a.sprite.position.y + a.sprite.offset.y + float(int(foot[1]) + 1)
		assert_almost_eq(bottom, e.data.body_size.y * 0.5, 0.01, "%s: feet on the floor" % id)
		assert_almost_eq(a.sprite.position.x + a.sprite.offset.x + float(int(foot[0])), 0.0, 0.01, "%s: centred" % id)


func test_every_strip_of_every_creature_is_playable() -> void:
	for id: String in ["gloam_crow", "gloam_rat", "pilgrim", "weeping_statue", "coffin_crawler", "censer_bearer",
			"boss_lychgate_sentinel", "boss_snuffer_1", "boss_gravewarden"]:
		var e: EnemyBase = _spawn(id)
		for key: String in e.anim._meta.keys():
			if not key.begins_with(e.anim.prefix + "_"):
				continue
			var name: StringName = StringName(key.trim_prefix(e.anim.prefix + "_"))
			e.anim.play(name, true)
			assert_eq(e.anim.current, name)
			assert_eq(e.anim.sprite.hframes, e.anim.frame_count(), "%s hframes == manifest frames" % key)
			assert_eq(e.anim.sprite.texture.get_width() % e.anim.frame_count(), 0, "%s: strip width divisible by frames" % key)


func test_enemy_states_pick_their_strip() -> void:
	var crow: GloamCrow = _spawn("gloam_crow") as GloamCrow
	crow.ai_state = GloamCrow.State.TELEGRAPH
	crow._state_frames = 1000
	await _frames(2)
	assert_eq(crow.anim.current, &"telegraph", "crow telegraph puffs up")
	crow.ai_state = GloamCrow.State.SWOOP
	crow._state_frames = 1000
	await _frames(2)
	assert_eq(crow.anim.current, &"swoop")

	var crawler: CoffinCrawler = _spawn("coffin_crawler") as CoffinCrawler
	crawler.ai_state = CoffinCrawler.State.STUNNED
	crawler._state_frames = 1000
	await _frames(2)
	assert_eq(crawler.anim.current, &"stunned", "lid open while stunned")

	var statue: WeepingStatue = _spawn("weeping_statue") as WeepingStatue
	await _frames(2)
	assert_eq(statue.anim.current, &"dormant")
	statue.ai_state = WeepingStatue.State.SWIPE
	statue._state_frames = 1000
	await _frames(2)
	assert_eq(statue.anim.current, &"swipe")

	var rat: GloamRat = _spawn("gloam_rat") as GloamRat
	await _frames(2)
	assert_eq(rat.anim.current, &"run")


func test_censer_returns_to_idle_after_the_throw_pose_finishes() -> void:
	var c: CenserBearer = _spawn("censer_bearer") as CenserBearer
	c.ai_state = CenserBearer.State.COOLDOWN
	c._state_frames = 10000
	await _frames(2)
	assert_eq(c.anim.current, &"throw")
	await _frames(30)
	assert_eq(c.anim.current, &"idle", "throw is a one-shot, then back to the idle sway")


func test_boss_stagger_overrides_attack_strip() -> void:
	var s: LychgateSentinel = _spawn("boss_lychgate_sentinel") as LychgateSentinel
	s.intro_frames = 0
	s.ai_state = LychgateSentinel.State.TELEGRAPH
	s.current_attack = &"shield_charge"
	s._state_frames = 1000
	await _frames(2)
	assert_eq(s.anim.current, &"charge_telegraph")
	s.boss_stagger_frames = 30
	await _frames(2)
	assert_eq(s.anim.current, &"stagger", "kneel while staggered")


func test_snuffer_windup_freezes_until_active() -> void:
	var sn: Snuffer = _spawn("boss_snuffer_1") as Snuffer
	sn.intro_frames = 0
	sn.current_attack = &"dash_lunge"
	sn.ai_state = Snuffer.State.TELEGRAPH
	sn._state_frames = 1000
	await _frames(20)
	assert_eq(sn.anim.current, &"dash")
	assert_true(sn.anim.paused, "windup held")
	assert_eq(sn.anim.frame, 0)
	sn.ai_state = Snuffer.State.ACTIVE
	sn._state_frames = 1000
	await _frames(2)
	assert_false(sn.anim.paused, "attack resumes the strip")


func test_flame_node_follows_anchor_flame() -> void:
	var s: LychgateSentinel = _spawn("boss_lychgate_sentinel") as LychgateSentinel
	s.anim.play(&"idle", true)
	var flame: Node2D = s.anim.flame_node
	assert_not_null(flame, "sentinel lantern tracked")
	var anchor: Variant = s.anim.anchor_local("flame")
	assert_not_null(anchor, "idle frame 0 carries anchor_flame")
	assert_eq(flame.position, anchor as Vector2)
	var g: Gravewarden = _spawn("boss_gravewarden") as Gravewarden
	g.anim.play(&"idle", true)
	assert_not_null(g.anim.flame_node)
	assert_eq(g.anim.flame_node.position, g.anim.anchor_local("flame") as Vector2)


func test_missing_manifest_keeps_the_placeholder() -> void:
	var e: EnemyBase = EnemyBase.new()
	_world.add_child(e)
	var anim: EnemyAnim = EnemyAnim.attach(e, "res://assets/__nope__/", "x")
	assert_null(anim, "no manifest -> no driver")
	assert_true(e.body_poly.visible, "placeholder polygon still shown")
