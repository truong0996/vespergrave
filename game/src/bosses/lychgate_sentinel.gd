class_name LychgateSentinel
extends BossBase
## Lychgate Sentinel — R0 Gatekeeper Boss (06 §5.1):
## HP 60, Stagger 20, Phase 2 (<= 50% HP): purple lantern + +15% speed + Mace Slam waves.
## Attacks:
##  1. Mace Slam: 0.6s telegraph (warm parryable!), 64px slam; P2 spawns 2 unparryable floor waves (200 px/s); punish 0.8s.
##  2. Shield Charge: 0.5s purple telegraph (unparryable), charges 300 px/s to wall -> stun 1.0s; P2 charges 2x.
##  3. Leap Slam: 0.4s purple telegraph (unparryable), leaps toward player X (0.9s air) -> 48px AoE; punish 0.6s.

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
	stagger_threshold = 20
	super._ready()


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#545e6f") # Iron-stone knight armor
	_lantern = visual.get_node_or_null("GloamFlame") as Polygon2D
	if _lantern != null:
		_lantern.color = Color("#3e4657") # Dim/extinguished in Phase 1 (06 §5.1)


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
	_enter_idle(18)


func _speed_mult() -> float:
	return 1.15 if phase >= 2 else 1.0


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
			if current_attack == &"mace_slam" and _state_frames <= 6:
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
				_enter_idle(16)


func _enter_idle(frames: int) -> void:
	ai_state = State.IDLE
	_state_frames = frames


func _choose_next_attack(p: Player) -> void:
	if p != null:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 4.0:
			facing = 1 if dx > 0.0 else -1
	var dist: float = absf(p.global_position.x - global_position.x) if p != null else 100.0
	var weights: Dictionary = {
		&"mace_slam": 3.0 if dist < 96.0 else 1.5,
		&"shield_charge": 2.5 if dist >= 72.0 else 1.0,
		&"leap_slam": 2.0,
	}
	current_attack = pick_weighted_attack(weights)
	ai_state = State.TELEGRAPH
	match current_attack:
		&"mace_slam":
			_state_frames = _scaled_frames(0.6)
		&"shield_charge":
			_charges_left = 2 if phase >= 2 else 1
			_state_frames = _scaled_frames(0.5)
			show_telegraph(false, true, Vector2(facing * 14.0, 2.0))
		&"leap_slam":
			_state_frames = _scaled_frames(0.4)
			show_telegraph(false, true, Vector2(0.0, 12.0))


func _begin_active(p: Player) -> void:
	show_telegraph(true, false)
	ai_state = State.ACTIVE
	var ticks: int = Engine.physics_ticks_per_second
	match current_attack:
		&"mace_slam":
			_state_frames = roundi(0.16 * ticks)
			_activate_box(Vector2(64.0, 26.0), Vector2(facing * 36.0, 4.0), true)
			if phase >= 2:
				_spawn_shockwaves()
		&"shield_charge":
			_state_frames = roundi(1.4 * ticks)
			_activate_box(Vector2(30.0, 36.0), Vector2(facing * 6.0, 0.0), false)
		&"leap_slam":
			_leap_aoe_frames = 0
			var air_time: float = 0.9 / _speed_mult()
			_state_frames = maxi(roundi(air_time * ticks), 6)
			var target_x: float = p.global_position.x if p != null else global_position.x + facing * 96.0
			_leap_vx = clampf((target_x - global_position.x) / air_time, -260.0, 260.0)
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
				_enter_punish(0.8)
		&"shield_charge":
			apply_gravity(delta)
			velocity.x = facing * 300.0 * _speed_mult()
			move_and_slide()
			_state_frames -= 1
			if is_on_wall() or _state_frames <= 0:
				attack_hitbox.deactivate()
				_charges_left -= 1
				if _charges_left > 0:
					facing = -facing
					ai_state = State.TELEGRAPH
					_state_frames = _scaled_frames(0.5) # 06 §5.1: every charge telegraphs 0.5 s
					show_telegraph(false, true, Vector2(facing * 14.0, 2.0))
				else:
					_enter_punish(1.0)
		&"leap_slam":
			if _leap_aoe_frames > 0:
				apply_gravity(delta)
				velocity.x = 0.0
				move_and_slide()
				_leap_aoe_frames -= 1
				if _leap_aoe_frames == 0:
					attack_hitbox.deactivate()
					_enter_punish(0.6)
				return
			velocity.x = _leap_vx
			apply_gravity(delta)
			move_and_slide()
			_state_frames -= 1
			if is_on_floor() and velocity.y >= 0.0:
				_activate_box(Vector2(48.0, 24.0), Vector2(0.0, 8.0), false)
				CameraRig.shake_current(get_tree(), 3.0, 0.15)
				_leap_aoe_frames = 6


func _enter_punish(sec: float) -> void:
	ai_state = State.PUNISH
	_state_frames = _scaled_frames(sec)


func _activate_box(size: Vector2, offset: Vector2, parryable_flag: bool) -> void:
	var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	(ashape.shape as RectangleShape2D).size = size
	attack_hitbox.position = offset
	var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, parryable_flag)
	attack_hitbox.activate(info)


func _spawn_shockwaves() -> void:
	var container: Node = get_parent()
	if container == null:
		return
	for dir_x: float in [-1.0, 1.0]:
		var wave: Projectile = Projectile.new()
		container.add_child(wave)
		wave.launch(
			global_position + Vector2(dir_x * 18.0, 12.0),
			Vector2(dir_x * 200.0, 0.0),
			1,
			self,
			false,
			false, # shockwave is unparryable (06 §5.1)
			0,
			1.5,
			Vector2(14.0, 16.0)
		)
