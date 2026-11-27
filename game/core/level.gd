class_name Level
extends RefCounted
## Páginas en JSON: carga y validación. Nunca falla con datos erróneos: explica por qué.

const DIR := "res://content"
const MODES := {"arco": Sim.Mode.ARC, "corriente": Sim.Mode.FLOW, "combinado": Sim.Mode.BOTH}
const COMPOSITIONS := ["tinta", "rama", "agua", "vuelo"]
const PIGMENTS := ["tinta", "bermellon", "indigo", "azurita", "malaquita", "ocre", "gofun", "grafito"]
const MIN_LENGTH := 60.0
const MIN_TARGET := 14.0
const MAX_SIZE := Vector2(16000, 6000)
const MOTIFS := ["", "rama", "cresta", "puente", "tejado"]
const SCENERY := ["montana", "pino", "bambu", "pabellon", "puente", "agua", "niebla", "barca", "figura", "aves", "luna", "sello"]

## Capítulos: [{"id", "name": {es, en}, "pages": [ids]}].
static func chapters(path := DIR + "/chapters.json") -> Array:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Array:
		push_error("chapters.json no es válido")
		return []
	return data.filter(func(c): return c is Dictionary and c.get("pages") is Array)

static func order() -> PackedStringArray:
	var out := PackedStringArray()
	for c in chapters():
		for id in c.pages:
			out.append(str(id))
	return out

## Primera página de cada capítulo.
static func openers() -> PackedStringArray:
	var out := PackedStringArray()
	for c in chapters():
		if not c.pages.is_empty():
			out.append(str(c.pages[0]))
	return out

static func file_of(id: String) -> String:
	return "%s/pages/%s.json" % [DIR, id]

static func load_level(id: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_of(id))) != OK or not json.data is Dictionary:
		return {"errors": PackedStringArray(["%s: no existe o no es JSON válido" % id])}
	return parse(json.data)

## Devuelve la página lista para Sim, o {"errors": [...]}.
static func parse(data: Dictionary) -> Dictionary:
	var e := PackedStringArray()
	var size := Sim.PAGE.size
	if data.has("size"):
		var raw = data.size
		if raw is Array and raw.size() == 2:
			size.x = _number(raw[0], Sim.PAGE.size.x, MAX_SIZE.x, e, "ancho")
			size.y = _number(raw[1], Sim.PAGE.size.y, MAX_SIZE.y, e, "alto")
		else:
			e.append("size debe ser [ancho, alto]")
	var area := Rect2(Vector2.ZERO, size)
	var out := {
		"size": size, "rests": [], "scenery": [],
		"name": _text(data.get("name"), e, "name"),
		"hint": _text(data.get("hint", {"es": "", "en": ""}), e, "hint"),
		"spawn": _point(data.get("spawn"), e, "spawn", area),
		"strokes": [], "hazards": [], "art": [],
	}
	var mode = data.get("mode")
	if mode is String and MODES.has(mode):
		out["mode"] = MODES[mode]
	else:
		e.append("mode debe ser arco, corriente o combinado")
	var composition = data.get("composition", "tinta")
	if composition is String and composition in COMPOSITIONS:
		out["composition"] = composition
	else:
		e.append("composition desconocida: %s" % [composition])
	var target = data.get("target")
	if target is Dictionary:
		out["target"] = _point(target.get("pos"), e, "target", area)
		out["floor"] = _number(target.get("floor", size.y), 0.0, size.y, e, "suelo")
		out["target_radius"] = _number(target.get("radius"), MIN_TARGET, 80.0, e, "radio de la meta")
	else:
		e.append("falta target {pos, radius}")
	var require = data.get("require", {})
	if require is Dictionary:
		out["require_strokes"] = int(_number(require.get("strokes", 1), 1, 12, e, "require.strokes"))
		var both = require.get("both", false)
		if not both is bool:
			e.append("require.both debe ser verdadero o falso")
		out["require_both"] = both is bool and both
		var release = require.get("release", false)
		if not release is bool:
			e.append("require.release debe ser verdadero o falso")
		out["require_release"] = release is bool and release
	else:
		e.append("require debe ser un objeto")
	var strokes = data.get("strokes")
	if not strokes is Array or strokes.is_empty():
		e.append("strokes debe tener al menos un trazo")
		strokes = []
	for i in strokes.size():
		var stroke := _stroke(strokes[i], e, "trazo %d" % i, area)
		if stroke.is_empty():
			continue
		var tome = strokes[i].get("tome", false)
		var motif = strokes[i].get("motif", "")
		if not tome is bool:
			e.append("trazo %d: tome debe ser verdadero o falso" % i)
		if not motif in MOTIFS:
			e.append("trazo %d: motivo desconocido %s" % [i, motif])
		stroke["tome"] = tome is bool and tome
		stroke["motif"] = motif if motif is String else ""
		out.strokes.append(stroke)
	var rests = data.get("rests", [])
	for r in (rests if rests is Array else [null]):
		if not r is Dictionary:
			e.append("rests debe ser una lista de {pos, radius}")
			continue
		var need = r.get("require", {})
		if not need is Dictionary:
			e.append("descanso: require debe ser un objeto")
			need = {}
		out.rests.append({"pos": _point(r.get("pos"), e, "descanso", area),
			"radius": _number(r.get("radius"), MIN_TARGET, 80.0, e, "radio del descanso"),
			"floor": _number(r.get("floor", size.y), 0.0, size.y, e, "suelo"),
			"hint": _text(r.get("hint", {"es": "", "en": ""}), e, "indicación del descanso"),
			"require_both": need.get("both", false) is bool and need.get("both", false),
			"require_release": need.get("release", false) is bool and need.get("release", false),
			"require_strokes": int(_number(need.get("strokes", 1), 1, 12, e, "require.strokes"))})
	var scenery = data.get("scenery", [])
	for item in (scenery if scenery is Array else [null]):
		if not item is Dictionary or not item.get("type") in SCENERY:
			e.append("escenario: elemento no válido %s" % [item])
			continue
		var color = item.get("color", "tinta")
		if not color in PIGMENTS:
			e.append("escenario: pigmento desconocido %s" % [color])
		out.scenery.append({"type": item.type, "pos": _point(item.get("pos"), e, "escenario", area.grow(600.0)),
			"w": _number(item.get("w", 200), 1.0, 4000.0, e, "ancho de escenario"),
			"h": _number(item.get("h", 150), 1.0, 3000.0, e, "alto de escenario"),
			"color": color, "alpha": _number(item.get("alpha", 0.3), 0.02, 0.75, e, "alpha de escenario"),
			"seed": int(_number(item.get("seed", 1), 0, 100000, e, "semilla")),
			"flip": item.get("flip", false) is bool and item.get("flip", false)})
	var hazards = data.get("hazards", [])
	for h in (hazards if hazards is Array else [null]):
		if h is Dictionary:
			out.hazards.append([_point(h.get("pos"), e, "peligro", area),
				_number(h.get("radius"), 5.0, 120.0, e, "radio del peligro")])
		else:
			e.append("hazards debe ser una lista de {pos, radius}")
	var art = data.get("art", [])
	for item in (art if art is Array else [null]):
		var stroke := _stroke(item, e, "ilustración", area.grow(400.0), false)
		if stroke.is_empty():
			continue
		var pigment = item.get("color", "tinta")
		if not pigment in PIGMENTS:
			e.append("pigmento desconocido: %s" % [pigment])
		stroke["color"] = pigment
		stroke["alpha"] = _number(item.get("alpha", 0.35), 0.02, 0.75, e, "alpha de ilustración")
		out.art.append(stroke)
	return {"errors": e} if not e.is_empty() else out

static func _stroke(d, e: PackedStringArray, where: String, area: Rect2, playable := true) -> Dictionary:
	if not d is Dictionary or not d.get("curve") is Array or d.curve.size() != 4 \
			or not d.get("width") is Array or d.width.size() != 3:
		e.append("%s: necesita 'curve' con 4 puntos y 'width' con 3 grosores" % where)
		return {}
	var ctrl: Array = []
	for p in d.curve:
		ctrl.append(_point(p, e, where, area))
	var widths: Array = []
	for w in d.width:
		widths.append(_number(w, Stroke.MIN_WIDTH if playable else 1.0,
			Stroke.MAX_WIDTH if playable else 160.0, e, where + ": grosor"))
	var dry: Array = []
	var zones = d.get("dry", [])
	for z in (zones if zones is Array else [null]):
		if z is Array and z.size() == 2 and _is_number(z[0]) and _is_number(z[1]) \
				and z[0] >= 0.0 and z[1] <= 1.0 and z[0] < z[1]:
			dry.append([float(z[0]), float(z[1])])
		else:
			e.append("%s: zona seca no válida %s" % [where, z])
	var length := 0.0
	for i in 3:
		length += (ctrl[i] as Vector2).distance_to(ctrl[i + 1])
	if playable and (ctrl[0] as Vector2).distance_to(ctrl[3]) < MIN_LENGTH and length < MIN_LENGTH * 2:
		e.append("%s: demasiado corto" % where)
	return {"ctrl": ctrl, "w": widths, "dry": dry}

static func _is_number(v) -> bool:
	return (v is float or v is int) and is_finite(v)

static func _number(v, low: float, high: float, e: PackedStringArray, where: String) -> float:
	if _is_number(v) and v >= low and v <= high:
		return v
	e.append("%s fuera de %s..%s: %s" % [where, low, high, v])
	return low

static func _point(v, e: PackedStringArray, where: String, area: Rect2) -> Vector2:
	if v is Array and v.size() == 2 and _is_number(v[0]) and _is_number(v[1]):
		var p := Vector2(v[0], v[1])
		if not area.has_point(p):
			e.append("%s: punto fuera de la página %s" % [where, p])
		return p
	e.append("%s: punto no válido %s" % [where, v])
	return Vector2.ZERO

static func _text(v, e: PackedStringArray, where: String) -> Dictionary:
	if v is Dictionary and v.get("es") is String and v.get("en") is String:
		return v
	e.append("%s necesita textos 'es' y 'en'" % where)
	return {"es": "", "en": ""}
