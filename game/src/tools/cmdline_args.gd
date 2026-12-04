class_name CmdlineArgs
extends RefCounted
## Parses user args (everything after `--` on the command line) into a Dictionary.
## `--key=value` -> {"key": "value"}; `--flag` -> {"flag": "true"}; dashes in keys become underscores
## (`--quit-after=180` -> "quit_after"). Values stay Strings; callers convert.
## Known keys (08 §7): room, door, grant, god, input_script, screenshot, quit_after, wax, flame.


static func parse(args: PackedStringArray) -> Dictionary:
	var result: Dictionary = {}
	for arg: String in args:
		if not arg.begins_with("--"):
			continue
		var body: String = arg.substr(2)
		var eq: int = body.find("=")
		var key: String = body if eq < 0 else body.substr(0, eq)
		var value: String = "true" if eq < 0 else body.substr(eq + 1)
		if key.is_empty():
			continue
		result[key.replace("-", "_")] = value
	return result


static func get_flag(parsed: Dictionary, key: String) -> bool:
	if not parsed.has(key):
		return false
	var value: String = str(parsed[key]).to_lower()
	return value != "false" and value != "0"


static func get_int(parsed: Dictionary, key: String, default_value: int) -> int:
	if not parsed.has(key):
		return default_value
	var value: String = str(parsed[key])
	return value.to_int() if value.is_valid_int() else default_value
