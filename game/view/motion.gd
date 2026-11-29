class_name Motion
extends RefCounted
## Piezas comunes de la animación. Solo presentación: nada de esto toca la simulación.
##
## Dos reglas para que todo se vea igual a 30, 60 o 240 fotogramas por segundo:
## los muelles se resuelven con su fórmula exacta y el azar sale de una semilla.

const STEP := 1.0 / 120.0   # paso fijo del movimiento secundario
const MAX_DELTA := 0.1      # un tirón del sistema no dispara la animación

## Muelle amortiguado de un valor. damping < 1 rebota; 1 llega sin pasarse.
class Spring extends RefCounted:
	var value := 0.0
	var speed := 0.0
	var goal := 0.0
	var omega: float
	var damping: float

	func _init(hertz: float, damping_ratio: float, start := 0.0) -> void:
		omega = TAU * hertz
		damping = damping_ratio
		value = start
		goal = start

	func set_to(v: float) -> void:
		value = v
		goal = v
		speed = 0.0

	## Golpe: cambia la velocidad sin saltar de sitio.
	func kick(amount: float) -> void:
		speed += amount

	func step(delta: float) -> float:
		var x := value - goal
		var decay := exp(-damping * omega * delta)
		if damping < 0.999:
			var wd := omega * sqrt(1.0 - damping * damping)
			var b := (speed + damping * omega * x) / wd
			var c := cos(wd * delta)
			var s := sin(wd * delta)
			var nx := decay * (x * c + b * s)
			speed = decay * (speed * c - (x * omega + damping * speed) * omega / wd * s)
			value = goal + nx
		else:
			var b := speed + omega * x
			value = goal + (x + b * delta) * decay
			speed = (speed - omega * b * delta) * decay
		return value

## Número estable entre 0 y 1 para una semilla.
static func chance(seed_value: float) -> float:
	return fposmod(sin(seed_value * 127.1 + 311.7) * 43758.5453, 1.0)

## Entre -1 y 1.
static func spread(seed_value: float) -> float:
	return chance(seed_value) * 2.0 - 1.0

## Ruido suave y repetible entre -1 y 1.
static func wobble(t: float, seed_value := 0.0) -> float:
	var i := floorf(t)
	var f := t - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(spread(i + seed_value * 57.0), spread(i + 1.0 + seed_value * 57.0), f)

## Fracción que se recorre hacia una meta en `delta` segundos, sea cual sea el fotograma.
static func toward(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)

## Llega pasándose un poco y vuelve. t de 0 a 1.
static func ease_back(t: float, overshoot := 1.7) -> float:
	var u := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + (overshoot + 1.0) * u * u * u + overshoot * u * u

static func ease_out(t: float) -> float:
	var u := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u

## Sube en `rise`, se mantiene y se apaga: para destellos y gestos breves.
static func pulse(t: float, rise: float, fall: float) -> float:
	if t < 0.0 or t > rise + fall:
		return 0.0
	return smoothstep(0.0, rise, t) * (1.0 - smoothstep(rise, rise + fall, t))
