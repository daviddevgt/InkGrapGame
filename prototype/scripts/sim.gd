extends RefCounted
## Simulación determinista a paso fijo, sin nodos.
## Entrada por tick: held (botón), mouse (posición).
##
## Un solo verbo: mantener = adherirse, arrastrar = tensar, soltar = salir.
## Los modos solo limitan qué se permite:
##   ARC   al tocar un trazo la gota queda anclada
##   FLOW  la gota recorre el trazo y arrastrar no hace nada
##   BOTH  recorre el trazo y, al arrastrar, se ancla en ese punto

const Stroke := preload("res://scripts/stroke.gd")

enum Mode { ARC, FLOW, BOTH }
enum State { WAITING, FLYING, RIDING, ANCHORED, SUCCESS, FAILED }

const VERSION := 2
const DT := 1.0 / 120.0
const GRAVITY := 1100.0
const RADIUS := 9.0
const PAGE := Rect2(0, 0, 1280, 800)
const MAX_TICKS := 120 * 20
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

var mode: Mode
var strokes: Array = []
var target := Vector2.ZERO
var target_radius := 22.0
var hazards: Array = []     # [Vector2 centro, float radio]
var spawn := Vector2.ZERO
var allow_reuse := false

var state := State.WAITING
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var tick := 0
var stroke_id := -1
var last_id := -1
var s := 0.0
var speed := 0.0            # velocidad a lo largo del trazo
var side := 1.0
var origin := Vector2.ZERO  # donde empieza a medirse el arrastre
var pull := Vector2.ZERO
var cause := ""
var closest_target := INF
var closest_pos := Vector2.ZERO
var touched := 0
var launches := 0           # salidas por arco
var releases := 0           # salidas por corriente
var events: Array = []
var _was_held := false
var _mouse := Vector2.ZERO

func setup(m: Mode, room: Dictionary, generic := false) -> void:
	mode = m
	strokes.clear()
	for d in room.strokes:
		strokes.append(Stroke.new(d, generic))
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
	speed = 0.0
	pull = Vector2.ZERO
	cause = ""
	closest_target = INF
	closest_pos = spawn
	touched = 0
	launches = 0
	releases = 0
	events = []
	# Evita que un botón ya pulsado cuente como pulsación nueva.
	_was_held = true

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
	_check_world()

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
	var st = strokes[i]
	var t: Vector2 = st.tangent_at(s)
	var n := t.orthogonal()
	side = 1.0 if (prev - st.point_at(s)).dot(n) >= 0.0 else -1.0
	# Alineación: 1 = llega paralelo al trazo (conserva impulso), 0 = de frente.
	var align := absf(vel.normalized().dot(t))
	_log("contacto", {"trazo": i, "u": snappedf(s / st.total, 0.001),
		"vel": snappedf(vel.length(), 0.1), "alineacion": snappedf(align, 0.01)})
	speed = vel.dot(t) * KEEP_SPEED
	state = State.RIDING
	_snap()
	if mode == Mode.ARC or (mode == Mode.BOTH and _dragging()):
		_anchor()

func _dragging() -> bool:
	return _mouse.distance_to(origin) > DEAD_ZONE

func _snap() -> void:
	var st = strokes[stroke_id]
	var n: Vector2 = st.tangent_at(s).orthogonal() * side
	pos = st.point_at(s) + n * (st.width_at(s) * 0.5 + RADIUS)

func _ride(held: bool) -> void:
	if not held:
		_depart("suelta")
		return
	if mode == Mode.BOTH and _dragging():
		_anchor()
		return
	var st = strokes[stroke_id]
	var t: Vector2 = st.tangent_at(s)
	speed += GRAVITY * Vector2.DOWN.dot(t) * DT
	var drag: float = DRAG_BASE + DRAG_LOAD * st.load_at(s) * (1.0 - st.dry_at(s))
	speed -= speed * drag * DT
	var next := s + speed * DT
	if next <= 0.0 or next >= st.total:
		s = clampf(next, 0.0, st.total)
		_snap()
		_depart("extremo")
		return
	s = next
	_snap()
	vel = st.tangent_at(s) * speed

func _anchor() -> void:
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
