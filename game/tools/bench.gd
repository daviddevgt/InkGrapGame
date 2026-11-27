extends SceneTree
## Mide en la pantalla real: carga de cada página y tiempo de fotograma al jugarlas.
##   ./medir.sh

func _init() -> void:
	_run()

func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://medida_progreso.json"
	main.settings_path = "user://medida_opciones.json"
	main.records_path = "user://medida_registros"
	root.add_child(main)
	await process_frame
	print("GPU: ", RenderingServer.get_video_adapter_name())
	for i in main.order.size():
		var id: String = main.order[i]
		main.save.entry(id).completed = true
		var started := Time.get_ticks_usec()
		main.play(i)
		await process_frame
		var load_ms := (Time.get_ticks_usec() - started) / 1000.0
		var queue := Planner.solution(id)
		main.game.input_provider = func(_s):
			if queue.is_empty():
				return [false, Vector2.ZERO]
			var v: Array = queue.pop_front()
			return [v[0], Vector2(v[1], v[2])]
		main.game.view.skip_intro()
		main.game.restart()
		var times := PackedFloat64Array()
		var last := Time.get_ticks_usec()
		var end := last + 3500000
		while last < end:
			await process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		times.sort()
		print("%s  carga %.0f ms  fotograma mediana %.2f ms  p99 %.2f ms  peor %.2f ms" % [id, load_ms,
			times[times.size() / 2], times[int(times.size() * 0.99)], times[-1]])
	for f in ["progreso", "opciones"]:
		Storage.remove("user://medida_%s.json" % f)
	quit()
