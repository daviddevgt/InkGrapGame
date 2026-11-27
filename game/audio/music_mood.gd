class_name MusicMood
extends RefCounted
## Traduce el movimiento en mezcla musical. Sin nodos ni sonido: solo números.
##
## El impulso crece al encadenar y decae despacio; ninguna acción suelta dispara
## una nota. La excepción es premiar la combinación: salir de Corriente (o recorrer
## antes de anclar), disparar y llegar.

const GAIN := {"contacto": 0.14, "suelta": 0.22, "extremo": 0.08, "disparo": 0.22, "remate": 0.08}
const DECAY := 0.07          # impulso perdido por segundo
const FLUENT := 3            # contactos seguidos para que entre la melodía

var energy := 0.0
var chain := 0              # contactos del intento en curso
var flowed := false         # hubo Corriente en este intento
var armed := false          # disparo tras Corriente, a la espera de llegar
var linked := false         # ya se premió en este intento
var ride_time := 0.0

## Devuelve true cuando merece el remate de enlace.
func event(kind: String, positioned := false) -> bool:
	energy = minf(energy + GAIN.get(kind, 0.0), 1.0)
	match kind:
		"suelta", "extremo":
			flowed = true
		"ancla":
			flowed = flowed or positioned
		"disparo":
			armed = flowed
		"contacto":
			chain += 1
			return _reward()
		"remate":
			flowed = true
		"descanso", "meta":
			# Al llegar ya suena su propio remate.
			energy *= 0.5
			_clear()
		"peligro", "fuera", "tiempo":
			energy *= 0.5
			_clear()
	return false

func _reward() -> bool:
	if not armed or linked:
		return false
	armed = false
	linked = true
	return true

func _clear() -> void:
	chain = 0
	flowed = false
	armed = false
	linked = false
	ride_time = 0.0

## Intento interrumpido a mano.
func restart() -> void:
	energy *= 0.6
	_clear()

## now: {"state": "wait"|"fly"|"ride"|"draw"|"end", "speed": 0..1, "pull": 0..1,
##       "near": 0..1, "floor": 0..1}
func mix(now: Dictionary, delta: float) -> Dictionary:
	energy = maxf(energy - DECAY * delta, 0.0)
	var state: String = now.get("state", "wait")
	if state == "end":
		return {"base": 1.0, "corriente": 0.0, "pulso": 0.0, "arco": 0.0, "canto": 0.8}
	ride_time = ride_time + delta if state == "ride" else 0.0
	var speed: float = now.get("speed", 0.0)
	var active := state != "wait"
	var drive := clampf(maxf(energy, speed * 0.45) + (now.get("floor", 0.0) if active else 0.0), 0.0, 1.0)
	var flow := smoothstep(0.15, 0.55, drive) * 0.7
	if state == "ride":
		flow = maxf(flow, 0.35 + 0.4 * speed + 0.25 * clampf(ride_time / 1.2, 0.0, 1.0))
	var pulse := smoothstep(0.3, 0.7, drive)
	var bow := 0.0
	if state == "draw" and now.get("pull", 0.0) > 0.0:
		bow = 0.35 + 0.65 * now.pull
		# Al apuntar el ritmo se retira: sitio para concentrarse.
		pulse *= 0.55
	var song := 0.0
	if active:
		song = maxf(smoothstep(0.45, 0.85, now.get("near", 0.0)), 1.0 if chain >= FLUENT else 0.0) * 0.9
	return {"base": 0.85 if state == "draw" else 1.0, "corriente": clampf(flow, 0.0, 1.0),
		"pulso": pulse, "arco": bow, "canto": song}
