class_name Composition
extends RefCounted
## Convierte el recorrido del jugador en parte de la pintura. La línea principal sigue
## exactamente la trayectoria; los adornos nacen de ella. Es determinista.

const STEP := 7.0
const PIGMENT := {"tinta": "indigo", "rama": "ocre", "agua": "azurita", "vuelo": "grafito"}

## work: {"path": PackedVector2Array, "speeds": PackedFloat32Array, "contacts": PackedVector2Array}
static func build(style: String, work: Dictionary) -> Array:
	var points := PackedVector2Array()
	var widths := PackedFloat32Array()
	var path: PackedVector2Array = work.path
	if path.size() < 2:
		return []
	for i in path.size():
		if not points.is_empty() and points[-1].distance_to(path[i]) < STEP and i < path.size() - 1:
			continue
		points.append(path[i])
		# Despacio deja más tinta.
		widths.append(lerpf(11.0, 2.5, clampf(work.speeds[i] / 900.0, 0.0, 1.0)))
	if points.size() < 2:
		return []
	for pass_index in 3:
		var soft := widths.duplicate()
		for i in range(1, widths.size() - 1):
			soft[i] = (widths[i - 1] + widths[i] + widths[i + 1]) / 3.0
		widths = soft
	widths[0] = 2.0
	widths[-1] = 3.0
	var pigment: String = PIGMENT.get(style, "indigo")
	var out: Array = [_item(points, widths, pigment, 0.62)]
	var at := Brush.lengths(points)
	var next := 70.0
	var n := 0
	for i in range(1, points.size() - 1):
		if at[i] < next:
			continue
		var t := (points[i + 1] - points[i - 1]).normalized()
		var side := 1.0 if n % 2 == 0 else -1.0
		var normal := t.orthogonal() * side
		var p := points[i]
		match style:
			"rama":
				var dir := (t * 0.7 + normal).normalized()
				out.append(_curve([p, p + dir * 14 + normal * 7, p + dir * 32 + normal * 6, p + dir * 44],
					[1.5, 13.0 - n % 3 * 2.0, 0.5], "malaquita", 0.7))
				next += 62.0
			"agua":
				var base := p + normal * (16.0 + n % 3 * 7.0)
				out.append(_curve([base - t * 42, base - t * 14 + normal * 7, base + t * 14 - normal * 7, base + t * 42],
					[1.0, 5.0, 1.0], "azurita", 0.45))
				next += 58.0
			"vuelo":
				var c := p + normal * (28.0 + n % 3 * 12.0)
				var s := 8.0 + minf(n, 5) * 2.2
				for wing in [-1.0, 1.0]:
					out.append(_curve([c, c + Vector2(wing * s * 0.5, -s * 0.8), c + Vector2(wing * s, -s * 0.7), c + Vector2(wing * s * 1.6, -s * 0.15)],
						[4.0, 3.0, 0.5], "tinta", 0.65))
				next += 125.0
			_:
				next += 100000.0
		n += 1
	# Un punto bermellón donde el pincel se apoyó.
	for c in work.contacts:
		out.append(_curve([c + Vector2(-2, 0), c + Vector2(-1, 0), c + Vector2(1, 0), c + Vector2(2, 0)],
			[9.0, 11.0, 9.0], "bermellon" if style != "tinta" else "indigo", 0.6))
	return out

static func _item(points: PackedVector2Array, widths: PackedFloat32Array, color: String, alpha: float) -> Dictionary:
	return {"points": points, "widths": widths, "color": color, "alpha": alpha}

static func _curve(c: Array, w: Array, color: String, alpha: float) -> Dictionary:
	var points := PackedVector2Array()
	var widths := PackedFloat32Array()
	for i in 13:
		var t := i / 12.0
		points.append((c[0] as Vector2).bezier_interpolate(c[1], c[2], c[3], t))
		widths.append(lerpf(lerpf(w[0], w[1], t), lerpf(w[1], w[2], t), t))
	return _item(points, widths, color, alpha)
