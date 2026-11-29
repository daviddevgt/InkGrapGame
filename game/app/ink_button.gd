class_name InkButton
extends Button
## Botón pintado. La hoja de papel se extiende al aparecer y, al elegirlo, una pincelada
## bermellón lo recorre de izquierda a derecha; la letra se vuelve clara a su paso.

const PICK := 0.24           # lo que tarda la pincelada en cruzar
const DROP := 0.16           # y en retirarse
const ARRIVE := 0.34
const STROKE_MIN := 52.0     # menos que esto no cabe la pieza sin deformarse

var _back := Control.new()
var _pick := 0.0             # 0 sin elegir, 1 elegido
var _chosen := false
var _enter := 1.0
var _wait := 0.0
var _tone := -1              # color de letra puesto, en pasos
const TONES := 4

static var _boxes := {}

static func _box(name: String) -> StyleBoxTexture:
	if not _boxes.has(name):
		_boxes[name] = Ui._part(name)
	return _boxes[name]

func _init() -> void:
	var blank := StyleBoxEmpty.new()
	Ui._content(blank, 28, 8)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, blank)
	_back.show_behind_parent = true
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.draw.connect(_paint)
	add_child(_back)
	focus_entered.connect(_choose.bind(true))
	focus_exited.connect(_choose.bind(false))
	button_down.connect(_queue)
	button_up.connect(_queue)
	set_process(false)

## Entra pasado un momento: sirve para escalonar las opciones.
func appear(delay: float) -> void:
	if Ui.calm:
		return
	_enter = 0.0
	_wait = delay
	self_modulate.a = 0.0
	set_process(true)
	_queue()

func _choose(on: bool) -> void:
	_chosen = on
	if on and is_inside_tree():
		Ui._press(self, 1.03)
	if Ui.calm:
		_pick = 1.0 if on else 0.0
		_colour()
	else:
		set_process(true)
	_queue()

func _queue() -> void:
	_back.queue_redraw()

func _ready() -> void:
	_colour()

func _process(delta: float) -> void:
	var step := minf(delta, 1.0 / 30.0)
	if _wait > 0.0:
		_wait -= step
	else:
		_enter = minf(_enter + step / ARRIVE, 1.0)
	var goal := 1.0 if _chosen else 0.0
	_pick = move_toward(_pick, goal, step / (PICK if _chosen else DROP))
	self_modulate.a = smoothstep(0.15, 0.8, _enter)
	_colour()
	_queue()
	if _enter >= 1.0 and _pick == goal:
		set_process(false)

## Cambiar el color del tema obliga a recolocar el menú: solo en unos pocos pasos.
func _colour() -> void:
	var step := roundi(smoothstep(0.2, 0.65, _pick) * TONES)
	if step == _tone:
		return
	_tone = step
	var tone := Palette.of("tinta").lerp(Palette.of("gofun"), float(step) / TONES)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, tone)

func _paint() -> void:
	var item := _back.get_canvas_item()
	var area := Rect2(Vector2.ZERO, size)
	var open := Motion.ease_out(_enter)
	if open <= 0.0:
		return
	var sheet := Rect2(0, 0, maxf(area.size.x * lerpf(0.45, 1.0, open), STROKE_MIN), area.size.y)
	_back.modulate.a = clampf(open * 1.5, 0.0, 1.0)
	_box("boton_cerrado" if disabled else "boton").draw(item, sheet)
	if disabled or _pick <= 0.001:
		return
	var along := Motion.ease_out(_pick) if _chosen else _pick
	var wide := maxf(area.size.x * along, STROKE_MIN)
	var high := area.size.y * (0.86 + 0.14 * along)
	var name := "boton_pulsado" if button_pressed or get_draw_mode() == DRAW_PRESSED else "boton_foco"
	var box := _box(name)
	box.modulate_color = Color(1, 1, 1, clampf(_pick * 2.2, 0.0, 1.0))
	box.draw(item, Rect2(0, (area.size.y - high) * 0.5, wide, high))
	box.modulate_color = Color.WHITE
	# La punta del pincel salpica mientras avanza.
	if _chosen and _pick < 0.98:
		var fade := sin(_pick * PI) * 0.85
		for n in 4:
			var h := Motion.chance(n * 3.7 + size.x)
			var p := Vector2(wide + 4.0 + 18.0 * h * _pick, area.size.y * (0.18 + 0.2 * n + 0.08 * h))
			var r := 5.0 + 7.0 * h
			_back.draw_texture_rect_region(InkFx.ATLAS, Rect2(p - Vector2(r, r * 0.6), Vector2(r * 2.0, r * 1.2)),
				Rect2(0, 0, InkFx.CELL, InkFx.CELL), Palette.of("bermellon", fade))
