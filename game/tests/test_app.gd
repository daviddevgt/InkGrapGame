extends SceneTree
## El juego entero con entrada real y repeticiones. Necesita pantalla (xvfb-run).
##   -- --out=CARPETA  guarda capturas

const SAVE := "user://prueba_app_progreso.json"
const OPTIONS := "user://prueba_app_opciones.json"
const RECORDS := "user://prueba_app_registros"

var main
var failures := 0
var out := ""

func check(ok: bool, name: String) -> void:
	print(("ok    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1

func _init() -> void:
	_run()

func frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func send(event: InputEvent) -> void:
	Input.parse_input_event(event)

func key(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = pressed
		send(e)
		await frames(1)

func mouse_button(pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = Vector2(640, 400)
	send(e)

func wheel(button: int) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = Vector2(640, 400)
		send(e)

func pad(button: int, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	send(e)

func press(name: String) -> bool:
	var button := main.find_child(name, true, false) as Button
	if button == null or button.disabled:
		return false
	button.pressed.emit()
	await frames(2)
	return true

func shot(name: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func clean() -> void:
	Storage.remove(SAVE)
	Storage.remove(OPTIONS)
	var dir := DirAccess.open(RECORDS)
	if dir:
		for f in dir.get_files():
			dir.remove(f)

func open_main() -> void:
	main = load("res://app/main.tscn").instantiate()
	main.save_path = SAVE
	main.settings_path = OPTIONS
	main.records_path = RECORDS
	root.add_child(main)
	await frames(3)

func journey_checkpoint(game) -> void:
	main.play(0, false)
	await frames(5)
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % main.order[0]))
	var queue: Array = data.segments[0].duplicate()
	game.view.skip_intro()
	game.restart()
	game.input_provider = func(_s):
		if queue.is_empty():
			return [false, Vector2.ZERO]
		var v: Array = queue.pop_front()
		return [v[0], Vector2(v[1], v[2])]
	var guard := 0
	while game.sim.segment == 0 and guard < 1800:
		await physics_frame
		guard += 1
	game.input_provider = Callable()
	await frames(3)
	check(game.sim.segment == 1 and main.screen == "playing" and main.save.entry(main.order[0]).segment == 1, "al llegar a un descanso se guarda y se sigue jugando")
	await key(KEY_ESCAPE)
	await press("Pages")
	await press("Page0")
	await frames(10)
	check(game.sim.segment == 1 and not game.view.in_intro() and not game.view.progress_work().is_empty(), "volver a la página continúa en el descanso, con lo pintado")
	await shot("05-continuar")
	await key(KEY_ESCAPE)
	await press("RestartPage")
	await frames(3)
	check(game.sim.segment == 0 and main.save.entry(main.order[0]).segment == 0, "empezar la página de nuevo vuelve al principio")
	game.view.skip_intro()

## Tras un descanso, el recorrido enseña el reto siguiente; pulsar solo lo salta.
func preview_check(game) -> void:
	var page: int = main.order.find("r2-01")
	# En este punto sigue cerrada: se abre solo mientras dura la comprobación.
	var entry: Dictionary = main.save.entry("r2-01")
	var was: bool = entry.completed
	entry.completed = true
	check(main.play(page, false), "la página de la vista previa se abre")
	await frames(5)
	game.view.skip_intro()
	game.restart()
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/r2-01.json"))
	var queue: Array = data.segments[0].duplicate()
	game.input_provider = func(_s):
		if queue.is_empty():
			return [false, Vector2.ZERO]
		var v: Array = queue.pop_front()
		return [v[0], Vector2(v[1], v[2])]
	var guard := 0
	while game.sim.segment == 0 and guard < 3000:
		await physics_frame
		guard += 1
	game.input_provider = Callable()
	check(game.sim.segment == 1 and game.view.in_intro(), "tras un descanso se enseña el tramo siguiente")
	mouse_button(true)
	await frames(6)
	check(not game.view.in_intro() and game.sim.state == Sim.State.WAITING, "una pulsación salta la vista previa sin jugar")
	check(not game.view.ready_to_start(), "con el botón aún pulsado no se avisa de salida")
	mouse_button(false)
	await frames(2)
	check(game.view.ready_to_start(), "al soltar se avisa de que ya se puede jugar")
	mouse_button(true)
	await frames(3)
	check(not game.view.ready_to_start(), "el aviso desaparece al empezar")
	check(game.sim.state != Sim.State.WAITING, "la pulsación siguiente ya empieza el intento")
	mouse_button(false)
	entry.completed = was
	mouse_button(false)
	main.save.checkpoint("r2-01", 0, {})

func slide(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * at
	send(e)
	await frames(4)

func finger(at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = pressed
	send(e)
	await frames(4)

func tap(name: String) -> bool:
	var button := main.find_child(name, true, false) as Button
	if button == null:
		return false
	var at := button.get_global_rect().get_center()
	await finger(at, true)
	await finger(at, false)
	return true

## Pantalla táctil: se juega con el dedo, con botones propios y el "atrás" de Android.
func touch_check() -> void:
	clean()
	main = load("res://app/main.tscn").instantiate()
	main.touch = true
	main.save_path = SAVE
	main.settings_path = OPTIONS
	main.records_path = RECORDS
	root.add_child(main)
	await frames(3)
	var game: GameScreen = main.game
	check(await tap("Play") and main.screen == "playing", "táctil: se empieza tocando el botón")
	game.view.skip_intro()
	await frames(5)
	await finger(Vector2(600, 500), true)
	check(game.sim.state != Sim.State.WAITING and game.view.pointer.distance_to(Vector2(600, 500)) < 2.0,
		"táctil: un dedo en la página agarra donde toca")
	await slide(Vector2(520, 580))
	check(game.view.pointer.distance_to(Vector2(520, 580)) < 2.0, "táctil: el puntero sigue al dedo")
	await finger(Vector2(520, 580), false)
	game.restart()
	await frames(5)
	await tap("TouchZoomOut")
	check(game.view.camera.user_zoom < 1.0 and game.sim.state == Sim.State.WAITING, "táctil: el botón − aleja sin agarrar")
	await tap("TouchZoomIn")
	check(game.view.camera.user_zoom == 1.0 and game.sim.state == Sim.State.WAITING, "táctil: el botón + acerca sin agarrar")
	await shot("08-tactil")
	await tap("TouchPause")
	check(main.screen == "paused" and game.sim.state == Sim.State.WAITING, "táctil: el botón de pausa pausa sin agarrar")
	await tap("Resume")
	check(main.screen == "playing" and game.sim.state == Sim.State.WAITING, "táctil: seguir no agarra")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check(main.screen == "paused", "atrás en partida pausa")
	await tap("Options")
	check(main.screen == "options" and main.find_child("fullscreen", true, false) == null
		and main.find_child("Bind_grip", true, false) == null, "táctil: opciones sin teclado ni ventana")
	await shot("09-tactil-opciones")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check(main.screen == "paused", "atrás en opciones vuelve a la pausa")
	await tap("MainMenu")
	await tap("Credits")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check(main.screen == "title", "atrás en créditos vuelve al título")
	main.queue_free()
	await frames(3)
	Texts.touch = false

## La letra pintada tiene todos los signos que usan los textos del juego.
func lettering_check() -> void:
	var missing := {}
	var files := ["res://content/texts.json"]
	for f in DirAccess.get_files_at("res://content/pages"):
		files.append("res://content/pages/" + f)
	var pending: Array = files.map(func(f): return JSON.parse_string(FileAccess.get_file_as_string(f)))
	while not pending.is_empty():
		var item = pending.pop_back()
		if item is Array:
			pending.append_array(item)
		elif item is Dictionary:
			for key in item:
				if key in Texts.LANGUAGES and item[key] is String:
					for c in (item[key] as String).replace("\n", ""):
						if not Ui.HAND.has_char(c.unicode_at(0)):
							missing[c] = true
				else:
					pending.append(item[key])
	check(missing.is_empty(), "la letra pintada tiene todos los signos de los textos %s" % [missing.keys()])

## Botones visibles que se salen de la pantalla.
func outside(view: Vector2) -> Array:
	var out: Array = []
	for b in main.find_children("*", "BaseButton", true, false) + main.find_children("*", "HSlider", true, false):
		if b.is_visible_in_tree() and not Rect2(Vector2.ZERO, view).grow(0.5).encloses(b.get_global_rect()):
			out.append(String(b.name))
	return out

## Pantallas de otras proporciones: la vista las llena y todo sigue dentro.
func screens_check() -> void:
	var before := root.size
	for shape in [Vector2i(1600, 720), Vector2i(1024, 768), Vector2i(1680, 720)]:
		for fingers in [false, true]:
			clean()
			main = load("res://app/main.tscn").instantiate()
			main.touch = fingers
			main.save_path = SAVE
			main.settings_path = OPTIONS
			main.records_path = RECORDS
			root.add_child(main)
			await frames(2)
			root.size = shape
			await frames(6)
			var view: Vector2 = main.view_size()
			var tag := "%d x %d%s" % [shape.x, shape.y, " táctil" if fingers else ""]
			check(is_equal_approx(view.x / view.y, float(shape.x) / shape.y) or absf(view.x / view.y - float(shape.x) / shape.y) < 0.01,
				"%s: la vista tiene la proporción de la pantalla" % tag)
			var cover: MenuCover = main._cover
			check(cover.position.x <= 0.0 and cover.position.x + cover.texture.get_width() >= view.x
				and main._sheet.picture.size == view, "%s: la portada llena el ancho" % tag)
			for name in ["title", "pages", "options", "credits", "privacy"]:
				main.show_screen(name)
				await frames(3)
				check(outside(view).is_empty(), "%s: '%s' cabe %s" % [tag, name, outside(view)])
			main.play(0, false)
			await frames(5)
			main.game.view.skip_intro()
			await frames(5)
			check(main.game.view.camera.view == view and outside(view).is_empty(), "%s: el juego usa toda la pantalla" % tag)
			if fingers:
				var pause := main.find_child("TouchPause", true, false) as Button
				check(view.x - pause.get_global_rect().end.x < 40.0, "%s: la pausa queda en la esquina" % tag)
				await tap("TouchPause")
			else:
				main.go_back()
			await frames(3)
			check(main.screen == "paused" and outside(view).is_empty(), "%s: la pausa cabe %s" % [tag, outside(view)])
			main.show_screen("result")
			await frames(3)
			check(outside(view).is_empty(), "%s: el resultado cabe %s" % [tag, outside(view)])
			main.queue_free()
			await frames(3)
	root.size = before
	Texts.touch = false
	await frames(3)

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	clean()
	await open_main()
	var game: GameScreen = main.game
	check(main.screen == "title", "arranca en el título")
	await frames(20)
	await shot("01-titulo")
	await key(KEY_ENTER)
	await frames(5)
	check(main.screen == "playing" and main.index == 0, "Intro en el título comienza la primera página")
	check(game.view.journey and game.view.in_intro(), "el recorrido se presenta desenrollándose")
	check(not game.view.ready_to_start(), "durante la presentación aún no se avisa de salida")
	await frames(30)
	await key(KEY_SPACE)
	await frames(3)
	check(not game.view.in_intro() and game.sim.state == Sim.State.WAITING, "una pulsación salta la presentación sin jugar")
	mouse_button(true)
	await frames(3)
	check(game.sim.state != Sim.State.WAITING, "el clic empieza el intento")
	mouse_button(false)
	await key(KEY_R)
	await frames(2)
	check(game.sim.state == Sim.State.WAITING, "R reinicia")
	pad(JOY_BUTTON_A, true)
	await frames(3)
	check(game.sim.state != Sim.State.WAITING and game.input.using_pad, "el botón A del mando agarra (evento simulado)")
	pad(JOY_BUTTON_A, false)
	await frames(2)
	var position_before: float = main.audio.track_position("travesia")
	await key(KEY_ESCAPE)
	var tick: int = game.sim.tick
	await frames(8)
	check(main.screen == "paused" and game.paused and game.sim.tick == tick, "Esc pausa la simulación")
	check(main.audio.paused and main.audio.track == "travesia" and main.audio.track_playing("travesia")
		and main.audio.levels.values().max() == 0.0, "en pausa sigue la música velada y callan los bucles")
	await frames(30)
	check(main.audio.track_position("travesia") >= position_before, "la música no vuelve a empezar al pausar")
	await shot("02-pausa")
	await key(KEY_ESCAPE)
	check(main.screen == "playing" and game.sim.state == Sim.State.WAITING, "al seguir, el intento empieza de nuevo")
	await frames(60)
	var framed: float = game.view.camera.zoom
	for i in 3:
		wheel(MOUSE_BUTTON_WHEEL_DOWN)
		await frames(2)
	await frames(90)
	check(game.view.camera.zoom < framed - 0.05 and game.sim.state == Sim.State.WAITING, "la rueda aleja la cámara sin empezar el intento")
	await shot("02-zoom")
	for i in 8:
		wheel(MOUSE_BUTTON_WHEEL_UP)
		await frames(2)
	check(game.view.camera.user_zoom == 1.0, "la rueda vuelve al encuadre automático y no pasa de él")
	await key(KEY_MINUS)
	check(game.view.camera.user_zoom < 1.0, "la tecla - también aleja")
	await key(KEY_PLUS)
	await key(KEY_ESCAPE)
	var pause_menu := main.find_child("MainMenu", true, false) as Button
	check(pause_menu.get_global_rect().end.y <= 800.0, "la pausa cabe en la pantalla")
	await press("MainMenu")
	check(main.screen == "title" and not game.visible, "desde la pausa se sale al menú principal")
	await press("Play")
	game.view.skip_intro()
	await frames(3)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(2)
	check(main.screen == "paused", "perder el foco pausa")
	await press("Pages")
	check(main.screen == "pages" and not main.find_child("Page2", true, false).disabled and main.find_child("Page1", true, false).disabled, "abre cada capítulo por su primera página y cierra el resto")
	check(not main.play(1), "no se puede abrir una página cerrada")
	var pages_back := main.find_child("Back", true, false) as Button
	check(pages_back.get_global_rect().position.y >= 0.0 and pages_back.get_global_rect().end.y <= 800.0, "la selección de páginas cabe en la pantalla")
	await press("Page2")

	# Descanso guardado: se juega un tramo, se sale y se continúa.
	await journey_checkpoint(game)
	await preview_check(game)
	var total: int = main.order.size()
	for i in total:
		var id: String = main.order[i]
		main.play(i, false)
		await frames(10)
		var queue := Planner.solution(id)
		# La solución parte de un intento recién reiniciado.
		game.view.skip_intro()
		game.restart()
		var shot_taken := [false]
		game.input_provider = func(_s):
			if queue.is_empty():
				return [false, Vector2.ZERO]
			var v: Array = queue.pop_front()
			return [v[0], Vector2(v[1], v[2])]
		var guard := 0
		var margin := 1000.0
		while not game.sim.is_over() and guard < 20000:
			await physics_frame
			guard += 1
			if game.view.journey:
				var p: Vector2 = game.view.transform * game.view.drop_position()
				margin = minf(margin, minf(minf(p.x, 1280.0 - p.x), minf(p.y, 800.0 - p.y)))
			if not shot_taken[0] and (game.sim.state == Sim.State.ANCHORED or game.sim.touched >= 1 and guard % 90 == 0):
				shot_taken[0] = true
				await shot("%s-accion" % id)
		check(game.sim.state == Sim.State.SUCCESS, "%s: se completa en el juego" % id)
		if game.view.journey:
			check(margin > 20.0, "%s: la gota no sale de la pantalla (margen mínimo %.0f px)" % [id, margin])
		guard = 0
		while main.screen != "result" and guard < 900:
			await physics_frame
			guard += 1
		await frames(30)
		await shot("%s-obra" % id)
		check(main.screen == "result" and main.save.completed(id)
			and not SaveGame.unpack(main.save.entry(id).work).is_empty(), "%s: muestra el resultado y guarda la obra" % id)
		game.input_provider = Callable()
		if i < total - 1:
			await key(KEY_ENTER)
			await frames(3)
			check(main.screen == "playing" and main.index == i + 1, "%s: Intro pasa a la siguiente" % id)
	for name in ["pagina", "contacto", "suelta", "ancla", "disparo", "llegada", "sello",
			"apertura", "descubrimiento", "final", "ui_aceptar"]:
		check(game.audio.played.get(name, 0) > 0, "suena '%s'" % name)
	await press("Pages")
	await frames(5)
	await shot("03-paginas")
	await press("Back")

	check(main.audio.track == "menu" and main.audio.track_playing("menu"), "en los menús suena la música del menú")
	await press("Options")
	await shot("04-opciones")
	for pair in [["master", "Master"], ["music", "Musica"], ["volume", "Efectos"], ["ambience", "Ambiente"]]:
		var slider := main.find_child(pair[0], true, false) as HSlider
		var bus := AudioServer.get_bus_index(pair[1])
		slider.value = 0.5
		var half := is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5))
		slider.value = 0.0
		check(half and AudioServer.is_bus_mute(bus), "el control '%s' gobierna el canal %s" % [pair[0], pair[1]])
		slider.value = 0.8
	var back := main.find_child("Back", true, false) as Button
	var inside := back.get_global_rect()
	check(inside.position.y >= 0.0 and inside.end.y <= 800.0, "las opciones caben en la pantalla")
	await press("Language")
	check(Texts.language == "en", "cambia el idioma")
	(main.find_child("high_contrast", true, false) as CheckButton).button_pressed = true
	(main.find_child("reduce_effects", true, false) as CheckButton).button_pressed = true
	(main.find_child("toggle_grip", true, false) as CheckButton).button_pressed = true
	await press("Bind_grip")
	await key(KEY_F)
	await frames(3)
	check(InputSource.label("grip").contains("F"), "reasigna el agarre")
	await press("Back")
	await press("Pages")
	await press("Page0")
	await frames(5)
	game.view.skip_intro()
	await frames(20)
	await shot("05-alto-contraste")
	check(game.view.high_contrast and game.input.toggle, "las opciones llegan al juego")
	await key(KEY_F)
	await frames(3)
	check(game.sim.state != Sim.State.WAITING, "la tecla reasignada agarra")
	main.queue_free()
	await frames(3)
	await open_main()
	check(main.settings.values.language == "en" and main.save.completed(main.order[-1]), "opciones y progreso persisten al reiniciar el juego")
	await press("Credits")
	await shot("06-creditos")
	check(await press("Privacy") and main.screen == "privacy", "la política de privacidad se lee dentro del juego")
	await shot("06-privacidad")
	main.go_back()
	await frames(3)
	check(main.screen == "credits", "desde privacidad se vuelve a los créditos")
	var files := DirAccess.get_files_at(RECORDS)
	var logged := 0
	for f in files:
		for line in FileAccess.get_file_as_string(RECORDS + "/" + f).split("\n", false):
			var a = JSON.parse_string(line)
			if a is Dictionary and a.result == "meta":
				logged += 1
	check(logged == total, "cada página completada queda en el registro (%d)" % logged)
	main.queue_free()
	await frames(2)

	await touch_check()
	lettering_check()
	await screens_check()

	var editor = load("res://tools/editor.tscn").instantiate()
	editor.id = "prueba"
	editor.directory = "user://"
	DirAccess.remove_absolute("user://prueba.json")
	root.add_child(editor)
	await frames(3)
	var count: int = editor.data.strokes.size()
	check(editor.add_stroke(Vector2(700, 500)) and editor.data.strokes.size() == count + 1, "editor: añade un trazo")
	editor.undo()
	check(editor.data.strokes.size() == count, "editor: deshace")
	check(not editor.change(func(): editor.data.target.radius = 2) and editor.data.target.radius == 30, "editor: rechaza un cambio inválido")
	editor.add_stroke(Vector2(700, 500))
	check(editor.save_page(), "editor: guarda")
	editor.open("prueba")
	check(editor.data.strokes.size() == count + 1 and not Level.parse(editor.data).has("errors"), "editor: lo guardado se vuelve a abrir")
	await shot("07-editor")
	await key(KEY_F5)
	mouse_button(true)
	await frames(10)
	check(editor.playing and editor.sim.state != Sim.State.WAITING, "editor: F5 permite jugar la página")
	mouse_button(false)
	DirAccess.remove_absolute("user://prueba.json")
	clean()
	print("fallos: ", failures)
	quit(1 if failures > 0 else 0)
