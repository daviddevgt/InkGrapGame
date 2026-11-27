class_name SimAudio
extends RefCounted
## Escucha la simulación y se lo cuenta al director. No influye en las reglas.

const STAMP_DELAY := 0.4
const NEAR := 650.0                      # distancia a la que la meta empieza a notarse
const NOTCHES := [0.3, 0.6, 0.85]        # fuerza relativa que marca cada aviso
const MAX_LAUNCH := 1040.0               # disparo más fuerte posible

var director: AudioDirector
var mood := MusicMood.new()
var page := ""

var _seen := 0
var _stamp_in := -1.0
var _notch := 0
var _anchored_at := 0                    # tick del último contacto

func _init(audio: AudioDirector) -> void:
	director = audio

## Al abrir una página. intro: se presenta desenrollándose.
func open(id: String, segment: int, intro: bool) -> void:
	page = id
	mood = MusicMood.new()
	reset()
	director.silence_gameplay()
	director.stop_stingers()
	director.music("travesia")
	director.ambience(director.region_for(page, segment))
	director.event("pagina")
	if intro:
		director.stinger("apertura")

## Al reiniciar un intento.
func reset() -> void:
	_seen = 0
	_stamp_in = -1.0
	_notch = 0
	_anchored_at = 0
	mood.restart()
	director.stop_loops()

static func material(st: Stroke, at: float) -> String:
	if st.dry_at(at) > 0.5:
		return "seco"
	return "grueso" if st.load_at(at) >= 0.5 else "fino"

## Llamar tras cada paso de la simulación.
func update(sim: Sim, delta: float) -> void:
	while _seen < sim.events.size():
		_event(sim, sim.events[_seen])
		_seen += 1
	var loops := {"roce_grueso": [0.0, 1.0], "roce_fino": [0.0, 1.0], "roce_seco": [0.0, 1.0],
		"tension": [0.0, 1.0], "vuelo": [0.0, 1.0]}
	var now := {"state": "wait", "speed": 0.0, "pull": 0.0, "near": 0.0,
		"floor": director.intensity_floor(page, sim.segment)}
	match sim.state:
		Sim.State.RIDING:
			var st: Stroke = sim.strokes[sim.stroke_id]
			var dry := st.dry_at(sim.s)
			var thick := smoothstep(0.3, 0.7, st.load_at(sim.s))
			var speed := clampf(absf(sim.speed) / 700.0, 0.0, 1.0)
			var rub := sqrt(speed)
			var pitch := 0.8 + speed * 0.55
			loops.roce_grueso = [rub * (1.0 - dry) * thick, pitch]
			loops.roce_fino = [rub * (1.0 - dry) * (1.0 - thick), pitch]
			loops.roce_seco = [rub * dry, pitch]
			now.state = "ride"
			now.speed = speed
		Sim.State.ANCHORED:
			var force := 0.0
			if sim.pull.length() > Sim.DEAD_ZONE:
				force = clampf(sim.pull.length() * sim.power_at(sim.stroke_id, sim.s) / MAX_LAUNCH, 0.0, 1.0)
				# Cruje más fuerte y agudo cuanta más fuerza se acumula.
				loops.tension = [0.25 + 0.75 * force, 0.75 + force * 0.7]
			_notches(force)
			now.state = "draw"
			now.pull = force
		Sim.State.FLYING:
			var speed := clampf(sim.vel.length() / 1100.0, 0.0, 1.0)
			loops.vuelo = [speed * speed, 0.75 + speed * 0.6]
			now.state = "fly"
			now.speed = speed
		Sim.State.SUCCESS, Sim.State.FAILED:
			now.state = "end"
	if sim.state != Sim.State.ANCHORED:
		_notch = 0
	if sim.state != Sim.State.WAITING:
		now.near = 1.0 - clampf(sim.pos.distance_to(sim.target) / NEAR, 0.0, 1.0)
	for id in loops:
		director.loop(id, loops[id][0], loops[id][1])
	director.layers(mood.mix(now, delta))

## Avisos de fuerza: informan sin mirar. El pincel seco no llega al último.
func _notches(force: float) -> void:
	if _notch < NOTCHES.size() and force >= NOTCHES[_notch]:
		while _notch < NOTCHES.size() and force >= NOTCHES[_notch]:
			_notch += 1
		director.event("tirante", {"variante": _notch})
	elif _notch > 0 and force < NOTCHES[_notch - 1] - 0.06:
		_notch -= 1

## Lo que ocurre tras terminar el intento.
func tick_after(sim: Sim, delta: float) -> void:
	for id in director.catalog.bucles:
		director.loop(id, 0.0)
	if sim.state == Sim.State.SUCCESS:
		director.layers(mood.mix({"state": "end"}, delta))
	if _stamp_in >= 0.0:
		_stamp_in -= delta
		if _stamp_in < 0.0:
			director.event("sello")

func _event(sim: Sim, e: Dictionary) -> void:
	var link := mood.event(e.tipo, e.tipo == "ancla" and e.tick - _anchored_at > Sim.POSITIONED_TICKS)
	match e.tipo:
		"contacto":
			_anchored_at = e.tick
			var st: Stroke = sim.strokes[e.trazo]
			# Llegar paralelo suena suave; de frente, más fuerte y grave.
			var hard: float = (1.0 - e.alineacion) * clampf(e.vel / 600.0, 0.0, 1.0)
			director.event("contacto", {"variante": material(st, e.u * st.total),
				"volumen": 0.4 + 0.6 * hard, "tono": 1.12 - 0.25 * hard})
		"ancla":
			director.event("ancla")
		"disparo":
			director.event("disparo", {"variante": "fuerte" if e.vel >= 700.0 else "suave",
				"volumen": 0.5 + clampf(e.vel / 2000.0, 0.0, 0.5), "tono": 0.9 + 0.2 * (1.0 - e.carga)})
		"suelta", "extremo":
			director.event(e.tipo, {"volumen": 0.35 + clampf(e.vel / 900.0, 0.0, 0.65),
				"tono": 0.9 + clampf(e.vel / 2400.0, 0.0, 0.3)})
		"cancela":
			director.event("cancela")
		"remate":
			director.event("remate")
		"peligro", "fuera", "tiempo":
			var hazard: bool = e.tipo == "peligro"
			director.event("fallo", {"variante": "peligro" if hazard else "fuera", "volumen": 1.0 if hazard else 0.7})
			director.muffle(0.7)
		"descanso":
			director.event("llegada", {"tono": 0.75})
			director.event("pagina", {"volumen": 0.7})
			director.stinger("descubrimiento")
			director.ambience(director.region_for(page, sim.segment))
		"meta":
			# Cuanto más centrada la llegada, más clara la campanilla.
			var centred := 1.0 - clampf(sim.pos.distance_to(sim.target) / (sim.target_radius + Sim.RADIUS), 0.0, 1.0)
			director.event("llegada", {"volumen": 0.55 + 0.45 * centred, "tono": 0.9 + 0.1 * centred})
			director.stinger("final")
			_stamp_in = STAMP_DELAY
	if link:
		director.stinger("enlace")
