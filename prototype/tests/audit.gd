extends SceneTree
## Auditoría: saltos al contacto, colisiones perdidas y tolerancia a errores de la última decisión.
##   godot --headless --path . -s tests/audit.gd
const Sim := preload("res://scripts/sim.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Bot := preload("res://tests/bot.gd")

func pct(a: Array, q: float) -> float:
	if a.is_empty(): return 0.0
	a.sort()
	return a[int((a.size() - 1) * q)]

func run(sim, inputs: Array) -> Dictionary:
	sim.reset()
	var releases: Array = []
	var anchors: Array = []
	var i := 0
	while not sim.is_over() and i < inputs.size() + 600:
		var input: Array = inputs[mini(i, inputs.size() - 1)]
		var out: int = sim.launches + sim.releases
		var state: int = sim.state
		sim.step(input[0], input[1])
		if sim.launches + sim.releases > out:
			var kind := ""
			for e in sim.events:
				if e.tipo in ["suelta", "disparo", "extremo"]:
					kind = e.tipo
			releases.append([i, kind])
		if sim.state == Sim.State.ANCHORED and state == Sim.State.RIDING:
			anchors.append(i)
		i += 1
	return {"win": sim.state == Sim.State.SUCCESS, "rel": releases, "anc": anchors}

## Adelanta (d<0) o retrasa (d>0) un único cambio de entrada en el índice i.
func shift(inputs: Array, i: int, d: int) -> Array:
	var out := inputs.duplicate()
	if d > 0:
		for k in range(i, mini(i + d, out.size())):
			out[k] = inputs[i - 1]
		while out.size() < i + d:
			out.append(inputs[i - 1])
			
	else:
		for k in range(maxi(i + d, 1), i):
			out[k] = inputs[i]
	return out

## Ventana contigua alrededor de la solución, en ms (tope +-100 ms).
func window(sim, inputs: Array, i: int) -> float:
	var width := 1
	for dir in [-1, 1]:
		for k in range(1, 13):
			if not run(sim, shift(inputs, i, dir * k)).win:
				break
			width += 1
	return width * 1000.0 / 120.0

func _init() -> void:
	for m in 3:
		var snaps: Array = []
		var speeds: Array = []
		var contacts := 0
		var missed := 0
		var launches := 0
		var recross := 0
		var wins: Array = []
		for r in 4:
			var sim = Sim.new()
			sim.setup(m, Rooms.all()[r])
			for k in 5000:
				sim.reset()
				var bot = Bot.new(k * 11 + m + r * 100000)
				var inputs: Array = []
				var own := -1
				var crossed := false
				while not sim.is_over() and sim.tick < 1200:
					var input: Array = bot.next(sim)
					inputs.append(input.duplicate())
					var before: Vector2 = sim.pos
					var vel: Vector2 = sim.vel
					var state: int = sim.state
					var touched: int = sim.touched
					var n_launch: int = sim.launches
					sim.step(input[0], input[1])
					speeds.append(sim.vel.length())
					if sim.touched > touched:
						contacts += 1
						var predicted: Vector2 = before + (vel + Vector2(0, Sim.GRAVITY * Sim.DT)) * Sim.DT
						snaps.append(sim.pos.distance_to(predicted))
					if sim.launches > n_launch:
						launches += 1
						own = sim.last_id
						crossed = false
					if sim.state == Sim.State.FLYING and state == Sim.State.FLYING:
						for i in sim.strokes.size():
							var seg: Vector2 = sim.pos - before
							var st = sim.strokes[i]
							if not st.bounds.grow(20).has_point(sim.pos): continue
							var crosses := false
							for j in st.points.size() - 1:
								if Geometry2D.segment_intersects_segment(before, sim.pos, st.points[j], st.points[j + 1]) != null:
									crosses = true
									break
							if crosses:
								if i == sim.last_id:
									if i == own and not crossed:
										recross += 1
										crossed = true
								elif input[0]:
									missed += 1
				if sim.state == Sim.State.SUCCESS and wins.size() < 100 * (r + 1):
					wins.append([r, inputs])
		print("== modo ", ["Arco", "Corriente", "Combinado"][m])
		print(" salto al contacto px: mediana %.1f p90 %.1f p99 %.1f max %.1f" % [pct(snaps, .5), pct(snaps, .9), pct(snaps, .99), pct(snaps, 1)])
		print(" velocidad px/s: p99 %.0f max %.0f ; cruces de trazo sin contacto con botón: %d de %d contactos" % [pct(speeds, .99), pct(speeds, 1), missed, contacts])
		if launches: print(" disparos que cruzan su propio trazo: %.1f%%" % (100.0 * recross / launches))
		var sims := {}
		for r in 4:
			sims[r] = Sim.new()
			sims[r].setup(m, Rooms.all()[r])
		var rel_w: Array = []
		var anc_w: Array = []
		var px_w := {1.0: [0, 0], 3.0: [0, 0], 6.0: [0, 0]}
		var valid := 0
		var exits := {}
		for w in wins:
			var res := run(sims[w[0]], w[1])
			if not res.win:
				continue
			valid += 1
			if valid > 160:
				break
			var inputs: Array = w[1]
			# Solo la última salida: es la que decide el acierto.
			var last_kind: String = res.rel[-1][1] if not res.rel.is_empty() else "ninguna"
			exits[last_kind] = exits.get(last_kind, 0) + 1
			if last_kind == "suelta":
				rel_w.append(window(sims[w[0]], inputs, res.rel[-1][0]))
			if not res.anc.is_empty():
				anc_w.append(window(sims[w[0]], inputs, res.anc[-1]))
			if last_kind == "disparo":
				var last: int = res.rel[-1][0]
				for px in px_w:
					for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
						var changed := inputs.duplicate(true)
						var k: int = last
						if changed[k][1] == Bot.HOME:
							continue
						while k > 0 and changed[k][1] != Bot.HOME:
							changed[k][1] += dir * px
							k -= 1
						px_w[px][1] += 1
						if run(sims[w[0]], changed).win:
							px_w[px][0] += 1
		print(" última salida en los aciertos: ", exits)
		if not rel_w.is_empty():
			print(" ventana para soltar (Corriente), ms (tope 208): n=%d p10 %.0f mediana %.0f p90 %.0f ; <=17 ms: %d%%" % [rel_w.size(), pct(rel_w, .1), pct(rel_w, .5), pct(rel_w, .9), 100 * rel_w.filter(func(x): return x <= 17.0).size() / rel_w.size()])
		if not anc_w.is_empty():
			print(" ventana para empezar a arrastrar (anclar), ms: n=%d p10 %.0f mediana %.0f p90 %.0f" % [anc_w.size(), pct(anc_w, .1), pct(anc_w, .5), pct(anc_w, .9)])
		for px in px_w:
			if px_w[px][1]:
				print(" tirón desviado %d px: sigue acertando %d%% (n=%d)" % [px, 100 * px_w[px][0] / px_w[px][1], px_w[px][1]])
	quit()
