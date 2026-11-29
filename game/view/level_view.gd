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
const WIND := "res://arte/viento/"
const BLOT: Texture2D = preload("res://arte/mancha.png")
const BLOT_BODY := 0.7       # radio del cuerpo respecto a medio lado de la textura
const TRAIL := 26            # muestras de la estela
const STAMP_FALL := 0.35     # cuándo empieza a bajar el sello final
const STAMP_DOWN := 0.53     # y cuándo toca el papel
const SPRAY_EVERY := 13.0    # px recorridos entre salpicaduras
const GATHER_EVERY := 0.07
const STREAK_EVERY := 0.045
const CUE_LEAD := 0.7        # cuánto antes del final de la presentación se anuncia la salida
const CUE_POP := 0.28        # golpe de «ya puedes»
const CUE_RADIUS := 30.0     # en píxeles de pantalla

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
var _life := Ambient.new()    # lo que se mueve en el paisaje, detrás de lo jugable
var _done := Node2D.new()    # pinceladas de los tramos ya logrados
var _paint := Node2D.new()
var _ink := Node2D.new()
var _top := Node2D.new()
var _fx := InkFx.new()        # salpicaduras y gotas
var _hero := HeroView.new()    # el personaje, sobre la capa superior
var _roll := Node2D.new()     # la montura del rollo tapa todo lo demás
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
var _twang := {}                # vibración del trazo recién soltado
var _written := false           # la página ya está escrita: no se vuelve a escribir
var _trail_alpha := 0.0
var _winds: Array = []          # materiales de las láminas que se mecen
var _wind_time := 0.0
var _stir := 0.0                 # cuánto remueve la gota la vegetación a su paso
var _spray := 0.0               # camino acumulado desde la última salpicadura
var _gather := 0.0
var _streak := 0.0
var _rested_at := -1.0          # desde el último descanso alcanzado
var _near_goal := 0.0
var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _quad_color := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
var _quad_uv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
## Partida en pausa: la gota y sus efectos se detienen; el paisaje sigue vivo.
var frozen := false
var _ready_for := -1.0       # tiempo desde que se puede empezar; negativo si aún no
var _held_for := 0.0         # tiempo con el botón pulsado sin que cuente
## Identificador de la página, para saber qué se mueve en su paisaje.
var page_id := ""
var _since_fail := 0.0
var last_work := {}
var _total := {}

func _ready() -> void:
	for node in [_static, _baked, _art, _life, _done, _paint, _ink, _top, _fx, _hero, _roll]:
		add_child(node)
	_top.draw.connect(_draw_top)
	_roll.draw.connect(_draw_roll)

func setup(simulation: Sim, level: Dictionary) -> void:
	sim = simulation
	_hero.sim = simulation
	_style = level.composition
	camera.setup(sim.size)
	_fit_screen()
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
	_life.setup(Ambient.page(page_id), sim.size)
	_fx.clear()
	frozen = false
	_written = false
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
	_winds = []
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
		_sway(sprite, p)
		_art.add_child(sprite)
		_plates.append({"node": sprite, "home": p.pos, "depth": p.depth})

## Las ramas, faroles, aves y aguas pintadas en la lámina se mueven según su máscara.
func _sway(sprite: Sprite2D, plate: Dictionary) -> void:
	var layer: String = (plate.file as String).get_file().get_slice("-", 0)
	var info: Dictionary = Ambient.page(page_id).get("viento", {}).get(layer, {})
	if info.is_empty():
		return
	var path: String = WIND + info.file + ".png"
	if not ResourceLoader.exists(path):
		push_error("arte: falta la máscara " + info.file)
		return
	var area := Rect2(info.origin[0], info.origin[1], info.size[0], info.size[1])
	var mat := Wind.material(load(path), area, Rect2(plate.pos, sprite.texture.get_size() * plate.scale))
	sprite.material = mat
	_winds.append(mat)

func _blow(delta: float, at: Vector2) -> void:
	_wind_time += delta
	var speed := sim.vel.length() if sim.state in [Sim.State.FLYING, Sim.State.RIDING] else 0.0
	_stir = lerpf(_stir, clampf(speed / 700.0, 0.0, 1.0), Motion.toward(3.0, delta))
	var strength := 0.0 if reduce_effects or high_contrast else 1.0
	for mat in _winds:
		mat.set_shader_parameter("time", _wind_time)
		mat.set_shader_parameter("strength", strength)
		mat.set_shader_parameter("passer", at)
		mat.set_shader_parameter("passer_power", _stir)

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
	_ready_for = -1.0
	_held_for = 0.0
	_twang = {}
	_trail_alpha = 0.0
	_rested_at = -1.0
	camera.calm()
	_apply_options()
	# Al abrir la página solo se coloca; tras un intento, la tinta se recompone.
	if _age > 0.0:
		_hero.respawn()
		_fx.recompose(sim.pos)
	else:
		_hero.reset()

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
	_hero.react(e)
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
			_hero.arrive(Vector2(e.pos[0], e.pos[1]))
			_rested_at = 0.0
			_fx.arrive(sim.pos, _goals[sim.segment - 1].radius)
			_life.gust(sim.pos, 0.8)
			camera.kick(Vector2(0, 3.0), 0.010)
		"contacto":
			_contacts.append(sim.pos)
			_contact(e)
		"disparo":
			var power := clampf(e.vel / HeroView.TOP_SPEED, 0.0, 1.0)
			var dir := sim.vel.normalized()
			var st = sim.strokes[e.trazo]
			_twang = {"id": e.trazo, "s": e.u * st.total, "age": 0.0,
				"dir": dir * clampf(e.vel / 60.0, 3.0, 16.0)}
			# La tinta salta desde donde estaba el arco tensado.
			_fx.launch(_hero.drawn_position(), dir, power)
			_life.gust(sim.pos, power)
			if power > 0.6:
				var k := (power - 0.6) / 0.4
				_kick(-dir * (1.5 + 2.5 * k), 0.006 + 0.008 * k)
		"suelta", "extremo":
			_fx.release(sim.pos, sim.vel)
		"remate":
			_fx.knot(sim.pos)
		"peligro", "fuera", "tiempo":
			_since_fail = 0.0
			var at := sim.pos.clamp(Vector2(8, 8), sim.size - Vector2(8, 8))
			var sink := Vector2.INF
			if e.tipo == "peligro":
				for h in sim.hazards:
					if sim.pos.distance_to(h[0]) <= h[1] + Sim.RADIUS + 2.0:
						sink = h[0]
				_kick((sim.pos - sink).normalized() * 4.5 if sink != Vector2.INF else Vector2(0, 4), 0.012)
			_fx.disperse(at, sim.vel.limit_length(500.0), sink)
			_life.gust(at, 0.6)
			_miss = [sim.closest_pos, sim.target]
		"meta":
			_miss = []
			_stamp = 0.0
			show_work({"path": _path.duplicate(), "speeds": _speeds.duplicate(), "contacts": _contacts.duplicate()})
			if journey:
				_finale = 0.0
				_from = [camera.center, camera.zoom]

## El trazo recibe el golpe: salpica según la fuerza y, si es fuerte, la cámara lo
## acusa. El trazo no se mueve: es el suelo del juego.
func _contact(e: Dictionary) -> void:
	if sim.stroke_id < 0:
		return
	var st = sim.strokes[e.trazo]
	var at: float = e.u * st.total
	var normal: Vector2 = st.tangent_at(at).orthogonal() * float(e.lado)
	var point: Vector2 = st.point_at(at) + normal * st.width_at(at) * 0.5
	var force := HeroView.impact(e.vel, e.alineacion)
	var travel := _current - _previous
	_fx.contact(point, normal, travel / Sim.DT, force)
	if force > 0.55:
		var k := (force - 0.55) / 0.45
		_kick(-normal * (2.0 + 3.0 * k), 0.006 * k)
		_life.gust(point, 0.5 * force)

func _kick(push: Vector2, punch := 0.0) -> void:
	# Al apuntar, la vista no se sacude.
	if not reduce_effects and sim.state != Sim.State.ANCHORED:
		camera.kick(push, punch)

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
	_fit_screen()
	camera.center = center
	camera.zoom = zoom
	_apply_camera()
	set_process(false)
	queue_redraw()
	_top.queue_redraw()
	_hero.queue_redraw()
	_roll.queue_redraw()

func start_intro() -> void:
	if not journey or reduce_effects:
		return
	_intro = 0.0
	_revealed = 0.0
	camera.zoom = camera.overview_zoom()
	camera.center = sim.size * 0.5
	_apply_camera()

## Deja todos los trazos escritos de una vez.
func finish_writing() -> void:
	if _written:
		return
	_written = true
	for view in _views:
		(view as StrokeView).set_param("reveal", 1.0)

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
	_hero.respawn()
	_fx.recompose(sim.pos)
	finish_writing()

## La cámara encuadra la pantalla entera, sea cual sea su proporción.
func _fit_screen() -> void:
	if is_inside_tree():
		camera.view = get_viewport_rect().size

func _apply_camera() -> void:
	var t := camera.transform()
	position = t.origin
	scale = t.get_scale()
	_shift_plates()

func _move_camera(delta: float) -> void:
	_fit_screen()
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
func _apply_options() -> void:
	_hero.reduce_effects = reduce_effects
	_hero.high_contrast = high_contrast
	_fx.enabled = not reduce_effects
	_life.visible = not (reduce_effects or high_contrast)

func _process(delta: float) -> void:
	if sim == null:
		return
	var play := 0.0 if frozen else delta
	_age += delta
	_since_fail += play
	camera.advance_effects(delta)
	if sim.state == Sim.State.ANCHORED:
		camera.calm()
	_move_camera(delta)
	_apply_options()
	if _stamp >= 0.0:
		var before := _stamp
		_stamp += play
		if before < STAMP_DOWN and _stamp >= STAMP_DOWN:
			_fx.stamp(sim.target, sim.target_radius)
			_life.gust(sim.target, 1.0)
			if not reduce_effects:
				camera.kick(Vector2(0, 4.0), 0.014)
	if _rested_at >= 0.0:
		_rested_at += play
	if not _twang.is_empty():
		_twang.age += play
	# Los trazos solo se escriben antes de jugar.
	if sim.state != Sim.State.WAITING:
		finish_writing()
	for i in _views.size():
		var view: StrokeView = _views[i]
		view.set_param("used", 1.0 if sim.last_id == i and _stamp < 0.0 else 0.0)
		if not reduce_effects:
			view.set_param("reveal", 1.0 if _written else clampf((_age - i * 0.14) / WRITE_TIME, 0.0, 1.0))
		if sim.state == Sim.State.ANCHORED and sim.stroke_id == i:
			view.deform(sim.s, sim.pull * 0.45)
		elif not reduce_effects and _twang.get("id", -1) == i and _twang.age < 0.5:
			view.deform(_twang.s, _twang.dir * sin(_twang.age * 70.0) * exp(-_twang.age * 9.0))
		else:
			view.restore()
	for node in _paint.get_children() + _done.get_children():
		var age: float = node.get_meta("age") + delta
		node.set_meta("age", age)
		node.material.set_shader_parameter("reveal", 1.0 if reduce_effects else
			clampf((age - node.get_meta("delay")) / (PAINT_TIME * 0.6), 0.0, 1.0))
	_time_cue(play)
	var at := drop_position()
	# Durante la presentación y al mostrar la obra no hay personaje.
	_hero.visible = not (_stamp >= PAINT_TIME or _intro >= 0.0)
	_hero.pointer = to_local(pointer) if pointer != Vector2.ZERO else Vector2.INF
	_hero.animate(play, at, holding, _stamp)
	_emit_trails(play, at)
	_fx.advance(play)
	var still := sim.state == Sim.State.ANCHORED or sim.state == Sim.State.WAITING or sim.is_over() or sim.is_resting()
	_trail_alpha = lerpf(_trail_alpha, 0.0 if still else 1.0, Motion.toward(9.0 if still else 22.0, play))
	var near := clampf(1.0 - (sim.pos.distance_to(sim.target) - sim.target_radius) / 260.0, 0.0, 1.0)
	_near_goal = lerpf(_near_goal, near if _stamp < 0.0 else 0.0, Motion.toward(6.0, play))
	_blow(delta, at if _hero.visible else Vector2(-100000, 0))
	if _life.visible:
		var speed := sim.vel.length() if sim.state in [Sim.State.FLYING, Sim.State.RIDING] else 0.0
		_life.advance(delta, camera.visible_rect(), at if _hero.visible else Vector2.INF, speed)
	queue_redraw()
	_top.queue_redraw()
	_roll.queue_redraw()

## Lo que se desprende mientras se mueve. Se reparte por distancia y tiempo, no por
## fotogramas.
func _emit_trails(delta: float, at: Vector2) -> void:
	if reduce_effects or delta <= 0.0 or sim.is_over() or in_intro():
		return
	match sim.state:
		Sim.State.RIDING:
			var run := absf(sim.speed)
			if run < 170.0:
				return
			var st = sim.strokes[sim.stroke_id]
			var normal: Vector2 = st.tangent_at(sim.s).orthogonal() * sim.side
			_spray += run * delta
			while _spray >= SPRAY_EVERY:
				_spray -= SPRAY_EVERY
				_fx.spray(at - normal * Sim.RADIUS * 0.8, normal, sim.vel)
		Sim.State.FLYING:
			if sim.vel.length() < 640.0:
				return
			_streak += delta
			while _streak >= STREAK_EVERY:
				_streak -= STREAK_EVERY
				_fx.streak(at, sim.vel)
		Sim.State.ANCHORED:
			var tension := clampf((sim.pull.length() - Sim.DEAD_ZONE) / (Sim.MAX_PULL - Sim.DEAD_ZONE), 0.0, 1.0)
			if tension < 0.12:
				return
			_gather += delta * (0.5 + tension)
			while _gather >= GATHER_EVERY:
				_gather -= GATHER_EVERY
				_fx.gather(at, tension)

## Se puede empezar: la siguiente pulsación ya juega.
func ready_to_start() -> bool:
	return not manual and not in_intro() and sim.can_start()

## Segundos que faltan de presentación o vista previa; INF si no hay ninguna.
func _intro_left() -> float:
	if _intro >= 0.0:
		return INTRO_SHOW + INTRO_TRAVEL - _intro
	if _tour >= 0.0:
		return TOUR_GO + TOUR_HOLD + TOUR_BACK - _tour
	return INF

func _time_cue(delta: float) -> void:
	_ready_for = maxf(_ready_for, 0.0) + delta if ready_to_start() else -1.0
	var stuck := sim.state == Sim.State.WAITING and holding and not in_intro() and not sim.can_start()
	_held_for = _held_for + delta if stuck else 0.0

## Señal de salida alrededor de la gota. Un aro gris se cierra mientras acaba la
## presentación; al poder jugar se vuelve bermellón, da un golpe y late con su texto.
## Si el botón sigue pulsado desde antes, pide soltarlo.
func _draw_cue(red: Color, px: float) -> void:
	if manual:
		return
	var at := sim.pos
	var radius := CUE_RADIUS * px
	var width := (4.5 if high_contrast else 3.0) * px
	var left := _intro_left()
	if left < CUE_LEAD:
		if reduce_effects:
			return
		var near := 1.0 - clampf(left / CUE_LEAD, 0.0, 1.0)
		_top.draw_arc(at, radius * lerpf(3.2, 1.0, near), 0, TAU, 48,
			Color(Palette.of("grafito"), 0.25 + 0.65 * near), width, true)
		return
	# Tras un instante: soltar y volver a pulsar enseguida no hace parpadear el aviso.
	if _held_for > 0.25:
		_top.draw_arc(at, radius, 0, TAU, 48, Color(Palette.of("grafito"), 0.8), width, true)
		_cue_text(at, "cue.release", Palette.of("tinta"), px)
		return
	if _ready_for < 0.0:
		return
	var grow := 1.0
	if not reduce_effects:
		var pop := clampf(_ready_for / CUE_POP, 0.0, 1.0)
		grow = lerpf(1.8, 1.0, Motion.ease_back(pop, 2.2)) if pop < 1.0 else 1.0 + 0.07 * sin((_ready_for - CUE_POP) * 5.0)
		# Onda que sale de la gota: llama la atención sin tapar los trazos.
		var wave := fposmod(_ready_for / 1.1, 1.0)
		_top.draw_arc(at, radius * (1.0 + 1.3 * wave), 0, TAU, 48, Color(red, 0.6 * (1.0 - wave)), width * 0.7, true)
	_top.draw_arc(at, radius * grow, 0, TAU, 48, red, width, true)
	_cue_text(at, "cue.start", red, px)

func _cue_text(at: Vector2, key: String, color: Color, px: float) -> void:
	var text := Texts.t(key)
	var font: Font = Ui.HAND   # sus respaldos ya los pone Ui.theme() al arrancar
	var size := 30
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	# Debajo de la gota, o encima si abajo no cabe; nunca fuera por los lados.
	var seen := camera.visible_rect()
	var below := at.y + (CUE_RADIUS + 46.0) * px < seen.end.y
	var anchor := Vector2(clampf(at.x, seen.position.x + (wide * 0.5 + 16.0) * px,
		seen.end.x - (wide * 0.5 + 16.0) * px), at.y)
	_top.draw_set_transform(anchor, 0.0, Vector2.ONE * px)
	var from := Vector2(-wide * 0.5, CUE_RADIUS + 38.0 if below else -CUE_RADIUS - 22.0)
	_top.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Color(0.95, 0.91, 0.8, 0.95))
	_top.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	_top.draw_set_transform(Vector2.ZERO)

func drop_position() -> Vector2:
	# Con la partida terminada o detenida ya no hay pasos entre los que interpolar.
	var fraction := 1.0 if sim.is_over() or frozen else Engine.get_physics_interpolation_fraction()
	var p := _previous.lerp(_current, fraction)
	if sim.state == Sim.State.ANCHORED:
		p += sim.pull * 0.45
	return p

## Capa superior: rastro, peligros, meta y ayudas. La gota la dibuja HeroView.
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
	_draw_trail(ink)
	_draw_cue(red, px)
	if _stamp >= PAINT_TIME or _intro >= 0.0:
		return
	if sim.state == Sim.State.ANCHORED:
		_draw_aim(drop_position(), red, grey, px)

## Pincelada breve que sigue a la gota: más larga y ancha cuanto más deprisa va.
func _draw_trail(ink: Color) -> void:
	var count := _path.size()
	if count < 3 or _stamp >= 0.0 or _trail_alpha < 0.02:
		return
	var speed := _speeds[count - 1] if _speeds.size() == count else 0.0
	var strong := clampf(speed / 800.0, 0.0, 1.0)
	var length := mini(count, 10 + int(strong * (TRAIL - 10)))
	var first := count - length
	var head := drop_position()
	var a := _path[first]
	var side_a := Vector2.ZERO
	var f_a := 0.0
	for k in range(1, length):
		var f := float(k) / (length - 1)
		var b := head if k == length - 1 else _path[first + k]
		var dir := b - a
		if dir.length_squared() < 0.04:
			continue
		# Cerdas: el ancho tiembla a lo largo del trazo.
		var wide := (0.4 + (2.2 + 2.6 * strong) * f) * (1.0 + 0.22 * Motion.spread((first + k) * 1.7))
		var side_b := dir.normalized().orthogonal() * wide
		_quad[0] = a + side_a
		_quad[1] = b + side_b
		_quad[2] = b - side_b
		_quad[3] = a - side_a
		var low := Color(ink, 0.66 * pow(f_a, 1.4) * _trail_alpha)
		var high := Color(ink, 0.66 * pow(f, 1.4) * _trail_alpha)
		_quad_color[0] = low
		_quad_color[1] = high
		_quad_color[2] = high
		_quad_color[3] = low
		if side_a != Vector2.ZERO:
			_top.draw_primitive(_quad, _quad_color, _quad_uv)
		a = b
		side_a = side_b
		f_a = f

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
			# El recién alcanzado baja y se estampa.
			var k := 1.0
			if i == sim.segment - 1 and _rested_at >= 0.0 and not reduce_effects:
				k = clampf(_rested_at / 0.26, 0.0, 1.0)
			var grow := 1.0 + 0.9 * (1.0 - Motion.ease_back(k, 2.4))
			_top.draw_rect(Rect2(c - Vector2.ONE * r * 0.45 * grow, Vector2.ONE * r * 0.9 * grow), Color(red, 0.75 * minf(k * 3.0, 1.0)))
			_top.draw_arc(c, r * 0.24 * grow, 0.6, TAU - 0.2, 20, Color(0.93, 0.87, 0.73, k), 2.0, true)
		else:
			_top.draw_arc(c, r, 0, TAU, 40, Color(red, 0.3), 1.5, true)

## Montura del rollo y la parte aún enrollada.
func _draw_roll() -> void:
	if sim == null or not journey:
		return
	var silk := Color("2c3a52")
	var gold := Color("a98d53")
	for y in [0.0, sim.size.y - SILK]:
		_roll.draw_rect(Rect2(0, y, sim.size.x, SILK), silk)
		var inner: float = y + (SILK - 5.0 if y == 0.0 else 5.0)
		_roll.draw_line(Vector2(0, inner), Vector2(sim.size.x, inner), gold, 2.0)
		var x := 20.0
		while x < sim.size.x:
			_roll.draw_arc(Vector2(x, y + SILK * 0.5), 5.0, 0, TAU, 12, Color(gold, 0.45), 1.0)
			x += 46.0
	_draw_mount(silk, gold)
	if _revealed >= sim.size.x - 1.0:
		return
	var edge := _revealed
	_roll.draw_rect(Rect2(edge, 0, sim.size.x - edge, sim.size.y), silk.darkened(0.25))
	# El cilindro de papel aún enrollado.
	for i in 9:
		var f := i / 8.0
		var shade := Color("8d7650").lerp(Color("efe2bd"), sin(f * PI))
		_roll.draw_rect(Rect2(edge - 8.0 + i * 11.0, -10, 11.5, sim.size.y + 20), shade)
	for y in [-34.0, sim.size.y + 10.0]:
		_roll.draw_rect(Rect2(edge + 12.0, y, 52.0, 24.0), Color("5b3a22"))

## Al ver la obra entera sobra pantalla a los lados: es la montura de seda, con su ribete.
func _draw_mount(silk: Color, gold: Color) -> void:
	var seen := camera.visible_rect().grow(4.0)
	var work := Rect2(Vector2.ZERO, sim.size)
	if work.encloses(seen.grow(-5.0)):
		return
	for side in [Rect2(seen.position.x, seen.position.y, -seen.position.x, seen.size.y),
			Rect2(sim.size.x, seen.position.y, seen.end.x - sim.size.x, seen.size.y),
			Rect2(0, seen.position.y, sim.size.x, -seen.position.y),
			Rect2(0, sim.size.y, sim.size.x, seen.end.y - sim.size.y)]:
		if side.size.x > 0.0 and side.size.y > 0.0:
			_roll.draw_rect(side, silk)
	var px := 1.0 / maxf(scale.x, 0.01)
	_roll.draw_rect(work.grow(9.0 * px), gold, false, 3.0 * px)
	_roll.draw_rect(work.grow(17.0 * px), Color(gold, 0.45), false, 1.0 * px)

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
		var pulse := 0.0 if reduce_effects else sin(_age * (2.2 + 4.0 * _near_goal)) * 1.2 * (1.0 + _near_goal)
		_top.draw_rect(Rect2(t - Vector2.ONE * (6.0 + pulse), Vector2.ONE * (12.0 + 2.0 * pulse)), red)
		if _near_goal > 0.02 and not reduce_effects:
			# El sello llama cuando la gota se acerca.
			var wave := fposmod(_age * 0.9, 1.0)
			_top.draw_arc(t, r * (1.0 + 0.55 * wave), 0, TAU, 48, Color(red, 0.5 * _near_goal * (1.0 - wave)), 1.5, true)
		return
	# El sello baja y se estampa.
	var k := 1.0 if reduce_effects else clampf((_stamp - STAMP_FALL) / (STAMP_DOWN - STAMP_FALL), 0.0, 1.0)
	if k <= 0.0:
		return
	# Cae acelerando, golpea y se asienta.
	var side := r * 1.5 * lerpf(1.8, 1.0, k * k)
	if k >= 1.0 and not reduce_effects:
		var after := _stamp - STAMP_DOWN
		side *= 1.0 - 0.10 * sin(after * 30.0) * exp(-after * 11.0)
	var box := Rect2(t - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	_top.draw_rect(box, Color(red, k * 0.95))
	var paper := Color(0.93, 0.87, 0.73, k)
	_top.draw_rect(box.grow(-side * 0.12), paper, false, 2.0)
	# Motivo abstracto (una gota dentro de un giro) para no sugerir ningún carácter.
	_top.draw_arc(t, side * 0.23, 0.6, TAU - 0.2, 28, paper, 2.5, true)
	_top.draw_circle(t + Vector2(side * 0.03, side * 0.02), side * 0.08, paper)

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
