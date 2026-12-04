class_name BossBase
extends EnemyBase
## Boss framework (06 §4, 09 M4):
## - Arena lock (camera bounds + temporary door seals while active)
## - Intro sequence (<= 3s; skippable with attack/jump only after the first encounter)
## - Phases by HP% + weighted attack selection (never repeats > 2x)
## - Stagger accumulation (+damage, +25 on Perfect Parry) -> 1.5s vulnerable kneel
## - Bottom-center BossHpBar
## Shared ai keys every boss .tres must define: stagger_threshold, stagger_duration, intro_duration,
## intro_repeat_duration, phase2_hp_ratio (bosses with more phases add their own thresholds).

signal phase_changed(new_phase: int)
signal staggered
signal boss_defeated(boss_id: String)

## strings.csv key (BOSS_*), shown on the HP bar.
@export var boss_display_name: String = "BOSS_UNKNOWN"

## Loaded from `data.ai` in _ready() (stagger_threshold / stagger_duration / intro_*).
var stagger_threshold: int = 0
var stagger_duration: float = 0.0
var intro_duration: float = 0.0
var intro_repeat_duration: float = 0.0

var phase: int = 1
var stagger_damage: int = 0
var boss_stagger_frames: int = 0
var intro_frames: int = 0
var arena_locked: bool = false
var intro_skippable: bool = false ## Only after the first encounter (06 §4.8)

var _hp_bar: BossHpBar = null
var _lock_walls: Array[StaticBody2D] = []
var _last_attacks: Array[StringName] = []


func _ready() -> void:
	is_unique = true
	if persist_id != "" and GameState.has_flag(persist_id):
		queue_free()
		return
	super._ready()
	phase_changed.connect(func(_phase: int) -> void: Sfx.play_at(&"boss_roar", global_position))
	staggered.connect(func() -> void: Sfx.play_at(&"clash", global_position))
	boss_defeated.connect(func(_id: String) -> void: Sfx.play(&"boss_roar", 0.0, 0.7))
	stagger_threshold = roundi(data.ai_value(&"stagger_threshold"))
	stagger_duration = data.ai_value(&"stagger_duration")
	intro_duration = data.ai_value(&"intro_duration")
	intro_repeat_duration = data.ai_value(&"intro_repeat_duration")
	add_to_group(&"bosses")
	_start_intro()
	_lock_arena()
	_setup_hp_bar()


func _exit_tree() -> void:
	_unlock_arena()
	if _hp_bar != null and is_instance_valid(_hp_bar):
		_hp_bar.queue_free()
		_hp_bar = null


func _start_intro() -> void:
	var seen_key: String = "%s_intro_seen" % persist_id
	intro_skippable = persist_id != "" and GameState.has_flag(seen_key)
	var dur: float = intro_repeat_duration if intro_skippable else intro_duration
	if persist_id != "":
		GameState.set_flag(seen_key, true)
	intro_frames = maxi(roundi(dur * Engine.physics_ticks_per_second), 1)


func _setup_hp_bar() -> void:
	_hp_bar = BossHpBar.new()
	add_child(_hp_bar)
	_hp_bar.setup(boss_display_name, health.max_hp, stagger_threshold)


func _lock_arena() -> void:
	var room: Room = get_parent() as Room
	if room == null:
		return
	arena_locked = true
	var cam: CameraRig = get_tree().get_first_node_in_group(&"camera_rig") as CameraRig
	if cam != null:
		cam.set_bounds(Rect2(room.to_global(room.bounds.position), room.bounds.size))
	for door: Door in room.get_doors():
		var wall: StaticBody2D = StaticBody2D.new()
		wall.collision_layer = CombatLayers.LAYER_WORLD
		wall.collision_mask = 0
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		var dshape: RectangleShape2D = (door.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = dshape.size
		shape_node.shape = rect
		wall.position = door.position
		wall.add_child(shape_node)
		var bar: ColorRect = ColorRect.new()
		bar.position = -rect.size * 0.5
		bar.size = rect.size
		bar.color = Color("#6e5578", 0.75)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wall.add_child(bar)
		room.call_deferred(&"add_child", wall)
		_lock_walls.append(wall)


func _unlock_arena() -> void:
	arena_locked = false
	for wall: StaticBody2D in _lock_walls:
		if is_instance_valid(wall):
			wall.queue_free()
	_lock_walls.clear()


func _physics_process(delta: float) -> void:
	_update_flash()
	_update_anim()
	if intro_frames > 0:
		intro_frames -= 1
		if intro_skippable and (InputManager.snapshot.attack_pressed or InputManager.snapshot.jump_pressed):
			intro_frames = 0
		if data.has_gravity:
			apply_gravity(delta)
		velocity.x = 0.0
		move_and_slide()
		return
	if boss_stagger_frames > 0:
		boss_stagger_frames -= 1
		velocity.x = 0.0
		if data.has_gravity:
			apply_gravity(delta)
		move_and_slide()
		if boss_stagger_frames == 0:
			on_stagger_recovered()
		return
	ai_step(delta)
	_sync_visual_facing()


## Stagger kneel and intro override the attack strips (`stagger` / `idle`).
func _update_anim() -> void:
	if anim == null:
		return
	if boss_stagger_frames > 0 and anim.has_anim(&"stagger"):
		anim.play(&"stagger")
	elif intro_frames > 0 and anim.has_anim(&"idle"):
		anim.play(&"idle")
	else:
		super._update_anim()


func _on_hurtbox_hit(info: DamageInfo, hitbox: Hitbox) -> void:
	super._on_hurtbox_hit(info, hitbox)
	if health.is_dead():
		return
	_check_phase_transition()
	if boss_stagger_frames == 0:
		_add_stagger(info.amount)
	if _hp_bar != null:
		_hp_bar.update_values(health.current_hp, stagger_damage)


func on_parried(_duration_sec: float, _slash_dir: Vector2) -> void:
	attack_hitbox.deactivate()
	show_telegraph(true, false)
	_add_stagger(combat_tuning.parry_boss_stagger)
	if _hp_bar != null:
		_hp_bar.update_values(health.current_hp, stagger_damage)
	on_attack_interrupted()


func _add_stagger(amount: int) -> void:
	if stagger_threshold <= 0:
		return
	stagger_damage += amount
	if stagger_damage >= stagger_threshold:
		stagger_damage = 0
		attack_hitbox.deactivate()
		show_telegraph(true, false)
		boss_stagger_frames = maxi(roundi(stagger_duration * Engine.physics_ticks_per_second), 1)
		staggered.emit()
		on_staggered()


func _check_phase_transition() -> void:
	var ratio: float = float(health.current_hp) / float(maxi(health.max_hp, 1))
	var next_phase: int = desired_phase_for_ratio(ratio)
	if next_phase > phase:
		phase = next_phase
		phase_changed.emit(phase)
		on_phase_entered(phase)


## Override in subclasses for 2/3-phase thresholds.
func desired_phase_for_ratio(hp_ratio: float) -> int:
	return 2 if hp_ratio <= data.ai_value(&"phase2_hp_ratio") else 1


func on_phase_entered(_new_phase: int) -> void:
	pass


func on_staggered() -> void:
	pass


func on_stagger_recovered() -> void:
	pass


## Weighted attack choice that never repeats the same attack more than twice consecutively (06 §4).
func pick_weighted_attack(weights: Dictionary) -> StringName:
	var blocked: StringName = &""
	if _last_attacks.size() >= 2 and _last_attacks[-1] == _last_attacks[-2]:
		blocked = _last_attacks[-1]
	var candidates: Array[StringName] = []
	var total: float = 0.0
	for k: Variant in weights.keys():
		var id: StringName = k as StringName
		if id == blocked:
			continue
		var w: float = float(weights[k])
		if w > 0.0:
			candidates.append(id)
			total += w
	if candidates.is_empty():
		for k: Variant in weights.keys():
			candidates.append(k as StringName)
			total += float(weights[k])
	var roll: float = randf() * total
	var chosen: StringName = candidates[0]
	for id: StringName in candidates:
		roll -= float(weights[id])
		if roll <= 0.0:
			chosen = id
			break
	_last_attacks.append(chosen)
	if _last_attacks.size() > 4:
		_last_attacks.remove_at(0)
	return chosen


func _on_died() -> void:
	_unlock_arena()
	if _hp_bar != null and is_instance_valid(_hp_bar):
		_hp_bar.queue_free()
		_hp_bar = null
	boss_defeated.emit(data.enemy_id)
	super._on_died()
