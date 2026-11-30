class_name HitFlash
extends RefCounted
## White hit-flash helper (03 §3.3) that works on both graybox Polygon2D/ColorRect and Sprite2D.

## `rim_px` > 0 adds an inner moonlight rim (D-071, HD sprites): opaque texels whose up/side neighbours `rim_px`
## away are transparent are tinted towards `rim_color`, so dark-robed enemies read against dark backgrounds.
const FLASH_SHADER_CODE: String = """
shader_type canvas_item;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float rim_px = 0.0;
uniform vec4 rim_color : source_color = vec4(0.0);
void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (rim_px > 0.0 && tex.a > 0.0) {
		vec2 d = TEXTURE_PIXEL_SIZE * rim_px;
		float hole = 1.0 - texture(TEXTURE, UV + vec2(0.0, -d.y)).a;
		hole = max(hole, 0.8 * (1.0 - texture(TEXTURE, UV + vec2(-d.x, -d.y)).a));
		hole = max(hole, 0.8 * (1.0 - texture(TEXTURE, UV + vec2(d.x, -d.y)).a));
		hole = max(hole, 0.6 * (1.0 - texture(TEXTURE, UV + vec2(-d.x, 0.0)).a));
		hole = max(hole, 0.6 * (1.0 - texture(TEXTURE, UV + vec2(d.x, 0.0)).a));
		tex.rgb = mix(tex.rgb, rim_color.rgb, hole * rim_color.a);
	}
	COLOR = vec4(mix(tex.rgb, vec3(1.0), flash_amount), tex.a);
}
"""
const RIM_COLOR: Color = Color(0.70, 0.68, 0.80, 0.55)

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


## Turns the moonlight rim on (`px` texels wide) for an HD sprite.
static func set_rim(target: CanvasItem, px: float, color: Color = RIM_COLOR) -> void:
	var mat: ShaderMaterial = attach_material(target)
	if mat != null:
		mat.set_shader_parameter(&"rim_px", px)
		mat.set_shader_parameter(&"rim_color", color)


static func set_flash(target: CanvasItem, active: bool) -> void:
	if target == null:
		return
	var mat: ShaderMaterial = attach_material(target)
	if mat != null:
		mat.set_shader_parameter(&"flash_amount", 1.0 if active else 0.0)
