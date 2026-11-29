extends SceneTree
## Coste de los menús: tiempo de fotograma por pantalla, apagando una cosa cada vez, y
## lo que tarda cambiar de pantalla. Necesita pantalla.
##   -s tools/menu_bench.gd -- [--frames=60] [--casos=todo,sin-viento]

var main

func _init() -> void:
	_run()

func _run() -> void:
	var frames := 60
	var cases := ["todo"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="): frames = int(a.get_slice("=", 1))
		if a.begins_with("--casos="): cases = Array(a.get_slice("=", 1).split(","))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://medida_progreso.json"
	main.settings_path = "user://medida_opciones.json"
	main.records_path = "user://medida_registros"
	root.add_child(main)
	await process_frame
	main.settings.values.records = false
	print("GPU: ", RenderingServer.get_video_adapter_name(), "  ", root.size)
	for case in cases:
		var line := "%-12s" % case
		for screen in ["title", "pages", "options", "credits"]:
			main.show_screen("title")
			main.show_screen(screen)
			_apply(case)
			# Pasa la entrada de la pantalla antes de medir el estado estable.
			for i in 45:
				await process_frame
				_apply(case)
			var started := Time.get_ticks_usec()
			for i in frames:
				await process_frame
				_apply(case)
			line += "  %s %6.2f ms" % [screen, (Time.get_ticks_usec() - started) / 1000.0 / frames]
		print(line)
	# El cambio de pantalla: lo que bloquea el fotograma en que se pulsa.
	var spent := 0.0
	var worst := 0.0
	var steps := ["options", "title", "credits", "title", "pages", "title"]
	for screen in steps:
		for i in 20:
			await process_frame
		var started := Time.get_ticks_usec()
		main.show_screen(screen)
		var took := (Time.get_ticks_usec() - started) / 1000.0
		spent += took / steps.size()
		worst = maxf(worst, took)
	print("cambio de pantalla: media %.1f ms  peor %.1f ms" % [spent, worst])
	for f in ["progreso", "opciones"]:
		Storage.remove("user://medida_%s.json" % f)
	main.audio.shutdown()
	await create_timer(0.3).timeout
	quit()

## Apaga piezas por separado. En versiones sin ellas no hace nada.
func _apply(case: String) -> void:
	var sheet = main.get("_sheet")
	var paper: CanvasItem = sheet.picture if sheet != null else main._paper
	paper.visible = not (case == "sin-papel" or case == "nada")
	var scene = main.get("_scene")
	if scene == null:
		return
	if case == "sin-viento" or case == "nada":
		scene.cover.still = true
		scene.set_process(false)
	if case == "sin-vida" or case == "nada":
		scene.life.visible = false
		scene.set_process(false)
