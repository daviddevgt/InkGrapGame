extends SceneTree
## Prueba de humo con eventos reales de teclado y ratón, y del registro. Necesita xvfb-run.

const Sim := preload("res://scripts/sim.gd")
var failures := 0

func check(ok: bool, name: String) -> void:
	print(("ok    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1

func _init() -> void:
	_run()

func key(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)

func mouse(pos: Vector2, button := -1) -> void:
	root.warp_mouse(pos)
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	Input.parse_input_event(m)
	if button >= 0:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = button == 1
		e.position = pos
		e.global_position = pos
		Input.parse_input_event(e)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	key(KEY_3)
	await frames(3)
	check(main.mode == 2, "tecla 3 cambia de modo")
	mouse(Vector2(640, 400), 1)
	await frames(3)
	check(main.sim.state != Sim.State.WAITING, "el clic empieza el intento")
	check(main.sim.origin.distance_to(Vector2(640, 400)) < 1.0, "el arrastre se mide desde el clic")
	mouse(Vector2(700, 460))
	await frames(3)
	check(main.sim._mouse.distance_to(Vector2(700, 460)) < 1.0, "la simulación recibe el ratón")
	mouse(Vector2(700, 460), 0)
	await frames(3)
	key(KEY_R)
	await frames(3)
	check(main.sim.state == Sim.State.WAITING, "R reinicia")
	key(KEY_TAB)
	key(KEY_G)
	key(KEY_X)
	key(KEY_T)
	key(KEY_V)
	key(KEY_M)
	await frames(3)
	check(main.room == 1 and main.generic and main.reuse and not main.show_trails and not main.art, "Tab, G, X, T y V")
	var path: String = main._file.get_path_absolute() if main._file else ""
	check(path != "", "se crea el registro")
	if path != "":
		var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
		var first = JSON.parse_string(lines[0])
		check(first != null and first.resultado == "reinicio" and first.modo == "Combinado" and first.version == 2.0 and not first.entradas.is_empty(), "el intento queda registrado")
		check(lines.size() == 2, "la marca queda registrada")
		DirAccess.remove_absolute(path)
	print("fallos: ", failures)
	quit(1 if failures > 0 else 0)
