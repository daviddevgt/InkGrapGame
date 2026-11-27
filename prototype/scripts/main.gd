extends Node2D
## Presentación, controles del facilitador, huellas y registro de intentos.

const Sim := preload("res://scripts/sim.gd")
const Rooms := preload("res://scripts/rooms.gd")
const StrokeView := preload("res://scripts/stroke_view.gd")
const PAPER := preload("res://shaders/paper.gdshader")

const INK := Color("171717")
const RED := Color("c74432")
const GRAPHITE := Color("6f6a5f")
const INDIGO := Color("2f4a6b")   # huella del último acierto
const RESET_DELAY := 0.45
const TRAILS := 3
const MODES := ["Arco", "Corriente", "Combinado"]
const LOG_DIR := "user://sesiones_v2"

var sim = Sim.new()
var rooms: Array = Rooms.all()
var mode := 0
var room := 0
var generic := false
var reuse := false
var art := true
var show_trails := true
var show_help := false
## Para pruebas automáticas: Callable(sim) -> [held, mouse].
var input_provider := Callable()
var log_enabled := true

var _latch := false
var _mouse := Vector2.ZERO
var _held := false
var _path := PackedVector2Array()
var _speeds := PackedFloat32Array()
var _inputs: Array = []
var _trails: Array = []
var _best := {}                  # huella del último acierto por modo y sala
var _stats := {}
var _end_timer := 0.0
var _splats: Array = []          # [posición, edad, dispersión]
var _seen_events := 0
var _file: FileAccess
var _order := 0
var _flash := 0.0
var _paper: ColorRect
var _views: Array = []

func _ready() -> void:
	Input.use_accumulated_input = false
	_paper = ColorRect.new()
	_paper.size = Sim.PAGE.size
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.z_index = -2
	var mat := ShaderMaterial.new()
	mat.shader = PAPER
	_paper.material = mat
	add_child(_paper)
	_load()

func _load() -> void:
	sim.allow_reuse = reuse
	sim.setup(mode, rooms[room], generic)
	for v in _views:
		v.queue_free()
	_views.clear()
	for i in sim.strokes.size():
		var view = StrokeView.new()
		view.z_index = -1
		add_child(view)
		view.setup(sim.strokes[i], i)
		_views.append(view)
	_trails.clear()
	_begin()

func _begin() -> void:
	sim.reset()
	_path = PackedVector2Array()
	_speeds = PackedFloat32Array()
	_inputs = []
	_splats = []
	_seen_events = 0
	_end_timer = 0.0
	_refresh()

func _key() -> String:
	return "%d-%d-%s-%s" % [mode, room, generic, reuse]

func _stat() -> Dictionary:
	if not _stats.has(_key()):
		_stats[_key()] = {"intentos": 0, "aciertos": 0, "racha": 0}
	return _stats[_key()]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_latch = true   # no perder clics más cortos que un tick
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3:
			_abandon()
			mode = event.keycode - KEY_1
			_load()
		KEY_TAB:
			_abandon()
			room = posmod(room + (-1 if event.shift_pressed else 1), rooms.size())
			_load()
		KEY_R:
			_abandon()
			_begin()
		KEY_G:
			_abandon()
			generic = not generic
			_load()
		KEY_X:
			_abandon()
			reuse = not reuse
			_load()
		KEY_V:
			art = not art
		KEY_T:
			show_trails = not show_trails
		KEY_H:
			show_help = not show_help
		KEY_M:
			_write({"marca": "momento satisfactorio", "intento": _stat().intentos})
			_flash = 0.6
		KEY_ESCAPE:
			_abandon()
			get_tree().quit()
	_refresh()

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	for sp in _splats:
		sp[1] += delta
	if sim.is_over():
		_end_timer += delta
		if _end_timer >= RESET_DELAY:
			_keep_trail()
			_begin()
		queue_redraw()
		return
	var held: bool
	if input_provider.is_valid():
		var input: Array = input_provider.call(sim)
		held = input[0]
		_mouse = input[1]
	else:
		held = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _latch
		_mouse = get_global_mouse_position()
	_latch = false
	_held = held
	sim.step(held, _mouse)
	if sim.state != Sim.State.WAITING:
		# Se guardan solo los cambios de entrada: bastan para repetir el intento.
		var sample := [sim.tick, held, _mouse.x, _mouse.y]
		if _inputs.is_empty() or _inputs[-1].slice(1) != sample.slice(1):
			_inputs.append(sample)
		_path.append(sim.pos)
		_speeds.append(absf(sim.speed) if sim.state == Sim.State.RIDING else sim.vel.length())
	while _seen_events < sim.events.size():
		var e: Dictionary = sim.events[_seen_events]
		if e.tipo != "inicio":
			# En el contacto, la mancha se abre más cuanto más de frente se llega.
			var spread: float = 1.0
			if e.tipo == "contacto":
				spread = 0.4 + 2.0 * (1.0 - e.alineacion)
			_splats.append([sim.pos, 0.0, spread])
		_seen_events += 1
	if sim.is_over():
		_record(sim.cause)
	_refresh()

func _refresh() -> void:
	_paper.material.set_shader_parameter("art", 1.0 if art else 0.0)
	for i in _views.size():
		_views[i].set_look(art, sim.last_id == i and not reuse)
		if sim.state == Sim.State.ANCHORED and sim.stroke_id == i:
			_views[i].deform(sim.s, sim.pull * 0.45)
		else:
			_views[i].restore()
	queue_redraw()

func _abandon() -> void:
	if sim.state in [Sim.State.FLYING, Sim.State.RIDING, Sim.State.ANCHORED]:
		_record("reinicio")
		_keep_trail()

func _record(result: String) -> void:
	var st := _stat()
	st.intentos += 1
	if result == "meta":
		st.aciertos += 1
		st.racha += 1
		_best[_key()] = {"path": _path.duplicate(), "speeds": _speeds.duplicate()}
	else:
		st.racha = 0
	_write({"version": Sim.VERSION, "modo": MODES[mode], "sala": room + 1, "generico": generic,
		"reutilizar": reuse, "arte": art, "intento": st.intentos, "resultado": result,
		"ticks": sim.tick, "trazos": sim.touched, "disparos": sim.launches, "sueltas": sim.releases,
		"distancia_min": snappedf(sim.closest_target, 0.1), "eventos": sim.events, "entradas": _inputs})

func _write(data: Dictionary) -> void:
	if not log_enabled:
		return
	if _file == null:
		DirAccess.make_dir_recursive_absolute(LOG_DIR)
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		_file = FileAccess.open("%s/%s.jsonl" % [LOG_DIR, stamp], FileAccess.WRITE)
		if _file == null:
			push_error("No se puede escribir el registro de la sesión")
			log_enabled = false
			return
	_order += 1
	data["orden"] = _order
	data["ms"] = Time.get_ticks_msec()
	_file.store_line(JSON.stringify(data, "", true, true))
	_file.flush()

func _keep_trail() -> void:
	if _path.size() < 2:
		return
	_trails.append({"path": _path, "events": sim.events.duplicate(), "closest": sim.closest_pos,
		"won": sim.cause == "meta"})
	if _trails.size() > TRAILS:
		_trails.pop_front()

# --- Dibujo -----------------------------------------------------------------

func _draw() -> void:
	if show_trails:
		if _best.has(_key()):
			_draw_footprint(_best[_key()])
		for i in _trails.size():
			_draw_trail(_trails[i], 0.25 + 0.2 * i, i == _trails.size() - 1)
	for h in sim.hazards:
		_draw_hazard(h[0], h[1])
	_draw_target()
	if _path.size() > 1:
		draw_polyline(_path.slice(maxi(_path.size() - 24, 0)), Color(INK, 0.55), 2.0, true)
	for sp in _splats:
		_draw_splat(sp)
	if sim.state == Sim.State.ANCHORED:
		_draw_aim()
	_draw_drop()
	_draw_text()

## Huella del último acierto: más gruesa donde la gota iba despacio.
func _draw_footprint(best: Dictionary) -> void:
	var path: PackedVector2Array = best.path
	for k in range(1, path.size()):
		var w := lerpf(8.0, 1.5, clampf(best.speeds[k] / 900.0, 0.0, 1.0))
		draw_line(path[k - 1], path[k], Color(INDIGO, 0.4), w, true)

func _draw_trail(trail: Dictionary, alpha: float, latest: bool) -> void:
	var color := Color(GRAPHITE, alpha)
	draw_polyline(trail.path, color, 1.5, true)
	for e in trail.events:
		if not e.has("pos") and e.tipo != "ancla":
			continue
		if e.tipo == "ancla":
			var st = sim.strokes[e.trazo]
			var at: Vector2 = st.point_at(e.u * st.total)
			draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), color)
			continue
		var p := Vector2(e.pos[0], e.pos[1])
		if e.tipo == "disparo":
			var pull := Vector2(e.tiron[0], e.tiron[1])
			draw_line(p, p + pull * 0.5, color, 1.5, true)
			draw_circle(p + pull * 0.5, 3.0, color)
		elif e.tipo in ["suelta", "extremo", "cancela"]:
			draw_arc(p, 6.0, 0, TAU, 16, color, 1.5, true)
		else:
			draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), color, 2.0)
			draw_line(p + Vector2(-6, 6), p + Vector2(6, -6), color, 2.0)
	# Cuánto faltó en el último intento.
	if latest and not trail.won and sim.closest_target != 0.0:
		draw_dashed_line(trail.closest, sim.target, Color(RED, 0.55), 1.5, 6.0)
		draw_arc(trail.closest, 5.0, 0, TAU, 16, Color(RED, 0.7), 1.5, true)

func _draw_target() -> void:
	var t: Vector2 = sim.target
	draw_arc(t, sim.target_radius, 0, TAU, 48, RED, 3.0, true)
	draw_rect(Rect2(t - Vector2(6, 6), Vector2(12, 12)), RED)

func _draw_hazard(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for k in 22:
		var radius := r * (1.25 if k % 2 == 0 else 0.7)
		pts.append(c + Vector2.from_angle(TAU * k / 22.0) * radius)
	draw_colored_polygon(pts, INK)

func _drop_position() -> Vector2:
	if sim.state != Sim.State.ANCHORED:
		return sim.pos
	return sim.pos + sim.pull * 0.45

func _draw_drop() -> void:
	var p := _drop_position()
	var squash := 0.0
	var angle := 0.0
	if sim.state == Sim.State.ANCHORED:
		squash = sim.pull.length() / Sim.MAX_PULL
		angle = sim.pull.angle() + PI * 0.5
	elif sim.state == Sim.State.RIDING:
		squash = 0.5
		angle = sim.strokes[sim.stroke_id].tangent_at(sim.s).angle()
	elif sim.state == Sim.State.FLYING and sim.vel.length() > 1.0:
		angle = sim.vel.angle()
	draw_set_transform(p, angle, Vector2(1.0 + 0.8 * squash, 1.0 - 0.3 * squash))
	draw_circle(Vector2.ZERO, Sim.RADIUS + 2.0, Color("e9dcb8"))
	draw_circle(Vector2.ZERO, Sim.RADIUS, INK)
	draw_set_transform(Vector2.ZERO)
	# Anillo: botón mantenido, la gota se adherirá o está adherida.
	if _held and not sim.is_over() and sim.state != Sim.State.WAITING:
		draw_arc(p, 17.0, 0, TAU, 40, INK, 1.5 if sim.state == Sim.State.FLYING else 3.0, true)
	if sim.state == Sim.State.WAITING:
		draw_arc(p, 20.0, 0, TAU, 32, GRAPHITE, 1.5, true)

func _draw_aim() -> void:
	var p := _drop_position()
	var n: Vector2 = sim.strokes[sim.stroke_id].tangent_at(sim.s).orthogonal() * sim.side
	# Zona de arrastre útil: el lado desde el que se dispara hacia fuera del trazo.
	var base := (-n).angle()
	draw_arc(sim.pos, Sim.MAX_PULL, base - PI * 0.5, base + PI * 0.5, 48, Color(GRAPHITE, 0.45), 1.0, true)
	draw_arc(sim.pos, Sim.DEAD_ZONE, 0, TAU, 32, Color(GRAPHITE, 0.45), 1.0, true)
	var length: float = sim.pull.length()
	if length > Sim.DEAD_ZONE:
		# El grosor de la línea es la velocidad con la que saldrá: depende del trazo.
		var speed: float = length * sim.power_at(sim.stroke_id, sim.s)
		draw_line(p, sim.pos + sim.pull, RED, 1.0 + speed / 110.0, true)
	draw_arc(_mouse, 5.0, 0, TAU, 20, Color(INK, 0.6), 1.5, true)

func _draw_splat(sp: Array) -> void:
	var fade := clampf(1.0 - sp[1] / 0.7, 0.0, 1.0)
	if fade <= 0.0:
		return
	var p: Vector2 = sp[0]
	for k in 7:
		var d: Vector2 = Vector2.from_angle(TAU * k / 7.0 + p.x) * (12.0 + 40.0 * sp[1]) * sp[2]
		draw_circle(p + d, 2.5 * fade, Color(INK, fade))

func _draw_text() -> void:
	var font := ThemeDB.fallback_font
	var st := _stat()
	var line := "%d %s · Sala %d · Intentos %d · Aciertos %d · Racha %d" % [mode + 1, MODES[mode], room + 1, st.intentos, st.aciertos, st.racha]
	if generic:
		line += " · GENÉRICO"
	if reuse:
		line += " · REUTILIZAR"
	draw_string(font, Vector2(20, 780), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	draw_string(font, Vector2(1180, 780), "H: ayuda", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GRAPHITE)
	if _flash > 0.0:
		draw_circle(Vector2(1250, 30), 10.0, Color(RED, _flash))
	if not show_help:
		return
	draw_rect(Rect2(330, 180, 620, 420), Color(INK, 0.94))
	var help := [
		"AYUDA DEL FACILITADOR (no mostrar al participante)", "",
		"1 Arco   2 Corriente   3 Combinado",
		"Tab / Mayús+Tab   cambiar de sala", "R   reiniciar el intento",
		"T   huellas   G   prueba del reemplazo   X   reutilizar trazos",
		"V   papel y pincel / gris", "M   marcar un momento satisfactorio   Esc   salir", "",
		"Mantener = adherirse. Soltar = salir.",
		"Arco: al tocar, arrastrar y soltar para disparar.",
		"Corriente: soltar en el momento justo; se sale por la tangente.",
		"Combinado: recorrer y, al arrastrar, anclarse en ese punto.",
		"Trazo grueso: dispara más fuerte y frena más. Pincel seco: lo contrario.",
	]
	for i in help.size():
		draw_string(font, Vector2(354, 212 + 27 * i), help[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("eee8d9"))
