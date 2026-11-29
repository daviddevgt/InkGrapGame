extends SceneTree
## Dos capturas separadas 1,6 s de un rincón de cada recorrido, para revisar lo que
## se mueve en el paisaje. Necesita pantalla.
##   -s tools/ambient_shots.gd -- CARPETA

## Página -> centro que se mira y zoom.
const SPOTS := {"r1-01": [Vector2(900, 1100), 0.75], "r2-01": [Vector2(2600, 1500), 0.56],
	"r3-01": [Vector2(4350, 1350), 0.6], "r4-01": [Vector2(1700, 1100), 0.75], "r5-01": [Vector2(800, 1900), 0.7],
	"r6-01": [Vector2.ZERO, 0.75], "r7-01": [Vector2(3200, 1300), 0.56], "r8-01": [Vector2(1500, 1100), 0.65]}

func _init() -> void:
	_run()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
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
	for id in SPOTS:
		main.play(main.order.find(id), false)
		var view: LevelView = main.game.view
		view.skip_intro()
		view.manual = true
		var at: Vector2 = SPOTS[id][0]
		if at == Vector2.ZERO:
			var lantern: Array = Ambient.page(id).faroles[0].pos
			at = Vector2(lantern[0], lantern[1])
		view.camera.zoom = SPOTS[id][1]
		var half: Vector2 = view.camera.view * 0.5 / view.camera.zoom
		view.camera.center = at.clamp(half, main.game.sim.size - half)
		await create_timer(2.5).timeout
		for n in 2:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s-%d.png" % [id, n]))
			await create_timer(1.6).timeout
	Storage.remove(main.save_path)
	main.audio.shutdown()
	await create_timer(0.3).timeout
	quit()
