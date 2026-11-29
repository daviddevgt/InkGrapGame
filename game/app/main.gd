extends Node
## Navegación del juego: título, páginas, juego, pausa, resultado, opciones y créditos.

var save_path := "user://progreso.json"
var settings_path := "user://opciones.json"
var records_path := "user://registros"

var save: SaveGame
var settings: Settings
var game: GameScreen
var audio: AudioDirector
var screen := ""
var order := PackedStringArray()
var openers := PackedStringArray()
var index := 0

const STAGE := Vector2(1280, 800)   # composición del título; se centra en la pantalla
const EDGE := 18.0                  # aire entre los botones en pantalla y el borde
const LEAVE_TIME := 0.18            # lo que tarda en irse la pantalla anterior
## Dirección pública de la política de privacidad (tienda/web/privacidad.html). Mientras
## esté vacía, el juego muestra su texto sin enlace.
const PRIVACY_URL := ""

var _backdrop := Node2D.new()
var _sheet := BakedPaper.new()
var _paper: ColorRect = _sheet.sheet
var _scene := MenuScene.new()
var _cover: MenuCover = _scene.cover
var _sparks := InkFx.new()
var _title_seen := false
var _layer := CanvasLayer.new()
var _root := Control.new()
var _ghosts := Control.new()        # pantallas que se están yendo
var _wash := Wash.new()
var _hud: Label
var _hint: Label
var _return_to := "title"     # a dónde vuelven las opciones
var _rebinding := ""
var _safe := Vector4.ZERO     # márgenes con los que se compuso la pantalla de juego

## En un teléfono hay botones en pantalla y sobran las opciones de teclado y ventana.
var touch := OS.has_feature("mobile")

func _ready() -> void:
	Texts.touch = touch
	settings = Settings.new(settings_path)
	settings.apply()
	save = SaveGame.new(save_path)
	order = Level.order()
	openers = Level.openers()
	_build_backdrop()
	add_child(_backdrop)
	audio = AudioDirector.new()
	add_child(audio)
	game = GameScreen.new()
	game.audio = audio
	game.save = save
	game.settings = settings
	game.telemetry = Telemetry.new(records_path)
	game.finished_page.connect(func(): show_screen("result"))
	add_child(game)
	game.input.touch = touch
	add_child(_layer)
	_root.theme = Ui.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_root)
	_ghosts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghosts.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ghosts.theme = _root.theme      # conservan su letra mientras se van
	_layer.add_child(_ghosts)
	add_child(_wash)
	var above := CanvasLayer.new()
	above.layer = 4
	above.add_child(_sparks)
	add_child(above)
	Ui.sparks = _sparks
	_fit_backdrop()
	get_viewport().size_changed.connect(_resized)
	show_screen("title")
	# ./jugar.sh -- --pagina=ID abre una página directamente, para probarla.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pagina="):
			play(order.find(a.get_slice("=", 1)))

func view_size() -> Vector2:
	return get_viewport().get_visible_rect().size

## Girar el teléfono o redimensionar la ventana recompone la pantalla actual.
func _resized() -> void:
	_fit_backdrop()
	if screen != "" and _rebinding == "":
		show_screen.call_deferred(screen)

## Cierra dando un instante a la mezcla para soltar lo que suena.
func quit() -> void:
	audio.shutdown()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()

## Página que sigue por hacer.
func current_index() -> int:
	for i in order.size():
		if not save.completed(order[i]):
			return i
	return 0

func play(i: int, resume := true) -> bool:
	if i < 0 or i >= order.size() or not save.unlocked(order, i, openers):
		return false
	var level := Level.load_level(order[i])
	if level.has("errors"):
		push_error("\n".join(level.errors))
		show_screen("error")
		return false
	game.abandon()
	index = i
	game.open(order[i], level, resume)
	show_screen("playing")
	return true

func show_screen(name: String) -> void:
	var before := screen
	screen = name
	_rebinding = ""
	Ui.calm = settings.values.reduce_effects
	_scene.reduce_effects = Ui.calm
	_scene.resting = name != "title"
	if not Ui.calm and before != name and _leaves_slowly(before, name):
		_see_off()
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	var in_page := name in ["playing", "paused", "result"] or (name == "options" and _return_to == "paused")
	game.visible = in_page
	game.set_paused(name != "playing" and name != "result")
	_backdrop.visible = not in_page
	if not in_page:
		audio.stop_stingers()
		audio.music("menu")
		audio.ambience("estudio")
	audio.set_paused(in_page and name in ["paused", "options"])
	_hud = null
	_hint = null
	game.input.shields.clear()
	match name:
		"title": _title()
		"pages": _pages()
		"playing": _playing()
		"paused": _paused()
		"result": _result()
		"options": _options()
		"credits": _credits()
		"privacy": _privacy()
		"error": _add(Ui.column([Ui.label(Texts.t("error.page"), 32), Ui.button(Texts.t("back"), show_screen.bind("title"))]))
	_transition(before, name)

func _add(control: Control) -> void:
	_root.add_child(control)
	var first := _first_button(control)
	if first:
		_focus.call_deferred(first)
	# Después de enfocar: abrir una pantalla no suena a movimiento.
	_voice_controls.call_deferred(control)

## La pantalla puede haber cambiado otra vez antes de llegar aquí.
func _focus(button) -> void:
	if is_instance_valid(button) and button.is_inside_tree() and button.focus_mode != Control.FOCUS_NONE:
		button.grab_focus()

func _voice_controls(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is BaseButton:
		node.focus_entered.connect(audio.event.bind("ui_foco"))
		var sound := "ui_volver" if node.name == "Back" else "ui_aceptar"
		node.pressed.connect(audio.event.bind(sound))
	elif node is Slider:
		node.focus_entered.connect(audio.event.bind("ui_foco"))
		node.value_changed.connect(func(_v): audio.event("ui_aceptar"))
	for child in node.get_children():
		_voice_controls(child)

func _first_button(node: Node) -> Button:
	if node is Button and not node.disabled:
		return node
	for child in node.get_children():
		var found := _first_button(child)
		if found:
			return found
	return null

## Lo que había en pantalla se desvanece sobre lo nuevo. Ya no responde ni se puede
## encontrar por su nombre; no se copia ninguna imagen de la gráfica.
func _see_off() -> void:
	var ghost := Control.new()
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ghosts.add_child(ghost)
	for child in _root.get_children():
		_root.remove_child(child)
		ghost.add_child(child)
		_retire(child)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, LEAVE_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(ghost.queue_free)

func _retire(node: Node) -> void:
	node.name = "_ido%d" % node.get_instance_id()
	node.set_process(false)
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.focus_mode = Control.FOCUS_NONE
	for child in node.get_children():
		_retire(child)

## Entre menús, y al salir de la pausa, la pantalla anterior se desvanece.
func _leaves_slowly(before: String, after: String) -> bool:
	var menus := ["title", "pages", "options", "credits", "privacy", "error"]
	if before in menus and after in menus:
		return true
	return before == "paused" and after in ["playing", "options"] or before == "options" and after == "paused"

## Cada cambio de pantalla tiene su salida y su entrada. Con «reducir efectos», ninguna.
func _transition(before: String, after: String) -> void:
	Ui.calm = settings.values.reduce_effects
	if Ui.calm:
		_wash.clear()
		_sparks.clear()
		return
	if before == after:
		return
	var inside := ["playing", "paused", "result"]
	# Entrar o salir de una página: barrido de tinta. Lo demás ocurre sobre el mismo sitio.
	var travels: bool = (after == "playing" and before != "paused") or (before in inside and after in ["title", "pages"])
	if travels:
		_wash.page()
	if after == "title":
		var art := _root.find_child("Title", true, false) as TitleArt
		if art:
			art.play(not _title_seen)
			_title_seen = true
	if after == "playing":
		return
	for child in _root.get_children():
		Ui.enter(child)
	if after == "result":
		_celebrate()

## El logro se firma: un sello cae junto al resultado.
func _celebrate() -> void:
	var seal := _root.find_child("Seal", true, false) as TextureRect
	if seal == null:
		return
	seal.modulate.a = 0.0
	var tween := seal.create_tween()
	tween.tween_interval(0.42)
	var fall := func(k: float):
		seal.pivot_offset = seal.size * 0.5
		seal.modulate.a = clampf(k * 2.0, 0.0, 1.0)
		seal.scale = Vector2.ONE * lerpf(2.4, 1.0, k * k)
	tween.tween_method(fall, 0.0, 1.0, 0.2)
	tween.tween_callback(func(): _sparks.stamp(seal.get_global_rect().get_center(), seal.size.x * 0.45))
	tween.tween_property(seal, "scale", Vector2.ONE * 0.9, 0.06)
	tween.tween_property(seal, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Fondo de los menús: la portada pintada sobre el papel.
func _build_backdrop() -> void:
	_backdrop.add_child(_sheet)
	_backdrop.add_child(_sheet.picture)
	_backdrop.add_child(_scene)

## El papel llena la pantalla; la portada, más ancha que la composición, se centra
## y se apoya abajo. En pantallas altas queda más cielo.
func _fit_backdrop() -> void:
	var view := view_size()
	_sheet.fit(view, view * get_viewport().get_final_transform().get_scale())
	_cover.position = Vector2((view.x - _cover.texture.get_width()) * 0.5, view.y - _cover.texture.get_height())

## El título y el menú ocupan el vacío que la portada les reserva a la izquierda.
func _title() -> void:
	var started := order.size() > 0 and save.completed(order[0])
	var name_art := TitleArt.new()
	name_art.name = "Title"
	name_art.position = Vector2(40, 28)
	name_art.spattered.connect(func(at, power):
		if not Ui.calm:
			_sparks.spatter(at, power))
	name_art.stamped.connect(func(at, radius):
		if not Ui.calm:
			_sparks.spatter(at, 0.7, Palette.of("bermellon"))
			_sparks.stamp(at, radius * 0.7))
	var tagline := Ui.note(Ui.label(Texts.t("title.tagline"), 32))
	var line := CenterContainer.new()
	line.position = Vector2(50, 290)
	line.size = Vector2(500, 56)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(tagline)
	var items := [Ui.button(Texts.t("title.continue" if started else "title.begin"), func(): play(current_index()), "Play"),
		Ui.button(Texts.t("title.pages"), show_screen.bind("pages"), "Pages"),
		Ui.button(Texts.t("title.options"), func(): _open_options("title"), "Options"),
		Ui.button(Texts.t("title.credits"), show_screen.bind("credits"), "Credits"),
		Ui.button(Texts.t("title.quit"), quit, "Quit")]
	var menu := VBoxContainer.new()
	menu.position = Vector2(130, 354 if touch else 372)
	menu.add_theme_constant_override("separation", 6 if touch else 10)
	for item in items:
		item.custom_minimum_size = Vector2(340, 80 if touch else 68)
		item.add_theme_font_size_override("font_size", 36)
		menu.add_child(item)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.position = Vector2((view_size().x - STAGE.x) * 0.5, view_size().y - STAGE.y)
	for part in [name_art, line, menu]:
		stage.add_child(part)
	_add(stage)

func _pages() -> void:
	var items: Array = [Ui.label(Texts.t("pages.title"), 46)]
	var n := 0
	# Los capítulos van de dos en dos para que los ocho recorridos quepan sin desplazar.
	var chapters := Ui.grid(2, [], Vector2(40, 6))
	items.append(chapters)
	for chapter in Level.chapters():
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 2)
		block.add_child(Ui.label(Texts.pick(chapter.get("name", {})), 28))
		var grid := Ui.grid(2, [], Vector2(14, 6))
		for id in chapter.pages:
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", 0)
			var card := PageCard.new()
			card.name = "Page%d" % n
			card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			card.locked = not save.unlocked(order, n, openers)
			card.disabled = card.locked
			var level := Level.load_level(id)
			var caption := "%d" % (n + 1)
			var tries := ""
			if not card.locked and not level.has("errors"):
				card.level = level
				card.work = SaveGame.unpack(save.entry(id).work)
				caption = "%d · %s" % [n + 1, Texts.pick(level.name)]
				tries = "%s: %d" % [Texts.t("hud.attempts"), save.entry(id).attempts]
			card.pressed.connect(play.bind(n))
			cell.add_child(card)
			var title := Ui.label(caption, 21)
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			title.custom_minimum_size.x = 270
			cell.add_child(title)
			if tries != "":
				cell.add_child(Ui.label(tries, 19))
			grid.add_child(cell)
			n += 1
		block.add_child(grid)
		chapters.add_child(block)
	items.append(Ui.button(Texts.t("back"), show_screen.bind("title"), "Back"))
	_add(Ui.column(items))

func _playing() -> void:
	var view := view_size()
	var safe := Ui.safe_margins(view)
	_safe = safe
	_hud = Ui.label("", 22)
	var corner := Ui.note(_hud)
	corner.anchor_top = 1.0
	corner.anchor_bottom = 1.0
	corner.offset_left = safe.x + 4.0
	corner.offset_bottom = -safe.w - 4.0
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint = Ui.label("", 30)
	var top := CenterContainer.new()
	top.anchor_right = 1.0
	top.offset_top = safe.y + 22.0
	top.offset_bottom = safe.y + 90.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(Ui.note(_hint))
	_root.add_child(corner)
	_root.add_child(top)
	if not touch:
		return
	var right := view.x - safe.z - Ui.ROUND - EDGE
	_touch_button("pausa", "TouchPause", Vector2(right, safe.y + EDGE), go_back)
	if game.view.journey:
		var low := view.y - safe.w - Ui.ROUND - EDGE
		_touch_button("menos", "TouchZoomOut", Vector2(right - Ui.ROUND - EDGE, low),
			func(): game.view.camera.zoom_by(-1))
		_touch_button("mas", "TouchZoomIn", Vector2(right, low), func(): game.view.camera.zoom_by(1))

func _touch_button(icon: String, name: String, at: Vector2, action: Callable) -> void:
	var out := Ui.round_button(icon, action, name)
	out.position = at
	out.modulate.a = 0.86
	_root.add_child(out)
	game.input.shields.append(out)
	_voice_controls.call_deferred(out)

func _paused() -> void:
	_dim()
	var actions := [Ui.button(Texts.t("pause.resume"), resume, "Resume"),
		Ui.button(Texts.t("pause.restart"), func():
			resume(), "Restart"),
		Ui.button(Texts.t("pause.page"), func():
			game.abandon()
			game.restart_page()
			show_screen("playing"), "RestartPage"),
		Ui.button(Texts.t("title.options"), func(): _open_options("paused"), "Options"),
		Ui.button(Texts.t("title.pages"), func():
			game.abandon()
			show_screen("pages"), "Pages"),
		Ui.button(Texts.t("pause.menu"), func():
			game.abandon()
			show_screen("title"), "MainMenu")]
	for action in actions:
		action.custom_minimum_size.x = 440
	_add(Ui.column([Ui.label(Texts.t("pause.title"), 48), Ui.label(Texts.t("pause.note"), 24),
		Ui.grid(2, actions, Vector2(18, 14))]))

## La obra se atenúa detrás del menú de pausa.
func _dim() -> void:
	var shade := ColorRect.new()
	shade.name = "Dim"
	shade.color = Color(0.09, 0.11, 0.17, 0.30)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)

func resume() -> void:
	# Reanudar a media maniobra provocaría una suelta involuntaria.
	game.restart()
	show_screen("playing")

func _result() -> void:
	var last := index + 1 >= order.size()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var text := "%s · %s: %d" % [Texts.t("result.end" if last else "result.title"),
		Texts.t("hud.attempts"), save.entry(order[index]).attempts]
	var seal := TextureRect.new()
	seal.name = "Seal"
	seal.texture = TitleArt.seal()
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.custom_minimum_size = Vector2(52, 52)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(seal)
	row.add_child(Ui.label(text, 26))
	if not last:
		row.add_child(Ui.button(Texts.t("result.next"), func(): play(index + 1), "Next"))
	row.add_child(Ui.button(Texts.t("result.repeat"), func(): play(index, false), "Repeat"))
	row.add_child(Ui.button(Texts.t("title.pages"), show_screen.bind("pages"), "Pages"))
	for child in row.get_children():
		if child is Button:
			child.custom_minimum_size.x = 210
			child.add_theme_font_size_override("font_size", 25)
	_add(Ui.column([row], free_strip()))

## La franja con menos obra (y sin la meta).
func free_strip() -> String:
	if game.view.journey:
		return "bottom"
	var top := 0
	var bottom := 0
	var points: PackedVector2Array = game.view.last_work.get("path", PackedVector2Array()).duplicate()
	for i in 40:
		points.append(game.sim.target)
	for st in game.sim.strokes:
		points.append_array(st.points)
	for p in points:
		if p.y < 90:
			top += 1
		elif p.y > Sim.PAGE.size.y - 90:
			bottom += 1
	return "top" if top < bottom else "bottom"

func _open_options(from: String) -> void:
	_return_to = from
	show_screen("options")

## Dos columnas: deslizadores a la izquierda, casillas y teclas a la derecha.
func _options() -> void:
	var v: Dictionary = settings.values
	var sliders := Ui.grid(2, [], Vector2(14, 22 if touch else 14))
	sliders.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for slider_data in [["master", "options.master", 0.0, 1.0], ["music", "options.music", 0.0, 1.0],
			["volume", "options.volume", 0.0, 1.0], ["ambience", "options.ambience", 0.0, 1.0],
			["sensitivity", "options.sensitivity", 0.5, 2.0]]:
		var key: String = slider_data[0]
		var caption := Ui.label(Texts.t(slider_data[1]), 24)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sliders.add_child(caption)
		var slider := HSlider.new()
		slider.name = key
		slider.min_value = slider_data[2]
		slider.max_value = slider_data[3]
		slider.step = 0.05
		slider.value = v[key]
		slider.custom_minimum_size = Vector2(250, 56)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(func(value): _change(key, value))
		sliders.add_child(slider)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10 if touch else 6)
	for check_data in [["fullscreen", "options.fullscreen"], ["toggle_grip", "options.toggle"],
			["reduce_effects", "options.effects"], ["high_contrast", "options.contrast"], ["records", "options.records"]]:
		if touch and check_data[0] == "fullscreen":
			continue
		var key: String = check_data[0]
		var check := CheckButton.new()
		check.name = key
		check.text = Texts.t(check_data[1])
		check.button_pressed = v[key]
		check.custom_minimum_size.y = Ui.TOUCH_HEIGHT if touch else 54.0
		check.add_theme_font_size_override("font_size", 22)
		check.toggled.connect(func(on):
			Ui.splash(check)
			_change(key, on))
		check.focus_entered.connect(Ui._press.bind(check, 1.025))
		right.add_child(check)
	var binds: Array = []
	for action in ([] if touch else InputSource.REBINDABLE):
		var bind := Ui.button("%s: %s" % [Texts.t("options.bind." + action), InputSource.label(action)],
			func(): _start_rebind(action), "Bind_" + action)
		bind.custom_minimum_size.y = 56
		bind.add_theme_font_size_override("font_size", 22)
		bind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		binds.append(bind)
	if not binds.is_empty():
		var keys := VBoxContainer.new()
		keys.add_theme_constant_override("separation", 6)
		for bind in binds:
			keys.add_child(bind)
		right.add_child(keys)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	columns.add_child(sliders)
	columns.add_child(right)
	var footer := [Ui.button(Texts.t("options.language"), func():
			_change("language", "en" if settings.values.language == "es" else "es")
			show_screen("options"), "Language"),
		Ui.button(Texts.t("options.defaults"), func():
			settings.reset()
			game.apply_settings()
			show_screen("options"), "Defaults"),
		Ui.button(Texts.t("back"), close_options, "Back")]
	_add(Ui.column([Ui.label(Texts.t("options.title"), 44), columns, Ui.grid(3, footer, Vector2(18, 0))]))

func _change(key: String, value) -> void:
	settings.set_value(key, value)
	game.apply_settings()

func close_options() -> void:
	if _return_to == "paused" and game.id != "":
		# Los cambios visuales se aplican al reabrir la página.
		play(index)
		# Es la misma partida: la página no se escribe otra vez.
		game.view.skip_intro()
		game.view.finish_writing()
		show_screen("paused")
	else:
		show_screen("title")

func _start_rebind(action: String) -> void:
	var button := _root.find_child("Bind_" + action, true, false) as Button
	if button:
		button.text = Texts.t("options.bind.wait")
		button.release_focus()
	_rebinding = action

func _credits() -> void:
	_add(Ui.column([Ui.label(Texts.t("credits.title"), 44), Ui.label(Texts.t("credits.body"), 24),
		_licence(), Ui.grid(2, [Ui.button(Texts.t("back"), show_screen.bind("title"), "Back"),
			Ui.button(Texts.t("privacy.title"), show_screen.bind("privacy"), "Privacy")], Vector2(18, 0))]))

## La política de privacidad, legible dentro del juego y sin conexión.
func _privacy() -> void:
	var body := Ui.label(Texts.t("privacy.body"), 24)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 900
	var actions: Array = [Ui.button(Texts.t("back"), show_screen.bind("credits"), "Back")]
	if PRIVACY_URL != "":
		actions.append(Ui.button(Texts.t("privacy.web"), func(): OS.shell_open(PRIVACY_URL), "PrivacyWeb"))
	_add(Ui.column([Ui.label(Texts.t("privacy.title"), 44), body, Ui.grid(2, actions, Vector2(18, 0))]))

## Las licencias de Godot y de las fuentes exigen incluir su texto, en letra de imprenta.
func _licence() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 230)
	var all := ""
	for file in ["OFL-ShipporiMincho.txt"]:
		all += FileAccess.get_file_as_string("res://fuentes/" + file) + "\n\n"
	var text := Ui.label(all + Engine.get_license_text(), 14)
	text.add_theme_font_override("font", Ui.BODY)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)
	return scroll

func _input(event: InputEvent) -> void:
	if _rebinding == "":
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		show_screen("options")
		return
	var code := InputSource.encode(event)
	if code == "":
		return
	get_viewport().set_input_as_handled()
	var bindings: Dictionary = settings.values.bindings.duplicate()
	bindings[_rebinding] = code
	# La asignación se aplica después de soltar, para no activar el botón enfocado.
	_rebinding = ""
	_change("bindings", bindings)
	show_screen.call_deferred("options")

## Un paso atrás: Esc, mando, el botón de pausa o el "atrás" de Android.
func go_back() -> void:
	match screen:
		"playing":
			game.abandon()
			show_screen("paused")
		"paused": resume()
		"options": close_options()
		"pages", "credits": show_screen("title")
		"privacy": show_screen("credits")
		"result": show_screen("pages")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		go_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart"):
		if screen == "playing":
			game.restart()
		elif screen == "result":
			play(index, false)

## El motor oculta las barras de Android al arrancar y al reanudar. Se vuelve a pedir
## también al recuperar el foco, porque un diálogo o un panel del sistema puede dejarlas a la vista.
func _keep_immersive() -> void:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity:
		activity.runOnUiThread(runtime.createRunnableFromGodotCallable(
			func(): activity.getGodot().enableImmersiveMode(true, true)))

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_keep_immersive()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		match screen:
			"title": quit()
			"error": show_screen("title")
			_: go_back()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and screen == "playing":
		game.abandon()
		show_screen("paused")

func _process(delta: float) -> void:
	_sparks.advance(minf(delta, Motion.MAX_DELTA))
	# Girar el teléfono 180° cambia de lado la cámara frontal sin cambiar el tamaño.
	if touch and screen == "playing" and Ui.safe_margins(view_size()) != _safe:
		show_screen("playing")
	if _hud and game.id != "":
		var part := ""
		if not game.level.rests.is_empty():
			part = "    %s %d/%d" % [Texts.t("hud.segment"), game.sim.segment + 1, game.level.rests.size() + 1]
		_hud.text = "%s%s    %s: %d" % [Texts.pick(game.level.name), part, Texts.t("hud.attempts"),
			save.entry(order[index]).attempts]
		if game.view.journey and not touch:
			_hud.text += "    ·    " + Texts.t("hud.zoom")
		_hint.text = "" if game.view.in_intro() or game.sim.state == Sim.State.SUCCESS else Texts.pick(game.hint())
		(_hint.get_parent() as Control).visible = _hint.text != ""
		# Si el sello queda arriba, la indicación se aparta.
		var seal: Vector2 = game.view.transform * game.sim.target
		var paper := _hint.get_parent() as Control
		paper.modulate.a = 0.25 if seal.y < 120.0 and absf(seal.x - view_size().x * 0.5) < 460.0 else 1.0
		if game.view.in_intro():
			_hud.text = "%s    ·    %s" % [Texts.pick(game.level.name), Texts.t("hud.skip")]
