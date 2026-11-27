extends SceneTree
## Comprueba cada página, tramo a tramo, y guarda una solución.
##   godot --headless --path . -s tools/check.gd [-- --write] [--only=ID] [--n=6000]
## Criterios: válida, tiene solución, no se gana sin decidir, sin atajos, margen suficiente;
## donde se declara combinar, ni Corriente sola ni Arco sin colocarse rinden; y donde se
## declara soltar, anclando casi no se llega.
## Son comprobaciones de programa: no dicen nada de diversión ni de dificultad humana.

const GUIDED_PLAYS := 14000   # presupuesto mínimo de la búsqueda guiada
const MIN_WINDOW_MS := 50.0
const MIN_TOLERANCE_PX := 3.0
const MAX_SHORTCUTS := 0.05
const MAX_PURE := 0.35        # aciertos de una sola acción frente a los de cualquier estilo
const MAX_WITHOUT_RELEASE := 0.1  # aciertos anclando frente a los de solo Corriente

func _init() -> void:
	var write := false
	var only := ""
	var n := 6000
	for a in OS.get_cmdline_user_args():
		if a == "--write": write = true
		if a.begins_with("--only="): only = a.get_slice("=", 1)
		if a.begins_with("--n="): n = int(a.get_slice("=", 1))
	var failed := false
	for id in Level.order():
		if only != "" and id != only:
			continue
		var level := Level.load_level(id)
		if level.has("errors"):
			print(id, ": ", "; ".join(level.errors))
			failed = true
			continue
		var solutions: Array = []
		var count: int = level.rests.size() + 1
		if level.verify == "busqueda":
			# Tramos largos: el jugador al azar casi no los resuelve.
			for segment in count:
				var r := Verify.segment(level, segment, maxi(n, GUIDED_PLAYS), hash(id) + segment)
				print(id, " ", r.report)
				failed = failed or not r.problems.is_empty()
				if r.solution != null:
					solutions.append(r.solution)
			if write and solutions.size() == count:
				Verify.save(id, solutions)
			continue
		for segment in count:
			var goal: Dictionary = level.rests[segment] if segment < level.rests.size() else level
			var attempts := n * (1 if count == 1 else 2)
			var r := Planner.analyse(level, attempts, 40, hash(id) + segment, segment)
			var problems := PackedStringArray()
			if r.passive:
				problems.append("se gana manteniendo pulsado")
			if r.best.is_empty():
				problems.append("sin solución que cumpla los requisitos")
			else:
				if r.ms < MIN_WINDOW_MS:
					problems.append("ventana de %.0f ms" % r.ms)
				if r.px < MIN_TOLERANCE_PX:
					problems.append("tolerancia de %.0f px" % r.px)
				solutions.append(r.best.inputs.map(func(i): return [i[0], i[1].x, i[1].y]))
			if r.wins > 0 and float(r.shortcuts) / r.wins > MAX_SHORTCUTS:
				problems.append("atajos: %d de %d" % [r.shortcuts, r.wins])
			var pure := ""
			if level.mode == Sim.Mode.BOTH and count > 1:
				var flow := _rate(level, segment, Planner.Style.NO_ANCHOR, attempts)
				var instant := _rate(level, segment, Planner.Style.INSTANT, attempts)
				pure = "  solo Corriente %.2f%%  Arco sin colocarse %.2f%%" % [flow, instant]
				var start: Vector2 = level.rests[segment - 1].pos if segment > 0 else level.spawn
				var target: Vector2 = goal.pos if goal.has("pos") else goal.target
				var radius: float = goal.radius if goal.has("radius") else goal.target_radius
				if target.y + radius + Sim.RADIUS < start.y:
					pure += "  [más alto que la salida]"
				if goal.require_both and maxf(flow, instant) > r.rate * MAX_PURE:
					problems.append("se resuelve sin combinar")
			if level.mode == Sim.Mode.BOTH and goal.get("require_release", false):
				var flow := _rate(level, segment, Planner.Style.NO_ANCHOR, attempts)
				var bow := _rate(level, segment, Planner.Style.NO_RELEASE, attempts)
				pure += "  [exige soltar: Arco %.2f%%]" % bow
				if bow > flow * MAX_WITHOUT_RELEASE:
					problems.append("se resuelve sin soltar")
			var margin := ""
			if not r.best.is_empty():
				margin = "  ventana %s  tolerancia %s" % [
					"—" if r.ms >= 1000 else "%.0f ms" % r.ms, "—" if r.px >= 40 else "%.0f px" % r.px]
			print("%s %s%s: azar %.2f%%%s%s%s" % ["ok   " if problems.is_empty() else "FALLO", id,
				"" if count == 1 else " tramo %d" % (segment + 1), r.rate, margin, pure,
				"" if problems.is_empty() else "  → " + ", ".join(problems)])
			failed = failed or not problems.is_empty()
		if write and solutions.size() == count:
			var file := FileAccess.open("res://tests/solutions/%s.json" % id, FileAccess.WRITE)
			file.store_string(JSON.stringify({"segments": solutions}, "", true, true))
	quit(1 if failed else 0)

func _rate(level: Dictionary, segment: int, style: Planner.Style, attempts: int) -> float:
	var sim := Sim.new()
	sim.setup(level.mode, level)
	sim.single_segment = true
	sim.start_segment(segment)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99 + segment + style * 31
	var wins := 0
	for i in attempts:
		if Planner.play(sim, [], rng, style).win:
			wins += 1
	return 100.0 * wins / attempts
