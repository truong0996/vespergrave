extends GutTest
## Tests for M4-8 NPCs (Sexton, Engraver, Grout, Charcoal Scribe), DialogueBox, and EN/VN string table.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _world: Node2D
var _player: Player
var _camera: CameraRig
var _prev_locale: String = "en"


func before_each() -> void:
	_prev_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	Hitstop.clear()
	GameState.reset_new_game(1)
	DebugTools.god_mode = false
	InputManager.stop_script()
	_world = Node2D.new()
	add_child_autofree(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_camera = CameraRig.new()
	_world.add_child(_player)
	_world.add_child(_camera)
	RoomManager.setup(_world, _player, _camera)


func after_each() -> void:
	get_tree().paused = false
	TranslationServer.set_locale(_prev_locale)
	InputManager.stop_script()
	RoomManager.teardown()
	Hitstop.clear()
	GameState.reset_new_game(1)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func test_localization_csv_switches_en_and_vi() -> void:
	TranslationServer.set_locale("en")
	assert_eq(tr("NPC_SEXTON_NAME"), "The Sexton")
	assert_eq(tr("NPC_ENGRAVER_NAME"), "The Engraver")
	TranslationServer.set_locale("vi")
	assert_eq(tr("NPC_SEXTON_NAME"), "Người Giữ Nhà Nguyện")
	assert_eq(tr("NPC_ENGRAVER_NAME"), "Thợ Khắc")


func test_hub_and_r1_npcs_spawn_and_dialogue_cycles_and_reacts_to_flags() -> void:
	assert_true(RoomManager.start("r0_05", "L"))
	await _frames(4)
	var npcs_hub: Array = get_tree().get_nodes_in_group(&"npcs")
	assert_eq(npcs_hub.size(), 2, "The Lychgate spawns Sexton and Engraver")

	var sexton: NpcActor = null
	var engraver: NpcActor = null
	for n: Node in npcs_hub:
		var actor: NpcActor = n as NpcActor
		if actor.npc_id == "npc_sexton":
			sexton = actor
		elif actor.npc_id == "npc_engraver":
			engraver = actor
	assert_not_null(sexton)
	assert_not_null(engraver)
	assert_true(sexton.has_shop())
	assert_true(engraver.has_shop())

	var box: DialogueBox = sexton.interact()
	assert_true(box.is_open(), "interacting opens DialogueBox")
	assert_true(get_tree().paused, "DialogueBox pauses world while open")
	assert_true(GameState.has_flag("talked_npc_sexton"))
	assert_eq(box._body_label.text, tr("NPC_SEXTON_GREET_1"))
	box.advance()
	assert_eq(box._body_label.text, tr("NPC_SEXTON_GREET_2"))
	box.advance()
	assert_false(box.is_open(), "advancing past final line closes DialogueBox")
	assert_false(get_tree().paused, "closing DialogueBox unpauses world")

	GameState.set_flag("bell_shard_1", true)
	sexton.interact()
	assert_eq(box._body_label.text, tr("NPC_SEXTON_BELL_1"), "Sexton updates dialogue after Bell Shard 1")
	box.close()

	# Verify Grout (r1_06) and Charcoal Scribe (r1_13)
	assert_true(RoomManager.start("r1_06", "L"))
	await _frames(4)
	var grout: NpcActor = get_tree().get_first_node_in_group(&"npcs") as NpcActor
	assert_not_null(grout)
	assert_eq(grout.npc_id, "npc_grout")
	assert_false(grout.has_shop())

	assert_true(RoomManager.start("r1_13", "L"))
	await _frames(4)
	var scribe: NpcActor = get_tree().get_first_node_in_group(&"npcs") as NpcActor
	assert_not_null(scribe)
	assert_eq(scribe.npc_id, "npc_scribe")
	assert_true(scribe.has_shop())
