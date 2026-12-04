class_name NpcActor
extends Node2D
## Friendly NPC (`npc_sexton`, `npc_engraver`, `npc_grout`, `npc_scribe`, 02 §5, 05 §5).
## Pressing interact (`Up`) opens DialogueBox with localized dynamic lines (reacts to progress flags).

@export var npc_id: String = ""

var _player_near: bool = false
var _prompt: Label
var _body: Polygon2D
## HD portrait (D-092): faces the player, breathes slowly. Art is drawn facing right.
var _hd: Node2D = null
var _breath: float = 0.0


func _ready() -> void:
	add_to_group(&"npcs")
	_build_visual()
	_build_area()


func _physics_process(delta: float) -> void:
	if _hd != null:
		_breath += delta * 1.8
		var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
		if p != null and absf(p.global_position.x - global_position.x) > 4.0:
			_hd.scale.x = -1.0 if p.global_position.x < global_position.x else 1.0
		_hd.scale.y = 1.0 + sin(_breath) * 0.012
	if _prompt != null:
		_prompt.text = UiText.t("UI_TALK")
	if not _player_near or get_tree().paused or not InputManager.snapshot.interact_pressed:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.is_on_floor() and player.state_name in [&"idle", &"run"]:
		interact()


func interact() -> DialogueBox:
	GameState.set_flag("talked_%s" % npc_id, true)
	var box: DialogueBox = DialogueBox.get_or_create(self)
	box.open_dialogue(npc_id, get_speaker_key(), get_line_keys(), has_shop())
	return box


func get_speaker_key() -> String:
	match npc_id:
		"npc_sexton":
			return "NPC_SEXTON_NAME"
		"npc_engraver":
			return "NPC_ENGRAVER_NAME"
		"npc_grout":
			return "NPC_GROUT_NAME"
		"npc_scribe":
			return "NPC_SCRIBE_NAME"
	return npc_id.to_upper()


func get_line_keys() -> PackedStringArray:
	match npc_id:
		"npc_sexton":
			if GameState.has_flag("bell_shard_1"):
				return PackedStringArray(["NPC_SEXTON_BELL_1", "NPC_SEXTON_GREET_2"])
			return PackedStringArray(["NPC_SEXTON_GREET_1", "NPC_SEXTON_GREET_2"])
		"npc_engraver":
			return PackedStringArray(["NPC_ENGRAVER_GREET_1", "NPC_ENGRAVER_GREET_2"])
		"npc_grout":
			return PackedStringArray(["NPC_GROUT_GREET_1", "NPC_GROUT_GREET_2"])
		"npc_scribe":
			return PackedStringArray(["NPC_SCRIBE_GREET_1", "NPC_SCRIBE_GREET_2"])
	return PackedStringArray([get_speaker_key()])


func has_shop() -> bool:
	return npc_id in ["npc_sexton", "npc_engraver", "npc_scribe"]


func _build_visual() -> void:
	var half_w: float = 7.0 if npc_id != "npc_grout" else 8.0
	var height: float = 26.0 if npc_id != "npc_grout" else 18.0
	_hd = PropArt.make_holder(npc_id)
	if _hd != null:
		height = PropArt.size_units(npc_id).y
		add_child(_hd)
	else:
		_body = Polygon2D.new()
		_body.color = _color_for_npc(npc_id)
		_body.polygon = PackedVector2Array([
			Vector2(-half_w, 0.0),
			Vector2(-half_w + 1.0, -height),
			Vector2(half_w - 1.0, -height),
			Vector2(half_w, 0.0),
		])
		add_child(_body)

		var eye_glow: Polygon2D = Polygon2D.new()
		eye_glow.color = Color("#ffc857")
		eye_glow.polygon = PackedVector2Array([
			Vector2(-2.0, -height + 5.0),
			Vector2(2.0, -height + 5.0),
			Vector2(2.0, -height + 8.0),
			Vector2(-2.0, -height + 8.0),
		])
		add_child(eye_glow)

	_prompt = Label.new()
	_prompt.visible = false
	_prompt.position = Vector2(-34.0, -height - 16.0)
	_prompt.add_theme_font_size_override(&"font_size", 7)
	_prompt.add_theme_color_override(&"font_color", Color("#f2ead6"))
	_prompt.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override(&"outline_size", 2)
	add_child(_prompt)


func _build_area() -> void:
	var area: Area2D = Area2D.new()
	area.collision_layer = CombatLayers.LAYER_INTERACTABLE
	area.collision_mask = CombatLayers.LAYER_PLAYER_BODY
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(44.0, 40.0)
	shape_node.shape = rect
	area.position = Vector2(0.0, -20.0)
	area.add_child(shape_node)
	area.body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			_player_near = true
			if _prompt != null:
				_prompt.visible = true
	)
	area.body_exited.connect(func(body: Node2D) -> void:
		if body is Player:
			_player_near = false
			if _prompt != null:
				_prompt.visible = false
	)
	add_child(area)


static func _color_for_npc(id: String) -> Color:
	match id:
		"npc_sexton":
			return Color("#7c6e5c")
		"npc_engraver":
			return Color("#8c5e3c")
		"npc_grout":
			return Color("#5b6472")
		"npc_scribe":
			return Color("#3d3a4b")
	return Color("#6a6475")
