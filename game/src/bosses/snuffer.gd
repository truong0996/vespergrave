class_name Snuffer
extends BossBase
## The Snuffer #1 / Kẻ Dập Lửa (`boss_snuffer_1`, 06 §6, 05 §5, 03 §3.2):
## Agile duelist with a long-handled candle-snuffer polearm.
## Moves:
##  - combo_3: 3 fast parryable slashes (duel-parry back and forth!)
##  - dash_lunge: quick repositioning dash + parryable lunge
##  - snuff_grab: unparryable purple-smoke grab; hitting Taper drains ALL Flame to 0!
##  - parry_stance: 0.4s guard; if Taper slashes during guard, Taper is parried/pushed back & Snuffer ripostes!
## Encounter #1 retreats at <= 50% HP (or if Taper falls, leaves Flicker behind per 05 §5).

signal retreated

enum State { IDLE, TELEGRAPH, ACTIVE, PARRY_STANCE, PUNISH }

@export var encounter_number: int = 1

var ai_state: State = State.IDLE
var current_attack: StringName = &""
var _state_frames: int = 0
var _combo_hits_left: int = 0
var _did_counter: bool = false
var _retreated: bool = false
var _staff_poly: Polygon2D


func _ready() -> void:
	boss_display_name = "BOSS_SNUFFER"
	stagger_threshold = 20
	super._ready()
	attack_hitbox.hit_delivered.connect(_on_grab_hit)
	EventBus.player_died.connect(_on_player_died)


func _exit_tree() -> void:
	if EventBus.player_died.is_connected(_on_player_died):
		EventBus.player_died.disconnect(_on_player_died)
	super._exit_tree()


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#27243a") # Dark duelist coat
	_staff_poly = Polygon2D.new()
	_staff_poly.color = Color("#a8844a")
	_staff_poly.polygon = PackedVector2Array([
		Vector2(4, -2), Vector2(22, -2), Vector2(24, -5), Vector2(24, 1), Vector2(4, 1),
	])
	visual.add_child(_staff_poly)


## During `parry_stance`, horizontal melee attacks from Taper are parried by Snuffer (03 §3.2, 06 §6)!
func is_attack_shielded(attack_dir: Vector2, _attacker_pos: Vector2) -> bool:
	if ai_state != State.PARRY_STANCE:
		return false
	if attack_dir.y > 0.5: # downward pogo can still bounce without locking, or triggers counter too
		return false
	_trigger_snuffer_counter()
	return true


func _trigger_snuffer_counter() -> void:
	if _did_counter:
		return
	_did_counter = true
	var p: Player = _find_player()
	if p != null and p.combat != null:
		var push_dir: float = signf(p.global_position.x - global_position.x)
		if push_dir == 0.0:
			push_dir = float(facing)
		p.combat.apply_recoil(push_dir, combat_tuning.clash_knockback_speed * 1.4, 0.14)
	EventBus.parry_triggered.emit(false, global_position + Vector2(facing * 10.0, 0.0))
	# Immediate parryable riposte slash!
	current_attack = &"riposte"
	ai_state = State.TELEGRAPH
	_state_frames = roundi(0.18 * Engine.physics_ticks_per_second)
	_staff_poly.color = Color("#ffc857")


func on_staggered() -> void:
	ai_state = State.IDLE
	current_attack = &""
	_staff_poly.color = Color("#a8844a")
	_refresh_contact_hitbox()


func _on_hurtbox_hit(info: DamageInfo, hitbox: Hitbox) -> void:
	super._on_hurtbox_hit(info, hitbox)
	if not _retreated and encounter_number == 1 and health.current_hp <= health.max_hp / 2:
		_trigger_retreat()


func _on_player_died() -> void:
	# 05 §5: win or lose in encounter #1, Snuffer retreats and drops Flicker.
	if encounter_number == 1 and not _retreated and persist_id != "":
		GameState.set_flag(persist_id, true)


func _trigger_retreat() -> void:
	if _retreated:
		return
	_retreated = true
	attack_hitbox.deactivate()
	contact_hitbox.deactivate()
	show_telegraph(true, false)
	if persist_id != "":
		GameState.set_flag(persist_id, true)
	_spawn_obols()
	retreated.emit()
	boss_defeated.emit(data.enemy_id)
	queue_free()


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
		State.PARRY_STANCE:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_staff_poly.color = Color("#a8844a")
				ai_state = State.IDLE
				_state_frames = 10
		State.TELEGRAPH:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			var parryable_move: bool = current_attack in [&"combo_3", &"dash_lunge", &"riposte"]
			if parryable_move and _state_frames <= 6:
				show_telegraph(true, true, Vector2(facing * 18.0, -2.0))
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
				ai_state = State.IDLE
				_state_frames = 12


func _choose_next_attack(p: Player) -> void:
	if p != null:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 4.0:
			facing = 1 if dx > 0.0 else -1
	var dist: float = absf(p.global_position.x - global_position.x) if p != null else 80.0
	var weights: Dictionary = {
		&"combo_3": 3.0 if dist < 90.0 else 1.5,
		&"dash_lunge": 2.5 if dist >= 70.0 else 1.2,
		&"snuff_grab": 1.8 if dist < 110.0 else 1.0,
		&"parry_stance": 1.6 if dist < 80.0 else 0.5,
	}
	current_attack = pick_weighted_attack(weights)
	var ticks: int = Engine.physics_ticks_per_second
	if current_attack == &"parry_stance":
		ai_state = State.PARRY_STANCE
		_did_counter = false
		_state_frames = roundi(0.4 * ticks)
		_staff_poly.color = Color("#ffc857")
		return
	ai_state = State.TELEGRAPH
	match current_attack:
		&"combo_3":
			_combo_hits_left = 3
			_state_frames = roundi(0.35 * ticks)
		&"dash_lunge":
			_state_frames = roundi(0.30 * ticks)
		&"snuff_grab":
			_state_frames = roundi(0.45 * ticks)
			show_telegraph(false, true, Vector2(facing * 14.0, -2.0))


func _begin_active(p: Player) -> void:
	show_telegraph(true, false)
	_staff_poly.color = Color("#a8844a")
	ai_state = State.ACTIVE
	contact_hitbox.deactivate()
	var ticks: int = Engine.physics_ticks_per_second
	if p != null:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 4.0:
			facing = 1 if dx > 0.0 else -1
	match current_attack:
		&"combo_3", &"riposte":
			_state_frames = roundi(0.12 * ticks)
			_activate_box(Vector2(34.0, 20.0), Vector2(facing * 20.0, 0.0), true)
			velocity.x = facing * 90.0
		&"dash_lunge":
			_state_frames = roundi(0.20 * ticks)
			_activate_box(Vector2(36.0, 22.0), Vector2(facing * 18.0, 0.0), true)
			velocity.x = facing * data.swoop_speed
		&"snuff_grab":
			_state_frames = roundi(0.22 * ticks)
			_activate_box(Vector2(24.0, 24.0), Vector2(facing * 14.0, 0.0), false)
			velocity.x = facing * 220.0


func _step_active(delta: float) -> void:
	apply_gravity(delta)
	move_and_slide()
	_state_frames -= 1
	if _state_frames <= 0 or is_on_wall():
		attack_hitbox.deactivate()
		_refresh_contact_hitbox()
		velocity.x = 0.0
		if current_attack == &"combo_3":
			_combo_hits_left -= 1
			if _combo_hits_left > 0:
				ai_state = State.TELEGRAPH
				_state_frames = roundi(0.18 * Engine.physics_ticks_per_second)
				return
		ai_state = State.PUNISH
		_state_frames = roundi(0.5 * Engine.physics_ticks_per_second)


func _on_grab_hit(hurtbox_hit: Hurtbox, _info: DamageInfo) -> void:
	if current_attack == &"snuff_grab" and hurtbox_hit.owner_entity is Player:
		# Grab snuffs Taper's entire Flame (06 §6)!
		GameState.set_flame(0)


func _activate_box(size: Vector2, offset: Vector2, parryable_flag: bool) -> void:
	var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	(ashape.shape as RectangleShape2D).size = size
	attack_hitbox.position = offset
	var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, parryable_flag)
	attack_hitbox.activate(info)
