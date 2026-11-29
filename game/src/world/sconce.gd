class_name Sconce
extends Node2D
## Lit wall/standing sconce (`o` in ASCII, 11 §3): shared pricket + wax dish grammar with warm Ramp F flame.

var _sprite: Sprite2D = null
var _anim_frames: int = 0


func _ready() -> void:
	var tex: Texture2D = GoldenTex.load_texture("res://assets/_golden/sconce.png")
	if tex != null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.texture = tex
		_sprite.hframes = 2
		_sprite.position = Vector2(0.0, -12.0)
		add_child(_sprite)
		return
	var post: ColorRect = ColorRect.new()
	post.position = Vector2(-2.0, -14.0)
	post.size = Vector2(4.0, 14.0)
	post.color = Color("#545e6f")
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(post)
	var flame: ColorRect = ColorRect.new()
	flame.position = Vector2(-2.0, -20.0)
	flame.size = Vector2(4.0, 6.0)
	flame.color = Color("#ffc857")
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flame)


func _physics_process(_delta: float) -> void:
	if _sprite == null:
		return
	_anim_frames += 1
	_sprite.frame = (_anim_frames / 10) % 2
