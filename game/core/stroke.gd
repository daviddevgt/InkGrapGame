class_name Stroke
extends RefCounted
## Trazo: curva Bézier cúbica muestreada, con grosor (carga) y zonas secas.

const SAMPLES := 72
const GENERIC_WIDTH := 14.0
const MIN_WIDTH := 6.0
const MAX_WIDTH := 30.0
const DRY_RAMP := 0.04 # fracción de longitud en la que aparece o desaparece lo seco

var points := PackedVector2Array()
var widths := PackedFloat32Array()
var lengths := PackedFloat32Array() # longitud acumulada
var total := 0.0
var bounds := Rect2()
var dry_zones: Array = []           # [[inicio, fin], ...] en fracción de longitud
var tome := false                   # remate: nudo de tinta al final que detiene la gota

## data: {"ctrl": 4 puntos, "w": grosor inicio/centro/final, "dry": zonas opcionales}.
## generic: raíl de grosor uniforme y sin zonas secas (prueba del reemplazo).
func _init(data: Dictionary, generic := false) -> void:
	var ctrl: Array = data.ctrl
	var w: Array = data.w
	dry_zones = [] if generic else data.get("dry", [])
	tome = not generic and data.get("tome", false)
	for i in SAMPLES + 1:
		var t := float(i) / SAMPLES
		var p: Vector2 = (ctrl[0] as Vector2).bezier_interpolate(ctrl[1], ctrl[2], ctrl[3], t)
		var width: float = GENERIC_WIDTH if generic else lerpf(lerpf(w[0], w[1], t), lerpf(w[1], w[2], t), t)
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

## Carga de tinta: 0 (fino) a 1 (grueso).
func load_at(s: float) -> float:
	return clampf(inverse_lerp(MIN_WIDTH, MAX_WIDTH, width_at(s)), 0.0, 1.0)

## Sequedad: 0 (húmedo) a 1 (pincel seco). La usan la física y el dibujo.
func dry_at(s: float) -> float:
	var u := s / total
	var dry := 0.0
	for z in dry_zones:
		var v := minf(smoothstep(z[0] - DRY_RAMP, z[0], u), 1.0 - smoothstep(z[1], z[1] + DRY_RAMP, u))
		dry = maxf(dry, v)
	return dry

## Tangente suavizada entre muestras.
func tangent_at(s: float) -> Vector2:
	var a := point_at(maxf(s - 4.0, 0.0))
	var b := point_at(minf(s + 4.0, total))
	return (b - a).normalized()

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
