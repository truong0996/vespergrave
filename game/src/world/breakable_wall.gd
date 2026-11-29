class_name BreakableWall
extends StaticBody2D
## Persistent destructible wall (`%` in ASCII, 08 §3.4). Broken by Pricket slash or Ember Shot;
## stores `persist_id` in GameState.flags so it stays broken across room reloads and saves.

@export var persist_id: String = ""
@export var size: Vector2 = Vector2(16.0, 16.0)
@export var hp: int = 4

var _hurtbox: Hurtbox
var _health: Health
var _hint_timer: float = 0.0


func _process(delta: float) -> void:
	if not GameState.has_sigil("sigil_grave_seer"):
		return
	var p: Player = get_tree().get_first_node_in_group(&"player") as Player
	if p == null or global_position.distance_to(p.global_position) > 96.0:
		return
	_hint_timer -= delta
	if _hint_timer <= 0.0:
		_hint_timer = 1.2
		CameraRig.shake_current(get_tree(), 1.0, 0.12) # Subtle Grave-Seer rumble near hidden walls (04 §3)


func _ready() -> void:
	if persist_id != "" and GameState.has_flag(persist_id):
		queue_free()
		return
	collision_layer = CombatLayers.LAYER_WORLD
	collision_mask = 0
	var col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	col.shape = rect
	add_child(col)

	var visual: ColorRect = ColorRect.new()
	visual.position = -size * 0.5
	visual.size = size
	visual.color = Color("#6b5a4a") # cracked warm stone/wax mortar
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(visual)

	var crack: Polygon2D = Polygon2D.new()
	crack.color = Color("#1a1726")
	crack.polygon = PackedVector2Array([
		Vector2(-3, -6), Vector2(1, -1), Vector2(-2, 3), Vector2(2, 6),
		Vector2(0, 6), Vector2(-4, 3), Vector2(-1, -1), Vector2(-5, -6),
	])
	add_child(crack)

	_health = Health.new()
	_health.max_hp = hp
	add_child(_health)
	_health.reset(hp)
	_health.died.connect(_on_broken)

	_hurtbox = Hurtbox.new()
	_hurtbox.owner_entity = self
	_hurtbox.grants_flame = false
	_hurtbox.collision_layer = CombatLayers.LAYER_ENEMY_HURTBOX
	_hurtbox.collision_mask = CombatLayers.LAYER_PLAYER_HITBOX
	var hshape: CollisionShape2D = CollisionShape2D.new()
	var hrect: RectangleShape2D = RectangleShape2D.new()
	hrect.size = size + Vector2(4.0, 4.0)
	hshape.shape = hrect
	_hurtbox.add_child(hshape)
	add_child(_hurtbox)
	_hurtbox.hit_received.connect(_on_hit)


func _on_hit(info: DamageInfo, _hb: Hitbox) -> void:
	if info.kind == DamageInfo.Kind.SLASH or info.kind == DamageInfo.Kind.SPELL:
		_health.apply_damage(info)


func _on_broken() -> void:
	if persist_id != "":
		GameState.set_flag(persist_id, true)
	queue_free()
