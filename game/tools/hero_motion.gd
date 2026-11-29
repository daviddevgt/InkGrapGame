extends SceneTree
## Fotogramas del protagonista en movimiento, recortados alrededor de él mientras se
## reproduce la solución guardada. Necesita pantalla.
##   -s tools/hero_motion.gd -- ID CARPETA [TRAMOS]

const EVERY := 5       # pasos de física entre fotogramas
const CROP := 112

func _init() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var id: String = args[0]
	var out: String = args[1]
	var count := int(args[2]) if args.size() > 2 else 2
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
	main.play(main.order.find(id))
	var game: GameScreen = main.game
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
	var frame := 0
	for segment in mini(count, data.segments.size()):
		game.view.skip_intro()
		var queue: Array = data.segments[segment].duplicate()
		game.restart()
		game.input_provider = func(_s):
			if queue.is_empty():
				return [false, Vector2.ZERO]
			var v: Array = queue.pop_front()
			return [v[0], Vector2(v[1], v[2])]
		var tick := 0
		var last := -1
		while game.sim.segment == segment and not game.sim.is_over() and not queue.is_empty():
			await physics_frame
			tick += 1
			if tick % EVERY == 0 or game.sim.state != last:
				last = game.sim.state
				await RenderingServer.frame_post_draw
				var at: Vector2 = game.view.transform * game.view.drop_position()
				var img := root.get_texture().get_image()
				var area := Rect2i(Vector2i(at) - Vector2i.ONE * (CROP / 2), Vector2i.ONE * CROP)
				img.get_region(area).save_png(out.path_join("%04d_%d.png" % [frame, game.sim.state]))
				frame += 1
		for k in 4:
			await physics_frame
	print("fotogramas: ", frame)
	Storage.remove(main.save_path)
	main.audio.shutdown()
	await create_timer(0.3).timeout
	quit()
