extends SceneTree
## Coste de la presentación mientras se juegan las soluciones: tiempo de fotograma,
## tiempo de la lógica de la vista, órdenes de dibujo, memoria y objetos vivos. Sirve
## para comparar dos versiones en la misma máquina. Necesita pantalla.
##   -s tools/anim_bench.gd -- [--frames=420] [--sin=ambiente|efectos]

func _init() -> void:
	_run()

func _run() -> void:
	var frames := 420
	var without := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="): frames = int(a.get_slice("=", 1))
		if a.begins_with("--sin="): without = a.get_slice("=", 1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://medida_progreso.json"
	main.settings_path = "user://medida_opciones.json"
	main.records_path = "user://medida_registros"
	root.add_child(main)
	await process_frame
	main.settings.values.records = false
	print("GPU: ", RenderingServer.get_video_adapter_name(), "  sin: ", without)
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var totals := [0.0, 0.0, 0.0]
	for round_index in 2:
		for i in main.order.size():
			var id: String = main.order[i]
			main.save.entry(id).completed = true
			main.play(i, false)
			var game: GameScreen = main.game
			var view: LevelView = game.view
			var queue := Planner.solution(id)
			game.input_provider = func(_s):
				if queue.is_empty():
					return [false, Vector2.ZERO]
				var v: Array = queue.pop_front()
				return [v[0], Vector2(v[1], v[2])]
			view.skip_intro()
			game.restart()
			if without == "ambiente" and view.get("_life") != null:
				view.get("_life").data = {}
			if without == "efectos" and view.get("_fx") != null:
				view.set_process(false)
			view.set_process(false)
			for k in 20:
				view._process(1.0 / 60.0)
				await process_frame
			var times := PackedFloat64Array()
			var logic := 0.0
			var render := 0.0
			var calls := 0
			var last := Time.get_ticks_usec()
			for k in frames:
				var started := Time.get_ticks_usec()
				if without == "efectos" and view.get("_fx") != null:
					view.get("_fx").clear()
				view._process(1.0 / 60.0)
				logic += Time.get_ticks_usec() - started
				await process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				last = now
				render += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
				calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			times.sort()
			if round_index == 1:
				var mean := 0.0
				for t in times:
					mean += t / times.size()
				totals[0] += mean
				totals[1] += logic / 1000.0 / frames
				totals[2] += render / frames
				print("%s  fotograma medio %.2f ms  p99 %.2f ms  lógica de vista %.3f ms  dibujo CPU %.2f ms  órdenes máx %d" % [
					id, mean, times[int(times.size() * 0.99)], logic / 1000.0 / frames, render / frames, calls])
		await process_frame
		print("vuelta %d  nodos %d  objetos %d  memoria %.1f MB" % [round_index + 1,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	var n: int = main.order.size()
	print("MEDIA  fotograma %.2f ms  lógica de vista %.3f ms  dibujo CPU %.2f ms" % [totals[0] / n, totals[1] / n, totals[2] / n])
	for f in ["progreso", "opciones"]:
		Storage.remove("user://medida_%s.json" % f)
	main.audio.shutdown()
	await create_timer(0.3).timeout
	quit()
