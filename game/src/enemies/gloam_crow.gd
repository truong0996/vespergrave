class_name GloamCrow
extends EnemyBase
## Gloam Crow / Quạ U (`gloam_crow`, 06 §2):
## Flyer-swoop (8 HP): sine hover -> sees player within detect_range -> telegraph_time telegraph
## (warm flash = parryable!) -> swoops at swoop_speed toward locked position -> recovers.
## Parried -> recovers for stun_duration. ai keys (gloam_crow.tres, gloam_crow_summon.tres):
## hover_frequency, hover_amplitude, hover_follow_gain, swoop_time, recover_time, recover_deceleration.

enum State { HOVER, TELEGRAPH, SWOOP, RECOVER }

var ai_state: State = State.HOVER
var _state_frames: int = 0
var _hover_time: float = 0.0
var _swoop_dir: Vector2 = Vector2.LEFT
var _anchor_y: float = 0.0


func _ready() -> void:
	super._ready()
	_anchor_y = global_position.y


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#2e2236")
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	body_poly.polygon = PackedVector2Array([
		Vector2(-hx, 0.0), Vector2(0.0, -hy), Vector2(hx, -2.0), Vector2(2.0, hy),
	])
	_attach_anim("gloam_crow")


func _desired_anim() -> StringName:
	match ai_state:
		State.TELEGRAPH:
			return &"telegraph"
		State.SWOOP:
			return &"swoop"
	return &"fly"


func ai_step(delta: float) -> void:
	var ticks: int = Engine.physics_ticks_per_second
	match ai_state:
		State.HOVER:
			_hover_time += delta
			if is_on_wall():
				facing = -facing
			velocity.x = facing * data.move_speed
			var target_y: float = _anchor_y + sin(_hover_time * data.ai_value(&"hover_frequency")) * data.ai_value(&"hover_amplitude")
			velocity.y = (target_y - global_position.y) * data.ai_value(&"hover_follow_gain")
			move_and_slide()
			var p: Player = _find_player()
			if p != null and global_position.distance_to(p.global_position) <= data.detect_range:
				_enter_telegraph(p, ticks)
		State.TELEGRAPH:
			velocity = Vector2.ZERO
			_state_frames -= 1
			# Warm flash Ramp F ~0.10 s before hitbox turns on (03 §3.2).
			if in_telegraph_flash(_state_frames):
				show_telegraph(true, true, Vector2(facing * 8.0, 0.0))
			if _state_frames <= 0:
				_enter_swoop(ticks)
		State.SWOOP:
			velocity = _swoop_dir * data.swoop_speed
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0 or is_on_wall() or is_on_floor() or is_on_ceiling():
				_enter_recover(ticks)
		State.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, data.ai_value(&"recover_deceleration") * delta)
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_anchor_y = global_position.y
				ai_state = State.HOVER


func on_stunned() -> void:
	ai_state = State.RECOVER
	_state_frames = roundi(data.stun_duration * Engine.physics_ticks_per_second)


func on_attack_interrupted() -> void:
	_enter_recover(Engine.physics_ticks_per_second)


func _enter_telegraph(p: Player, ticks: int) -> void:
	ai_state = State.TELEGRAPH
	_state_frames = maxi(roundi(data.telegraph_time * ticks), 1)
	var to_player: Vector2 = p.global_position - global_position
	_swoop_dir = to_player.normalized() if to_player.length_squared() > 0.0 else Vector2(float(facing), 0.0)
	if _swoop_dir.x != 0.0:
		facing = 1 if _swoop_dir.x > 0.0 else -1
	visual.scale = Vector2(float(facing) * 1.15, 0.9)


func _enter_swoop(ticks: int) -> void:
	ai_state = State.SWOOP
	visual.scale = Vector2(float(facing), 1.0)
	show_telegraph(true, false)
	_state_frames = roundi(data.ai_value(&"swoop_time") * ticks)
	var dmg: int = data.attack_damage if data.attack_damage > 0 else 1
	var info: DamageInfo = DamageInfo.create(dmg, self, _swoop_dir, 0.0, DamageInfo.Kind.SLASH, true)
	attack_hitbox.activate(info)


func _enter_recover(ticks: int) -> void:
	attack_hitbox.deactivate()
	show_telegraph(true, false)
	visual.scale = Vector2(float(facing), 1.0)
	ai_state = State.RECOVER
	_state_frames = roundi(data.ai_value(&"recover_time") * ticks)
