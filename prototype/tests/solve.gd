extends SceneTree
## Con jugadores al azar: qué modo puede resolver cada sala y con qué acciones.
##   --n=20000   intentos por caso     --generic   prueba del reemplazo
## Sale con código 1 si una sala deja de cumplir su propósito (solo sin --generic).

const Sim := preload("res://scripts/sim.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Bot := preload("res://tests/bot.gd")

func _init() -> void:
	var n := 20000
	var generic := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.get_slice("=", 1))
		if a == "--generic": generic = true
	var rate := []
	var mixed := []
	for r in Rooms.all().size():
		var row := []
		for m in 3:
			var wins := 0
			var kinds := [0, 0, 0]   # solo arco, solo corriente, ambas
			var shortcut := 0
			var rng := RandomNumberGenerator.new()
			rng.seed = 1000 * r + m + 1
			var sim = Sim.new()
			sim.setup(m, Rooms.all()[r], generic)
			for i in n:
				sim.reset()
				var bot = Bot.new(rng.randi())
				while not sim.is_over() and sim.tick < 1200:
					var input: Array = bot.next(sim)
					sim.step(input[0], input[1])
				if sim.state == Sim.State.SUCCESS:
					wins += 1
					if sim.touched < 2:
						shortcut += 1
					if sim.launches > 0 and sim.releases > 0:
						kinds[2] += 1
					elif sim.launches > 0:
						kinds[0] += 1
					else:
						kinds[1] += 1
			row.append(100.0 * wins / n)
			var detail := ""
			if m == 2:
				mixed.append(100.0 * kinds[2] / n)
				detail = "  solo arco %d, solo corriente %d, ambas %d" % kinds
			print("sala %d  %-10s %6.2f%%  con un solo trazo %d%s" % [r + 1, ["Arco", "Corriente", "Combinado"][m], row[m], shortcut, detail])
		rate.append(row)
	var failed := false
	if not generic:
		var rules := {
			"sala 1 la resuelve Corriente y apenas Arco": rate[0][1] > 1.0 and rate[0][0] < rate[0][1] * 0.25,
			"sala 2 la resuelve Arco y apenas Corriente": rate[1][0] > 1.0 and rate[1][1] < rate[1][0] * 0.25,
			"sala 3 premia combinar": mixed[2] > 1.0 and maxf(rate[2][0], rate[2][1]) < mixed[2] * 0.4,
			"sala 4 admite los tres modos": minf(rate[3][0], minf(rate[3][1], rate[3][2])) > 0.5,
		}
		for name in rules:
			print(("ok    " if rules[name] else "FALLO ") + name)
			failed = failed or not rules[name]
	quit(1 if failed else 0)
