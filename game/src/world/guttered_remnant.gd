class_name GutteredRemnant
extends Area2D
## Left behind on death holding Taper's lost Obols (03 §6, D-009).
## Touching it recovers all stored Obols and lifts the 66 Flame cap.

signal recovered(obol_amount: int)

@export var obol_amount: int = 0
var _collected: bool = false
var _frames_alive: int = 0


func _ready() -> void:
	add_to_group(&"guttered_remnant")
	collision_layer = CombatLayers.LAYER_INTERACTABLE
	collision_mask = CombatLayers.LAYER_PLAYER_BODY
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(18.0, 22.0)
	shape.shape = rect
	add_child(shape)
	_build_visual()


func _build_visual() -> void:
	var hd: Sprite2D = PropArt.make_sprite("remnant") # HD wax puddle with coins and a ghostly wisp (D-092)
	if hd != null:
		hd.position.y += 10.0 # bottom edge on the floor
		add_child(hd)
	else:
		var puddle: Polygon2D = Polygon2D.new()
		puddle.color = Color("#d4c3a3", 0.9)
		puddle.polygon = PackedVector2Array([
			Vector2(-8, 10), Vector2(8, 10), Vector2(5, 4), Vector2(-5, 4),
		])
		add_child(puddle)

		var wisp: Polygon2D = Polygon2D.new()
		wisp.color = Color("#ffc857")
		wisp.polygon = PackedVector2Array([
			Vector2(0, -10), Vector2(4, -2), Vector2(2, 4), Vector2(-2, 4), Vector2(-4, -2),
		])
		add_child(wisp)

	var label: Label = Label.new()
	label.position = Vector2(-14.0, -24.0)
	label.text = str(obol_amount)
	label.add_theme_font_size_override(&"font_size", 7)
	label.add_theme_color_override(&"font_color", Color("#ffc857"))
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 2)
	add_child(label)


func _physics_process(_delta: float) -> void:
	if _collected:
		return
	_frames_alive += 1
	if _frames_alive < 4 or RoomManager.transitioning:
		return
	for body: Node2D in get_overlapping_bodies():
		if body.is_in_group(&"player"):
			_collect()
			return


func _collect() -> void:
	_collected = true
	var amount: int = GameState.recover_remnant()
	if SaveSystem.has_save(GameState.active_slot):
		SaveSystem.save_slot()
	recovered.emit(amount)
	queue_free()
