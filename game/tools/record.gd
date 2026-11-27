extends SceneTree
## Graba el juego real recorriendo la travesía con la solución guardada.
##   godot --path . --write-movie SALIDA.avi --fixed-fps 60 -s tools/record.gd -- [--solo=Efectos] [--marks=archivo]
## Recorre: menú, página, una caída, una pausa, los cinco tramos y el resultado.

var main
var solo := ""
var marks_path := ""
var marks: Array = []
var heard := {}

func _init() -> void:
	_run()

func wait(seconds: float) -> void:
	for i in int(seconds * 120):
		await physics_frame

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="): solo = a.get_slice("=", 1)
		if a.begins_with("--marks="): marks_path = a.get_slice("=", 1)
	for file in ["user://grabacion_progreso.json", "user://grabacion_opciones.json"]:
		Storage.remove(file)
	main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://grabacion_progreso.json"
	main.settings_path = "user://grabacion_opciones.json"
	main.records_path = "user://grabacion_registros"
	root.add_child(main)
	await process_frame
	if solo != "":
		for key in ["volume", "music", "ambience"]:
			if Settings.BUSES[key] != solo:
				main.settings.set_value(key, 0.0)
	var start := Engine.get_physics_frames()
	# Marca el instante en que arranca cada sonido.
	physics_frame.connect(func():
		for id in main.audio.played:
			if main.audio.played[id] > heard.get(id, 0):
				marks.append([float(Engine.get_physics_frames() - start) / 120.0, id])
				heard[id] = main.audio.played[id])
	await wait(14.0)
	main.play(main.order.find("c2-01"), false)
	await wait(6.0)
	var game: GameScreen = main.game
	game.view.skip_intro()
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/c2-01.json"))
	var queue: Array = []
	game.input_provider = func(_sim):
		if queue.is_empty():
			return [false, Vector2.ZERO]
		var v: Array = queue.pop_front()
		return [v[0], Vector2(v[1], v[2])]
	game.restart()
	# Una caída: pulsar y soltar enseguida.
	for i in 12:
		queue.append([i > 0, 640.0, 400.0])
	await wait(4.0)
	# Una pausa de tres segundos.
	main.game.abandon()
	main.show_screen("paused")
	await wait(3.0)
	main.resume()
	await wait(1.0)
	for index in data.segments.size():
		queue.assign(data.segments[index])
		var guard := 0
		while game.sim.segment == index and not game.sim.is_over() and guard < 3000:
			await physics_frame
			guard += 1
		queue.clear()
		print("tramo %d: %s" % [index + 1, "superado" if game.sim.segment > index or game.sim.state == Sim.State.SUCCESS else "NO"])
		if game.sim.state != Sim.State.SUCCESS:
			await wait(5.0)
	var guard := 0
	while not game.sim.is_over() and guard < 600:
		await physics_frame
		guard += 1
	await wait(10.0)
	if marks_path != "":
		FileAccess.open(marks_path, FileAccess.WRITE).store_string(JSON.stringify(marks))
	print("sonidos: ", main.audio.played)
	main.audio.shutdown()
	await wait(0.5)
	quit()
