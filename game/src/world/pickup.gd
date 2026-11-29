class_name Pickup
extends Area2D
## Collectible world pickup (`pickup:<id>` in ASCII, 04 §1–§4, 05 §5).
## Supports Flicker (`dash`), Ignite (`ignite`), Ember Shot (`spell_shot`), Pricket, Bell Shard, Wax Shard, Beeswax Ring, Sigils.

@export var pickup_id: String = ""
@export var persist_id: String = ""
@export var required_flag: String = ""

var _collected: bool = false
var _visual: Polygon2D = null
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

	_visual = Polygon2D.new()
	_visual.color = _color_for_pickup(pickup_id)
	_visual.polygon = PackedVector2Array([
		Vector2(0.0, -8.0), Vector2(7.0, 0.0), Vector2(0.0, 8.0), Vector2(-7.0, 0.0),
	])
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
			return ["FLICKER", "Dash across wide chasms [Z / K / Shift]"]
		"ignite":
			GameState.grant_ability(Ability.IGNITE)
			return ["IGNITE", "Slash or cast to burn Gloam Veils"]
		"spell_shot":
			GameState.grant_spell("spell_shot", 1)
			return ["EMBER SHOT", "Tap [L] + Left/Right to cast fireball (33 Flame)"]
		"pricket":
			GameState.pricket_level = maxi(GameState.pricket_level, 1)
			GameState.set_flag("has_pricket", true)
			return ["THE PRICKET", "Slash [C / J] — Deflect blows with timed strikes"]
		"bell_shard_1":
			GameState.set_flag("bell_shard_1", true)
			return ["BELL SHARD I", "First shard of Vespergrave reclaimed"]
	if id.begins_with("wax_shard"):
		GameState.wax_shards += 1
		if GameState.wax_shards % 4 == 0:
			GameState.wax_max = mini(GameState.wax_max + 1, 9)
			GameState.heal_wax(1)
			EventBus.wax_changed.emit(GameState.wax, GameState.wax_max)
			return ["WAX SHARD (%d/4)" % (GameState.wax_shards % 4 if GameState.wax_shards % 4 != 0 else 4), "+1 Max Wax!"]
		return ["WAX SHARD (%d/4)" % (GameState.wax_shards % 4), "Collect 4 shards to increase Max Wax"]
	if id.begins_with("beeswax_ring"):
		GameState.inches = mini(GameState.inches + 1, 10)
		return ["BEESWAX RING", "+1 Inch capacity (%d Inches)" % GameState.inches]
	if id.begins_with("sigil_"):
		if not GameState.sigils_owned.has(id):
			GameState.sigils_owned.append(id)
		return [id.to_upper().replace("_", " "), "Equip Sigils at a Votive Altar"]
	return [id.to_upper(), "Item acquired"]


static func _color_for_pickup(id: String) -> Color:
	match id:
		"dash":
			return Color("#ffc857")
		"ignite":
			return Color("#f08a2c")
		"spell_shot":
			return Color("#e25a2c")
		"bell_shard_1":
			return Color("#d9c27e")
	if id.begins_with("sigil_"):
		return Color("#9a84a0")
	return Color("#f2ead6")
