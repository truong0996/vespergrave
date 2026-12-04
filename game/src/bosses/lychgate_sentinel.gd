class_name LychgateSentinel
extends BossBase
## Lychgate Sentinel — R0 Gatekeeper Boss (06 §5.1):
## HP 60, Stagger 20, Phase 2 (<= 50% HP): purple lantern + +15% speed + Mace Slam waves.
## Attacks:
##  1. Mace Slam: 0.6s telegraph (warm parryable!), 64px slam; P2 spawns 2 unparryable floor waves (200 px/s); punish 0.8s.
##  2. Shield Charge: 0.5s purple telegraph (unparryable), charges 300 px/s to wall -> stun 1.0s; P2 charges 2x.
##  3. Leap Slam: 0.4s purple telegraph (unparryable), leaps toward player X (0.9s air) -> 48px AoE; punish 0.6s.
## All numbers live in boss_lychgate_sentinel.tres `ai` (charge speed = swoop_speed); keys are grouped
## per attack: mace_slam_*, shield_charge_*, leap_*, shockwave_*, plus idle/facing/weight keys.

enum State { IDLE, TELEGRAPH, ACTIVE, PUNISH }

var ai_state: State = State.IDLE
var current_attack: StringName = &""
var _state_frames: int = 0
var _charges_left: int = 0
var _leap_vx: float = 0.0
var _leap_aoe_frames: int = 0
var _lantern: Polygon2D


func _ready() -> void:
	boss_display_name = "BOSS_LYCHGATE_SENTINEL"
	super._ready()


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#545e6f") # Iron-stone knight armor
	_lantern = visual.get_node_or_null("GloamFlame") as Polygon2D
	if _lantern != null:
		_lantern.color = Color("#3e4657") # Dim/extinguished in Phase 1 (06 §5.1)
	# Painted armour; the lantern flame stays a Polygon2D (phase-coloured) glued to each frame's anchor_flame.
	anim = EnemyAnim.attach(self, EnemyAnim.BOSS_DIR, "sentinel", _lantern)


func _desired_anim() -> StringName:
	match ai_state:
		State.TELEGRAPH:
			match current_attack:
				&"shield_charge":
					return &"charge_telegraph"
				&"leap_slam":
					return &"leap_telegraph"
			return &"slam_telegraph"
		State.ACTIVE:
			match current_attack:
				&"shield_charge":
					return &"charge"
				&"leap_slam":
					return &"leap"
			return &"slam"
		State.PUNISH:
			if current_attack == &"mace_slam":
				return &"slam" # mace stays planted while the punish window is open
	return &"idle"


func on_phase_entered(new_phase: int) -> void:
	if new_phase >= 2 and _lantern != null:
		_lantern.color = Color("#9a84a0") # Lantern bursts with Gloam purple flame


func on_staggered() -> void:
	ai_state = State.IDLE
	current_attack = &""
	_leap_aoe_frames = 0
	visual.scale = Vector2(float(facing), 0.85)


func on_stagger_recovered() -> void:
	visual.scale = Vector2(float(facing), 1.0)
	_enter_idle(roundi(data.ai_value(&"idle_after_stagger_frames")))


func _speed_mult() -> float:
	return data.ai_value(&"phase2_speed_mult") if phase >= 2 else 1.0


func _scaled_frames(sec: float) -> int:
	return maxi(roundi((sec / _speed_mult()) * Engine.physics_ticks_per_second), 1)


func ai_step(delta: float) -> void:
	var p: Player = _find_player()
	match ai_state:
		State.IDLE:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_choose_next_attack(p)
		State.TELEGRAPH:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if current_attack == &"mace_slam" and in_telegraph_flash(_state_frames):
				show_telegraph(true, true, Vector2(facing * 24.0, -10.0))
			if _state_frames <= 0:
				_begin_active(p)
		State.ACTIVE:
			_step_active(delta)
		State.PUNISH:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_enter_idle(roundi(data.ai_value(&"idle_after_punish_frames")))


func _enter_idle(frames: int) -> void:
	ai_state = State.IDLE
	_state_frames = frames


func _choose_next_attack(p: Player) -> void:
	if p != null:
		face_toward_x(p.global_position.x, data.ai_value(&"facing_deadzone"))
	var dist: float = absf(p.global_position.x - global_position.x) if p != null else data.ai_value(&"default_player_dist")
	var near_mace: bool = dist < data.ai_value(&"mace_slam_near_range")
	var far_charge: bool = dist >= data.ai_value(&"shield_charge_far_range")
	var weights: Dictionary = {
		&"mace_slam": data.ai_value(&"mace_slam_weight_near") if near_mace else data.ai_value(&"mace_slam_weight_far"),
		&"shield_charge": data.ai_value(&"shield_charge_weight_far") if far_charge else data.ai_value(&"shield_charge_weight_near"),
		&"leap_slam": data.ai_value(&"leap_slam_weight"),
	}
	current_attack = pick_weighted_attack(weights)
	ai_state = State.TELEGRAPH
	match current_attack:
		&"mace_slam":
			_state_frames = _scaled_frames(data.ai_value(&"mace_slam_telegraph"))
		&"shield_charge":
			_charges_left = roundi(data.ai_value(&"shield_charge_count_p2") if phase >= 2 else data.ai_value(&"shield_charge_count_p1"))
			_state_frames = _scaled_frames(data.ai_value(&"shield_charge_telegraph"))
			show_telegraph(false, true, Vector2(facing * 14.0, 2.0))
		&"leap_slam":
			_state_frames = _scaled_frames(data.ai_value(&"leap_slam_telegraph"))
			show_telegraph(false, true, Vector2(0.0, 12.0))


func _begin_active(p: Player) -> void:
	show_telegraph(true, false)
	ai_state = State.ACTIVE
	var ticks: int = Engine.physics_ticks_per_second
	match current_attack:
		&"mace_slam":
			_state_frames = roundi(data.ai_value(&"mace_slam_active_time") * ticks)
			_activate_box(data.ai_vec(&"mace_slam_hitbox_size"), _facing_offset(&"mace_slam_hitbox_offset"), true)
			if phase >= 2:
				_spawn_shockwaves()
		&"shield_charge":
			_state_frames = roundi(data.ai_value(&"shield_charge_max_time") * ticks)
			_activate_box(data.ai_vec(&"shield_charge_hitbox_size"), _facing_offset(&"shield_charge_hitbox_offset"), false)
		&"leap_slam":
			_leap_aoe_frames = 0
			var air_time: float = data.ai_value(&"leap_air_time") / _speed_mult()
			_state_frames = maxi(roundi(air_time * ticks), roundi(data.ai_value(&"leap_min_air_frames")))
			var target_x: float = p.global_position.x if p != null else global_position.x + facing * data.ai_value(&"leap_default_target_x")
			var max_vx: float = data.ai_value(&"leap_max_speed_x")
			_leap_vx = clampf((target_x - global_position.x) / air_time, -max_vx, max_vx)
			velocity.y = -0.5 * data.gravity * air_time
			velocity.x = _leap_vx
			attack_hitbox.deactivate()


func _step_active(delta: float) -> void:
	match current_attack:
		&"mace_slam":
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				attack_hitbox.deactivate()
				_enter_punish(data.ai_value(&"mace_slam_punish"))
		&"shield_charge":
			apply_gravity(delta)
			velocity.x = facing * data.swoop_speed * _speed_mult()
			move_and_slide()
			_state_frames -= 1
			if is_on_wall() or _state_frames <= 0:
				attack_hitbox.deactivate()
				_charges_left -= 1
				if _charges_left > 0:
					facing = -facing
					ai_state = State.TELEGRAPH
					_state_frames = _scaled_frames(data.ai_value(&"shield_charge_telegraph")) # 06 §5.1: every charge telegraphs
					show_telegraph(false, true, Vector2(facing * 14.0, 2.0))
				else:
					_enter_punish(data.ai_value(&"shield_charge_punish"))
		&"leap_slam":
			if _leap_aoe_frames > 0:
				apply_gravity(delta)
				velocity.x = 0.0
				move_and_slide()
				_leap_aoe_frames -= 1
				if _leap_aoe_frames == 0:
					attack_hitbox.deactivate()
					_enter_punish(data.ai_value(&"leap_slam_punish"))
				return
			velocity.x = _leap_vx
			apply_gravity(delta)
			move_and_slide()
			_state_frames -= 1
			if is_on_floor() and velocity.y >= 0.0:
				_activate_box(data.ai_vec(&"leap_aoe_hitbox_size"), _facing_offset(&"leap_aoe_hitbox_offset"), false)
				CameraRig.shake_current(get_tree(), data.ai_value(&"leap_shake_intensity"), data.ai_value(&"leap_shake_duration"))
				_leap_aoe_frames = roundi(data.ai_value(&"leap_aoe_frames"))


func _enter_punish(sec: float) -> void:
	ai_state = State.PUNISH
	_state_frames = _scaled_frames(sec)


## ai Vector2 offset `<key>_x/_y` with x mirrored by facing.
func _facing_offset(key: StringName) -> Vector2:
	var off: Vector2 = data.ai_vec(key)
	return Vector2(facing * off.x, off.y)


func _activate_box(size: Vector2, offset: Vector2, parryable_flag: bool) -> void:
	var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	(ashape.shape as RectangleShape2D).size = size
	attack_hitbox.position = offset
	var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, parryable_flag)
	attack_hitbox.activate(info)


func _spawn_shockwaves() -> void:
	Sfx.play_at(&"boss_slam", global_position)
	var container: Node = get_parent()
	if container == null:
		return
	var spawn_off: Vector2 = data.ai_vec(&"shockwave_offset")
	for dir_x: float in [-1.0, 1.0]:
		var wave: Projectile = Projectile.new()
		wave.art_id = "shockwave"
		container.add_child(wave)
		wave.launch(
			global_position + Vector2(dir_x * spawn_off.x, spawn_off.y),
			Vector2(dir_x * data.ai_value(&"shockwave_speed"), 0.0),
			roundi(data.ai_value(&"shockwave_damage")),
			self,
			false,
			false, # shockwave is unparryable (06 §5.1)
			0,
			data.ai_value(&"shockwave_lifetime"),
			data.ai_vec(&"shockwave_size")
		)
