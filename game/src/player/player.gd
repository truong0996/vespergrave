class_name Player
extends CharacterBody2D
## Player body + locomotion FSM (08 §3.2). States live in src/player/states/ (one file each).
## All numbers come from `tuning` (data/tuning/player_tuning.tres); input comes only from InputManager.snapshot.
## The node origin is the centre of the collision box.

signal state_changed(previous: StringName, current: StringName)
signal death_sequence_finished

const TUNING_PATH: String = PlayerTuning.PATH
const COMBAT_TUNING_PATH: String = CombatTuning.PATH
## A state may hand over to another within the same physics frame (so input is never delayed);
## this guards against ping-pong bugs.
const MAX_TRANSITIONS_PER_FRAME: int = 4
## Taper strip frames are 32x32, drawn with the soles on the collision box bottom.
const SPRITE_OFFSET: Vector2 = Vector2(0.0, -3.0)
## Body bottom in Visual space (collision 12x26 centred): HD frames put their foot pixel here.
const FOOT_Y: float = 13.0
## Parry burst centre inside `taper_parry_flash` frames (pixels, top-left origin).
const PARRY_FLASH_CENTER: Vector2i = Vector2i(25, 19)

## What the next `jump` state entry should do (set by the state that requests it, reset by Jump.enter).
enum JumpKind { GROUND, AIR, WALL }

@export var tuning: PlayerTuning
@export var combat_tuning: CombatTuning

## +1 = facing right, -1 = facing left.
var facing: int = 1
var state_name: StringName = &""
var coyote_frames_left: int = 0
var jump_buffer_frames_left: int = 0
var jump_kind: JumpKind = JumpKind.GROUND
## Kind of the latest jump, captured before Jump.enter resets `jump_kind` (animation picks wall/double).
var last_jump_kind: JumpKind = JumpKind.GROUND
## Side of the wall we cling to / jump away from: +1 = wall on the right, -1 = on the left.
var wall_side: int = 0
## While > 0 horizontal input is ignored (wall jump lock).
var input_lock_frames: int = 0
var dash_cooldown_frames: int = 0
## One Flicker and one double jump per airborne period; refilled on the floor (dash also on a wall).
var air_dash_used: bool = false
var air_jump_used: bool = false
var hurt_knockback_dir: float = -1.0
var last_death_was_hazard: bool = false
var last_death_pos: Vector2 = Vector2.ZERO
var drop_through_frame: int = -1
var combat: PlayerCombat = null
var animator: TaperAnimator = null

var _states: Dictionary[StringName, PlayerState] = {}
var _state: PlayerState = null
var _taper_sprite: Sprite2D = null
var _flame_sprite: Sprite2D = null
## HD wick flame (D-071) replacing the pixel flame sprite when the HD strips are loaded.
var _hd_flame: FxCandleFlame = null
## Physics ticks spent off the floor since the last landing (landing dust scales with it).
var air_frames: int = 0
## Airtime of the flight that just ended (set when the floor is touched, consumed by the landing effect).
var landed_air_frames: int = 0
var _parry_flash: Sprite2D = null
var _parry_flash_tex: Texture2D = null
var _parry_flash_ticks: int = 0
var _flame_tick: int = 0


func _ready() -> void:
	# Taper resolves slash/parry before room entities step, so a swing that meets an enemy attack
	# in the same frame parries it instead of the enemy hitbox landing first (03 §3.2).
	process_physics_priority = -10
	if tuning == null:
		tuning = load(TUNING_PATH) as PlayerTuning
	if combat_tuning == null:
		combat_tuning = load(COMBAT_TUNING_PATH) as CombatTuning
	_apply_body_size()
	add_to_group(&"player")
	combat = PlayerCombat.new(self, combat_tuning)
	Sfx.attach_player(self)
	_setup_visuals()
	_states = {
		&"idle": PlayerStateIdle.new(self),
		&"run": PlayerStateRun.new(self),
		&"jump": PlayerStateJump.new(self),
		&"fall": PlayerStateFall.new(self),
		&"flicker": PlayerStateFlicker.new(self),
		&"wall_slide": PlayerStateWallSlide.new(self),
		&"glide": PlayerStateGlide.new(self),
		&"remelt": PlayerStateRemelt.new(self),
		&"hurt": PlayerStateHurt.new(self),
		&"dead": PlayerStateDead.new(self),
	}
	_enter_state(&"fall")


func _physics_process(delta: float) -> void:
	_update_timers()
	if combat != null:
		combat.step()
	if Hitstop.is_frozen():
		return
	for _i: int in MAX_TRANSITIONS_PER_FRAME:
		var next: StringName = _state.physics_update(delta)
		if Hitstop.is_frozen():
			return
		if next == &"":
			_update_visual()
			return
		_enter_state(next)
	push_warning("Player: too many state transitions in one frame (now %s)" % state_name)
	_update_visual()


func input() -> InputSnapshot:
	return InputManager.snapshot


func jump_buffered() -> bool:
	return jump_buffer_frames_left > 0


func coyote_available() -> bool:
	return coyote_frames_left > 0


func has_ability(id: String) -> bool:
	return GameState.has_ability(id)


## Flicker (dash) may start: ability owned, button pressed, cooldown over, and an air charge left when airborne.
func wants_dash() -> bool:
	if not input().dash_pressed or not has_ability(Ability.DASH) or dash_cooldown_frames > 0:
		return false
	return is_on_floor() or not air_dash_used


## Double jump may start on a fresh jump press in the air (coyote jumps are normal jumps, handled first).
func wants_air_jump() -> bool:
	return input().jump_pressed and has_ability(Ability.DOUBLE_JUMP) and not air_jump_used and not is_on_floor()


func wants_glide() -> bool:
	return input().jump_pressed and has_ability(Ability.GLIDE) and not is_on_floor()


## Hot Wax: falling, touching a wall (not standing on the floor) and holding the stick towards it.
func wall_slide_ready() -> bool:
	if not has_ability(Ability.WALL_CLING) or is_on_floor() or not is_on_wall() or velocity.y < 0.0:
		return false
	var toward: float = -get_wall_normal().x
	return toward != 0.0 and signf(input().move_x) == signf(toward)


## Called by the Jump state or drop-through when a jump starts: the buffered press and coyote window are spent.
func consume_jump() -> void:
	jump_buffer_frames_left = 0
	coyote_frames_left = 0


## Pressing Down + Jump while standing on a one-way platform drops Taper through it.
func try_drop_through() -> bool:
	if not is_on_floor() or input().move_y < 0.5 or not jump_buffered():
		return false
	if not _is_standing_on_one_way_only():
		return false
	consume_jump()
	drop_through_frame = Engine.get_physics_frames()
	position.y += 2.0
	velocity.y = maxf(velocity.y, 60.0)
	return true


func _is_standing_on_one_way_only() -> bool:
	var saw_one_way: bool = false
	for i: int in get_slide_collision_count():
		var col: KinematicCollision2D = get_slide_collision(i)
		if col.get_normal().y > -0.7:
			continue
		var collider: Object = col.get_collider()
		if collider is TileMapLayer:
			var tilemap: TileMapLayer = collider as TileMapLayer
			var probe: Vector2 = tilemap.to_local(col.get_position() + Vector2(0.0, 2.0))
			var cell: Vector2i = tilemap.local_to_map(probe)
			var td: TileData = tilemap.get_cell_tile_data(cell)
			if td == null or td.get_collision_polygons_count(0) == 0 or not td.is_collision_polygon_one_way(0, 0):
				return false
			saw_one_way = true
		else:
			return false
	return saw_one_way


## Gravity for the current vertical velocity: rising uses gravity_up, otherwise gravity_fall;
## near the apex (|vy| < threshold) it is reduced for a short "hang".
func gravity_for(vy: float) -> float:
	var g: float = tuning.gravity_up() if vy < 0.0 else tuning.gravity_fall()
	if absf(vy) < tuning.apex_hang_threshold:
		g *= tuning.apex_hang_gravity_multiplier
	return g


## Horizontal acceleration towards the input direction (or friction when there is none).
func move_horizontal(delta: float, on_ground: bool, max_speed: float = -1.0) -> void:
	if input_lock_frames > 0 or (combat != null and combat.recoil_frames > 0):
		return # wall jump or slash recoil: preserve kick-off velocity
	var move_x: float = input().move_x
	var speed: float = tuning.run_speed if max_speed < 0.0 else max_speed
	var accel: float = tuning.ground_accel if on_ground else tuning.air_accel
	var decel: float = tuning.ground_decel if on_ground else tuning.air_decel
	var rate: float = accel
	if move_x == 0.0:
		rate = decel
	elif velocity.x != 0.0 and signf(velocity.x) != signf(move_x):
		rate = decel # turning around brakes first
	velocity.x = move_toward(velocity.x, move_x * speed, rate * delta)
	if move_x != 0.0 and (combat == null or not combat.is_slashing()):
		facing = 1 if move_x > 0.0 else -1


## Applies gravity and moves the body. Uses trapezoidal integration (average of start/end vy)
## so jump height matches the analytic h = v^2 / (2g) instead of drifting ~3 px low per jump.
func integrate(delta: float) -> void:
	var old_vy: float = velocity.y
	var new_vy: float = minf(old_vy + gravity_for(old_vy) * delta, tuning.max_fall_speed)
	velocity.y = (old_vy + new_vy) * 0.5
	move_and_slide()
	if not is_on_floor() and not is_on_ceiling():
		velocity.y = new_vy


## Moves the player instantly (room entry, respawn). `keep_velocity` = true keeps velocity and state (door
## transition, 03 §9); false stops all motion and restarts the FSM in `fall` with fresh timers and air charges.
## `face` = +1/-1 sets the facing, 0 leaves it.
func teleport(to: Vector2, keep_velocity: bool, face: int = 0) -> void:
	global_position = to
	if face != 0:
		facing = face
	if keep_velocity:
		return
	velocity = Vector2.ZERO
	coyote_frames_left = 0
	jump_buffer_frames_left = 0
	input_lock_frames = 0
	dash_cooldown_frames = 0
	air_dash_used = false
	air_jump_used = false
	wall_side = 0
	if combat != null:
		combat.reset_action_state()
	_enter_state(&"fall")


func request_state(next: StringName) -> void:
	if _states.has(next):
		_enter_state(next)


## Applies non-hazard or hazard damage to Taper (03 §3.4, §5). Returns true when damage was taken.
func take_damage(info: DamageInfo) -> bool:
	if DebugTools.god_mode or state_name == &"dead" or info == null or info.amount <= 0:
		return false
	if combat != null and combat.iframe_frames > 0:
		return false
	if state_name == &"remelt":
		# Getting hit during Remelt cancels it AND loses 33 Soul (03 §5.2).
		GameState.lose_soul(combat_tuning.soul_interrupt_loss)
	if combat != null:
		combat.reset_action_state()
	GameState.damage_wax(info.amount)
	EventBus.player_damaged.emit(info.amount, info)
	if _hd_flame != null:
		_hd_flame.tremble()
	if info.kind != DamageInfo.Kind.HAZARD:
		Hitstop.freeze_combat(combat_tuning.player_hurt_hitstop, self, [info.source])
	CameraRig.shake_current(get_tree(), combat_tuning.player_hurt_screenshake_intensity, combat_tuning.player_hurt_screenshake_duration)
	if GameState.wax <= 0:
		last_death_was_hazard = (info.kind == DamageInfo.Kind.HAZARD)
		last_death_pos = global_position
		_enter_state(&"dead")
		return true
	var away: float = signf(global_position.x - info.origin.x)
	if away == 0.0:
		away = signf(info.direction.x)
	if away == 0.0:
		away = -float(facing)
	hurt_knockback_dir = away
	if combat != null:
		combat.start_iframes()
	if info.kind != DamageInfo.Kind.HAZARD:
		_enter_state(&"hurt")
	return true


## Hazard hit (03 §3.4): 1 damage (unless god mode or already in i-frames) and returns true if fatal.
func apply_hazard_damage(hazard: Node = null) -> bool:
	if DebugTools.god_mode or state_name == &"dead":
		return false
	if combat != null and combat.iframe_frames > 0:
		return GameState.wax <= 0
	var info: DamageInfo = DamageInfo.create(1, hazard, Vector2.UP, 0.0, DamageInfo.Kind.HAZARD, false)
	take_damage(info)
	return GameState.wax <= 0


func _enter_state(next: StringName) -> void:
	var previous: StringName = state_name
	if _state != null:
		_state.exit()
	state_name = next
	_state = _states[next]
	if next == &"jump":
		last_jump_kind = jump_kind
	_state.enter(previous)
	if (next == &"idle" or next == &"run") and (previous == &"fall" or previous == &"glide"):
		Fx.land(get_tree(), global_position + Vector2(0.0, tuning.collision_size.y * 0.5), maxi(landed_air_frames, air_frames))
		air_frames = 0
		landed_air_frames = 0
	state_changed.emit(previous, next)


func _update_timers() -> void:
	var ticks: int = Engine.physics_ticks_per_second
	dash_cooldown_frames = maxi(dash_cooldown_frames - 1, 0)
	input_lock_frames = maxi(input_lock_frames - 1, 0)
	if is_on_floor():
		air_dash_used = false
		air_jump_used = false
		coyote_frames_left = roundi(tuning.coyote_time * ticks)
		if air_frames > 0:
			landed_air_frames = air_frames # the state change to idle/run happens after this reset
		air_frames = 0
	else:
		coyote_frames_left = maxi(coyote_frames_left - 1, 0)
		air_frames += 1
	jump_buffer_frames_left = maxi(jump_buffer_frames_left - 1, 0)
	if input().jump_pressed:
		jump_buffer_frames_left = roundi(tuning.jump_buffer_time * ticks)


func _setup_visuals() -> void:
	var visual_root: Node = get_node_or_null("Visual")
	if visual_root == null:
		return
	animator = TaperAnimator.new(self)
	state_changed.connect(animator.on_state_changed)
	combat.spell_cast.connect(_on_spell_cast)
	EventBus.altar_rested.connect(_on_altar_rested)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.parry_triggered.connect(_on_parry_triggered)
	if animator.is_ready():
		animator.play(&"idle")
		_taper_sprite = Sprite2D.new()
		_taper_sprite.name = "TaperSprite"
		_taper_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_taper_sprite.position = SPRITE_OFFSET
		if animator.hd:
			_taper_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			_taper_sprite.position = Vector2(0.0, FOOT_Y)
		visual_root.add_child(_taper_sprite)
		_apply_animator_frame()
		var body_rect: CanvasItem = visual_root.get_node_or_null("Body") as CanvasItem
		if body_rect != null:
			body_rect.visible = false
		_parry_flash_tex = GoldenTex.load_texture(TaperAnimator.TEX_DIR + "taper_parry_flash.png")
		if _parry_flash_tex != null:
			_parry_flash = Sprite2D.new()
			_parry_flash.name = "ParryFlash"
			_parry_flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_parry_flash.texture = _parry_flash_tex
			_parry_flash.hframes = 3
			_parry_flash.visible = false
			_parry_flash.z_index = 1
			visual_root.add_child(_parry_flash)

	var flame_node: CanvasItem = visual_root.get_node_or_null("Flame") as CanvasItem
	var tex_flame: Texture2D = GoldenTex.load_texture("res://assets/_golden/taper_flame.png")
	if flame_node != null and animator.hd:
		flame_node.self_modulate.a = 0.0
		_hd_flame = FxCandleFlame.new()
		_hd_flame.name = "HdFlame"
		flame_node.add_child(_hd_flame)
	elif flame_node != null and tex_flame != null:
		flame_node.self_modulate.a = 0.0
		_flame_sprite = Sprite2D.new()
		_flame_sprite.name = "FlameSprite"
		_flame_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_flame_sprite.texture = tex_flame
		_flame_sprite.hframes = 4
		flame_node.add_child(_flame_sprite)


func _on_spell_cast(_spell_id: String) -> void:
	if animator != null:
		animator.on_spell_cast()


func _on_altar_rested(_room_id: String, _altar_id: String) -> void:
	if animator != null and state_name == &"idle":
		animator.on_altar_rested()


func _on_item_picked_up(_pickup_id: String, _title: String, _subtitle: String) -> void:
	if animator != null:
		animator.on_item_picked_up()


func _on_parry_triggered(is_perfect: bool, _world_pos: Vector2) -> void:
	if is_perfect and _hd_flame != null:
		_hd_flame.burst()
	if not is_perfect or _parry_flash == null:
		return
	_parry_flash_ticks = roundi(3.0 * Engine.physics_ticks_per_second / 24.0)
	# Burst on the pricket tip, wherever the parrying slash pointed (11 §2: warm = parryable).
	var dir: Vector2 = combat.slash_dir if combat != null else Vector2(facing, 0.0)
	# Pricket tips of the active attack frames, in Visual space while facing right.
	var tip: Vector2 = Vector2(14.0, -1.0)
	if dir == Vector2.UP:
		tip = Vector2(3.0, -17.0)
	elif dir == Vector2.DOWN:
		tip = Vector2(4.0, 9.0)
	var burst: Vector2 = Vector2(PARRY_FLASH_CENTER) - Vector2(16.0, 16.0)
	_parry_flash.flip_h = facing < 0
	_parry_flash.position = Vector2((tip.x - burst.x) * facing, tip.y - burst.y)
	_parry_flash.frame = 0
	_parry_flash.visible = true


## Taper strips (07 §2) driven by TaperAnimator; the flame is a separate layer pinned to the wick.
func _update_visual() -> void:
	_flame_tick += 1
	if animator != null:
		animator.update()
	_apply_animator_frame()
	_update_parry_flash()


func _apply_animator_frame() -> void:
	var flame: Node2D = get_node_or_null("Visual/Flame") as Node2D
	var anchor: Variant = animator.flame_anchor() if animator != null and animator.is_ready() else null
	if flame != null:
		if anchor == null:
			# Placeholder fallback (no strips) / wick not visible (melted): keep the flame beside the head.
			flame.position.x = 4.0 * facing
		elif animator.hd:
			# HD frame: foot pixel (w/2, h) sits on FOOT_Y; flip_h mirrors around the frame centre.
			var a: Vector2i = anchor
			var fs: Vector2i = animator.frame_size()
			var s: float = animator.sprite_scale()
			flame.position = Vector2((float(a.x) - float(fs.x) * 0.5) * s * facing, (float(a.y) - float(fs.y)) * s + FOOT_Y)
		else:
			# Strip pixel (x, y) -> Visual space; mirrored strips put pixel x at -(x - 15) + ... (flip_h).
			var a: Vector2i = anchor
			var wx: float = float(a.x - 16) + 1.0
			flame.position = Vector2(wx * facing, float(a.y - 16) + SPRITE_OFFSET.y)
	if _flame_sprite != null:
		_flame_sprite.flip_h = facing < 0
		_flame_sprite.frame = (_flame_tick / 5) % 4
		# Hidden while the wick is melted away (death puddle); death state also hides the whole node.
		_flame_sprite.visible = anchor != null or animator == null or not animator.is_ready()
		# Never scale pixel art at runtime (11 §6: no mixels).
	if _hd_flame != null:
		_hd_flame.visible = anchor != null
		_hd_flame.lean = velocity.x / maxf(tuning.run_speed, 1.0) if tuning != null else 0.0
		_hd_flame.fill = float(GameState.flame) / float(maxi(GameState.progression.base_flame_cap, 1))
	if _taper_sprite == null or animator == null:
		return
	_taper_sprite.flip_h = facing < 0
	var tex: Texture2D = animator.texture()
	if tex != null and _taper_sprite.texture != tex:
		_taper_sprite.texture = tex
		_taper_sprite.hframes = animator.hframes()
		if animator.hd:
			var s: float = animator.sprite_scale()
			_taper_sprite.scale = Vector2(s, s)
			_taper_sprite.offset = Vector2(0.0, -float(animator.frame_size().y) * 0.5)
	_taper_sprite.frame = clampi(animator.frame, 0, _taper_sprite.hframes - 1)


func _update_parry_flash() -> void:
	if _parry_flash == null or _parry_flash_ticks <= 0:
		return
	_parry_flash_ticks -= 1
	var total: int = maxi(roundi(3.0 * Engine.physics_ticks_per_second / 24.0), 1)
	_parry_flash.frame = clampi((total - _parry_flash_ticks) * 3 / total, 0, 2)
	if _parry_flash_ticks == 0:
		_parry_flash.visible = false


func _apply_body_size() -> void:
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null:
		return
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = tuning.collision_size
	shape_node.shape = rect


func attack_active_half() -> int:
	var active_total: int = maxi(roundi(combat_tuning.slash_active_time * Engine.physics_ticks_per_second), 1)
	return active_total / 2
