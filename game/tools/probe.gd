extends SceneTree
## Examina una página con la búsqueda guiada, tramo a tramo.
##   godot --headless --path . -s tools/probe.gd -- ID [--segment=k] [--plays=n] [--write]
##       [--out=CARPETA] [--map=CARPETA]
## Para ir rápido, un proceso por tramo con --out y después un proceso con --join=CARPETA.
## Para cada tramo busca soluciones, mide la holgura de cada decisión y repite la
## búsqueda quitando lo que el tramo dice exigir. --map guarda las celdas alcanzadas
## con y sin cada capacidad, para colocar sellos.

const MIN_PX := 3.0
const MIN_MS := 50.0

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0]
	var only := -1
	var plays := 6000
	var write := false
	var map := ""
	var out := ""
	var join := ""
	for a in args:
		if a.begins_with("--segment="): only = a.get_slice("=", 1).to_int()
		if a.begins_with("--plays="): plays = a.get_slice("=", 1).to_int()
		if a == "--write": write = true
		if a.begins_with("--map="): map = a.get_slice("=", 1)
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		if a.begins_with("--join="): join = a.get_slice("=", 1)
	var level := Level.load_level(id)
	if level.has("errors"):
		print("\n".join(level.errors))
		quit(1)
		return
	if join != "":
		var all: Array = []
		for k in level.rests.size() + 1:
			var part = JSON.parse_string(FileAccess.get_file_as_string(join.path_join("solucion-%d.json" % k)))
			if not part is Array:
				print("falta el tramo ", k + 1)
				quit(1)
				return
			all.append(part)
		Verify.save(id, all)
		print("solución guardada")
		quit()
		return
	if map != "":
		_map(level, only, plays, map)
		quit()
		return
	var count: int = level.rests.size() + 1
	var failed := false
	var solutions: Array = []
	for segment in count:
		if only >= 0 and segment != only:
			continue
		var r := Verify.segment(level, segment, plays, hash(id) + segment)
		print(r.report)
		failed = failed or not r.problems.is_empty()
		if r.solution != null:
			solutions.append(r.solution)
			if out != "":
				FileAccess.open(out.path_join("solucion-%d.json" % segment), FileAccess.WRITE).store_string(
					JSON.stringify(r.solution, "", true, true))
	if write and only < 0 and solutions.size() == count:
		Verify.save(id, solutions)
		print("solución guardada")
	quit(1 if failed else 0)

## Celdas de 20 px por las que pasa algún intento, según lo permitido.
func _map(level: Dictionary, segment: int, plays: int, folder: String) -> void:
	var variants := {"todo": {}, "sin_arco": {"style": Planner.Style.NO_ANCHOR},
		"sin_recorrer": {"style": Planner.Style.INSTANT}, "a_tope": {"full_pull": true}}
	var goal: Dictionary = level.rests[segment] if segment < level.rests.size() else level
	if not goal.own.is_empty():
		variants["directa"] = {"own": goal.own}
		variants["primero"] = {"own": [goal.own[0]]}
	var out := {}
	for name in variants:
		var path: Array = []
		var opts: Dictionary = variants[name].duplicate()
		opts.merge({"plays": plays, "want": 0, "seed": 11, "path": path})
		var sim_level := level.duplicate()
		if opts.has("own"):
			sim_level = Verify.direct_level(level, opts.own)
		# Sin meta: se recorre todo lo alcanzable.
		if segment < level.rests.size():
			var rests: Array = level.rests.duplicate(true)
			rests[segment].pos = Vector2(-9999, -9999)
			sim_level.rests = rests
		else:
			sim_level.target = Vector2(-9999, -9999)
		Search.run(sim_level, segment, opts)
		var cells := {}
		for p in path:
			cells[Vector2i((p / 20.0).round())] = cells.get(Vector2i((p / 20.0).round()), 0) + 1
		out[name] = cells.keys().map(func(k): return [k.x * 20, k.y * 20, cells[k]])
		print(name, ": ", cells.size(), " celdas")
	FileAccess.open(folder.path_join("mapa-%d.json" % segment), FileAccess.WRITE).store_string(JSON.stringify(out))
