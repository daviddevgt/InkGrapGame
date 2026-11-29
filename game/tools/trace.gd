extends SceneTree
## Huella de la simulación: repite las soluciones guardadas y resume posición, velocidad y
## estado de cada paso. Dos versiones con la misma huella se comportan igual.
##   -s tools/trace.gd -- [--events] [--game]
## --game repite además cada solución dentro del juego, con la vista animando encima
## (necesita pantalla), y exige la misma huella.

func _init() -> void:
	_run()

func _run() -> void:
	var events := "--events" in OS.get_cmdline_user_args()
	var in_game := "--game" in OS.get_cmdline_user_args()
	var all := PackedStringArray()
	var headless := {}
	for id in Level.order():
		var level := Level.load_level(id)
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
		var sim := Sim.new()
		sim.setup(level.mode, level)
		var lines := PackedStringArray()
		var ticks := 0
		for index in data.segments.size():
			sim.start_segment(index)
			var seen := 0
			for v in data.segments[index]:
				sim.step(v[0], Vector2(v[1], v[2]))
				lines.append(_line(sim))
				ticks += 1
				if events:
					while seen < sim.events.size():
						print(id, " t", index, " ", ticks, " ", sim.events[seen])
						seen += 1
				if sim.segment != index or sim.is_over():
					break
		headless[id] = "\n".join(lines).sha256_text()
		all.append(headless[id])
		print("%s  pasos %5d  huella %s" % [id, ticks, headless[id].left(16)])
	print("total ", "\n".join(all).sha256_text())
	var failures := 0
	if in_game:
		failures = await _in_game(headless)
	quit(1 if failures > 0 else 0)

static func _line(sim: Sim) -> String:
	return "%d %d %.9f %.9f %.9f %.9f" % [sim.segment, sim.state, sim.pos.x, sim.pos.y, sim.vel.x, sim.vel.y]

func _in_game(expected: Dictionary) -> int:
	var main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://prueba_huella_progreso.json"
	main.settings_path = "user://prueba_huella_opciones.json"
	main.records_path = "user://prueba_huella_registros"
	Storage.remove(main.save_path)
	root.add_child(main)
	await process_frame
	main.settings.values.records = false
	for page in main.order:
		main.save.entry(page).completed = true
	var failures := 0
	for id in main.order:
		main.play(main.order.find(id), false)
		await process_frame
		var game: GameScreen = main.game
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
		var lines := PackedStringArray()
		for index in data.segments.size():
			game.view.skip_intro()
			game.input_provider = func(_s): return [false, Vector2.ZERO]
			await physics_frame
			var queue: Array = data.segments[index].duplicate()
			game.sim.start_segment(index)
			game.restart()
			var asked := [false]
			game.input_provider = func(_s):
				if queue.is_empty():
					return [false, Vector2.ZERO]
				asked[0] = true
				var v: Array = queue.pop_front()
				return [v[0], Vector2(v[1], v[2])]
			# physics_frame llega antes del paso: se lee el resultado del anterior.
			while true:
				await physics_frame
				if asked[0]:
					lines.append(_line(game.sim))
					asked[0] = false
					if game.sim.segment != index or game.sim.is_over():
						break
				if queue.is_empty() and not asked[0]:
					break
		var got := "\n".join(lines).sha256_text()
		var ok: bool = got == expected[id]
		print("%s  en el juego %s  %s" % [id, got.left(16), "igual" if ok else "DISTINTA"])
		if not ok:
			failures += 1
	Storage.remove(main.save_path)
	main.audio.shutdown()
	await create_timer(0.3).timeout
	return failures
