extends SceneTree
## Catálogo, director, música adaptativa y respuesta a partidas repetidas. Sin pantalla.
## Comprueba cuándo y cuánto suena; no cómo suena.

const STEP := 1.0 / 120.0
var failures := 0
var audio: AudioDirector

func check(ok: bool, name: String) -> void:
	print(("ok    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1

func _init() -> void:
	_run()

func run_time(seconds: float) -> void:
	for i in int(seconds / STEP):
		audio.advance(STEP)

func catalog() -> void:
	var files := {}
	for e in audio.catalog.eventos.values():
		for f in (e.variantes.values() if e.has("variantes") else [e.archivos]):
			for file in f:
				files[file] = false
	for e in audio.catalog.bucles.values():
		files[e.archivo] = true
	for e in audio.catalog.remates.values():
		files[e.archivo] = false
	for t in AudioDirector.read_data("musica.json").pistas.values():
		for file in t.capas.values():
			files[file] = true
	var landscapes := AudioDirector.read_data("paisajes.json")
	var details := true
	for id in landscapes.regiones:
		files["ambiente/%s.ogg" % id] = true
		for d in landscapes.regiones[id].detalles:
			details = details and audio.catalog.eventos.has(d.sonido)
	check(details, "cada detalle de un paisaje existe en el catálogo")
	var sound := true
	var looped := true
	for file in files:
		var stream := load(AudioDirector.ASSETS + file) as AudioStream
		sound = sound and stream != null and stream.get_length() > 0.04
		if files[file]:
			looped = looped and stream is AudioStreamOggVorbis
	check(sound, "%d archivos referenciados existen y tienen duración" % files.size())
	check(looped, "todos los bucles son OGG")
	var manifest := AudioDirector.read_data("manifiesto.json")
	var listed := {}
	var complete := true
	for r in manifest.recursos:
		listed[r.archivo] = true
		for key in ["nombre", "tipo", "procedencia", "licencia", "herramienta", "modificaciones", "uso"]:
			complete = complete and str(r.get(key, "")) != ""
	for file in files:
		complete = complete and listed.has(AudioDirector.ASSETS + file)
	check(complete and listed.size() == files.size(), "%d recursos registrados, todos usados y con procedencia y uso" % listed.size())
	var pages := true
	for id in landscapes.paginas:
		var level := Level.load_level(id)
		pages = pages and landscapes.paginas[id].size() == level.rests.size() + 1
	check(pages, "cada tramo de una página tiene paisaje")

func director() -> void:
	check(AudioServer.get_bus_index("Musica") > 0 and AudioServer.get_bus_index("Ambiente") > 0
		and AudioServer.get_bus_index("Efectos") > 0, "hay canales de música, ambiente y efectos")
	var buses := AudioServer.bus_count
	AudioDirector.ensure_buses()
	check(AudioServer.bus_count == buses, "repetir la preparación no duplica canales")
	check(audio.event("ancla") and not audio.event("ancla"), "un evento repetido al instante se descarta")
	for i in 12:
		run_time(0.06)
		audio.event("contacto", {"variante": "fino"})
	check(audio.playing_count("contacto") <= int(audio.catalog.eventos.contacto.max), "un sonido no se acumula por encima de su máximo")
	check(not audio.event("contacto", {"variante": "inexistente"}), "una variante desconocida no suena")
	run_time(1.0)
	audio.event("sello")
	for id in ["ui_aceptar", "gota", "cana", "pajaro", "campana", "ancla", "suelta", "extremo", "cancela",
			"remate", "disparo", "fallo", "llegada", "pagina", "tirante", "ui_volver", "ui_foco", "ave_lejana"]:
		run_time(0.01)
		audio.event(id, {"variante": {"disparo": "suave", "fallo": "fuera", "tirante": 1}.get(id, "")})
	check(audio.playing_count("sello") == 1, "los detalles no roban la voz de un sonido importante")
	audio.loop("vuelo", 1.0)
	run_time(0.3)
	check(audio.levels.vuelo > 0.9, "un bucle entra")
	audio.stop_loops()
	check(audio.levels.vuelo == 0.0 and audio.playing_count("sello") == 1, "reintentar calla bucles sin cortar efectos")
	audio.silence_gameplay()
	check(audio.playing_count("sello") == 0, "pausar corta los efectos de la jugada")
	audio.music("menu")
	audio.ambience("estudio")
	run_time(2.5)
	audio.music("travesia")
	run_time(0.5)
	check(audio.track_playing("menu") and audio.track_playing("travesia"), "al cambiar de pista se funden las dos")
	run_time(2.0)
	check(not audio.track_playing("menu") and audio.track_playing("travesia"), "terminado el fundido queda una")
	audio.music("travesia")
	run_time(0.1)
	check(audio.track_playing("travesia"), "pedir la misma pista no la reinicia")
	audio.layers({"corriente": 1.0, "arco": 1.0})
	run_time(0.1)
	var early: float = audio.layer_level("arco")
	run_time(0.6)
	check(early > 0.0 and early < 0.6 and audio.layer_level("arco") > 0.95, "las capas suben en rampa, no de golpe")
	audio.layers({"corriente": 0.0, "arco": 0.0})
	run_time(0.5)
	check(audio.layer_level("corriente") > 0.5, "las capas se retiran despacio")
	audio.stinger("descubrimiento")
	audio.stinger("final")
	check(not audio.stinger_playing("descubrimiento") and audio.stinger_playing("final"), "dos remates largos no se apilan")
	audio.set_paused(true)
	check(audio.track_playing("travesia"), "la música sobrevive a la pausa")
	audio.set_paused(false)
	audio.ambience("rio")
	run_time(1.0)
	audio.ambience("bambu")
	run_time(5.0)
	var beds := audio.get_children().filter(func(p): return p is AudioStreamPlayer and p.bus == "Ambiente" and p.playing \
		and p.stream is AudioStreamOggVorbis)
	check(beds.size() == 1, "tras cruzar paisajes queda un solo ambiente")
	var before: int = audio.played.get("cana", 0)
	run_time(40.0)
	check(audio.played.get("cana", 0) > before, "el paisaje añade detalles con el tiempo")
	for i in 200:
		audio.music("travesia" if i % 2 else "menu")
		audio.ambience("rio" if i % 3 else "pinos")
		audio.set_paused(i % 5 == 0)
		audio.silence_gameplay()
		audio.advance(STEP)
	audio.set_paused(false)
	var count := audio.get_child_count()
	check(count == AudioDirector.VOICES + audio.catalog.bucles.size() + audio.catalog.remates.size() + 4,
		"reinicios y cambios rápidos no crean reproductores (%d)" % count)

func mood() -> void:
	var m := MusicMood.new()
	var idle := m.mix({"state": "wait"}, STEP)
	check(idle.base == 1.0 and idle.pulso == 0.0 and idle.arco == 0.0 and idle.canto == 0.0, "en reposo solo suena la base")
	for kind in ["contacto", "disparo", "contacto", "disparo", "contacto"]:
		m.event(kind)
	var chained := m.mix({"state": "fly", "speed": 0.8}, STEP)
	check(chained.pulso > 0.8 and chained.canto > 0.8, "encadenar enciende percusión y melodía")
	var drawing := m.mix({"state": "draw", "pull": 0.8}, STEP)
	check(drawing.arco > 0.8 and drawing.pulso < chained.pulso, "tensar sube el trémolo y retira el ritmo")
	m.mix({"state": "wait"}, 20.0)
	check(m.energy == 0.0, "el impulso se apaga con el tiempo")
	m = MusicMood.new()
	m.event("contacto")
	m.event("suelta")
	m.event("contacto")
	m.event("ancla")
	var armed := m.event("disparo")
	check(not armed and m.event("contacto"), "Corriente y un Arco certero premian al llegar")
	m.event("disparo")
	check(not m.event("contacto"), "el premio no se repite en el mismo intento")
	m = MusicMood.new()
	m.event("contacto")
	m.event("ancla", false)
	m.event("disparo")
	check(not m.event("contacto"), "usar solo Arco no activa el enlace")
	m.event("ancla", true)
	m.event("disparo")
	m.event("fuera")
	check(not m.event("contacto"), "fallar anula el premio pendiente")

## Repite las soluciones guardadas y comprueba que cada suceso suena una vez, en su paso.
func replays() -> void:
	var sound := SimAudio.new(audio)
	var expected := {"contacto": "contacto", "ancla": "ancla", "disparo": "disparo", "suelta": "suelta",
		"extremo": "extremo", "meta": "llegada", "descanso": "llegada"}
	for id in Level.order():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
		var level := Level.load_level(id)
		var sim := Sim.new()
		sim.setup(level.mode, level)
		sound.open(id, 0, false)
		var on_time := true
		var queue := Planner.solution(id)
		var segments := {}
		while not sim.is_over() and not queue.is_empty():
			var input: Array = queue.pop_front()
			var seen := sim.events.size()
			var before := audio.played.duplicate()
			sim.step(input[0], Vector2(input[1], input[2]))
			sound.update(sim, STEP)
			audio.advance(STEP)
			for e in sim.events.slice(seen):
				if expected.has(e.tipo):
					var name: String = expected[e.tipo]
					# La espera mínima del catálogo puede unir dos sucesos casi simultáneos.
					on_time = on_time and (audio.played.get(name, 0) == before.get(name, 0) + 1
						or audio.clock - audio._last.get(name, -9.0) < audio.catalog.eventos[name].espera)
			segments[audio.region] = true
		check(sim.state == Sim.State.SUCCESS and on_time, "%s: cada suceso suena en su paso, una vez" % id)
		if id == "r2-01":
			check(data != null and segments.size() == 5, "el acantilado recorre sus cinco paisajes")
		for i in 90:
			sound.tick_after(sim, STEP)
			audio.advance(STEP)
		check(audio.levels.values().max() == 0.0, "%s: al terminar no queda ningún bucle" % id)

func _run() -> void:
	audio = AudioDirector.new()
	root.add_child(audio)
	await process_frame
	# El tiempo lo avanza la prueba.
	audio.set_process(false)
	catalog()
	director()
	mood()
	replays()
	audio.queue_free()
	await process_frame
	print("fallos: ", failures)
	quit(1 if failures > 0 else 0)
