class_name Ui
extends RefCounted
## Estilo común: la interfaz está pintada con el mismo pincel que el título.
## La letra y las piezas salen de `arte/produccion/alfabeto.py` e `interfaz.py`.

## Letra pintada a mano, para todo lo que dice el juego.
const HAND: FontFile = preload("res://fuentes/InkGrapPincel.ttf")
## Letra de imprenta: repuesto de signos que falten y textos de licencia.
const BODY: FontFile = preload("res://fuentes/ShipporiMincho-Medium-latin.ttf")
const PARTS := "res://arte/interfaz/"
const SIZE := 26
const WIDTH := 280.0
const HEIGHT := 64.0
const TOUCH_HEIGHT := 84.0   # para el dedo
const ROUND := 112.0         # botones redondos en pantalla

## Con «reducir efectos» la interfaz no se mueve.
static var calm := false
## Salpicaduras sobre la interfaz; la pone main.
static var sparks: InkFx
const STAGGER := 0.045       # separación entre las entradas de dos controles
const LAST_DELAY := 0.5      # ninguno espera más que esto

static func theme() -> Theme:
	var t := Theme.new()
	var ink := Palette.of("tinta")
	var light := Palette.of("gofun")
	var hand := HAND
	hand.fallbacks = [BODY, ThemeDB.fallback_font]
	t.default_font = hand
	t.default_font_size = SIZE
	# Botones: papel con marco de tinta; el elegido se moja en bermellón.
	for state in ["font_color", "font_disabled_color"]:
		t.set_color(state, "Button", ink if state == "font_color" else Color(ink, 0.45))
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", light)
	t.set_stylebox("normal", "Button", _part("boton"))
	t.set_stylebox("hover", "Button", _part("boton_foco"))
	t.set_stylebox("pressed", "Button", _part("boton_pulsado"))
	t.set_stylebox("hover_pressed", "Button", _part("boton_pulsado"))
	t.set_stylebox("disabled", "Button", _part("boton_cerrado"))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	# Casillas: el marco señala la elegida y la marca dice si está activa.
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "CheckButton", ink)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(state, "CheckButton", _part("boton"))
	t.set_stylebox("focus", "CheckButton", _part("marco_foco"))
	for suffix in ["", "_mirrored"]:
		for off in ["", "_disabled"]:
			t.set_icon("checked" + off + suffix, "CheckButton", _texture("marca_si"))
			t.set_icon("unchecked" + off + suffix, "CheckButton", _texture("marca_no"))
	t.set_stylebox("slider", "HSlider", _bar("riel"))
	t.set_stylebox("grabber_area", "HSlider", _bar("riel_lleno"))
	t.set_stylebox("grabber_area_highlight", "HSlider", _bar("riel_lleno"))
	t.set_stylebox("focus", "HSlider", _part("marco_foco"))
	t.set_icon("grabber", "HSlider", _texture("sello"))
	t.set_icon("grabber_disabled", "HSlider", _texture("sello"))
	t.set_icon("grabber_highlight", "HSlider", _texture("sello_foco"))
	t.set_color("font_color", "Label", ink)
	var panel := _part("hoja", 40, 40)
	_content(panel, 44, 26)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t

static func _texture(name: String) -> Texture2D:
	return load(PARTS + name + ".png")

## Pieza que se estira por el centro; side y top son los márgenes que no se deforman.
static func _part(name: String, side := 24, top := 20) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _texture(name)
	box.texture_margin_left = side
	box.texture_margin_right = side
	box.texture_margin_top = top
	box.texture_margin_bottom = top
	_content(box, 28, 8)
	return box

static func _content(box: StyleBox, side: float, top: float) -> void:
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top

static func _bar(name: String) -> StyleBoxTexture:
	var box := _part(name, 20, 0)
	_content(box, 0, 14)
	return box

## Mancha de papel sobre la que se lee encima del paisaje.
static func veil() -> StyleBoxTexture:
	var box := _part("velo", 60, 0)
	_content(box, 40, 12)
	return box

static func height() -> float:
	return TOUCH_HEIGHT if Texts.touch else HEIGHT

static func label(text: String, size := SIZE) -> Label:
	var out := Label.new()
	out.text = text
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.add_theme_font_size_override("font_size", size)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out

## Una línea de texto sobre su mancha de papel, ajustada a lo que dice.
static func note(text_label: Label) -> PanelContainer:
	var out := PanelContainer.new()
	out.add_theme_stylebox_override("panel", veil())
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_child(text_label)
	return out

static func button(text: String, action: Callable, name := "") -> Button:
	var out := InkButton.new()
	out.text = text
	out.custom_minimum_size = Vector2(WIDTH, height())
	out.add_theme_font_size_override("font_size", SIZE + 4)
	# La respuesta va antes que la acción, que suele cambiar de pantalla.
	out.pressed.connect(splash.bind(out))
	out.pressed.connect(action)
	# Una sola elección a la vista: el puntero se lleva el foco.
	out.mouse_entered.connect(func():
		if not out.disabled and out.focus_mode != Control.FOCUS_NONE:
			out.grab_focus())
	out.button_down.connect(_press.bind(out, 0.95))
	if name != "":
		out.name = name
	return out

## Aparece sin moverse de sitio; responde desde el primer instante.
static func appear(target: CanvasItem, time: float) -> void:
	if calm or not target.is_inside_tree():
		return
	target.modulate.a = 0.0
	target.create_tween().tween_property(target, "modulate:a", 1.0, time).set_trans(Tween.TRANS_SINE)

## El botón cede al apretarlo o al elegirlo y recupera su tamaño.
static func _press(target: Button, from: float) -> void:
	if calm or not target.is_inside_tree():
		return
	target.pivot_offset = target.size * 0.5
	target.scale = Vector2.ONE * from
	target.create_tween().tween_property(target, "scale", Vector2.ONE, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Tinta que salta del botón pulsado.
static func splash(target: Control) -> void:
	if calm or not is_instance_valid(sparks) or not target.is_inside_tree():
		return
	var area := target.get_global_rect()
	sparks.spatter(Vector2(area.position.x + 14.0, area.get_center().y), 0.45, Palette.of("bermellon"))
	sparks.spatter(Vector2(area.end.x - 14.0, area.get_center().y), 0.3)

## Entrada de una pantalla: sus piezas llegan una tras otra, de arriba abajo.
static func enter(root: Node) -> void:
	if calm or not root.is_inside_tree():
		return
	_enter(root, [0])

static func _enter(node: Node, count: Array) -> void:
	var delay := minf(count[0] * STAGGER, LAST_DELAY)
	if node is InkButton:
		node.appear(delay)
		count[0] += 1
		return
	if node is TitleArt:
		return
	if node is PageCard:
		_rise(node, delay, 0.9)
		count[0] += 1
		return
	if node is Label or node is BaseButton or node is Slider or node is TextureRect:
		_rise(node, delay, 1.0)
		count[0] += 1
		return
	if node is PanelContainer and node.get_child_count() > 0 and node.get_child(0) is VBoxContainer:
		# La hoja de papel se asienta antes que lo escrito en ella.
		_unfold(node)
	if node is ColorRect:
		_rise(node, 0.0, 1.0)
	for child in node.get_children():
		_enter(child, count)

static func _rise(target: Control, delay: float, from: float) -> void:
	target.modulate.a = 0.0
	var tween := target.create_tween().set_parallel()
	tween.tween_property(target, "modulate:a", 1.0, 0.26).set_delay(delay).set_trans(Tween.TRANS_SINE)
	if from != 1.0:
		var grow := func(k: float):
			target.pivot_offset = target.size * 0.5
			target.scale = Vector2.ONE * lerpf(from, 1.0, Motion.ease_back(k, 1.6))
		tween.tween_method(grow, 0.0, 1.0, 0.36).set_delay(delay)

## Solo se anima la hoja: su contenido no cambia de sitio.
static func _unfold(panel: PanelContainer) -> void:
	panel.self_modulate.a = 0.0
	var tween := panel.create_tween().set_parallel()
	tween.tween_property(panel, "self_modulate:a", 1.0, 0.3)
	var open := func(k: float):
		panel.pivot_offset = panel.size * 0.5
		var e := Motion.ease_out(k)
		panel.scale = Vector2(lerpf(0.975, 1.0, e), lerpf(0.94, 1.0, e))
	tween.tween_method(open, 0.0, 1.0, 0.32)

## Botón que conserva su contenido al elegirlo: solo lo rodea el marco bermellón.
static func framed(target: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		target.add_theme_stylebox_override(state, _part("boton"))
	target.add_theme_stylebox_override("disabled", _part("boton_cerrado"))
	target.add_theme_stylebox_override("focus", _part("marco_foco"))
	target.mouse_entered.connect(func():
		if not target.disabled:
			target.grab_focus())

## Botón redondo para el dedo. icon: "pausa", "mas" o "menos".
static func round_button(icon: String, action: Callable, name: String) -> Button:
	var out := Button.new()
	out.name = name
	out.focus_mode = Control.FOCUS_NONE
	out.custom_minimum_size = Vector2.ONE * ROUND
	out.size = Vector2.ONE * ROUND
	out.icon = _texture(icon)
	out.expand_icon = true
	out.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal", "hover", "disabled"]:
		out.add_theme_stylebox_override(state, _part("redondo", 0, 0))
	for state in ["pressed", "hover_pressed"]:
		out.add_theme_stylebox_override(state, _part("redondo_pulsado", 0, 0))
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		_content(out.get_theme_stylebox(state), 0, 0)
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		out.add_theme_color_override(state, Color.WHITE)
	out.button_down.connect(func(): out.icon = _texture(icon + "_claro"))
	out.button_up.connect(func(): out.icon = _texture(icon))
	out.pressed.connect(action)
	return out

## Lo que la cámara frontal o las esquinas tapan en un teléfono, en píxeles de la
## vista: izquierda, arriba, derecha, abajo.
static func safe_margins(view: Vector2) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if screen.x <= 0.0 or screen.y <= 0.0 or not safe.has_area():
		return Vector4.ZERO
	var k := view / screen
	return Vector4(clampf(safe.position.x * k.x, 0, 120), clampf(safe.position.y * k.y, 0, 120),
		clampf((screen.x - safe.end.x) * k.x, 0, 120), clampf((screen.y - safe.end.y) * k.y, 0, 120))

## Panel centrado en la pantalla (o anclado a un borde) con una columna de controles.
## strip: franja estrecha arriba ("top") o abajo ("bottom"), para no tapar la página.
static func column(items: Array, strip := "", panel := true) -> Control:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	if strip != "":
		var low := strip == "bottom"
		holder.anchor_top = 1.0 if low else 0.0
		holder.anchor_bottom = holder.anchor_top
		holder.offset_top = -(height() + 48.0) if low else 4.0
		holder.offset_bottom = -4.0 if low else height() + 48.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	for item in items:
		if item is Button and not item is CheckButton:
			item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(item)
	if panel:
		var frame := PanelContainer.new()
		if strip != "":
			frame.add_theme_stylebox_override("panel", veil())
		frame.add_child(box)
		holder.add_child(frame)
	else:
		holder.add_child(box)
	return holder

static func grid(columns: int, items: Array, gap := Vector2(14, 10)) -> GridContainer:
	var out := GridContainer.new()
	out.columns = columns
	out.add_theme_constant_override("h_separation", int(gap.x))
	out.add_theme_constant_override("v_separation", int(gap.y))
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for item in items:
		out.add_child(item)
	return out
