class_name Ui
extends RefCounted
## Estilo común: la interfaz son anotaciones sobre el papel.

## Letra de libro impreso en xilografía, para leer.
const BODY: FontFile = preload("res://fuentes/ShipporiMincho-Medium-latin.ttf")
## Pincel, solo para el nombre del juego: no tiene tildes ni eñe.
const BRUSH: FontFile = preload("res://fuentes/MaShanZheng-latin.ttf")

static func theme() -> Theme:
	var t := Theme.new()
	var ink := Palette.of("tinta")
	# Un carácter que falte se dibuja con la letra del motor.
	var body := BODY
	body.fallbacks = [ThemeDB.fallback_font]
	t.default_font = body
	t.default_font_size = 19
	for type in ["Button", "CheckButton"]:
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(state, type, ink)
		t.set_color("font_disabled_color", type, Color(ink, 0.4))
		t.set_stylebox("normal", type, _box(Color(0.93, 0.87, 0.72, 0.85), Color(ink, 0.35), 1))
		t.set_stylebox("hover", type, _box(Color(0.96, 0.92, 0.80, 0.95), Color(ink, 0.7), 1))
		t.set_stylebox("pressed", type, _box(Color(0.86, 0.78, 0.60, 0.95), ink, 2))
		t.set_stylebox("hover_pressed", type, _box(Color(0.90, 0.83, 0.66, 0.95), ink, 2))
		t.set_stylebox("disabled", type, _box(Color(0.85, 0.80, 0.68, 0.6), Color(ink, 0.2), 1))
		t.set_stylebox("focus", type, _box(Color(0, 0, 0, 0), Palette.of("bermellon"), 3))
	t.set_color("font_color", "Label", ink)
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.93, 0.87, 0.72, 0.96), Color(ink, 0.5), 2, 22))
	return t

static func _box(fill: Color, border: Color, width: int, margin := 9) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(3)
	box.set_content_margin_all(margin)
	box.content_margin_left = margin + 9
	box.content_margin_right = margin + 9
	return box

static func label(text: String, size := 19) -> Label:
	var out := Label.new()
	out.text = text
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.add_theme_font_size_override("font_size", size)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out

## El nombre del juego, a pincel.
static func title(text: String, size: int) -> Label:
	var out := label(text, size)
	out.add_theme_font_override("font", BRUSH)
	# Un halo de papel separa el nombre del paisaje.
	out.add_theme_color_override("font_outline_color", Color(0.94, 0.89, 0.74, 0.85))
	out.add_theme_constant_override("outline_size", 18)
	return out

static func button(text: String, action: Callable, name := "") -> Button:
	var out := Button.new()
	out.text = text
	out.custom_minimum_size = Vector2(250, 0)
	out.pressed.connect(action)
	if name != "":
		out.name = name
	return out

## Panel centrado (o anclado abajo) con una columna de controles.
## strip: franja estrecha arriba ("top") o abajo ("bottom"), para no tapar la página.
static func column(items: Array, strip := "", panel := true) -> Control:
	var holder := CenterContainer.new()
	holder.size = Sim.PAGE.size if strip == "" else Vector2(Sim.PAGE.size.x, 78)
	holder.position = Vector2.ZERO if strip != "bottom" else Vector2(0, Sim.PAGE.size.y - 82)
	if strip == "top":
		holder.position = Vector2(0, 4)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	for item in items:
		if item is Button and not item is CheckButton:
			item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(item)
	if panel:
		var frame := PanelContainer.new()
		if strip != "":
			frame.add_theme_stylebox_override("panel", _box(Color(0.93, 0.87, 0.72, 0.94), Color(Palette.of("tinta"), 0.5), 1, 10))
		frame.add_child(box)
		holder.add_child(frame)
	else:
		holder.add_child(box)
	return holder
