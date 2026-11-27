class_name Search
extends RefCounted
## Búsqueda guiada contacto a contacto, para tramos con muchas decisiones.
##
## Cada nodo es un contacto alcanzado (trazo, punto, velocidad y cara) con las
## decisiones que llevan hasta él. Expandirlo es probar una decisión nueva en ese
## contacto. Así una cadena de cinco decisiones cuesta cinco veces una, no la quinta
## potencia. Que no encuentre una ruta es un indicio, no una demostración.

const LIMIT := 2400          # pasos de ejecución por intento
const MAX_DEPTH := 10
const NEAR_FULL := 150.0     # tirón a partir del cual cuenta como «a tope»

## Opciones: plays (presupuesto), seed, style (Planner.Style), full_pull (todo disparo a
## tope), hazards (false las quita), want (soluciones que bastan; 0 = agotar).
## Devuelve {"wins": [{"plan","inputs","route","pulls","touched"}], "plays", "nodes",
## "reach": trazos alcanzados, "first": intentos hasta el primer acierto (0 = ninguno)}.
static func run(level: Dictionary, segment: int, opts := {}) -> Dictionary:
	var sim := make(level, segment, opts)
	var rng := RandomNumberGenerator.new()
	rng.seed = opts.get("seed", 1)
	var budget: int = opts.get("plays", 4000)
	var want: int = opts.get("want", 12)
	var style: int = opts.get("style", Planner.Style.ANY)
	var full: bool = opts.get("full_pull", false)
	var path: Array = opts.get("path", [])
	var from := sim.spawn
	var span := maxf(from.distance_to(sim.target), 1.0)
	var nodes: Array = [{"plan": [], "depth": 0, "tries": 0, "value": 1.0}]
	var seen := {}
	var routes := {}
	var wins: Array = []
	var reached := {}
	var first := 0
	var plays := 0
	while plays < budget and (want == 0 or wins.size() < want):
		var node: Dictionary = _pick(nodes, rng)
		node.tries += 1
		plays += 1
		var depth: int = node.depth
		var plan: Array = node.plan.duplicate()
		# La raíz decide cuándo agarrar; los demás, qué hacer en su último contacto.
		if depth == 0:
			plan = [{"grab": _grab(rng)}]
		else:
			plan[depth - 1] = plan[depth - 1].merged(_decide(sim, rng, style, full), true)
			if plan.size() <= depth:
				plan.append({"grab": _grab(rng)})
			else:
				plan[depth] = {"grab": _grab(rng)}
		var trace: Array = []
		var r := Planner.play(sim, plan, null, style, trace, LIMIT, depth + 1)
		path.append_array(trace.slice(0, trace.size(), 3))
		var contacts: Array = sim.events.filter(func(e): return e.tipo == "contacto")
		if r.win:
			if first == 0:
				first = plays
			var win := _win(sim, plan, r)
			var key := "%s %s" % [win.route, win.pulls.map(func(v): return int(v / 40.0))]
			if routes.get(key, 0) < 3:
				routes[key] = routes.get(key, 0) + 1
				wins.append(win)
			continue
		if contacts.size() <= depth or depth + 1 > MAX_DEPTH:
			continue
		var c: Dictionary = contacts[depth]
		reached[c.trazo] = true
		var key := [c.trazo, int(c.u * 14.0), int(c.vel / 160.0), c.lado, depth + 1 if depth < 6 else 7]
		if seen.has(key):
			continue
		seen[key] = true
		var at: Vector2 = sim.strokes[c.trazo].point_at(c.u * sim.strokes[c.trazo].total)
		var progress := clampf(1.0 - at.distance_to(sim.target) / span, 0.0, 1.0)
		var fresh := 0.0 if contacts.slice(0, depth).any(func(e): return e.trazo == c.trazo) else 0.5
		nodes.append({"plan": plan.slice(0, depth + 1), "depth": depth + 1, "tries": 0,
			"value": 0.35 + 2.0 * progress * progress + fresh})
	return {"wins": wins, "plays": plays, "nodes": nodes.size(), "reach": reached.keys(), "first": first}

static func make(level: Dictionary, segment: int, opts := {}) -> Sim:
	var sim := Sim.new()
	sim.setup(level.mode, level)
	sim.single_segment = true
	if not opts.get("hazards", true):
		sim.hazards = []
	sim.start_segment(segment)
	return sim

## Elige entre una muestra el nodo más prometedor y menos explorado.
static func _pick(nodes: Array, rng: RandomNumberGenerator) -> Dictionary:
	# Una parte del presupuesto va siempre a las primeras decisiones: las rutas cortas
	# son las que el tramo propone y no deben quedar sepultadas por las largas.
	if rng.randf() < 0.3:
		for i in 6:
			var early: Dictionary = nodes[rng.randi() % mini(nodes.size(), 12)]
			if early.depth <= 1:
				return early
	var best: Dictionary = nodes[rng.randi() % nodes.size()]
	var score: float = best.value / (1.0 + best.tries * 0.04)
	for i in 5:
		var other: Dictionary = nodes[rng.randi() % nodes.size()]
		var s: float = other.value / (1.0 + other.tries * 0.04)
		if s > score:
			best = other
			score = s
	return best

static func _grab(rng: RandomNumberGenerator) -> int:
	return 0 if rng.randf() < 0.75 else rng.randi_range(1, Planner.MAX_GRAB)

static func _decide(sim: Sim, rng: RandomNumberGenerator, style: int, full: bool) -> Dictionary:
	var d := Planner._decide(sim, rng, style)
	# Anclar pronto es lo habitual: se explora más.
	if style != Planner.Style.INSTANT and rng.randf() < 0.5:
		d.wait = rng.randi_range(1, 70)
	# Tensar a tope es el gesto más común, y el que más sube.
	if full or rng.randf() < 0.35:
		d.drag = (d.drag as Vector2).normalized() * Sim.MAX_PULL
	return d

## Solución limpia: solo las decisiones que llegaron a usarse.
static func _win(sim: Sim, plan: Array, r: Dictionary) -> Dictionary:
	var route: Array = sim.events.filter(func(e): return e.tipo == "contacto").map(func(e): return e.trazo)
	var pulls: Array = sim.events.filter(func(e): return e.tipo == "disparo").map(
		func(e): return Vector2(e.tiron[0], e.tiron[1]).length())
	return {"plan": plan.duplicate(true), "inputs": r.inputs, "route": route, "pulls": pulls, "touched": r.touched}

static func distinct(route: Array) -> int:
	var out := {}
	for id in route:
		out[id] = true
	return out.size()

## Holgura de cada decisión de una solución: cuánto puede variar y seguir llegando al
## mismo trazo siguiente (o a la meta). Devuelve {"px", "ms", "steps": [...]}.
static func tolerance(level: Dictionary, segment: int, win: Dictionary) -> Dictionary:
	var sim := make(level, segment)
	var steps: Array = []
	var worst_px := 40.0
	var worst_ms := 1000.0
	var n: int = win.route.size()
	for i in mini(n, win.plan.size()):
		var d: Dictionary = win.plan[i]
		if not d.has("kind"):
			continue
		var ok := func(changed: Array) -> bool:
			var r := Planner.play(sim, changed, null, Planner.Style.ANY, [], LIMIT, i + 1)
			if i + 1 >= n:
				return r.win
			var after: Array = sim.events.filter(func(e): return e.tipo == "contacto")
			return after.size() > i + 1 and after[i + 1].trazo == win.route[i + 1]
		var step := {"decision": i + 1, "trazo": win.route[i], "tipo": d.kind, "px": 40.0, "ms": 1000.0}
		if d.kind == "anchor":
			step.px = 0.0
			for px in [1.0, 2.0, 3.0, 4.0, 6.0, 9.0, 12.0]:
				var all := true
				for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					var changed := win.plan.duplicate(true) as Array
					changed[i].drag = d.drag + direction * px
					all = all and ok.call(changed)
				if not all:
					break
				step.px = px
		if d.wait >= 1:
			var width := 1
			for direction in [-1, 1]:
				for k in range(1, 25):
					var changed := win.plan.duplicate(true) as Array
					changed[i].wait = d.wait + direction * k
					if changed[i].wait < 1 or not ok.call(changed):
						break
					width += 1
			step.ms = width * 1000.0 * Sim.DT
		worst_px = minf(worst_px, step.px)
		worst_ms = minf(worst_ms, step.ms)
		steps.append(step)
	return {"px": worst_px, "ms": worst_ms, "steps": steps}
