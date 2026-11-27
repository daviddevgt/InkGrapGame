extends SceneTree
## Juega con el jugador aleatorio y guarda capturas. Necesita pantalla (xvfb-run).
##   -s tests/shot.gd -- --out=/ruta/carpeta

const Sim := preload("res://scripts/sim.gd")
const Bot := preload("res://tests/bot.gd")

func _init() -> void:
	_run()

func _run() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	var main = load("res://main.tscn").instantiate()
	main.log_enabled = false
	root.add_child(main)
	await process_frame
	for m in 3:
		var room := 0
		main.mech = m
		main.room = room
		main._load()
		# Busca un intento con éxito en la simulación y lo repite en pantalla.
		var probe = Sim.new()
		probe.setup(m, main.rooms[room])
		var inputs: Array = []
		for k in 20000:
			var bot = Bot.new(k)
			probe.reset()
			inputs = []
			while probe.state != Sim.State.SUCCESS and probe.state != Sim.State.FAILED and probe.tick < 1200:
				var input: Array = bot.next(probe)
				inputs.append(input)
				probe.step(input[0], input[1])
			if probe.state == Sim.State.SUCCESS and probe.touched >= 2:
				break
		var queue := inputs.duplicate()
		var last: Array = [false, Vector2.ZERO]
		main.input_provider = func(_s):
			return queue.pop_front() if not queue.is_empty() else last
		var shots := 0
		var riding := 0
		while not queue.is_empty():
			await physics_frame
			if main.sim.state == Sim.State.RIDING or main.sim.aiming:
				riding += 1
				if (riding == 25 or (m == 0 and riding == 1)) and shots == 0:
					await _save(out, "mec%s_accion" % "ABC"[m])
					shots = 1
		await _save(out, "mec%s_final" % "ABC"[m])
		print("mec ", "ABC"[m], " resultado en pantalla: ", main.sim.cause)
	main.show_help = true
	main.queue_redraw()
	await _save(out, "ayuda")
	quit()

func _save(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
