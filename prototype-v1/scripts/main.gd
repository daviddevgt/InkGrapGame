extends Node2D
## Presentación, controles del facilitador, rastros y registro de intentos.

const Sim := preload("res://scripts/sim.gd")
const Rooms := preload("res://scripts/rooms.gd")

const INK := Color("171717")
const PAPER := Color("d9d7d0")   # gris: el arte llega más adelante
const RED := Color("c74432")
const GRAPHITE := Color("8a867c")
const RESET_DELAY := 0.45
const TRAILS := 3

var sim = Sim.new()
var rooms: Array = Rooms.all()
var mech := 0
var room := 0
var generic := false
var reuse := false
var show_trails := true
var show_help := false
## Para pruebas automáticas: Callable(sim) -> [held, mouse].
var input_provider := Callable()
var log_enabled := true

var _latch := false
var _mouse := Vector2.ZERO
var _held := false
var _path := PackedVector2Array()
var _press := PackedFloat32Array()
var _inputs: Array = []
var _trails: Array = []
var _stats := {}
var _end_timer := 0.0
var _splats: Array = []          # [posición, edad]
var _seen_events := 0
var _file: FileAccess
var _order := 0
var _flash := 0.0

func _ready() -> void:
	Input.use_accumulated_input = false
	_load()

func _load() -> void:
	sim.allow_reuse = reuse
	sim.setup(mech, rooms[room], generic)
	_trails.clear()
	_begin()

func _begin() -> void:
	sim.reset()
	_path = PackedVector2Array()
	_press = PackedFloat32Array()
	_inputs = []
	_splats = []
	_seen_events = 0
	_end_timer = 0.0

func _key() -> String:
	return "%d-%d-%s-%s" % [mech, room, generic, reuse]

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
			mech = event.keycode - KEY_1
			_load()
		KEY_TAB:
			_abandon()
			room = (room + 1) % rooms.size()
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
	queue_redraw()

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	for sp in _splats:
		sp[1] += delta
	if sim.state == Sim.State.SUCCESS or sim.state == Sim.State.FAILED:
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
	var before: int = sim.state
	sim.step(held, _mouse)
	if sim.state != Sim.State.WAITING:
		# Se guardan solo los cambios de entrada: bastan para repetir el intento.
		var sample := [sim.tick, held, roundi(_mouse.x), roundi(_mouse.y)]
		if _inputs.is_empty() or _inputs[-1].slice(1) != sample.slice(1):
			_inputs.append(sample)
		_path.append(sim.pos)
		# Huella sobre el recorrido: en C su grosor es la presión; en B es constante.
		var ink := -1.0
		if sim.state == Sim.State.RIDING:
			ink = sim.pressure if mech == Sim.Mech.PRESSURE else 0.35
		_press.append(ink)
	while _seen_events < sim.events.size():
		var e: Dictionary = sim.events[_seen_events]
		if e.tipo in ["contacto", "disparo", "suelta", "presion", "extremo", "peligro", "fuera"]:
			_splats.append([sim.pos, 0.0])
		_seen_events += 1
	if before != sim.state and (sim.state == Sim.State.SUCCESS or sim.state == Sim.State.FAILED):
		_record(sim.cause)
	queue_redraw()

func _abandon() -> void:
	if sim.state in [Sim.State.FLYING, Sim.State.STUCK, Sim.State.RIDING]:
		_record("reinicio")
		_keep_trail()

func _record(result: String) -> void:
	var st := _stat()
	st.intentos += 1
	if result == "meta":
		st.aciertos += 1
		st.racha += 1
	else:
		st.racha = 0
	_write({"mecanica": "ABC"[mech], "sala": room + 1, "generico": generic, "reutilizar": reuse,
		"intento": st.intentos, "resultado": result, "ticks": sim.tick, "trazos": sim.touched,
		"distancia_min": snappedf(sim.closest_target, 0.1), "eventos": sim.events, "entradas": _inputs})

func _write(data: Dictionary) -> void:
	if not log_enabled:
		return
	if _file == null:
		DirAccess.make_dir_recursive_absolute("user://sesiones")
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		_file = FileAccess.open("user://sesiones/%s.jsonl" % stamp, FileAccess.WRITE)
		if _file == null:
			push_error("No se puede escribir el registro de la sesión")
			log_enabled = false
			return
	_order += 1
	data["orden"] = _order
	data["ms"] = Time.get_ticks_msec()
	_file.store_line(JSON.stringify(data))
	_file.flush()

func _keep_trail() -> void:
	if _path.size() < 2:
		return
	_trails.append({"path": _path, "press": _press, "events": sim.events.duplicate(), "strokes_pos": sim.pos})
	if _trails.size() > TRAILS:
		_trails.pop_front()

# --- Dibujo -----------------------------------------------------------------

func _draw() -> void:
	draw_rect(Sim.PAGE, PAPER)
	if show_trails:
		for i in _trails.size():
			_draw_trail(_trails[i], 0.18 + 0.17 * i)
	_draw_footprint(_path, _press, Color(INK, 0.35))
	for i in sim.strokes.size():
		_draw_stroke(i)
	for h in sim.hazards:
		_draw_hazard(h[0], h[1])
	draw_arc(sim.target, sim.target_radius, 0, TAU, 48, RED, 3.0, true)
	draw_circle(sim.target, 5.0, RED)
	if _path.size() > 1:
		draw_polyline(_path.slice(maxi(_path.size() - 24, 0)), Color(INK, 0.5), 2.0, true)
	for sp in _splats:
		_draw_splat(sp[0], sp[1])
	if mech == Sim.Mech.ARC and sim.aiming:
		_draw_aim()
	_draw_drop()
	if mech == Sim.Mech.PRESSURE:
		_draw_gauge()
	_draw_text()

func _stroke_points(i: int) -> PackedVector2Array:
	var st = sim.strokes[i]
	var pts: PackedVector2Array = st.points.duplicate()
	if mech == Sim.Mech.ARC and sim.aiming and sim.stroke_id == i:
		# La cuerda cede alrededor del punto de agarre.
		for k in pts.size():
			var l: float = st.lengths[k]
			var f: float = l / maxf(sim.s, 0.001) if l < sim.s else (st.total - l) / maxf(st.total - sim.s, 0.001)
			pts[k] += sim.pull * clampf(f, 0.0, 1.0)
	return pts

func _draw_stroke(i: int) -> void:
	var st = sim.strokes[i]
	var used: bool = sim.last_id == i and not reuse
	var color := GRAPHITE if used else INK
	var pts := _stroke_points(i)
	for k in pts.size():
		draw_circle(pts[k], st.widths[k] * 0.5, color)
		if k > 0:
			draw_line(pts[k - 1], pts[k], color, (st.widths[k - 1] + st.widths[k]) * 0.5, true)

func _draw_hazard(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for k in 22:
		var radius := r * (1.25 if k % 2 == 0 else 0.7)
		pts.append(c + Vector2.from_angle(TAU * k / 22.0) * radius)
	draw_colored_polygon(pts, INK)

func _draw_drop() -> void:
	var p: Vector2 = sim.pos
	if sim.state == Sim.State.STUCK and sim.aiming:
		var st = sim.strokes[sim.stroke_id]
		p = st.point_at(sim.s) + sim.pull
	var squash := 0.0
	if mech == Sim.Mech.PRESSURE:
		squash = sim.pressure
	elif mech == Sim.Mech.FLOW and _held:
		squash = 0.5
	elif sim.aiming:
		squash = sim.pull.length() / Sim.MAX_PULL
	var angle := 0.0
	if sim.state == Sim.State.RIDING:
		angle = sim.strokes[sim.stroke_id].tangent_at(sim.s).angle()
	elif sim.state == Sim.State.FLYING and sim.vel.length() > 1.0:
		angle = sim.vel.angle()
	elif sim.aiming:
		angle = sim.pull.angle() + PI * 0.5
	draw_set_transform(p, angle, Vector2(1.0 + 0.8 * squash, 1.0 - 0.3 * squash))
	draw_circle(Vector2.ZERO, Sim.RADIUS + 2.0, PAPER)
	draw_circle(Vector2.ZERO, Sim.RADIUS, INK)
	draw_set_transform(Vector2.ZERO)
	if mech == Sim.Mech.PRESSURE:
		# Anillo de tinta: presión aplicada. Anillo bermellón: presión que exige la curva.
		# Si el bermellón sobresale del negro, la gota se desprende.
		draw_arc(p, _ring(sim.pressure), 0, TAU, 48, INK, 3.0, true)
		if sim.state == Sim.State.RIDING:
			draw_arc(p, _ring(sim.required), 0, TAU, 48, RED, 2.5, true)
	elif mech == Sim.Mech.FLOW and _held:
		# Anillo cerrado: lista para adherirse o adherida.
		draw_arc(p, 18.0, 0, TAU, 40, INK, 3.0 if sim.state == Sim.State.RIDING else 1.5, true)
	if sim.state == Sim.State.WAITING:
		draw_arc(p, 20.0, 0, TAU, 32, GRAPHITE, 1.5, true)

func _ring(value: float) -> float:
	return 14.0 + 24.0 * value

func _draw_aim() -> void:
	var origin: Vector2 = sim.strokes[sim.stroke_id].point_at(sim.s)
	var strength: float = sim.pull.length() / Sim.MAX_PULL
	draw_arc(origin, sim.arc_limit(sim.stroke_id, sim.s), 0, TAU, 64, Color(GRAPHITE, 0.45), 1.0, true)
	draw_circle(origin, 4.0, RED)
	draw_line(origin, origin + sim.pull, GRAPHITE, 1.5 + 4.0 * strength, true)

func _draw_footprint(path: PackedVector2Array, press: PackedFloat32Array, color: Color) -> void:
	for k in range(1, path.size()):
		if press[k] >= 0.0 and press[k - 1] >= 0.0:
			draw_line(path[k - 1], path[k], color, 3.0 + 18.0 * press[k], true)

func _draw_trail(trail: Dictionary, alpha: float) -> void:
	var color := Color(GRAPHITE, alpha + 0.2)
	draw_polyline(trail.path, color, 2.0, true)
	_draw_footprint(trail.path, trail.press, Color(GRAPHITE, alpha))
	for e in trail.events:
		if e.has("pos"):
			var p := Vector2(e.pos[0], e.pos[1])
			draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), color, 2.0)
			draw_line(p + Vector2(-6, 6), p + Vector2(6, -6), color, 2.0)
		if e.tipo == "disparo":
			var at: Vector2 = sim.strokes[e.trazo].point_at(e.u * sim.strokes[e.trazo].total)
			draw_circle(at, 4.0, color)
			draw_line(at, at + Vector2(e.arrastre[0], e.arrastre[1]), color, 1.5, true)

func _draw_splat(p: Vector2, age: float) -> void:
	var fade := clampf(1.0 - age / 0.7, 0.0, 1.0)
	if fade <= 0.0:
		return
	for k in 7:
		var d := Vector2.from_angle(TAU * k / 7.0 + p.x) * (12.0 + 40.0 * age)
		draw_circle(p + d, 2.5 * fade, Color(INK, fade))

func _draw_gauge() -> void:
	var top := Vector2(24, Sim.PRESSURE_TOP)
	var bottom := Vector2(24, Sim.PRESSURE_BOTTOM)
	draw_line(top, bottom, Color(GRAPHITE, 0.6), 1.5)
	draw_circle(top.lerp(bottom, sim.pressure), 3.0 + 9.0 * sim.pressure, INK)
	if sim.state == Sim.State.RIDING:
		var y := top.lerp(bottom, sim.required)
		draw_line(y + Vector2(-12, 0), y + Vector2(12, 0), RED, 2.0)
	draw_arc(_mouse, 4.0 + 12.0 * sim.pressure, 0, TAU, 24, Color(INK, 0.4), 1.5, true)

func _draw_text() -> void:
	var font := ThemeDB.fallback_font
	var st := _stat()
	var line := "Mecánica %d · Sala %d · Intentos %d · Aciertos %d · Racha %d" % [mech + 1, room + 1, st.intentos, st.aciertos, st.racha]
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
	draw_rect(Rect2(360, 190, 560, 390), Color(INK, 0.94))
	var help := [
		"AYUDA DEL FACILITADOR (no mostrar al participante)", "",
		"1 / 2 / 3   cambiar de mecánica", "Tab   cambiar de sala", "R   reiniciar el intento",
		"T   mostrar u ocultar rastros", "G   prueba del reemplazo (grosor uniforme)",
		"X   permitir reutilizar trazos", "M   marcar un momento satisfactorio", "Esc   salir", "",
		"1 = Arco: clic para empezar; clic sobre el trazo, arrastrar y soltar",
		"2 = Corriente: mantener para adherirse; soltar para salir",
		"3 = Presión: clic para empezar; ratón arriba/abajo = presión",
	]
	for i in help.size():
		draw_string(font, Vector2(384, 222 + 25 * i), help[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)
