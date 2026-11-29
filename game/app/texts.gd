class_name Texts
extends RefCounted
## Textos de interfaz en content/texts.json. Los de cada página van en su archivo.

const LANGUAGES := ["es", "en"]

static var language := "es"
static var touch := false      # pantalla táctil: se prefieren las claves ".touch"
static var _data := {}

static func all() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://content/texts.json"))
		if parsed is Dictionary:
			_data = parsed
	return _data

static func t(key: String) -> String:
	var entry = all().get(key + ".touch") if touch else null
	if entry == null:
		entry = all().get(key)
	return entry.get(language, key) if entry is Dictionary else key

static func pick(localised: Dictionary) -> String:
	return str(localised.get(language, localised.get("es", "")))
