class_name MenuScene
extends Node2D
## La portada viva: el pino, el bambú, el agua, la barca y las aves pintados se mecen y
## encima pasan bruma y pájaros. No cambia el dibujo: lo mueve view/shaders/wind.gdshader.
##
## Solo se anima en el título. En los demás menús una hoja la tapa casi entera y se
## queda quieta, que no cuesta nada.

const COVER: Texture2D = preload("res://arte/portada.png")
const WIND: Texture2D = preload("res://arte/portada_viento.png")
const DATA := "res://content/menu.json"
const PAPER := [244, 236, 214]

var cover: MenuCover
var life := Ambient.new()
var reduce_effects := false
var resting := false         # fuera del título

var _material: ShaderMaterial
var _time := 0.0

static func info() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return parsed if parsed is Dictionary else {}

func _init() -> void:
	var area := Rect2(Vector2.ZERO, COVER.get_size())
	_material = Wind.material(WIND, area, area)
	_material.set_shader_parameter("reach", 0.8)
	cover = MenuCover.new(COVER, WIND, _material)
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
	cover.still = reduce_effects or resting
	life.visible = not cover.still
	if cover.still:
		return
	var step := minf(delta, Motion.MAX_DELTA)
	_time += step
	_material.set_shader_parameter("time", _time)
	life.advance(step, Rect2(-cover.position, get_viewport_rect().size), Vector2.INF, 0.0)
