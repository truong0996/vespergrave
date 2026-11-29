class_name HitFlash
extends RefCounted
## White hit-flash helper (03 §3.3) that works on both graybox Polygon2D/ColorRect and Sprite2D.

const FLASH_SHADER_CODE: String = """
shader_type canvas_item;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(tex.rgb, vec3(1.0), flash_amount), tex.a);
}
"""

static var _shader: Shader = null


static func attach_material(target: CanvasItem) -> ShaderMaterial:
	if target == null:
		return null
	var existing: ShaderMaterial = target.material as ShaderMaterial
	if existing != null:
		return existing
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLASH_SHADER_CODE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _shader
	target.material = mat
	return mat


static func set_flash(target: CanvasItem, active: bool) -> void:
	if target == null:
		return
	var mat: ShaderMaterial = attach_material(target)
	if mat != null:
		mat.set_shader_parameter(&"flash_amount", 1.0 if active else 0.0)
