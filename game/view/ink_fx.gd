class_name InkFx
extends Node2D
## Efectos de tinta: gotas, salpicaduras, trazos y aros pintados a mano.
##
## Hay un número fijo de partículas que se reutilizan. Cada una se calcula a partir de
## su nacimiento (posición, velocidad y edad), así que su recorrido no depende de la
## tasa de refresco. Son dibujo: no tocan nada.

const ATLAS: Texture2D = preload("res://arte/efectos/tinta.png")
const CELL := 128.0
const COLUMNS := 4
const CAPACITY := 220
const DROP_SCALE := 2.5       # la gota pintada no llena su casilla

## Celdas del atlas (ver arte/produccion/efectos.py).
enum Art { DROP_A, DROP_B, DROP_C, SPLAT_A, SPLAT_B, STREAK, RING, PETAL, LEAF, FLAKE, GLOW, SMOKE }
## FLY: sale lanzada y frena. STAIN: queda donde nace. WAVE: aro que se abre.
## GATHER: viaja desde su origen hasta un punto.
enum Kind { FLY, STAIN, WAVE, GATHER }

var _kind := PackedByteArray()
var _art := PackedByteArray()
var _from := PackedVector2Array()
var _vel := PackedVector2Array()     # FLY: velocidad. GATHER: destino.
var _born := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _grow := PackedFloat32Array()    # tamaño final respecto al inicial
var _angle := PackedFloat32Array()
var _fall := PackedFloat32Array()    # gravedad propia
var _drag := PackedFloat32Array()
var _color := PackedColorArray()
var _next := 0
var _time := 0.0
var _seed := 1.0
var _until := 0.0                    # cuándo se apaga la última partícula

var enabled := true:
	set(value):
		if enabled and not value:
			clear()
		enabled = value

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for array in [_kind, _art, _from, _vel, _born, _life, _size, _grow, _angle, _fall, _drag, _color]:
		array.resize(CAPACITY)
	clear()

func clear() -> void:
	_life.fill(0.0)
	_next = 0
	_seed = 1.0
	queue_redraw()

func alive() -> int:
	var n := 0
	for i in CAPACITY:
		if _life[i] > 0.0 and _time - _born[i] < _life[i]:
			n += 1
	return n

## Posición de una partícula en este instante (para las pruebas).
func place(i: int) -> Vector2:
	var t := maxf(_time - _born[i], 0.0)
	if _kind[i] == Kind.GATHER:
		var k := clampf(t / _life[i], 0.0, 1.0)
		return _from[i].lerp(_vel[i], k * k)
	if _kind[i] != Kind.FLY:
		return _from[i]
	var d := maxf(_drag[i], 0.01)
	var gone := (1.0 - exp(-d * t)) / d
	return _from[i] + _vel[i] * gone + Vector2(0, _fall[i] * (t - gone) / d)

func _velocity_of(i: int) -> Vector2:
	var t := maxf(_time - _born[i], 0.0)
	var d := maxf(_drag[i], 0.01)
	var e := exp(-d * t)
	return _vel[i] * e + Vector2(0, _fall[i] * (1.0 - e) / d)

func advance(delta: float) -> void:
	var busy := _time < _until
	_time += delta
	# Sin partículas no hay nada que volver a dibujar (basta una vez para borrarlas).
	if busy:
		queue_redraw()

func _rand() -> float:
	_seed += 1.0
	return Motion.chance(_seed)

func _between(a: float, b: float) -> float:
	return lerpf(a, b, _rand())

func _emit(kind: Kind, art: int, from: Vector2, vel: Vector2, life: float, size: float, color: Color,
		angle := 0.0, grow := 1.0, fall := 0.0, drag := 0.0, delay := 0.0) -> void:
	if not enabled:
		return
	var i := _next
	_next = (_next + 1) % CAPACITY
	_kind[i] = kind
	_art[i] = art
	_from[i] = from
	_vel[i] = vel
	_born[i] = _time + delay
	_life[i] = life
	_until = maxf(_until, _time + delay + life)
	_size[i] = size
	_grow[i] = grow
	_angle[i] = angle
	_fall[i] = fall
	_drag[i] = drag
	_color[i] = color

func _drop(from: Vector2, vel: Vector2, life: float, size: float, color: Color, fall := 900.0, drag := 3.0) -> void:
	_emit(Kind.FLY, Art.DROP_A + int(_rand() * 2.999), from, vel, life, size * DROP_SCALE, color, 0.0, 0.55,
		fall, drag)

# ------------------------------------------------------------ efectos

## Contacto con un trazo. at: punto de apoyo; normal: hacia la gota; force: 0 a 1.
func contact(at: Vector2, normal: Vector2, travel: Vector2, force: float) -> void:
	var ink := Palette.of("tinta")
	var tangent := normal.orthogonal()
	var forward := signf(travel.dot(tangent))
	var drops := 2 + int(force * 11.0)
	for n in drops:
		var side := 1.0 if _rand() < 0.5 + 0.3 * forward else -1.0
		var dir := (tangent * side + normal * _between(0.12, 0.95)).normalized()
		_drop(at + tangent * side * _between(2.0, 7.0), dir * _between(50.0, 120.0 + 240.0 * force)
			+ travel * 0.12, _between(0.22, 0.45), _between(3.0, 5.0 + 5.0 * force), Color(ink, 0.85))
	if force > 0.12:
		_emit(Kind.STAIN, Art.SPLAT_A + int(_rand() * 1.999), at, Vector2.ZERO, 0.5 + force * 0.9,
			18.0 + 34.0 * force, Color(ink, 0.45 + 0.35 * force), normal.angle() + PI * 0.5, 1.25)
	if force > 0.5:
		_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.28, 18.0, Color(ink, 0.45 * force), _rand() * TAU,
			1.6 + force * 1.8)
		for side in [-1.0, 1.0]:
			_emit(Kind.FLY, Art.STREAK, at + tangent * side * 9.0, tangent * side * 130.0 * force, 0.22,
				20.0 + 18.0 * force, Color(ink, 0.55), (tangent * side).angle(), 1.5, 0.0, 9.0)

## Salida de un arco. power: 0 a 1.
func launch(at: Vector2, dir: Vector2, power: float) -> void:
	var ink := Palette.of("tinta")
	var back := -dir
	for n in 4 + int(power * 12.0):
		var spread := back.rotated(_between(-0.75, 0.75))
		_drop(at + spread * _between(4.0, 9.0), spread * _between(60.0, 140.0 + 320.0 * power),
			_between(0.22, 0.5), _between(2.5, 4.0 + 5.0 * power), Color(ink, 0.8), 700.0, 4.0)
	for n in 1 + int(power * 2.5):
		var side := back.orthogonal() * _between(-9.0, 9.0)
		_emit(Kind.FLY, Art.STREAK, at + side + back * _between(6.0, 18.0), back * _between(40.0, 150.0) * power,
			_between(0.16, 0.28), _between(22.0, 26.0 + 38.0 * power), Color(ink, 0.38), dir.angle(), 1.35, 0.0, 6.0)
	_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.30, 14.0, Color(ink, 0.30 + 0.35 * power), _rand() * TAU,
		1.8 + 2.2 * power)
	_emit(Kind.STAIN, Art.SPLAT_B, at, Vector2.ZERO, 0.7, 14.0 + 14.0 * power, Color(ink, 0.35),
		_rand() * TAU, 1.2)

## Salida de un trazo sin impulso añadido.
func release(at: Vector2, vel: Vector2) -> void:
	var speed := vel.length()
	if speed < 60.0:
		return
	var ink := Palette.of("tinta")
	var power := clampf(speed / 700.0, 0.0, 1.0)
	for n in 2 + int(power * 5.0):
		var dir := (-vel).normalized().rotated(_between(-0.5, 0.5))
		_drop(at + dir * 5.0, dir * _between(30.0, 90.0) + vel * 0.25, _between(0.2, 0.4),
			_between(2.0, 4.5), Color(ink, 0.7))

## Salpicadura mientras la gota recorre un trazo deprisa.
func spray(at: Vector2, normal: Vector2, vel: Vector2) -> void:
	var ink := Palette.of("tinta")
	var dir := (-vel.normalized() + normal * _between(0.2, 0.9)).normalized()
	_drop(at, dir * _between(30.0, 110.0) + vel * 0.18, _between(0.18, 0.34), _between(1.8, 3.6),
		Color(ink, 0.65), 800.0, 4.0)

## Trazo de velocidad detrás de un vuelo rápido.
func streak(at: Vector2, vel: Vector2) -> void:
	var side := vel.normalized().orthogonal() * _between(-11.0, 11.0)
	_emit(Kind.STAIN, Art.STREAK, at + side - vel.normalized() * 12.0, Vector2.ZERO, 0.2,
		_between(20.0, 36.0), Palette.of("tinta", 0.28), vel.angle(), 1.1)

## Motas de tinta que acuden al arco mientras se tensa.
func gather(center: Vector2, tension: float) -> void:
	var a := _rand() * TAU
	var from := center + Vector2.from_angle(a) * _between(22.0, 40.0)
	_emit(Kind.GATHER, Art.DROP_A + int(_rand() * 2.999), from, center, _between(0.2, 0.32),
		2.0 + 2.5 * tension, Palette.of("tinta", 0.35 + 0.3 * tension), (center - from).angle(), 0.5)

## La gota se deshace. toward: hacia dónde la arrastra lo que la ha tragado.
func disperse(at: Vector2, vel: Vector2, toward := Vector2.INF) -> void:
	var ink := Palette.of("tinta")
	var sucked := toward != Vector2.INF
	var away := (at - toward).normalized() if sucked else Vector2.ZERO
	for n in 22:
		var dir := Vector2.from_angle(TAU * n / 22.0 + _between(-0.2, 0.2))
		# Contra una mancha, media gota salpica hacia el papel, donde se ve.
		if sucked and (n % 2 == 0 or dir.dot(away) < -0.2):
			var start := at + dir * _between(5.0, 24.0)
			_emit(Kind.GATHER, Art.DROP_A + n % 3, start, toward + dir * _between(0.0, 8.0),
				_between(0.28, 0.5), _between(3.0, 7.0), Color(ink, 0.85), (toward - start).angle(), 0.35)
		else:
			_drop(at + dir * 4.0, dir * _between(60.0, 260.0) + vel * 0.2, _between(0.35, 0.65),
				_between(3.0, 8.0), Color(ink, 0.85), 600.0, 4.0)
	# Un resto de la bandana: así se reconoce que es el personaje.
	for n in 4:
		var dir := Vector2.from_angle(_rand() * TAU)
		_emit(Kind.FLY, Art.LEAF, at, dir * _between(40.0, 150.0) if not sucked else (toward - at) * 3.0,
			0.45, _between(5.0, 9.0), Palette.of("bermellon", 0.9), dir.angle(), 0.4, 300.0, 4.0)
	_emit(Kind.STAIN, Art.SPLAT_A, at, Vector2.ZERO, 0.9, 38.0, Color(ink, 0.6), _rand() * TAU, 1.5)
	_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.38, 18.0, Color(ink, 0.65), _rand() * TAU, 3.4)
	if sucked:
		# La mancha acusa el bocado: un cerco claro sobre su negro.
		_emit(Kind.WAVE, Art.RING, at.lerp(toward, 0.4), Vector2.ZERO, 0.42, 20.0, Palette.of("gofun", 0.55),
			_rand() * TAU, 3.0)

## Gotas que vuelven al centro: la tinta se recompone.
func recompose(at: Vector2) -> void:
	for n in 11:
		var dir := Vector2.from_angle(TAU * n / 11.0 + _between(-0.25, 0.25))
		var from := at + dir * _between(20.0, 38.0)
		_emit(Kind.GATHER, Art.DROP_A + n % 3, from, at + dir * 5.0, _between(0.16, 0.26),
			_between(3.0, 5.5), Palette.of("tinta", 0.7), (at - from).angle(), 0.6)

## Llegada a un sello de descanso.
func arrive(at: Vector2, radius: float) -> void:
	var red := Palette.of("bermellon")
	_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.55, radius * 1.8, Color(red, 0.75), _rand() * TAU, 2.3,
		0.0, 0.0, 0.08)
	_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.75, radius * 1.4, Palette.of("tinta", 0.30), _rand() * TAU,
		3.4, 0.0, 0.0, 0.16)
	for n in 12:
		var dir := Vector2.from_angle(TAU * n / 12.0 + _between(-0.2, 0.2))
		_drop(at + dir * radius * 0.7, dir * _between(70.0, 170.0), _between(0.35, 0.6), _between(2.5, 5.0),
			Color(red if n % 2 == 0 else Palette.of("tinta"), 0.85), 420.0, 5.0)

## El nudo de un remate frena la gota.
func knot(at: Vector2) -> void:
	_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.4, 20.0, Palette.of("tinta", 0.45), _rand() * TAU, 2.2)

## Un toque de pincel sobre la interfaz: al pulsar o al escribir.
func spatter(at: Vector2, power: float, color := Color(0, 0, 0, 0)) -> void:
	var tone := Palette.of("tinta") if color.a == 0.0 else color
	for n in 5 + int(power * 10.0):
		var dir := Vector2.from_angle(_rand() * TAU)
		_drop(at + dir * 4.0, dir * _between(40.0, 90.0 + 220.0 * power), _between(0.25, 0.55),
			_between(2.0, 3.0 + 4.0 * power), Color(tone, 0.8), 320.0, 4.5)
	_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.34, 20.0 + 20.0 * power, Color(tone, 0.45 * power + 0.15),
		_rand() * TAU, 2.2)

## El sello final se estampa.
func stamp(at: Vector2, radius: float) -> void:
	var red := Palette.of("bermellon")
	for n in 26:
		var dir := Vector2.from_angle(TAU * n / 26.0 + _between(-0.15, 0.15))
		_drop(at + dir * radius * 0.9, dir * _between(90.0, 300.0), _between(0.4, 0.85), _between(2.5, 7.0),
			Color(red, 0.85), 380.0, 4.0)
	for n in 3:
		_emit(Kind.WAVE, Art.RING, at, Vector2.ZERO, 0.6 + n * 0.18, radius * 2.0, Color(red, 0.6 - n * 0.14),
			_rand() * TAU, 2.4 + n, 0.0, 0.0, n * 0.09)
	_emit(Kind.STAIN, Art.SPLAT_B, at, Vector2.ZERO, 1.6, radius * 3.6, Color(red, 0.28), _rand() * TAU, 1.15)

func _draw() -> void:
	for i in CAPACITY:
		if _life[i] <= 0.0:
			continue
		var t := _time - _born[i]
		if t < 0.0 or t >= _life[i]:
			continue
		var k := t / _life[i]
		var size := _size[i] * lerpf(1.0, _grow[i], Motion.ease_out(k))
		var color := _color[i]
		var angle := _angle[i]
		var shape := Vector2.ONE * size
		match _kind[i]:
			Kind.FLY:
				color.a *= 1.0 - smoothstep(0.55, 1.0, k)
				if _art[i] <= Art.DROP_C:
					# La gota apunta y se alarga según su velocidad.
					var v := _velocity_of(i)
					angle = v.angle()
					var long := 1.0 + clampf(v.length() / 260.0, 0.0, 1.4)
					shape = Vector2(size * long, size / sqrt(long))
				elif _art[i] == Art.STREAK:
					shape = Vector2(size, size * 0.34)
				else:
					angle += t * 7.0 * Motion.spread(float(i))
			Kind.STAIN:
				color.a *= smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.35, 1.0, k))
				if _art[i] == Art.STREAK:
					shape = Vector2(size, size * 0.3)
			Kind.WAVE:
				color.a *= (1.0 - k) * (1.0 - k)
			Kind.GATHER:
				color.a *= smoothstep(0.0, 0.25, k)
				shape = Vector2(size * (1.2 + k), size)
		draw_set_transform(place(i), angle)
		var cell := int(_art[i])
		draw_texture_rect_region(ATLAS, Rect2(-shape * 0.5, shape),
			Rect2(Vector2(cell % COLUMNS, cell / COLUMNS) * CELL, Vector2(CELL, CELL)), color)
	draw_set_transform(Vector2.ZERO)
