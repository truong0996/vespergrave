class_name UiText
extends RefCounted
## Player-facing text helper (AGENTS §2: every visible string goes through data/strings/strings.csv).
## `{act:<action>}` in a translated string becomes the action's current key, so prompts stay correct
## after rebinding (03 §10); other `{name}` placeholders come from `args`.

static var _act_regex: RegEx = null


static func t(key: String, args: Dictionary = {}) -> String:
	var text: String = String(TranslationServer.translate(key))
	if text.contains("{act:"):
		if _act_regex == null:
			_act_regex = RegEx.create_from_string("\\{act:([a-z_]+)\\}")
		for m: RegExMatch in _act_regex.search_all(text):
			text = text.replace(m.get_string(), SettingsConfig.get_action_key_label(m.get_string(1)))
	return text.format(args) if not args.is_empty() else text


## Localized room name from `ROOM_<ID>` (e.g. ROOM_R1_07), falling back to the id.
static func room_name(room_id: String) -> String:
	if room_id == "":
		return "---"
	var key: String = "ROOM_%s" % room_id.to_upper()
	var text: String = String(TranslationServer.translate(key))
	return room_id.to_upper() if text == key else text
