class_name ArtMode
extends RefCounted
## D-071: HD art (Gemini, imported by `tools/art/hd_import.py`, drawn at DENSITY px per world unit) is the
## default; `-- --pixel-art` on the command line (or `force_pixel` in tests) falls back to the M6 pixel strips.
## Pixel directories map to their HD twins only when the HD manifest actually holds the asset, so a set that has
## no HD art yet keeps working with its pixel strips.

const DENSITY: float = 3.0
const HD_ROOT: String = "res://assets/hd/"
const DIR_MAP: Dictionary[String, String] = {
	"res://assets/taper/": "res://assets/hd/taper/",
	"res://assets/enemies/": "res://assets/hd/enemies/",
	"res://assets/bosses/": "res://assets/hd/bosses/",
	"res://assets/backgrounds/": "res://assets/hd/backgrounds/",
}

static var force_pixel: bool = false


static func hd() -> bool:
	return not force_pixel and not OS.get_cmdline_user_args().has("--pixel-art")


## HD twin of a pixel asset directory when HD is on and its manifest has a `<prefix>_*` entry; else `dir`.
static func dir_for(dir: String, prefix: String = "") -> String:
	if not hd() or not DIR_MAP.has(dir):
		return dir
	var hd_dir: String = DIR_MAP[dir]
	var text: String = FileAccess.get_file_as_string(hd_dir + "anims.json")
	if text == "":
		return dir
	if prefix == "" or text.contains("\"%s_" % prefix):
		return hd_dir
	return dir


## HD twin of a single file (backgrounds) when HD is on and the file exists; else `path`.
static func file_for(path: String) -> String:
	if not hd():
		return path
	var dir: String = path.get_base_dir() + "/"
	if not DIR_MAP.has(dir):
		return path
	var hd_path: String = DIR_MAP[dir] + path.get_file()
	if ResourceLoader.exists(hd_path) or FileAccess.file_exists(ProjectSettings.globalize_path(hd_path)):
		return hd_path
	return path


static func is_hd_path(path: String) -> bool:
	return path.begins_with(HD_ROOT)
