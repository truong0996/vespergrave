class_name CenserBearer
extends EnemyBase
## Censer Bearer / Kẻ Cầm Lư (`censer_bearer`, 06 §2):
## Ranged (12 HP): swings censer 0.5 s -> throws arcing ember (parryable/clashable);
## backs away when Taper closes in (< ai.retreat_range px).
## ai keys (censer_bearer.tres): retreat_range, facing_deadzone, cooldown_time, ember_gravity,
## ember_up_velocity, ember_min_flight_time, ember_max_speed_x, ember_min_speed_x,
## ember_fallback_speed_x, ember_spawn_offset_x/_y, ember_lifetime, ember_size_x/_y.

enum State { IDLE, TELEGRAPH, COOLDOWN }

var ai_state: State = State.IDLE
var _state_frames: int = 0
var _throw_target_x: float = 0.0
var _throw_shown: bool = false


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#4b3754")
	_attach_anim("censer_bearer")


func _desired_anim() -> StringName:
	match ai_state:
		State.TELEGRAPH:
			_throw_shown = false
			return &"telegraph"
		State.COOLDOWN:
			if anim.current == &"throw" and anim.finished:
				_throw_shown = true
			return &"idle" if _throw_shown else &"throw"
	return &"idle"


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	var ticks: int = Engine.physics_ticks_per_second
	var p: Player = _find_player()

	match ai_state:
		State.IDLE:
			velocity.x = 0.0
			if p != null:
				var dx: float = p.global_position.x - global_position.x
				var dist: float = global_position.distance_to(p.global_position)
				face_toward_x(p.global_position.x, data.ai_value(&"facing_deadzone"))
				if absf(dx) < data.ai_value(&"retreat_range") and not is_on_wall():
					var retreat_dir: int = -facing
					facing = retreat_dir
					if not is_ledge_ahead_of_body():
						velocity.x = retreat_dir * data.move_speed
					facing = 1 if dx > 0.0 else -1
				elif dist <= data.detect_range:
					ai_state = State.TELEGRAPH
					_state_frames = maxi(roundi(data.telegraph_time * ticks), 1)
					_throw_target_x = p.global_position.x
			move_and_slide()
		State.TELEGRAPH:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if in_telegraph_flash(_state_frames):
				show_telegraph(true, true, Vector2(facing * 10.0, -6.0))
			if _state_frames <= 0:
				show_telegraph(true, false)
				_throw_ember()
				ai_state = State.COOLDOWN
				_state_frames = data.ai_frames(&"cooldown_time")
		State.COOLDOWN:
			velocity.x = 0.0
			if p != null:
				var dx: float = p.global_position.x - global_position.x
				if absf(dx) < data.ai_value(&"retreat_range"):
					var old_face: int = facing
					facing = -1 if dx > 0.0 else 1
					if not is_ledge_ahead_of_body():
						velocity.x = facing * data.move_speed
					facing = old_face
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				ai_state = State.IDLE


func _throw_ember() -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var proj: Projectile = Projectile.new()
	container.add_child(proj)
	var ember_gravity: float = data.ai_value(&"ember_gravity")
	var up_vel: float = data.ai_value(&"ember_up_velocity")
	var max_vx: float = data.ai_value(&"ember_max_speed_x")
	var flight_time: float = maxf(2.0 * absf(up_vel) / ember_gravity, data.ai_value(&"ember_min_flight_time"))
	var dx: float = _throw_target_x - global_position.x
	var vx: float = clampf(dx / flight_time, -max_vx, max_vx)
	if absf(vx) < data.ai_value(&"ember_min_speed_x"):
		vx = facing * data.ai_value(&"ember_fallback_speed_x")
	proj.arc_gravity = ember_gravity
	var spawn_off: Vector2 = data.ai_vec(&"ember_spawn_offset")
	proj.launch(
		global_position + Vector2(facing * spawn_off.x, spawn_off.y),
		Vector2(vx, up_vel),
		data.attack_damage,
		self,
		false,
		true, # parryable & clashable!
		0,
		data.ai_value(&"ember_lifetime"),
		data.ai_vec(&"ember_size")
	)
