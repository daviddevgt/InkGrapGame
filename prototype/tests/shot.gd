extends SceneTree
## Juega con el jugador aleatorio y guarda capturas. Necesita pantalla (xvfb-run).
##   -s tests/shot.gd -- --out=/ruta/carpeta

const Sim := preload("res://scripts/sim.gd")
const Bot := preload("res://tests/bot.gd")

var main
var out := "."

func _init() -> void:
	_run()

## Busca en la simulación un intento con éxito y devuelve sus entradas.
func solution(mode: int, room: int, generic: bool) -> Array:
	var probe = Sim.new()
	probe.setup(mode, main.rooms[room], generic)
	for k in 60000:
		var bot = Bot.new(k)
		probe.reset()
		var inputs: Array = []
		while not probe.is_over() and probe.tick < 1200:
			var input: Array = bot.next(probe)
			inputs.append(input)
			probe.step(input[0], input[1])
		var wanted: bool = mode != Sim.Mode.BOTH or (probe.launches > 0 and probe.releases > 0)
		if probe.state == Sim.State.SUCCESS and wanted:
			return inputs
	return []

func play(mode: int, room: int, name: String) -> void:
	main.mode = mode
	main.room = room
	main._load()
	var queue := solution(mode, room, main.generic)
	if queue.is_empty():
		print(name, ": sin solución")
		return
	var last: Array = [false, Vector2.ZERO]
	main.input_provider = func(_s):
		return queue.pop_front() if not queue.is_empty() else last
	var taken := false
	var count := 0
	while not queue.is_empty():
		await physics_frame
		if main.sim.state == Sim.State.ANCHORED or (mode == Sim.Mode.FLOW and main.sim.state == Sim.State.RIDING):
			count += 1
			if not taken and (count >= 2 if mode != Sim.Mode.FLOW else count >= 25):
				taken = true
				await save(name + "_accion")
	await save(name + "_final")
	print(name, ": ", main.sim.cause)
	# Deja pasar el reinicio para ver la huella del acierto.
	main.input_provider = func(_s): return [false, Vector2.ZERO]
	for i in 90:
		await physics_frame
	await save(name + "_huella")

func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	main = load("res://main.tscn").instantiate()
	main.log_enabled = false
	root.add_child(main)
	await process_frame
	await play(0, 1, "arco_sala2")
	await play(1, 0, "corriente_sala1")
	await play(2, 2, "combinado_sala3")
	main.art = false
	await play(0, 1, "gris_sala2")
	main.art = true
	main.generic = true
	main._load()
	await save("generico")
	main.generic = false
	main.show_help = true
	main._load()
	await save("ayuda")
	quit()
