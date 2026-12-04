class_name VotiveAltar
extends Node2D
## Votive Altar checkpoint (`A` in ASCII, 03 §7, 08 §3.4).
## First interact lights it; resting heals Wax to max (NOT Flame), sets respawn point,
## clears normal enemy kills (`session_kills`), and saves via SaveSystem.

signal rested(room_id: String, altar_id: String)

@export var room_id: String = ""
@export var altar_id: String = ""
@export var persist_id: String = ""

var is_lit: bool = false
var _player_near: bool = false
var _flame: Polygon2D
var _sprite: Sprite2D = null
## HD altar (D-092): the three candle flames are drawn by code at the wick tips (world units from the base).
var _hd_flames: Array[FxCandleFlame] = []
const HD_FLAME_POS: Array[Vector2] = [Vector2(-6.2, -27.5), Vector2(0.0, -31.5), Vector2(5.5, -26.0)]
const HD_FLAME_SCALE: Array[float] = [0.45, 0.6, 0.45]
var _prompt: Label
var _status_frames: int = 0


func _ready() -> void:
	add_to_group(&"votive_altar")
	is_lit = persist_id != "" and GameState.has_flag(persist_id)
	_build_visual()
	_build_area()
	_refresh_visual()


func get_respawn_position() -> Vector2:
	return global_position - Vector2(0.0, _room_tuning().altar_respawn_height)


static func _room_tuning() -> RoomTuning:
	return load(RoomTuning.PATH) as RoomTuning


func interact(player: Player = null) -> void:
	if player != null and (not player.is_on_floor() or not player.state_name in [&"idle", &"run"]):
		return
	if not is_lit:
		is_lit = true
		if persist_id != "":
			GameState.set_flag(persist_id, true)
	GameState.set_wax(GameState.wax_max)
	GameState.session_kills.clear()
	GameState.respawn = {"room_id": room_id, "altar_id": altar_id}
	SaveSystem.save_slot()
	_status_frames = _room_tuning().altar_saved_display_frames
	_refresh_visual()
	EventBus.altar_rested.emit(room_id, altar_id)
	rested.emit(room_id, altar_id)


func _physics_process(_delta: float) -> void:
	if _status_frames > 0:
		_status_frames -= 1
		if _status_frames == 0:
			_refresh_visual()
	if not _player_near or get_tree().paused or not InputManager.snapshot.interact_pressed:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.is_on_floor() and player.state_name in [&"idle", &"run"]:
		if _status_frames > 0:
			open_sigil_menu()
		else:
			interact(player)


func open_sigil_menu() -> SigilMenu:
	var menu: SigilMenu = SigilMenu.get_or_create(self)
	menu.open_menu()
	return menu


func _build_visual() -> void:
	var hd: Sprite2D = PropArt.make_sprite("altar")
	var tex: Texture2D = null if hd != null else GoldenTex.load_texture("res://assets/_golden/votive_altar.png")
	if hd != null:
		add_child(hd)
		for i: int in HD_FLAME_POS.size():
			var flame: FxCandleFlame = FxCandleFlame.new()
			flame.position = HD_FLAME_POS[i]
			flame.scale = Vector2.ONE * HD_FLAME_SCALE[i]
			flame.z_index = 1
			add_child(flame)
			_hd_flames.append(flame)
	elif tex != null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.texture = tex
		_sprite.hframes = 2
		_sprite.position = Vector2(0.0, -16.0)
		add_child(_sprite)
	else:
		var base: Polygon2D = Polygon2D.new()
		base.color = Color("#545e6f") # Bell-shaped stone/iron pedestal
		base.polygon = PackedVector2Array([
			Vector2(-10, 0), Vector2(10, 0), Vector2(6, -14), Vector2(-6, -14),
		])
		add_child(base)

		var candle: ColorRect = ColorRect.new()
		candle.position = Vector2(-3.0, -22.0)
		candle.size = Vector2(6.0, 8.0)
		candle.color = Color("#f2ead6")
		candle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(candle)

		_flame = Polygon2D.new()
		_flame.position = Vector2(0.0, -26.0)
		_flame.polygon = PackedVector2Array([
			Vector2(0, -6), Vector2(3.5, -1), Vector2(2.5, 3), Vector2(0, 4), Vector2(-2.5, 3), Vector2(-3.5, -1),
		])
		add_child(_flame)

	_prompt = Label.new()
	_prompt.position = Vector2(-28.0, -44.0)
	_prompt.add_theme_font_size_override(&"font_size", 7)
	_prompt.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override(&"outline_size", 2)
	add_child(_prompt)


func _build_area() -> void:
	var area: Area2D = Area2D.new()
	area.collision_layer = CombatLayers.LAYER_INTERACTABLE
	area.collision_mask = CombatLayers.LAYER_PLAYER_BODY
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(28.0, 28.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -14.0)
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(func(b: Node2D) -> void:
		if b.is_in_group(&"player"):
			_player_near = true
			_refresh_visual()
	)
	area.body_exited.connect(func(b: Node2D) -> void:
		if b.is_in_group(&"player"):
			_player_near = false
			_refresh_visual()
	)


func _refresh_visual() -> void:
	if _sprite != null:
		_sprite.frame = 1 if is_lit else 0
	for flame: FxCandleFlame in _hd_flames:
		flame.visible = is_lit
	if _flame != null:
		_flame.color = Color("#ffc857") if is_lit else Color("#1a1726")
	if _prompt != null:
		if _status_frames > 0:
			_prompt.text = UiText.t("ALTAR_SAVED_SIGILS") if not GameState.sigils_owned.is_empty() else UiText.t("ALTAR_SAVED")
			_prompt.visible = true
		elif _player_near:
			_prompt.text = UiText.t("ALTAR_REST") if is_lit else UiText.t("ALTAR_LIGHT")
			_prompt.visible = true
		else:
			_prompt.visible = false
