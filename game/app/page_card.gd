class_name PageCard
extends Button
## Miniatura de una página: sus trazos y, si se completó, la obra del jugador.

const SCALE := 0.145

var level := {}
var work := {}
var locked := false

var _lift := 0.0             # 0 apoyada, 1 levantada con su pincelada debajo
var _chosen := false

func _init() -> void:
	custom_minimum_size = Vector2(Sim.PAGE.size.x * SCALE + 20, Sim.PAGE.size.y * SCALE + 20)
	Ui.framed(self)
	focus_entered.connect(_choose.bind(true))
	focus_exited.connect(_choose.bind(false))
	pressed.connect(Ui.splash.bind(self))
	set_process(false)

func _choose(on: bool) -> void:
	_chosen = on
	if Ui.calm:
		_lift = 1.0 if on else 0.0
		queue_redraw()
	else:
		set_process(true)

## La hoja elegida se levanta un poco y el pincel la subraya.
func _process(delta: float) -> void:
	var goal := 1.0 if _chosen else 0.0
	_lift = move_toward(_lift, goal, minf(delta, 1.0 / 30.0) / (0.28 if _chosen else 0.18))
	pivot_offset = size * 0.5
	scale = Vector2.ONE * (1.0 + 0.055 * (Motion.ease_back(_lift, 2.0) if _chosen else _lift))
	z_index = 1 if _lift > 0.0 else 0
	queue_redraw()
	if _lift == goal:
		set_process(false)

func _draw() -> void:
	var origin := Vector2(10, 10)
	var area := Rect2(origin, custom_minimum_size - origin * 2.0)
	draw_rect(area, Color("e6d9b6") if not locked else Color("c9bd9d"))
	if locked or level.is_empty():
		draw_string(Ui.HAND, Vector2(origin.x, custom_minimum_size.y * 0.5 + 8), Texts.t("pages.locked"),
			HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 26, Color(Palette.of("tinta"), 0.55))
		return
	var size_of: Vector2 = level.size
	var fit := minf(area.size.x / size_of.x, area.size.y / size_of.y)
	draw_set_transform(origin + (area.size - size_of * fit) * 0.5, 0.0, Vector2.ONE * fit)
	var thick := maxf(1.0, SCALE / fit * 0.8)
	for d in level.strokes:
		var st := Stroke.new(d)
		for k in range(1, st.points.size()):
			draw_line(st.points[k - 1], st.points[k], Palette.of("tinta", 0.85), st.widths[k] * thick, true)
	if not work.is_empty():
		for item in Composition.build(level.composition, work):
			for k in range(1, item.points.size()):
				draw_line(item.points[k - 1], item.points[k], Palette.of(item.color, item.alpha), item.widths[k] * 1.6 * thick, true)
	var seal := 40.0 * thick
	draw_rect(Rect2(level.target - Vector2.ONE * seal * 0.5, Vector2.ONE * seal), Palette.of("bermellon", 1.0 if not work.is_empty() else 0.55))
	draw_set_transform(Vector2.ZERO)
	_draw_underline()

func _draw_underline() -> void:
	if _lift <= 0.01 or locked:
		return
	var wide := (size.x - 16.0) * Motion.ease_out(_lift)
	# El trazo del atlas de efectos, teñido de bermellón.
	draw_texture_rect_region(InkFx.ATLAS, Rect2(8.0, size.y - 13.0, wide, 20.0),
		Rect2(Vector2(InkFx.Art.STREAK % InkFx.COLUMNS, InkFx.Art.STREAK / InkFx.COLUMNS) * InkFx.CELL,
		Vector2.ONE * InkFx.CELL), Palette.of("bermellon", _lift))
