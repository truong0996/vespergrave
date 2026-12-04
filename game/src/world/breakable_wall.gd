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
var _draft_phase: float = 0.0
var _broken: bool = false
## HD wall (D-092): a 16x16 slice (upper/lower half by row) of the intact art, swapped for the cracked art at half HP.
var _hd_sprite: Sprite2D = null
var _hd_half: int = 0


func _process(delta: float) -> void:
	_draft_phase += delta * 3.0
	queue_redraw()
	if not GameState.has_sigil("sigil_grave_seer"):
		return
	var p: Player = get_tree().get_first_node_in_group(&"player") as Player
	if p == null or global_position.distance_to(p.global_position) > 96.0:
		return
	_hint_timer -= delta
	if _hint_timer <= 0.0:
		_hint_timer = 1.2
		CameraRig.shake_current(get_tree(), 1.0, 0.12) # Subtle Grave-Seer rumble near hidden walls (04 §3)


func _draw() -> void:
	# Subtle draft tell lines leaking through cracks so hidden walls are never un-hinted (05 §4.5).
	var sway: float = sin(_draft_phase) * 2.5
	var c: Color = Color("#d8cbb8", 0.45)
	draw_line(Vector2(-7.0, -3.0), Vector2(-12.0 + sway, -4.0), c, 1.0)
	draw_line(Vector2(7.0, 2.0), Vector2(12.0 - sway, 1.0), c, 1.0)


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

	_hd_half = posmod(int(roundf(position.y / 16.0)), 2)
	_set_hd_art("wall_intact")
	if _hd_sprite == null:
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
		if _hd_sprite != null and _health.current_hp > 0 and _health.current_hp * 2 <= hp:
			_set_hd_art("wall_cracked")


func _set_hd_art(prop: String) -> void:
	var tex: Texture2D = PropArt.texture(prop)
	if tex == null:
		return
	if _hd_sprite == null:
		_hd_sprite = Sprite2D.new()
		_hd_sprite.name = "HdWall"
		_hd_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_hd_sprite.scale = Vector2.ONE / 3.0
		_hd_sprite.region_enabled = true
		add_child(_hd_sprite)
	_hd_sprite.texture = tex
	_hd_sprite.region_rect = Rect2(0.0, _hd_half * 48.0, 48.0, 48.0)


func _on_broken() -> void:
	if _broken:
		return
	_broken = true
	Sfx.play_at(&"wall_break", global_position)
	if persist_id != "":
		GameState.set_flag(persist_id, true)
	var container: Node = get_parent()
	if container != null:
		for sibling: Node in container.get_children():
			var other: BreakableWall = sibling as BreakableWall
			if other != null and other != self and not other._broken:
				if global_position.distance_to(other.global_position) <= 22.0:
					other._on_broken()
	queue_free()
