class_name MenuScene
extends Node2D
## La portada viva: el pino, el bambú, el agua, la barca y las aves pintados se mecen;
## encima pasan bruma y pájaros, y las distancias se desplazan apenas entre sí.
## No cambia el dibujo: lo mueve view/shaders/wind.gdshader.

const COVER: Texture2D = preload("res://arte/portada.png")
const WIND: Texture2D = preload("res://arte/portada_viento.png")
const DEPTH: Texture2D = preload("res://arte/portada_fondo.png")
const DATA := "res://content/menu.json"
const PARALLAX := 7.0        # px entre lo más lejano y lo más cercano, como mucho
const PAPER := [244, 236, 214]

var cover := Sprite2D.new()
var life := Ambient.new()
var reduce_effects := false

var _material: ShaderMaterial
var _time := 0.0
var _look := 0.0             # hacia qué lado "mira" el jugador, de -1 a 1

static func info() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return parsed if parsed is Dictionary else {}

func _init() -> void:
	cover.texture = COVER
	cover.centered = false
	cover.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var area := Rect2(Vector2.ZERO, COVER.get_size())
	_material = Wind.material(WIND, area, area, DEPTH)
	_material.set_shader_parameter("reach", 0.8)
	cover.material = _material
	add_child(cover)
	cover.add_child(life)
	life.setup(_description(), COVER.get_size())

## Lo que pasa por delante de la portada, en sus píxeles.
func _description() -> Dictionary:
	var boat: Array = info().get("portada", {}).get("barca", [949, 721])
	var mist := []
	for m in [[420, 592, 760, 120, 0.50, 11.0, 3.0], [1180, 566, 900, 110, 0.42, -8.0, 21.0],
			[860, 470, 620, 80, 0.30, 6.0, 40.0], [1700, 604, 800, 130, 0.46, 9.0, 57.0],
			[640, 770, 900, 110, 0.34, -13.0, 8.0], [1500, 410, 560, 70, 0.26, 7.0, 71.0]]:
		mist.append({"pos": [m[0], m[1]], "w": m[2], "h": m[3], "color": PAPER, "alpha": m[4], "speed": m[5], "phase": m[6]})
	return {"bruma": mist,
		# Una pareja de grullas que cruza de tarde en tarde.
		"grullas": [{"y": 200, "start": 1750, "speed": 30, "size": 58, "alpha": 0.72, "phase": 0.4},
			{"y": 232, "start": 1668, "speed": 30, "size": 44, "alpha": 0.62, "phase": 2.7}],
		"deriva": [{"kind": "mota", "count": 7, "color": [255, 236, 190], "alpha": 0.45, "wind": [10, -6],
			"size": [2, 4], "sway": 22}],
		"ondas": [{"pos": [boat[0] - 4, boat[1] + 6], "radius": 92.0, "period": 5.2, "color": [70, 96, 108], "alpha": 0.42},
			{"pos": [boat[0] + 330, boat[1] - 52], "radius": 38.0, "period": 7.5, "color": [70, 96, 108], "alpha": 0.3}]}

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var step := minf(delta, Motion.MAX_DELTA)
	_time += step
	var calm := reduce_effects
	life.visible = not calm
	_material.set_shader_parameter("strength", 0.0 if calm else 1.0)
	_material.set_shader_parameter("time", _time)
	var view := get_viewport_rect().size
	var wanted := clampf(get_viewport().get_mouse_position().x / maxf(view.x, 1.0) * 2.0 - 1.0, -1.0, 1.0)
	_look = lerpf(_look, wanted, Motion.toward(1.6, step))
	# Deriva muy lenta, más un poco hacia donde está el puntero.
	var shift := Vector2(sin(_time * 0.12) * 0.45 + _look * 0.55, sin(_time * 0.087) * 0.16) * PARALLAX
	_material.set_shader_parameter("parallax", Vector2.ZERO if calm else shift)
	if not calm:
		var seen := Rect2(-cover.position, view)
		life.advance(step, seen, Vector2.INF, 0.0)
