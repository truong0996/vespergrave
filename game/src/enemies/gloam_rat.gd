class_name GloamRat
extends EnemyBase
## Gloam Rat / Chuột U (`gloam_rat`, 06 §2):
## Swarm (4 HP, 1 hit): small fast rodent (95 px/s) that scurries toward Taper and hops obstacles.


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#2e2236")
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	body_poly.polygon = PackedVector2Array([
		Vector2(-hx, hy), Vector2(-hx * 0.5, -hy), Vector2(hx, 0.0), Vector2(hx, hy),
	])


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	var p: Player = _find_player()
	if p != null and global_position.distance_to(p.global_position) <= data.detect_range:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 4.0:
			facing = 1 if dx > 0.0 else -1
	elif is_on_wall() or is_ledge_ahead(data.body_size.x * 0.5 + 3.0):
		facing = -facing
	if is_on_wall() and is_on_floor():
		velocity.y = -180.0
	velocity.x = facing * data.move_speed
	move_and_slide()
