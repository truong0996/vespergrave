class_name GoldenTex
extends RefCounted
## Cached loader for M5 Golden Set PNGs with fallback direct file loading before Godot import.

static var _cache: Dictionary[String, Texture2D] = {}


static func load_texture(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img: Image = Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_cache[path] = tex
	return tex


static func make_atlas_frame(path: String, frame_index: int, total_frames: int) -> Texture2D:
	var base: Texture2D = load_texture(path)
	if base == null or total_frames <= 1:
		return base
	var frame_w: int = int(base.get_width() / maxi(total_frames, 1))
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = base
	atlas.region = Rect2(frame_index * frame_w, 0, frame_w, base.get_height())
	return atlas
