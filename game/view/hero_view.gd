class_name HeroView
extends Node2D
## El ninja de tinta, dibujado sobre la gota. Es solo aspecto: lee la simulación y
## nunca escribe en ella. Su centro es el centro físico y el cuerpo mide Sim.RADIUS;
## capucha, cintas y estela sobresalen sin tocar nada. Las deformaciones y los pequeños
## desplazamientos son breves y vuelven solos al sitio exacto. Ver docs/design/animacion.md.

const ART := "res://arte/ninja/"
const TEX_R := 100.0                 # radio del cuerpo en las texturas
const UNIT := Sim.RADIUS / TEX_R
const CANVAS := Rect2(-160, -160, 320, 320)
const EYE_CENTRE := Vector2(23, -6.5) # punto medio de los ojos en la textura
const FACE_SHARE := 0.5              # el rostro se deforma menos que el cuerpo
const MAX_STRETCH := 0.50
const MIN_STRETCH := -0.28
const MAX_SQUASH := 0.40
const BOIL := 0.32                   # cada cuánto cambia el contorno de la tinta
const TOP_SPEED := 1040.0            # salida más rápida que da un arco
const POP_TIME := 0.30               # recomponerse al reaparecer
const SMEAR_TIME := 0.16
const WISP_TIME := 0.34
const FADE_FAIL := 0.30
const LOOK_AHEAD := 0.13             # con cuánto adelanto se prepara un contacto
const LOOK_STEPS := 6
## Cintas: anclaje en la textura, largo y ancho en px, caída en reposo y desfase.
const TAILS := [
	{"art": "bufanda", "at": Vector2(-82, 36), "length": 8.5, "width": 5.2, "droop": 1.0, "phase": 2.1},
	{"art": "cinta", "at": Vector2(-96, -36), "length": 9.0, "width": 4.2, "droop": 0.75, "phase": 1.3},
	{"art": "cinta", "at": Vector2(-98, -40), "length": 12.0, "width": 5.0, "droop": 0.30, "phase": 0.0},
]
const TAIL_PARTS := 6

var sim: Sim
var reduce_effects := false
var high_contrast := false
var holding := false
var pointer := Vector2.INF           # puntero en el mundo: en reposo, lo sigue con la mirada

var _tex := {}
var _age := 0.0
var _clock := 0.0                    # resto de tiempo sin simular del movimiento secundario
var _pos := Vector2.ZERO
var _drawn := Vector2.ZERO           # centro dibujado en el último fotograma
var _stamp := -1.0                   # desde el acierto

var _squash := Motion.Spring.new(5.5, 0.40)   # contra una superficie, según su normal
var _stretch := Motion.Spring.new(6.5, 0.52)  # según el eje del movimiento
var _tilt := Motion.Spring.new(4.2, 0.68)
var _puff := Motion.Spring.new(3.6, 0.38)     # respiraciones y saltitos de forma
var _hop := Motion.Spring.new(4.0, 0.36)      # saltito vertical en px
var _normal := Vector2.UP
var _axis := 0.0
var _offset := Vector2.ZERO          # distancia al centro real; se apaga enseguida
var _offset_rate := 30.0

var _facing := 1.0
var _turn := 1.0                     # 0 al darse la vuelta, 1 ya girado
var _gaze := Vector2.ZERO
var _glance := Vector2.ZERO          # mirada elegida en reposo
var _glance_wait := 1.4
var _glance_count := 0
var _blink_wait := 2.2
var _blink := -1.0                   # edad del parpadeo en curso
var _blinks := 0
var _gesture := ""
var _gesture_age := 0.0
var _gesture_wait := 3.6
var _gestures := 0
var _idle := 0.0                     # tiempo seguido en reposo
var _wince := 0.0
var _squint := 0.0
var _happy := 0.0
var _born := POP_TIME
var _dead := -1.0                    # desde la derrota
var _sink := Vector2.INF             # lo que se la traga
var _reach := 0.0                    # preparación del contacto que se acerca
var _reach_goal := 0.0
var _reach_dir := Vector2.DOWN
var _smear := {}                     # {"dir", "age", "power"}
var _wisp := {}                      # {"dir", "age", "power"}
var _tails: Array = []               # {"angles": PackedFloat32Array, "spins": PackedFloat32Array}

# Memoria reutilizada para dibujar las cintas sin crear nada en cada fotograma.
var _points := PackedVector2Array()
var _edge_a := PackedVector2Array()
var _edge_b := PackedVector2Array()
var _quad := PackedVector2Array()
var _quad_uv := PackedVector2Array()
var _white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for name in ["halo", "cuerpo_0", "cuerpo_1", "cuerpo_2", "rostro", "mascara", "fajin", "bandana",
			"cinta", "bufanda", "estela", "ojos_abiertos", "ojos_foco", "ojos_cerrados", "ojos_feliz",
			"ojos_dolor"]:
		_tex[name] = load(ART + name + ".png")
	_points.resize(TAIL_PARTS + 1)
	_edge_a.resize(TAIL_PARTS + 1)
	_edge_b.resize(TAIL_PARTS + 1)
	_quad.resize(4)
	_quad_uv.resize(4)

## Colocación sin transición: al abrir una página.
func reset() -> void:
	if sim == null:
		return
	_pos = sim.pos
	_drawn = sim.pos
	for spring in [_squash, _stretch, _tilt, _puff, _hop]:
		spring.set_to(0.0)
	_normal = Vector2.UP
	_axis = 0.0
	_offset = Vector2.ZERO
	_clock = 0.0
	_facing = -1.0 if sim.target.x < sim.pos.x - 1.0 else 1.0
	_turn = 1.0
	_gaze = Vector2.ZERO
	_glance = Vector2.ZERO
	_glance_wait = 1.4
	_blink_wait = 2.2
	_blink = -1.0
	_settle()
	_wince = 0.0
	_squint = 0.0
	_happy = 0.0
	_born = POP_TIME
	_dead = -1.0
	_sink = Vector2.INF
	_stamp = -1.0
	_reach = 0.0
	_reach_goal = 0.0
	_smear = {}
	_wisp = {}
	modulate.a = 1.0
	_tails = []
	for spec in TAILS:
		var angles := PackedFloat32Array()
		var spins := PackedFloat32Array()
		angles.resize(TAIL_PARTS)
		spins.resize(TAIL_PARTS)
		angles.fill(_rest_angle(spec))
		_tails.append({"angles": angles, "spins": spins})
	queue_redraw()

## Reaparición tras reiniciar: la tinta se vuelve a juntar.
func respawn() -> void:
	reset()
	if not reduce_effects:
		_born = 0.0
		modulate.a = 0.0
		_puff.value = -0.10

## Llegada a un sello: la simulación la coloca en su centro; el dibujo llega hasta allí.
func arrive(from: Vector2) -> void:
	reset()
	if reduce_effects:
		return
	_offset = (from - sim.pos).limit_length(60.0)
	_offset_rate = 13.0
	_normal = Vector2.UP
	_squash.value = 0.26
	_hop.kick(-70.0)
	_happy = 0.75

func _settle() -> void:
	_gesture = ""
	_gesture_age = 0.0
	_idle = 0.0

## Eventos de la simulación.
func react(event: Dictionary) -> void:
	match event.tipo:
		"inicio":
			_settle()
			_offset = Vector2.ZERO
			_stretch.kick(2.4)
		"contacto":
			_settle()
			_reach = 0.0
			_reach_goal = 0.0
			_smear = {}
			_offset_rate = 45.0
			var force := impact(event.vel, event.alineacion)
			if sim.stroke_id >= 0:
				_normal = sim.strokes[sim.stroke_id].tangent_at(sim.s).orthogonal() * sim.side
			# La postura del golpe aparece en el mismo fotograma; el muelle la recupera.
			_squash.value = 0.08 + 0.30 * force
			_squash.speed = 0.0
			_stretch.set_to(0.0)
			_tilt.kick(clampf(sim.speed / 220.0, -3.0, 3.0) * force)
			if force > 0.45:
				_wince = 0.07 + 0.09 * force
			else:
				_blink = 0.0
			_flick(_normal.angle(), 3.0 + 9.0 * force)
		"ancla":
			_settle()
			_squash.value = maxf(_squash.value, 0.12)
			if sim.stroke_id >= 0:
				_normal = sim.strokes[sim.stroke_id].tangent_at(sim.s).orthogonal() * sim.side
			# El arco se tensa desde donde estaba, sin salto.
			if not reduce_effects:
				_offset -= sim.pull * 0.45
				_offset_rate = 26.0
		"disparo":
			var power := clampf(event.vel / TOP_SPEED, 0.0, 1.0)
			var dir := sim.vel.normalized()
			_loose(dir, 0.10 + 0.40 * power)
			_squint = 0.10 + 0.16 * power
			_wisp = {"dir": dir, "age": 0.0, "power": clampf(power, 0.25, 1.0)}
			_smear = {"dir": dir, "age": 0.0, "power": power}
			_flick((-dir).angle(), 10.0 + 14.0 * power)
		"suelta", "extremo":
			var power := clampf(sim.vel.length() / TOP_SPEED, 0.0, 1.0)
			if sim.vel.length() > 1.0:
				_loose(sim.vel.normalized(), 0.06 + 0.24 * power)
			if sim.vel.length() > 180.0:
				_wisp = {"dir": sim.vel.normalized(), "age": 0.0, "power": 0.2 + 0.3 * power}
		"cancela":
			_puff.kick(-1.4)
			if not reduce_effects:
				_offset = _drawn - sim.pos
				_offset_rate = 22.0
		"remate":
			_squash.value = 0.22
			_hop.kick(-30.0)
		"meta":
			_settle()
			_dead = -1.0
			_stamp = 0.0
			_offset = Vector2.ZERO
			_squash.value = 0.20
		"peligro", "fuera", "tiempo":
			_settle()
			_dead = 0.0
			_sink = Vector2.INF
			if event.tipo == "peligro":
				for h in sim.hazards:
					if sim.pos.distance_to(h[0]) <= h[1] + Sim.RADIUS + 2.0:
						_sink = h[0]
			_squash.value = 0.24
			_normal = -sim.vel.normalized() if sim.vel.length() > 1.0 else Vector2.UP

## Fuerza de un contacto, de 0 (roce) a 1: pesa sobre todo la velocidad contra el trazo.
static func impact(speed: float, alignment: float) -> float:
	var into := speed * sqrt(maxf(1.0 - alignment * alignment, 0.0))
	return clampf((into * 0.8 + speed * 0.2 - 90.0) / 640.0, 0.0, 1.0)

## Sale de un trazo: se estira hacia donde va y deja atrás el punto de apoyo.
func _loose(dir: Vector2, amount: float) -> void:
	_settle()
	_axis = dir.angle()
	_stretch.value = amount
	_stretch.speed = 0.0
	_squash.set_to(0.0)
	if not reduce_effects:
		_offset = _drawn - sim.pos
		_offset = _offset.limit_length(Sim.MAX_PULL * 0.5)
		_offset_rate = 34.0

## Sacude las cintas desde la raíz.
func _flick(toward_angle: float, force: float) -> void:
	for i in _tails.size():
		var spins: PackedFloat32Array = _tails[i].spins
		var gap := angle_difference(_tails[i].angles[0], toward_angle)
		spins[0] += signf(gap) * force * (1.0 + 0.2 * i)

## Dónde se está dibujando, que puede ir un instante por detrás del centro real.
func drawn_position() -> Vector2:
	return _drawn

## at: posición interpolada del centro. stamp: segundos desde el acierto, o -1.
func animate(delta: float, at: Vector2, held: bool, stamp := -1.0) -> void:
	if sim == null or _tails.is_empty():
		return
	_pos = at
	holding = held
	_stamp = stamp
	_look_for_contact()
	_clock += minf(delta, Motion.MAX_DELTA)
	while _clock >= Motion.STEP - 0.00001:
		_clock -= Motion.STEP
		_tick(Motion.STEP)
	_drawn = _centre()
	modulate.a = _opacity()
	queue_redraw()

func _tick(dt: float) -> void:
	_age += dt
	_born = minf(_born + dt, POP_TIME)
	_turn = minf(_turn + dt * 8.0, 1.0)
	_wince = maxf(_wince - dt, 0.0)
	_squint = maxf(_squint - dt, 0.0)
	_happy = maxf(_happy - dt, 0.0)
	if _dead >= 0.0:
		_dead += dt
	for effect in [_wisp, _smear]:
		if not effect.is_empty():
			effect.age += dt
	if not _wisp.is_empty() and (_wisp.age >= WISP_TIME or sim.state != Sim.State.FLYING):
		_wisp = {}
	if not _smear.is_empty() and (_smear.age >= SMEAR_TIME or sim.state != Sim.State.FLYING):
		_smear = {}
	_reach = lerpf(_reach, _reach_goal, Motion.toward(22.0, dt))
	_offset *= 1.0 - Motion.toward(_offset_rate, dt)
	_idle = _idle + dt if _resting() else 0.0
	_play_idle(dt)
	_shape(dt)
	_look(dt)
	_wave_tails(dt)

## Quieta y sin nada que hacer: en la salida, en un sello o en un remate.
func _resting() -> bool:
	if _dead >= 0.0 or _stamp >= 0.0:
		return false
	return sim.state == Sim.State.WAITING or (sim.state == Sim.State.RIDING and sim.is_resting())

## Pequeños gestos, separados por pausas desiguales para que no se note el ciclo.
func _play_idle(dt: float) -> void:
	if reduce_effects:
		return
	if not _resting():
		_gesture = ""
		return
	if _gesture != "":
		var landed := _gesture == "bote" and _gesture_age < 0.24 and _gesture_age + dt >= 0.24
		_gesture_age += dt
		if landed:
			_normal = Vector2.UP
			_squash.value = 0.15
		if _gesture_age > (1.1 if _gesture == "asoma" else 0.6):
			_gesture = ""
		return
	if _idle < _gesture_wait:
		return
	_gestures += 1
	_idle = 0.0
	_gesture_wait = 2.8 + 3.4 * Motion.chance(_gestures * 3.7)
	_gesture_age = 0.0
	_gesture = ["bote", "asoma", "sacude", "suspira", "cintas"][int(Motion.chance(_gestures * 9.1) * 4.999)]
	match _gesture:
		"bote":
			_hop.kick(-85.0)
			_stretch.kick(-0.8)
			_axis = PI * 0.5
		"sacude":
			_tilt.kick(5.5 * _facing)
			_puff.kick(0.9)
		"suspira":
			_puff.kick(-1.7)
		"cintas":
			_flick(Vector2(-_facing, -0.8).angle(), 9.0)

func _shape(dt: float) -> void:
	var stretch := 0.0
	var squash := 0.0
	var tilt := 0.0
	match sim.state:
		Sim.State.WAITING:
			tilt = clampf((sim.target.y - sim.pos.y) / 900.0, -0.12, 0.12) * _facing
		Sim.State.FLYING:
			var speed := sim.vel.length()
			if speed > 1.0:
				_turn_axis(sim.vel.angle(), 18.0, dt)
			# Estirada al subir y al caer; recogida en la cima.
			var apex := 1.0 - smoothstep(60.0, 260.0, absf(sim.vel.y))
			stretch = clampf((speed - 120.0) / 3000.0, 0.0, 0.24) * (1.0 - 0.45 * apex)
			_puff.goal = 0.05 * apex
			tilt = clampf(sim.vel.y / 1300.0, -0.32, 0.34) * _facing
			if _reach > 0.01:
				# Antes de tocar, se alarga hacia la superficie.
				_turn_axis(_reach_dir.angle(), 40.0 * _reach, dt)
				stretch = lerpf(stretch, 0.22, _reach)
		Sim.State.RIDING:
			var tangent: Vector2 = sim.strokes[sim.stroke_id].tangent_at(sim.s)
			_normal = tangent.orthogonal() * sim.side
			_turn_axis(tangent.angle(), 16.0, dt)
			var run := clampf(absf(sim.speed) / 620.0, 0.0, 1.0)
			stretch = 0.03 + 0.24 * run
			squash = 0.07 + 0.06 * run
			if run > 0.05:
				# Latido del avance: la tinta se arrastra a empujones.
				stretch += sin(sim.s * 0.13) * 0.035 * run
			else:
				squash = 0.05
			var along := tangent if tangent.x >= 0.0 else -tangent
			tilt = clampf(along.angle(), -0.55, 0.55) + clampf(sim.speed * tangent.x / 2200.0, -0.16, 0.16)
		Sim.State.ANCHORED:
			var t := _tension()
			# Comprimida en la dirección del tirón: cuanto más tensa, más recogida.
			_turn_axis(sim.pull.angle() + PI * 0.5 if sim.pull.length() > 1.0 else 0.0, 24.0, dt)
			stretch = 0.15 * t + 0.02 * minf(sim.pull.length() / Sim.DEAD_ZONE, 1.0)
			squash = 0.02 + 0.03 * t
			tilt = clampf(-sim.pull.x / Sim.MAX_PULL * 0.34, -0.30, 0.30)
	if sim.state != Sim.State.FLYING:
		_puff.goal = 0.0
	_stretch.goal = stretch
	_squash.goal = squash
	_tilt.goal = tilt
	_stretch.step(dt)
	_squash.step(dt)
	_tilt.step(dt)
	_puff.step(dt)
	_hop.step(dt)

## El eje de deformación no tiene sentido: girar media vuelta es lo mismo.
func _turn_axis(wanted: float, rate: float, dt: float) -> void:
	_axis += angle_difference(_axis * 2.0, wanted * 2.0) * 0.5 * Motion.toward(rate, dt)

func _look(dt: float) -> void:
	var heading := _heading()
	if _gesture == "asoma" and _gesture_age < 0.75:
		heading = Vector2(-_glance_side(), 0.1)
	if absf(heading.x) > 0.25 and signf(heading.x) != _facing:
		_facing = signf(heading.x)
		_turn = 0.0
	var wanted := heading.limit_length(1.0)
	if _resting() and not reduce_effects:
		_glance_wait -= dt
		if _glance_wait <= 0.0:
			_glance_count += 1
			_glance_wait = 0.7 + 2.0 * Motion.chance(_glance_count * 5.3)
			var pick := Motion.chance(_glance_count * 2.9)
			if pick < 0.45:
				_glance = Vector2.ZERO
			else:
				_glance = Vector2(Motion.spread(_glance_count * 1.7), Motion.spread(_glance_count * 4.1) * 0.8)
		if pointer != Vector2.INF and pointer.distance_to(_pos) < 200.0:
			wanted = (pointer - _pos).limit_length(60.0) / 60.0
		elif _glance != Vector2.ZERO:
			wanted = _glance
	if _reach > 0.3:
		wanted = _reach_dir
	_gaze = _gaze.lerp(wanted, Motion.toward(16.0, dt))
	_blink_wait -= dt
	if _blink >= 0.0:
		_blink += dt
		if _blink > 0.17:
			_blink = -1.0
	elif _blink_wait <= 0.0:
		_blinks += 1
		_blink = 0.0
		# Pausas desiguales y, a veces, dos seguidos.
		_blink_wait = 0.22 if Motion.chance(_blinks * 7.7) < 0.18 else 1.6 + 3.4 * Motion.chance(_blinks * 1.3)

## Lado del sello respecto a la gota: asomarse es mirar al contrario.
func _glance_side() -> float:
	return -1.0 if sim.target.x < sim.pos.x else 1.0

## Si mantiene pulsado y va a tocar un trazo enseguida, se prepara. Solo mira.
func _look_for_contact() -> void:
	_reach_goal = 0.0
	if reduce_effects or sim.state != Sim.State.FLYING or not holding:
		return
	var p := sim.pos
	var v := sim.vel
	var step := LOOK_AHEAD / LOOK_STEPS
	for k in LOOK_STEPS:
		v.y += Sim.GRAVITY * step
		p += v * step
		for i in sim.strokes.size():
			var st: Stroke = sim.strokes[i]
			if i == sim.last_id or not st.bounds.grow(24.0).has_point(p):
				continue
			var near: Array = st.closest(p)
			if near[0] <= st.width_at(near[1]) * 0.5 + Sim.RADIUS + 2.0:
				_reach_goal = 1.0 - float(k) / LOOK_STEPS
				_reach_dir = (st.point_at(near[1]) - sim.pos).normalized()
				return

func _velocity() -> Vector2:
	return sim.vel if sim.state in [Sim.State.FLYING, Sim.State.RIDING] and _dead < 0.0 else Vector2.ZERO

func _tension() -> float:
	if sim.state != Sim.State.ANCHORED or sim.pull.length() <= Sim.DEAD_ZONE:
		return 0.0
	return clampf((sim.pull.length() - Sim.DEAD_ZONE) / (Sim.MAX_PULL - Sim.DEAD_ZONE), 0.0, 1.0)

## Hacia dónde mira, con longitud de 0 a 1.
func _heading() -> Vector2:
	match sim.state:
		Sim.State.WAITING:
			return (sim.target - sim.pos).normalized()
		Sim.State.ANCHORED:
			if sim.pull.length() > Sim.DEAD_ZONE:
				return -sim.pull.normalized()
			return Vector2(_facing, 0.0)
		Sim.State.FLYING, Sim.State.RIDING:
			return sim.vel / maxf(sim.vel.length(), 90.0)
	return Vector2(_facing, 0.0)

func _rest_angle(spec: Dictionary) -> float:
	return Vector2(-_facing, spec.droop).angle()

## Cada cinta es una cadena: la raíz sigue al movimiento y cada tramo sigue al anterior.
func _wave_tails(dt: float) -> void:
	var velocity := _velocity()
	var speed := velocity.length()
	var tension := _tension()
	var wind := Motion.wobble(_age * 0.55, 3.0)
	for i in _tails.size():
		var spec: Dictionary = TAILS[i]
		var angles: PackedFloat32Array = _tails[i].angles
		var spins: PackedFloat32Array = _tails[i].spins
		var wanted := _rest_angle(spec) + wind * 0.22
		if tension > 0.0:
			# A un lado del tirón: la línea de puntería queda despejada.
			var left := sim.pull.angle() - 1.85
			var right := sim.pull.angle() + 1.85
			wanted = (left if sin(left) < sin(right) else right) + 0.22 * (i - 1)
		elif speed > 20.0:
			wanted = lerp_angle(wanted, (-velocity).angle() + 0.16 * (i - 1), clampf(speed / 420.0, 0.0, 1.0))
		if reduce_effects:
			angles.fill(wanted)
			spins.fill(0.0)
			continue
		var flutter := 0.05 + clampf(speed / 600.0, 0.0, 1.0) * 0.16 + tension * 0.13
		var beat: float = _age * (3.0 + speed / 80.0 + tension * 17.0) + spec.phase
		for k in TAIL_PARTS:
			var goal: float = wanted if k == 0 else angles[k - 1] + sin(beat - k * 1.15) * flutter
			var stiff := 150.0 if k == 0 else 520.0 - k * 45.0
			var damp := 15.0 if k == 0 else 26.0
			spins[k] += (angle_difference(angles[k], goal) * stiff - spins[k] * damp) * dt
			angles[k] += spins[k] * dt

## Centro donde se dibuja: el físico, más el salto y el desfase que se están apagando.
func _centre() -> Vector2:
	var at := _pos + _offset
	if reduce_effects:
		return at
	at.y += _hop.value
	if _tension() > 0.7:
		# Temblor de esfuerzo cerca de la tensión máxima.
		var k := (_tension() - 0.7) / 0.3
		at += Vector2(Motion.wobble(_age * 34.0, 1.0), Motion.wobble(_age * 34.0, 2.0)) * 0.65 * k
	if _dead >= 0.0 and _sink != Vector2.INF:
		at = at.lerp(_sink, smoothstep(0.02, FADE_FAIL, _dead) * 0.75)
	if _stamp >= 0.0:
		# Dos saltos de alegría y se recoge en el sello.
		at.y -= absf(sin(_stamp * PI / 0.34)) * 17.0 * exp(-_stamp * 2.4)
		at = at.lerp(sim.target, smoothstep(0.35, 0.85, _stamp))
	return at

func _opacity() -> float:
	if _dead >= 0.0:
		return 1.0 - smoothstep(0.05, FADE_FAIL, _dead)
	if _stamp >= 0.0:
		return 1.0 - smoothstep(0.85, 1.28, _stamp)
	if _born < POP_TIME:
		return smoothstep(0.0, 0.13, _born)
	return 1.0

## Textura -> mundo. share: parte de la deformación que recibe la pieza.
func _frame(share := 1.0) -> Transform2D:
	var calm := 0.55 if reduce_effects else 1.0
	var s := clampf(_stretch.value, MIN_STRETCH, MAX_STRETCH) * share * calm
	var along := Transform2D(_axis, Vector2.ZERO) \
		* Transform2D(Vector2(1.0 + s, 0), Vector2(0, 1.0 / (1.0 + s * 0.7)), Vector2.ZERO) \
		* Transform2D(-_axis, Vector2.ZERO)
	var c := clampf(_squash.value, -0.22, MAX_SQUASH) * share * calm
	var n := _normal.angle()
	var against := Transform2D(n, Vector2.ZERO) \
		* Transform2D(Vector2(1.0 - c, 0), Vector2(0, 1.0 + c * 0.75), Vector2.ZERO) \
		* Transform2D(-n, Vector2.ZERO)
	var size := Vector2.ONE
	if not reduce_effects:
		if _resting() or sim.is_resting():
			# Respiración de dos ritmos: nunca se repite igual.
			var breath := sin(_age * 2.5) * 0.030 + sin(_age * 0.93) * 0.012
			size = Vector2(1.0 - breath * 0.65, 1.0 + breath)
		var puff := clampf(_puff.value, -0.2, 0.2)
		size *= Vector2(1.0 + puff, 1.0 - puff * 0.4)
		if _born < POP_TIME:
			# Vuelve desde una gota pequeña, con un leve rebote.
			size *= 0.35 + 0.65 * Motion.ease_back(_born / POP_TIME, 2.2)
		if _dead >= 0.0:
			size *= 1.0 - 0.7 * smoothstep(0.03, FADE_FAIL, _dead)
		size.x *= lerpf(0.68, 1.0, Motion.ease_out(_turn))
	var pose := Transform2D(_tilt.value, Vector2.ZERO) \
		* Transform2D(Vector2(_facing * size.x * UNIT, 0), Vector2(0, size.y * UNIT), Vector2.ZERO)
	# El lado que apoya no se hunde: al aplastarse, el centro baja hacia la superficie.
	var foot := -_normal * Sim.RADIUS * maxf(c, 0.0)
	return Transform2D(0.0, _drawn + foot) * against * along * pose

func _eyes() -> String:
	if _dead >= 0.0 or sim.state == Sim.State.FAILED:
		return "ojos_dolor"
	if sim.state == Sim.State.SUCCESS or _happy > 0.0:
		return "ojos_feliz"
	if _wince > 0.0 or (_born < 0.14 and not reduce_effects):
		return "ojos_cerrados"
	if _squint > 0.0 or _tension() > 0.12 or (sim.state == Sim.State.RIDING and absf(sim.speed) > 320.0):
		return "ojos_foco"
	if not reduce_effects and _blink >= 0.04 and _blink < 0.13:
		return "ojos_cerrados"
	return "ojos_abiertos"

## Abertura de los ojos: se cierran y se abren, se entornan o se agrandan.
func _lids() -> Vector2:
	if reduce_effects:
		return Vector2.ONE
	var eyes := _eyes()
	if eyes == "ojos_cerrados" or eyes == "ojos_feliz" or eyes == "ojos_dolor":
		return Vector2.ONE
	var open := 1.0
	if _blink >= 0.0:
		open = 1.0 - 0.75 * Motion.pulse(_blink, 0.04, 0.13)
	if eyes == "ojos_foco":
		open *= 1.0 - 0.28 * _tension()
	var wide := 0.0
	if sim.state == Sim.State.FLYING:
		wide = smoothstep(420.0, 900.0, sim.vel.y) * 0.22
	return Vector2(1.0 + wide * 0.4, open * (1.0 + wide))

func _piece(name: String, frame: Transform2D, shift := Vector2.ZERO) -> void:
	draw_set_transform_matrix(frame)
	draw_texture_rect(_tex[name], Rect2(CANVAS.position + shift, CANVAS.size), false)

func _draw() -> void:
	if sim == null or _tails.is_empty():
		return
	var ink := Palette.of("tinta")
	var body := _frame()
	var face := _frame(FACE_SHARE)
	if high_contrast:
		draw_circle(_drawn, Sim.RADIUS + 3.0, Color("f6efd9"))
		draw_arc(_drawn, Sim.RADIUS + 3.0, 0, TAU, 40, ink, 1.0, true)
	_draw_smear(body)
	_piece("halo", body)
	_draw_wisp()
	_draw_tension()
	for i in TAILS.size():
		# Las cintas salen del nudo de la bandana, que se deforma como el rostro.
		_draw_tail(TAILS[i], _tails[i], face if TAILS[i].art == "cinta" else body)
	var running := sim.state == Sim.State.RIDING and absf(sim.speed) > 140.0
	var boil := 0 if reduce_effects else int(_age / (BOIL * (0.35 if running else 1.0))) % 3
	_piece("cuerpo_%d" % boil, body)
	_piece("rostro", face)
	# La mirada se mueve unos píxeles; el eje x ya está reflejado.
	var look := Vector2(_gaze.x * _facing * 7.0, _gaze.y * 6.0)
	var lids := _lids()
	var centre := EYE_CENTRE + look
	_piece(_eyes(), face * Transform2D(Vector2(lids.x, 0), Vector2(0, lids.y), centre - centre * lids), look)
	_piece("mascara", face)
	_piece("fajin", body)
	_piece("bandana", face)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _dead >= 0.0:
		return
	if holding and sim.state in [Sim.State.FLYING, Sim.State.RIDING, Sim.State.ANCHORED]:
		draw_arc(_pos, 17.0, 0, TAU, 40, ink, 1.5 if sim.state == Sim.State.FLYING else 3.0, true)
	if sim.state == Sim.State.WAITING:
		draw_arc(_pos, 20.0 + (0.0 if reduce_effects else sin(_age * 3.0) * 2.0), 0, TAU, 32,
			Palette.of("grafito"), 1.5, true)

## Copias que se quedan atrás en los primeros instantes de una salida fuerte.
func _draw_smear(body: Transform2D) -> void:
	if _smear.is_empty() or reduce_effects or _smear.power < 0.25:
		return
	var k: float = _smear.age / SMEAR_TIME
	var back: Vector2 = -(_smear.dir as Vector2)
	for n in range(3, 0, -1):
		var gap: float = n * (5.0 + 11.0 * _smear.power) * (1.0 - k * 0.6)
		var frame := body.translated(back * gap)
		frame = Transform2D(frame.x * (1.0 - n * 0.09), frame.y * (1.0 - n * 0.09), frame.origin)
		draw_set_transform_matrix(frame)
		draw_texture_rect(_tex.cuerpo_0, CANVAS, false,
			Color(1, 1, 1, (0.34 - n * 0.08) * (1.0 - k) * _smear.power))

## Cinta pintada que ondea desde su anclaje.
func _draw_tail(spec: Dictionary, tail: Dictionary, anchor: Transform2D) -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var angles: PackedFloat32Array = tail.angles
	var segment: float = spec.length / TAIL_PARTS
	# Al correr o tensarse la cinta se tiende más larga.
	segment *= 1.0 + clampf(_velocity().length() / 900.0, 0.0, 0.45) + _tension() * 0.2
	_points[0] = anchor * (spec.at as Vector2)
	for k in TAIL_PARTS:
		_points[k + 1] = _points[k] + Vector2.from_angle(angles[k]) * segment
	for k in TAIL_PARTS + 1:
		var dir := (_points[mini(k + 1, TAIL_PARTS)] - _points[maxi(k - 1, 0)]).normalized()
		var side: Vector2 = dir.orthogonal() * spec.width * 0.5
		_edge_a[k] = _points[k] + side
		_edge_b[k] = _points[k] - side
	var tex: Texture2D = _tex[spec.art]
	for k in TAIL_PARTS:
		var u0 := float(k) / TAIL_PARTS
		var u1 := float(k + 1) / TAIL_PARTS
		_quad[0] = _edge_a[k]
		_quad[1] = _edge_a[k + 1]
		_quad[2] = _edge_b[k + 1]
		_quad[3] = _edge_b[k]
		_quad_uv[0] = Vector2(u0, 0)
		_quad_uv[1] = Vector2(u1, 0)
		_quad_uv[2] = Vector2(u1, 1)
		_quad_uv[3] = Vector2(u0, 1)
		draw_primitive(_quad, _white, _quad_uv, tex)

## Estela breve al salir disparado.
func _draw_wisp() -> void:
	if _wisp.is_empty() or reduce_effects:
		return
	var k: float = _wisp.age / WISP_TIME
	var length: float = (18.0 + 46.0 * _wisp.power) * (0.55 + 0.45 * Motion.ease_out(k * 2.2))
	var height: float = 10.0 + 8.0 * _wisp.power
	draw_set_transform(_drawn, (_wisp.dir as Vector2).angle())
	draw_texture_rect(_tex.estela, Rect2(-length - 3.0, -height * 0.5, length, height * (1.0 - k * 0.6)), false,
		Color(1, 1, 1, (1.0 - k) * 0.85))

## Trazos de esfuerzo a los lados del tirón: más largos y densos cuanto más se tensa.
func _draw_tension() -> void:
	var t := _tension()
	if t <= 0.0:
		return
	var axis := sim.pull.angle()
	var shake := 0.0 if reduce_effects else sin(_age * 47.0) * t * 0.9
	var marks := 1 + int(t * 2.99)
	for side in [-1.0, 1.0]:
		for n in marks:
			var spread: float = axis + side * (1.15 + 0.38 * n)
			var length := 4.0 + 7.0 * t - n
			var from := _drawn + Vector2.from_angle(spread) * (Sim.RADIUS + 4.0 + shake * (1.0 if n % 2 == 0 else -1.0))
			draw_set_transform(from, spread)
			draw_texture_rect(_tex.estela, Rect2(0, -1.6, length, 3.2), false, Color(1, 1, 1, 0.35 + 0.5 * t))
