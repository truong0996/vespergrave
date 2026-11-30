class_name ReliquaryPilgrim
extends EnemyBase
## Reliquary Pilgrim / Kẻ Hành Hương (`pilgrim`, 06 §2):
## Shielded (12 HP): carries a bronze reliquary box in front (`facing`).
## Frontal horizontal hits are blocked; vulnerable from behind and from above (pogo works!).
## Performs a close-range unparryable slam (purple Gloam telegraph 03 §3.2).
## ai keys (pilgrim.tres): facing_deadzone, turn_cooldown, slam_trigger_range_x/_y, slam_time,
## slam_hitbox_size_x/_y, slam_hitbox_offset_x/_y, recover_time.

enum State { PATROL, TELEGRAPH, SLAM, RECOVER }

var ai_state: State = State.PATROL
var _state_frames: int = 0
var _turn_cooldown: int = 0
var _shield_poly: Polygon2D


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#3e4657") # Stone hooded robe
	_shield_poly = Polygon2D.new()
	_shield_poly.name = "ReliquaryShield"
	_shield_poly.color = Color("#a8844a") # Bronze box in front
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	_shield_poly.polygon = PackedVector2Array([
		Vector2(hx - 2.0, -hy * 0.6), Vector2(hx + 6.0, -hy * 0.6),
		Vector2(hx + 6.0, hy * 0.7), Vector2(hx - 2.0, hy * 0.7),
	])
	visual.add_child(_shield_poly)
	_attach_anim("pilgrim")
	if anim != null:
		_shield_poly.visible = false # the reliquary box is part of the painted sprite


func _desired_anim() -> StringName:
	match ai_state:
		State.TELEGRAPH:
			return &"telegraph"
		State.SLAM, State.RECOVER:
			return &"slam"
	return &"walk"


## Frontal horizontal/upward attacks are blocked by the reliquary box; slashes from behind or above hit (06 §2).
func is_attack_shielded(attack_dir: Vector2, attacker_pos: Vector2) -> bool:
	if attack_dir.y > 0.5: # downward slash / pogo from above hits and bounces
		return false
	# Horizontal and upward slashes are judged by side: the reliquary covers the whole front (06 §2).
	var rel_x: float = attacker_pos.x - global_position.x
	return rel_x != 0.0 and signf(rel_x) == float(facing)


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	var ticks: int = Engine.physics_ticks_per_second
	_turn_cooldown = maxi(_turn_cooldown - 1, 0)

	match ai_state:
		State.PATROL:
			var p: Player = _find_player()
			if p != null and global_position.distance_to(p.global_position) <= data.detect_range:
				var dx: float = p.global_position.x - global_position.x
				if absf(dx) > data.ai_value(&"facing_deadzone") and signf(dx) != float(facing) and _turn_cooldown == 0:
					facing = 1 if dx > 0.0 else -1
					_turn_cooldown = data.ai_frames(&"turn_cooldown") # slow turn so Taper can dash/jump behind
				var trigger: Vector2 = data.ai_vec(&"slam_trigger_range")
				if absf(dx) <= trigger.x and absf(p.global_position.y - global_position.y) <= trigger.y:
					_enter_telegraph(ticks)
					move_and_slide()
					return
			if is_on_wall() or is_ledge_ahead_of_body():
				facing = -facing
			velocity.x = facing * data.move_speed
			move_and_slide()
		State.TELEGRAPH:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_enter_slam(ticks)
		State.SLAM:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				attack_hitbox.deactivate()
				ai_state = State.RECOVER
				_state_frames = data.ai_frames(&"recover_time")
		State.RECOVER:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				ai_state = State.PATROL


func _enter_telegraph(ticks: int) -> void:
	ai_state = State.TELEGRAPH
	_state_frames = maxi(roundi(data.telegraph_time * ticks), 1)
	# Purple Gloam smoke telegraph = unparryable (03 §3.2, 11 §2).
	show_telegraph(false, true, Vector2(facing * 12.0, -4.0))


func _enter_slam(ticks: int) -> void:
	show_telegraph(false, false)
	ai_state = State.SLAM
	_state_frames = roundi(data.ai_value(&"slam_time") * ticks)
	var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	var arect: RectangleShape2D = ashape.shape as RectangleShape2D
	arect.size = data.ai_vec(&"slam_hitbox_size")
	var hit_off: Vector2 = data.ai_vec(&"slam_hitbox_offset")
	attack_hitbox.position = Vector2(facing * hit_off.x, hit_off.y)
	var dmg: int = data.attack_damage if data.attack_damage > 0 else 1
	var info: DamageInfo = DamageInfo.create(dmg, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, false)
	attack_hitbox.activate(info)
