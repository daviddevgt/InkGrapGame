extends SceneTree
## Pruebas de reglas, física de la tinta y determinismo. Sale con código 1 si algo falla.

const Sim := preload("res://scripts/sim.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Bot := preload("res://tests/bot.gd")
const M := Vector2(640, 400)

var failures := 0

func check(ok: bool, name: String) -> void:
	print(("ok    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1

func make(m: int, r := 0, generic := false):
	var sim = Sim.new()
	sim.setup(m, Rooms.all()[r], generic)
	return sim

## Empieza y mantiene el botón hasta el primer contacto.
func catch(sim) -> void:
	sim.step(false, M)
	for i in 400:
		sim.step(true, M)
		if sim.touched > 0 or sim.is_over():
			return

func play(sim, seed_value: int) -> Array:
	var bot = Bot.new(seed_value)
	var inputs: Array = []
	while not sim.is_over() and sim.tick < 1200:
		var input: Array = bot.next(sim)
		inputs.append(input)
		sim.step(input[0], input[1])
	return inputs

func _init() -> void:
	for m in 3:
		var same := true
		for k in 80:
			var a = make(m, k % 4)
			var inputs := play(a, k)
			var b = make(m, k % 4)
			for input in inputs:
				b.step(input[0], input[1])
			same = same and a.pos == b.pos and a.state == b.state and str(a.events) == str(b.events)
		check(same, "modo %d: las mismas entradas dan el mismo resultado" % (m + 1))
		var idle = make(m)
		for i in 600:
			idle.step(false, M)
		check(idle.state == Sim.State.WAITING and idle.pos == idle.spawn, "modo %d: espera hasta el primer clic" % (m + 1))
		var loose = make(m)
		loose.step(false, M)
		loose.step(true, M)
		for i in 600:
			loose.step(false, M)
			if loose.is_over():
				break
		check(loose.touched == 0, "modo %d: sin mantener, atraviesa los trazos" % (m + 1))

	var a = make(Sim.Mode.ARC)
	catch(a)
	check(a.state == Sim.State.ANCHORED, "Arco: al tocar queda anclada")
	a.step(false, M + Vector2(10, 0))
	check(a.state == Sim.State.FLYING and a.vel == Vector2.ZERO and a.launches == 0, "Arco: soltar en la zona muerta cancela sin impulso")

	var b = make(Sim.Mode.FLOW)
	catch(b)
	check(b.state == Sim.State.RIDING, "Corriente: al tocar recorre el trazo")
	b.step(true, M + Vector2(120, 120))
	check(b.state == Sim.State.RIDING, "Corriente: arrastrar no hace nada")
	var tangent: Vector2 = b.strokes[b.stroke_id].tangent_at(b.s) * b.speed
	b.step(false, M)
	check(b.state == Sim.State.FLYING and b.releases == 1 and b.vel.distance_to(tangent) < 15.0, "Corriente: al soltar sale por la tangente")
	for i in 20:
		b.step(true, M)
	check(b.touched == 1, "no se recaptura el trazo recién usado")

	var c = make(Sim.Mode.BOTH)
	catch(c)
	check(c.state == Sim.State.RIDING, "Combinado: sin arrastrar recorre el trazo")
	c.step(true, M + Vector2(Sim.DEAD_ZONE - 1, 0))
	check(c.state == Sim.State.RIDING, "Combinado: un arrastre menor que la zona muerta no ancla")
	for i in 20:
		c.step(true, M)
	var before: float = c.s
	c.step(true, M + Vector2(60, 0))
	check(c.state == Sim.State.ANCHORED and absf(c.s - before) < 0.01, "Combinado: al arrastrar se ancla donde está")

	var inward := true
	var launched := 0
	for r in 4:
		for k in 36:
			var d = make(Sim.Mode.ARC, r)
			catch(d)
			var n: Vector2 = d.strokes[d.stroke_id].tangent_at(d.s).orthogonal() * d.side
			var drag := Vector2.from_angle(TAU * k / 36.0) * 100.0
			var out: Vector2 = d.launch_velocity(drag)
			inward = inward and out.dot(n) > -0.01
			launched += 1
	check(inward and launched == 144, "Arco: nunca dispara a través del trazo")

	var ink = make(Sim.Mode.ARC, 1)
	var st = ink.strokes[1]
	var dry_s: float = st.total * 0.55
	var wet_s: float = st.total * 0.1
	check(st.dry_at(dry_s) > 0.99 and st.dry_at(wet_s) < 0.01, "tinta: la zona seca está donde dicen los datos")
	check(ink.power_at(1, dry_s) < ink.power_at(1, wet_s) * 0.5, "tinta: el pincel seco dispara mucho menos")
	var thick = make(Sim.Mode.ARC, 0)
	var s1 = thick.strokes[1]
	check(thick.power_at(1, s1.total * 0.95) > thick.power_at(1, s1.total * 0.02) * 1.2, "tinta: el trazo grueso dispara más")
	var glide := []
	for dry in [[], [[0.0, 1.0]]]:
		var room: Dictionary = Rooms.all()[0]
		room.strokes[0]["dry"] = dry
		var e = Sim.new()
		e.setup(Sim.Mode.FLOW, room)
		catch(e)
		for i in 60:
			e.step(true, M)
		glide.append(e.s)
	check(glide[1] > glide[0] + 5.0, "tinta: sobre pincel seco se avanza más rápido")
	var plain = make(Sim.Mode.ARC, 1, true)
	var uniform := true
	for g in plain.strokes:
		uniform = uniform and g.dry_zones.is_empty() and g.width_at(0.0) == g.width_at(g.total * 0.5)
	check(uniform, "reemplazo: grosor uniforme y sin zonas secas")

	print("fallos: ", failures)
	quit(1 if failures > 0 else 0)
