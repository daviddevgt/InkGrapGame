class_name Settings
extends RefCounted
## Preferencias del jugador. Los valores fuera de rango o dañados vuelven al defecto.

const DEFAULTS := {"language": "es", "volume": 0.8,
	"master": 1.0, "music": 0.7, "ambience": 0.75, "fullscreen": false, "toggle_grip": false,
	"sensitivity": 1.0, "reduce_effects": false, "high_contrast": false, "records": true, "bindings": {}}
const RANGES := {"volume": [0.0, 1.0], "master": [0.0, 1.0], "music": [0.0, 1.0],
	"ambience": [0.0, 1.0], "sensitivity": [0.5, 2.0]}
## Preferencia -> canal de mezcla. "volume" son los efectos (nombre de versiones previas).
const BUSES := {"master": "Master", "volume": AudioDirector.BUS_SFX, "music": AudioDirector.BUS_MUSIC,
	"ambience": AudioDirector.BUS_AMBIENCE}

var path: String
var values: Dictionary = DEFAULTS.duplicate(true)

func _init(file := "user://opciones.json") -> void:
	path = file
	var data := Storage.read(path, func(d): return d.get("version") is float and d.version == 1.0 and d.get("values") is Dictionary)
	for key in DEFAULTS:
		var value = data.get("values", {}).get(key)
		if typeof(value) != typeof(DEFAULTS[key]):
			continue
		if RANGES.has(key):
			value = clampf(value, RANGES[key][0], RANGES[key][1])
		if key == "language" and not value in Texts.LANGUAGES:
			continue
		values[key] = value

func set_value(key: String, value) -> void:
	values[key] = value
	apply()
	save()

func reset() -> void:
	values = DEFAULTS.duplicate(true)
	apply()
	save()

func save() -> bool:
	return Storage.write(path, {"version": 1, "values": values})

func apply() -> void:
	Texts.language = values.language
	AudioDirector.ensure_buses()
	for key in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[key])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(values[key], 0.0001)))
		AudioServer.set_bus_mute(bus, values[key] <= 0.0)
	InputSource.register(values.bindings)
	if DisplayServer.get_name() != "headless":
		# En el móvil no hay ventana: pedirla apagaría el modo inmersivo y volverían las barras.
		var full: bool = values.fullscreen or OS.has_feature("mobile")
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
