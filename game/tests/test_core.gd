extends SceneTree
## Contenido, reglas, determinismo, guardado, opciones, entrada, composición y sonido.

const M := Vector2(640, 400)
const TMP := "user://prueba_nucleo.json"

var failures := 0

func check(ok: bool, name: String) -> void:
	print(("ok    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1

func make(id: String, mode := -1, generic := false) -> Sim:
	var level := Level.load_level(id)
	var sim := Sim.new()
	sim.setup(level.mode if mode < 0 else mode, level, generic)
	return sim

func catch(sim: Sim) -> void:
	sim.step(false, M)
	for i in 400:
		sim.step(true, M)
		if sim.touched > 0 or sim.is_over():
			return

func replay(id: String, generic := false, path: Array = []) -> Sim:
	var sim := make(id, -1, generic)
	for input in Planner.solution(id):
		sim.step(input[0], Vector2(input[1], input[2]))
		path.append(sim.pos)
	return sim

func put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func content() -> void:
	var order := Level.order()
	check(order.size() >= 4, "hay %d páginas" % order.size())
	var without_ink := 0
	var worst_load := 0.0
	for id in order:
		var started := Time.get_ticks_usec()
		var level := Level.load_level(id)
		var valid := not level.has("errors")
		if valid:
			make(id)
		worst_load = maxf(worst_load, (Time.get_ticks_usec() - started) / 1000.0)
		var a := replay(id)
		var b := replay(id)
		check(valid and level.hint.es != "" or id == "", "%s: válida y con indicación en dos idiomas" % id)
		check(a.state == Sim.State.SUCCESS and a.segment == level.rests.size(), "%s: la solución completa la página" % id)
		check(a.pos == b.pos and str(a.events) == str(b.events), "%s: determinista" % id)
		check(valid and level.size.x > Sim.PAGE.size.x * 2.0 and level.rests.size() >= 3 and level.scenery.size() >= 10,
			"%s: recorrido grande, con descansos y paisaje" % id)
		check(valid and crossing(level) == "", "%s: ninguna pincelada pisa a otra %s" % [id, crossing(level) if valid else ""])
		var plain := replay(id, true)
		if plain.state != Sim.State.SUCCESS:
			without_ink += 1
	print("      carga y preparación de reglas: peor %.1f ms (sin dibujo)" % worst_load)
	check(without_ink * 2 >= order.size(), "tinta: %d de %d soluciones dejan de servir con tinta uniforme" % [without_ink, order.size()])

## Primer par de trazos jugables que se tocan, o "".
func crossing(level: Dictionary) -> String:
	var strokes: Array = level.strokes.map(func(d): return Stroke.new(d))
	for i in strokes.size():
		for j in range(i + 1, strokes.size()):
			for k in strokes[i].points.size():
				var near: Array = strokes[j].closest(strokes[i].points[k])
				if near[0] < (strokes[i].widths[k] + strokes[j].width_at(near[1])) * 0.5:
					return "(trazos %d y %d)" % [i, j]
	return ""

func validation() -> void:
	var base := {"name": {"es": "x", "en": "x"}, "mode": "arco", "spawn": [10, 10],
		"target": {"pos": [50, 50], "radius": 20},
		"strokes": [{"curve": [[100, 100], [150, 150], [250, 150], [300, 100]], "width": [10, 10, 10]}]}
	check(not Level.parse(base).has("errors"), "una página mínima es válida")
	var cases := {"strokes": ["texto", [5], [], [{"curve": [[1, 1], [1, 1], [1, 1], [1, 1]], "width": [10, 10, 10]}],
			[{"curve": [[100, 100], ["a", 1], [2, 2], [3, 3]], "width": [10, 10, 10]}],
			[{"curve": [[100, 100], [150, 150], [250, 150], [300, 100]], "width": [10, "x", 10]}]],
		"target": [3, {"pos": [5000, 1], "radius": 20}, {"pos": [50, 50], "radius": 0}],
		"hazards": [[1], "x"], "spawn": [["a", "b"], null, [1]], "mode": [7, "otro"], "name": ["x", {"es": "x"}],
		"art": [[3], [{"color": "rosa"}]], "require": [3, {"strokes": "dos"}, {"both": 1}], "composition": [4],
		"size": [[10, 10], "x"], "rests": [[3], [{"pos": [50, 50]}]], "scenery": [[{"type": "dragon"}], [4]]}
	var rejected := 0
	var total := 0
	for key in cases:
		for value in cases[key]:
			var d := base.duplicate(true)
			d[key] = value
			total += 1
			if Level.parse(d).has("errors"):
				rejected += 1
			else:
				print("      aceptado por error: ", key, " = ", value)
	check(rejected == total, "rechaza %d de %d páginas dañadas sin fallar" % [rejected, total])
	check(Level.load_level("no-existe").has("errors"), "una página inexistente da error")

func physics() -> void:
	var worst := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for id in Level.order():
		for mode in 3:
			var sim := make(id, mode)
			for k in 150:
				var path: Array = []
				var r := Planner.play(sim, [], rng, Planner.Style.ANY, path)
				var again: Array = []
				sim.reset()
				var previous := sim.pos
				var speed := 0.0
				var since := 99
				for input in r.inputs:
					var touched := sim.touched
					sim.step(input[0], input[1])
					since = 0 if sim.touched > touched else since + 1
					if since <= 6 and sim.state == Sim.State.RIDING:
						worst = maxf(worst, previous.distance_to(sim.pos) - maxf(speed, sim.vel.length()) * Sim.DT)
					previous = sim.pos
					speed = sim.vel.length()
	check(worst <= 14.0, "contacto sin saltos (peor exceso por paso: %.1f px)" % worst)
	var arc := make("p1-02", Sim.Mode.ARC)
	catch(arc)
	check(arc.state == Sim.State.ANCHORED, "arco: al tocar queda anclada")
	arc.step(false, M + Vector2(10, 0))
	check(arc.state == Sim.State.FLYING and arc.vel == Vector2.ZERO, "arco: la zona muerta cancela")
	var both := make("p1-03", Sim.Mode.BOTH)
	catch(both)
	check(both.state == Sim.State.RIDING, "combinado: recorre si no se arrastra")
	both.step(true, M + Vector2(80, 0))
	check(both.state == Sim.State.ANCHORED, "combinado: al arrastrar se ancla")

func storage() -> void:
	Storage.remove(TMP)
	var save := SaveGame.new(TMP)
	var work := {"path": PackedVector2Array([Vector2(1, 2), Vector2(3, 4), Vector2(5, 6), Vector2(7, 8)]),
		"speeds": PackedFloat32Array([1, 2, 3, 4]), "contacts": PackedVector2Array([Vector2(3, 4)])}
	save.record("a", false, 100)
	save.record("a", true, 300, work)
	save.record("a", true, 200, work)
	var again := SaveGame.new(TMP)
	check(again.entry("a").attempts == 3 and again.completed("a") and again.entry("a").best_ticks == 200, "progreso guardado y recuperado")
	var unpacked := SaveGame.unpack(again.entry("a").work)
	check(unpacked.path[-1] == Vector2(7, 8) and unpacked.contacts.size() == 1, "la obra se recupera")
	put(TMP, "{roto")
	var recovered := SaveGame.new(TMP)
	check(recovered.completed("a") and FileAccess.file_exists(TMP + ".dañado"), "guardado dañado: se aparta y se usa la copia")
	Storage.remove(TMP)
	put(TMP, '{"version":2,"pages":{"a":5,"b":{"attempts":"x","completed":1,"work":3},"c":{"completed":true}}}')
	var odd := SaveGame.new(TMP)
	check(odd.entry("a").attempts == 0 and not odd.completed("b") and odd.completed("c") and odd.record("a", true, 5), "entradas extrañas no rompen el guardado")
	check(SaveGame.unpack({"path": [1], "speeds": [], "contacts": []}).is_empty() and SaveGame.unpack({"path": "x"}).is_empty(), "una obra incoherente se descarta")
	var order := PackedStringArray(["a", "b", "c"])
	Storage.remove(TMP)
	var fresh := SaveGame.new(TMP)
	check(fresh.unlocked(order, 0) and not fresh.unlocked(order, 1), "las páginas empiezan cerradas")
	fresh.record("a", true, 1)
	check(fresh.unlocked(order, 1) and not fresh.unlocked(order, 2), "completar abre la siguiente")
	Storage.remove(TMP)
	put(TMP, '{"version":1,"values":{"volume":99,"sensitivity":"x","language":"fr","toggle_grip":true,"bindings":{"grip":"zz"}}}')
	var options := Settings.new(TMP)
	check(options.values.volume == 1.0 and options.values.sensitivity == 1.0 and options.values.language == "es" and options.values.toggle_grip, "opciones fuera de rango vuelven a valores seguros")
	options.apply()
	check(InputMap.action_get_events("grip").size() >= 3, "una asignación ilegible conserva las de fábrica")
	Storage.remove(TMP)

func input() -> void:
	var source := InputSource.new()
	source.sensitivity = 2.0
	source.process(false, Vector2(100, 100))
	source.process(true, Vector2(100, 100))
	var dragged := source.process(true, Vector2(130, 100))
	var released := source.process(false, Vector2(130, 100))
	check(dragged[1] == Vector2(160, 100) and released[1] == Vector2(160, 100) and not released[0], "la sensibilidad escala el tirón, también al soltar")
	source.reset()
	source.sensitivity = 1.0
	source.toggle = true
	var states: Array = []
	for pressed in [true, true, false, false, true, false]:
		states.append(source.process(pressed, Vector2.ZERO)[0])
	check(states == [true, true, true, true, false, false], "alternar: una pulsación agarra y la siguiente suelta")
	InputSource.register({"grip": "k:70"})
	var keys := InputMap.action_get_events("grip").filter(func(e): return e is InputEventKey)
	check(keys.size() == 1 and keys[0].keycode == KEY_F and InputMap.action_get_events("grip").any(func(e): return e is InputEventJoypadButton), "reasignar conserva el mando")
	InputSource.register()
	source.free()

## Recorrido completo y encuadre de cada página.
func framing(id: String) -> void:
	var level := Level.load_level(id)
	var sim := make(id)
	var rests: Array = []
	var rig := CameraRig.new()
	rig.setup(level.size)
	rig.snap(sim.pos, sim.target)
	var hidden := 0.0
	var fastest := 0.0
	var steps := 0
	for input in Planner.solution(id):
		var segment := sim.segment
		sim.step(input[0], Vector2(input[1], input[2]))
		if sim.segment != segment:
			rests.append(sim.pos)
		var before := rig.center
		rig.update(Sim.DT, sim.pos, sim.vel, sim.target, sim.state == Sim.State.ANCHORED, sim.pull)
		fastest = maxf(fastest, before.distance_to(rig.center) / Sim.DT)
		var on_screen := rig.transform() * sim.pos
		hidden = maxf(hidden, maxf(maxf(-on_screen.x, on_screen.x - 1280.0), maxf(-on_screen.y, on_screen.y - 800.0)) + 40.0)
		steps += 1
	check(rests.size() == level.rests.size() and sim.state == Sim.State.SUCCESS, "%s: se pasa por los %d descansos hasta la meta" % [id, level.rests.size()])
	check(hidden <= 0.0, "%s, cámara: la gota queda siempre en pantalla, a 40 px o más del borde" % id)
	check(fastest < 2600.0, "%s, cámara: sin saltos (máximo %.0f px/s)" % [id, fastest])
	var shown := true
	for k in level.rests.size() + 1:
		var s := make(id)
		s.start_segment(k)
		rig.snap(s.pos, s.target)
		shown = shown and rig.visible_rect().grow(-20.0).has_point(s.target)
		var upward: bool = s.target.y + s.target_radius + Sim.RADIUS < s.spawn.y
		if upward:
			print("      tramo %d: la meta está más alta que la salida (Corriente sola no puede, por energía)" % (k + 1))
	check(shown, "%s, cámara: desde cada descanso se ve la meta siguiente" % id)

func journey() -> void:
	for page in Level.order():
		framing(page)
	var id := "c2-01"
	var level := Level.load_level(id)
	var fixed := CameraRig.new()
	fixed.setup(Sim.PAGE.size)
	fixed.snap(Vector2(60, 60), Vector2(1200, 700))
	fixed.update(0.5, Vector2(1200, 60), Vector2(900, 900), Vector2(60, 700), true, Vector2(100, 0))
	check(fixed.zoom == 1.0 and fixed.center == Sim.PAGE.size * 0.5, "cámara: en una página de una pantalla no se mueve")

	var s := make(id)
	for input in Planner.solution(id):
		s.step(input[0], Vector2(input[1], input[2]))
		if s.segment == 1:
			break
	check(s.state == Sim.State.WAITING and s.pos == level.rests[0].pos, "descanso: la gota queda quieta en el sello")
	s.step(false, M)
	s.step(true, M)
	for i in 900:
		s.step(false, M)
		if s.is_over():
			break
	check(s.state == Sim.State.FAILED and s.segment == 1, "descanso: fallar no devuelve al principio")
	s.reset()
	check(s.pos == level.rests[0].pos and s.segment == 1, "descanso: reintentar empieza en él")
	var resumed := make(id)
	resumed.start_segment(1)
	check(resumed.pos == s.pos and resumed.target == s.target, "descanso: empezar desde un guardado es equivalente")

	var knot := make(id)
	knot.start_segment(3)
	var tome := -1
	for i in knot.strokes.size():
		if knot.strokes[i].tome and tome < 0:
			tome = i
	knot.step(false, M)
	knot.step(true, M)
	for i in 900:
		knot.step(true, M)
		if knot.is_over():
			break
	check(knot.state == Sim.State.RIDING and knot.stroke_id == tome and knot.s == knot.strokes[tome].total and knot.speed == 0.0, "remate: el nudo detiene la gota mientras se mantiene")
	knot.step(true, M + Vector2(0, 90))
	check(knot.state == Sim.State.ANCHORED and knot.positioned == 1, "remate: desde el nudo se puede tensar, y cuenta como combinar")

	var other := SaveGame.new(TMP)
	other.checkpoint(id, 2, {"path": PackedVector2Array([Vector2(1, 1), Vector2(2, 2)]), "speeds": PackedFloat32Array([1, 2]), "contacts": PackedVector2Array()})
	var loaded := SaveGame.new(TMP)
	check(loaded.entry(id).segment == 2 and not SaveGame.unpack(loaded.entry(id).partial).is_empty(), "descanso: se guarda con lo pintado")
	loaded.record(id, true, 10)
	check(loaded.entry(id).segment == 0 and loaded.entry(id).partial.is_empty(), "descanso: completar la página lo borra")
	check(loaded.unlocked(PackedStringArray(["a", "b", "c"]), 2, PackedStringArray(["c"])), "la primera página de un capítulo está abierta")
	Storage.remove(TMP)

func presentation() -> void:
	for id in ["p1-01", "c2-01", "p1-02"]:
		var level := Level.load_level(id)
		var path: Array = []
		replay(id, false, path)
		var work := {"path": PackedVector2Array(path), "speeds": PackedFloat32Array(), "contacts": PackedVector2Array()}
		work.speeds.resize(path.size())
		var a := Composition.build(level.composition, work)
		var b := Composition.build(level.composition, work)
		var follows := true
		for p in a[0].points:
			follows = follows and work.path.has(p)
		check(a.size() > 5 and str(a) == str(b) and follows, "%s: la composición '%s' sigue la trayectoria y es estable" % [id, level.composition])
	var complete := true
	for key in Texts.all():
		for language in Texts.LANGUAGES:
			complete = complete and str(Texts.all()[key].get(language, "")) != ""
	var regex := RegEx.create_from_string('Texts\\.t\\("([a-z_.]+[a-z])"[),]')
	for file in ["res://app/main.gd", "res://app/page_card.gd"]:
		for found in regex.search_all(FileAccess.get_file_as_string(file)):
			complete = complete and Texts.all().has(found.get_string(1))
	check(complete, "textos completos en los dos idiomas")
	var written := FileAccess.get_file_as_string("res://content/texts.json") + FileAccess.get_file_as_string("res://content/chapters.json")
	for page in Level.order():
		written += FileAccess.get_file_as_string(Level.file_of(page))
	var missing := ""
	for k in written.length():
		var code := written.unicode_at(k)
		if code > 31 and not Ui.BODY.has_char(code) and not missing.contains(written[k]):
			missing += written[k]
	check(missing == "", "la fuente cubre todos los textos %s" % missing)
	var brush := true
	for k in "Ink Grap".length():
		brush = brush and Ui.BRUSH.has_char("Ink Grap".unicode_at(k))
	check(brush, "la fuente de pincel cubre el nombre del juego")

func _init() -> void:
	content()
	validation()
	physics()
	storage()
	input()
	presentation()
	journey()
	print("fallos: ", failures)
	quit(1 if failures > 0 else 0)
