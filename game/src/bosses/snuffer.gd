class_name Snuffer
extends BossBase
## The Snuffer #1 / Kẻ Dập Lửa (`boss_snuffer_1`, 06 §6, 05 §5, 03 §3.2):
## Agile duelist with a long-handled candle-snuffer polearm.
## Moves:
##  - combo_3: 3 fast parryable slashes (duel-parry back and forth!)
##  - dash_lunge: quick repositioning dash + parryable lunge
##  - snuff_grab: unparryable purple-smoke grab; hitting Taper drains ALL Flame to 0!
##  - parry_stance: 0.4s guard; if Taper slashes during guard, Taper is parried/pushed back & Snuffer ripostes!
## Encounter #1 retreats at <= ai.retreat_hp_ratio HP (or if Taper falls, leaves Flicker behind per 05 §5).
## All numbers live in boss_snuffer_1.tres `ai` (lunge speed = swoop_speed); keys grouped per move:
## combo_*/slash_*, lunge_*, grab_*, stance_*/parry_stance_*, counter_*/riposte_*, plus idle/weights.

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
	anim = EnemyAnim.attach(self, EnemyAnim.BOSS_DIR, "snuffer")
	if anim != null:
		_staff_poly.visible = false # the cone-on-a-pole is part of the painted sprite


func _desired_anim() -> StringName:
	match ai_state:
		State.PARRY_STANCE:
			return &"parry_stance"
		State.TELEGRAPH, State.ACTIVE:
			match current_attack:
				&"dash_lunge":
					return &"dash"
				&"snuff_grab":
					return &"grab"
				&"combo_3":
					return &"swing_a" if _combo_hits_left % 2 == 1 else &"swing_b"
			return &"swing_a"
	return &"idle"


func _anim_is_windup() -> bool:
	return ai_state == State.TELEGRAPH


## Warm staff = "Snuffer is about to parry, don't swing" (06 §6). With the painted sprite the tell is a warm tint.
func _set_stance_tell(active: bool) -> void:
	if anim != null:
		anim.sprite.self_modulate = Color("#ffc857") if active else Color.WHITE
	else:
		_staff_poly.color = Color("#ffc857") if active else Color("#a8844a")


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
		p.combat.apply_recoil(push_dir, combat_tuning.clash_knockback_speed * data.ai_value(&"counter_recoil_mult"), data.ai_value(&"counter_recoil_time"))
	EventBus.parry_triggered.emit(false, global_position + Vector2(facing * 10.0, 0.0))
	# Immediate parryable riposte slash!
	current_attack = &"riposte"
	ai_state = State.TELEGRAPH
	_state_frames = data.ai_frames(&"riposte_telegraph")
	_set_stance_tell(true)


func on_staggered() -> void:
	ai_state = State.IDLE
	current_attack = &""
	_set_stance_tell(false)
	_refresh_contact_hitbox()


func _on_hurtbox_hit(info: DamageInfo, hitbox: Hitbox) -> void:
	super._on_hurtbox_hit(info, hitbox)
	if not _retreated and encounter_number == 1 and float(health.current_hp) <= float(health.max_hp) * data.ai_value(&"retreat_hp_ratio"):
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
				_set_stance_tell(false)
				ai_state = State.IDLE
				_state_frames = roundi(data.ai_value(&"parry_stance_idle_frames"))
		State.TELEGRAPH:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			var parryable_move: bool = current_attack in [&"combo_3", &"dash_lunge", &"riposte"]
			if parryable_move and in_telegraph_flash(_state_frames):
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
				_state_frames = roundi(data.ai_value(&"idle_after_punish_frames"))


func _choose_next_attack(p: Player) -> void:
	if p != null:
		face_toward_x(p.global_position.x, data.ai_value(&"facing_deadzone"))
	var dist: float = absf(p.global_position.x - global_position.x) if p != null else data.ai_value(&"default_player_dist")
	var weights: Dictionary = {
		&"combo_3": _near_weight(dist, "combo"),
		&"dash_lunge": data.ai_value(&"lunge_weight_far") if dist >= data.ai_value(&"lunge_far_range") else data.ai_value(&"lunge_weight_near"),
		&"snuff_grab": _near_weight(dist, "grab"),
		&"parry_stance": _near_weight(dist, "stance"),
	}
	current_attack = pick_weighted_attack(weights)
	if current_attack == &"parry_stance":
		ai_state = State.PARRY_STANCE
		_did_counter = false
		_state_frames = data.ai_frames(&"parry_stance_time")
		_set_stance_tell(true)
		return
	ai_state = State.TELEGRAPH
	match current_attack:
		&"combo_3":
			_combo_hits_left = roundi(data.ai_value(&"combo_hits"))
			_state_frames = data.ai_frames(&"combo_telegraph")
		&"dash_lunge":
			_state_frames = data.ai_frames(&"lunge_telegraph")
		&"snuff_grab":
			_state_frames = data.ai_frames(&"grab_telegraph")
			show_telegraph(false, true, Vector2(facing * 14.0, -2.0))


## `<move>_weight_near` when dist < `<move>_near_range`, else `<move>_weight_far`.
func _near_weight(dist: float, move: String) -> float:
	var near: bool = dist < data.ai_value(StringName(move + "_near_range"))
	return data.ai_value(StringName(move + ("_weight_near" if near else "_weight_far")))


## ai Vector2 offset `<key>_x/_y` with x mirrored by facing.
func _facing_offset(key: StringName) -> Vector2:
	var off: Vector2 = data.ai_vec(key)
	return Vector2(facing * off.x, off.y)


func _begin_active(p: Player) -> void:
	show_telegraph(true, false)
	_set_stance_tell(false)
	ai_state = State.ACTIVE
	contact_hitbox.deactivate()
	if p != null:
		face_toward_x(p.global_position.x, data.ai_value(&"facing_deadzone"))
	match current_attack:
		&"combo_3", &"riposte":
			Sfx.play_at(&"slash_b", global_position)
			_state_frames = data.ai_frames(&"slash_active_time")
			_activate_box(data.ai_vec(&"slash_hitbox_size"), _facing_offset(&"slash_hitbox_offset"), true)
			velocity.x = facing * data.ai_value(&"slash_step_speed")
		&"dash_lunge":
			Sfx.play_at(&"dash", global_position)
			_state_frames = data.ai_frames(&"lunge_active_time")
			_activate_box(data.ai_vec(&"lunge_hitbox_size"), _facing_offset(&"lunge_hitbox_offset"), true)
			velocity.x = facing * data.swoop_speed
		&"snuff_grab":
			_state_frames = data.ai_frames(&"grab_active_time")
			_activate_box(data.ai_vec(&"grab_hitbox_size"), _facing_offset(&"grab_hitbox_offset"), false)
			velocity.x = facing * data.ai_value(&"grab_speed")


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
				_state_frames = data.ai_frames(&"combo_next_telegraph")
				return
		ai_state = State.PUNISH
		_state_frames = data.ai_frames(&"punish_time")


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
