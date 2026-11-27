class_name Scenery
extends RefCounted
## Paisaje del manuscrito: coloca las ilustraciones pintadas en `arte/` y añade la
## bruma, los sellos y las aguadas bajo los trazos. Todo es más pálido que lo jugable.

const ART := "res://arte/escenario/"
## Presencia de cada tipo: opacidad base y la `alpha` de página que corresponde a ella.
## Lo que tiene tinta oscura queda más apagado para no competir con lo jugable.
const PRESENCE := {"montana": [0.66, 0.15], "pino": [0.58, 0.4], "bambu": [0.55, 0.36], "pabellon": [0.6, 0.42],
	"puente": [0.52, 0.4], "agua": [0.8, 0.36], "barca": [0.62, 0.44], "figura": [0.72, 0.55],
	"aves": [0.55, 0.4], "luna": [0.65, 0.5]}

static var _index := {}

static func index() -> Dictionary:
	if _index.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://arte/escenario.json"))
		if data is Dictionary:
			_index = data
		else:
			push_error("arte: falta escenario.json")
	return _index

## Ilustración que corresponde a un elemento de página.
static func art_name(item: Dictionary) -> String:
	var variant := 1 + int(item.seed + 1) % 2
	match item.type:
		"montana":
			var color: String = item.color if item.color in ["tinta", "azurita", "malaquita", "ocre"] else "tinta"
			return "montana_%s_%d" % [color, variant]
		"pino", "bambu", "agua", "aves":
			return "%s_%d" % [item.type, variant]
	return "%s_1" % item.type

static func build(parent: Node2D, item: Dictionary, strength := 1.0) -> void:
	match item.type:
		"niebla": _mist(parent, item.pos, item.w, item.h, item.alpha * strength)
		"sello": _seal(parent, item.pos, item.w, item.alpha * strength)
		_: _picture(parent, item, strength)

## El ancla de la ilustración (su suelo) se coloca en el punto del elemento.
static func _picture(parent: Node2D, item: Dictionary, strength: float) -> void:
	var id := art_name(item)
	var data: Dictionary = index().get(id, {})
	if data.is_empty():
		push_error("arte: falta " + id)
		return
	var ref := Vector2(data.referencia[0], data.referencia[1])
	var scale: Vector2 = Vector2.ONE * (item.w / ref.x)
	match item.type:
		"pino", "bambu", "figura":
			scale = Vector2.ONE * (item.h / ref.y)
		"montana", "agua":
			# Pueden estirarse algo, sin deformarse.
			scale.y = clampf(item.h / ref.y, scale.x * 0.65, scale.x * 1.5)
	var at: Vector2 = item.pos
	if item.flip:
		# Las montañas y el agua se apoyan por su borde izquierdo.
		if item.type in ["montana", "agua", "aves", "puente"]:
			at.x += item.w
		scale.x = -scale.x
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + id + ".png")
	sprite.centered = false
	sprite.offset = -Vector2(data.ancla[0], data.ancla[1])
	sprite.position = at
	sprite.scale = scale
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var presence: Array = PRESENCE[item.type]
	sprite.modulate.a = presence[0] * clampf(item.alpha / presence[1], 0.6, 1.25) * strength
	parent.add_child(sprite)

## Pincelada Bézier.
static func stroke(parent: Node2D, c: Array, w: Array, color: String, alpha: float, dry := 0.1, seed_value := 1.0) -> void:
	var points := PackedVector2Array()
	var widths := PackedFloat32Array()
	var steps := clampi(int((c[0] as Vector2).distance_to(c[3]) / 14.0), 6, 40)
	for i in steps + 1:
		var t := float(i) / steps
		points.append((c[0] as Vector2).bezier_interpolate(c[1], c[2], c[3], t))
		widths.append(lerpf(lerpf(w[0], w[1], t), lerpf(w[1], w[2], t), t))
	parent.add_child(Brush.node(points, widths, Palette.of(color, clampf(alpha, 0.0, 1.0)), seed_value, dry))

static func line(parent: Node2D, a: Vector2, b: Vector2, w: Array, color: String, alpha: float, bend := Vector2.ZERO, dry := 0.1) -> void:
	stroke(parent, [a, a.lerp(b, 0.33) + bend, a.lerp(b, 0.66) + bend, b], w, color, alpha, dry, a.x * 0.13 + b.y * 0.07)

## Mancha de color que se desvanece hacia abajo.
## ends: parte de cada extremo en la que la mancha aparece o desaparece.
static func wash(parent: Node2D, ridge: PackedVector2Array, depth: float, color: String, alpha: float, ends := 0.2) -> void:
	var n := ridge.size() - 1
	var fade := func(i: int) -> float:
		return smoothstep(0.0, ends, minf(i, n - i) / float(maxi(n, 1)))
	for i in n:
		var a := ridge[i]
		var b := ridge[i + 1]
		var mid_a := a + Vector2(0, depth * 0.42)
		var mid_b := b + Vector2(0, depth * 0.42)
		var left: float = alpha * fade.call(i)
		var right: float = alpha * fade.call(i + 1)
		# Dos franjas para que la caída sea suave y no una banda recta.
		for band in [[a, b, mid_b, mid_a, 1.0, 0.42], [mid_a, mid_b, b + Vector2(0, depth), a + Vector2(0, depth), 0.42, 0.0]]:
			var quad := Polygon2D.new()
			quad.polygon = PackedVector2Array([band[0], band[1], band[2], band[3]])
			quad.vertex_colors = PackedColorArray([Palette.of(color, left * band[4]), Palette.of(color, right * band[4]),
				Palette.of(color, right * band[5]), Palette.of(color, left * band[5])])
			parent.add_child(quad)

static func _mist(parent: Node2D, p: Vector2, w: float, h: float, a: float) -> void:
	# Banda de papel claro que vela lo que tiene detrás.
	var light := Color(0.94, 0.90, 0.78, a)
	var clear := Color(light, 0.0)
	var xs := [0.0, 0.2, 0.8, 1.0]
	var ys := [0.0, 0.5, 1.0]
	for i in 3:
		for j in 2:
			var quad := Polygon2D.new()
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for corner in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				points.append(p + Vector2(xs[corner[0]] * w, ys[corner[1]] * h))
				colors.append(light if corner[1] == 1 and corner[0] in [1, 2] else clear)
			quad.polygon = points
			quad.vertex_colors = colors
			parent.add_child(quad)

static func _seal(parent: Node2D, p: Vector2, s: float, a: float) -> void:
	var box := Polygon2D.new()
	box.polygon = PackedVector2Array([p, p + Vector2(s, 2), p + Vector2(s - 2, s * 1.3), p + Vector2(1, s * 1.28)])
	box.color = Palette.of("bermellon", a)
	parent.add_child(box)
	var paper := "gofun"
	line(parent, p + Vector2(s * 0.25, s * 0.35), p + Vector2(s * 0.75, s * 0.4), [2.0, 4.0, 2.0], paper, a, Vector2(0, -s * 0.2))
	line(parent, p + Vector2(s * 0.28, s * 0.75), p + Vector2(s * 0.72, s * 0.95), [2.0, 4.0, 1.0], paper, a, Vector2(0, s * 0.25))

## Una aguada bajo cada trazo lo asienta en el paisaje, sin añadir líneas que se
## puedan confundir con tinta jugable.
const WASHES := {"cresta": ["azurita", 0.30, 300.0], "rama": ["malaquita", 0.17, 190.0],
	"puente": ["ocre", 0.17, 170.0], "tejado": ["bermellon", 0.10, 150.0]}

static func motif(parent: Node2D, st: Stroke, kind: String, strength := 1.0) -> void:
	if not WASHES.has(kind):
		return
	var style: Array = WASHES[kind]
	var ridge := PackedVector2Array()
	for i in range(0, st.points.size(), 6):
		ridge.append(st.points[i] + Vector2(0, st.widths[i] * 0.4))
	wash(parent, ridge, style[2], style[0], style[1] * strength, 0.34)
