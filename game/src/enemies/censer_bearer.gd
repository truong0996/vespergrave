class_name CenserBearer
extends EnemyBase
## Censer Bearer / Kẻ Cầm Lư (`censer_bearer`, 06 §2):
## Ranged (12 HP): swings censer 0.5 s -> throws arcing ember (parryable/clashable);
## backs away when Taper closes in (< 56 px).

enum State { IDLE, TELEGRAPH, COOLDOWN }

const RETREAT_RANGE: float = 56.0
const EMBER_GRAVITY: float = 420.0
const EMBER_UP_VEL: float = -175.0

var ai_state: State = State.IDLE
var _state_frames: int = 0
var _throw_target_x: float = 0.0


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#4b3754")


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
				if absf(dx) > 4.0:
					facing = 1 if dx > 0.0 else -1
				if absf(dx) < RETREAT_RANGE and not is_on_wall():
					var retreat_dir: int = -facing
					facing = retreat_dir
					if not is_ledge_ahead(data.body_size.x * 0.5 + 4.0):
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
			if _state_frames <= 6:
				show_telegraph(true, true, Vector2(facing * 10.0, -6.0))
			if _state_frames <= 0:
				show_telegraph(true, false)
				_throw_ember()
				ai_state = State.COOLDOWN
				_state_frames = roundi(1.2 * ticks)
		State.COOLDOWN:
			velocity.x = 0.0
			if p != null:
				var dx: float = p.global_position.x - global_position.x
				if absf(dx) < RETREAT_RANGE:
					var old_face: int = facing
					facing = -1 if dx > 0.0 else 1
					if not is_ledge_ahead(data.body_size.x * 0.5 + 4.0):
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
	var flight_time: float = maxf(2.0 * absf(EMBER_UP_VEL) / EMBER_GRAVITY, 0.4)
	var dx: float = _throw_target_x - global_position.x
	var vx: float = clampf(dx / flight_time, -220.0, 220.0)
	if absf(vx) < 60.0:
		vx = facing * 90.0
	proj.arc_gravity = EMBER_GRAVITY
	proj.launch(
		global_position + Vector2(facing * 8.0, -6.0),
		Vector2(vx, EMBER_UP_VEL),
		data.attack_damage,
		self,
		false,
		true, # parryable & clashable!
		0,
		2.0,
		Vector2(8.0, 8.0)
	)
