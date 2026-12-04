class_name Projectile
extends Hitbox
## Flying combat projectile (Ember Shot and enemy projectiles). Extends Hitbox so Taper's slash
## can detect and parry/deflect it directly (03 §3.2, 04 §2).

var velocity: Vector2 = Vector2.ZERO
var arc_gravity: float = 0.0
var pierce_left: int = 0 ## 0 = despawns on 1st hit, >0 = pierces N enemies, <0 = infinite
var is_player_projectile: bool = true
var frames_left: int = 0 ## Set by launch(); only counts down while active.
## HD art (D-092): "" = pick from side/parryable/gravity; the launcher may preset "shockwave".
var art_id: String = ""
var _visual: Polygon2D = null
var _hd: Node2D = null
var _shape_node: CollisionShape2D = null


func _ready() -> void:
	super._ready()
	body_entered.connect(_on_body_entered)


func launch(
	pos: Vector2,
	vel: Vector2,
	p_damage: int,
	p_source: Node,
	player_side: bool,
	p_parryable: bool = false,
	p_pierce: int = 0,
	p_lifetime: float = -1.0, ## < 0 = CombatTuning.projectile_default_lifetime
	size: Vector2 = Vector2.ZERO ## ZERO = CombatTuning.projectile_default_size
) -> void:
	var ct: CombatTuning = _tuning()
	if p_lifetime < 0.0:
		p_lifetime = ct.projectile_default_lifetime
	if size == Vector2.ZERO:
		size = ct.projectile_default_size
	global_position = pos
	velocity = vel
	pierce_left = p_pierce
	is_player_projectile = player_side
	owner_entity = self
	var ticks: int = Engine.physics_ticks_per_second
	frames_left = maxi(roundi(p_lifetime * ticks), 1)
	_ensure_nodes(size)
	_apply_side_layers()
	_update_color(p_parryable)
	_build_hd_art(size, p_parryable)
	var info: DamageInfo = DamageInfo.create(p_damage, p_source, vel, ct.projectile_knockback, DamageInfo.Kind.SPELL, p_parryable)
	activate(info)


## Called when Taper lands a Perfect Parry on an enemy projectile (03 §3.2).
func deflect(new_dir: Vector2, damage_mult: int = 2) -> void:
	if is_player_projectile:
		return
	is_player_projectile = true
	var ct: CombatTuning = _tuning()
	var dir: Vector2 = new_dir.normalized() if new_dir.length_squared() > 0.0 else -velocity.normalized()
	if dir.length_squared() == 0.0:
		dir = Vector2.RIGHT
	velocity = dir * maxf(velocity.length(), ct.projectile_deflect_min_speed)
	_apply_side_layers()
	_update_color(false)
	if _hd != null:
		_hd.modulate = Color.WHITE # the deflected shot is the player's now
	var base_amount: int = damage_info.amount if damage_info != null else 1
	var boosted: int = base_amount * maxi(damage_mult, 1)
	frames_left = maxi(frames_left, roundi(ct.projectile_deflect_min_lifetime * Engine.physics_ticks_per_second))
	activate(DamageInfo.create(boosted, self, velocity, ct.projectile_deflect_knockback, DamageInfo.Kind.SPELL, false))


static func _tuning() -> CombatTuning:
	return load(CombatTuning.PATH) as CombatTuning


func _physics_process(delta: float) -> void:
	if arc_gravity != 0.0:
		velocity.y += arc_gravity * delta
	global_position += velocity * delta
	if _hd != null:
		if art_id == "shockwave":
			_hd.scale.x = absf(_hd.scale.x) * (-1.0 if velocity.x < 0.0 else 1.0)
		elif velocity.length_squared() > 1.0:
			_hd.rotation = velocity.angle() # art drawn flying to the right
	super._physics_process(delta)
	if not active:
		return
	frames_left -= 1
	if frames_left <= 0:
		deactivate()
		queue_free()


func _try_hit(area: Area2D) -> void:
	if not active or damage_info == null:
		return
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox == null:
		return
	# Shielded enemies block frontal player projectiles without taking damage or piercing through.
	if is_player_projectile and hurtbox.owner_entity != null and hurtbox.owner_entity.has_method("is_attack_shielded"):
		var dir: Vector2 = velocity.normalized() if velocity.length_squared() > 0.0 else Vector2.RIGHT
		if bool(hurtbox.owner_entity.call("is_attack_shielded", dir, global_position)):
			deactivate()
			queue_free()
			return
	if hurtbox.receive_hit(self, damage_info):
		hit_delivered.emit(hurtbox, damage_info)
		if pierce_left == 0:
			_burst()
			deactivate()
			queue_free()
		elif pierce_left > 0:
			pierce_left -= 1


func _on_body_entered(_body: Node2D) -> void:
	_burst()
	deactivate()
	queue_free()


## Player Ember Shot ends in the HD burst (D-092).
func _burst() -> void:
	if is_player_projectile and art_id == "" and _hd != null and is_inside_tree():
		Fx.ember_impact(get_tree(), global_position)


func _apply_side_layers() -> void:
	if is_player_projectile:
		collision_layer = CombatLayers.LAYER_PLAYER_HITBOX
		collision_mask = CombatLayers.LAYER_WORLD | CombatLayers.LAYER_ENEMY_HURTBOX
	else:
		collision_layer = CombatLayers.LAYER_ENEMY_HITBOX
		collision_mask = CombatLayers.LAYER_WORLD | CombatLayers.LAYER_PLAYER_HURTBOX


func _ensure_nodes(size: Vector2) -> void:
	if _shape_node == null:
		_shape_node = CollisionShape2D.new()
		_shape_node.name = "CollisionShape2D"
		add_child(_shape_node)
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	_shape_node.shape = rect
	if _visual == null:
		_visual = Polygon2D.new()
		_visual.name = "Visual"
		add_child(_visual)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	_visual.polygon = PackedVector2Array([
		Vector2(-hx, -hy * 0.6),
		Vector2(hx * 0.4, -hy),
		Vector2(hx, 0.0),
		Vector2(hx * 0.4, hy),
		Vector2(-hx, hy * 0.6),
	])


func _build_hd_art(size: Vector2, p_parryable: bool) -> void:
	var id: String = art_id
	if id == "":
		if is_player_projectile or p_parryable:
			id = "ember_shot"
		else:
			id = "bolt_smoke" if arc_gravity != 0.0 else "bolt_thorn"
	var holder: Node2D = PropArt.make_holder(id)
	if holder == null:
		return
	if _hd != null:
		_hd.queue_free()
	_hd = holder
	if id != "shockwave":
		var fit: float = (size.x * 1.7) / maxf(PropArt.size_units(id).x, 1.0)
		_hd.scale = Vector2.ONE * clampf(fit, 0.5, 1.6)
	if p_parryable and not is_player_projectile:
		_hd.modulate = Color(1.0, 0.92, 0.55) # parryable telegraph: warm gold
	add_child(_hd)
	_visual.visible = false


func _update_color(p_parryable: bool) -> void:
	if _visual == null:
		return
	if is_player_projectile:
		_visual.color = Color("#f08a2c") # Ramp F Flame
	elif p_parryable:
		_visual.color = Color("#ffc857") # Ramp F warm telegraph (parryable)
	else:
		_visual.color = Color("#9a84a0") # Ramp G Gloam (unparryable)
