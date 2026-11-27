class_name Planner
extends RefCounted
## Jugador de pruebas. Un plan es una decisión por cada contacto:
## {"grab": pasos de vuelo antes de volver a agarrar, "kind": "release"|"anchor",
##  "wait": pasos desde el contacto, "drag": Vector2}.
## "grab" importa: sin agarrar se atraviesan trazos y se elige dónde caer.
## Permite buscar soluciones y medir cuánto margen tiene cada decisión.

const HOME := Vector2(640, 400)
const LIMIT := 1500
const MAX_WAIT := 300
const MAX_GRAB := 150

## INSTANT: Arco puro, ancla donde aterriza sin colocarse antes recorriendo.
enum Style { ANY, NO_ANCHOR, NO_RELEASE, INSTANT }

## Entradas de la solución guardada de una página, tramo tras tramo: [[agarre, x, y]].
static func solution(id: String) -> Array:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
	if data is Dictionary and data.get("segments") is Array:
		var out: Array = []
		for segment in data.segments:
			out.append_array(segment)
		return out
	return data if data is Array else []

## Ejecuta el plan; si faltan decisiones y rng no es nulo, las genera.
## Devuelve {"win", "plan", "inputs", "touched", "both", "closest"}.
static func play(sim: Sim, plan: Array, rng: RandomNumberGenerator = null, style := Style.ANY,
		path: Array = [], limit := LIMIT, max_contacts := 1000) -> Dictionary:
	sim.reset()
	var used: Array = plan.duplicate()
	var inputs: Array = []
	var contact := -1
	var since := 0
	var stroke := -1
	var held := false
	var mouse := HOME
	var flying := 0
	while not sim.is_over() and sim.moving < limit and inputs.size() < limit * 2 + 5 \
			and sim.touched <= max_contacts:
		match sim.state:
			Sim.State.WAITING:
				held = not held
				mouse = HOME
			Sim.State.FLYING:
				stroke = -1
				flying += 1
				var next := contact + 1
				if next >= used.size() and rng != null:
					used.append({"grab": 0 if rng.randf() < 0.6 else rng.randi_range(1, MAX_GRAB)})
				held = next >= used.size() or flying > used[next].grab
				mouse = HOME
			_:
				if sim.stroke_id != stroke:
					stroke = sim.stroke_id
					contact += 1
					since = 0
					flying = 0
					if rng != null:
						if contact >= used.size():
							used.append({"grab": 0})
						if not used[contact].has("kind"):
							used[contact] = used[contact].merged(_decide(sim, rng, style))
				since += 1
				held = true
				if contact < used.size() and used[contact].has("kind"):
					var d: Dictionary = used[contact]
					if sim.mode == Sim.Mode.ARC:
						mouse = sim.origin + d.drag
						held = since <= 3
					elif d.kind == "anchor" and sim.mode == Sim.Mode.BOTH:
						if since > d.wait:
							mouse = sim.origin + d.drag
							held = since <= d.wait + 3
					elif since > d.wait and d.wait >= 0:
						held = false
		inputs.append([held, mouse])
		sim.step(held, mouse)
		path.append(sim.pos)
	return {"win": sim.state == Sim.State.SUCCESS, "plan": used, "inputs": inputs,
		"touched": sim.touched, "both": sim.combined(),
		"closest": sim.closest_target}

static func _decide(sim: Sim, rng: RandomNumberGenerator, style: Style) -> Dictionary:
	var anchor := sim.mode == Sim.Mode.ARC
	if sim.mode == Sim.Mode.BOTH:
		anchor = style == Style.NO_RELEASE or style == Style.INSTANT or (style == Style.ANY and rng.randf() < 0.5)
	var drag := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(Sim.DEAD_ZONE + 4.0, Sim.MAX_PULL)
	if anchor:
		var after := 0 if style == Style.INSTANT else rng.randi_range(1, MAX_WAIT)
		return {"kind": "anchor", "wait": after, "drag": drag}
	# -1: no suelta; recorre hasta el final.
	var wait := -1 if rng.randf() < 0.1 else rng.randi_range(1, MAX_WAIT)
	return {"kind": "release", "wait": wait, "drag": drag}

## Margen de una solución: la decisión más estricta.
## Devuelve {"ms": ventana de tiempo, "px": tolerancia del tirón}.
static func margin(sim: Sim, plan: Array, contacts: int) -> Dictionary:
	var worst_ms := 1000.0
	var worst_px := 40.0
	for i in mini(contacts, plan.size()):
		var d: Dictionary = plan[i]
		if not d.has("kind"):
			continue
		if d.grab > 0:
			# Cuándo volver a agarrar también es una decisión de tiempo.
			var width := 1
			for direction in [-1, 1]:
				for k in range(1, 25):
					var changed := plan.duplicate(true)
					changed[i].grab = d.grab + direction * k
					if changed[i].grab < 0 or not play(sim, changed).win:
						break
					width += 1
			worst_ms = minf(worst_ms, width * 1000.0 * Sim.DT)
		var timed: bool = (sim.mode == Sim.Mode.FLOW or sim.mode == Sim.Mode.BOTH) and d.wait >= 1
		if timed:
			var width := 1
			for direction in [-1, 1]:
				for k in range(1, 25):
					var changed := plan.duplicate(true)
					changed[i].wait = d.wait + direction * k
					if changed[i].wait < 1 or not play(sim, changed).win:
						break
					width += 1
			worst_ms = minf(worst_ms, width * 1000.0 * Sim.DT)
		var aimed: bool = sim.mode == Sim.Mode.ARC or (sim.mode == Sim.Mode.BOTH and d.kind == "anchor")
		if aimed:
			var tolerance := 0.0
			for px in [1.0, 2.0, 3.0, 4.0, 6.0, 8.0, 12.0]:
				var all := true
				for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					var changed := plan.duplicate(true)
					changed[i].drag = d.drag + direction * px
					all = all and play(sim, changed).win
				if not all:
					break
				tolerance = px
			worst_px = minf(worst_px, tolerance)
	return {"ms": worst_ms, "px": worst_px}

## Analiza una página con jugadores al azar.
static func analyse(level: Dictionary, attempts := 6000, candidates := 40, seed_value := 1,
		segment := 0) -> Dictionary:
	var sim := Sim.new()
	sim.setup(level.mode, level)
	sim.single_segment = true
	sim.start_segment(segment)
	var goal: Dictionary = level.rests[segment] if segment < level.rests.size() else level
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var wins: Array = []
	var count := 0
	var shortcuts := 0
	var mixed := 0
	for i in attempts:
		var r := play(sim, [], rng)
		if r.win:
			count += 1
			if r.touched < goal.require_strokes:
				shortcuts += 1
			if r.both:
				mixed += 1
			if r.touched >= goal.require_strokes and (r.both or not goal.require_both) and wins.size() < candidates:
				wins.append(r)
	var out := {"rate": 100.0 * count / attempts, "shortcuts": shortcuts, "mixed": mixed,
		"wins": count, "best": {}, "ms": 0.0, "px": 0.0,
		"passive": play(sim, []).win}
	var best_score := -1.0
	for r in wins:
		var m := margin(sim, r.plan, r.touched)
		var score: float = minf(m.ms / 50.0, m.px / 3.0) + minf(m.ms, 300.0) * 0.001 + m.px * 0.001
		if score > best_score:
			best_score = score
			out.best = r
			out.ms = m.ms
			out.px = m.px
	return out
