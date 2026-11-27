extends SceneTree
## Monta un recorrido tramo a tramo: coloca cada sello donde la física cumple lo que
## el tramo quiere enseñar y deja la geometría relativa al sello anterior.
##   godot --headless --path . -s tools/travel.gd -- ESPECIFICACION.json SALIDA.json [--n=3000]
##
## "want": "flow" (hace falta soltar con Corriente), "arc" (hace falta Arco),
##         "both" (hay que combinar), "any" (solo que sea justo).
## La especificación solo sirve para montar; el JSON resultante es la fuente de verdad.

const CELL := 20.0
const MIN_MS := 50.0
const MIN_PX := 3.0
const GAP := 80.0          # separación mínima entre pinceladas de tramos distintos

var n := 3000

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--n="): n = int(a.get_slice("=", 1))
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var spawn := Vector2(2000, 2500)
	var start := spawn
	var strokes: Array = []
	var goals: Array = []
	for k in spec.segments.size():
		var seg: Dictionary = spec.segments[k]
		var lowest := spawn.y
		for s in seg.strokes:
			var curve: Array = []
			for p in s.curve:
				var q := spawn + Vector2(p[0], p[1])
				curve.append([roundf(q.x), roundf(q.y)])
				lowest = maxf(lowest, q.y)
			var d: Dictionary = s.duplicate()
			d.curve = curve
			strokes.append(d)
		var floor_y := lowest + float(seg.get("floor", 230))
		var found := place(spec, seg, k, spawn, strokes, floor_y)
		if found.is_empty():
			print("tramo %d: SIN META VÁLIDA" % (k + 1))
			quit(1)
			return
		goals.append({"pos": [found.pos.x, found.pos.y], "radius": seg.radius, "floor": maxf(floor_y, found.pos.y + 200.0),
			"hint": seg.next_hint if seg.has("next_hint") else {"es": "", "en": ""},
			"require": {"strokes": seg.get("need", 1), "both": seg.want == "both", "release": seg.want == "flow"}})
		print("tramo %d: sello %s (relativo %s)  azar %.2f%%  Corriente %.2f%%  Arco %.2f%%  ventana %.0f ms  tolerancia %.0f px" % [
			k + 1, found.pos, found.pos - spawn, found.any, found.flow, found.arc, found.ms, found.px])
		spawn = found.pos
	save(spec, args[1], start, strokes, goals)
	quit()

func level_data(spec: Dictionary, spawn: Vector2, strokes: Array, goal: Dictionary) -> Dictionary:
	return {"name": spec.name, "hint": spec.hint, "mode": spec.mode, "composition": spec.composition,
		"size": [16000, 6000], "spawn": [spawn.x, spawn.y], "target": goal, "require": goal.get("require", {}),
		"strokes": strokes, "hazards": []}

func place(spec: Dictionary, seg: Dictionary, k: int, spawn: Vector2, strokes: Array, floor_y: float) -> Dictionary:
	var data := level_data(spec, spawn, strokes, {"pos": [10, 10], "radius": seg.radius, "floor": floor_y})
	var level := Level.parse(data)
	if level.has("errors"):
		print("\n".join(level.errors))
		return {}
	var sim := Sim.new()
	sim.setup(level.mode, level)
	sim.single_segment = true
	sim.target = Vector2(-9999, -9999)
	sim.goals[0].pos = sim.target
	var reach: float = seg.radius + Sim.RADIUS
	var passive: Array = []
	Planner.play(sim, [], null, Planner.Style.ANY, passive)
	var tables := {}
	for style in [Planner.Style.ANY, Planner.Style.NO_ANCHOR, Planner.Style.NO_RELEASE, Planner.Style.INSTANT]:
		var cells := {}
		if level.mode == Sim.Mode.FLOW and style != Planner.Style.ANY:
			tables[style] = cells
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 * k + 17 + style
		for i in n:
			var path: Array = []
			Planner.play(sim, [], rng, style, path)
			var seen := {}
			for j in range(0, path.size(), 2):
				var p: Vector2 = path[j]
				for x in range(ceili((p.x - reach) / CELL), floori((p.x + reach) / CELL) + 1):
					for y in range(ceili((p.y - reach) / CELL), floori((p.y + reach) / CELL) + 1):
						var key := Vector2i(x, y)
						if not seen.has(key) and p.distance_squared_to(Vector2(key) * CELL) <= reach * reach:
							seen[key] = j
			var contacts: Array = sim.events.filter(func(e): return e.tipo == "contacto").map(func(e): return e.tick)
			for key in seen:
				var v: Array = cells.get(key, [0, 0])
				v[0] += 1
				if contacts.filter(func(t): return t <= seen[key]).size() < seg.get("need", 1):
					v[1] += 1
				cells[key] = v
		tables[style] = cells
	var area := Rect2(spawn + Vector2(seg.area[0], seg.area[1]), Vector2(seg.area[2], seg.area[3]))
	var found: Array = []
	var why := {}
	var reject := func(reason: String): why[reason] = why.get(reason, 0) + 1
	for key in tables[Planner.Style.ANY]:
		var p: Vector2 = Vector2(key) * CELL
		var v: Array = tables[Planner.Style.ANY][key]
		var any: float = 100.0 * v[0] / n
		if not area.has_point(p):
			continue
		if any < seg.rate[0] or any > seg.rate[1]:
			reject.call("frecuencia")
			continue
		if v[1] > v[0] * 0.03:
			reject.call("atajo")
			continue
		var flow: float = 100.0 * tables[Planner.Style.NO_ANCHOR].get(key, [0, 0])[0] / n
		var arc: float = 100.0 * tables[Planner.Style.NO_RELEASE].get(key, [0, 0])[0] / n
		var instant: float = 100.0 * tables[Planner.Style.INSTANT].get(key, [0, 0])[0] / n
		if level.mode == Sim.Mode.BOTH:
			if seg.want == "flow" and (arc > flow * 0.06 or flow < seg.rate[0]):
				reject.call("no exige soltar")
				continue
			if seg.want == "arc" and flow > any * 0.02:
				reject.call("Corriente llega")
				continue
			if seg.want == "both" and maxf(flow, instant) > any * 0.25:
				reject.call("basta una acción")
				continue
		var clear := INF
		for st in sim.strokes:
			clear = minf(clear, st.closest(p)[0] - 15.0)
		if clear < reach + 34.0 or p.distance_to(spawn) < float(seg.get("away", 320)):
			reject.call("cerca del trazo o de la salida")
			continue
		if p.y > floor_y + 60.0 or passive.any(func(q): return q.distance_to(p) < reach + 30.0):
			reject.call("bajo el suelo o pasivo")
			continue
		var score := minf(any, 12.0) / 12.0 + minf(clear, 250.0) / 400.0
		if k + 1 < spec.segments.size() and crosses(spec.segments[k + 1].strokes, p, strokes):
			reject.call("el tramo siguiente se cruzaría")
			continue
		if seg.has("prefer"):
			score -= p.distance_to(spawn + Vector2(seg.prefer[0], seg.prefer[1])) / 700.0
		found.append({"score": score, "pos": p, "any": any, "flow": flow, "arc": arc})
	found.sort_custom(func(a, b): return a.score > b.score)
	print("tramo %d: %d candidatas %s" % [k + 1, found.size(), why])
	# Alcance observado, para ajustar la zona de búsqueda.
	var reached := Rect2(spawn, Vector2.ZERO)
	for key in tables[Planner.Style.ANY]:
		if tables[Planner.Style.ANY][key][0] * 100.0 / n >= seg.rate[0]:
			reached = reached.expand(Vector2(key) * CELL)
	print("   alcance relativo: %s a %s" % [reached.position - spawn, reached.end - spawn])
	var best := 0.0
	for key in tables[Planner.Style.ANY]:
		if area.has_point(Vector2(key) * CELL):
			best = maxf(best, tables[Planner.Style.ANY][key][0] * 100.0 / n)
	print("   frecuencia máxima en la zona: %.2f%%" % best)
	var tried: Array = []
	for f in found:
		if tried.any(func(q): return q.distance_to(f.pos) < 70.0):
			continue
		tried.append(f.pos)
		var check := level_data(spec, spawn, strokes, {"pos": [f.pos.x, f.pos.y], "radius": seg.radius,
			"floor": maxf(floor_y, f.pos.y + 200.0), "require": {"strokes": seg.get("need", 1), "both": seg.want == "both"}})
		var r := Planner.analyse(Level.parse(check), n, 40, 5 + k)
		if not r.passive and not r.best.is_empty() and r.ms >= MIN_MS and r.px >= MIN_PX \
				and (r.wins == 0 or float(r.shortcuts) / r.wins <= 0.04):
			f.ms = r.ms
			f.px = r.px
			return f
		print("   descartada %s: ventana %.0f ms, tolerancia %.0f px, atajos %d/%d" % [f.pos, r.ms, r.px, r.shortcuts, r.wins])
		if tried.size() >= 14:
			break
	return {}

## ¿Las pinceladas siguientes, colocadas desde este sello, tocarían las anteriores?
func crosses(next: Array, at: Vector2, built: Array) -> bool:
	for s in next:
		var a: Array = s.curve.map(func(q): return at + Vector2(q[0], q[1]))
		for other in built:
			var b: Array = other.curve.map(func(q): return Vector2(q[0], q[1]))
			for i in 25:
				var p: Vector2 = a[0].bezier_interpolate(a[1], a[2], a[3], i / 24.0)
				for j in 25:
					if p.distance_to(b[0].bezier_interpolate(b[1], b[2], b[3], j / 24.0)) < GAP:
						return true
	return false

## Traslada el recorrido a la esquina del manuscrito y lo escribe.
func save(spec: Dictionary, path: String, start: Vector2, strokes: Array, goals: Array) -> void:
	var box := Rect2(start, Vector2.ZERO)
	for s in strokes:
		for p in s.curve:
			box = box.expand(Vector2(p[0], p[1]))
	for g in goals:
		box = box.expand(Vector2(g.pos[0], g.pos[1]))
		box.size.y = maxf(box.size.y, g.floor - box.position.y)
	var shift := Vector2(240, 320) - box.position
	var move := func(p: Array) -> Array: return [p[0] + shift.x, p[1] + shift.y]
	for s in strokes:
		s.curve = s.curve.map(move)
	for i in goals.size():
		goals[i].pos = move.call(goals[i].pos)
		goals[i].floor = goals[i].floor + shift.y
	# El primer texto es el de la página; cada descanso explica el tramo que empieza en él.
	var last: Dictionary = goals.pop_back()
	var size := Vector2(maxf(box.size.x + 1100.0, 1280.0), maxf(box.size.y + 360.0, 800.0))
	last.floor = minf(last.floor, size.y)
	for g in goals:
		g.floor = minf(g.floor, size.y)
	var data := {"name": spec.name, "hint": spec.hint, "mode": spec.mode, "composition": spec.composition,
		"size": [roundf(size.x), roundf(size.y)], "spawn": move.call([start.x, start.y]), "rests": goals,
		"target": {"pos": last.pos, "radius": last.radius, "floor": last.floor},
		"require": last.require, "strokes": strokes, "hazards": [], "art": [], "scenery": []}
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(data, " ", false) + "\n")
