class_name Sim
extends RefCounted
## Simulación determinista a paso fijo, sin nodos.
## Entrada por tick: held (botón), mouse (posición).
##
## Un solo verbo: mantener = adherirse, arrastrar = tensar, soltar = salir.
## Los modos solo limitan qué se permite:
##   ARC   al tocar un trazo la gota queda anclada
##   FLOW  la gota recorre el trazo y arrastrar no hace nada
##   BOTH  recorre el trazo y, al arrastrar, se ancla en ese punto

enum Mode { ARC, FLOW, BOTH }
enum State { WAITING, FLYING, RIDING, ANCHORED, SUCCESS, FAILED }

const VERSION := 6
const DT := 1.0 / 120.0
const GRAVITY := 1100.0
const RADIUS := 9.0
const PAGE := Rect2(0, 0, 1280, 800)
## Tiempo de ejecución por tramo. Apuntar anclada, o esperar quieta en un remate,
## no cuenta: el límite es para volar y recorrer, no para pensar.
const MAX_TICKS := 120 * 20
const BLEND := 0.75         # parte del desajuste de contacto que queda en el paso siguiente
const POSITIONED_TICKS := 12 # recorrer más que esto antes de anclar es colocarse con Corriente
# Corriente
const KEEP_SPEED := 0.92    # parte de la velocidad tangencial conservada al entrar
const DRAG_BASE := 0.08     # rozamiento mínimo (tinta seca)
const DRAG_LOAD := 1.2      # rozamiento añadido por la carga de tinta húmeda
# Arco
const DEAD_ZONE := 24.0     # arrastre mínimo para tensar
const MAX_PULL := 160.0
const ARC_POWER := 5.0      # px/s por px de arrastre, antes de aplicar la tinta
const LOAD_BASE := 0.7      # fuerza con trazo fino
const LOAD_GAIN := 0.6      # fuerza añadida con trazo grueso
const DRY_LOSS := 0.65      # fuerza perdida en pincel seco

var mode: Mode             # modo del tramo en curso
var _page_mode: Mode
var strokes: Array = []
var target := Vector2.ZERO
var target_radius := 22.0
var size := PAGE.size       # tamaño del mundo
var goals: Array = []       # descansos y meta final: {"pos", "radius", "floor"}
var segment := 0            # tramo en curso
var single_segment := false # para herramientas: llegar a cualquier meta termina
var _start := Vector2.ZERO
var hazards: Array = []     # [Vector2 centro, float radio]
var spawn := Vector2.ZERO
var allow_reuse := false

var state := State.WAITING
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var tick := 0
var moving := 0             # pasos que cuentan para MAX_TICKS
var stroke_id := -1
var last_id := -1
var s := 0.0
var speed := 0.0            # velocidad a lo largo del trazo
var side := 1.0
var offset := Vector2.ZERO  # desajuste de contacto que se absorbe en pocos pasos
var origin := Vector2.ZERO  # donde empieza a medirse el arrastre
var pull := Vector2.ZERO
var cause := ""
var closest_target := INF
var closest_pos := Vector2.ZERO
var touched := 0
var launches := 0           # salidas por arco
var releases := 0           # salidas por corriente
var positioned := 0         # anclajes preparados recorriendo antes el trazo
var _contact_tick := 0
var events: Array = []
var _was_held := false
var _mouse := Vector2.ZERO

## level: ver Level.parse().
func setup(m: Mode, room: Dictionary, generic := false) -> void:
	_page_mode = m
	mode = m
	strokes.clear()
	for d in room.strokes:
		strokes.append(Stroke.new(d, generic))
	size = room.get("size", PAGE.size)
	goals = []
	for r in room.get("rests", []):
		goals.append(r)
	goals.append({"pos": room.target, "radius": room.target_radius, "floor": room.get("floor", size.y),
		"mode": room.get("target_mode")})
	hazards = room.hazards
	_start = room.spawn
	segment = 0
	reset()

## Empieza en un tramo concreto (punto de descanso).
func start_segment(index: int) -> void:
	segment = clampi(index, 0, maxi(goals.size() - 1, 0))
	reset()

func floor_line() -> float:
	return goals[segment].floor if not goals.is_empty() else size.y

## Vuelve al comienzo del tramo en curso.
func reset() -> void:
	if not goals.is_empty():
		spawn = goals[segment - 1].pos if segment > 0 else _start
		target = goals[segment].pos
		target_radius = goals[segment].radius
	events = []
	_apply_mode()
	_enter()

## Un descanso puede fijar el modo de su tramo; si no, manda el de la página.
func _apply_mode() -> void:
	mode = _page_mode
	if segment < goals.size() and goals[segment].get("mode") != null:
		mode = goals[segment].mode

func _enter() -> void:
	state = State.WAITING
	pos = spawn
	vel = Vector2.ZERO
	tick = 0
	moving = 0
	stroke_id = -1
	last_id = -1
	speed = 0.0
	offset = Vector2.ZERO
	pull = Vector2.ZERO
	cause = ""
	closest_target = INF
	closest_pos = spawn
	touched = 0
	launches = 0
	releases = 0
	positioned = 0
	# Evita que un botón ya pulsado cuente como pulsación nueva.
	_was_held = true

## Se usaron las dos mecánicas en el tramo: soltar y disparar, o recorrer y anclar.
func combined() -> bool:
	return launches > 0 and (releases > 0 or positioned > 0)

## Solo consulta: la próxima pulsación empezará el intento. Un botón que sigue
## pulsado no cuenta hasta soltarlo.
func can_start() -> bool:
	return state == State.WAITING and not _was_held

func is_over() -> bool:
	return state == State.SUCCESS or state == State.FAILED

func step(held: bool, mouse: Vector2) -> void:
	var pressed := held and not _was_held
	_was_held = held
	_mouse = mouse
	if pressed:
		origin = mouse
	match state:
		State.WAITING:
			if pressed:
				state = State.FLYING
				_log("inicio", {})
		State.FLYING:
			_fly(held)
		State.RIDING:
			_ride(held)
		State.ANCHORED:
			_anchored(held)
		_:
			return
	if state == State.WAITING:
		return
	tick += 1
	if not is_resting():
		moving += 1
	_check_world()

## Anclada apuntando o detenida en un remate: el jugador decide sin prisa.
func is_resting() -> bool:
	if state == State.ANCHORED:
		return true
	return state == State.RIDING and speed == 0.0 and strokes[stroke_id].tome \
		and s >= strokes[stroke_id].total - 0.001

func _fly(held: bool) -> void:
	var prev := pos
	vel.y += GRAVITY * DT
	pos += vel * DT
	for i in strokes.size():
		var st = strokes[i]
		if i == last_id:
			if not allow_reuse:
				continue
			# Se libera cuando la gota ya se ha separado.
			var near: Array = st.closest(pos)
			if near[0] < st.width_at(near[1]) * 0.5 + RADIUS + 6.0:
				continue
			last_id = -1
		if not held or not st.bounds.grow(40.0).has_point(pos):
			continue
		var hit: Array = st.closest(pos)
		if hit[0] > st.width_at(hit[1]) * 0.5 + RADIUS:
			continue
		_attach(i, hit[1], prev)
		return

func _attach(i: int, at: float, prev: Vector2) -> void:
	stroke_id = i
	last_id = -1
	s = at
	touched += 1
	_contact_tick = tick
	var st = strokes[i]
	var t: Vector2 = st.tangent_at(s)
	var n := t.orthogonal()
	side = 1.0 if (prev - st.point_at(s)).dot(n) >= 0.0 else -1.0
	var arrived := pos
	# Alineación: 1 = llega paralelo al trazo (conserva impulso), 0 = de frente.
	var align := absf(vel.normalized().dot(t))
	_log("contacto", {"trazo": i, "u": snappedf(s / st.total, 0.001),
		"vel": snappedf(vel.length(), 0.1), "alineacion": snappedf(align, 0.01), "lado": side})
	speed = vel.dot(t) * KEEP_SPEED
	state = State.RIDING
	# La gota no salta al raíl: parte de donde llegó y converge.
	offset = Vector2.ZERO
	_snap()
	offset = arrived - pos
	pos = arrived
	if mode == Mode.ARC or (mode == Mode.BOTH and _dragging()):
		_anchor()

func _dragging() -> bool:
	return _mouse.distance_to(origin) > DEAD_ZONE

func _snap() -> void:
	var st = strokes[stroke_id]
	var n: Vector2 = st.tangent_at(s).orthogonal() * side
	pos = st.point_at(s) + n * (st.width_at(s) * 0.5 + RADIUS) + offset

func _ride(held: bool) -> void:
	if not held:
		_depart("suelta")
		return
	if mode == Mode.BOTH and _dragging():
		_anchor()
		return
	var st = strokes[stroke_id]
	if st.tome and s >= st.total - 0.001:
		# En el nudo la gota queda quieta hasta que se suelte o se tense.
		speed = 0.0
		offset *= BLEND
		_snap()
		return
	var t: Vector2 = st.tangent_at(s)
	speed += GRAVITY * Vector2.DOWN.dot(t) * DT
	var drag: float = DRAG_BASE + DRAG_LOAD * st.load_at(s) * (1.0 - st.dry_at(s))
	speed -= speed * drag * DT
	offset *= BLEND
	var next := s + speed * DT
	if st.tome and next >= st.total:
		s = st.total
		speed = 0.0
		vel = Vector2.ZERO
		_snap()
		_log("remate", {"trazo": stroke_id})
		return
	if next <= 0.0 or next >= st.total:
		s = clampf(next, 0.0, st.total)
		_snap()
		_depart("extremo")
		return
	s = next
	_snap()
	vel = st.tangent_at(s) * speed

func _anchor() -> void:
	if tick - _contact_tick > POSITIONED_TICKS:
		positioned += 1
	state = State.ANCHORED
	vel = Vector2.ZERO
	pull = (_mouse - origin).limit_length(MAX_PULL)
	_log("ancla", {"trazo": stroke_id, "u": snappedf(s / strokes[stroke_id].total, 0.001),
		"vel": snappedf(absf(speed), 0.1)})
	speed = 0.0

## Fuerza que da el trazo en el punto de anclaje.
func power_at(id: int, at: float) -> float:
	var st = strokes[id]
	return ARC_POWER * (LOAD_BASE + LOAD_GAIN * st.load_at(at)) * (1.0 - DRY_LOSS * st.dry_at(at))

## Sale en sentido contrario al arrastre. No puede atravesar el trazo:
## si apunta hacia dentro, se desliza sobre la tangente.
func launch_velocity(drag: Vector2) -> Vector2:
	var out := -drag
	if out.length() < 0.001:
		return Vector2.ZERO
	var n: Vector2 = strokes[stroke_id].tangent_at(s).orthogonal() * side
	var dir := out.normalized()
	if dir.dot(n) < 0.0:
		var along := dir - n * dir.dot(n)
		dir = along.normalized() if along.length() > 0.05 else n
	return dir * drag.length() * power_at(stroke_id, s)

func _anchored(held: bool) -> void:
	pull = (_mouse - origin).limit_length(MAX_PULL)
	offset *= BLEND
	_snap()
	if held:
		return
	var st = strokes[stroke_id]
	var u := snappedf(s / st.total, 0.001)
	if pull.length() <= DEAD_ZONE:
		# Soltar sin tensión: la gota resbala sin impulso.
		vel = Vector2.ZERO
		pull = Vector2.ZERO
		_leave("cancela", {"u": u})
		return
	vel = launch_velocity(pull)
	launches += 1
	var data := {"u": u, "tiron": [roundi(pull.x), roundi(pull.y)], "vel": snappedf(vel.length(), 0.1),
		"carga": snappedf(st.load_at(s), 0.01), "seco": snappedf(st.dry_at(s), 0.01)}
	pull = Vector2.ZERO
	_leave("disparo", data)

func _depart(why: String) -> void:
	var st = strokes[stroke_id]
	vel = st.tangent_at(s) * speed
	releases += 1
	_leave(why, {"u": snappedf(s / st.total, 0.001), "vel": snappedf(absf(speed), 0.1)})

func _leave(why: String, data: Dictionary) -> void:
	data["trazo"] = stroke_id
	data["pos"] = [roundi(pos.x), roundi(pos.y)]
	_log(why, data)
	last_id = stroke_id
	stroke_id = -1
	state = State.FLYING
	# El siguiente arrastre se mide desde cero aunque el botón siga pulsado.
	origin = _mouse

func _check_world() -> void:
	var d := pos.distance_to(target)
	if d < closest_target:
		closest_target = d
		closest_pos = pos
	if d <= target_radius + RADIUS:
		if segment < goals.size() - 1 and not single_segment:
			_rest()
		else:
			_finish(State.SUCCESS, "meta")
		return
	for h in hazards:
		if pos.distance_to(h[0]) <= h[1] + RADIUS:
			_finish(State.FAILED, "peligro")
			return
	if pos.x < -30.0 or pos.x > size.x + 30.0 or pos.y < -400.0 or pos.y > floor_line() + 30.0:
		_finish(State.FAILED, "fuera")
	elif moving >= MAX_TICKS:
		_finish(State.FAILED, "tiempo")

## La gota descansa en el sello: ahí empieza el tramo siguiente.
func _rest() -> void:
	_log("descanso", {"tramo": segment, "pos": [roundi(pos.x), roundi(pos.y)], "ticks": tick,
		"disparos": launches, "sueltas": releases, "trazos": touched, "colocados": positioned})
	segment += 1
	spawn = goals[segment - 1].pos
	target = goals[segment].pos
	target_radius = goals[segment].radius
	_apply_mode()
	_enter()

func _finish(result: State, why: String) -> void:
	state = result
	cause = why
	_log(why, {"pos": [roundi(pos.x), roundi(pos.y)]})

func _log(kind: String, data: Dictionary) -> void:
	data["tipo"] = kind
	data["tick"] = tick
	events.append(data)
