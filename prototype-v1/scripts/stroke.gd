extends RefCounted
## Trazo: curva Bézier cúbica muestreada, con grosor variable.

const SAMPLES := 72

var points := PackedVector2Array()
var widths := PackedFloat32Array()
var lengths := PackedFloat32Array() # longitud acumulada
var total := 0.0
var bounds := Rect2()

## ctrl: 4 puntos Bézier. w: grosor al inicio, centro y final.
## generic: raíl de grosor uniforme con la misma forma (prueba del reemplazo).
func _init(ctrl: Array, w: Array, generic := false) -> void:
	for i in SAMPLES + 1:
		var t := float(i) / SAMPLES
		var p: Vector2 = (ctrl[0] as Vector2).bezier_interpolate(ctrl[1], ctrl[2], ctrl[3], t)
		var width: float = 14.0 if generic else lerpf(lerpf(w[0], w[1], t), lerpf(w[1], w[2], t), t)
		if i > 0:
			total += points[i - 1].distance_to(p)
		points.append(p)
		widths.append(width)
		lengths.append(total)
	bounds = Rect2(points[0], Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)

func _segment(s: float) -> int:
	var lo := 0
	var hi := SAMPLES
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if lengths[mid] <= s:
			lo = mid
		else:
			hi = mid
	return lo

func _fraction(i: int, s: float) -> float:
	var span := lengths[i + 1] - lengths[i]
	return 0.0 if span <= 0.0 else clampf((s - lengths[i]) / span, 0.0, 1.0)

func point_at(s: float) -> Vector2:
	var i := _segment(s)
	return points[i].lerp(points[i + 1], _fraction(i, s))

func width_at(s: float) -> float:
	var i := _segment(s)
	return lerpf(widths[i], widths[i + 1], _fraction(i, s))

## Tangente suavizada entre muestras.
func tangent_at(s: float) -> Vector2:
	var a := point_at(maxf(s - 4.0, 0.0))
	var b := point_at(minf(s + 4.0, total))
	return (b - a).normalized()

## Vector de curvatura (apunta al centro de la curva), en 1/px.
func curvature_at(s: float) -> Vector2:
	var h := 8.0
	var c := clampf(s, h, maxf(total - h, h))
	return (tangent_at(minf(c + h, total)) - tangent_at(maxf(c - h, 0.0))) / (2.0 * h)

## Punto más cercano: devuelve [distancia, s].
func closest(p: Vector2) -> Array:
	var best := INF
	var best_s := 0.0
	for i in SAMPLES:
		var a := points[i]
		var ab := points[i + 1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var d := p.distance_squared_to(a + ab * t)
		if d < best:
			best = d
			best_s = lerpf(lengths[i], lengths[i + 1], t)
	return [sqrt(best), best_s]
