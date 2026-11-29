class_name ObolDrop
extends CharacterBody2D
## Collectible Obol coin dropped when an enemy dies (03 §3.3, §8).

@export var value: int = 1

var _pickup_area: Area2D
var _frames_alive: int = 0


func _ready() -> void:
	collision_layer = 0
	collision_mask = CombatLayers.LAYER_WORLD
	var body_shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(6.0, 6.0)
	body_shape.shape = rect
	add_child(body_shape)

	var visual: Polygon2D = Polygon2D.new()
	visual.color = Color("#a8844a") # Bronze coin
	visual.polygon = PackedVector2Array([
		Vector2(-3, -2), Vector2(0, -3), Vector2(3, -2),
		Vector2(3, 2), Vector2(0, 3), Vector2(-3, 2),
	])
	add_child(visual)

	_pickup_area = Area2D.new()
	_pickup_area.collision_layer = 0
	_pickup_area.collision_mask = CombatLayers.LAYER_PLAYER_BODY
	var pshape: CollisionShape2D = CollisionShape2D.new()
	var prect: RectangleShape2D = RectangleShape2D.new()
	prect.size = Vector2(14.0, 14.0)
	pshape.shape = prect
	_pickup_area.add_child(pshape)
	add_child(_pickup_area)


func _physics_process(delta: float) -> void:
	_frames_alive += 1
	velocity.y = minf(velocity.y + 900.0 * delta, 320.0)
	move_and_slide()
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	if _frames_alive >= 6: # short grace period so drops spread visibly before pickup
		for body: Node2D in _pickup_area.get_overlapping_bodies():
			if body.is_in_group(&"player"):
				GameState.add_obol(value)
				queue_free()
				return
