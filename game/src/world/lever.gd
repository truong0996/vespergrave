class_name Lever
extends Node2D
## Persistent switch (`persist_id`, 08 §3.4). Activated by Pricket slash or interact (`↑`);
## sets `GameState.flags[persist_id] = true` and opens any Gate listening to `persist_id`.

signal activated(persist_id: String)

@export var persist_id: String = ""

var is_activated: bool = false
var _arm: Polygon2D
## HD lever (D-092): two sprites, only the one matching the state is visible.
var _hd_off: Sprite2D = null
var _hd_on: Sprite2D = null
var _prompt: Label
var _player_near: bool = false


func _ready() -> void:
	is_activated = persist_id != "" and GameState.has_flag(persist_id)
	_build_visual()
	_build_triggers()
	_refresh_visual()


func _build_visual() -> void:
	_hd_off = PropArt.make_sprite("lever_off")
	_hd_on = PropArt.make_sprite("lever_on")
	if _hd_off != null and _hd_on != null:
		add_child(_hd_off)
		add_child(_hd_on)
		_build_prompt()
		return
	var base: ColorRect = ColorRect.new()
	base.position = Vector2(-6.0, -4.0)
	base.size = Vector2(12.0, 4.0)
	base.color = Color("#545e6f")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	_arm = Polygon2D.new()
	_arm.position = Vector2(0.0, -4.0)
	_arm.color = Color("#a8844a")
	_arm.polygon = PackedVector2Array([
		Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(1.5, -12), Vector2(-1.5, -12),
	])
	add_child(_arm)
	_build_prompt()


func _build_prompt() -> void:
	_prompt = Label.new()
	_prompt.position = Vector2(-16.0, -28.0)
	_prompt.text = UiText.t("LEVER_PULL")
	_prompt.visible = false
	_prompt.add_theme_font_size_override(&"font_size", 7)
	add_child(_prompt)


func _build_triggers() -> void:
	var hurt: Hurtbox = Hurtbox.new()
	hurt.owner_entity = self
	hurt.grants_flame = false
	hurt.collision_layer = CombatLayers.LAYER_ENEMY_HURTBOX
	hurt.collision_mask = CombatLayers.LAYER_PLAYER_HITBOX
	var hs: CollisionShape2D = CollisionShape2D.new()
	var hr: RectangleShape2D = RectangleShape2D.new()
	hr.size = Vector2(16.0, 16.0)
	hs.shape = hr
	hs.position = Vector2(0.0, -8.0)
	hurt.add_child(hs)
	add_child(hurt)
	hurt.hit_received.connect(func(_info: DamageInfo, _hb: Hitbox) -> void: activate())

	var area: Area2D = Area2D.new()
	area.collision_layer = CombatLayers.LAYER_INTERACTABLE
	area.collision_mask = CombatLayers.LAYER_PLAYER_BODY
	var as_node: CollisionShape2D = CollisionShape2D.new()
	var ar: RectangleShape2D = RectangleShape2D.new()
	ar.size = Vector2(24.0, 24.0)
	as_node.shape = ar
	as_node.position = Vector2(0.0, -10.0)
	area.add_child(as_node)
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


func _physics_process(_delta: float) -> void:
	if _player_near and not is_activated and InputManager.snapshot.interact_pressed:
		activate()


func activate() -> void:
	if is_activated:
		return
	is_activated = true
	if persist_id != "":
		GameState.set_flag(persist_id, true)
	_refresh_visual()
	Sfx.play(&"lever")
	activated.emit(persist_id)


func _refresh_visual() -> void:
	if _hd_off != null and _hd_on != null:
		_hd_off.visible = not is_activated
		_hd_on.visible = is_activated
	if _arm != null:
		_arm.rotation = 0.55 if is_activated else -0.55
		_arm.color = Color("#ffc857") if is_activated else Color("#a8844a")
	if _prompt != null:
		_prompt.visible = _player_near and not is_activated
