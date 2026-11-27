class_name CameraRig
extends RefCounted
## Encuadre de un recorrido. Solo afecta a lo que se ve: la simulación mide el arrastre
## en píxeles de pantalla, así que mover o escalar la cámara no cambia ningún resultado.

const VIEW := Vector2(1280, 800)
const MIN_ZOOM := 0.56
const MARGIN := 170.0        # aire alrededor de lo que debe verse
const SAFE := 0.82           # la gota nunca sale de esta fracción de media pantalla
const AHEAD := 0.30          # segundos de velocidad que se anticipan
const MAX_AHEAD := 260.0
const BOW_ROOM := 420.0      # sitio que se abre hacia donde saldrá un disparo
const ZOOM_STEP := 1.15      # cada paso de zoom del jugador
const MIN_USER_ZOOM := 0.5   # cuánto puede alejar el jugador el encuadre automático

var center := VIEW * 0.5
var zoom := 1.0
var world := VIEW
var _catch_up := 0.0         # tras un reinicio se vuelve deprisa
var _velocity := Vector2.ZERO
## Alejamiento pedido por el jugador, sobre el encuadre automático. 1 = sin cambios.
var user_zoom := 1.0
var _zooming := 0.0          # tras pedir zoom se responde deprisa, aun apuntando
## Zonas de encuadre del tramo en curso: ver Level._views. Vacío = encuadre automático.
var zones: Array = []

func setup(size: Vector2) -> void:
	world = size

func min_zoom() -> float:
	# Una página pequeña no se aleja: la cámara queda fija.
	return maxf(MIN_ZOOM, minf(1.0, maxf(VIEW.x / world.x, VIEW.y / world.y)))

## Zoom con el que cabe entera la obra.
func overview_zoom() -> float:
	return minf(1.0, minf(VIEW.x / world.x, VIEW.y / world.y))

## steps > 0 acerca; steps < 0 aleja. Nunca acerca más que el encuadre automático.
func zoom_by(steps: int) -> void:
	user_zoom = clampf(user_zoom * pow(ZOOM_STEP, steps), MIN_USER_ZOOM, 1.0)
	_zooming = 0.45

## Aplica el alejamiento del jugador sin enseñar nada fuera del manuscrito.
func _user(z: float) -> float:
	var covering := maxf(VIEW.x / world.x, VIEW.y / world.y)
	return maxf(z * user_zoom, minf(z, covering))

## Encuadre deseado: la gota, hacia dónde va y la meta del tramo.
func desired(drop: Vector2, velocity: Vector2, goal: Vector2, pull := Vector2.ZERO) -> Array:
	for zone in zones:
		if zone.area.has_point(drop):
			return _staged(zone, drop, velocity)
	var look := (velocity * AHEAD).limit_length(MAX_AHEAD)
	var frame := Rect2(drop, Vector2.ZERO).expand(drop + look).expand(goal)
	if pull.length() > Sim.DEAD_ZONE:
		frame = frame.expand(drop - pull.normalized() * BOW_ROOM)
	frame = frame.grow(MARGIN)
	var z := clampf(minf(VIEW.x / frame.size.x, VIEW.y / frame.size.y), min_zoom(), 1.0)
	z = _user(z)
	var c := frame.get_center()
	if frame.size.x * z > VIEW.x + 1.0 or frame.size.y * z > VIEW.y + 1.0:
		# No cabe todo: se mira desde la gota hacia la meta.
		c = (drop + look * 0.5).lerp(goal, 0.38)
	return [_bounded(_keep(c, drop, z), z), z]

## Encuadre compuesto: cada eje se fija o acompaña a la gota, con el desplazamiento y
## el zoom de la zona. No depende del tirón: la vista no se mueve mientras se tensa.
func _staged(zone: Dictionary, drop: Vector2, velocity: Vector2) -> Array:
	var z := _user(clampf(zone.zoom, min_zoom(), 1.0))
	var look := (velocity * AHEAD).limit_length(MAX_AHEAD)
	var c: Vector2 = drop + zone.lead + look * 0.5
	if zone.x != null:
		c.x = zone.x
	if zone.y != null:
		c.y = zone.y
	return [_bounded(_keep(c, drop, z), z), z]

## Encuadre que muestra entera una región, para la vista previa de un tramo.
func framing(region: Rect2) -> Array:
	var z := clampf(minf(VIEW.x / region.size.x, VIEW.y / region.size.y), overview_zoom(), 1.0)
	return [_bounded(region.get_center(), z), z]

func _keep(c: Vector2, drop: Vector2, z: float) -> Vector2:
	var room := VIEW * 0.5 / z * SAFE
	return c.clamp(drop - room, drop + room)

## Mantiene la vista dentro del manuscrito.
func _bounded(c: Vector2, z: float) -> Vector2:
	var half := VIEW * 0.5 / z
	for axis in 2:
		c[axis] = world[axis] * 0.5 if world[axis] <= half[axis] * 2.0 else clampf(c[axis], half[axis], world[axis] - half[axis])
	return c

func snap(drop: Vector2, goal: Vector2) -> void:
	var d := desired(drop, Vector2.ZERO, goal)
	center = d[0]
	zoom = d[1]
	_catch_up = 0.0
	_velocity = Vector2.ZERO

func hurry() -> void:
	_catch_up = 0.45

func update(delta: float, drop: Vector2, velocity: Vector2, goal: Vector2, anchored: bool, pull: Vector2) -> void:
	var d := desired(drop, velocity, goal, pull if anchored else Vector2.ZERO)
	if anchored and not zones.is_empty():
		# Apuntando en un encuadre compuesto no se mira por la velocidad.
		d = desired(drop, Vector2.ZERO, goal)
	_catch_up = maxf(_catch_up - delta, 0.0)
	_zooming = maxf(_zooming - delta, 0.0)
	# Al apuntar la cámara se mueve despacio, para no marear.
	var follow := 9.0 if _catch_up > 0.0 else (2.4 if anchored else 4.0)
	var scale_rate := 7.0 if _catch_up > 0.0 else (1.4 if anchored else 2.2)
	if _zooming > 0.0:
		scale_rate = 7.0
	zoom = lerpf(zoom, d[1], 1.0 - exp(-scale_rate * delta))
	# Muelle sin rebote: arranca y frena con suavidad aunque cambie la meta de golpe.
	var step := minf(delta, 1.0 / 30.0)
	var away: Vector2 = center - d[0]
	var push := (_velocity + away * follow) * step
	var decay := exp(-follow * step)
	_velocity = (_velocity - push * follow) * decay
	center = d[0] + (away + push) * decay
	var wanted := center
	if _catch_up <= 0.0:
		center = _keep(center, drop, zoom)
	center = _bounded(center, zoom)
	# Si un límite frena la cámara, se descarta la velocidad en ese eje.
	for axis in 2:
		if absf(center[axis] - wanted[axis]) > 0.5:
			_velocity[axis] = 0.0

## Transformación que lleva coordenadas del mundo a la pantalla.
func transform() -> Transform2D:
	return Transform2D(0.0, Vector2.ONE * zoom, 0.0, VIEW * 0.5 - center * zoom)

func visible_rect() -> Rect2:
	return Rect2(center - VIEW * 0.5 / zoom, VIEW / zoom)
