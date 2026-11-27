extends RefCounted
## Jugador aleatorio: genera entradas para comprobar qué se puede alcanzar.

const Sim := preload("res://scripts/sim.gd")
const HOME := Vector2(640, 400)

var rng := RandomNumberGenerator.new()
var _held := false
var _mouse := HOME
var _stroke := -1
var _wait := 0
var _drag := Vector2.ZERO
var _arc := false

func _init(seed_value: int) -> void:
	rng.seed = seed_value

## Devuelve [held, mouse].
func next(sim) -> Array:
	match sim.state:
		Sim.State.WAITING:
			_held = not _held
			_mouse = HOME
		Sim.State.FLYING:
			_stroke = -1
			_held = true
			_mouse = HOME
		Sim.State.RIDING:
			if sim.stroke_id != _stroke:
				_stroke = sim.stroke_id
				_arc = sim.mode == Sim.Mode.BOTH and rng.randf() < 0.5
				_wait = rng.randi_range(1, 110 if _arc else 140)
				_drag = _random_drag()
			_wait -= 1
			if _wait <= 0:
				if _arc:
					_mouse = sim.origin + _drag
				else:
					_held = false
		Sim.State.ANCHORED:
			if sim.stroke_id != _stroke:
				# Anclada al contacto (modo ARC).
				_stroke = sim.stroke_id
				_wait = 0
				_drag = _random_drag()
			_wait = mini(_wait, 0) - 1
			_mouse = sim.origin + _drag
			_held = _wait > -3
	return [_held, _mouse]

func _random_drag() -> Vector2:
	return Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(Sim.DEAD_ZONE + 4.0, Sim.MAX_PULL)
