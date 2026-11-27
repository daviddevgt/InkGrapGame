extends RefCounted
## Simulación determinista a paso fijo. Sin nodos, para poder probarla sin ventana.
## Entrada por tick: held (botón), mouse (posición).

const Stroke := preload("res://scripts/stroke.gd")

enum Mech { ARC, FLOW, PRESSURE }
enum State { WAITING, FLYING, STUCK, RIDING, SUCCESS, FAILED }

const DT := 1.0 / 120.0
const GRAVITY := 1100.0
const RADIUS := 9.0
const PAGE := Rect2(0, 0, 1280, 800)
const MAX_TICKS := 120 * 20
const KEEP_SPEED := 0.92       # velocidad tangencial conservada al entrar (B y C)
const DRAG_BASE := 0.15
const DRAG_PRESS := 0.9        # rozamiento por presión y grosor (B usa presión 0.5)
# H-A
const MAX_PULL := 170.0
const MIN_PULL := 14.0         # por debajo, soltar cancela
const ARC_POWER := 5.4         # px/s por px de arrastre
const GRAB_REACH := 40.0
# H-C
const ADHESION := 2000.0       # aceleración máxima que sostiene la presión 1
const MIN_PRESSURE := 0.08
const PRESSURE_TOP := 150.0
const PRESSURE_BOTTOM := 650.0

var mech: Mech
var strokes: Array = []
var target := Vector2.ZERO
var target_radius := 20.0
var hazards: Array = []        # [Vector2 centro, float radio]
var spawn := Vector2.ZERO
var allow_reuse := false

var state := State.WAITING
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var tick := 0
var stroke_id := -1            # trazo actual
var last_id := -1              # último trazo abandonado
var s := 0.0
var speed := 0.0               # velocidad a lo largo del trazo
var side := 1.0
var pressure := 0.0
var required := 0.0            # presión que exige la curva ahora (H-C)
var aiming := false
var pull := Vector2.ZERO
var grab_s := 0.0
var cause := ""
var closest_target := INF
var touched := 0
var events: Array = []         # registro del intento
var _was_held := false

func setup(m: Mech, room: Dictionary, generic := false) -> void:
	mech = m
	strokes.clear()
	for d in room.strokes:
		strokes.append(Stroke.new(d.ctrl, d.w, generic))
	target = room.target
	target_radius = room.target_radius
	hazards = room.hazards
	spawn = room.spawn
	reset()

func reset() -> void:
	state = State.WAITING
	pos = spawn
	vel = Vector2.ZERO
	tick = 0
	stroke_id = -1
	last_id = -1
	pressure = 0.0
	required = 0.0
	aiming = false
	pull = Vector2.ZERO
	cause = ""
	closest_target = INF
	touched = 0
	events = []
	# Evita que un botón ya pulsado cuente como pulsación nueva.
	_was_held = true

static func pressure_from(mouse: Vector2) -> float:
	return clampf(inverse_lerp(PRESSURE_TOP, PRESSURE_BOTTOM, mouse.y), 0.0, 1.0)

func step(held: bool, mouse: Vector2) -> void:
	var pressed := held and not _was_held
	var released := _was_held and not held
	_was_held = held
	if mech == Mech.PRESSURE:
		pressure = pressure_from(mouse)
	match state:
		State.WAITING:
			if pressed:
				state = State.FLYING
				_log("inicio", {})
		State.FLYING:
			_fly(held)
		State.STUCK:
			_aim(pressed, released, held, mouse)
		State.RIDING:
			_ride(held)
		_:
			return
	if state == State.WAITING:
		return
	tick += 1
	_check_world()

func _fly(held: bool) -> void:
	var prev := pos
	vel.y += GRAVITY * DT
	pos += vel * DT
	for i in strokes.size():
		var st = strokes[i]
		if i == last_id:
			# Libera el trazo recién abandonado solo cuando la gota se ha separado.
			if not allow_reuse or st.closest(pos)[0] < st.width_at(st.closest(pos)[1]) * 0.5 + RADIUS + 6.0:
				continue
			last_id = -1
		if not st.bounds.grow(40.0).has_point(pos):
			continue
		var hit: Array = st.closest(pos)
		var reach: float = st.width_at(hit[1]) * 0.5 + RADIUS
		if hit[0] > reach:
			continue
		if mech == Mech.FLOW and not held:
			continue
		if mech == Mech.PRESSURE and pressure < MIN_PRESSURE:
			continue
		_attach(i, hit[1], prev)
		return

func _attach(i: int, at: float, prev: Vector2) -> void:
	stroke_id = i
	last_id = -1
	s = at
	touched += 1
	var st = strokes[i]
	var t: Vector2 = st.tangent_at(s)
	var n := t.orthogonal()
	side = 1.0 if (prev - st.point_at(s)).dot(n) >= 0.0 else -1.0
	_log("contacto", {"trazo": i, "u": snappedf(s / st.total, 0.001), "vel": snappedf(vel.length(), 0.1)})
	if mech == Mech.ARC:
		state = State.STUCK
		vel = Vector2.ZERO
		aiming = false
		pull = Vector2.ZERO
	else:
		state = State.RIDING
		speed = vel.dot(t) * KEEP_SPEED
	_snap()

func _snap() -> void:
	var st = strokes[stroke_id]
	var n: Vector2 = st.tangent_at(s).orthogonal() * side
	pos = st.point_at(s) + n * (st.width_at(s) * 0.5 + RADIUS)

## Desplazamiento máximo y rigidez según el punto de agarre y el grosor.
func arc_limit(id: int, at: float) -> float:
	var st = strokes[id]
	return MAX_PULL * (0.45 + 0.55 * sin(PI * clampf(at / st.total, 0.0, 1.0)))

func arc_velocity(drag: Vector2) -> Vector2:
	var st = strokes[stroke_id]
	var thick := clampf(inverse_lerp(6.0, 30.0, st.width_at(s)), 0.0, 1.0)
	var out := -drag
	if out.length() < 0.001:
		return Vector2.ZERO
	var n: Vector2 = st.tangent_at(s).orthogonal()
	if n.dot(out) < 0.0:
		n = -n
	# Un trazo grueso empuja más hacia su normal y con más fuerza.
	var dir := out.normalized().slerp(n, 0.08 + 0.35 * thick)
	return dir * out.length() * ARC_POWER * (0.85 + 0.3 * thick)

func _aim(pressed: bool, released: bool, held: bool, mouse: Vector2) -> void:
	var st = strokes[stroke_id]
	if pressed:
		var hit: Array = st.closest(mouse)
		if hit[0] <= st.width_at(hit[1]) * 0.5 + GRAB_REACH:
			s = hit[1]
			grab_s = s
			var n: Vector2 = st.tangent_at(s).orthogonal() * side
			pos = st.point_at(s) + n * (st.width_at(s) * 0.5 + RADIUS)
			aiming = true
			pull = Vector2.ZERO
	if aiming and (held or released):
		pull = (mouse - st.point_at(s)).limit_length(arc_limit(stroke_id, s))
	if aiming and released:
		aiming = false
		if pull.length() < MIN_PULL:
			pull = Vector2.ZERO
			return
		# La gota parte del punto desplazado, del lado hacia el que sale.
		vel = arc_velocity(pull)
		pos = st.point_at(s) + vel.normalized() * (st.width_at(s) * 0.5 + RADIUS)
		_leave("disparo", {"u": snappedf(s / st.total, 0.001), "arrastre": [roundi(pull.x), roundi(pull.y)]})

func _ride(held: bool) -> void:
	var st = strokes[stroke_id]
	if mech == Mech.FLOW and not held:
		_depart("suelta")
		return
	var t: Vector2 = st.tangent_at(s)
	var n: Vector2 = t.orthogonal() * side
	var thick := clampf(inverse_lerp(6.0, 30.0, st.width_at(s)), 0.0, 1.0)
	var load := pressure if mech == Mech.PRESSURE else 0.5
	if mech == Mech.PRESSURE:
		# Fuerza que debe aportar el trazo hacia afuera; si es negativa, hay que adherirse.
		var support: float = speed * speed * st.curvature_at(s).dot(n) - GRAVITY * Vector2.DOWN.dot(n)
		required = maxf(MIN_PRESSURE, -support / ADHESION)
		if pressure < required:
			_depart("presion")
			return
	speed += GRAVITY * Vector2.DOWN.dot(t) * DT
	speed -= speed * (DRAG_BASE + DRAG_PRESS * load * (0.4 + thick)) * DT
	var next := s + speed * DT
	if next <= 0.0 or next >= st.total:
		s = clampf(next, 0.0, st.total)
		_snap()
		_depart("extremo")
		return
	s = next
	_snap()
	vel = st.tangent_at(s) * speed

func _depart(why: String) -> void:
	var st = strokes[stroke_id]
	vel = st.tangent_at(s) * speed
	_leave(why, {"u": snappedf(s / st.total, 0.001), "vel": snappedf(absf(speed), 0.1),
		"presion": snappedf(pressure, 0.01), "exigida": snappedf(required, 0.01)})

func _leave(why: String, data: Dictionary) -> void:
	data["trazo"] = stroke_id
	data["pos"] = [roundi(pos.x), roundi(pos.y)]
	_log(why, data)
	last_id = stroke_id
	stroke_id = -1
	required = 0.0
	state = State.FLYING

func _check_world() -> void:
	closest_target = minf(closest_target, pos.distance_to(target))
	if pos.distance_to(target) <= target_radius + RADIUS:
		_finish(State.SUCCESS, "meta")
		return
	for h in hazards:
		if pos.distance_to(h[0]) <= h[1] + RADIUS:
			_finish(State.FAILED, "peligro")
			return
	if not PAGE.grow(30.0).has_point(pos):
		_finish(State.FAILED, "fuera")
	elif tick >= MAX_TICKS:
		_finish(State.FAILED, "tiempo")

func _finish(result: State, why: String) -> void:
	state = result
	cause = why
	_log(why, {"pos": [roundi(pos.x), roundi(pos.y)]})

func _log(kind: String, data: Dictionary) -> void:
	data["tipo"] = kind
	data["tick"] = tick
	events.append(data)
