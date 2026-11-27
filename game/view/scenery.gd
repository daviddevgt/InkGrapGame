class_name Scenery
extends RefCounted
## Elementos pintados del manuscrito: montañas, árboles, arquitectura, agua y figuras.
## Se componen con aguadas (polígonos que se desvanecen) y pinceladas. Todo es más
## pálido que lo jugable. Determinista: la semilla fija cada variación.

static func build(parent: Node2D, item: Dictionary, strength := 1.0) -> void:
	var p: Vector2 = item.pos
	var w: float = item.w
	var h: float = item.h
	var a: float = item.alpha * strength
	var c: String = item.color
	var rng := RandomNumberGenerator.new()
	rng.seed = item.seed
	var side := -1.0 if item.flip else 1.0
	match item.type:
		"montana": _mountain(parent, p, w, h, c, a, rng)
		"pino": _pine(parent, p, h, side, a, rng)
		"bambu": _bamboo(parent, p, h, c, a, rng)
		"pabellon": _pavilion(parent, p, w, h, a)
		"puente": _bridge(parent, p, w, h, c, a)
		"agua": _water(parent, p, w, h, c, a, rng)
		"niebla": _mist(parent, p, w, h, a)
		"barca": _boat(parent, p, w, side, a)
		"figura": _figure(parent, p, h, side, a)
		"aves": _birds(parent, p, w, h, a, rng)
		"luna": _moon(parent, p, w * 0.5, c, a)
		"sello": _seal(parent, p, w, a)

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

static func _mountain(parent: Node2D, base: Vector2, w: float, h: float, color: String, a: float, rng: RandomNumberGenerator) -> void:
	var peaks := 2 + rng.randi() % 3
	var corners: Array = [Vector2(base.x, base.y)]
	for i in peaks:
		var x := base.x + w * (i + 0.5 + rng.randf_range(-0.22, 0.22)) / peaks
		corners.append(Vector2(x, base.y - h * rng.randf_range(0.55, 1.0)))
		if i < peaks - 1:
			corners.append(Vector2(base.x + w * (i + 1.0) / peaks, base.y - h * rng.randf_range(0.28, 0.55)))
	corners.append(Vector2(base.x + w, base.y))
	var ridge := PackedVector2Array()
	for i in corners.size() - 1:
		var from: Vector2 = corners[i]
		var to: Vector2 = corners[i + 1]
		for k in 7:
			var t := k / 7.0
			var p := from.lerp(to, t)
			# Cumbres redondeadas y roca quebrada.
			p.y -= sin(t * PI) * h * 0.05
			p.y += rng.randf_range(-1.0, 1.0) * h * 0.022
			ridge.append(p)
	ridge.append(corners[-1])
	wash(parent, ridge, h * 0.85, color, a * 0.85, 0.12)
	var widths := PackedFloat32Array()
	for i in ridge.size():
		widths.append(1.5 + 5.5 * absf(sin(i * 0.53 + rng.randf())))
	parent.add_child(Brush.node(ridge, widths, Palette.of(color, minf(a * 1.7, 0.7)), rng.randf() * 90.0, 0.2))
	# Trazos de textura sobre las laderas y árboles diminutos en la cresta.
	for i in int(w / 38.0):
		var k := rng.randi() % (ridge.size() - 1)
		var from := ridge[k] + Vector2(rng.randf_range(-12, 12), rng.randf_range(10, h * 0.32))
		var to := from + Vector2(rng.randf_range(-22, 22), rng.randf_range(14, 48))
		line(parent, from, to, [1.0, 3.5, 1.0], color, a * 0.9, Vector2(rng.randf_range(-8, 8), 0), 0.45)
	for i in int(w / 120.0):
		var k := rng.randi() % ridge.size()
		for n in 3:
			var q := ridge[k] + Vector2(n * 7.0 - 7.0 + rng.randf_range(-3, 3), rng.randf_range(-2, 6))
			line(parent, q, q + Vector2(rng.randf_range(-3, 3), -rng.randf_range(9, 19)), [4.0, 5.0, 1.0], "tinta", a * 0.8)

static func _pine(parent: Node2D, base: Vector2, h: float, side: float, a: float, rng: RandomNumberGenerator) -> void:
	var top := base + Vector2(side * h * 0.22, -h)
	var trunk := [base, base + Vector2(-side * h * 0.12, -h * 0.38), base + Vector2(side * h * 0.24, -h * 0.65), top]
	stroke(parent, trunk, [h * 0.085, h * 0.05, 3.0], "ocre", a * 1.3, 0.35, base.x)
	stroke(parent, trunk, [3.0, 2.5, 1.0], "tinta", a, 0.5, base.y)
	for i in 5:
		var t := 0.38 + i * 0.15
		var from: Vector2 = (trunk[0] as Vector2).bezier_interpolate(trunk[1], trunk[2], trunk[3], minf(t, 1.0))
		var dir := side * (1.0 if i % 2 == 0 else -1.0)
		var tip := from + Vector2(dir * h * rng.randf_range(0.2, 0.38), rng.randf_range(-h * 0.09, h * 0.03))
		line(parent, from, tip, [6.0, 3.0, 1.0], "ocre", a * 1.2, Vector2(0, -h * 0.05))
		for fan in [tip, from.lerp(tip, 0.55) + Vector2(0, -h * 0.05)]:
			for n in 9:
				var angle := PI + n * PI / 8.0 + rng.randf_range(-0.1, 0.1)
				line(parent, fan, fan + Vector2(cos(angle) * h * 0.11, sin(angle) * h * 0.055), [2.6, 2.0, 0.5], "malaquita", a * 1.35)

static func _bamboo(parent: Node2D, base: Vector2, h: float, color: String, a: float, rng: RandomNumberGenerator) -> void:
	for cane in 3:
		var x := base.x + cane * 34.0 + rng.randf_range(-8, 8)
		var height := h * (1.0 - cane * 0.18)
		var lean := rng.randf_range(-30, 30)
		var width := 13.0 - cane * 2.5
		var steps := 5
		for i in steps:
			var from := Vector2(x + lean * i / steps, base.y - height * i / steps)
			var to := Vector2(x + lean * (i + 0.9) / steps, base.y - height * (i + 1) / steps + 8.0)
			line(parent, from, to, [width, width * 0.72, width], color, a, Vector2.ZERO, 0.25 if i % 2 else 0.1)
			if i > 1:
				for n in 3:
					var angle := rng.randf_range(0.1, 0.9) + (PI * 0.5 if rng.randf() < 0.5 else -0.2)
					var tip := to + Vector2.from_angle(angle) * rng.randf_range(34, 70)
					line(parent, to, tip, [2.0, 11.0, 0.5], color, a * 1.1, Vector2(0, -5))

static func _pavilion(parent: Node2D, p: Vector2, w: float, h: float, a: float) -> void:
	# p: centro de la base.
	for level_index in 2:
		var y := p.y - h * (0.62 + level_index * 0.38)
		var half := w * (0.5 - level_index * 0.14)
		stroke(parent, [Vector2(p.x - half - 26, y - 4), Vector2(p.x - half * 0.5, y + 12), Vector2(p.x - half * 0.3, y - h * 0.2), Vector2(p.x, y - h * 0.2)], [1.0, 8.0, 11.0], "tinta", a * 1.2, 0.2, y)
		stroke(parent, [Vector2(p.x, y - h * 0.2), Vector2(p.x + half * 0.3, y - h * 0.2), Vector2(p.x + half * 0.5, y + 12), Vector2(p.x + half + 26, y - 4)], [11.0, 8.0, 1.0], "tinta", a * 1.2, 0.2, y + 3)
		line(parent, Vector2(p.x - half * 0.8, y + 8), Vector2(p.x + half * 0.8, y + 8), [4.0, 5.0, 4.0], "bermellon", a)
		for k in 4:
			var x := p.x + half * (-0.7 + k * 0.4667)
			line(parent, Vector2(x, y + 8), Vector2(x, y + h * 0.36), [5.0, 4.0, 5.0], "ocre", a * 1.1)
	line(parent, Vector2(p.x - w * 0.62, p.y - h * 0.24), Vector2(p.x + w * 0.62, p.y - h * 0.24), [3.0, 8.0, 3.0], "tinta", a)
	for k in 5:
		var x := p.x - w * 0.5 + k * w * 0.25
		line(parent, Vector2(x, p.y - h * 0.24), Vector2(x - 5, p.y + h * 0.16), [5.0, 4.0, 2.0], "tinta", a * 0.8)

static func _bridge(parent: Node2D, p: Vector2, w: float, h: float, color: String, a: float) -> void:
	var deck := [p, p + Vector2(w * 0.25, -h), p + Vector2(w * 0.75, -h), p + Vector2(w, 0)]
	stroke(parent, deck, [5.0, 12.0, 5.0], color, a, 0.2, p.x)
	var rail: Array = deck.map(func(q): return q + Vector2(0, -26))
	stroke(parent, rail, [2.0, 4.0, 2.0], color, a, 0.35, p.y)
	for i in range(1, 10):
		var q: Vector2 = (deck[0] as Vector2).bezier_interpolate(deck[1], deck[2], deck[3], i / 10.0)
		line(parent, q + Vector2(0, -28), q, [3.0, 3.0, 3.0], color, a * 0.9)
		if i % 3 == 0:
			line(parent, q + Vector2(0, 6), q + Vector2(0, h * 0.9), [9.0, 6.0, 2.0], color, a * 0.7, Vector2.ZERO, 0.35)

static func _water(parent: Node2D, p: Vector2, w: float, h: float, color: String, a: float, rng: RandomNumberGenerator) -> void:
	var surface := PackedVector2Array()
	for i in 13:
		surface.append(p + Vector2(w * i / 12.0, sin(i * 1.7) * 5.0))
	wash(parent, surface, h, color, a * 0.5, 0.22)
	for i in int(w * h / 5200.0):
		var q := p + Vector2(rng.randf() * w, 12.0 + rng.randf() * (h - 20.0))
		var length := rng.randf_range(50, 170)
		line(parent, q, q + Vector2(length, rng.randf_range(-3, 3)), [0.5, rng.randf_range(2.5, 5.0), 0.5], color, a,
			Vector2(0, rng.randf_range(-9, 9)), 0.3)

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

static func _boat(parent: Node2D, p: Vector2, w: float, side: float, a: float) -> void:
	stroke(parent, [p + Vector2(-w * 0.5, -10), p + Vector2(-w * 0.25, 22), p + Vector2(w * 0.25, 22), p + Vector2(w * 0.5, -14)], [2.0, 14.0, 2.0], "tinta", a, 0.2, p.x)
	stroke(parent, [p + Vector2(-w * 0.18, 2), p + Vector2(-w * 0.14, -30), p + Vector2(w * 0.1, -30), p + Vector2(w * 0.14, 2)], [3.0, 6.0, 3.0], "ocre", a * 1.1)
	_figure(parent, p + Vector2(side * w * 0.3, -2), w * 0.34, side, a)
	line(parent, p + Vector2(side * w * 0.36, -w * 0.26), p + Vector2(side * w * 0.7, w * 0.16), [2.0, 2.5, 1.0], "tinta", a)

static func _figure(parent: Node2D, p: Vector2, h: float, side: float, a: float) -> void:
	# Caminante con sombrero cónico y manto.
	var head := p + Vector2(0, -h * 0.78)
	stroke(parent, [head + Vector2(0, 4), p + Vector2(-h * 0.26, -h * 0.45), p + Vector2(-h * 0.2, -h * 0.1), p + Vector2(-h * 0.17, 0)], [5.0, h * 0.22, h * 0.14], "indigo", a * 1.3, 0.25, p.x)
	line(parent, head + Vector2(0, h * 0.1), p + Vector2(h * 0.13, 0), [4.0, h * 0.13, 3.0], "indigo", a * 1.2)
	line(parent, head + Vector2(-h * 0.24, h * 0.03), head + Vector2(h * 0.24, h * 0.03), [1.0, h * 0.13, 1.0], "tinta", a * 1.3, Vector2(0, -h * 0.14))
	line(parent, p + Vector2(side * h * 0.28, -h * 0.55), p + Vector2(side * h * 0.34, 0), [1.5, 2.0, 1.5], "ocre", a * 1.3)

static func _birds(parent: Node2D, p: Vector2, w: float, h: float, a: float, rng: RandomNumberGenerator) -> void:
	for i in 6:
		var q := p + Vector2(i * w / 6.0 + rng.randf_range(-20, 20), rng.randf_range(0, h))
		var s := rng.randf_range(9, 18)
		for wing in [-1.0, 1.0]:
			stroke(parent, [q, q + Vector2(wing * s * 0.5, -s * 0.7), q + Vector2(wing * s, -s * 0.6), q + Vector2(wing * s * 1.7, -s * 0.1)], [4.0, 3.0, 0.5], "tinta", a, 0.1, q.x)

static func _moon(parent: Node2D, p: Vector2, r: float, color: String, a: float) -> void:
	var k := r * 1.33
	stroke(parent, [p + Vector2(-r * 0.25, -r), p + Vector2(k, -r * 1.15), p + Vector2(k, r * 1.1), p + Vector2(-r * 0.05, r)], [2.0, r * 0.32, r * 0.26], color, a, 0.1, p.x)
	stroke(parent, [p + Vector2(-r * 0.05, r), p + Vector2(-k, r * 0.95), p + Vector2(-k, -r * 0.8), p + Vector2(-r * 0.5, -r * 0.86)], [r * 0.26, r * 0.18, 1.0], color, a, 0.35, p.y)

static func _seal(parent: Node2D, p: Vector2, s: float, a: float) -> void:
	var box := Polygon2D.new()
	box.polygon = PackedVector2Array([p, p + Vector2(s, 2), p + Vector2(s - 2, s * 1.3), p + Vector2(1, s * 1.28)])
	box.color = Palette.of("bermellon", a)
	parent.add_child(box)
	var paper := "gofun"
	line(parent, p + Vector2(s * 0.25, s * 0.35), p + Vector2(s * 0.75, s * 0.4), [2.0, 4.0, 2.0], paper, a, Vector2(0, -s * 0.2))
	line(parent, p + Vector2(s * 0.28, s * 0.75), p + Vector2(s * 0.72, s * 0.95), [2.0, 4.0, 1.0], paper, a, Vector2(0, s * 0.25))

## Elementos que cuelgan de un trazo jugable y lo integran en el paisaje. Quedan
## siempre por debajo y mucho más pálidos que la tinta que se puede usar.
static func motif(parent: Node2D, st: Stroke, kind: String, strength := 1.0, index := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311 + index
	match kind:
		"cresta":
			# El trazo es el lomo de una montaña.
			var ridge := PackedVector2Array()
			for i in range(0, st.points.size(), 6):
				ridge.append(st.points[i] + Vector2(0, st.widths[i] * 0.4))
			wash(parent, ridge, 330.0, "azurita", 0.34 * strength, 0.34)
			for i in 14:
				var k := rng.randi() % st.points.size()
				var from := st.points[k] + Vector2(rng.randf_range(-10, 10), rng.randf_range(22, 120))
				line(parent, from, from + Vector2(rng.randf_range(-30, 30), rng.randf_range(24, 70)), [1.0, 4.0, 1.0], "azurita", 0.32 * strength, Vector2.ZERO, 0.45)
		"rama":
			# El trazo es una rama de pino que nace de un tronco.
			var from := st.points[0]
			stroke(parent, [from + Vector2(-90, 330), from + Vector2(-130, 170), from + Vector2(-20, 90), from + Vector2(2, 6)], [38.0, 18.0, 7.0], "ocre", 0.42 * strength, 0.35, from.x)
			for i in range(8, st.points.size() - 4, 11):
				var tip := st.points[i] + Vector2(rng.randf_range(-26, 26), rng.randf_range(38, 74))
				line(parent, st.points[i] + Vector2(0, st.widths[i] * 0.5), tip, [3.5, 2.0, 1.0], "ocre", 0.36 * strength)
				for n in 8:
					var angle := PI * 0.05 + n * PI * 0.9 / 7.0
					line(parent, tip, tip + Vector2(cos(angle) * 34.0, sin(angle) * 19.0), [2.4, 1.8, 0.4], "malaquita", 0.48 * strength)
		"puente":
			# El trazo es el tablero de un puente sobre el agua.
			for i in range(6, st.points.size(), 12):
				var q := st.points[i] + Vector2(0, st.widths[i] * 0.5 + 3.0)
				line(parent, q, q + Vector2(rng.randf_range(-8, 8), rng.randf_range(150, 230)), [11.0, 7.0, 2.0], "ocre", 0.38 * strength, Vector2.ZERO, 0.4)
			for i in range(0, st.points.size() - 12, 12):
				line(parent, st.points[i] + Vector2(10, 62), st.points[i + 12] + Vector2(-10, 62), [2.0, 3.0, 2.0], "ocre", 0.3 * strength)
		"tejado":
			# El trazo es el alero de un pabellón.
			var low := st.points[0].y
			for q in st.points:
				low = maxf(low, q.y)
			var floor_y := low + 190.0
			for i in range(10, st.points.size() - 6, 13):
				var q := st.points[i] + Vector2(0, st.widths[i] * 0.5 + 4.0)
				line(parent, q, Vector2(q.x, floor_y), [8.0, 6.0, 8.0], "bermellon", 0.30 * strength)
			line(parent, Vector2(st.points[0].x - 20, floor_y), Vector2(st.points[-1].x + 20, floor_y), [3.0, 10.0, 3.0], "tinta", 0.30 * strength)
			line(parent, Vector2(st.points[4].x, floor_y - 62), Vector2(st.points[-5].x, floor_y - 62), [2.0, 4.0, 2.0], "bermellon", 0.28 * strength)
