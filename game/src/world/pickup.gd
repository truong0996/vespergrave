class_name Pickup
extends Area2D
## Collectible world pickup (`pickup:<id>` in ASCII, 04 §1–§4, 05 §5).
## Supports Flicker (`dash`), Ignite (`ignite`), Hot Wax (`wall_cling`), Ember Shot (`spell_shot`), Pricket, Bell Shard, Wax Shard, Beeswax Ring, Sigils.

@export var pickup_id: String = ""
@export var persist_id: String = ""
@export var required_flag: String = ""

var _collected: bool = false
var _visual: Node2D = null
var _pulse_time: float = 0.0


func _ready() -> void:
	if persist_id != "" and GameState.has_flag(persist_id):
		queue_free()
		return
	collision_layer = CombatLayers.LAYER_INTERACTABLE
	collision_mask = CombatLayers.LAYER_PLAYER_BODY

	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(18.0, 20.0)
	shape_node.shape = rect
	add_child(shape_node)

	_visual = PropArt.make_holder(prop_for(pickup_id)) # HD item icon (D-092), else the diamond below
	if _visual == null:
		var diamond: Polygon2D = Polygon2D.new()
		diamond.color = _color_for_pickup(pickup_id)
		diamond.polygon = PackedVector2Array([
			Vector2(0.0, -8.0), Vector2(7.0, 0.0), Vector2(0.0, 8.0), Vector2(-7.0, 0.0),
		])
		_visual = diamond
	add_child(_visual)

	body_entered.connect(_on_body_entered)
	if required_flag != "" and not GameState.has_flag(required_flag):
		visible = false
		set_deferred(&"monitoring", false)
		EventBus.persist_flag_changed.connect(_on_persist_flag_changed)


func _process(delta: float) -> void:
	if not visible or _visual == null:
		return
	_pulse_time += delta * 4.0
	_visual.position.y = sin(_pulse_time) * 2.5


func _on_persist_flag_changed(flag_id: String, value: Variant) -> void:
	if flag_id == required_flag and bool(value):
		visible = true
		set_deferred(&"monitoring", true)


func _on_body_entered(body: Node2D) -> void:
	if _collected or not visible:
		return
	if not (body is Player):
		return
	collect()


func collect() -> void:
	if _collected:
		return
	_collected = true
	if persist_id != "":
		GameState.set_flag(persist_id, true)
	var banner: Array[String] = _apply_reward(pickup_id)
	EventBus.item_picked_up.emit(pickup_id, banner[0], banner[1])
	queue_free()


static func _apply_reward(id: String) -> Array[String]:
	match id:
		"dash":
			GameState.grant_ability(Ability.DASH)
			return _banner("PICKUP_DASH")
		"ignite":
			GameState.grant_ability(Ability.IGNITE)
			return _banner("PICKUP_IGNITE")
		"wall_cling":
			GameState.grant_ability(Ability.WALL_CLING)
			return _banner("PICKUP_WALL_CLING")
		"spell_shot":
			GameState.grant_spell("spell_shot", 1)
			return _banner("PICKUP_SPELL_SHOT")
		"pricket":
			GameState.pricket_level = maxi(GameState.pricket_level, 1)
			GameState.set_flag("has_pricket", true)
			return _banner("PICKUP_PRICKET")
		"bell_shard_1":
			GameState.set_flag("bell_shard_1", true)
			return _banner("PICKUP_BELL_SHARD_1")
	if id.begins_with("wax_shard"):
		var per_wax: int = maxi(GameState.progression.shards_per_wax, 1)
		var upgraded: bool = GameState.grant_wax_shard()
		var have: int = per_wax if upgraded else GameState.wax_shards % per_wax
		var args: Dictionary = {"n": have, "total": per_wax}
		var sub_key: String = "PICKUP_WAX_SHARD_FULL_SUB" if upgraded else "PICKUP_WAX_SHARD_SUB"
		return [UiText.t("PICKUP_WAX_SHARD_TITLE", args), UiText.t(sub_key, args)]
	if id.begins_with("beeswax_ring"):
		GameState.grant_inch()
		return [UiText.t("PICKUP_BEESWAX_RING_TITLE"), UiText.t("PICKUP_BEESWAX_RING_SUB", {"n": GameState.inches})]
	if id.begins_with("sigil_"):
		if not GameState.sigils_owned.has(id):
			GameState.sigils_owned.append(id)
		var sigil: SigilData = GameState.get_sigil_data(id)
		var title: String = UiText.t(sigil.title_key) if sigil != null else id
		return [title, UiText.t("PICKUP_SIGIL_SUB")]
	return [id, UiText.t("PICKUP_GENERIC_SUB")]


static func _banner(prefix: String) -> Array[String]:
	return [UiText.t(prefix + "_TITLE"), UiText.t(prefix + "_SUB")]


## HD prop icon for a pickup id ("" = no art for it).
static func prop_for(id: String) -> String:
	match id:
		"dash":
			return "item_flicker"
		"ignite":
			return "item_ignite"
		"wall_cling":
			return "item_hot_wax"
		"spell_shot":
			return "item_ember"
	if id.begins_with("bell_shard"):
		return "item_bell_shard"
	if id.begins_with("wax_shard"):
		return "item_wax_shard"
	if id.begins_with("beeswax_ring"):
		return "item_ring"
	if id == "pricket":
		return "item_pricket"
	if id.begins_with("sigil_") and PropArt.manifest().has(id):
		return id # sigil_grave_seer, sigil_kindling, sigil_long_spike, sigil_quick_melt
	return ""


static func _color_for_pickup(id: String) -> Color:
	match id:
		"dash":
			return Color("#ffc857")
		"ignite":
			return Color("#f08a2c")
		"wall_cling":
			return Color("#e8d9a8")
		"spell_shot":
			return Color("#e25a2c")
		"bell_shard_1":
			return Color("#d9c27e")
	if id.begins_with("sigil_"):
		return Color("#9a84a0")
	return Color("#f2ead6")
