extends SceneTree
## Construye un recorrido a partir de su receta (tools/recetas/ID.json), tramo a tramo.
##   godot --headless --path . -s tools/forge.gd -- ID [--seed=n] [--keep=k]
## Cada tramo se coloca desde el sello anterior: se proponen trazos según su tipo, se
## sigue la ruta propuesta con la simulación, el sello se pone donde llegan más intentos
## y las manchas, donde no estorban a la solución. Al añadir un tramo se repiten todas
## las soluciones anteriores. Escribe content/pages/ID.json y tests/solutions/ID.json.
## Lo que construye lo examina después probe.gd; ninguna cifra mide diversión.

const AREA := Vector2(16000, 6000)
const START := Vector2(7600, 3600)
const AWAY := Vector2(-99999, -99999)
const MIN_PX := 4.0
const MIN_MS := 66.0
const TRIES := 36            # candidatos por tramo antes de deshacer el anterior

var marker := ""          # si otro proceso ya terminó esta página, no se pisa
var rng := RandomNumberGenerator.new()
var strokes: Array = []      # trazos ya colocados (formato de Sim)
var why := {}
var debug := false
var next_spec := {}
var next_dir := 1.0        # hacia dónde seguirá el recorrido: allí debe quedar sitio
var done: Array = []         # tramos: {"spawn","goal","radius","floor","mode","own","req","hazards","inputs","paths","hint"}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0]
	var seed_value := 1
	for a in args:
		if a.begins_with("--seed="): seed_value = a.get_slice("=", 1).to_int()
		if a == "--debug": debug = true
		if a.begins_with("--done="): marker = a.get_slice("=", 1)
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/recetas/%s.json" % id))
	rng.seed = hash(id) + seed_value * 7919
	var specs: Array = recipe.segments
	var undone := 0
	while done.size() < specs.size():
		if marker != "" and DirAccess.dir_exists_absolute(marker):
			quit()
			return
		var k := done.size()
		var built := false
		for t in TRIES:
			next_spec = specs[k + 1] if k + 1 < specs.size() else {}
			next_dir = specs[k + 1].dir if k + 1 < specs.size() else specs[k].dir
			# Si el reto previsto no cabe, se prueba otro de los del recorrido.
			var spec: Dictionary = specs[k]
			# Medir la fuerza es caro de comprobar: se desiste antes.
			if t >= (4 if spec.kind == "fuerza" else TRIES / 3):
				var spare: Dictionary = recipe.pool[rng.randi() % recipe.pool.size()]
				spec = spare.merged({"dir": specs[k].dir if t % 3 else -specs[k].dir, "hard": specs[k].hard})
			if _segment(spec):
				built = true
				print("%s tramo %d (%s) al intento %d" % [id, k + 1, spec.kind, t + 1])
				break
		if built:
			why = {}
			continue
		print("  fallos en %d (%s): %s" % [k + 1, specs[k].kind, why])
		why = {}
		undone += 1
		if undone > 40 or k == 0 and undone > 5:
			print("%s: sin construir el tramo %d (%s)" % [id, k + 1, specs[k].kind])
			quit(1)
			return
		# Un callejón: se deshacen uno o dos tramos.
		for i in mini(1 if undone % 3 else 2, done.size()):
			var last: Dictionary = done.pop_back()
			strokes.resize(strokes.size() - last.own.size())
		print("%s: se rehace desde el tramo %d" % [id, done.size() + 1])
	# Crear la carpeta es atómico: solo escribe el primero en llegar.
	if marker == "" or DirAccess.make_dir_absolute(marker) == OK:
		_write(id, recipe)
	quit()

# ------------------------------------------------------------ trazos

func f(a: float, b: float) -> float:
	return rng.randf_range(a, b)

## Curva de a a b que se comba `sag` hacia abajo (negativo: hacia arriba).
func curve(a: Vector2, b: Vector2, sag: float, w: Array, motif := "repisa", extra := {}) -> Dictionary:
	var down := Vector2(0, sag * 1.33)
	var d := {"ctrl": [a, a.lerp(b, 0.3) + down, a.lerp(b, 0.7) + down, b], "w": w, "dry": [], "tome": false, "motif": motif}
	d.merge(extra, true)
	return d

## Repisa centrada en c.
func ledge(c: Vector2, length: float, sag: float, w := 28.0, extra := {}) -> Dictionary:
	var half := Vector2(length * 0.5, 0)
	return curve(c - half + Vector2(0, f(-18, 18)), c + half + Vector2(0, f(-18, 18)), sag,
		[w - 4.0, minf(w + 2.0, 30.0), w - 4.0], "repisa", extra)

## Cuenco o rampa de Corriente: baja desde a en la dirección d y sale levantando.
func slide(a: Vector2, d: float, length: float, drop: float, sag: float, w: float, extra := {}) -> Dictionary:
	return curve(a, a + Vector2(d * length, drop), sag, [w, w, w], extra.get("motif", "rama"), extra)

## Propuesta de un tramo: trazos nuevos y la ruta que se quiere que se siga.
## route: [[trazo local, "A" tensar | "R" soltar]].
func propose(kind: String, p: Vector2, d: float, hard: float) -> Dictionary:
	var short := lerpf(1.0, 0.78, hard)     # los trazos se acortan con la dificultad
	var first := p + Vector2(d * f(-20, 70), f(130, 200))
	match kind:
		"salto":
			return {"strokes": [ledge(first, f(300, 380) * short, f(40, 70))], "route": [[0, "A"]],
				"rise": f(40, 130), "reach": 260.0}
		"escalera":
			var second := first + Vector2(d * f(330, 470), -f(70, 190))
			return {"strokes": [ledge(first, f(300, 360) * short, f(45, 70)), ledge(second, f(270, 340) * short, f(35, 65))],
				"route": [[0, "A"], [1, "A"]], "rise": f(120, 260), "reach": 560.0, "need": 2}
		"triple":
			var b := first + Vector2(d * f(310, 430), -f(90, 180))
			var c := b + Vector2(d * f(280, 420), -f(90, 190))
			return {"strokes": [ledge(first, f(290, 340) * short, f(40, 65)), ledge(b, f(250, 310) * short, f(30, 60)),
				ledge(c, f(250, 310) * short, f(30, 60))], "route": [[0, "A"], [1, "A"], [2, "A"]],
				"rise": f(300, 440), "reach": 800.0, "need": 3}
		"fuerza":
			return {"strokes": [ledge(first, f(260, 320) * short, f(40, 60))], "route": [[0, "A"]],
				"rise": f(-60, 110), "reach": 220.0, "force": true}
		"grosor":
			# De fino a grueso: solo la parte gruesa alcanza.
			var a := p + Vector2(-d * f(20, 80), f(110, 170))
			var b := a + Vector2(d * f(520, 660), f(100, 190))
			return {"strokes": [curve(a, b, f(50, 90), [7.0, 11.0, 30.0])], "route": [[0, "A"]],
				"rise": f(80, 240), "reach": 520.0, "ride": true}
		"chimenea":
			var gap := f(270, 340)
			var height := f(660, 780)
			var base := first + Vector2(d * f(220, 300), f(40, 100))
			var left := base.x - gap * 0.5
			var right := base.x + gap * 0.5
			var near := left if d > 0.0 else right
			var far := right if d > 0.0 else left
			var out := [ledge(first, f(270, 320), f(40, 60)),
				curve(Vector2(far, base.y - height), Vector2(far, base.y + 40), 0.0, [27.0, 30.0, 27.0], "pared"),
				curve(Vector2(near, base.y - height + 220), Vector2(near, base.y - 200), 0.0, [27.0, 30.0, 27.0], "pared")]
			for i in [1, 2]:
				var bow := f(25, 45) * (1.0 if out[i].ctrl[0].x > base.x else -1.0)
				out[i].ctrl[1].x += bow
				out[i].ctrl[2].x += bow
			return {"strokes": out, "route": [[0, "A"], [1, "A"], [2, "A"], [1, "A"]],
				"rise": f(520, 680), "reach": 320.0, "need": 3}
		"alero":
			var roof := first + Vector2(d * f(260, 380), -f(260, 340))
			return {"strokes": [ledge(first, f(300, 350), f(45, 65)),
				curve(roof + Vector2(-d * 170, 50), roof + Vector2(d * 170, 50), -f(50, 70), [22.0, 28.0, 22.0], "alero")],
				"route": [[0, "A"], [1, "A"]], "rise": f(-40, 140), "reach": 620.0, "need": 2}
		"remate":
			var a := p + Vector2(-d * f(60, 120), f(120, 180))
			var b := a + Vector2(d * f(360, 440), f(40, 110))
			var c := b + Vector2(d * f(300, 420), -f(120, 220))
			return {"strokes": [curve(a, b, f(80, 120), [14.0, 22.0, 28.0], "repisa", {"tome": true}),
				ledge(c, f(270, 330), f(35, 60))], "route": [[0, "A"], [1, "A"]],
				"rise": f(120, 300), "reach": 700.0, "need": 2}
		"tobogan":
			var a := p + Vector2(-d * f(10, 70), f(110, 170))
			return {"strokes": [slide(a, d, f(420, 540), f(60, 170), f(110, 190), f(16, 26))], "route": [[0, "R"]],
				"rise": -f(40, 220), "reach": 560.0, "mode": "corriente"}
		"cadena":
			var a := p + Vector2(-d * f(10, 70), f(110, 170))
			var s0 := slide(a, d, f(340, 440), f(80, 160), f(100, 160), f(14, 22))
			var b: Vector2 = s0.ctrl[3] + Vector2(d * f(130, 240), f(60, 160))
			var s1 := slide(b, d, f(340, 440), f(70, 160), f(100, 160), f(14, 24))
			return {"strokes": [s0, s1], "route": [[0, "R"], [1, "R"]],
				"rise": -f(220, 420), "reach": 1080.0, "need": 2, "mode": "corriente"}
		"cascada":
			var a := p + Vector2(-d * f(30, 90), f(100, 150))
			var s0 := slide(a, d, f(300, 380), f(90, 150), f(90, 140), f(14, 22))
			var b: Vector2 = s0.ctrl[3] + Vector2(d * f(110, 200), f(60, 150))
			var s1 := slide(b, d, f(300, 380), f(90, 150), f(90, 140), f(14, 22))
			var c: Vector2 = s1.ctrl[3] + Vector2(d * f(110, 200), f(60, 150))
			var s2 := slide(c, d, f(300, 380), f(80, 140), f(90, 140), f(14, 22))
			return {"strokes": [s0, s1, s2], "route": [[0, "R"], [1, "R"], [2, "R"]],
				"rise": -f(480, 720), "reach": 1450.0, "need": 3, "mode": "corriente"}
		"seco":
			var a := p + Vector2(-d * f(40, 90), f(90, 140))
			var s0 := slide(a, d, f(560, 700), f(220, 320), f(170, 250), f(10, 16), {"dry": [[0.05, 0.95]]})
			return {"strokes": [s0], "route": [[0, "R"]], "rise": -f(90, 260), "reach": 960.0, "mode": "corriente"}
		"valle":
			# Recorrer el valle y tensar donde conviene.
			var a := p + Vector2(-d * f(60, 120), f(100, 150))
			var s0 := curve(a, a + Vector2(d * f(620, 740), f(0, 80)), f(120, 170), [14.0, 30.0, 18.0], "repisa")
			return {"strokes": [s0], "route": [[0, "A"]], "rise": f(10, 120), "reach": 460.0, "ride": true}
		"impulso":
			# Soltar hacia un segundo trazo y, desde él, tensar.
			var a := p + Vector2(-d * f(10, 70), f(110, 170))
			var s0 := slide(a, d, f(380, 480), f(80, 150), f(110, 160), f(14, 22))
			var b: Vector2 = s0.ctrl[3] + Vector2(d * f(250, 380), f(30, 130))
			return {"strokes": [s0, ledge(b, f(300, 370), f(50, 80), f(22, 30))], "route": [[0, "R"], [1, "A"]],
				"rise": f(60, 240), "reach": 960.0, "need": 2, "release": true}
		"vuelta":
			# Bajar soltando y disparar hacia atrás.
			var a := p + Vector2(-d * f(10, 70), f(110, 170))
			var s0 := slide(a, d, f(400, 500), f(110, 190), f(80, 140), f(14, 22))
			var b: Vector2 = s0.ctrl[3] + Vector2(d * f(240, 340), f(60, 140))
			return {"strokes": [s0, ledge(b, f(320, 380), f(55, 85))], "route": [[0, "R"], [1, "A"]],
				"rise": f(40, 200), "reach": 200.0, "need": 2, "release": true, "back": true}
		"disparo_tobogan":
			var b := first + Vector2(d * f(330, 450), -f(20, 130))
			var s1 := slide(b + Vector2(-d * 150, 0), d, f(380, 480), f(50, 140), f(110, 160), f(12, 20))
			return {"strokes": [ledge(first, f(300, 350), f(45, 65)), s1], "route": [[0, "A"], [1, "R"]],
				"rise": f(-220, 40), "reach": 860.0, "need": 2}
	push_error("tipo desconocido: " + kind)
	return {}

# ------------------------------------------------------------ colocación

static func samples(d: Dictionary, n := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c: Array = d.ctrl
	for i in n + 1:
		out.append((c[0] as Vector2).bezier_interpolate(c[1], c[2], c[3], float(i) / n))
	return out

static func gap_to(points: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for q in points:
		best = minf(best, p.distance_to(q))
	return best

func _clear(fresh: Array, p: Vector2) -> bool:
	for d in fresh:
		var pts := samples(d)
		for q in pts:
			if not Rect2(Vector2(500, 600), AREA - Vector2(1000, 900)).has_point(q):
				return false
		# La caída desde el sello llega al primer trazo sin estorbos.
		for old in strokes:
			var other := samples(old)
			for q in pts:
				if gap_to(other, q) < 76.0:
					return false
		for seg in done:
			# Un trazo nuevo no tapa un sello; los vuelos ya resueltos se repiten después.
			if gap_to(pts, seg.goal) < seg.radius + 45.0:
				return false
			for h in seg.hazards:
				if gap_to(pts, h[0]) < h[1] + 50.0:
					return false
		if gap_to(pts, p) < 70.0:
			return false
	return true

# ------------------------------------------------------------ tramo

func _level(fresh: Array, spawn: Vector2, goal: Vector2, radius: float, floor_y: float, mode: int, extra_hazards: Array) -> Dictionary:
	var all: Array = strokes + fresh
	var hazards: Array = []
	for seg in done:
		hazards.append_array(seg.hazards)
	hazards.append_array(extra_hazards)
	return {"strokes": all, "spawn": spawn, "target": goal, "target_radius": radius, "floor": floor_y,
		"hazards": hazards, "size": AREA, "rests": [], "mode": mode}

func _decision(kind: String, ride: bool, mode: int) -> Dictionary:
	var out := {"grab": 0 if rng.randf() < 0.85 else rng.randi_range(1, 50), "wait": 1,
		"drag": Vector2.ZERO, "kind": "release" if kind == "R" else "anchor"}
	if kind == "R":
		out.wait = rng.randi_range(4, 220)
	else:
		out.wait = rng.randi_range(20, 220) if ride else (rng.randi_range(1, 24) if rng.randf() < 0.5 else rng.randi_range(1, 120))
		var angle := rng.randf_range(0.05, PI - 0.05) if rng.randf() < 0.85 else rng.randf() * TAU
		var length := Sim.MAX_PULL if rng.randf() < 0.4 else rng.randf_range(70.0, Sim.MAX_PULL)
		out.drag = Vector2.from_angle(angle) * length
	return out

## Sigue la ruta propuesta. Devuelve [{"plan","inputs","path","pull"}] desde el último trazo.
func _follow(sim: Sim, prop: Dictionary, base: int, count: int) -> Array:
	var route: Array = prop.route
	var mode_ride: bool = prop.get("ride", false)
	var plans: Array = [[{"grab": 0}]]
	for i in route.size():
		var last := i == route.size() - 1
		var found: Array = []
		var tries := 2600 if last else 700
		var want := count if last else 14
		for t in tries:
			if plans.is_empty() or found.size() >= want:
				break
			var plan: Array = (plans[t % plans.size()] as Array).duplicate(true)
			plan[i] = _decision(route[i][1], mode_ride, sim.mode)
			plan[i].grab = plan[i].grab if i > 0 else 0
			var trace: Array = []
			var r := Planner.play(sim, plan, null, Planner.Style.ANY, trace, 1500, i + 1)
			var contacts: Array = []
			var leave := -1
			var next_contact := -1
			for e in sim.events:
				if e.tipo == "contacto":
					contacts.append(e.trazo - base)
					if contacts.size() == i + 2:
						next_contact = e.tick
				elif e.tipo in ["disparo", "suelta"] and contacts.size() == i + 1 and leave < 0:
					if (e.tipo == "disparo") == (route[i][1] == "A"):
						leave = e.tick
			if contacts.size() <= i or leave < 0:
				continue
			var right := true
			for k in i + 1:
				right = right and contacts[k] == route[k][0]
			if not right:
				continue
			if not last:
				if contacts.size() > i + 1 and contacts[i + 1] == route[i + 1][0]:
					var longer: Array = plan.slice(0, i + 1)
					longer.append({"grab": plan[i + 1].grab if plan.size() > i + 1 else 0})
					found.append(longer)
			else:
				# El vuelo tras la última decisión, hasta el siguiente contacto.
				var shift: int = trace.size() - sim.tick
				var path := PackedVector2Array()
				var end: int = next_contact if next_contact > 0 else sim.tick
				for k in range(leave + shift, mini(end + shift, trace.size())):
					path.append(trace[k])
				if path.size() < 14:
					continue
				var before := PackedVector2Array()
				for k in range(0, mini(leave + shift, trace.size()), 4):
					before.append(trace[k])
				found.append({"plan": plan.slice(0, i + 1), "inputs": r.inputs, "path": path, "before": before,
					"pull": (plan[i].drag as Vector2).length() if route[i][1] == "A" else 0.0})
		plans = found
	return plans

## Sello: la celda por la que pasan más vuelos distintos entre las que cumplen el reto.
func _goal_cells(prop: Dictionary, flights: Array, spawn: Vector2, fresh: Array, d: float, radius: float,
		idle: PackedVector2Array) -> Array:
	var cells := {}
	var last_pts := samples(fresh[prop.route[-1][0]])
	var anchor_x := spawn.x + d * float(prop.reach)
	for n in flights.size():
		var path: PackedVector2Array = flights[n].path
		for i in range(8, path.size(), 2):
			var c := Vector2i((path[i] / 44.0).round())
			if not cells.has(c):
				cells[c] = {}
			cells[c][n] = true
	var all: Array = strokes + fresh
	var out: Array = []
	for c in cells:
		if gap_to(idle, Vector2(c) * 44.0) < radius + 40.0:
			continue
		var at := Vector2(c) * 44.0
		var rise: float = spawn.y - at.y
		var want: float = prop.rise
		if debug:
			var key := "total"
			if (want > 0.0 and rise < want * 0.7): key = "bajo"
			elif (at.x - spawn.x) * d < float(prop.reach) * 0.6: key = "corto"
			elif gap_to(last_pts, at) < radius + 130.0: key = "cerca del trazo"
			why[key] = why.get(key, 0) + 1
		if want > 0.0 and rise < want * 0.7:
			continue
		if want <= 0.0 and absf(rise - want) > 300.0:
			continue
		var along: float = (at.x - spawn.x) * d
		if prop.get("back", false):
			if along > 330.0:
				continue
		elif along < float(prop.reach) * 0.6:
			continue
		if at.x < 600 or at.x > AREA.x - 600 or at.y < 700 or at.y > AREA.y - 600:
			continue
		if gap_to(last_pts, at) < radius + 130.0 or at.distance_to(spawn) < 330.0:
			continue
		var free := true
		for st in all:
			var pts := samples(st)
			free = free and gap_to(pts, at) > radius + 55.0
			# Debajo del sello cabe la caída hacia el tramo siguiente.
			for q in pts:
				var ahead: float = (q.x - at.x) * next_dir
				free = free and not (ahead > -140.0 and ahead < 520.0 and q.y > at.y + 20.0 and q.y < at.y + 320.0)
		for seg in done:
			free = free and at.distance_to(seg.goal) > 300.0
			for h in seg.hazards:
				free = free and at.distance_to(h[0]) > h[1] + radius + 120.0
		if not free:
			continue
		var score: float = cells[c].size() * (1.0 + 0.5 * rng.randf()) / (1.0 + absf(at.x - anchor_x) / 900.0)
		out.append({"at": at, "flights": cells[c].keys(), "score": score})
	out.sort_custom(func(a, b): return a.score > b.score)
	return out.slice(0, 5)

func _segment(spec: Dictionary) -> bool:
	var kind: String = spec.kind
	var d: float = spec.dir
	var hard: float = spec.get("hard", 0.3)
	var spawn: Vector2 = done[-1].goal if not done.is_empty() else START
	var prop := propose(kind, spawn, d, hard)
	var fresh: Array = prop.strokes
	if not _clear(fresh, spawn):
		return _no("sitio")
	var mode: int = Level.MODES[prop.get("mode", "combinado")]
	var lowest := spawn.y
	for st in fresh:
		for q in samples(st):
			lowest = maxf(lowest, q.y)
	var radius: float = roundf(lerpf(60.0, 42.0, hard))
	var level := _level(fresh, spawn, AWAY, radius, minf(lowest + 420.0, AREA.y), mode, [])
	var sim := Sim.new()
	sim.setup(mode, level)
	sim.single_segment = true
	var base := strokes.size()
	var flights := _follow(sim, prop, base, 150)
	if flights.size() < 6:
		return _no("vuelos")
	# Por donde pasa quien solo mantiene pulsado no va el sello.
	var idle := PackedVector2Array()
	Planner.play(sim, [], null, Planner.Style.ANY, idle, Search.LIMIT)
	var cells := _goal_cells(prop, flights, spawn, fresh, d, radius, idle)
	if cells.is_empty():
		return _no("sin sello")
	if prop.get("force", false):
		cells = cells.slice(0, 2)
	for cell in cells:
		var goal: Vector2 = cell.at
		var floor_y := minf(maxf(lowest, goal.y) + 330.0, AREA.y)
		level = _level(fresh, spawn, goal, radius, floor_y, mode, [])
		var passive := Search.make(level, 0)
		if Planner.play(passive, [], null, Planner.Style.ANY, [], Search.LIMIT).win:
			_no("pasiva")
			continue
		if not _fits_next(goal, radius, fresh, []):
			_no("sin sitio después")
			continue
		# Entre los vuelos que llegan, el que más holgura deja.
		var ids: Array = cell.flights.duplicate()
		ids.shuffle()
		if prop.get("force", false):
			ids = ids.filter(func(n): return flights[n].pull < 146.0)
		var best := {}
		var best_score := 0.0
		var checked := 0
		for n in ids:
			var play := Search.make(level, 0)
			var r := Planner.play(play, flights[n].plan, null, Planner.Style.ANY, [], Search.LIMIT)
			if not r.win:
				continue
			var win := Search._win(play, flights[n].plan, r)
			if win.route.size() != prop.route.size():
				continue
			var m := Search.tolerance(level, 0, win)
			checked += 1
			if m.px >= MIN_PX and m.ms >= MIN_MS:
				var score: float = minf(m.px, 12.0) / 4.0 + minf(m.ms, 400.0) / 100.0
				if score > best_score:
					best_score = score
					best = win
					best.flight = n
			if checked >= 12:
				break
		if best.is_empty():
			_no("holgura")
			continue
		# Atajos: nadie debería llegar tocando menos trazos de los propuestos.
		var need: int = prop.get("need", 1)
		if need > 1:
			var probe := Search.run(level, 0, {"plays": 700, "seed": rng.randi(), "want": 6})
			if probe.wins.any(func(w): return Search.distinct(w.route) < need):
				_no("atajo")
				continue
		var hazards := _blots(spec, prop, level, flights, best, spawn, goal, radius, fresh)
		if prop.get("force", false) and hazards.is_empty():
			_no("sin manchas")
			continue
		var final_level := _level(fresh, spawn, goal, radius, floor_y, mode, hazards)
		var solved := Search.make(final_level, 0)
		var again := Planner.play(solved, best.plan, null, Planner.Style.ANY, [], Search.LIMIT)
		if not again.win:
			_no("mancha estorba")
			continue
		if prop.get("force", false):
			var only := final_level.duplicate()
			only.strokes = fresh
			var full := Verify.rate(only, 0, 5, 160.0, 160.0, true, 1100)
			var measured := Verify.rate(only, 0, 5, 60.0, 145.0, true, 1100)
			if measured <= 0.0 or full > measured * 0.12:
				_no("fuerza")
				continue
		if not hazards.is_empty() and not _fits_next(goal, radius, fresh, hazards):
			_no("mancha en el paso")
			continue
		# Lo anterior sigue funcionando con lo nuevo puesto.
		var broken := false
		for seg in done:
			var old := _level(fresh, seg.spawn, seg.goal, seg.radius, seg.floor, seg.mode, hazards)
			broken = broken or not _replay(old, seg.inputs)
		if broken:
			_no("rompe lo anterior")
			continue
		var path := PackedVector2Array(flights[best.flight].before)
		path.append_array(flights[best.flight].path)
		var reach := path.size()
		for i in path.size():
			if path[i].distance_to(goal) <= radius + Sim.RADIUS:
				reach = i + 1
				break
		strokes.append_array(fresh)
		done.append({"kind": kind, "spawn": spawn, "goal": goal, "radius": radius, "floor": floor_y, "mode": mode,
			"own": range(base, base + fresh.size()), "hazards": hazards, "prop": prop,
			"inputs": best.inputs, "paths": [path.slice(0, reach)], "need": need, "hint": spec.hint})
		return true
	return false

func _no(reason: String) -> bool:
	why[reason] = why.get(reason, 0) + 1
	return false

## Desde este sello debe poder colocarse el tramo siguiente.
func _fits_next(goal: Vector2, radius: float, fresh: Array, hazards: Array) -> bool:
	if next_spec.is_empty():
		return true
	var count := strokes.size()
	strokes.append_array(fresh)
	done.append({"goal": goal, "radius": radius, "hazards": hazards})
	var fits := 0
	for i in 30:
		var prop := propose(next_spec.kind, goal, next_spec.dir, next_spec.get("hard", 0.3))
		if _clear(prop.strokes, goal):
			fits += 1
	done.pop_back()
	strokes.resize(count)
	return fits >= 2

static func _replay(level: Dictionary, inputs: Array) -> bool:
	var sim := Sim.new()
	sim.setup(level.mode, level)
	sim.single_segment = true
	for i in inputs:
		sim.step(i[0], i[1])
		if sim.is_over():
			break
	return sim.state == Sim.State.SUCCESS

## Manchas: lejos del vuelo propuesto, pero sobre los otros caminos hacia el sello.
func _blots(spec: Dictionary, prop: Dictionary, level: Dictionary, flights: Array, best: Dictionary,
		spawn: Vector2, goal: Vector2, radius: float, fresh: Array) -> Array:
	var force: bool = prop.get("force", false)
	var wanted: int = spec.get("blots", 3 if force else 0)
	if wanted == 0:
		return []
	var safe := PackedVector2Array(flights[best.flight].before)
	safe.append_array(flights[best.flight].path)
	# Vuelos que no conviene que lleguen: a tope si se exige medir; si no, los más lejanos.
	var rivals: Array = []
	if force:
		var sim := Search.make(level, 0)
		for i in 1100:
			var angle := rng.randf() * TAU
			var plan := [{"grab": 0, "kind": "anchor", "wait": rng.randi_range(1, 150),
				"drag": Vector2.from_angle(angle) * Sim.MAX_PULL}]
			var trace: Array = []
			if Planner.play(sim, plan, null, Planner.Style.ANY, trace, 700, 1).win:
				rivals.append(PackedVector2Array(trace))
	if rivals.size() < 8:
		for fl in flights:
			rivals.append(fl.path)
	var others: Array = strokes + fresh
	var shapes: Array = others.map(func(st): return samples(st))
	var candidates: Array = []
	for t in 700:
		var r := roundf(f(36, 78))
		var at: Vector2
		if t % 2 == 0 and not rivals.is_empty():
			var path: PackedVector2Array = rivals[rng.randi() % rivals.size()]
			at = path[rng.randi() % path.size()]
		else:
			var i := rng.randi_range(int(safe.size() * 0.35), safe.size() - 1)
			var along := safe[i] - safe[maxi(i - 3, 0)]
			at = safe[i] + along.orthogonal().normalized() * (r + Sim.RADIUS + f(34, 110)) * (1.0 if rng.randf() < 0.5 else -1.0)
		at = at.round()
		if gap_to(safe, at) < r + Sim.RADIUS + 30.0:
			continue
		if at.distance_to(goal) < r + radius + 50.0 or at.distance_to(spawn) < r + 190.0:
			continue
		if at.x < 450 or at.x > AREA.x - 450 or at.y < 550 or at.y > AREA.y - 350:
			continue
		if shapes.any(func(s): return gap_to(s, at) < r + 55.0):
			continue
		# La salida del sello queda libre para el tramo siguiente.
		var ahead := (at.x - goal.x) * next_dir
		if ahead > -220.0 - r and ahead < 520.0 + r and at.y > goal.y - r - 60.0 and at.y < goal.y + r + 380.0:
			continue
		var clean := true
		for seg in done:
			clean = clean and at.distance_to(seg.goal) > r + seg.radius + 60.0
			for path in seg.paths:
				clean = clean and gap_to(path, at) > r + Sim.RADIUS + 22.0
		if clean:
			candidates.append([at, r])
	var out: Array = []
	for n in wanted:
		var pick := []
		var killed: Array = []
		for c in candidates:
			if out.any(func(h): return h[0].distance_to(c[0]) < h[1] + c[1] + 90.0):
				continue
			var dies: Array = []
			for k in rivals.size():
				var path: PackedVector2Array = rivals[k]
				for i in range(0, path.size(), 2):
					if path[i].distance_squared_to(c[0]) <= pow(c[1] + Sim.RADIUS, 2):
						dies.append(k)
						break
					if path[i].distance_to(goal) <= radius:
						break
			if dies.size() > killed.size() or pick.is_empty():
				pick = c
				killed = dies
		if pick.is_empty():
			break
		out.append(pick)
		for k in range(killed.size() - 1, -1, -1):
			rivals.remove_at(killed[k])
	return out

# ------------------------------------------------------------ escritura

func _write(id: String, recipe: Dictionary) -> void:
	# Se recorta el mundo a lo usado, con aire alrededor.
	var used := Rect2(START, Vector2.ZERO)
	for st in strokes:
		for q in samples(st):
			used = used.expand(q)
	for seg in done:
		used = used.expand(seg.goal)
		for h in seg.hazards:
			used = used.expand(h[0] + Vector2.ONE * h[1]).expand(h[0] - Vector2.ONE * h[1])
	var shift := (Vector2(520, 560) - used.position).round()
	var size := (used.size + Vector2(1040, 1060)).max(Vector2(2200, 1500)).round()
	var pt := func(v: Vector2) -> Array: return [snappedf(v.x + shift.x, 0.01), snappedf(v.y + shift.y, 0.01)]
	var modes := {Sim.Mode.ARC: "arco", Sim.Mode.FLOW: "corriente", Sim.Mode.BOTH: "combinado"}
	var data := {"name": recipe.name, "hint": done[0].hint, "mode": "combinado",
		"composition": recipe.composition, "theme": recipe.theme, "verify": "busqueda", "size": [size.x, size.y],
		"spawn": pt.call(START), "rests": [], "strokes": [], "hazards": [], "art": [], "scenery": [], "views": [], "plates": []}
	for st in strokes:
		var item := {"curve": st.ctrl.map(pt), "width": st.w.map(func(w): return snappedf(w, 0.1)), "motif": st.motif}
		if st.tome:
			item["tome"] = true
		if not st.dry.is_empty():
			item["dry"] = st.dry
		data.strokes.append(item)
	for k in done.size():
		var seg: Dictionary = done[k]
		var prop: Dictionary = seg.prop
		var need := {"strokes": seg.need, "own": seg.own}
		for key in ["force", "ride", "release"]:
			if prop.get(key, false):
				need[key] = true
		var goal := {"pos": pt.call(seg.goal), "radius": seg.radius, "floor": minf(roundf(seg.floor + shift.y), size.y),
			"mode": modes[seg.mode]}
		if k < done.size() - 1:
			goal["require"] = need
			goal["hint"] = done[k + 1].hint
			data.rests.append(goal)
		else:
			data["target"] = goal
			data["require"] = need
		for h in seg.hazards:
			data.hazards.append({"pos": pt.call(h[0]), "radius": h[1]})
		var box := Rect2(seg.spawn, Vector2.ZERO).expand(seg.goal)
		for i in seg.own:
			for q in samples(strokes[i]):
				box = box.expand(q)
		box = box.grow(170.0)
		data.views.append({"preview": [roundf(box.position.x + shift.x), roundf(box.position.y + shift.y),
			roundf(box.size.x), roundf(box.size.y)], "zones": []})
	var parsed := Level.parse(data)
	if parsed.has("errors"):
		print("\n".join(parsed.errors))
		quit(1)
		return
	FileAccess.open(Level.file_of(id), FileAccess.WRITE).store_string(JSON.stringify(data, " ", false) + "\n")
	var solutions: Array = done.map(func(s): return s.inputs.map(func(i): return [i[0], i[1].x, i[1].y]))
	Verify.save(id, solutions)
	# La solución guardada debe recorrer la página escrita, entera.
	var sim := Sim.new()
	sim.setup(parsed.mode, parsed)
	for part in solutions:
		for i in part:
			sim.step(i[0], Vector2(i[1], i[2]))
	print("%s: escrita %dx%d, %d trazos, %d manchas; recorrido completo: %s (tramo %d)" % [id, size.x, size.y,
		strokes.size(), data.hazards.size(), sim.state == Sim.State.SUCCESS, sim.segment + 1])
