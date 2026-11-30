class_name Gutterling
extends EnemyBase
## Gutterling / Nến Rỉ (`gutterling`, 06 §2):
## Melting candle walker (max_hp, move_speed) that turns at walls/ledges and leaves fading wax drops.

const TRAIL_INTERVAL_FRAMES: int = 18
var _trail_timer: int = 0
var _anim_frames: int = 0


func _build_visuals() -> void:
	super._build_visuals()
	# Melting wax body: pale decayed wax + Gloam flame
	body_poly.color = Color("#a38d72")
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	body_poly.polygon = PackedVector2Array([
		Vector2(-hx * 0.7, -hy), Vector2(hx * 0.6, -hy * 0.8),
		Vector2(hx, hy), Vector2(-hx, hy),
	])
	if ArtMode.hd():
		_attach_anim("gutterling") # HD strips (D-071); falls back to the Golden Set sprite below
	var tex: Texture2D = null if anim != null else GoldenTex.load_texture("res://assets/_golden/gutterling_walk.png")
	if tex != null:
		sprite_node = Sprite2D.new()
		sprite_node.name = "Sprite"
		sprite_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite_node.texture = tex
		sprite_node.hframes = 4
		sprite_node.position = Vector2(0.0, hy - 10.0)
		HitFlash.attach_material(sprite_node)
		visual.add_child(sprite_node)
		body_poly.visible = false
		var gloam: CanvasItem = visual.get_node_or_null("GloamFlame") as CanvasItem
		if gloam != null:
			gloam.visible = false


func ai_step(delta: float) -> void:
	_anim_frames += 1
	if anim == null and sprite_node != null:
		sprite_node.frame = (_anim_frames / 7) % 4
	apply_gravity(delta)
	if is_on_wall() or is_ledge_ahead_of_body():
		facing = -facing
	velocity.x = facing * data.move_speed
	move_and_slide()
	if is_on_floor():
		_trail_timer += 1
		if _trail_timer >= TRAIL_INTERVAL_FRAMES:
			_trail_timer = 0
			_spawn_wax_trail()


func _desired_anim() -> StringName:
	return &"walk"


func _spawn_wax_trail() -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var dot: WaxTrailDot = WaxTrailDot.new()
	dot.global_position = global_position + Vector2(0.0, data.body_size.y * 0.5 - 1.0)
	container.add_child(dot)


class WaxTrailDot:
	extends Polygon2D
	var _frames: int = 40

	func _init() -> void:
		color = Color("#6b5a4a", 0.7)
		polygon = PackedVector2Array([
			Vector2(-3, -1), Vector2(3, -1), Vector2(3, 1), Vector2(-3, 1),
		])

	func _physics_process(_delta: float) -> void:
		_frames -= 1
		color.a = 0.7 * float(_frames) / 40.0
		if _frames <= 0:
			queue_free()
