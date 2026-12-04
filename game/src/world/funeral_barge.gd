class_name FuneralBarge
extends Node2D
## Subterranean canal fast-travel dock (`R1 <-> hub`, 04 §6, 05 §5).
## Must first be lit in R1 Canal Steps (`r1_12`), which unlocks bidirectional travel between `r1_12` and `r0_05`.

const FLAG_ROUTE_LIT: String = "barge_r1_12"

@export var room_id: String = ""

var _player_near: bool = false
var _lantern: Polygon2D
var _prompt: Label
var _status_frames: int = 0


func _ready() -> void:
	add_to_group(&"funeral_barge")
	if room_id == "" and get_parent() is Room:
		room_id = (get_parent() as Room).room_id
	_build_visual()
	_build_area()
	_refresh_visual()


func is_lit() -> bool:
	return GameState.has_flag(FLAG_ROUTE_LIT)


func destination_room_id() -> String:
	return "r0_05" if room_id == "r1_12" else "r1_12"


func get_arrival_position() -> Vector2:
	return global_position + Vector2(0.0, -14.0)


func interact(instant: bool = false) -> bool:
	if not is_lit():
		if room_id == "r1_12":
			GameState.set_flag(FLAG_ROUTE_LIT, true)
			SaveSystem.save_slot()
			Sfx.play(&"sconce")
			EventBus.item_picked_up.emit("funeral_barge", tr("BARGE_LIT_TITLE"), tr("BARGE_LIT_SUB"))
			_status_frames = 90
			_refresh_visual()
			return true
		_status_frames = 90
		_refresh_visual()
		return false
	RoomManager.travel_to_barge(destination_room_id(), instant)
	return true


func _physics_process(_delta: float) -> void:
	if _status_frames > 0:
		_status_frames -= 1
		if _status_frames == 0:
			_refresh_visual()
	if not _player_near or get_tree().paused or RoomManager.transitioning or not InputManager.snapshot.interact_pressed:
		return
	var p: Player = get_tree().get_first_node_in_group(&"player") as Player
	if p != null and p.is_on_floor() and p.state_name in [&"idle", &"run"]:
		interact(false)


func _build_visual() -> void:
	var hd: Sprite2D = PropArt.make_sprite("barge") # HD funeral boat (D-092); lantern glow stays code-driven
	if hd != null:
		add_child(hd)
		_lantern = Polygon2D.new()
		_lantern.position = Vector2(16.0, -9.5)
		_lantern.polygon = PackedVector2Array([
			Vector2(-1.5, -2.5), Vector2(1.5, -2.5), Vector2(1.5, 2.0), Vector2(-1.5, 2.0),
		])
		add_child(_lantern)
		_build_prompt()
		return
	var hull: Polygon2D = Polygon2D.new()
	hull.color = Color("#3b2f24")
	hull.polygon = PackedVector2Array([
		Vector2(-18.0, 0.0), Vector2(18.0, 0.0), Vector2(22.0, -7.0), Vector2(-22.0, -7.0),
	])
	add_child(hull)

	var prow: Polygon2D = Polygon2D.new()
	prow.color = Color("#545e6f")
	prow.polygon = PackedVector2Array([
		Vector2(14.0, -7.0), Vector2(18.0, -18.0), Vector2(21.0, -7.0),
	])
	add_child(prow)

	_lantern = Polygon2D.new()
	_lantern.position = Vector2(17.0, -20.0)
	_lantern.polygon = PackedVector2Array([
		Vector2(-3.0, -4.0), Vector2(3.0, -4.0), Vector2(3.0, 3.0), Vector2(-3.0, 3.0),
	])
	add_child(_lantern)
	_build_prompt()


func _build_prompt() -> void:
	_prompt = Label.new()
	_prompt.visible = false
	_prompt.position = Vector2(-48.0, -42.0)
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
	rect.size = Vector2(48.0, 34.0)
	shape_node.shape = rect
	shape_node.position = Vector2(0.0, -16.0)
	area.add_child(shape_node)
	area.body_entered.connect(func(b: Node2D) -> void:
		if b is Player:
			_player_near = true
			_refresh_visual()
	)
	area.body_exited.connect(func(b: Node2D) -> void:
		if b is Player:
			_player_near = false
			_refresh_visual()
	)
	add_child(area)


func _refresh_visual() -> void:
	if _lantern != null:
		_lantern.color = Color("#ffc857") if is_lit() else Color("#1a1726")
	if _prompt == null:
		return
	if _status_frames > 0 and not is_lit():
		_prompt.text = UiText.t("UI_BARGE_LOCKED")
		_prompt.visible = true
	elif _player_near:
		if not is_lit():
			_prompt.text = UiText.t("UI_BARGE_LIGHT") if room_id == "r1_12" else UiText.t("UI_BARGE_LOCKED")
		else:
			_prompt.text = UiText.t("UI_BARGE_SAIL_HUB") if room_id == "r1_12" else UiText.t("UI_BARGE_SAIL_R1")
		_prompt.visible = true
	else:
		_prompt.visible = false
