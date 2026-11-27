extends SceneTree
## Comprueba que cada nivel se puede completar y guarda una repetición de la solución.
##   (sin opciones)  mide aciertos de un jugador al azar
##   --write         además guarda tests/solutions/<id>.json
##   --n=20000

const Bot := preload("res://tests/bot.gd")

func _init() -> void:
	var n := 20000
	var write := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.get_slice("=", 1))
		if a == "--write": write = true
	var failed := false
	for id in Level.order():
		var level := Level.load_level(id)
		if level.has("errors"):
			print(id, ": ", level.errors)
			failed = true
			continue
		var sim := Sim.new()
		sim.setup(level.mode, level)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var wins := 0
		var best: Array = []
		var best_score := -1
		for i in n:
			sim.reset()
			var bot = Bot.new(rng.randi())
			var inputs: Array = []
			while not sim.is_over() and sim.tick < 1200:
				var input: Array = bot.next(sim)
				inputs.append([input[0], input[1].x, input[1].y])
				sim.step(input[0], input[1])
			if sim.state == Sim.State.SUCCESS:
				wins += 1
				# Prefiere soluciones que usen varios trazos y, en combinado, ambas acciones.
				var score := sim.touched + (10 if sim.launches > 0 and sim.releases > 0 else 0)
				if score > best_score:
					best_score = score
					best = inputs
		print("%s: aciertos al azar %.2f%%" % [id, 100.0 * wins / n])
		if wins == 0:
			failed = true
		elif write:
			FileAccess.open("res://tests/solutions/%s.json" % id, FileAccess.WRITE).store_string(JSON.stringify(best, "", true, true))
	quit(1 if failed else 0)
