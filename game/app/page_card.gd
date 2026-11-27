class_name PageCard
extends Button
## Miniatura de una página: sus trazos y, si se completó, la obra del jugador.

const SCALE := 0.145

var level := {}
var work := {}
var locked := false

func _init() -> void:
	custom_minimum_size = Vector2(Sim.PAGE.size.x * SCALE + 12, Sim.PAGE.size.y * SCALE + 12)

## Los recorridos largos ocupan una franja del ancho del capítulo.
func widen() -> void:
	custom_minimum_size.x = custom_minimum_size.x * 2.0 + 24.0

func _draw() -> void:
	var origin := Vector2(6, 6)
	var area := Rect2(origin, custom_minimum_size - origin * 2.0)
	draw_rect(area, Color("e6d9b6") if not locked else Color("c9bd9d"))
	if locked or level.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(6, area.size.y * 0.5), Texts.t("pages.locked"),
			HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 15, Palette.of("grafito"))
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
