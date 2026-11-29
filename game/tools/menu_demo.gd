extends SceneTree
## Recorrido por los menús, para revisar su animación en movimiento y en capturas.
##   godot --path . --write-movie SALIDA.avi --fixed-fps 60 -s tools/menu_demo.gd -- [--shots=CARPETA]

var main
var shots := ""

func _init() -> void:
	_run()

func wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await process_frame

func shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))

func focus(name: String, seconds := 0.55) -> void:
	var control := main.find_child(name, true, false) as Control
	if control:
		control.grab_focus()
	await wait(seconds)

func press(name: String, seconds := 1.2) -> void:
	var button := main.find_child(name, true, false) as Button
	if button == null:
		push_error("no está " + name)
		return
	button.grab_focus()
	await wait(0.25)
	if button.toggle_mode:
		button.button_pressed = not button.button_pressed
	else:
		button.pressed.emit()
	await wait(seconds)

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.get_slice("=", 1)
	for file in ["user://demo_progreso.json", "user://demo_opciones.json"]:
		Storage.remove(file)
	main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://demo_progreso.json"
	main.settings_path = "user://demo_opciones.json"
	main.records_path = "user://demo_registros"
	root.add_child(main)
	await process_frame
	main.settings.values.records = false
	# Un par de páginas hechas: la selección enseña obras y sellos.
	for id in ["r1-01", "r2-01", "r3-01"]:
		main.save.entry(id).completed = true
		var path := PackedVector2Array()
		var speeds := PackedFloat32Array()
		for i in 60:
			path.append(Vector2(300 + i * 40, 900 + sin(i * 0.3) * 300))
			speeds.append(300.0)
		main.save.entry(id).work = SaveGame.pack({"path": path, "speeds": speeds, "contacts": PackedVector2Array()})
	await wait(0.45)
	await shot("01-escritura")
	await wait(0.9)
	await shot("02-sello")
	await wait(4.0)
	await shot("03-titulo")
	await focus("Pages")
	await focus("Options", 0.12)
	await shot("04-pincelada")
	await wait(0.5)
	await focus("Credits")
	await focus("Quit")
	await focus("Play")
	await wait(4.0)
	await press("Pages", 0.12)
	await shot("05-saliendo")
	await wait(1.4)
	await shot("06-paginas")
	for n in [1, 2, 0]:
		await focus("Page%d" % n)
	await press("Back")
	await press("Options", 0.2)
	await shot("07-opciones-entrando")
	await wait(1.2)
	await shot("08-opciones")
	await focus("music")
	await press("toggle_grip", 0.6)
	await press("toggle_grip", 0.6)
	await press("Back")
	await press("Credits", 1.8)
	await shot("09-creditos")
	await press("Back", 1.6)
	await press("Play", 0.18)
	await shot("10-barrido")
	await wait(3.6)
	main.go_back()
	await wait(0.12)
	await shot("11-pausa-entrando")
	await wait(1.0)
	await shot("12-pausa")
	await focus("Restart")
	await focus("MainMenu")
	await press("Resume", 1.4)
	# El último tramo de la primera página, para ver el resultado.
	var game: GameScreen = main.game
	var level := Level.load_level("r1-01")
	main.save.entry("r1-01").segment = level.rests.size()
	main.play(0)
	await wait(0.4)
	game.view.skip_intro()
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/r1-01.json"))
	var queue: Array = data.segments[level.rests.size()].duplicate()
	game.input_provider = func(_s):
		if queue.is_empty():
			return [false, Vector2.ZERO]
		var v: Array = queue.pop_front()
		return [v[0], Vector2(v[1], v[2])]
	game.restart()
	var guard := 0
	while main.screen != "result" and guard < 900:
		await process_frame
		guard += 1
	await wait(0.62)
	await shot("13-sello-resultado")
	await wait(1.6)
	await shot("14-resultado")
	await press("Pages", 1.2)
	await press("Back", 3.0)
	for f in ["progreso", "opciones"]:
		Storage.remove("user://demo_%s.json" % f)
	main.audio.shutdown()
	await create_timer(0.4).timeout
	quit()
