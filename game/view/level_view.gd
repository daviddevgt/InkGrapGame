class_name LevelView
extends Node2D
## Dibuja una página a partir del estado de la simulación. No contiene reglas.
## La posición se interpola entre pasos para que el movimiento sea fluido.

const WRITE_TIME := 0.45
const PAINT_TIME := 1.3
const INTRO_SHOW := 1.6      # la obra entera mientras se desenrolla
const INTRO_TRAVEL := 1.5    # recorrido hasta el punto de partida
const FINALE_TIME := 2.6     # alejamiento final para ver la obra
const SILK := 34.0           # montura del rollo, arriba y abajo
const TOUR_GO := 0.9         # panorámica hasta el reto siguiente
const TOUR_HOLD := 0.9
const TOUR_BACK := 0.7
const PLATES := "res://arte/laminas/"
const BLOT: Texture2D = preload("res://arte/mancha.png")
const BLOT_BODY := 0.7       # radio del cuerpo respecto a medio lado de la textura

var sim: Sim
var pointer := Vector2.ZERO
var holding := false
var reduce_effects := false
var high_contrast := false

var camera := CameraRig.new()
var journey := false         # recorrido mayor que una pantalla
var _from := []              # encuadre de partida de una transición
var _intro := -1.0
var _finale := -1.0
var _tour := -1.0            # vista previa del tramo siguiente
var _tour_to: Array = []
var _views_by_segment: Array = []
var _plates: Array = []      # {"node", "home", "depth"}
var _revealed := 0.0         # hasta dónde se ha desplegado el rollo
var _reveal_goal := 0.0
var _segment := 0
var _goals: Array = []

var _static := Node2D.new()   # papel y escenario
var _baked := BakedCanvas.new()
var _art := Control.new()     # láminas pintadas, recortadas al manuscrito
var _done := Node2D.new()    # pinceladas de los tramos ya logrados
var _paint := Node2D.new()
var _ink := Node2D.new()
var _top := Node2D.new()
var _views: Array = []
var _style := "tinta"
var _previous := Vector2.ZERO
var _current := Vector2.ZERO
var _path := PackedVector2Array()
var _speeds := PackedFloat32Array()
var _contacts := PackedVector2Array()
var _ghost := PackedVector2Array()
var _miss: Array = []           # [posición más cercana, meta] del último fallo
var _seen := 0
var _age := 0.0                 # desde que se abrió la página
var _stamp := -1.0              # desde el acierto
var _squash := 0.0
var _squash_speed := 0.0
var _twang := {}                # vibración del trazo recién soltado
var _splats: Array = []         # {"p", "age", "spread", "seed"}
var _since_fail := 0.0
var last_work := {}
var _total := {}

func _ready() -> void:
	for node in [_static, _baked, _art, _done, _paint, _ink, _top]:
		add_child(node)
	_top.draw.connect(_draw_top)

func setup(simulation: Sim, level: Dictionary) -> void:
	sim = simulation
	_style = level.composition
	camera.setup(sim.size)
	journey = sim.size.x > CameraRig.VIEW.x or sim.size.y > CameraRig.VIEW.y
	_goals = sim.goals
	_baked.clear()
	for group in [_static, _art, _done, _paint, _ink]:
		for child in group.get_children():
			child.free()
	_hang_plates(level)
	_views_by_segment = level.get("views", [])
	_frame_segment(sim.segment)
	_tour = -1.0
	var content := _paint_static(level)
	if manual:
		for node in content:
			_static.add_child(node)
	else:
		_baked.bake(content, sim.size)
	_views.clear()
	for k in sim.strokes.size():
		var view := StrokeView.new()
		_ink.add_child(view)
		view.setup(sim.strokes[k], k)
		view.set_param("plain", 1.0 if high_contrast else 0.0)
		view.set_param("reveal", 1.0 if reduce_effects else 0.0)
		_views.append(view)
	_ghost = PackedVector2Array()
	_miss = []
	_age = 0.0
	last_work = {}
	_total = {}
	_path = PackedVector2Array()
	_intro = -1.0
	_finale = -1.0
	_segment = sim.segment
	restart()
	_reveal_goal = _reveal_for(sim.segment)
	_revealed = _reveal_goal
	if not _goals.is_empty():
		camera.snap(sim.pos, sim.target)
	_apply_camera()

## La cámara se mueve a mano (editor).
var manual := false

## Láminas pintadas de la página.
func _hang_plates(level: Dictionary) -> void:
	_plates = []
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.clip_contents = true
	_art.size = sim.size
	for p in level.get("plates", []):
		var path: String = PLATES + p.file + ".png"
		if not ResourceLoader.exists(path):
			push_error("arte: falta la lámina " + p.file)
			continue
		var sprite := Sprite2D.new()
		sprite.texture = load(path)
		sprite.centered = false
		sprite.position = p.pos
		sprite.scale = Vector2.ONE * p.scale
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.modulate.a = 0.45 if high_contrast else 1.0
		_art.add_child(sprite)
		_plates.append({"node": sprite, "home": p.pos, "depth": p.depth})

## Lo lejano acompaña a la cámara: en el centro de la obra no hay desplazamiento.
func _shift_plates() -> void:
	for p in _plates:
		if p.depth < 1.0:
			var away: Vector2 = Vector2.ZERO if reduce_effects else (camera.center - sim.size * 0.5) * (1.0 - p.depth)
			p.node.position = p.home + away

func _frame_segment(index: int) -> void:
	camera.zones = _views_by_segment[index].zones if index < _views_by_segment.size() else []

## Tras un descanso, mira el reto siguiente y vuelve. Cualquier pulsación lo salta.
func _start_tour(index: int) -> void:
	if reduce_effects or index >= _views_by_segment.size() or not _views_by_segment[index].preview.has_area():
		return
	_tour = 0.0
	_from = [camera.center, camera.zoom]
	_tour_to = camera.framing(_views_by_segment[index].preview)

## Llamar tras reiniciar la simulación.
func restart() -> void:
	_finale = -1.0
	_tour = -1.0
	camera.hurry()
	if _path.size() > 1 and _stamp < 0.0:
		_ghost = _path
	for child in _paint.get_children():
		child.free()
	_path = PackedVector2Array()
	_speeds = PackedFloat32Array()
	_contacts = PackedVector2Array()
	_previous = sim.pos
	_current = sim.pos
	_seen = 0
	_stamp = -1.0
	_squash = 0.0
	_squash_speed = 0.0
	_twang = {}

## Llamar después de cada paso de la simulación.
func advance() -> void:
	_previous = _current
	_current = sim.pos
	if sim.state != Sim.State.WAITING:
		_path.append(sim.pos)
		_speeds.append(absf(sim.speed) if sim.state == Sim.State.RIDING else sim.vel.length())
	while _seen < sim.events.size():
		_react(sim.events[_seen])
		_seen += 1

## Todo lo que no cambia mientras se juega.
func _paint_static(level: Dictionary) -> Array:
	var paper := ColorRect.new()
	paper.size = sim.size
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/shaders/paper.gdshader")
	mat.set_shader_parameter("calm", 1.0 if high_contrast else 0.0)
	mat.set_shader_parameter("size", sim.size)
	paper.material = mat
	var scenery := Node2D.new()
	var strength := 0.45 if high_contrast else 1.0
	for item in level.get("scenery", []):
		Scenery.build(scenery, item, strength)
	for k in sim.strokes.size():
		var kind: String = level.strokes[k].get("motif", "") if k < level.strokes.size() else ""
		if kind != "":
			Scenery.motif(scenery, sim.strokes[k], kind, strength)
	var i := 0
	for item in level.art:
		var view := StrokeView.new()
		scenery.add_child(view)
		view.setup(Stroke.new(item), i + 20, Palette.of(item.color), item.alpha * strength)
		i += 1
	return [paper, scenery]

func _react(e: Dictionary) -> void:
	match e.tipo:
		"descanso":
			# El tramo logrado queda pintado y el rollo se sigue desplegando.
			_path.append(sim.pos)
			_speeds.append(0.0)
			show_work({"path": _path.duplicate(), "speeds": _speeds.duplicate(), "contacts": _contacts.duplicate()}, true)
			_segment = sim.segment
			_reveal_goal = maxf(_reveal_goal, _reveal_for(sim.segment))
			_frame_segment(sim.segment)
			_start_tour(sim.segment)
			_path = PackedVector2Array()
			_speeds = PackedFloat32Array()
			_contacts = PackedVector2Array()
			_ghost = PackedVector2Array()
			_miss = []
			_previous = sim.pos
			_current = sim.pos
			_splat(sim.pos, 1.4)
		"contacto":
			_contacts.append(sim.pos)
			_squash_speed += 3.0 + e.vel * 0.006
			_splat(sim.pos, 0.4 + 1.6 * (1.0 - e.alineacion))
		"ancla":
			_squash_speed += 4.0
		"disparo":
			_squash_speed -= 9.0
			_splat(sim.pos, 1.0)
			var st = sim.strokes[e.trazo]
			_twang = {"id": e.trazo, "s": e.u * st.total, "age": 0.0,
				"dir": sim.vel.normalized() * clampf(e.vel / 60.0, 3.0, 16.0)}
		"suelta", "extremo":
			_squash_speed -= 5.0
			_splat(sim.pos, 0.6)
		"peligro", "fuera", "tiempo":
			_since_fail = 0.0
			_splat(sim.pos.clamp(Vector2(8, 8), sim.size - Vector2(8, 8)), 1.8)
			_miss = [sim.closest_pos, sim.target]
		"meta":
			_miss = []
			_stamp = 0.0
			_squash_speed += 6.0
			show_work({"path": _path.duplicate(), "speeds": _speeds.duplicate(), "contacts": _contacts.duplicate()})
			if journey:
				_finale = 0.0
				_from = [camera.center, camera.zoom]

## Pinta el recorrido como parte de la composición.
## committed: el tramo ya no se borra al reiniciar.
func show_work(work: Dictionary, committed := false) -> void:
	if committed:
		_total = _join(_total, work)
	else:
		last_work = _join(_total, work)
	var n := 0
	for item in Composition.build(_style, work):
		var widths: PackedFloat32Array = item.widths.duplicate()
		var alpha: float = item.alpha
		if journey:
			# Debe leerse también al ver el rollo entero.
			for w in widths.size():
				widths[w] *= 1.7
			alpha = minf(alpha * 1.25, 0.85)
		var node := Brush.node(item.points, widths, Palette.of(item.color, alpha), 3.1 * n)
		node.material.set_shader_parameter("reveal", 1.0 if reduce_effects else 0.0)
		node.set_meta("delay", minf(n * 0.045, 0.8))
		node.set_meta("age", 0.0)
		(_done if committed else _paint).add_child(node)
		n += 1

static func _join(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.is_empty():
		return b
	var path: PackedVector2Array = a.path.duplicate()
	path.append_array(b.path)
	var speeds: PackedFloat32Array = a.speeds.duplicate()
	speeds.append_array(b.speeds)
	var contacts: PackedVector2Array = a.contacts.duplicate()
	contacts.append_array(b.contacts)
	return {"path": path, "speeds": speeds, "contacts": contacts}

## Recorrido acumulado de los tramos logrados.
func progress_work() -> Dictionary:
	return _total

## Recupera lo pintado antes de un descanso guardado.
func restore_work(work: Dictionary) -> void:
	show_work(work, true)
	for node in _done.get_children():
		node.set_meta("age", 10.0)

## Hasta dónde debe estar desplegado el rollo para leer el tramo entero.
func _reveal_for(segment: int) -> float:
	# Un recorrido pintado puede volver sobre sí mismo: no se cubre por la derecha.
	if not journey or segment >= _goals.size() - 1 or not _plates.is_empty():
		return sim.size.x
	return minf(sim.size.x, _goals[segment].pos.x + 900.0)

## Encuadre fijo, para fondos.
func still(center: Vector2, zoom: float) -> void:
	journey = false
	camera.center = center
	camera.zoom = zoom
	_apply_camera()
	set_process(false)
	queue_redraw()
	_top.queue_redraw()

func start_intro() -> void:
	if not journey or reduce_effects:
		return
	_intro = 0.0
	_revealed = 0.0
	camera.zoom = camera.overview_zoom()
	camera.center = sim.size * 0.5
	_apply_camera()

## Presentación o vista previa en curso: la entrada solo sirve para saltarla.
func in_intro() -> bool:
	return _intro >= 0.0 or _tour >= 0.0

func skip_intro() -> void:
	if _tour >= 0.0:
		_tour = -1.0
		_revealed = _reveal_goal
		camera.snap(sim.pos, sim.target)
		_apply_camera()
		return
	if _intro < 0.0:
		return
	_intro = -1.0
	_revealed = _reveal_goal
	camera.snap(sim.pos, sim.target)
	_apply_camera()

func _apply_camera() -> void:
	var t := camera.transform()
	position = t.origin
	scale = t.get_scale()
	_shift_plates()

func _move_camera(delta: float) -> void:
	if manual:
		_revealed = sim.size.x
	elif _intro >= 0.0:
		_intro += delta
		var whole := [sim.size * 0.5, camera.overview_zoom()]
		_revealed = sim.size.x * smoothstep(0.0, INTRO_SHOW, _intro)
		var k := smoothstep(INTRO_SHOW, INTRO_SHOW + INTRO_TRAVEL, _intro)
		var start := camera.desired(sim.pos, Vector2.ZERO, sim.target)
		camera.center = (whole[0] as Vector2).lerp(start[0], k)
		camera.zoom = lerpf(whole[1], start[1], k)
		if _intro >= INTRO_SHOW + INTRO_TRAVEL:
			skip_intro()
	elif _tour >= 0.0:
		_tour += delta
		_revealed = move_toward(_revealed, _reveal_goal, delta * 2400.0)
		var home := camera.desired(sim.pos, Vector2.ZERO, sim.target)
		var go := smoothstep(0.15, TOUR_GO, _tour)
		var back := smoothstep(TOUR_GO + TOUR_HOLD, TOUR_GO + TOUR_HOLD + TOUR_BACK, _tour)
		camera.center = (_from[0] as Vector2).lerp(_tour_to[0], go).lerp(home[0], back)
		camera.zoom = lerpf(lerpf(_from[1], _tour_to[1], go), home[1], back)
		if _tour >= TOUR_GO + TOUR_HOLD + TOUR_BACK:
			skip_intro()
	elif _finale >= 0.0:
		_finale += delta
		var k := 1.0 if reduce_effects else smoothstep(0.4, FINALE_TIME, _finale)
		camera.center = (_from[0] as Vector2).lerp(sim.size * 0.5, k)
		camera.zoom = lerpf(_from[1], camera.overview_zoom(), k)
		_revealed = sim.size.x
	else:
		# Al alejar, el rollo se despliega hasta donde alcanza la vista.
		var wanted := _reveal_goal
		if camera.user_zoom < 1.0:
			wanted = maxf(wanted, minf(sim.size.x, camera.visible_rect().end.x + 120.0))
		_revealed = move_toward(_revealed, wanted, delta * (100000.0 if reduce_effects else 1100.0))
		if sim.state != Sim.State.SUCCESS and sim.state != Sim.State.FAILED:
			camera.update(delta, drop_position(), sim.vel, sim.target, sim.state == Sim.State.ANCHORED, sim.pull)
	_apply_camera()
func _splat(p: Vector2, spread: float) -> void:
	if reduce_effects:
		return
	_splats.append({"p": p, "age": 0.0, "spread": spread, "seed": p.x * 0.37 + p.y})
	if _splats.size() > 24:
		_splats.pop_front()

func _process(delta: float) -> void:
	if sim == null:
		return
	_age += delta
	_since_fail += delta
	_move_camera(delta)
	if _stamp >= 0.0:
		_stamp += delta
	for sp in _splats:
		sp.age += delta
	# Muelle amortiguado para el aplastamiento de la gota.
	var step := minf(delta, 1.0 / 30.0)
	_squash_speed += (-260.0 * _squash - 18.0 * _squash_speed) * step
	_squash += _squash_speed * step
	for i in _views.size():
		var view: StrokeView = _views[i]
		view.set_param("used", 1.0 if sim.last_id == i and _stamp < 0.0 else 0.0)
		if not reduce_effects:
			view.set_param("reveal", clampf((_age - i * 0.14) / WRITE_TIME, 0.0, 1.0))
		if sim.state == Sim.State.ANCHORED and sim.stroke_id == i:
			view.deform(sim.s, sim.pull * 0.45)
		elif not reduce_effects and _twang.get("id", -1) == i and _twang.age < 0.5:
			_twang.age += delta
			view.deform(_twang.s, _twang.dir * sin(_twang.age * 70.0) * exp(-_twang.age * 9.0))
		else:
			view.restore()
	for node in _paint.get_children() + _done.get_children():
		var age: float = node.get_meta("age") + delta
		node.set_meta("age", age)
		node.material.set_shader_parameter("reveal", 1.0 if reduce_effects else
			clampf((age - node.get_meta("delay")) / (PAINT_TIME * 0.6), 0.0, 1.0))
	queue_redraw()
	_top.queue_redraw()

func drop_position() -> Vector2:
	var p := _previous.lerp(_current, Engine.get_physics_interpolation_fraction())
	if sim.state == Sim.State.ANCHORED:
		p += sim.pull * 0.45
	return p

## Capa superior: rastro, peligros, meta, gota y ayudas.
func _draw_top() -> void:
	if sim == null:
		return
	var ink := Palette.of("tinta")
	var red := Palette.of("bermellon")
	var grey := Palette.of("grafito")
	# Tamaños que deben verse igual en pantalla aunque la cámara se aleje.
	var px := 1.0 / maxf(scale.x, 0.01)
	if _ghost.size() > 1 and _stamp < 0.0:
		_top.draw_polyline(_ghost, Color(grey, 0.5 if high_contrast else 0.28), 1.5 * px, true)
	if not _miss.is_empty() and _stamp < 0.0:
		_top.draw_dashed_line(_miss[0], _miss[1], Color(red, 0.4), 1.5, 6.0)
		_top.draw_arc(_miss[0], 5.0, 0, TAU, 16, Color(red, 0.65), 1.5, true)
	for h in sim.hazards:
		_draw_blot(h[0], h[1])
	for st in sim.strokes:
		if st.tome:
			_draw_knot(st, ink)
	_draw_rests(red)
	_draw_seal(red)
	if _path.size() > 1 and _stamp < 0.0:
		var tail := _path.slice(maxi(_path.size() - 28, 0))
		for k in range(1, tail.size()):
			var f := float(k) / tail.size()
			_top.draw_line(tail[k - 1], tail[k], Color(ink, 0.55 * f), 1.0 + 4.0 * f, true)
	for sp in _splats:
		var fade := clampf(1.0 - sp.age / 1.6, 0.0, 1.0)
		var grow := 1.0 - exp(-sp.age * 14.0)
		for k in 9:
			var h := fposmod(sin(sp.seed + k * 12.9) * 43758.5, 1.0)
			var d: Vector2 = Vector2.from_angle(TAU * k / 9.0 + h) * (9.0 + 22.0 * h * sp.spread) * grow
			_top.draw_circle(sp.p + d, (0.8 + 2.6 * h) * sqrt(sp.spread), Color(ink, fade * 0.75))
	if _stamp >= PAINT_TIME or _intro >= 0.0:
		_draw_roll()
		return
	var p := drop_position()
	if sim.state == Sim.State.ANCHORED:
		_draw_aim(p, red, grey, px)
	_draw_drop(p, ink, grey)
	_draw_roll()

## Remate: nudo redondo con un aro claro. Se distingue de un extremo normal por la forma.
func _draw_knot(st: Stroke, ink: Color) -> void:
	var end := st.points[-1]
	var r := st.widths[-1] * 0.5
	_top.draw_circle(end, r * 1.3, ink)
	_top.draw_circle(end, r * 0.34, Color("efe3c2"))
	_top.draw_arc(end, r * 1.8, 0, TAU, 40, Color(ink, 0.55), 2.5, true)

## Sellos de descanso: estampados los logrados, tenues los que faltan.
func _draw_rests(red: Color) -> void:
	for i in _goals.size():
		if i == sim.segment:
			continue
		var c: Vector2 = _goals[i].pos
		var r: float = _goals[i].radius
		if i < sim.segment:
			_top.draw_rect(Rect2(c - Vector2.ONE * r * 0.45, Vector2.ONE * r * 0.9), Color(red, 0.75))
			_top.draw_arc(c, r * 0.24, 0.6, TAU - 0.2, 20, Color(0.93, 0.87, 0.73), 2.0, true)
		else:
			_top.draw_arc(c, r, 0, TAU, 40, Color(red, 0.3), 1.5, true)

## Montura del rollo y la parte aún enrollada.
func _draw_roll() -> void:
	if not journey:
		return
	var silk := Color("2c3a52")
	var gold := Color("a98d53")
	for y in [0.0, sim.size.y - SILK]:
		_top.draw_rect(Rect2(0, y, sim.size.x, SILK), silk)
		var inner: float = y + (SILK - 5.0 if y == 0.0 else 5.0)
		_top.draw_line(Vector2(0, inner), Vector2(sim.size.x, inner), gold, 2.0)
		var x := 20.0
		while x < sim.size.x:
			_top.draw_arc(Vector2(x, y + SILK * 0.5), 5.0, 0, TAU, 12, Color(gold, 0.45), 1.0)
			x += 46.0
	if _revealed >= sim.size.x - 1.0:
		return
	var edge := _revealed
	_top.draw_rect(Rect2(edge, 0, sim.size.x - edge + 400.0, sim.size.y), silk.darkened(0.25))
	# El cilindro de papel aún enrollado.
	for i in 9:
		var f := i / 8.0
		var shade := Color("8d7650").lerp(Color("efe2bd"), sin(f * PI))
		_top.draw_rect(Rect2(edge - 8.0 + i * 11.0, -10, 11.5, sim.size.y + 20), shade)
	for y in [-34.0, sim.size.y + 10.0]:
		_top.draw_rect(Rect2(edge + 12.0, y, 52.0, 24.0), Color("5b3a22"))

## Mancha: tinta viva. El cuerpo pintado llega justo al radio de colisión (la gota
## muere al tocarlo); lo que salpica fuera es pequeño y pálido.
func _draw_blot(c: Vector2, r: float) -> void:
	var breathe := 0.0 if reduce_effects else sin(_age * 1.6 + c.x) * 0.012
	# Al tragarse la gota, la mancha se estremece.
	var bite := 0.0
	if sim.state == Sim.State.FAILED and sim.cause == "peligro" and sim.pos.distance_to(c) <= r + Sim.RADIUS + 2.0:
		bite = 0.12 * exp(-_since_fail * 7.0) * sin(_since_fail * 40.0)
	var turn := fposmod(c.x * 0.013 + c.y * 0.007, TAU)
	var half := r / BLOT_BODY * (1.0 + breathe + bite)
	_top.draw_set_transform(c, turn)
	_top.draw_texture_rect(BLOT, Rect2(-Vector2.ONE * half, Vector2.ONE * half * 2.0), false)
	_top.draw_set_transform(Vector2.ZERO)
	if high_contrast:
		_top.draw_arc(c, r, 0, TAU, 64, Palette.of("bermellon"), 2.0, true)

func _draw_seal(red: Color) -> void:
	var t := sim.target
	var r := sim.target_radius
	_top.draw_arc(t, r, 0, TAU, 56, Color(red, 0.9), 3.0 if high_contrast else 2.0, true)
	if _stamp < 0.0:
		var pulse := 0.0 if reduce_effects else sin(_age * 2.2) * 1.2
		_top.draw_rect(Rect2(t - Vector2.ONE * (6.0 + pulse), Vector2.ONE * (12.0 + 2.0 * pulse)), red)
		return
	# El sello baja y se estampa.
	var k := 1.0 if reduce_effects else clampf((_stamp - 0.35) / 0.18, 0.0, 1.0)
	if k <= 0.0:
		return
	var side := r * 1.5 * lerpf(1.8, 1.0, k)
	var box := Rect2(t - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	_top.draw_rect(box, Color(red, k * 0.95))
	var paper := Color(0.93, 0.87, 0.73, k)
	_top.draw_rect(box.grow(-side * 0.12), paper, false, 2.0)
	# Motivo abstracto (una gota dentro de un giro) para no sugerir ningún carácter.
	_top.draw_arc(t, side * 0.23, 0.6, TAU - 0.2, 28, paper, 2.5, true)
	_top.draw_circle(t + Vector2(side * 0.03, side * 0.02), side * 0.08, paper)

func _draw_drop(p: Vector2, ink: Color, grey: Color) -> void:
	var stretch := _squash * 0.45
	var angle := 0.0
	if sim.state == Sim.State.ANCHORED:
		stretch += 0.55 * sim.pull.length() / Sim.MAX_PULL
		angle = sim.pull.angle() + PI * 0.5
	elif sim.state == Sim.State.RIDING:
		stretch += 0.25
		angle = sim.strokes[sim.stroke_id].tangent_at(sim.s).angle()
	elif sim.state == Sim.State.FLYING and sim.vel.length() > 1.0:
		angle = sim.vel.angle()
		stretch += clampf(sim.vel.length() / 2200.0, 0.0, 0.45)
	stretch = clampf(stretch, -0.45, 0.8)
	_top.draw_set_transform(p, angle, Vector2(1.0 + stretch, 1.0 / (1.0 + stretch * 0.7)))
	_top.draw_circle(Vector2.ZERO, Sim.RADIUS + 2.0, Color("efe3c2"))
	_top.draw_circle(Vector2.ZERO, Sim.RADIUS, ink)
	if sim.state == Sim.State.FLYING:
		_top.draw_circle(Vector2(-Sim.RADIUS * 1.15, 0), Sim.RADIUS * 0.4, ink)
	_top.draw_circle(Vector2(2.5, -3.0), 1.8, Color(1, 1, 1, 0.55))
	_top.draw_set_transform(Vector2.ZERO)
	if holding and sim.state in [Sim.State.FLYING, Sim.State.RIDING, Sim.State.ANCHORED]:
		_top.draw_arc(p, 17.0, 0, TAU, 40, ink, 1.5 if sim.state == Sim.State.FLYING else 3.0, true)
	if sim.state == Sim.State.WAITING:
		_top.draw_arc(p, 20.0 + (0.0 if reduce_effects else sin(_age * 3.0) * 2.0), 0, TAU, 32, grey, 1.5, true)

## k: tamaño de un píxel de pantalla en el mundo. El tirón se dibuja como lo mueve la mano.
func _draw_aim(p: Vector2, red: Color, grey: Color, k: float) -> void:
	var n: Vector2 = sim.strokes[sim.stroke_id].tangent_at(sim.s).orthogonal() * sim.side
	var base := (-n).angle()
	var faint := Color(grey, 0.8 if high_contrast else 0.45)
	_top.draw_arc(sim.pos, Sim.MAX_PULL * k, base - PI * 0.5, base + PI * 0.5, 48, faint, k, true)
	_top.draw_arc(sim.pos, Sim.DEAD_ZONE * k, 0, TAU, 32, faint, k, true)
	var length := sim.pull.length()
	if length > Sim.DEAD_ZONE:
		# El grosor de la línea es la velocidad de salida: depende de la tinta.
		var speed := length * sim.power_at(sim.stroke_id, sim.s)
		_top.draw_line(p, sim.pos + sim.pull * k, red, (1.0 + speed / 110.0) * k, true)
	_top.draw_arc(to_local(pointer), 5.0 * k, 0, TAU, 20, Color(Palette.of("tinta"), 0.6), 1.5 * k, true)
