extends SceneTree
## Capturas de un recorrido: presentación, cada tramo y la obra final. Necesita pantalla.
##   -s tools/shots.gd -- ID CARPETA

func _init() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0]
	var out: String = args[1]
	var main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://capturas_progreso.json"
	main.settings_path = "user://capturas_opciones.json"
	main.records_path = "user://capturas_registros"
	Storage.remove(main.save_path)
	root.add_child(main)
	await process_frame
	main.settings.values.records = false
	for page in main.order:
		main.save.entry(page).completed = true
	if not main.play(main.order.find(id)):
		push_error("No se pudo abrir " + id)
		quit(1)
		return
	var game: GameScreen = main.game
	for k in 8:
		await process_frame
	await create_timer(1.3).timeout
	await save(out, "intro")
	var level := Level.load_level(id)
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
	for segment in data.segments.size():
		game.view.skip_intro()
		game.input_provider = func(_s): return [false, Vector2.ZERO]
		await create_timer(1.4).timeout
		await save(out, "tramo%d_a_inicio" % (segment + 1))
		var queue: Array = data.segments[segment].duplicate()
		# La solución parte de un intento recién reiniciado.
		game.restart()
		game.input_provider = func(_s):
			if queue.is_empty():
				return [false, Vector2.ZERO]
			var v: Array = queue.pop_front()
			return [v[0], Vector2(v[1], v[2])]
		var shot := false
		var limit := Time.get_ticks_msec() + 40000
		while game.sim.segment == segment and not game.sim.is_over() and not queue.is_empty() and Time.get_ticks_msec() < limit:
			await physics_frame
			if not shot and game.sim.state == Sim.State.ANCHORED and game.sim.pull.length() > Sim.DEAD_ZONE:
				shot = true
				await save(out, "tramo%d_b_arco" % (segment + 1))
		await physics_frame
		await physics_frame
		print("tramo ", segment + 1, " -> ", game.sim.segment, " ", game.sim.cause)
	await create_timer(4.2).timeout
	await save(out, "final")
	main.show_screen("pages")
	await create_timer(0.3).timeout
	await save(out, "paginas")
	main.show_screen("title")
	await create_timer(0.3).timeout
	await save(out, "titulo")
	Storage.remove(main.save_path)
	main.audio.shutdown()
	await create_timer(0.3).timeout
	quit()

func save(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
