extends GutTest
## D-071: HD art (assets/hd/, imported by tools/art/hd_import.py) replaces the pixel strips by default;
## `ArtMode.force_pixel` (= `-- --pixel-art`) brings the pixel art back.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const ENEMIES: Array[String] = ["gutterling", "lychgate_guard", "gloam_crow", "gloam_rat", "pilgrim",
	"weeping_statue", "coffin_crawler", "censer_bearer", "boss_lychgate_sentinel", "boss_snuffer_1",
	"boss_gravewarden"]

var _world: Node2D


func before_each() -> void:
	ArtMode.force_pixel = false
	Hitstop.clear()
	GameState.reset_new_game(1)
	_world = Node2D.new()
	add_child_autofree(_world)


func after_each() -> void:
	ArtMode.force_pixel = false
	Hitstop.clear()
	GameState.reset_new_game(1)


func _spawn(id: String) -> EnemyBase:
	var e: EnemyBase = EnemyFactory.create(id)
	_world.add_child(e)
	return e


func test_dir_for_maps_only_sets_that_have_hd_art() -> void:
	assert_eq(ArtMode.dir_for("res://assets/taper/", "taper"), "res://assets/hd/taper/")
	assert_eq(ArtMode.dir_for("res://assets/enemies/", "pilgrim"), "res://assets/hd/enemies/")
	assert_eq(ArtMode.dir_for("res://assets/enemies/", "no_such_enemy"), "res://assets/enemies/", "no HD art -> pixel")
	assert_eq(ArtMode.file_for("res://assets/backgrounds/r1_bg_far.png"), "res://assets/hd/backgrounds/r1_bg_far.png")
	ArtMode.force_pixel = true
	assert_eq(ArtMode.dir_for("res://assets/taper/", "taper"), "res://assets/taper/", "--pixel-art")
	assert_eq(ArtMode.file_for("res://assets/backgrounds/r1_bg_far.png"), "res://assets/backgrounds/r1_bg_far.png")


func test_every_enemy_and_boss_uses_hd_strips_with_rim_light() -> void:
	for id: String in ENEMIES:
		var e: EnemyBase = _spawn(id)
		assert_not_null(e.anim, "%s has EnemyAnim" % id)
		if e.anim == null:
			continue
		assert_true(ArtMode.is_hd_path(e.anim._dir), "%s loads HD strips" % id)
		assert_almost_eq(e.anim.sprite.scale.x, 1.0 / ArtMode.DENSITY, 0.0001, "%s drawn at 1/density" % id)
		assert_eq(e.anim.sprite.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR, "%s filtered (no nearest on HD)" % id)
		var mat: ShaderMaterial = e.anim.sprite.material as ShaderMaterial
		assert_gt(float(mat.get_shader_parameter(&"rim_px")), 0.0, "%s has the moonlight rim" % id)
		# Foot pixel on the body bottom, in world units.
		var foot: Array = (e.anim._entry().get("anchor_foot") as Array)[0] as Array
		var bottom: float = e.anim.sprite.position.y + (e.anim.sprite.offset.y + float(foot[1]) + 1.0) * e.anim.sprite.scale.y
		assert_almost_eq(bottom, e.data.body_size.y * 0.5, 0.01, "%s feet on the floor" % id)


func test_every_state_strip_exists_in_hd() -> void:
	# Every pixel strip key has an HD twin, so AI code that plays it never falls back mid-fight.
	for dir: String in ["res://assets/enemies/", "res://assets/bosses/"]:
		var pixel: Dictionary = EnemyAnim.load_manifest(dir)
		var hd: Dictionary = EnemyAnim.load_manifest(ArtMode.DIR_MAP[dir])
		for key: String in pixel.keys():
			assert_true(hd.has(key), "HD strip %s" % key)


func test_boss_lantern_follows_scaled_anchor() -> void:
	var g: Gravewarden = _spawn("boss_gravewarden") as Gravewarden
	g.anim.play(&"idle", true)
	var a: Vector2 = g.anim.anchor("flame") as Vector2
	var expected: Vector2 = (a + g.anim.sprite.offset) * g.anim.sprite.scale + g.anim.sprite.position
	assert_eq(g.anim.flame_node.position, expected)
	assert_lt(absf(expected.x), g.data.body_size.x * 2.0, "lantern near the body, not a texel offset")


func test_pixel_fallback_keeps_old_sprites() -> void:
	ArtMode.force_pixel = true
	var p: EnemyBase = _spawn("pilgrim")
	assert_false(ArtMode.is_hd_path(p.anim._dir), "pixel strips")
	assert_eq(p.anim.sprite.scale, Vector2.ONE)
	var g: EnemyBase = _spawn("gutterling")
	assert_null(g.anim, "gutterling keeps its Golden Set sprite")
	assert_not_null(g.sprite_node)


func test_player_uses_hd_taper_and_code_flame() -> void:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	_world.add_child(player)
	await get_tree().physics_frame
	assert_true(player.animator.hd, "HD Taper strips")
	var sprite: Sprite2D = player.get_node("Visual/TaperSprite") as Sprite2D
	assert_almost_eq(sprite.scale.x, 1.0 / ArtMode.DENSITY, 0.0001)
	# Foot pixel (bottom-centre of the frame) on the body bottom.
	var fs: Vector2i = player.animator.frame_size()
	assert_almost_eq(sprite.position.y + (sprite.offset.y + float(fs.y) * 0.5) * sprite.scale.y, Player.FOOT_Y, 0.01)
	var flame: Node2D = player.get_node("Visual/Flame") as Node2D
	assert_not_null(flame.get_node_or_null("HdFlame"), "code-drawn HD flame")
	assert_null(flame.get_node_or_null("FlameSprite"), "no pixel flame sprite")
	assert_lt(flame.position.y, -15.0, "flame sits on the wick above the head")


func test_hd_backgrounds_cover_one_screen_and_tile() -> void:
	for region: String in ["r0", "r1"]:
		for layer: String in RegionArt.LAYERS:
			var path: String = ArtMode.file_for(str(RegionArt.REGIONS[region]["bg"]) + layer + ".png")
			assert_true(ArtMode.is_hd_path(path), path)
			var tex: Texture2D = GoldenTex.load_texture(path)
			assert_eq(tex.get_size(), RegionArt.SCREEN * ArtMode.DENSITY, "%s is 1920x1080" % path)
			var img: Image = tex.get_image()
			if img.is_compressed():
				img.decompress()
			# Seamless wrap: the last column continues into the first.
			var diff: float = 0.0
			for y: int in range(0, img.get_height(), 8):
				var c0: Color = img.get_pixel(0, y)
				var c1: Color = img.get_pixel(img.get_width() - 1, y)
				diff += absf(c0.r - c1.r) + absf(c0.g - c1.g) + absf(c0.b - c1.b) + absf(c0.a - c1.a)
			assert_lt(diff / float(img.get_height() / 8), 0.12, "%s wraps without a seam" % path)
