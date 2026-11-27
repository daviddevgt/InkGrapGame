extends RefCounted
## Jugador aleatorio: genera entradas para comprobar que los objetivos son alcanzables.

const Sim := preload("res://scripts/sim.gd")

var rng := RandomNumberGenerator.new()
var _plan := {}
var _wait := 0
var _knots: Array = []
var _held := false
var _mouse := Vector2.ZERO

func _init(seed_value: int) -> void:
	rng.seed = seed_value

## Devuelve [held, mouse].
func next(sim) -> Array:
	if sim.state == Sim.State.WAITING:
		_held = not _held
		_mouse = Vector2(640, _knot_y())
		return [_held, _mouse]
	match sim.mech:
		Sim.Mech.ARC:
			return _arc(sim)
		Sim.Mech.FLOW:
			if sim.state == Sim.State.RIDING:
				if not _plan.has(sim.stroke_id):
					_plan[sim.stroke_id] = rng.randi_range(1, 140)
					_wait = _plan[sim.stroke_id]
				_wait -= 1
				return [_wait > 0, _mouse]
			return [true, _mouse]
		_:
			if sim.state == Sim.State.RIDING:
				if not _plan.has(sim.stroke_id):
					_plan[sim.stroke_id] = [_knot_y(), _knot_y(), _knot_y(), _knot_y()]
				var st = sim.strokes[sim.stroke_id]
				var f: float = clampf(sim.s / st.total, 0.0, 0.999) * 3.0
				var k: Array = _plan[sim.stroke_id]
				_mouse.y = lerpf(k[int(f)], k[int(f) + 1], f - int(f))
			else:
				_mouse.y = Sim.PRESSURE_BOTTOM - 100.0
			return [false, _mouse]

func _knot_y() -> float:
	return rng.randf_range(Sim.PRESSURE_TOP, Sim.PRESSURE_BOTTOM)

## Arco: pulsar sobre el trazo, arrastrar y soltar en tres ticks.
func _arc(sim) -> Array:
	if sim.state != Sim.State.STUCK:
		_wait = 0
		return [false, _mouse]
	var st = sim.strokes[sim.stroke_id]
	_wait += 1
	if _wait == 1:
		return [false, _mouse]
	if _wait == 2:
		var at: float = rng.randf() * st.total
		_plan = {"at": at, "drag": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30.0, Sim.MAX_PULL)}
		_mouse = st.point_at(at)
		return [true, _mouse]
	if _wait == 3:
		_mouse = st.point_at(sim.s) + _plan.drag
		return [true, _mouse]
	_wait = 0
	return [false, _mouse]
