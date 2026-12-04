class_name GloamVeil
extends StaticBody2D
## Dense gray-purple mist barrier (`G` in ASCII, 04 §1, 05 §4.4).
## Blocks passage until burned away by slash/spell after acquiring Ignite (`Ability.IGNITE`).

@export var persist_id: String = ""
@export var size: Vector2 = Vector2(16.0, 16.0)

var _hurtbox: Hurtbox
var _burned: bool = false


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

	var bg: ColorRect = ColorRect.new()
	bg.position = -size * 0.5
	bg.size = size
	var hd_tex: Texture2D = PropArt.texture("veil")
	bg.color = Color("#2a1b36", 0.88) if hd_tex != null else Color("#3e284b", 0.92)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	if hd_tex != null:
		# HD strands (D-092): the middle 48x48 px (16x16 units) of the curtain, so stacked cells line up.
		var strands: Sprite2D = Sprite2D.new()
		strands.texture = hd_tex
		strands.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		strands.region_enabled = true
		var tex_size: Vector2 = hd_tex.get_size()
		strands.region_rect = Rect2((tex_size.x - 48.0) * 0.5, (tex_size.y - 48.0) * 0.5, 48.0, 48.0)
		strands.scale = size / 48.0
		add_child(strands)
	else:
		var wisp: ColorRect = ColorRect.new()
		wisp.position = -size * 0.5 + Vector2(3.0, 2.0)
		wisp.size = size - Vector2(6.0, 4.0)
		wisp.color = Color("#9a84a0", 0.55)
		wisp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(wisp)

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
	if _burned:
		return
	if info.kind != DamageInfo.Kind.SLASH and info.kind != DamageInfo.Kind.SPELL:
		return
	if not GameState.has_ability(Ability.IGNITE):
		return
	burn_connected()


## Burns this GloamVeil tile and any adjacent stacked GloamVeil tiles (so a doorway column burns cleanly in 1 slash).
func burn_connected() -> void:
	if _burned:
		return
	_burned = true
	Sfx.play_at(&"ignite", global_position)
	if persist_id != "":
		GameState.set_flag(persist_id, true)
	var container: Node = get_parent()
	if container != null:
		for sibling: Node in container.get_children():
			var other: GloamVeil = sibling as GloamVeil
			if other != null and other != self and not other._burned:
				if global_position.distance_to(other.global_position) <= 22.0:
					other.burn_connected()
	queue_free()
