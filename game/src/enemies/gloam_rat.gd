class_name GloamRat
extends EnemyBase
## Gloam Rat / Chuột U (`gloam_rat`, 06 §2):
## Swarm (4 HP, 1 hit): small fast rodent (move_speed) that scurries toward Taper and hops obstacles.
## ai keys (gloam_rat.tres): facing_deadzone, hop_velocity, swarm_size, swarm_spacing
## (the last two are read by EntityFactory when spawning a swarm marker).


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#2e2236")
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	body_poly.polygon = PackedVector2Array([
		Vector2(-hx, hy), Vector2(-hx * 0.5, -hy), Vector2(hx, 0.0), Vector2(hx, hy),
	])
	_attach_anim("gloam_rat")


func _desired_anim() -> StringName:
	return &"run"


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	var p: Player = _find_player()
	if p != null and global_position.distance_to(p.global_position) <= data.detect_range:
		face_toward_x(p.global_position.x, data.ai_value(&"facing_deadzone"))
	elif is_on_wall() or is_ledge_ahead_of_body():
		facing = -facing
	if is_on_wall() and is_on_floor():
		velocity.y = data.ai_value(&"hop_velocity")
	velocity.x = facing * data.move_speed
	move_and_slide()
