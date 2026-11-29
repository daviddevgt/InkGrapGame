extends SceneTree
## Capturas de teléfono para la tienda: el juego en modo táctil a 1920 x 1080, en plena
## jugada. Necesita una pantalla de ese tamaño.
##   xvfb-run -s "-screen 0 1920x1080x24" godot --path . -s tools/store_assets.gd -- CARPETA

## Archivo, página, tramo y qué momento de la solución se captura.
const SHOTS := [["telefono-1-arco", "r2-01", 1, "tensa"], ["telefono-2-faroles", "r6-01", 0, "vuela"],
	["telefono-3-corriente", "r1-01", 0, "corre"], ["telefono-4-bambu", "r4-01", 1, "tensa"],
	["telefono-5-luna", "r7-01", 0, "vuela"], ["telefono-6-garganta", "r3-01", 0, "corre"]]

func _init() -> void:
	_run()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var main = load("res://app/main.tscn").instantiate()
	main.touch = true
	main.save_path = "user://tienda_progreso.json"
	main.settings_path = "user://tienda_opciones.json"
	main.records_path = "user://tienda_registros"
	Storage.remove(main.save_path)
	Storage.remove(main.settings_path)
	root.add_child(main)
	await process_frame
	root.size = Vector2i(1920, 1080)
	main.settings.values.records = false
	for page in main.order:
		main.save.entry(page).completed = true
	await create_timer(4.0).timeout
	await save(out, "telefono-7-titulo")
	for spec in SHOTS:
		var id: String = spec[1]
		var segment: int = spec[2]
		main.save.entry(id).segment = 0
		main.play(main.order.find(id), false)
		var game: GameScreen = main.game
		game.view.skip_intro()
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
		game.sim.start_segment(segment)
		game.input_provider = func(_s): return [false, Vector2.ZERO]
		game.restart()
		game.view.camera.snap(game.sim.pos, game.sim.target)
		await create_timer(1.6).timeout
		var queue: Array = data.segments[segment].duplicate()
		game.restart()
		game.input_provider = func(_s):
			if queue.is_empty():
				return [false, Vector2.ZERO]
			var v: Array = queue.pop_front()
			return [v[0], Vector2(v[1], v[2])]
		var seen := 0
		var guard := 0
		while not queue.is_empty() and not game.sim.is_over() and game.sim.segment == segment and guard < 3000:
			await physics_frame
			guard += 1
			var wanted: bool = false
			match spec[3]:
				"tensa": wanted = game.sim.state == Sim.State.ANCHORED and game.sim.pull.length() > 110.0
				"vuela": wanted = game.sim.state == Sim.State.FLYING and game.sim.launches + game.sim.releases > 0
				"corre": wanted = game.sim.state == Sim.State.RIDING and absf(game.sim.speed) > 150.0
			if wanted:
				seen += 1
				if spec[3] == "tensa":
					# Se mantiene el tirón para fotografiar el arco: anclada, el tiempo no corre.
					var hold := [true, game.view.pointer]
					game.input_provider = func(_s): return hold
					await create_timer(0.5).timeout
					break
				if seen >= 14:
					break
		await save(out, spec[0])
		print(spec[0], " ", seen)
	Storage.remove(main.save_path)
	Storage.remove(main.settings_path)
	main.audio.shutdown()
	await create_timer(0.3).timeout
	quit()

func save(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
