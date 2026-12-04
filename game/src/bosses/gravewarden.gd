class_name Gravewarden
extends BossBase
## The Gravewarden — R1 Boss (06 §5.2):
## HP 140, Stagger every 35 dmg, Phases: P1 (100-60%), P2 (60-25%), P3 (< 25%).
## Attacks:
##  1. Shovel Sweep (P1+): 0.55s parryable warm telegraph -> 96x24px horizontal sweep; punish 0.7s.
##  2. Grave Toss (P1+): 0.5s telegraph -> arcing dirt clod (parryable deflect); P2: 2 clods + 1 unparryable tombstone.
##  3. Murder of Crows (P1+): 0.6s telegraph -> summons 3 crows (5 in P2+) spaced over 1.2s punish window; 1-hit (+Flame).
##  4. Dig Under (P2+): 0.7s underground mound under player -> unparryable upward 64px shovel erupt; punish 0.9s.
##  5. Open the Graves (P3 once): 1.0s ground slam -> 3 Gutterlings in waves + heavy rain (-4 Flame/s outdoors) + 2s Gloam puddles.
## All numbers live in boss_gravewarden.tres `ai`; keys grouped per move: sweep_*, toss_*/tomb_*/arc_*,
## crow*, dig_*, open_graves_*, heavy_rain_drain, puddle_*, gutterling_*, plus idle/weight/phase keys.
## Summoned crows use data/enemies/gloam_crow_summon.tres.

const CROW_SUMMON_DATA_PATH: String = "res://data/enemies/gloam_crow_summon.tres"
const GUTTERLING_DATA_PATH: String = "res://data/enemies/gutterling.tres"

enum State { IDLE, TELEGRAPH, ACTIVE, CHANNEL_CROWS, DIG_MOUND, OPEN_GRAVES, PUNISH }

var ai_state: State = State.IDLE
var current_attack: StringName = &""
var heavy_rain_active: bool = false

var _state_frames: int = 0
var _did_open_graves: bool = false
var _pending_open_graves: bool = false
var _lantern: Polygon2D = null
var _shovel: Polygon2D = null
var _crow_queue: int = 0
var _crow_timer_frames: int = 0
var _dig_target_pos: Vector2 = Vector2.ZERO
var _mound_visual: Node2D = null
var _rain_accum: float = 0.0
var _puddle_cooldown: float = 0.0 ## set when Open the Graves starts
var _wave_cooldown: float = 0.0
var _summons: Array[Node] = []
var _puddles: Array[Hitbox] = []
var _crow_data: EnemyData = null
var _gutterling_data: EnemyData = null


func _ready() -> void:
	boss_display_name = "BOSS_GRAVEWARDEN"
	super._ready()
	_init_minion_data()


func _exit_tree() -> void:
	_clear_summons()
	super._exit_tree()


func _init_minion_data() -> void:
	_crow_data = ResourceLoader.load(CROW_SUMMON_DATA_PATH) as EnemyData
	_gutterling_data = ResourceLoader.load(GUTTERLING_DATA_PATH) as EnemyData


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#444c44")
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	_shovel = Polygon2D.new()
	_shovel.name = "Shovel"
	_shovel.color = Color("#707a88")
	_shovel.polygon = PackedVector2Array([
		Vector2(hx - 2.0, -hy + 4.0),
		Vector2(hx + 6.0, -hy + 4.0),
		Vector2(hx + 8.0, hy - 2.0),
		Vector2(hx - 4.0, hy - 2.0),
	])
	visual.add_child(_shovel)
	_lantern = Polygon2D.new()
	_lantern.name = "StormLantern"
	_lantern.color = Color("#e28f3d")
	_lantern.polygon = PackedVector2Array([
		Vector2(-hx - 5.0, 2.0),
		Vector2(-hx + 1.0, 2.0),
		Vector2(-hx + 1.0, 12.0),
		Vector2(-hx - 5.0, 12.0),
	])
	visual.add_child(_lantern)
	# Painted body; the storm lantern flame stays a small phase-coloured polygon glued to anchor_flame.
	anim = EnemyAnim.attach(self, EnemyAnim.BOSS_DIR, "gravewarden", _lantern)
	if anim != null:
		_shovel.visible = false # the shovel is part of the painted sprite
		_lantern.polygon = PackedVector2Array([
			Vector2(0, -4), Vector2(2.5, 0), Vector2(0, 3), Vector2(-2.5, 0),
		])


func _desired_anim() -> StringName:
	match ai_state:
		State.TELEGRAPH:
			match current_attack:
				&"grave_toss":
					return &"toss"
				&"murder_of_crows":
					return &"crows"
			return &"sweep"
		State.ACTIVE:
			return &"emerge" if current_attack == &"dig_under" else &"sweep"
		State.CHANNEL_CROWS:
			return &"crows"
		State.DIG_MOUND:
			return &"dig"
		State.OPEN_GRAVES:
			return &"graves"
		State.PUNISH:
			match current_attack:
				&"grave_toss":
					return &"toss"
				&"shovel_sweep":
					return &"sweep"
				&"dig_under":
					return &"emerge"
	return &"idle"


func _anim_is_windup() -> bool:
	return ai_state == State.TELEGRAPH and current_attack != &"murder_of_crows"


func desired_phase_for_ratio(hp_ratio: float) -> int:
	if hp_ratio < data.ai_value(&"phase3_hp_ratio"):
		return 3
	if hp_ratio <= data.ai_value(&"phase2_hp_ratio"):
		return 2
	return 1


func on_phase_entered(new_phase: int) -> void:
	if new_phase >= 3:
		if _lantern != null:
			_lantern.color = Color("#9a84a0")
		if not _did_open_graves:
			_pending_open_graves = true
			_start_open_the_graves()


func on_staggered() -> void:
	_restore_from_underground()
	ai_state = State.IDLE
	current_attack = &""
	visual.scale = Vector2(float(facing), 0.85)
	_refresh_contact_hitbox()


func on_stagger_recovered() -> void:
	visual.scale = Vector2(float(facing), 1.0)
	if _pending_open_graves and not _did_open_graves:
		_start_open_the_graves()
		return
	_enter_idle(roundi(data.ai_value(&"idle_after_stagger_frames")))


func ai_step(delta: float) -> void:
	if heavy_rain_active:
		_step_p3_hazards(delta)
	if _pending_open_graves and not _did_open_graves and ai_state != State.OPEN_GRAVES:
		_start_open_the_graves()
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
			var parry_hint: bool = current_attack in [&"shovel_sweep", &"grave_toss"]
			if parry_hint and in_telegraph_flash(_state_frames):
				show_telegraph(true, true, Vector2(facing * 18.0, 0.0))
			if _state_frames <= 0:
				_begin_active(p)
		State.ACTIVE:
			_step_active(delta)
		State.CHANNEL_CROWS:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			_crow_timer_frames -= 1
			if _crow_queue > 0 and _crow_timer_frames <= 0:
				_spawn_single_crow(p)
				_crow_queue -= 1
				_crow_timer_frames = data.ai_frames(&"crow_interval") # 06 §5.2: one crow every 0.4 s
			if _state_frames <= 0:
				_enter_idle(roundi(data.ai_value(&"idle_after_attack_frames")))
		State.DIG_MOUND:
			velocity = Vector2.ZERO
			_state_frames -= 1
			if _state_frames <= 0:
				_emerge_from_dig()
		State.OPEN_GRAVES:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_execute_open_the_graves()
		State.PUNISH:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_enter_idle(roundi(data.ai_value(&"idle_after_attack_frames")))


func _enter_idle(frames: int) -> void:
	ai_state = State.IDLE
	_state_frames = frames


func _choose_next_attack(p: Player) -> void:
	if p != null:
		face_toward_x(p.global_position.x, data.ai_value(&"facing_deadzone"))
	var dist: float = absf(p.global_position.x - global_position.x) if p != null else data.ai_value(&"default_player_dist")
	var weights: Dictionary = {
		&"shovel_sweep": data.ai_value(&"sweep_weight_near") if dist < data.ai_value(&"sweep_near_range") else data.ai_value(&"sweep_weight_far"),
		&"grave_toss": _far_weight(dist, "toss"),
		&"murder_of_crows": data.ai_value(&"crows_weight"),
	}
	if phase >= 2:
		weights[&"dig_under"] = _far_weight(dist, "dig")
	current_attack = pick_weighted_attack(weights)
	start_attack(current_attack, p)


## `<move>_weight_far` when dist >= `<move>_far_range`, else `<move>_weight_near`.
func _far_weight(dist: float, move: String) -> float:
	var far: bool = dist >= data.ai_value(StringName(move + "_far_range"))
	return data.ai_value(StringName(move + ("_weight_far" if far else "_weight_near")))


## Public helper so both AI selection and deterministic tests can trigger any move.
func start_attack(attack_id: StringName, p: Player = null) -> void:
	current_attack = attack_id
	if p != null:
		face_toward_x(p.global_position.x, data.ai_value(&"facing_deadzone"))
	match attack_id:
		&"shovel_sweep":
			ai_state = State.TELEGRAPH
			_state_frames = data.ai_frames(&"sweep_telegraph")
		&"grave_toss":
			ai_state = State.TELEGRAPH
			_state_frames = data.ai_frames(&"toss_telegraph")
		&"murder_of_crows":
			ai_state = State.TELEGRAPH
			_state_frames = data.ai_frames(&"crows_telegraph")
			show_telegraph(false, true, Vector2(-facing * 12.0, 4.0))
		&"dig_under":
			_begin_dig_under(p)
		&"open_the_graves":
			_start_open_the_graves()


func _begin_active(p: Player) -> void:
	show_telegraph(true, false)
	match current_attack:
		&"shovel_sweep":
			Sfx.play_at(&"boss_slam", global_position)
			ai_state = State.ACTIVE
			contact_hitbox.deactivate()
			_state_frames = data.ai_frames(&"sweep_active_time")
			_activate_box(data.ai_vec(&"sweep_hitbox_size"), _facing_offset(&"sweep_hitbox_offset"), true)
			velocity.x = facing * data.ai_value(&"sweep_step_speed")
		&"grave_toss":
			_fire_grave_toss(p)
			ai_state = State.PUNISH
			_state_frames = data.ai_frames(&"toss_punish")
		&"murder_of_crows":
			Sfx.play_at(&"boss_roar", global_position)
			ai_state = State.CHANNEL_CROWS
			_crow_queue = roundi(data.ai_value(&"crows_count_p2") if phase >= 2 else data.ai_value(&"crows_count_p1"))
			_crow_timer_frames = 1 # first crow on the next frame
			_state_frames = data.ai_frames(&"crows_channel_time")


func _step_active(delta: float) -> void:
	apply_gravity(delta)
	if current_attack == &"shovel_sweep":
		move_and_slide()
	else:
		velocity.x = 0.0
		move_and_slide()
	_state_frames -= 1
	if _state_frames <= 0:
		attack_hitbox.deactivate()
		_refresh_contact_hitbox()
		velocity.x = 0.0
		ai_state = State.PUNISH
		_state_frames = data.ai_frames(&"dig_punish") if current_attack == &"dig_under" else data.ai_frames(&"sweep_punish")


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


func _fire_grave_toss(p: Player) -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var target_x: float = p.global_position.x if p != null else global_position.x + facing * data.ai_value(&"toss_default_target_x")
	var clod_size: Vector2 = data.ai_vec(&"toss_size")
	_spawn_arc_projectile(container, target_x, data.ai_value(&"toss_up_velocity"), true, clod_size)
	if phase >= 2:
		_spawn_arc_projectile(container, target_x + facing * data.ai_value(&"toss2_target_offset_x"), data.ai_value(&"toss2_up_velocity"), true, clod_size)
		_spawn_arc_projectile(container, target_x + facing * data.ai_value(&"tomb_target_offset_x"), data.ai_value(&"tomb_up_velocity"), false, data.ai_vec(&"tomb_size"))


func _spawn_arc_projectile(container: Node, target_x: float, up_vel: float, parryable_flag: bool, size: Vector2) -> void:
	var proj: Projectile = Projectile.new()
	container.add_child(proj)
	var grav: float = data.ai_value(&"arc_gravity")
	var max_vx: float = data.ai_value(&"arc_max_speed_x")
	var flight_t: float = maxf(2.0 * absf(up_vel) / grav, data.ai_value(&"arc_min_flight_time"))
	var vx: float = clampf((target_x - global_position.x) / flight_t, -max_vx, max_vx)
	if absf(vx) < data.ai_value(&"arc_min_speed_x"):
		vx = facing * data.ai_value(&"arc_fallback_speed_x")
	proj.arc_gravity = grav
	proj.launch(
		global_position + _facing_offset(&"arc_spawn_offset"),
		Vector2(vx, up_vel),
		data.attack_damage,
		self,
		false,
		parryable_flag,
		0,
		data.ai_value(&"arc_lifetime"),
		size
	)
	_summons.append(proj)


func _spawn_single_crow(p: Player) -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var crow: GloamCrow = GloamCrow.new()
	crow.data = _crow_data
	var spread: float = data.ai_value(&"crow_spawn_spread_x")
	var offset_x: float = randf_range(-spread, spread)
	var spawn_pos: Vector2 = global_position + Vector2(offset_x, data.ai_value(&"crow_spawn_offset_y"))
	var room: Room = container as Room
	if room != null:
		var margin: float = data.ai_value(&"arena_edge_margin")
		spawn_pos.x = clampf(spawn_pos.x, room.bounds.position.x + margin, room.bounds.end.x - margin)
		spawn_pos.y = maxf(spawn_pos.y, room.bounds.position.y + margin)
	crow.position = container.to_local(spawn_pos)
	container.add_child(crow)
	_summons.append(crow)
	if p != null:
		crow.facing = 1 if p.global_position.x > crow.global_position.x else -1


func _begin_dig_under(p: Player) -> void:
	ai_state = State.DIG_MOUND
	current_attack = &"dig_under"
	_state_frames = data.ai_frames(&"dig_time")
	contact_hitbox.deactivate()
	hurtbox.set_deferred(&"monitorable", false)
	visual.visible = false
	_dig_target_pos = global_position
	if p != null:
		var room: Room = get_parent() as Room
		var tx: float = p.global_position.x
		if room != null:
			var dig_margin: float = data.ai_value(&"dig_edge_margin")
			tx = clampf(tx, room.bounds.position.x + dig_margin, room.bounds.end.x - dig_margin)
		_dig_target_pos = Vector2(tx, global_position.y)
	_spawn_dig_mound(_dig_target_pos)


func _spawn_dig_mound(pos: Vector2) -> void:
	if _mound_visual != null and is_instance_valid(_mound_visual):
		_mound_visual.queue_free()
	var container: Node = get_parent()
	if container == null:
		return
	var hd: Node2D = PropArt.make_holder("mound") # HD earth-and-bone heap (D-092), bottom on the floor (+22)
	if hd != null:
		_mound_visual = hd
		hd.scale = Vector2(0.4, 0.4)
		container.add_child(hd)
		hd.global_position = pos + Vector2(0.0, 22.0)
		hd.create_tween().tween_property(hd, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	var poly: Polygon2D = Polygon2D.new()
	poly.color = Color("#9a84a0")
	poly.polygon = PackedVector2Array([
		Vector2(-18.0, 22.0), Vector2(-10.0, 4.0), Vector2(10.0, 4.0), Vector2(18.0, 22.0),
	])
	_mound_visual = poly
	poly.global_position = pos
	container.add_child(poly)


func _emerge_from_dig() -> void:
	global_position = _dig_target_pos
	_restore_from_underground()
	ai_state = State.ACTIVE
	_state_frames = data.ai_frames(&"dig_erupt_time")
	# Unparryable upward shovel burst, 4 tiles tall (64 px)
	_activate_box(data.ai_vec(&"dig_hitbox_size"), _facing_offset(&"dig_hitbox_offset"), false)
	CameraRig.shake_current(get_tree(), data.ai_value(&"dig_shake_intensity"), data.ai_value(&"dig_shake_duration"))


func _restore_from_underground() -> void:
	visual.visible = true
	hurtbox.set_deferred(&"monitorable", true)
	if _mound_visual != null and is_instance_valid(_mound_visual):
		_mound_visual.queue_free()
		_mound_visual = null


func _start_open_the_graves() -> void:
	if _did_open_graves:
		return
	_restore_from_underground()
	attack_hitbox.deactivate()
	_refresh_contact_hitbox()
	current_attack = &"open_the_graves"
	ai_state = State.OPEN_GRAVES
	_state_frames = data.ai_frames(&"open_graves_time")
	show_telegraph(false, true, Vector2(0.0, 8.0))


func _execute_open_the_graves() -> void:
	_did_open_graves = true
	_pending_open_graves = false
	show_telegraph(true, false)
	heavy_rain_active = true
	_rain_accum = 0.0
	_puddle_cooldown = data.ai_value(&"puddle_first_delay")
	_wave_cooldown = data.ai_value(&"gutterling_wave_interval")
	var rain_zone: RainZone = _find_rain_zone()
	if rain_zone != null:
		rain_zone.drain_rate = data.ai_value(&"heavy_rain_drain")
	_spawn_grave_gutterlings()
	CameraRig.shake_current(get_tree(), data.ai_value(&"open_graves_shake_intensity"), data.ai_value(&"open_graves_shake_duration"))
	_enter_idle(roundi(data.ai_value(&"idle_after_open_graves_frames")))


func _find_rain_zone() -> RainZone:
	var room: Room = get_parent() as Room
	if room == null:
		return null
	for child: Node in room.get_children():
		if child is RainZone:
			return child as RainZone
	return null


func _spawn_grave_gutterlings() -> void:
	var container: Node = get_parent()
	if container == null or _gutterling_data == null:
		return
	var room: Room = container as Room
	var wave_count: int = roundi(data.ai_value(&"gutterling_wave_count"))
	var spacing: float = data.ai_value(&"gutterling_wave_spacing")
	var max_alive: int = roundi(data.ai_value(&"gutterling_max_alive"))
	var margin: float = data.ai_value(&"arena_edge_margin")
	var alive: int = 0
	for s: Node in _summons:
		if is_instance_valid(s) and s is Gutterling:
			alive += 1
	for i: int in wave_count:
		if alive >= max_alive:
			break
		var off: float = (float(i) - float(wave_count - 1) * 0.5) * spacing # centred row
		var g: Gutterling = Gutterling.new()
		g.data = _gutterling_data
		var gx: float = global_position.x + off
		if room != null:
			gx = clampf(gx, room.bounds.position.x + margin, room.bounds.end.x - margin)
		g.position = container.to_local(Vector2(gx, global_position.y + data.ai_value(&"gutterling_spawn_offset_y")))
		container.add_child(g)
		_summons.append(g)
		alive += 1


func _step_p3_hazards(delta: float) -> void:
	for idx: int in range(_puddles.size() - 1, -1, -1):
		var pud: Hitbox = _puddles[idx]
		if not is_instance_valid(pud):
			_puddles.remove_at(idx)
			continue
		var ttl: float = float(pud.get_meta("ttl", 0.0)) - delta
		if ttl <= 0.0:
			_puddles.remove_at(idx)
			pud.queue_free()
		else:
			pud.set_meta("ttl", ttl)

	var p: Player = _find_player()
	var rain_zone: RainZone = _find_rain_zone()
	var heavy_drain: float = data.ai_value(&"heavy_rain_drain")
	if rain_zone != null:
		rain_zone.drain_rate = heavy_drain
	elif p != null and not _is_player_sheltered(p):
		_rain_accum += heavy_drain * delta # Fallback if tested without RainZone (06 §5.2)
		if _rain_accum >= 1.0:
			var whole: int = int(_rain_accum)
			_rain_accum -= float(whole)
			GameState.lose_flame(whole)
	else:
		_rain_accum = 0.0

	_puddle_cooldown -= delta
	if _puddle_cooldown <= 0.0:
		_puddle_cooldown = data.ai_value(&"puddle_interval")
		_spawn_gloam_puddle()

	_wave_cooldown -= delta
	if _wave_cooldown <= 0.0:
		_wave_cooldown = data.ai_value(&"gutterling_wave_interval")
		_spawn_grave_gutterlings()


func _is_player_sheltered(p: Player) -> bool:
	var room: Room = get_parent() as Room
	var top_y: float = room.to_global(room.bounds.position).y if room != null else p.global_position.y - data.ai_value(&"shelter_probe_height")
	return RainZone.is_point_sheltered(get_world_2d(), p.global_position, top_y)


func _spawn_gloam_puddle() -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var puddle: Hitbox = Hitbox.new()
	puddle.owner_entity = self
	puddle.collision_layer = CombatLayers.LAYER_ENEMY_HITBOX
	puddle.collision_mask = CombatLayers.LAYER_PLAYER_HURTBOX
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = data.ai_vec(&"puddle_size")
	shape_node.shape = rect
	puddle.add_child(shape_node)
	var poly: Polygon2D = Polygon2D.new()
	poly.color = Color("#9a84a0", 0.78)
	var h: Vector2 = rect.size * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y),
	])
	puddle.add_child(poly)
	puddle.position = container.to_local(global_position + Vector2(0.0, data.body_size.y * 0.5 + data.ai_value(&"puddle_offset_y")))
	puddle.set_meta("ttl", data.ai_value(&"puddle_lifetime"))
	container.add_child(puddle)
	puddle.activate(DamageInfo.create(roundi(data.ai_value(&"puddle_damage")), self, Vector2.UP, 0.0, DamageInfo.Kind.HAZARD, false))
	_puddles.append(puddle)


func _on_died() -> void:
	heavy_rain_active = false
	var rain_zone: RainZone = _find_rain_zone()
	if rain_zone != null:
		rain_zone.drain_rate = rain_zone.base_drain_rate # heavy rain ends with the boss
	_restore_from_underground()
	_clear_summons()
	super._on_died()


func _clear_summons() -> void:
	if _mound_visual != null and is_instance_valid(_mound_visual):
		_mound_visual.queue_free()
		_mound_visual = null
	for pud: Hitbox in _puddles:
		if is_instance_valid(pud):
			pud.queue_free()
	_puddles.clear()
	for s: Node in _summons:
		if is_instance_valid(s):
			s.queue_free()
	_summons.clear()
