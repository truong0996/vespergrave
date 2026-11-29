extends GutTest
## Tests for M4-9 ShopMenu & vendor catalogs (Sexton, Engraver, Charcoal Scribe).

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig


func before_each() -> void:
	TranslationServer.set_locale("en")
	Hitstop.clear()
	GameState.reset_new_game(98)
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	get_tree().paused = false
	SaveSystem.delete_slot(98)
	RoomManager.teardown()
	Hitstop.clear()
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func test_shop_purchases_obol_inventory_and_persistence() -> void:
	assert_true(RoomManager.start("r0_05", "L"))
	await _frames(4)
	var shop: ShopMenu = ShopMenu.get_or_create(_player)

	# 1. Insufficient Obol -> purchase fails cleanly
	GameState.set_obol(50)
	assert_true(shop.open_shop("npc_engraver"))
	assert_true(get_tree().paused)
	assert_false(shop.buy_item("shop_sigil_kindling"), "cannot buy when Obol is insufficient")
	assert_eq(GameState.obol, 50)
	assert_false(GameState.sigils_owned.has("sigil_kindling"))

	# 2. Buy Sigil + Beeswax Ring from Engraver
	GameState.set_obol(1000)
	assert_true(shop.buy_item("shop_sigil_kindling"))
	assert_eq(GameState.obol, 780)
	assert_true(GameState.sigils_owned.has("sigil_kindling"))
	assert_false(shop.buy_item("shop_sigil_kindling"), "cannot buy unique Sigil twice")

	assert_true(shop.buy_item("shop_beeswax_ring"))
	assert_eq(GameState.obol, 480)
	assert_eq(GameState.inches, 4)
	shop.close()
	assert_false(get_tree().paused)

	# 3. Buy Wax Shard from Sexton and Maps + Pins from Scribe
	assert_true(shop.open_shop("npc_sexton"))
	assert_true(shop.buy_item("shop_wax_shard_1"))
	assert_eq(GameState.wax_shards, 1)
	assert_eq(GameState.obol, 360)
	shop.close()

	assert_true(shop.open_shop("npc_scribe"))
	assert_true(shop.buy_item("shop_map_r0"))
	assert_true(shop.buy_item("shop_map_r1"))
	assert_true(shop.buy_item("shop_map_pins"))
	assert_true(GameState.has_region_map("r0"))
	assert_true(GameState.has_region_map("r1"))
	assert_true(GameState.has_flag("pins_owned"))
	assert_eq(GameState.obol, 120)
	shop.close()

	# 4. Reload save slot 98 and confirm sold state persists
	GameState.reset_new_game(98)
	assert_true(SaveSystem.load_slot(98))
	assert_true(GameState.sigils_owned.has("sigil_kindling"))
	assert_true(GameState.has_region_map("r1"))
	assert_true(shop.open_shop("npc_engraver"))
	assert_false(shop.buy_item("shop_sigil_kindling"), "sold item stays sold after reload")
	shop.close()
	await _frames(2)
