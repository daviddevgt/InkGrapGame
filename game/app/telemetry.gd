class_name Telemetry
extends RefCounted
## Registro local de intentos para las pruebas con personas. No sale del equipo.

var folder: String
var enabled := true
var _file: FileAccess
var _order := 0

func _init(dir := "user://registros") -> void:
	folder = dir

func write(data: Dictionary) -> void:
	if not enabled:
		return
	if _file == null:
		DirAccess.make_dir_recursive_absolute(folder)
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		_file = FileAccess.open("%s/%s-%d.jsonl" % [folder, stamp, Time.get_ticks_usec() % 100000], FileAccess.WRITE)
		if _file == null:
			push_warning("No se puede escribir el registro de partidas")
			enabled = false
			return
	_order += 1
	data["order"] = _order
	data["ms"] = Time.get_ticks_msec()
	_file.store_line(JSON.stringify(data, "", true, true))
	_file.flush()

## data: ticks, touched, launches, releases, positioned, closest.
func attempt(id: String, segment: int, result: String, data: Dictionary, events: Array, inputs: Array,
		device: String, toggle: bool, sensitivity: float) -> void:
	var line := {"version": Sim.VERSION, "page": id, "segment": segment, "result": result,
		"device": device, "toggle": toggle, "sensitivity": sensitivity, "events": events, "inputs": inputs}
	line.merge(data)
	write(line)
