class_name SaveGame
extends RefCounted
## Progreso y obras del jugador. Cada entrada se sanea al leer.

const VERSION := 2
const KEEP_EVERY := 3   # puntos de la obra que se conservan

var path: String
var pages := {}         # id -> {"attempts", "completed", "best_ticks", "work", "segment", "partial"}

func _init(file := "user://progreso.json") -> void:
	path = file
	var data := Storage.read(path, func(d): return d.get("version") is float and d.version == VERSION and d.get("pages") is Dictionary)
	for id in data.get("pages", {}):
		var raw = data.pages[id]
		if not raw is Dictionary:
			continue
		var e := entry(id)
		for key in ["attempts", "best_ticks", "segment"]:
			var v = raw.get(key)
			if v is float and is_finite(v) and v >= 0:
				e[key] = int(v)
		var done = raw.get("completed")
		e.completed = done is bool and done
		for key in ["work", "partial"]:
			if raw.get(key) is Dictionary:
				e[key] = raw[key]

func entry(id: String) -> Dictionary:
	if not pages.has(id):
		pages[id] = {"attempts": 0, "completed": false, "best_ticks": 0, "work": {}, "segment": 0, "partial": {}}
	return pages[id]

func completed(id: String) -> bool:
	return pages.has(id) and pages[id].completed

## Una página se abre al completar la anterior; la primera de cada capítulo, siempre.
func unlocked(order: PackedStringArray, index: int, openers := PackedStringArray()) -> bool:
	return index == 0 or order[index] in openers or completed(order[index]) or completed(order[index - 1])

## Guarda el punto de descanso alcanzado y lo pintado hasta él.
func checkpoint(id: String, segment: int, painted: Dictionary) -> bool:
	var e := entry(id)
	e.segment = segment
	e.partial = {} if painted.is_empty() else pack(painted)
	return write()

func record(id: String, success: bool, ticks: int, work := {}) -> bool:
	var e := entry(id)
	e.attempts += 1
	if success:
		e.completed = true
		e.segment = 0
		e.partial = {}
		if e.best_ticks == 0 or ticks < e.best_ticks:
			e.best_ticks = ticks
		if not work.is_empty():
			e.work = pack(work)
	return write()

func write() -> bool:
	return Storage.write(path, {"version": VERSION, "pages": pages})

static func pack(work: Dictionary) -> Dictionary:
	var out := {"path": [], "speeds": [], "contacts": []}
	var n: int = work.path.size()
	for i in n:
		if i % KEEP_EVERY == 0 or i == n - 1:
			out.path.append_array([snappedf(work.path[i].x, 0.1), snappedf(work.path[i].y, 0.1)])
			out.speeds.append(roundi(work.speeds[i]))
	for c in work.contacts:
		out.contacts.append_array([snappedf(c.x, 0.1), snappedf(c.y, 0.1)])
	return out

## Devuelve {} si la obra guardada no es coherente.
static func unpack(data: Dictionary) -> Dictionary:
	for key in ["path", "speeds", "contacts"]:
		if not data.get(key) is Array or not data[key].all(func(v): return v is float or v is int):
			return {}
	if data.path.size() != data.speeds.size() * 2 or data.contacts.size() % 2 != 0:
		return {}
	var work := {"path": PackedVector2Array(), "speeds": PackedFloat32Array(data.speeds), "contacts": PackedVector2Array()}
	for key in ["path", "contacts"]:
		for i in range(0, data[key].size(), 2):
			work[key].append(Vector2(data[key][i], data[key][i + 1]))
	return work
