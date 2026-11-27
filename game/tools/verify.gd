class_name Verify
extends RefCounted
## Comprobación de un tramo con la búsqueda guiada. La usan probe.gd y check.gd.

const MIN_PX := 3.0
const MIN_MS := 50.0
const MARGINS := 30
const MAX_FULL := 0.15       # aciertos a tope frente a midiendo, donde se exige medir          # soluciones a las que se mide la holgura

## Devuelve {"problems", "report", "solution": entradas de la mejor o null}.
static func segment(level: Dictionary, index: int, plays: int, seed_value: int) -> Dictionary:
	var goal: Dictionary = level.rests[index] if index < level.rests.size() else level
	var problems := PackedStringArray()
	var lines := PackedStringArray()
	var passive := Search.make(level, index)
	if Planner.play(passive, [], null, Planner.Style.ANY, [], Search.LIMIT).win:
		problems.append("se gana manteniendo pulsado")
	var found := Search.run(level, index, {"plays": plays, "seed": seed_value, "want": 40})
	var best := {}
	var margin := {}
	var score := -1.0
	var shortest := 99
	var fewest := 99
	for w in found.wins:
		shortest = mini(shortest, Search.distinct(w.route))
		fewest = mini(fewest, w.route.size())
	# Primero las rutas con menos contactos: son las que el tramo propone.
	var ordered: Array = found.wins.duplicate()
	ordered.sort_custom(func(a, b): return a.route.size() < b.route.size())
	var candidates: Array = ordered.slice(0, MARGINS)
	# La ruta que el tramo propone: solo sus trazos, repetida sobre la página completa.
	var proposed := _direct_wins(level, index, goal, plays, seed_value)
	var has_direct: bool = not proposed.is_empty()
	candidates.append_array(proposed)
	for w in candidates:
		var m := Search.tolerance(level, index, w)
		var s: float = minf(m.px / MIN_PX, 2.0) + minf(m.ms / MIN_MS, 2.0) - w.route.size() * 0.5
		if w.get("direct", false) and m.px >= MIN_PX and m.ms >= MIN_MS:
			s += 10.0
		if s > score:
			score = s
			best = w
			margin = m
	if best.is_empty():
		problems.append("sin solución en %d intentos" % found.plays)
	else:
		if margin.px < MIN_PX:
			problems.append("alguna decisión admite menos de %.0f px" % MIN_PX)
		if margin.ms < MIN_MS:
			problems.append("alguna decisión admite menos de %.0f ms" % MIN_MS)
		if shortest < goal.require_strokes:
			problems.append("atajo con %d trazos" % shortest)
		lines.append("    primera solución al intento %d; mínimo %d contactos" % [found.first, fewest])
		lines.append("    ruta guardada %s%s, tirones %s" % [best.route,
			" (la propuesta)" if best.get("direct", false) else "", best.pulls.map(func(v): return roundi(v))])
		lines.append("    holgura por decisión: %s" % ["  ".join(margin.steps.map(func(t):
			return "[%d %s %s%s]" % [t.trazo, "Arco" if t.tipo == "anchor" else "suelta",
				"" if t.tipo != "anchor" else "%.0f px " % t.px, "—" if t.ms >= 1000 else "%.0f ms" % t.ms]))])
	# Quitando una capacidad no debe encontrarse ruta si el tramo dice exigirla.
	var without := [
		["sin Arco", {"style": Planner.Style.NO_ANCHOR}, goal.require_both or goal.get("require_arc", false)],
		["sin soltar", {"style": Planner.Style.NO_RELEASE}, goal.get("require_release", false)],
		["sin recorrer antes de anclar", {"style": Planner.Style.INSTANT}, goal.get("require_ride", false) or goal.require_both],
		["siempre a tope", {"full_pull": true}, goal.get("require_force", false)],
	]
	for test in without:
		var opts: Dictionary = test[1].duplicate()
		opts.merge({"plays": plays, "seed": seed_value + 101, "want": 3})
		var r := Search.run(level, index, opts)
		var detour: bool = not r.wins.is_empty()
		var verdict := "no se encontró ruta" if not detour else "se supera (intento %d, ruta %s)" % [r.first, r.wins[0].route]
		if test[2] and detour and test[0] != "siempre a tope" and not goal.own.is_empty():
			# ¿Basta con los trazos del tramo, o hace falta un rodeo por los vecinos?
			var direct := Search.run(direct_level(level, goal.own), index, opts)
			if direct.wins.is_empty():
				detour = false
				verdict = "no en la ruta directa; sí con un rodeo por %s" % [r.wins[0].route]
			else:
				verdict = "se supera en la ruta directa (intento %d)" % direct.first
		lines.append("    %-28s %s%s" % [test[0] + ":", verdict, "  [se exige]" if test[2] else ""])
		# La fuerza no se mide por ausencia sino por proporción, más abajo.
		if test[2] and detour and test[0] != "siempre a tope":
			problems.append("se supera " + test[0])
	if goal.get("require_force", false):
		# Cuánto cuesta acertar a tope frente a midiendo, en la ruta directa.
		var only := direct_level(level, goal.own) if not goal.own.is_empty() else level
		var full := rate(only, index, seed_value, 160.0, 160.0, true)
		var measured := rate(only, index, seed_value, 60.0, 145.0, true)
		lines.append("    un tiro, ruta directa: a tope %.2f%%, midiendo %.2f%%, a tope sin manchas %.2f%%" % [
			full, measured, rate(only, index, seed_value, 160.0, 160.0, false)])
		if measured <= 0.0 or full > measured * MAX_FULL:
			problems.append("tensar a tope rinde demasiado")
	if not goal.own.is_empty() and not has_direct:
		problems.append("la ruta propuesta no se encuentra")
	var head := "%s tramo %d%s" % ["ok   " if problems.is_empty() else "FALLO", index + 1,
		"" if problems.is_empty() else "  → " + ", ".join(problems)]
	return {"problems": problems, "report": head + "\n" + "\n".join(lines),
		"solution": null if best.is_empty() else best.inputs.map(func(i): return [i[0], i[1].x, i[1].y])}

static func save(id: String, solutions: Array) -> void:
	var file := FileAccess.open("res://tests/solutions/%s.json" % id, FileAccess.WRITE)
	file.store_string(JSON.stringify({"segments": solutions}, "", true, true))

## Soluciones con solo los trazos del tramo, que siguen valiendo con todos presentes.
static func _direct_wins(level: Dictionary, index: int, goal: Dictionary, plays: int, seed_value: int) -> Array:
	if goal.own.is_empty():
		return []
	var found := Search.run(direct_level(level, goal.own), index, {"plays": plays, "seed": seed_value + 7, "want": 30})
	var wins: Array = found.wins.duplicate()
	wins.sort_custom(func(a, b): return a.route.size() < b.route.size())
	var out: Array = []
	var sim := Search.make(level, index)
	for w in wins:
		var route: Array = w.route.map(func(i): return goal.own[i])
		var r := Planner.play(sim, w.plan, null, Planner.Style.ANY, [], Search.LIMIT)
		var again: Array = sim.events.filter(func(e): return e.tipo == "contacto").map(func(e): return e.trazo)
		if r.win and again == route:
			var copy: Dictionary = Search._win(sim, w.plan, r)
			copy["direct"] = true
			out.append(copy)
		if out.size() >= 14:
			break
	return out

## La página con solo los trazos indicados.
static func direct_level(level: Dictionary, own: Array) -> Dictionary:
	var out := level.duplicate()
	out.strokes = own.map(func(i): return level.strokes[i])
	return out

## Porcentaje de aciertos de un solo tiro con el tirón dentro de [low, high].
static func rate(level: Dictionary, index: int, seed_value: int, low: float, high: float, hazards: bool,
		total := 8000) -> float:
	var sim := Search.make(level, index, {"hazards": hazards})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var wins := 0
	for i in total:
		var drag := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(low, high)
		var plan := [{"grab": 0, "kind": "anchor", "wait": rng.randi_range(1, 150), "drag": drag}]
		var r := Planner.play(sim, plan, null, Planner.Style.ANY, [], 700, 1)
		wins += 1 if r.win and r.touched == 1 else 0
	return 100.0 * wins / total
