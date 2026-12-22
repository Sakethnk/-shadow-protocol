class_name JsonData
extends RefCounted
## Loads JSON files from data/ (cached after the first read) and looks up UI strings
## in data/ui_text.json, so no player-facing text lives in scripts. UI strings are English;
## ui() returns them in the current language (translations: data/translations/*.csv).

const UI_TEXT_PATH: String = "res://data/ui_text.json"

static var _cache: Dictionary = {}


static func load_file(path: String) -> Variant:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		push_warning("JSON file not found: %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		push_warning("JSON file has a syntax error: %s" % path)
	_cache[path] = parsed
	return parsed


static func load_dict(path: String) -> Dictionary:
	var value: Variant = load_file(path)
	return value if value is Dictionary else {}


## A UI string from data/ui_text.json in the current language. Falls back to the key if it's missing.
static func ui(key: String) -> String:
	return str(TranslationServer.translate(ui_raw(key)))


## The English UI string, untranslated.
static func ui_raw(key: String) -> String:
	return str(load_dict(UI_TEXT_PATH).get(key, key))
