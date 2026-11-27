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

var _backdrop := Node2D.new()
var _layer := CanvasLayer.new()
var _root := Control.new()
var _hud: Label
var _hint: Label
var _return_to := "title"     # a dónde vuelven las opciones
var _rebinding := ""

func _ready() -> void:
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
	add_child(_layer)
	_root.theme = Ui.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)
	show_screen("title")
	# ./jugar.sh -- --pagina=ID abre una página directamente, para probarla.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pagina="):
			play(order.find(a.get_slice("=", 1)))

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
	screen = name
	_rebinding = ""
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
	match name:
		"title": _title()
		"pages": _pages()
		"playing": _playing()
		"paused": _paused()
		"result": _result()
		"options": _options()
		"credits": _credits()
		"error": _add(Ui.column([Ui.label(Texts.t("error.page"), 26), Ui.button(Texts.t("back"), show_screen.bind("title"))]))

func _add(control: Control) -> void:
	_root.add_child(control)
	var first := _first_button(control)
	if first:
		first.grab_focus.call_deferred()
	# Después de enfocar: abrir una pantalla no suena a movimiento.
	_voice_controls.call_deferred(control)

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

## Fondo de los menús: la portada pintada sobre el papel.
func _build_backdrop() -> void:
	var paper := ColorRect.new()
	paper.size = Sim.PAGE.size
	var material := ShaderMaterial.new()
	material.shader = preload("res://view/shaders/paper.gdshader")
	material.set_shader_parameter("size", Sim.PAGE.size)
	paper.material = material
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(paper)
	var cover := Sprite2D.new()
	cover.texture = preload("res://arte/portada.png")
	cover.centered = false
	_backdrop.add_child(cover)

## El título y el menú ocupan el vacío que la portada les reserva a la izquierda.
func _title() -> void:
	var started := order.size() > 0 and save.completed(order[0])
	var name_art := TextureRect.new()
	name_art.name = "Title"
	name_art.texture = preload("res://arte/titulo.png")
	name_art.position = Vector2(40, 36)
	name_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tagline := Ui.label(Texts.t("title.tagline"), 24)
	tagline.position = Vector2(70, 312)
	tagline.size = Vector2(460, 34)
	Ui.halo(tagline)
	var items := [Ui.brush_button(Texts.t("title.continue" if started else "title.begin"), func(): play(current_index()), "Play"),
		Ui.brush_button(Texts.t("title.pages"), show_screen.bind("pages"), "Pages"),
		Ui.brush_button(Texts.t("title.options"), func(): _open_options("title"), "Options"),
		Ui.brush_button(Texts.t("title.credits"), show_screen.bind("credits"), "Credits"),
		Ui.brush_button(Texts.t("title.quit"), quit, "Quit")]
	var menu := VBoxContainer.new()
	menu.position = Vector2(130, 372)
	menu.add_theme_constant_override("separation", 6)
	for item in items:
		menu.add_child(item)
	var screen_root := Control.new()
	screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [name_art, tagline, menu]:
		screen_root.add_child(part)
	_add(screen_root)

func _pages() -> void:
	var items: Array = [Ui.label(Texts.t("pages.title"), 34)]
	var n := 0
	# Los capítulos van de dos en dos para que los ocho recorridos quepan sin desplazar.
	var chapters := GridContainer.new()
	chapters.columns = 2
	chapters.add_theme_constant_override("h_separation", 40)
	chapters.add_theme_constant_override("v_separation", 14)
	chapters.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	items.append(chapters)
	for chapter in Level.chapters():
		var block := VBoxContainer.new()
		block.add_child(Ui.label(Texts.pick(chapter.get("name", {})), 22))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 6)
		for id in chapter.pages:
			var cell := VBoxContainer.new()
			var card := PageCard.new()
			card.name = "Page%d" % n
			card.locked = not save.unlocked(order, n, openers)
			card.disabled = card.locked
			var level := Level.load_level(id)
			var caption := "%d" % (n + 1)
			if not card.locked and not level.has("errors"):
				card.level = level
				card.work = SaveGame.unpack(save.entry(id).work)
				caption = "%d · %s\n%s: %d" % [n + 1, Texts.pick(level.name), Texts.t("hud.attempts"), save.entry(id).attempts]
			card.pressed.connect(play.bind(n))
			cell.add_child(card)
			cell.add_child(Ui.label(caption, 13))
			grid.add_child(cell)
			n += 1
		block.add_child(grid)
		chapters.add_child(block)
	items.append(Ui.button(Texts.t("back"), show_screen.bind("title"), "Back"))
	_add(Ui.column(items))

func _playing() -> void:
	_hud = Ui.label("", 16)
	_hud.position = Vector2(22, 758)
	_hint = Ui.label("", 20)
	for label in [_hud, _hint]:
		label.add_theme_color_override("font_outline_color", Color("f1e6c6"))
		label.add_theme_constant_override("outline_size", 7)
	_hint.position = Vector2(0, 40)
	_hint.size = Vector2(1280, 30)
	_root.add_child(_hud)
	_root.add_child(_hint)

func _paused() -> void:
	_add(Ui.column([Ui.label(Texts.t("pause.title"), 34), Ui.label(Texts.t("pause.note"), 15),
		Ui.button(Texts.t("pause.resume"), resume, "Resume"),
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
			show_screen("title"), "MainMenu")]))

func resume() -> void:
	# Reanudar a media maniobra provocaría una suelta involuntaria.
	game.restart()
	show_screen("playing")

func _result() -> void:
	var last := index + 1 >= order.size()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var text := "%s · %s: %d" % [Texts.t("result.end" if last else "result.title"),
		Texts.t("hud.attempts"), save.entry(order[index]).attempts]
	row.add_child(Ui.label(text, 17))
	if not last:
		row.add_child(Ui.button(Texts.t("result.next"), func(): play(index + 1), "Next"))
	row.add_child(Ui.button(Texts.t("result.repeat"), func(): play(index, false), "Repeat"))
	row.add_child(Ui.button(Texts.t("title.pages"), show_screen.bind("pages"), "Pages"))
	for child in row.get_children():
		if child is Button:
			child.custom_minimum_size.x = 150
			child.add_theme_font_size_override("font_size", 16)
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

func _options() -> void:
	var v: Dictionary = settings.values
	var items: Array = [Ui.label(Texts.t("options.title"), 30)]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	items.append(grid)
	for slider_data in [["master", "options.master", 0.0, 1.0], ["music", "options.music", 0.0, 1.0],
			["volume", "options.volume", 0.0, 1.0], ["ambience", "options.ambience", 0.0, 1.0],
			["sensitivity", "options.sensitivity", 0.5, 2.0]]:
		var key: String = slider_data[0]
		var caption := Ui.label(Texts.t(slider_data[1]), 16)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(caption)
		var slider := HSlider.new()
		slider.name = key
		slider.min_value = slider_data[2]
		slider.max_value = slider_data[3]
		slider.step = 0.05
		slider.value = v[key]
		slider.custom_minimum_size = Vector2(320, 20)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(func(value): _change(key, value))
		grid.add_child(slider)
	for check_data in [["fullscreen", "options.fullscreen"], ["toggle_grip", "options.toggle"],
			["reduce_effects", "options.effects"], ["high_contrast", "options.contrast"], ["records", "options.records"]]:
		var key: String = check_data[0]
		var check := CheckButton.new()
		check.name = key
		check.text = Texts.t(check_data[1])
		check.button_pressed = v[key]
		check.add_theme_font_size_override("font_size", 16)
		check.toggled.connect(func(on): _change(key, on))
		items.append(check)
	for action in InputSource.REBINDABLE:
		var bind := Ui.button("%s: %s" % [Texts.t("options.bind." + action), InputSource.label(action)],
			func(): _start_rebind(action), "Bind_" + action)
		bind.add_theme_font_size_override("font_size", 16)
		items.append(bind)
	items.append(Ui.button(Texts.t("options.language"), func():
		_change("language", "en" if settings.values.language == "es" else "es")
		show_screen("options"), "Language"))
	items.append(Ui.button(Texts.t("options.defaults"), func():
		settings.reset()
		game.apply_settings()
		show_screen("options"), "Defaults"))
	items.append(Ui.button(Texts.t("back"), close_options, "Back"))
	_add(Ui.column(items))

func _change(key: String, value) -> void:
	settings.set_value(key, value)
	game.apply_settings()

func close_options() -> void:
	if _return_to == "paused" and game.id != "":
		# Los cambios visuales se aplican al reabrir la página.
		play(index)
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
	_add(Ui.column([Ui.label(Texts.t("credits.title"), 30), Ui.label(Texts.t("credits.body"), 17),
		_licence(), Ui.button(Texts.t("back"), show_screen.bind("title"), "Back")]))

## Las licencias de Godot y de las fuentes exigen incluir su texto.
func _licence() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 260)
	var all := ""
	for file in ["OFL-ShipporiMincho.txt"]:
		all += FileAccess.get_file_as_string("res://fuentes/" + file) + "\n\n"
	var text := Ui.label(all + Engine.get_license_text(), 12)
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

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		match screen:
			"playing":
				game.abandon()
				show_screen("paused")
			"paused": resume()
			"options": close_options()
			"pages", "credits": show_screen("title")
			"result": show_screen("pages")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart"):
		if screen == "playing":
			game.restart()
		elif screen == "result":
			play(index, false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and screen == "playing":
		game.abandon()
		show_screen("paused")

func _process(_delta: float) -> void:
	if _hud and game.id != "":
		var part := ""
		if not game.level.rests.is_empty():
			part = "    %s %d/%d" % [Texts.t("hud.segment"), game.sim.segment + 1, game.level.rests.size() + 1]
		_hud.text = "%s%s    %s: %d" % [Texts.pick(game.level.name), part, Texts.t("hud.attempts"),
			save.entry(order[index]).attempts]
		if game.view.journey:
			_hud.text += "    ·    " + Texts.t("hud.zoom")
		_hint.text = "" if game.view.in_intro() or game.sim.state == Sim.State.SUCCESS else Texts.pick(game.hint())
		# Si el sello queda arriba, la indicación se aparta.
		var seal: Vector2 = game.view.transform * game.sim.target
		_hint.modulate.a = 0.25 if seal.y < 100.0 and absf(seal.x - 640.0) < 420.0 else 1.0
		if game.view.in_intro():
			_hud.text = "%s    ·    %s" % [Texts.pick(game.level.name), Texts.t("hud.skip")]
