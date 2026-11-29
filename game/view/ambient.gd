class_name Ambient
extends Node2D
## La vida del escenario: bruma, agua, hojas, nieve, luces y aves, según cada recorrido.
## Va detrás de todo lo jugable: nunca tapa un trazo, una mancha ni un sello.
##
## Qué hay en cada página lo dice content/ambiente.json (arte/produccion/ambiente.py).
## Todo se calcula a partir del reloj: no guarda partículas y solo dibuja lo que se ve.

const DATA := "res://content/ambiente.json"
const ATLAS: Texture2D = preload("res://arte/efectos/tinta.png")
const MIST: Texture2D = preload("res://arte/efectos/niebla.png")
const GLOW: Texture2D = preload("res://arte/efectos/brillo.png")
const CRANE: Texture2D = preload("res://arte/efectos/grulla.png")
const TILE := Vector2(1280, 800)     # trama en la que se repite lo que cae
const PUSH := 130.0                  # a qué distancia se nota la gota al pasar
const GUSTS := 4
const FALL_SPEED := 190.0
const FALL_GAP := 34.0
const WINGS := 6                     # posturas del aleteo
const WING_SIZE := Vector2(192, 128)

static var _all := {}

var data := {}
var world := Vector2(1280, 800)
var _time := 0.0
var _seen := Rect2()
var _hero := Vector2.INF
var _hero_speed := 0.0
var _gusts: Array = []               # {"p", "age", "power"}
var _falls: Array = []               # {"points", "widths", "at", "total", "far", "bounds"}

static func page(id: String) -> Dictionary:
	if _all.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if parsed is Dictionary:
			_all = parsed
		else:
			push_error("falta o no es válido " + DATA)
	return _all.get(id, {})

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func setup(description: Dictionary, size: Vector2) -> void:
	data = description
	world = size
	_time = 0.0
	_gusts = []
	_hero = Vector2.INF
	_falls = []
	for fall in data.get("cascadas", []):
		var points := PackedVector2Array()
		var widths := PackedFloat32Array()
		var at := PackedFloat32Array()
		var total := 0.0
		for p in fall.path:
			var v := Vector2(p[0], p[1])
			if not points.is_empty():
				total += points[-1].distance_to(v)
			points.append(v)
			widths.append(p[2])
			at.append(total)
		var bounds := Rect2(points[0], Vector2.ZERO)
		for v in points:
			bounds = bounds.expand(v)
		_falls.append({"points": points, "widths": widths, "at": at, "total": total, "far": fall.far,
			"bounds": bounds.grow(160.0)})
	queue_redraw()

## Un suceso cercano que mueve el aire: una salida fuerte, una caída, una llegada.
func gust(at: Vector2, power: float) -> void:
	_gusts.append({"p": at, "age": 0.0, "power": power})
	if _gusts.size() > GUSTS:
		_gusts.pop_front()

func advance(delta: float, seen: Rect2, hero: Vector2, hero_speed: float) -> void:
	_time += delta
	_seen = seen
	_hero = hero
	_hero_speed = hero_speed
	for g in _gusts:
		g.age += delta
	while not _gusts.is_empty() and _gusts[0].age > 1.4:
		_gusts.pop_front()
	queue_redraw()

## Cuánto aparta el aire lo que hay en un punto.
func push_at(p: Vector2) -> Vector2:
	var out := Vector2.ZERO
	if _hero != Vector2.INF:
		var away := p - _hero
		var d := away.length()
		if d < PUSH and d > 0.01:
			var k := 1.0 - d / PUSH
			out += away / d * k * k * clampf(_hero_speed / 650.0, 0.0, 1.0) * 44.0
	for g in _gusts:
		var away: Vector2 = p - g.p
		var d := away.length()
		if d < 320.0 and d > 0.01:
			var wave := Motion.pulse(g.age - d / 900.0, 0.12, 1.0)
			out += away / d * (1.0 - d / 320.0) * g.power * wave * 40.0
	return out

static func _rgb(c: Array, alpha: float) -> Color:
	return Color8(int(c[0]), int(c[1]), int(c[2]), int(clampf(alpha, 0.0, 1.0) * 255.0))

func _cell(index: int, at: Vector2, size: Vector2, angle: float, color: Color) -> void:
	draw_set_transform(at, angle)
	draw_texture_rect_region(ATLAS, Rect2(-size * 0.5, size),
		Rect2(Vector2(index % InkFx.COLUMNS, index / InkFx.COLUMNS) * InkFx.CELL, Vector2.ONE * InkFx.CELL), color)

func _picture(tex: Texture2D, rect: Rect2, color: Color) -> void:
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(tex, rect, false, color)

func _draw() -> void:
	if data.is_empty() or not _seen.has_area():
		return
	var seen := _seen.grow(40.0)
	_draw_stars(seen)
	_draw_moon(seen)
	_draw_glades(seen)
	_draw_cranes(seen)
	_draw_birds(seen)
	_draw_falls(seen)
	_draw_ripples(seen)
	_draw_lights(seen)
	_draw_mist(seen)
	for layer in data.get("deriva", []):
		_draw_drift(layer, seen)
	draw_set_transform(Vector2.ZERO)

func _draw_mist(seen: Rect2) -> void:
	for m in data.get("bruma", []):
		var w: float = m.w
		var span := world.x + w * 2.0
		var x := fposmod(m.pos[0] + m.speed * _time + w, span) - w
		var y: float = m.pos[1] + sin(_time * 0.17 + m.phase) * 18.0
		var rect := Rect2(x - w * 0.5, y - m.h * 0.5, w, m.h)
		if not rect.intersects(seen):
			continue
		var breath := 0.8 + 0.2 * Motion.wobble(_time * 0.21, m.phase)
		# Se desvanece al acercarse a los bordes: así no se ve volver a empezar.
		var edge := smoothstep(-w * 0.5, w * 0.4, x) * (1.0 - smoothstep(world.x - w * 0.4, world.x + w * 0.5, x))
		_picture(MIST, rect, _rgb(m.color, m.alpha * breath * edge))

## Lo que cae o flota. Con "gusts" no está siempre: llega a oleadas.
func _draw_drift(d: Dictionary, seen: Rect2) -> void:
	var art: int = {"petalo": InkFx.Art.PETAL, "pluma": InkFx.Art.PETAL, "hoja": InkFx.Art.LEAF,
		"nieve": InkFx.Art.FLAKE, "gota": InkFx.Art.DROP_A, "luciernaga": InkFx.Art.GLOW,
		"mota": InkFx.Art.GLOW}[d.kind]
	var gusts: float = d.get("gusts", 0.0)
	var first := Vector2i((seen.position / TILE).floor())
	var last := Vector2i((seen.end / TILE).floor())
	var wind := Vector2(d.wind[0], d.wind[1])
	for i in int(d.count):
		var speed := 0.65 + 0.7 * Motion.chance(i * 3.1)
		var beat := _time * (0.6 + 0.8 * Motion.chance(i * 5.9)) + i * 2.4
		var base := Vector2(Motion.chance(i * 1.7), Motion.chance(i * 2.3)) * TILE
		var local := base + wind * speed * _time + Vector2(sin(beat), cos(beat * 0.7) * 0.5) * float(d.sway)
		local = Vector2(fposmod(local.x, TILE.x), fposmod(local.y, TILE.y))
		var size: float = lerpf(d.size[0], d.size[1], Motion.chance(i * 4.7))
		var angle := wind.angle() + sin(beat * 1.3) * 0.9
		var shape := Vector2(size, size)
		var alpha: float = d.alpha
		match d.kind:
			"gota":
				angle = PI * 0.5
				shape = Vector2(size * 2.4, size * 0.6)
			"nieve":
				angle = beat * 0.4
			"luciernaga":
				shape *= 3.2
				alpha *= 0.25 + 0.75 * maxf(sin(beat * 1.9), 0.0)
			"mota":
				# Aparecen y se apagan despacio, cada una a su aire.
				shape *= 2.4
				alpha *= smoothstep(-0.2, 0.8, Motion.wobble(_time * 0.35, i * 3.0))
			_:
				# La hoja pintada no llena su casilla. Al girar enseña el canto.
				shape *= 1.8
				shape.y *= 0.4 + 0.6 * absf(sin(beat * 1.7))
		for ty in range(first.y, last.y + 1):
			for tx in range(first.x, last.x + 1):
				var p := Vector2(tx, ty) * TILE + local
				if p.x < 0.0 or p.y < 0.0 or p.x > world.x or p.y > world.y or not seen.has_point(p):
					continue
				var here := alpha
				if gusts > 0.0:
					var blow := Wind.gust(p, _time + Motion.chance(i * 6.7) * 3.0)
					here *= lerpf(1.0, smoothstep(0.45, 0.9, blow), gusts)
					if here < 0.02:
						continue
					p.x += (blow - 0.5) * 60.0 * signf(wind.x)
				p += push_at(p)
				_cell(art, p, shape, angle, _rgb(d.color, here))
				if d.kind == "luciernaga":
					_cell(InkFx.Art.FLAKE, p, Vector2.ONE * size * 0.8, 0.0, Color(1.0, 0.95, 0.75, here))

func _draw_falls(seen: Rect2) -> void:
	for n in _falls.size():
		var fall: Dictionary = _falls[n]
		if not (fall.bounds as Rect2).intersects(seen):
			continue
		var points: PackedVector2Array = fall.points
		var at: PackedFloat32Array = fall.at
		var widths: PackedFloat32Array = fall.widths
		var total: float = fall.total
		var strength := 0.6 if fall.far else 1.0
		var count := int(total / FALL_GAP)
		var k := 0
		for i in count:
			var h := Motion.chance(i * 7.3 + n * 31.0)
			var u := fposmod(float(i) / count + _time * FALL_SPEED * (0.75 + 0.5 * h) / total, 1.0)
			var s := u * total
			while k > 0 and at[k] > s:
				k -= 1
			while k < at.size() - 2 and at[k + 1] < s:
				k += 1
			var f := clampf((s - at[k]) / maxf(at[k + 1] - at[k], 0.001), 0.0, 1.0)
			var along := points[k + 1] - points[k]
			var width := lerpf(widths[k], widths[k + 1], f)
			var p := points[k] + along * f + Vector2(Motion.spread(i * 3.3 + n) * width * 0.72, 0)
			if not seen.has_point(p):
				continue
			var fade := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.86, 1.0, u))
			# Hilos de papel claro y alguno de agua oscura que baja con ellos.
			var color := Color(0.99, 0.97, 0.88, strength * fade) if i % 3 != 0 \
				else Color(0.19, 0.33, 0.47, strength * 0.75 * fade)
			_cell(InkFx.Art.STREAK, p, Vector2(36.0 + width * 0.9 * (0.5 + h), maxf(width * 0.34, 4.0)),
				along.angle(), color)
		var foot := points[-1]
		var spread := widths[-1]
		if not seen.grow(spread * 2.0).has_point(foot):
			continue
		for i in 9:
			var life := fposmod(_time * (0.5 + 0.35 * Motion.chance(i + n * 5.0)) + Motion.chance(i * 2.9), 1.0)
			var side := Motion.spread(i * 6.1 + n)
			var p := foot + Vector2(side * spread * (0.6 + life), -life * spread * 0.55 + life * life * 14.0)
			_cell(InkFx.Art.SMOKE, p, Vector2.ONE * spread * (0.6 + 1.2 * life), side * 3.0 + life,
				Color(0.97, 0.95, 0.87, strength * 0.55 * sin(life * PI)))

func _draw_lights(seen: Rect2) -> void:
	var lanterns: Array = data.get("faroles", [])
	for i in lanterns.size():
		var f: Dictionary = lanterns[i]
		var at := Vector2(f.pos[0], f.pos[1])
		# La luz acompaña al farol pintado en su balanceo.
		at += Wind.lantern(at, _time, f.get("phase", 0.0)) * float(f.get("weight", 0.5))
		_light(at, f.size * 3.1, 0.30, i, seen)
		_light(at, f.size * 1.15, 0.28, i + 40, seen)
	var lights: Array = data.get("luces", [])
	for i in lights.size():
		_light(Vector2(lights[i].pos[0], lights[i].pos[1]), lights[i].radius * 1.2, 0.20, i + 80, seen)

## Llama que respira apenas; se aviva cuando algo pasa cerca.
func _light(at: Vector2, radius: float, alpha: float, index: int, seen: Rect2) -> void:
	if not seen.grow(radius).has_point(at):
		return
	var pulse := sin(_time * (0.9 + 0.5 * Motion.chance(index)) + index * 2.1) * 0.5 \
		+ Motion.wobble(_time * 3.1, index) * 0.35
	var stir := minf(push_at(at).length() / 20.0, 1.0)
	var r := radius * (1.0 + 0.045 * pulse + 0.14 * stir)
	_picture(GLOW, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0),
		Color(1.0, 0.70, 0.30, clampf(alpha * (1.0 + 0.24 * pulse + 0.6 * stir), 0.0, 1.0)))

## Claros de luz que cambian muy despacio.
func _draw_glades(seen: Rect2) -> void:
	for g in data.get("claros", []):
		var at := Vector2(g.pos[0], g.pos[1])
		var r: float = g.radius * (1.0 + 0.08 * Motion.wobble(_time * 0.17, g.phase))
		if not seen.grow(r).has_point(at):
			continue
		var breath := 0.55 + 0.45 * Motion.wobble(_time * 0.23, g.phase + 9.0)
		_picture(GLOW, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0), _rgb(g.color, g.alpha * breath))

## Ondas que se abren en el agua junto a algo que flota.
func _draw_ripples(seen: Rect2) -> void:
	var list: Array = data.get("ondas", [])
	for i in list.size():
		var o: Dictionary = list[i]
		var at := Vector2(o.pos[0], o.pos[1])
		if not seen.grow(o.radius * 2.0).has_point(at):
			continue
		for n in 2:
			var life := fposmod(_time / float(o.period) + n * 0.47 + i * 0.31, 1.0)
			var r: float = o.radius * (0.35 + 0.85 * life)
			_cell(InkFx.Art.RING, at, Vector2(r * 2.0, r * 0.42), 0.0,
				_rgb(o.color, o.alpha * sin(life * PI) * (1.0 - life)))

func _draw_moon(seen: Rect2) -> void:
	var moon: Dictionary = data.get("luna", {})
	if moon.is_empty():
		return
	var at := Vector2(moon.pos[0], moon.pos[1])
	var r: float = moon.radius * (1.55 + 0.07 * sin(_time * 0.55))
	if not seen.grow(r).has_point(at):
		return
	_picture(GLOW, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0),
		Color(1.0, 0.95, 0.80, 0.17 + 0.06 * sin(_time * 0.55)))

func _draw_stars(seen: Rect2) -> void:
	var stars: Dictionary = data.get("estrellas", {})
	if stars.is_empty():
		return
	var moon: Dictionary = data.get("luna", {})
	for i in int(stars.count):
		var at := Vector2(Motion.chance(i * 1.31) * world.x, 60.0 + Motion.chance(i * 2.77) * stars.bottom)
		if not seen.has_point(at):
			continue
		if not moon.is_empty() and at.distance_to(Vector2(moon.pos[0], moon.pos[1])) < moon.radius * 1.4:
			continue
		var twinkle := maxf(Motion.wobble(_time * (0.5 + Motion.chance(i * 9.0)), i), 0.0)
		_cell(InkFx.Art.FLAKE, at, Vector2.ONE * (2.5 + 5.0 * Motion.chance(i * 4.1)), i,
			Color(0.97, 0.95, 0.86, 0.25 + 0.65 * twinkle))

## Grullas que cruzan despacio: una tanda de aletazos, un planeo largo, y vuelta.
func _draw_cranes(seen: Rect2) -> void:
	var flock: Array = data.get("grullas", [])
	for i in flock.size():
		var c: Dictionary = flock[i]
		var size: float = c.size
		var span := world.x + 600.0
		var x := fposmod(c.start + c.speed * _time + 300.0, span) - 300.0
		# Una trayectoria amplia, con dos ondas que no coinciden.
		var wave: float = _time * 0.31 + c.phase
		var y: float = c.y + sin(wave) * 46.0 + sin(wave * 2.3 + i) * 14.0
		if not seen.grow(size).has_point(Vector2(x, y)):
			continue
		var climb: float = (cos(wave) * 46.0 + cos(wave * 2.3 + i) * 32.0) * 0.31 / maxf(absf(c.speed), 1.0)
		# Al planear las alas quedan casi planas; al batir recorren todas las posturas.
		var effort := smoothstep(-0.25, 0.35, Motion.wobble(_time * 0.27, c.phase * 5.0) - climb * 2.0)
		var beat: float = _time * (6.2 - size * 0.02) + c.phase * 3.0
		var wing := 0.5 - 0.5 * cos(beat + sin(beat) * 0.35)
		var pose := lerpf(0.5 + 0.08 * sin(_time * 1.3 + c.phase), wing, effort)
		var frame := clampi(int(pose * WINGS), 0, WINGS - 1)
		# El cuerpo sube al bajar las alas.
		y += (pose - 0.5) * size * 0.09 * effort
		var face := signf(c.speed)
		draw_set_transform(Vector2(x, y), atan(climb) * face * 0.7, Vector2(face, 1.0))
		draw_texture_rect_region(CRANE, Rect2(-size * 0.5, -size / 3.0, size, size / 1.5),
			Rect2(Vector2(frame * WING_SIZE.x, 0), WING_SIZE), Color(1, 1, 1, c.alpha))

## Pájaros muy lejanos: dos trazos que baten.
func _draw_birds(seen: Rect2) -> void:
	var flock: Array = data.get("aves", [])
	for i in flock.size():
		var c: Dictionary = flock[i]
		# Vuelan en bandada, cada una a su altura.
		var lead: Dictionary = flock[0]
		var span := world.x + 600.0
		var x := fposmod(lead.start + lead.speed * _time - signf(lead.speed) * i * 46.0 + 300.0, span) - 300.0
		var y: float = lead.y + Motion.spread(i * 3.0) * 60.0 + sin(_time * 0.8 + c.phase) * 14.0
		if not seen.has_point(Vector2(x, y)):
			continue
		var s: float = c.size
		var lift := sin(_time * 5.2 + c.phase) * s * 0.55
		for side in [-1.0, 1.0]:
			_cell(InkFx.Art.LEAF, Vector2(x + side * s * 0.45, y - lift * 0.5), Vector2(s * 1.1, s * 0.34),
				atan2(-lift, s * side), Color(0.16, 0.15, 0.2, c.alpha))
