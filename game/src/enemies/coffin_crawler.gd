class_name CoffinCrawler
extends EnemyBase
## Coffin Crawler / Quan Tài Bò (`coffin_crawler`, 06 §2):
## Charger (16 HP): sees player -> lid cracks & shakes 0.45 s (unparryable purple telegraph)
## -> charges at swoop_speed; hitting a wall flips lid open and stuns for stun_duration (punish window).
## ai keys (coffin_crawler.tres): detect_vertical_range, charge_time, charge_cooldown.

enum State { PATROL, TELEGRAPH, CHARGE, STUNNED }

var ai_state: State = State.PATROL
var _state_frames: int = 0
var _cooldown_frames: int = 0


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#3d3020") # Dark wooden coffin
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	body_poly.polygon = PackedVector2Array([
		Vector2(-hx, -hy * 0.7), Vector2(hx * 0.85, -hy), Vector2(hx, hy), Vector2(-hx, hy),
	])
	_attach_anim("coffin_crawler")


func _desired_anim() -> StringName:
	match ai_state:
		State.TELEGRAPH:
			return &"telegraph"
		State.CHARGE:
			return &"charge"
		State.STUNNED:
			return &"stunned"
	return &"crawl"


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	var ticks: int = Engine.physics_ticks_per_second
	_cooldown_frames = maxi(_cooldown_frames - 1, 0)

	match ai_state:
		State.PATROL:
			if is_on_wall() or is_ledge_ahead_of_body():
				facing = -facing
			velocity.x = facing * data.move_speed
			move_and_slide()
			var p: Player = _find_player()
			if p != null and _cooldown_frames == 0:
				var dx: float = p.global_position.x - global_position.x
				var dy: float = absf(p.global_position.y - global_position.y)
				if absf(dx) <= data.detect_range and dy <= data.ai_value(&"detect_vertical_range"):
					facing = 1 if dx >= 0.0 else -1
					ai_state = State.TELEGRAPH
					_state_frames = maxi(roundi(data.telegraph_time * ticks), 1)
					show_telegraph(false, true, Vector2(0.0, -10.0))
		State.TELEGRAPH:
			velocity.x = 0.0
			move_and_slide()
			body_poly.position.x = 1.0 if (_state_frames % 2 == 0) else -1.0
			_state_frames -= 1
			if _state_frames <= 0:
				body_poly.position.x = 0.0
				show_telegraph(false, false)
				ai_state = State.CHARGE
				_state_frames = data.ai_frames(&"charge_time")
				var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, false)
				attack_hitbox.activate(info)
		State.CHARGE:
			velocity.x = facing * data.swoop_speed
			move_and_slide()
			_state_frames -= 1
			if is_on_wall():
				attack_hitbox.deactivate()
				ai_state = State.STUNNED
				_state_frames = maxi(roundi(data.stun_duration * ticks), 1)
			elif _state_frames <= 0 or is_ledge_ahead_of_body():
				attack_hitbox.deactivate()
				ai_state = State.PATROL
				_cooldown_frames = data.ai_frames(&"charge_cooldown")
		State.STUNNED:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				ai_state = State.PATROL
				_cooldown_frames = data.ai_frames(&"charge_cooldown")
				facing = -facing
