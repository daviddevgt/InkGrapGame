extends SceneTree
## Pruebas de reglas y determinismo. Sale con código 1 si algo falla.

const Sim := preload("res://scripts/sim.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Bot := preload("res://tests/bot.gd")

var failures := 0

func check(ok: bool, name: String) -> void:
	print(("ok    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1

func make(m: int, r := 0):
	var sim = Sim.new()
	sim.setup(m, Rooms.all()[r])
	return sim

func done(sim) -> bool:
	return sim.state == Sim.State.SUCCESS or sim.state == Sim.State.FAILED

## Ejecuta un intento con el jugador aleatorio y devuelve las entradas.
func play(sim, seed_value: int) -> Array:
	var bot = Bot.new(seed_value)
	var inputs: Array = []
	while not done(sim) and sim.tick < 1200:
		var input: Array = bot.next(sim)
		inputs.append(input)
		sim.step(input[0], input[1])
	return inputs

## Deja caer la gota con entradas fijas hasta el primer contacto o el final.
func drop(sim, held: bool, y: float) -> void:
	sim.step(false, Vector2(0, y))
	sim.step(true, Vector2(0, y))
	for i in 400:
		sim.step(held, Vector2(0, y))
		if done(sim) or sim.touched > 0:
			return

func _init() -> void:
	for m in 3:
		var same := true
		for k in 60:
			var a = make(m, k % 2)
			var inputs := play(a, k)
			var b = make(m, k % 2)
			for input in inputs:
				b.step(input[0], input[1])
			same = same and a.pos == b.pos and a.state == b.state and str(a.events) == str(b.events)
		check(same, "mec %s: las mismas entradas dan el mismo resultado" % "ABC"[m])

	var a = make(Sim.Mech.ARC)
	drop(a, false, 0)
	check(a.state == Sim.State.STUCK, "A: la gota queda en el trazo al tocarlo")
	var on: Vector2 = a.strokes[0].point_at(a.s)
	a.step(true, on)
	a.step(true, on + Vector2(3, 0))
	a.step(false, on + Vector2(3, 0))
	check(a.state == Sim.State.STUCK, "A: un arrastre mínimo cancela")
	a.step(true, on)
	a.step(true, on + Vector2(-80, 80))
	a.step(false, on + Vector2(-80, 80))
	check(a.state == Sim.State.FLYING and a.vel.x > 0 and a.vel.y < 0, "A: dispara en sentido contrario al arrastre")
	for i in 20:
		a.step(false, on)
	check(a.touched == 1, "A: no recaptura el trazo recién usado")

	var starts = make(Sim.Mech.ARC)
	starts.step(false, Vector2.ZERO)
	for i in 200:
		starts.step(true, starts.strokes[0].point_at(100.0))
	check(starts.state == Sim.State.STUCK and not starts.aiming, "A: el clic inicial no cuenta como disparo")

	var b = make(Sim.Mech.FLOW)
	drop(b, false, 0)
	check(b.touched == 0, "B: sin mantener, atraviesa el trazo")
	b = make(Sim.Mech.FLOW)
	drop(b, true, 0)
	check(b.state == Sim.State.RIDING, "B: manteniendo, se adhiere")
	b.step(false, Vector2.ZERO)
	check(b.state == Sim.State.FLYING and b.last_id == 0, "B: al soltar, sale")

	var c = make(Sim.Mech.PRESSURE)
	drop(c, false, Sim.PRESSURE_TOP)
	check(c.touched == 0, "C: sin presión, atraviesa el trazo")
	c = make(Sim.Mech.PRESSURE)
	drop(c, false, Sim.PRESSURE_BOTTOM)
	check(c.state == Sim.State.RIDING, "C: con presión, se adhiere")
	c.step(false, Vector2(0, Sim.PRESSURE_TOP))
	check(c.state == Sim.State.FLYING, "C: al quitar presión, se desprende")

	for m in 3:
		var idle = make(m)
		for i in 600:
			idle.step(false, Vector2.ZERO)
		check(idle.state == Sim.State.WAITING and idle.pos == idle.spawn, "mec %s: espera hasta el primer clic" % "ABC"[m])

	print("fallos: ", failures)
	quit(1 if failures > 0 else 0)
