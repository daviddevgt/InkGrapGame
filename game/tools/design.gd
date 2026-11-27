extends SceneTree
## Propone dónde poner la meta de una página cumpliendo sus requisitos.
##   godot --headless --path . -s tools/design.gd -- ID [--segment=k] [--rate=1,8] [--area=x,y,w,h] [--n=8000]
## Descarta lo que se gana sin hacer nada, los atajos con menos trazos y, si la página
## exige combinar, lo que se consigue con una sola acción.

const CELL := 20.0

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0]
	var low := 1.0
	var high := 10.0
	var area := Rect2(70, 70, 1140, 660)
	var n := 8000
	var segment := 0
	for a in args:
		var v := a.get_slice("=", 1).split_floats(",")
		if a.begins_with("--rate="): low = v[0]; high = v[1]
		if a.begins_with("--area="): area = Rect2(v[0], v[1], v[2], v[3])
		if a.begins_with("--n="): n = int(v[0])
		if a.begins_with("--segment="): segment = int(v[0])
	var level := Level.load_level(id)
	if level.has("errors"):
		print("\n".join(level.errors))
		quit(1)
		return
	var goal: Dictionary = level.rests[segment] if segment < level.rests.size() else level
	var radius: float = goal.radius if goal.has("radius") else goal.target_radius
	if area == Rect2(70, 70, 1140, 660):
		area = Rect2(Vector2(70, 70), level.size - Vector2(140, 140))
	var reach: float = radius + Sim.RADIUS
	var sim := Sim.new()
	sim.setup(level.mode, level)
	sim.single_segment = true
	sim.goals[segment].pos = Vector2(-9999, -9999)
	sim.start_segment(segment)
	var passive: Array = []
	Planner.play(sim, [], null, Planner.Style.ANY, passive)
	var styles := [Planner.Style.ANY]
	if goal.require_both:
		styles.append_array([Planner.Style.NO_ANCHOR, Planner.Style.INSTANT])
	var tables: Array = []
	for style in styles:
		var rng := RandomNumberGenerator.new()
		rng.seed = 17 + style
		var cells := {}
		var amount := n if style == Planner.Style.ANY else n / 2
		for i in amount:
			var path: Array = []
			sim.reset()
			var r := {}
			r = Planner.play(sim, [], rng, style, path)
			var seen := {}
			for k in path.size():
				var p: Vector2 = path[k]
				if k % 2:
					continue
				for x in range(ceili((p.x - reach) / CELL), floori((p.x + reach) / CELL) + 1):
					for y in range(ceili((p.y - reach) / CELL), floori((p.y + reach) / CELL) + 1):
						var key := Vector2i(x, y)
						if not seen.has(key) and p.distance_squared_to(Vector2(key) * CELL) <= reach * reach:
							seen[key] = k
			# contactos hechos antes de llegar a cada celda
			var contacts: Array = []
			for e in sim.events:
				if e.tipo == "contacto":
					contacts.append(e.tick)
			for key in seen:
				var touched := contacts.filter(func(t): return t <= seen[key]).size()
				var v: Array = cells.get(key, [0, 0])
				v[0] += 1
				v[1] += 1 if touched < goal.require_strokes else 0
				cells[key] = v
		tables.append([cells, amount])
	var found: Array = []
	for key in tables[0][0]:
		var p: Vector2 = Vector2(key) * CELL
		var v: Array = tables[0][0][key]
		var rate: float = 100.0 * v[0] / tables[0][1]
		if not area.has_point(p) or rate < low or rate > high or v[1] > v[0] * 0.03:
			continue
		var clear := INF
		for st in sim.strokes:
			clear = minf(clear, st.closest(p)[0])
		if clear < reach + 36.0 or p.distance_to(sim.spawn) < 220.0:
			continue
		if passive.any(func(q): return q.distance_to(p) < reach + 25.0):
			continue
		if level.hazards.any(func(h): return h[0].distance_to(p) < h[1] + reach + 20.0):
			continue
		var pure := 0.0
		for t in range(1, tables.size()):
			pure = maxf(pure, 100.0 * tables[t][0].get(key, [0, 0])[0] / tables[t][1])
		if goal.require_both and pure > rate * 0.35:
			continue
		var score := minf(clear, 300.0) * 0.002 + minf(rate, high) / high - 2.0 * (pure / maxf(rate, 0.01))
		found.append([score, p, rate, pure, clear])
	found.sort_custom(func(a, b): return a[0] > b[0])
	print("%s: %d candidatas" % [id, found.size()])
	var shown: Array = []
	for f in found:
		if shown.all(func(q): return q.distance_to(f[1]) > 90.0):
			shown.append(f[1])
			print("  %s  azar %.2f%%  solo una acción %.2f%%  a %.0f px del trazo" % [f[1], f[2], f[3], f[4]])
		if shown.size() >= 7:
			break
	quit()
