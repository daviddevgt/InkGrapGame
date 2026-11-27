extends SceneTree
## Busca soluciones con entradas aleatorias, con las tres mecánicas.
##   --mode=map     cobertura: dónde llega cada mecánica (para colocar objetivos)
##   --mode=check   cuántos intentos aleatorios alcanzan el objetivo de cada sala
## Opciones: --n=2000  --generic

const Sim := preload("res://scripts/sim.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Bot := preload("res://tests/bot.gd")

func _init() -> void:
	var mode := "check"
	var n := 2000
	var generic := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="): mode = a.get_slice("=", 1)
		if a.begins_with("--n="): n = int(a.get_slice("=", 1))
		if a == "--generic": generic = true
	var failed := false
	for r in Rooms.all().size():
		var room: Dictionary = Rooms.all()[r]
		var coverage: Array = []
		for m in 3:
			var cells := {}
			var wins := 0
			var chained := 0
			var rng := RandomNumberGenerator.new()
			rng.seed = 1000 * r + m + 1
			var sim = Sim.new()
			sim.setup(m, room, generic)
			if mode == "map":
				sim.target = Vector2(-9999, -9999)
				sim.hazards = []
			for i in n:
				sim.reset()
				var mine := {}
				var bot = Bot.new(rng.randi())
				while sim.state != Sim.State.SUCCESS and sim.state != Sim.State.FAILED and sim.tick < 1200:
					var input: Array = bot.next(sim)
					sim.step(input[0], input[1])
					if mode == "map" and sim.touched >= 2 and sim.state == Sim.State.FLYING and sim.last_id >= 1:
						mine[Vector2i(sim.pos / 40.0)] = true
				for c in mine:
					cells[c] = cells.get(c, 0) + 1
				if sim.state == Sim.State.SUCCESS:
					wins += 1
					if sim.touched >= 2:
						chained += 1
			coverage.append(cells)
			if mode == "check":
				print("sala %d  mec %s  aciertos %d/%d (%.2f%%)  con 2+ trazos %d" % [r + 1, "ABC"[m], wins, n, 100.0 * wins / n, chained])
				if wins == 0:
					failed = true
		if mode == "map":
			var best: Array = []
			for c in coverage[0]:
				var lo: float = minf(coverage[0][c], minf(coverage[1].get(c, 0), coverage[2].get(c, 0))) / n
				var center := Vector2(c) * 40.0 + Vector2(20, 20)
				if lo > 0.0 and Sim.PAGE.grow(-60).has_point(center):
					best.append([lo, center, coverage[0][c], coverage[1][c], coverage[2][c]])
			best.sort_custom(func(a, b): return a[0] > b[0])
			print("sala ", r + 1, " celdas comunes: ", best.size())
			for b in best:
				# Solo celdas en el aire: lejos de cualquier trazo.
				var probe = Sim.new()
				probe.setup(0, room, generic)
				var clear := INF
				for st in probe.strokes:
					clear = minf(clear, st.closest(b[1])[0])
				if clear > 70.0 and ((b[1].x > 800) if r == 0 else (b[1].x < 500)):
					print("  ", b[1], " A=", b[2], " B=", b[3], " C=", b[4])
	quit(1 if failed else 0)
