extends SceneTree
## Escenas fijas para juzgar la animación: reposo, apuntado, carga, disparo, vuelo,
## Corriente, contacto, derrota, reinicio, descanso, victoria y menús. Usa el juego real
## con entradas escritas, así que dos versiones se pueden comparar fotograma a fotograma.
##
##   godot --path . --write-movie SALIDA.avi --fixed-fps 60 -s tools/anim_demo.gd -- \
##       [--marks=ARCHIVO.json] [--shots=CARPETA] [--only=arco,corriente]
##
## --marks anota en qué fotograma empieza cada momento y dónde está el personaje.

const SCENES := ["reposo", "arco", "corriente", "peligro", "recorrido", "victoria", "menus"]

var main
var game: GameScreen
var marks: Array = []
var track: Array = []
var marks_path := ""
var shots := ""
var scene := ""
var _queue: Array = []
var _seen := 0
var _start := 0

func _init() -> void:
	_run()

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func wait(seconds: float) -> void:
	await ticks(int(seconds * 120.0))

func frame() -> int:
	return Engine.get_frames_drawn() - _start

func mark(label: String) -> void:
	var at: Vector2 = game.view.transform * game.view.drop_position() if game.view.sim != null else Vector2.ZERO
	marks.append({"frame": frame(), "scene": scene, "label": label, "x": at.x, "y": at.y})
	if shots != "":
		_shot("%s-%s" % [scene, label])

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))

func _watch() -> void:
	if game == null or game.view.sim == null:
		return
	var at: Vector2 = game.view.transform * game.view.drop_position()
	track.append([frame(), at.x, at.y])
	if game.sim.events.size() < _seen:
		_seen = 0
	while _seen < game.sim.events.size():
		mark(game.sim.events[_seen].tipo)
		_seen += 1

func _provide(_sim) -> Array:
	if _queue.is_empty():
		return [false, Vector2(640, 400)]
	var v: Array = _queue.pop_front()
	return [v[0], Vector2(v[1], v[2])]

func hold(n: int, at := Vector2(640, 400)) -> void:
	for i in n:
		_queue.append([true, at.x, at.y])

func drag(n: int, from: Vector2, to: Vector2) -> void:
	for i in n:
		var p := from.lerp(to, smoothstep(0.0, 1.0, float(i + 1) / n))
		_queue.append([true, p.x, p.y])

func drain(limit := 3600) -> void:
	var guard := 0
	while not _queue.is_empty() and guard < limit:
		await physics_frame
		guard += 1

func open(id: String, segment := 0) -> void:
	_queue = []
	main.save.entry(id).segment = 0
	main.play(main.order.find(id), false)
	game.view.skip_intro()
	game.input_provider = _provide
	game.sim.start_segment(segment)
	game.restart()
	game.view.camera.snap(game.sim.pos, game.sim.target)
	_seen = 0

func solution(id: String, segment: int) -> Array:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
	return data.segments[segment].duplicate()

func play_segment(id: String, segment: int) -> void:
	game.restart()
	_seen = 0
	_queue = solution(id, segment)
	var guard := 0
	while game.sim.segment == segment and not game.sim.is_over() and not _queue.is_empty() and guard < 4000:
		await physics_frame
		guard += 1
	_queue = []

## Busca, sin vista, un disparo desde el primer trazo que acabe como se pide.
func find_shot(id: String, cause: String) -> Array:
	var level := Level.load_level(id)
	var goals: int = level.rests.size() + 1
	for segment in goals:
		for step in 72:
			var angle := TAU * step / 72.0
			var sim := Sim.new()
			sim.setup(level.mode, level)
			sim.start_segment(segment)
			var inputs: Array = [[false, 640.0, 400.0]]
			for i in 90:
				inputs.append([true, 640.0, 400.0])
			var to := Vector2(640, 400) + Vector2.from_angle(angle) * 150.0
			for i in 40:
				inputs.append([true, to.x, to.y])
			inputs.append([false, to.x, to.y])
			var launched := false
			for v in inputs:
				sim.step(v[0], Vector2(v[1], v[2]))
				launched = launched or sim.launches > 0
				if sim.is_over():
					break
			for i in 400:
				if sim.is_over():
					break
				sim.step(false, to)
			if launched and sim.cause == cause:
				return [segment, inputs]
	return []

func _reposo() -> void:
	open("r2-01")
	mark("inicio-reposo")
	await wait(7.0)
	mark("fin-reposo")

func _arco() -> void:
	open("r2-01")
	await wait(0.8)
	var home := Vector2(640, 400)
	hold(90, home)
	drag(200, home, home + Vector2(-54, 151))
	hold(110, home + Vector2(-54, 151))
	_queue.append([false, home.x - 54.0, home.y + 151.0])
	await ticks(100)
	mark("apuntado")
	await ticks(100)
	mark("carga")
	await ticks(150)
	mark("tension-maxima")
	await drain()
	await ticks(6)
	mark("liberacion")
	await ticks(30)
	mark("ascenso")
	await ticks(70)
	mark("cima")
	await ticks(50)
	mark("caida")
	await wait(3.0)
	mark("tras-caida")

func _corriente() -> void:
	open("r1-01")
	await wait(0.8)
	await play_segment("r1-01", 0)
	mark("llegada")
	await wait(3.2)
	await play_segment("r1-01", 1)
	await wait(3.0)

func _peligro() -> void:
	var found := find_shot("r3-01", "peligro")
	if found.is_empty():
		push_error("sin disparo contra una mancha")
		return
	open("r3-01", found[0])
	await wait(0.8)
	_queue = found[1].duplicate()
	var guard := 0
	while not game.sim.is_over() and guard < 1800:
		await physics_frame
		guard += 1
	_queue = []
	await ticks(14)
	mark("derrota")
	await ticks(50)
	mark("reinicio")
	await wait(2.0)

func _recorrido() -> void:
	open("r2-01")
	await wait(0.6)
	for segment in 3:
		await play_segment("r2-01", segment)
		await wait(2.8)

func _victoria() -> void:
	var level := Level.load_level("r1-01")
	open("r1-01", level.rests.size())
	await wait(0.8)
	await play_segment("r1-01", level.rests.size())
	await wait(0.25)
	mark("victoria")
	await wait(1.4)
	mark("sello")
	await wait(4.0)
	mark("resultado")

func _menus() -> void:
	main.game.abandon()
	main.show_screen("title")
	await wait(1.2)
	mark("titulo")
	main.show_screen("pages")
	await wait(1.0)
	mark("paginas")
	main.play(main.order.find("r6-01"), false)
	game.input_provider = _provide
	_queue = []
	await wait(4.0)
	mark("presentacion")
	main.go_back()
	await wait(1.2)
	mark("pausa")
	main.resume()
	game.view.skip_intro()
	await wait(1.5)
	mark("reanudar")
	main.show_screen("title")
	await wait(1.0)

func _run() -> void:
	var only: Array = SCENES
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--marks="): marks_path = a.get_slice("=", 1)
		if a.begins_with("--shots="): shots = a.get_slice("=", 1)
		if a.begins_with("--only="): only = Array(a.get_slice("=", 1).split(","))
	for file in ["user://demo_progreso.json", "user://demo_opciones.json"]:
		Storage.remove(file)
	main = load("res://app/main.tscn").instantiate()
	main.save_path = "user://demo_progreso.json"
	main.settings_path = "user://demo_opciones.json"
	main.records_path = "user://demo_registros"
	root.add_child(main)
	await process_frame
	main.settings.values.records = false
	for page in main.order:
		main.save.entry(page).completed = true
	game = main.game
	process_frame.connect(_watch)
	_start = Engine.get_frames_drawn()
	for name in SCENES:
		if name in only:
			scene = name
			print("escena ", name, " desde el fotograma ", frame())
			await call("_" + name)
	if marks_path != "":
		FileAccess.open(marks_path, FileAccess.WRITE).store_string(JSON.stringify({"marks": marks, "track": track}))
	Storage.remove("user://demo_progreso.json")
	main.audio.shutdown()
	await create_timer(0.4).timeout
	quit()
