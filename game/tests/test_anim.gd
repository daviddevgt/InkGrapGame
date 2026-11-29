extends SceneTree
## La animación: estable a cualquier tasa de refresco, acotada y sin tocar el juego.
##   -s tests/test_anim.gd

var failures := 0

func check(ok: bool, name: String) -> void:
	print(("ok    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1

func springs() -> void:
	for damping in [0.35, 0.7, 1.0]:
		var ends: Array = []
		for fps in [24, 60, 144]:
			var s := Motion.Spring.new(5.0, damping)
			s.value = 1.0
			s.speed = -3.0
			s.goal = 0.2
			for i in fps / 2:
				s.step(1.0 / fps)
			ends.append(s.value)
		check(absf(ends[0] - ends[1]) < 0.0001 and absf(ends[2] - ends[1]) < 0.0001,
			"muelle (amortiguación %.2f): mismo resultado a 24, 60 y 144 fps" % damping)
	var calm := Motion.Spring.new(4.0, 0.5)
	calm.value = 3.0
	for i in 600:
		calm.step(1.0 / 60.0)
	check(absf(calm.value) < 0.001 and absf(calm.speed) < 0.01, "muelle: acaba quieto en su meta")
	check(Motion.chance(12.0) == Motion.chance(12.0) and Motion.chance(12.0) != Motion.chance(13.0),
		"el azar sale de su semilla")

## Todo lo que la vista podría estropear.
static func fingerprint(sim: Sim) -> String:
	return str([sim.state, sim.pos, sim.vel, sim.tick, sim.moving, sim.stroke_id, sim.last_id, sim.s, sim.speed,
		sim.side, sim.offset, sim.origin, sim.pull, sim.segment, sim.touched, sim.launches, sim.releases,
		sim.target, sim.spawn, sim.mode, sim.events.size()])

func make_view(id: String) -> Array:
	var level := Level.load_level(id)
	var sim := Sim.new()
	sim.setup(level.mode, level)
	var view := LevelView.new()
	view.manual = false
	view.page_id = id
	root.add_child(view)
	view.setup(sim, level)
	view.set_process(false)
	return [view, sim]

## Juega la solución entera animando la vista: la simulación no debe notar nada.
func untouched() -> void:
	for id in Level.order():
		var made := make_view(id)
		var view: LevelView = made[0]
		var sim: Sim = made[1]
		var level := Level.load_level(id)
		var twin := Sim.new()
		twin.setup(level.mode, level)
		var same := true
		var peak := 0
		var finite := true
		var worst_stretch := 0.0
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions/%s.json" % id))
		for segment in data.segments.size():
			sim.start_segment(segment)
			twin.start_segment(segment)
			view.restart()
			var n := 0
			for v in data.segments[segment]:
				view.holding = v[0]
				sim.step(v[0], Vector2(v[1], v[2]))
				twin.step(v[0], Vector2(v[1], v[2]))
				view.advance()
				n += 1
				if n % 2 == 0:
					var before := fingerprint(sim)
					view._process(1.0 / 60.0)
					same = same and fingerprint(sim) == before
					var frame: Transform2D = view._hero._frame()
					finite = finite and frame.is_finite() and view.camera.transform().is_finite()
					worst_stretch = maxf(worst_stretch, frame.get_scale().abs().x / HeroView.UNIT)
					peak = maxi(peak, view._fx.alive())
				if sim.segment != segment or sim.is_over():
					break
			same = same and fingerprint(sim) == fingerprint(twin)
		check(same and sim.state == Sim.State.SUCCESS, "%s: animar no cambia la simulación" % id)
		check(finite and worst_stretch < 2.2 and peak <= InkFx.CAPACITY,
			"%s: deformaciones y efectos acotados (estirón %.2f, %d partículas)" % [id, worst_stretch, peak])
		view.free()

## El protagonista llega a la misma postura a cualquier tasa de refresco.
func frame_rates() -> void:
	var level := Level.load_level("r2-01")
	var states := [
		["reposo", Sim.State.WAITING, Vector2.ZERO, Vector2.ZERO],
		["vuelo", Sim.State.FLYING, Vector2(520, -300), Vector2.ZERO],
		["corriente", Sim.State.RIDING, Vector2(300, 0), Vector2.ZERO],
		["arco", Sim.State.ANCHORED, Vector2.ZERO, Vector2(-90, 100)]]
	for pose in states:
		var results: Array = []
		for fps in [30, 60, 120]:
			var sim := Sim.new()
			sim.setup(level.mode, level)
			var hero := HeroView.new()
			hero.sim = sim
			root.add_child(hero)
			hero.reset()
			sim.state = pose[1]
			sim.vel = pose[2]
			sim.pull = pose[3]
			sim.speed = pose[2].x
			sim.stroke_id = 0
			sim.s = sim.strokes[0].total * 0.4
			for i in fps * 6:
				hero.animate(1.0 / fps, sim.pos, false)
			results.append([hero._frame(), hero._tails[2].angles.duplicate(), hero._gestures, hero._blinks])
			hero.free()
		var ok := true
		for r in [results[0], results[2]]:
			var a: Transform2D = r[0]
			var b: Transform2D = results[1][0]
			ok = ok and a.x.distance_to(b.x) < 0.004 and a.y.distance_to(b.y) < 0.004 and a.origin.distance_to(b.origin) < 0.5
			ok = ok and absf(angle_difference(r[1][-1], results[1][1][-1])) < 0.08
			ok = ok and r[2] == results[1][2] and r[3] == results[1][3]
		check(ok, "protagonista en %s: igual a 30, 60 y 120 fps" % pose[0])

func idle_life() -> void:
	var level := Level.load_level("r2-01")
	var sim := Sim.new()
	sim.setup(level.mode, level)
	var hero := HeroView.new()
	hero.sim = sim
	root.add_child(hero)
	hero.reset()
	var gestures := {}
	var eyes := {}
	var gaps: Array = []
	var last := 0
	var since := 0.0
	var farthest := 0.0
	for i in 60 * 90:
		hero.animate(1.0 / 60.0, sim.pos, false)
		eyes[hero._eyes()] = true
		since += 1.0 / 60.0
		if hero._gesture != "":
			gestures[hero._gesture] = true
		if hero._blinks != last:
			last = hero._blinks
			gaps.append(snappedf(since, 0.1))
			since = 0.0
		farthest = maxf(farthest, hero._drawn.distance_to(sim.pos))
	var unique := {}
	for g in gaps:
		unique[g] = true
	check(gestures.size() >= 4, "reposo: varios gestos distintos (%s)" % [gestures.keys()])
	check(gaps.size() > 15 and unique.size() > 8, "reposo: parpadea a intervalos desiguales")
	check(farthest < 8.0, "reposo: los gestos no la separan de su sitio (%.1f px)" % farthest)
	hero.free()

func contact_force() -> void:
	var soft := HeroView.impact(180.0, 0.95)
	var middle := HeroView.impact(480.0, 0.6)
	var hard := HeroView.impact(850.0, 0.1)
	check(soft < 0.12 and middle > soft + 0.2 and hard > middle + 0.2 and hard <= 1.0,
		"el golpe crece con la velocidad contra el trazo (%.2f, %.2f, %.2f)" % [soft, middle, hard])

func effects() -> void:
	var fx := InkFx.new()
	root.add_child(fx)
	for i in 60:
		fx.contact(Vector2(i, 0), Vector2.UP, Vector2(300, 0), 1.0)
	check(fx.alive() <= InkFx.CAPACITY, "efectos: el depósito no crece")
	for i in 600:
		fx.advance(1.0 / 60.0)
	check(fx.alive() == 0, "efectos: todos se apagan solos")
	var paths: Array = []
	for fps in [30, 144]:
		fx.clear()
		fx.launch(Vector2.ZERO, Vector2.RIGHT, 0.8)
		var t := 0.0
		for i in fps / 5:
			fx.advance(1.0 / fps)
		paths.append(fx.place(0))
	check(paths[0].distance_to(paths[1]) < 6.5, "efectos: la misma trayectoria a 30 y 144 fps")
	fx.enabled = false
	fx.disperse(Vector2.ZERO, Vector2.ZERO)
	check(fx.alive() == 0, "efectos: desactivados no emiten")
	fx.free()

func camera() -> void:
	var rig := CameraRig.new()
	rig.setup(Vector2(4000, 3000))
	rig.snap(Vector2(2000, 1500), Vector2(2600, 1500))
	var rest := rig.transform()
	rig.kick(Vector2(300, 0), 1.0)
	var moved := 0.0
	var zoomed := 1.0
	for i in 60:
		rig.advance_effects(1.0 / 120.0)
		moved = maxf(moved, rig.shake().length())
		zoomed = maxf(zoomed, rig.transform().get_scale().x / rest.get_scale().x)
	check(moved > 1.0 and moved <= CameraRig.MAX_SHAKE * 1.1 and zoomed <= 1.0 + CameraRig.MAX_PUNCH + 0.0001,
		"cámara: la sacudida es pequeña (%.1f px)" % moved)
	check(rig.shake() == Vector2.ZERO and rig.transform().is_equal_approx(rest), "cámara: termina enseguida")
	rig.kick(Vector2(4, 0))
	rig.calm()
	check(rig.shake() == Vector2.ZERO, "cámara: al apuntar no queda sacudida")
	var ends: Array = []
	for fps in [30, 60, 144]:
		rig.snap(Vector2(2000, 1500), Vector2(2600, 1500))
		for i in fps:
			rig.update(1.0 / fps, Vector2(2000, 1500), Vector2(500, 200), Vector2(3200, 2000), false, Vector2.ZERO)
		ends.append([rig.center, rig.zoom])
	check(ends[0][0].distance_to(ends[1][0]) < 6.0 and ends[2][0].distance_to(ends[1][0]) < 4.0
		and absf(ends[0][1] - ends[2][1]) < 0.01, "cámara: sigue igual a 30, 60 y 144 fps")

func scenery() -> void:
	var valid := true
	var spots := 0
	for id in Level.order():
		var d := Ambient.page(id)
		var level := Level.load_level(id)
		valid = valid and not d.is_empty()
		for key in ["faroles", "luces", "claros"]:
			for item in d.get(key, []):
				spots += 1
				valid = valid and Rect2(Vector2.ZERO, level.size).grow(200.0).has_point(Vector2(item.pos[0], item.pos[1]))
	check(valid and spots > 20, "cada recorrido tiene su ambiente, dentro de la página")
	var made := make_view("r6-01")
	var view: LevelView = made[0]
	view.reduce_effects = true
	view._process(1.0 / 60.0)
	check(not view._life.visible and not view._fx.enabled, "reducir efectos apaga ambiente y salpicaduras")
	view.reduce_effects = false
	view.high_contrast = true
	view._process(1.0 / 60.0)
	check(not view._life.visible, "alto contraste quita el ambiente")
	var order := view.get_children()
	check(order.find(view._life) < order.find(view._ink) and order.find(view._life) < order.find(view._top),
		"el ambiente queda detrás de trazos, manchas y sellos")
	view.free()

## Lo que se mece en las láminas nunca está bajo un trazo ni junto a un sello.
func wind() -> void:
	for id in Level.order():
		var level := Level.load_level(id)
		var layers: Dictionary = Ambient.page(id).get("viento", {})
		var worst := 0.0
		var moving := 0
		for layer in layers:
			var info: Dictionary = layers[layer]
			var mask: Image = (load(LevelView.WIND + info.file + ".png") as Texture2D).get_image()
			var area := Rect2(info.origin[0], info.origin[1], info.size[0], info.size[1])
			var weight := func(p: Vector2) -> float:
				var px := Vector2i((p - area.position) / area.size * Vector2(mask.get_size()))
				return mask.get_pixelv(px).r if Rect2i(Vector2i.ZERO, mask.get_size()).has_point(px) else 0.0
			for data in level.strokes:
				var st := Stroke.new(data)
				for p in st.points:
					worst = maxf(worst, weight.call(p))
			for goal in level.rests + [{"pos": level.target}, {"pos": level.spawn}]:
				worst = maxf(worst, weight.call(goal.pos))
			for y in range(0, mask.get_height(), 4):
				for x in range(0, mask.get_width(), 4):
					if mask.get_pixel(x, y).r > 0.1:
						moving += 1
		check(not layers.is_empty() and moving > 100, "%s: hay paisaje pintado que se mueve" % id)
		check(worst < 0.04, "%s: nada se mueve bajo los trazos ni los sellos (%.3f)" % [id, worst])
	var made := make_view("r4-01")
	var view: LevelView = made[0]
	view._process(1.0 / 60.0)
	check(not view._winds.is_empty() and view._winds[0].get_shader_parameter("strength") == 1.0, "las láminas llevan viento")
	view.reduce_effects = true
	view._process(1.0 / 60.0)
	check(view._winds[0].get_shader_parameter("strength") == 0.0, "reducir efectos detiene el viento")
	view.free()

## Mientras se juega, un trazo solo cambia si se tensa o vibra tras un disparo.
func steady_strokes() -> void:
	var made := make_view("r2-01")
	var view: LevelView = made[0]
	var sim: Sim = made[1]
	var meshes: Array = view._views.map(func(v): return v.mesh)
	var unwritten := 0
	var moved := 0
	var frames := 0
	var n := 0
	# Se empieza a jugar de inmediato, sin esperar a que la página termine de escribirse.
	for v in Planner.solution("r2-01"):
		sim.step(v[0], Vector2(v[1], v[2]))
		view.advance()
		n += 1
		if n % 2 != 0 or sim.state == Sim.State.WAITING:
			continue
		view._process(1.0 / 60.0)
		frames += 1
		for i in view._views.size():
			var stroke: StrokeView = view._views[i]
			if stroke.material.get_shader_parameter("reveal") < 0.999:
				unwritten += 1
			var bow: bool = sim.state == Sim.State.ANCHORED and sim.stroke_id == i
			var twang: bool = view._twang.get("id", -1) == i
			if stroke.mesh != meshes[i]:
				if not bow and not twang and stroke._deformed:
					moved += 1
				meshes[i] = stroke.mesh
	check(frames > 500 and unwritten == 0, "jugando, ningún trazo se está escribiendo todavía")
	check(moved == 0, "jugando, los trazos no se mueven salvo al tensar o tras un disparo (%d)" % moved)
	view.free()

## El título acaba escrito entero y los botones, quietos y legibles.
func menus() -> void:
	var title := TitleArt.new()
	root.add_child(title)
	var seals := [0]
	title.stamped.connect(func(_at, _radius): seals[0] += 1)
	title.play(true)
	check(title.progress == 0.0 and title.writing(), "el título empieza sin escribir")
	for i in 240:
		title._process(1.0 / 60.0)
	check(title.progress >= 1.05 and not title.writing() and seals[0] == 1, "el título se escribe entero y el sello cae una vez")
	title.free()
	var fired := [0]
	var button := Ui.button("Prueba", func(): fired[0] += 1) as InkButton
	root.add_child(button)
	button.appear(0.2)
	button.pressed.emit()
	check(fired[0] == 1, "un botón responde antes de terminar de entrar")
	button._choose(true)
	for i in 60:
		button._process(1.0 / 60.0)
	check(button._pick == 1.0 and button._enter == 1.0 and button.self_modulate.a == 1.0
		and button.get_theme_color("font_color") == Palette.of("gofun"), "la pincelada llega al final y la letra queda clara")
	button.free()
	var scene := MenuScene.new()
	root.add_child(scene)
	scene._process(1.0 / 60.0)
	check(scene.life.visible and not scene.cover.still, "la portada está viva en el título")
	var cells: int = scene.cover.moving_cells.size() + scene.cover.still_cells.size()
	var covered := 0.0
	for cell in scene.cover.moving_cells + scene.cover.still_cells:
		covered += cell.get_area()
	var size: Vector2 = scene.cover.texture.get_size()
	check(scene.cover.moving_cells.size() * 2 < cells and absf(covered - size.x * size.y) < 1.0,
		"el viento solo recorre parte de la portada, sin huecos (%d de %d casillas)" % [scene.cover.moving_cells.size(), cells])
	scene.resting = true
	scene._process(1.0 / 60.0)
	check(not scene.life.visible and scene.cover.still, "fuera del título la portada descansa")
	scene.resting = false
	scene.reduce_effects = true
	scene._process(1.0 / 60.0)
	check(not scene.life.visible and scene.cover.still, "reducir efectos aquieta la portada")
	scene.free()

func pause() -> void:
	var made := make_view("r2-01")
	var view: LevelView = made[0]
	var sim: Sim = made[1]
	sim.step(false, Vector2.ZERO)
	for i in 40:
		sim.step(true, Vector2(640, 400))
		view.advance()
	view._process(1.0 / 60.0)
	view.frozen = true
	var at := view.drop_position()
	var age: float = view._hero._age
	for i in 30:
		view._process(1.0 / 60.0)
	check(view.drop_position() == at and view._hero._age == age, "en pausa la gota y su animación se detienen")
	view.free()

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	springs()
	contact_force()
	effects()
	camera()
	frame_rates()
	idle_life()
	untouched()
	scenery()
	wind()
	steady_strokes()
	menus()
	pause()
	print("fallos: ", failures)
	quit(1 if failures > 0 else 0)
