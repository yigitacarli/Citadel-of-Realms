class_name LocalizationService
extends RefCounted

# Q4 TR/EN Localization foundation backed by game/data/localization.json.
# Default locale is "tr" (preserves all Turkish UI strings); "en" ready for full translation pass.

const TABLE_PATH := "res://data/localization.json"
const SUPPORTED_LOCALES: Array[String] = ["tr", "en"]

static var current_locale: String = "tr"
static var _table: Dictionary = {}
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(TABLE_PATH):
		return
	var raw: String = FileAccess.get_file_as_string(TABLE_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		_table = parsed as Dictionary


static func get_available_locales() -> Array[String]:
	return SUPPORTED_LOCALES.duplicate()


static func set_locale(locale: String) -> void:
	var norm: String = locale.strip_edges().to_lower()
	if not (norm in SUPPORTED_LOCALES):
		norm = "tr"
	current_locale = norm
	TranslationServer.set_locale(norm)


static func toggle_locale() -> String:
	var next_loc: String = "en" if current_locale == "tr" else "tr"
	set_locale(next_loc)
	return next_loc


static func tr_key(key: String, fallback: String = "") -> String:
	ensure_loaded()
	var loc_dict: Dictionary = _table.get(current_locale, {}) as Dictionary if _table.get(current_locale) is Dictionary else {}
	if loc_dict.has(key):
		return str(loc_dict[key])
	var tr_dict: Dictionary = _table.get("tr", {}) as Dictionary if _table.get("tr") is Dictionary else {}
	if tr_dict.has(key):
		return str(tr_dict[key])
	return fallback if not fallback.is_empty() else key


static func get_all_keys(locale: String = "tr") -> Array[String]:
	ensure_loaded()
	var out: Array[String] = []
	var d: Dictionary = _table.get(locale, {}) as Dictionary if _table.get(locale) is Dictionary else {}
	for k in d.keys():
		out.append(str(k))
	return out
