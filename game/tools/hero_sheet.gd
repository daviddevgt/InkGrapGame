extends SceneTree
## Hoja de referencia del protagonista, dibujada con el mismo código que usa el juego.
##   -s tools/hero_sheet.gd -- ARCHIVO.png

const CELL := Vector2(256, 214)
const BIG := 6.4

## [nombre, estado, velocidad, tirón, edad, extra]
const POSES := [
	["Reposo", Sim.State.WAITING, Vector2.ZERO, Vector2.ZERO, 1.0, ""],
	["Parpadeo", Sim.State.WAITING, Vector2.ZERO, Vector2.ZERO, 3.33, ""],
	["Mira a la izquierda", Sim.State.WAITING, Vector2.ZERO, Vector2.ZERO, 1.0, "izquierda"],
	["Reaparece", Sim.State.WAITING, Vector2.ZERO, Vector2.ZERO, 1.0, "reaparece"],
	["Vuela", Sim.State.FLYING, Vector2(560, -220), Vector2.ZERO, 1.0, ""],
	["Cae", Sim.State.FLYING, Vector2(-220, 640), Vector2.ZERO, 1.0, ""],
	["Disparo", Sim.State.FLYING, Vector2(640, -420), Vector2.ZERO, 1.0, "disparo"],
	["Golpe", Sim.State.RIDING, Vector2(260, 0), Vector2.ZERO, 1.0, "golpe"],
	["Corriente", Sim.State.RIDING, Vector2(250, 0), Vector2.ZERO, 1.0, ""],
	["Corriente rápida", Sim.State.RIDING, Vector2(520, 0), Vector2.ZERO, 1.0, ""],
	["Anclado", Sim.State.ANCHORED, Vector2.ZERO, Vector2.ZERO, 1.0, ""],
	["Arco, media tensión", Sim.State.ANCHORED, Vector2.ZERO, Vector2(-62, 56), 1.0, ""],
	["Arco, tensión máxima", Sim.State.ANCHORED, Vector2.ZERO, Vector2(-112, 112), 1.0, ""],
	["Fallo", Sim.State.FAILED, Vector2.ZERO, Vector2.ZERO, 1.0, "fallo"],
	["Acierto", Sim.State.SUCCESS, Vector2.ZERO, Vector2.ZERO, 1.0, "acierto"],
]

func _init() -> void:
	_run()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280, 800)
	var paper := ColorRect.new()
	paper.color = Color("e9dab6")
	paper.size = Vector2(1280, 800)
	root.add_child(paper)
	var level := Level.load_level("r2-01")
	var heroes := []
	for i in POSES.size() + 1:
		var corner := Vector2(i % 5, i / 5) * Vector2(256, 214) + Vector2(0, 40)
		if i == POSES.size():
			break
		var pose: Array = POSES[i]
		var sim := Sim.new()
		sim.setup(level.mode, level)
		sim.pos = Vector2.ZERO
		sim.target = Vector2(-400 if pose[5] == "izquierda" else 400, -60)
		var hero := HeroView.new()
		hero.sim = sim
		var holder := Node2D.new()
		holder.position = corner + Vector2(CELL.x * 0.52, 104)
		holder.scale = Vector2.ONE * BIG
		holder.add_child(hero)
		root.add_child(holder)
		hero.reset()
		sim.state = pose[1]
		sim.vel = pose[2]
		sim.pull = pose[3]
		sim.speed = pose[2].x
		sim.stroke_id = 0
		sim.s = sim.strokes[0].total * 0.5
		if pose[5] == "disparo":
			hero.react({"tipo": "disparo", "vel": 700.0})
		for k in 90:
			hero.animate(1.0 / 60.0, Vector2.ZERO, false)
		hero._age = pose[4] - 0.02
		match pose[5]:
			"disparo":
				hero.react({"tipo": "disparo", "vel": 700.0})
				hero.animate(0.05, Vector2.ZERO, false)
			"golpe":
				hero.react({"tipo": "contacto", "vel": 700.0, "alineacion": 0.2})
				hero.animate(0.02, Vector2.ZERO, false)
			"reaparece":
				hero.respawn()
				hero.animate(0.09, Vector2.ZERO, false)
			"fallo":
				hero.react({"tipo": "tiempo"})
				hero.animate(0.04, Vector2.ZERO, false)
			"acierto":
				hero.react({"tipo": "meta"})
				hero.animate(0.17, Vector2.ZERO, false, 0.17)
				hero._drawn = Vector2.ZERO
			_:
				hero.animate(0.02, Vector2.ZERO, false)
		heroes.append(hero)
		_label(pose[0], corner + Vector2(0, 180), CELL.x)
	# Última celda: tamaño real de juego, a los zooms de la cámara.
	var corner := Vector2(0, 3 * 214 + 40)
	_label("Tamaño real en 1280 × 800 (zoom 1 · 0,75 · 0,56 · 0,40)", Vector2(0, corner.y + 76), 640)
	var x := 150.0
	for z in [1.0, 0.75, 0.56, 0.40]:
		for dark in [false, true]:
			var at := Vector2(x, corner.y + 40)
			if dark:
				var patch := ColorRect.new()
				patch.color = Color("171717")
				patch.position = at - Vector2(18, 18)
				patch.size = Vector2(36, 36)
				root.add_child(patch)
			var sim := Sim.new()
			sim.setup(level.mode, level)
			sim.pos = Vector2.ZERO
			sim.target = Vector2(400, 0)
			var hero := HeroView.new()
			hero.sim = sim
			var holder := Node2D.new()
			holder.position = at
			holder.scale = Vector2.ONE * z
			holder.add_child(hero)
			root.add_child(holder)
			hero.reset()
			sim.state = Sim.State.FLYING
			sim.vel = Vector2(300, -80)
			for k in 60:
				hero.animate(1.0 / 60.0, Vector2.ZERO, false)
			x += 56.0
		x += 30.0
	_label("Ninja de tinta · hoja de referencia", Vector2(0, 8), 1280)
	for k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()

func _label(text: String, at: Vector2, width: float) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = Vector2(width, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("171717"))
	label.add_theme_font_size_override("font_size", 16)
	root.add_child(label)
