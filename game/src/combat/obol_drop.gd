class_name ObolDrop
extends CharacterBody2D
## Collectible Obol coin dropped when an enemy dies (03 §3.3, §8).
## Pops outward on spawn, then homes toward Taper when within `CombatTuning.obol_magnet_radius` (09 M3).
## All motion/pickup numbers live in CombatTuning ("Obol Drops" group).

@export var value: int = 1

var tuning: CombatTuning

var _pickup_area: Area2D
var _frames_alive: int = 0
var _magnetizing: bool = false


func _ready() -> void:
	tuning = load(CombatTuning.PATH) as CombatTuning
	collision_layer = 0
	collision_mask = CombatLayers.LAYER_WORLD
	var body_shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = tuning.obol_body_size
	body_shape.shape = rect
	add_child(body_shape)

	var coin: Sprite2D = PropArt.make_sprite("obol") # HD bronze funerary coin (D-092)
	if coin != null:
		add_child(coin)
	else:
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
	prect.size = tuning.obol_pickup_size
	pshape.shape = prect
	_pickup_area.add_child(pshape)
	add_child(_pickup_area)


func _physics_process(delta: float) -> void:
	_frames_alive += 1
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if _frames_alive >= tuning.obol_magnet_delay_frames and player != null:
		var dist: float = global_position.distance_to(player.global_position)
		if dist <= tuning.obol_magnet_radius:
			_magnetizing = true
	if _magnetizing and player != null:
		var dir: Vector2 = (player.global_position - global_position).normalized()
		global_position += dir * tuning.obol_magnet_speed * delta
	else:
		velocity.y = minf(velocity.y + tuning.obol_gravity * delta, tuning.obol_max_fall_speed)
		move_and_slide()
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, tuning.obol_floor_friction * delta)
	if _frames_alive >= tuning.obol_pickup_grace_frames: # short grace period so drops spread visibly before pickup
		for body: Node2D in _pickup_area.get_overlapping_bodies():
			if body.is_in_group(&"player"):
				GameState.add_obol(value)
				queue_free()
				return
