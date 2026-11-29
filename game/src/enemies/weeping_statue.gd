class_name WeepingStatue
extends EnemyBase
## Weeping Statue / Tượng Khóc (`weeping_statue`, 06 §2):
## Ambusher (12 HP): stands inert like a gravestone; player < 64 px -> 0.4 s stone-crack
## telegraph -> arm swipe (parryable); afterwards stalks player slowly.

enum State { DORMANT, TELEGRAPH, SWIPE, STALK }

var ai_state: State = State.DORMANT
var _state_frames: int = 0
var _swipe_cooldown: int = 0
var _gloam_flame: Node2D = null


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#8c96a3") # Stone statue grey
	_gloam_flame = visual.get_node_or_null("GloamFlame") as Node2D
	if _gloam_flame != null:
		_gloam_flame.visible = false # appears unlit/inert until awakened (11 §2)


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	var ticks: int = Engine.physics_ticks_per_second
	_swipe_cooldown = maxi(_swipe_cooldown - 1, 0)
	var p: Player = _find_player()

	match ai_state:
		State.DORMANT:
			velocity.x = 0.0
			move_and_slide()
			if p != null and global_position.distance_to(p.global_position) <= data.detect_range:
				_begin_telegraph(p, ticks)
		State.TELEGRAPH:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 6:
				show_telegraph(true, true, Vector2(facing * 10.0, -4.0))
			if _state_frames <= 0:
				_begin_swipe(ticks)
		State.SWIPE:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				attack_hitbox.deactivate()
				ai_state = State.STALK
				_swipe_cooldown = roundi(1.1 * ticks)
		State.STALK:
			if p != null:
				var dx: float = p.global_position.x - global_position.x
				if absf(dx) > 6.0:
					facing = 1 if dx > 0.0 else -1
				if absf(dx) <= 34.0 and absf(p.global_position.y - global_position.y) <= 28.0 and _swipe_cooldown == 0:
					_begin_telegraph(p, ticks)
					move_and_slide()
					return
			if is_on_wall() or is_ledge_ahead(data.body_size.x * 0.5 + 4.0):
				velocity.x = 0.0
			else:
				velocity.x = facing * data.move_speed
			move_and_slide()


func on_stunned() -> void:
	ai_state = State.STALK
	_swipe_cooldown = roundi(0.5 * Engine.physics_ticks_per_second)


func on_attack_interrupted() -> void:
	ai_state = State.STALK
	_swipe_cooldown = roundi(0.6 * Engine.physics_ticks_per_second)


func _begin_telegraph(p: Player, ticks: int) -> void:
	ai_state = State.TELEGRAPH
	if _gloam_flame != null:
		_gloam_flame.visible = true
	body_poly.color = Color("#6d7889")
	var dx: float = p.global_position.x - global_position.x
	if absf(dx) > 2.0:
		facing = 1 if dx > 0.0 else -1
	_state_frames = maxi(roundi(data.telegraph_time * ticks), 1)


func _begin_swipe(ticks: int) -> void:
	show_telegraph(true, false)
	ai_state = State.SWIPE
	_state_frames = roundi(0.14 * ticks)
	var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	(ashape.shape as RectangleShape2D).size = Vector2(24.0, 22.0)
	attack_hitbox.position = Vector2(facing * 14.0, -2.0)
	var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, true)
	attack_hitbox.activate(info)
