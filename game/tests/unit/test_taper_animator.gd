extends GutTest
## M6 Task 1: Taper animation set (07 §2) — manifest coverage and which strip the real Player shows.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const FLOOR_TOP: float = 100.0
## Every 07 §2 animation whose mechanic exists in the slice (grapple / swim / comet come with their abilities).
const REQUIRED: Dictionary[String, int] = {
	"idle": 6, "run": 8, "run_start": 2, "run_stop": 3, "jump_up": 2, "jump_apex": 2, "jump_fall": 2,
	"land": 3, "dash": 4, "wall_slide": 2, "wall_jump": 3, "glide": 3, "double_jump": 4,
	"attack_side_a": 4, "attack_side_b": 4, "attack_up": 4, "attack_down": 4, "parry_flash": 3,
	"remelt": 6, "remelt_end": 3, "cast": 5, "hurt": 2, "death": 10, "rest": 4, "rest_loop": 2,
	"item_get": 4, "look_up": 2, "look_down": 2,
}

var _player: Player


func before_each() -> void:
	Hitstop.clear()
	GameState.clear_abilities()
	GameState.reset_combat_state()
	DebugTools.god_mode = false
	InputManager.stop_script()


func after_each() -> void:
	InputManager.stop_script()
	GameState.clear_abilities()
	GameState.reset_combat_state()


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func _play(json: String) -> void:
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text(json), OK, "script ok: %s" % s.error_message)
	InputManager.start_script(s)


func _settle() -> Player:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(1200.0, 40.0)
	shape_node.shape = rect
	shape_node.position = Vector2(200.0, FLOOR_TOP + 20.0)
	body.add_child(shape_node)
	add_child_autofree(body)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(0.0, 60.0)
	add_child_autofree(_player)
	await _frames(40)
	return _player


## Records every distinct animation the player shows over n frames.
func _collect(n: int) -> Array[StringName]:
	var seen: Array[StringName] = []
	for _i: int in n:
		await get_tree().physics_frame
		var cur: StringName = _player.animator.current
		if seen.is_empty() or seen[-1] != cur:
			seen.append(cur)
	return seen


func test_manifest_lists_every_slice_animation_with_matching_strips() -> void:
	var text: String = FileAccess.get_file_as_string(TaperAnimator.MANIFEST_PATH)
	var data: Dictionary = JSON.parse_string(text)
	for anim: String in REQUIRED.keys():
		var key: String = "taper_" + anim
		assert_true(data.has(key), "manifest has %s" % key)
		if not data.has(key):
			continue
		var entry: Dictionary = data[key]
		assert_eq(int(entry["frames"]), REQUIRED[anim], "%s frame count (07 §2)" % anim)
		var tex: Texture2D = GoldenTex.load_texture(TaperAnimator.TEX_DIR + str(entry["texture"]))
		assert_not_null(tex, "%s texture loads" % anim)
		if tex != null:
			assert_eq(tex.get_width(), REQUIRED[anim] * TaperAnimator.FRAME_SIZE, "%s strip width" % anim)
			assert_eq(tex.get_height(), TaperAnimator.FRAME_SIZE, "%s strip height" % anim)
		if entry.has("anchor_flame"):
			assert_eq((entry["anchor_flame"] as Array).size(), REQUIRED[anim], "%s one anchor per frame" % anim)
	assert_true(int(data["taper_attack_side_a"]["fps"]) >= 20, "attacks animate at 20-24 fps (11 §8)")
	assert_eq(int(data["taper_idle"]["fps"]), 12, "default 12 fps")


func test_run_start_run_and_run_stop_play_in_order() -> void:
	await _settle()
	assert_eq(_player.animator.current, &"idle")
	_play('[{"frames": 40, "input": {"move_x": 1}}]')
	var seen: Array[StringName] = await _collect(70)
	assert_eq(seen.slice(0, 4), [&"run_start", &"run", &"run_stop", &"idle"] as Array[StringName], str(seen))


func test_jump_arc_and_landing() -> void:
	await _settle()
	_play('[{"frames": 20, "input": {"jump": true}}]')
	var seen: Array[StringName] = await _collect(120)
	for anim: StringName in [&"jump_up", &"jump_apex", &"jump_fall", &"land", &"idle"]:
		assert_has(seen, anim, "jump shows %s: %s" % [anim, seen])
	assert_lt(seen.find(&"jump_up"), seen.find(&"jump_fall"))
	assert_lt(seen.find(&"jump_fall"), seen.find(&"land"))


func test_double_jump_strip_on_air_jump() -> void:
	GameState.grant_ability(Ability.DOUBLE_JUMP)
	await _settle()
	_play('[{"frames": 10, "input": {"jump": true}}, {"frames": 4, "input": {}}, {"frames": 10, "input": {"jump": true}}]')
	var seen: Array[StringName] = await _collect(30)
	assert_has(seen, &"double_jump", str(seen))


func test_attack_strips_follow_slash_direction_and_alternate() -> void:
	await _settle()
	_play('[{"frames": 1, "input": {"attack": true}}, {"frames": 25, "input": {}}, {"frames": 1, "input": {"attack": true}}, {"frames": 25, "input": {}}, {"frames": 1, "input": {"move_y": -1, "attack": true}}, {"frames": 10, "input": {"move_y": -1}}]')
	var seen: Array[StringName] = await _collect(70)
	assert_has(seen, &"attack_side_a", str(seen))
	assert_has(seen, &"attack_side_b", str(seen))
	assert_has(seen, &"attack_up", str(seen))
	assert_lt(seen.find(&"attack_side_a"), seen.find(&"attack_side_b"))


func test_attack_frame_is_phase_locked_to_the_hitbox() -> void:
	await _settle()
	_play('[{"frames": 1, "input": {"attack": true}}]')
	var frames_by_phase: Dictionary = {}
	for _i: int in 20:
		await get_tree().physics_frame
		var c: PlayerCombat = _player.combat
		if c.slash_startup_frames > 0:
			frames_by_phase["startup"] = _player.animator.frame
		elif c.slash_active_frames > 0:
			frames_by_phase["active"] = _player.animator.frame
	assert_eq(frames_by_phase.get("startup", -1), 0, "anticipation frame during startup")
	assert_true(frames_by_phase.get("active", -1) in [1, 2], "smear/extend while the hitbox is live")


func test_flame_follows_the_wick_and_hides_when_melted() -> void:
	await _settle()
	var flame: Node2D = _player.get_node("Visual/Flame") as Node2D
	var standing_y: float = flame.position.y
	_player.animator.play(&"land", true)
	_player._apply_animator_frame()
	assert_gt(flame.position.y, standing_y, "crouched landing lowers the flame with the head")
	_player.animator.play(&"death", true)
	_player.animator.frame = 9
	_player._apply_animator_frame()
	var flame_sprite: CanvasItem = flame.get_node_or_null("FlameSprite") as CanvasItem
	if flame_sprite == null:
		flame_sprite = flame.get_node("HdFlame") as CanvasItem # HD art (D-071)
	_player.animator.frame = _player.animator.hframes() - 1
	_player._apply_animator_frame()
	assert_false(flame_sprite.visible, "no flame over the melted puddle")


func test_hd_manifest_covers_every_pixel_animation_with_the_same_timing() -> void:
	var hd_dir: String = ArtMode.DIR_MAP[TaperAnimator.TEX_DIR]
	var pixel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TaperAnimator.MANIFEST_PATH))
	var hd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(hd_dir + "anims.json"))
	var frame_w: int = -1
	for key: String in pixel.keys():
		if key == "taper_parry_flash":
			continue # overlay effect, stays a pixel strip
		assert_true(hd.has(key), "HD manifest has %s" % key)
		if not hd.has(key):
			continue
		var e: Dictionary = hd[key]
		var tex: Texture2D = GoldenTex.load_texture(hd_dir + str(e["texture"]))
		assert_not_null(tex, "%s HD texture loads" % key)
		if tex == null:
			continue
		var w: int = tex.get_width() / int(e["frames"])
		if frame_w < 0:
			frame_w = w
		assert_eq(w, frame_w, "%s: every HD strip shares one frame size" % key)
		assert_almost_eq(float(e["scale"]), 1.0 / ArtMode.DENSITY, 0.0001, "%s drawn at 1/density" % key)
		if not bool(pixel[key].get("loop", false)):
			# One-shots keep the pixel duration so state timing (rest -> rest_loop, landing, ...) is unchanged.
			var px_time: float = float(pixel[key]["frames"]) / float(pixel[key]["fps"])
			var hd_time: float = float(e["frames"]) / float(e["fps"])
			assert_almost_eq(hd_time, px_time, 0.01, "%s one-shot duration" % key)


func test_hurt_and_death_strips() -> void:
	await _settle()
	GameState.set_wax(2)
	_player.take_damage(DamageInfo.create(1, null, Vector2.RIGHT, 0.0, DamageInfo.Kind.SLASH, false))
	Hitstop.clear()
	await _frames(2)
	assert_eq(_player.animator.current, &"hurt")
	await _frames(60)
	_player.combat.iframe_frames = 0
	_player.take_damage(DamageInfo.create(5, null, Vector2.RIGHT, 0.0, DamageInfo.Kind.SLASH, false))
	Hitstop.clear()
	await _frames(50)
	assert_eq(_player.animator.current, &"death")
	assert_true(_player.animator.finished, "death holds its last (puddle) frame")


func test_altar_rest_and_item_get_events() -> void:
	await _settle()
	EventBus.altar_rested.emit("r1_02", "altar_test")
	await _frames(2)
	assert_eq(_player.animator.current, &"rest")
	await _frames(40)
	assert_eq(_player.animator.current, &"rest_loop", "kneel-down hands over to the breathing loop")
	_play('[{"frames": 2, "input": {"move_x": 1}}]')
	await _frames(4)
	assert_ne(_player.animator.current, &"rest_loop", "moving ends the rest")
	await _frames(30)
	EventBus.item_picked_up.emit("test_item", "T", "S")
	await _frames(2)
	assert_eq(_player.animator.current, &"item_get")


func test_parry_flash_overlay_shows_briefly() -> void:
	await _settle()
	var flash: Sprite2D = _player.get_node("Visual/ParryFlash") as Sprite2D
	assert_false(flash.visible)
	EventBus.parry_triggered.emit(true, _player.global_position)
	await _frames(1)
	assert_true(flash.visible, "warm burst on a perfect parry")
	await _frames(10)
	assert_false(flash.visible, "3 frames at 24 fps")
