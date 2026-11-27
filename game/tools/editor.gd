extends Node2D
## Editor de páginas. ./editor.sh [id]   (un id nuevo crea la página)
## Edita el JSON directamente, usa la vista real y permite jugar y comprobar sin salir.

const HELP := """ARRASTRAR  puntos del trazo elegido, inicio, meta y peligros      clic: elegir trazo
Q / A  grosor +/-  (en el tercio bajo el ratón)     D  poner o quitar zona seca bajo el ratón
N  trazo nuevo     H  peligro nuevo     Supr  borrar peligro bajo el ratón, o trazo elegido
Z / X  radio de la meta     M  modo     J / L  trazos exigidos     K  exigir combinar
Ctrl+S  guardar    Ctrl+Z  deshacer    Re/Av Pág  cambiar de página
F5  jugar / editar     C  comprobar el tramo     1-9  elegir tramo     F1  ocultar ayuda
rueda: acercar o alejar     botón derecho o central: desplazar     Inicio: ver toda la página"""

var id := ""
var data := {}
var selected := 0
var segment := 0
var playing := false
var dirty := false
var message := ""
var directory := "res://content/pages"

var sim := Sim.new()
var view := LevelView.new()
var _overlay := Node2D.new()
var _info := Label.new()
var _undo: Array = []
var _drag: Array = []        # referencia al punto arrastrado
var _show_help := true

func _ready() -> void:
	add_child(view)
	add_child(_overlay)
	_overlay.draw.connect(_draw_overlay)
	var layer := CanvasLayer.new()
	add_child(layer)
	_info.position = Vector2(12, 8)
	_info.add_theme_font_size_override("font_size", 14)
	_info.add_theme_color_override("font_color", Color("171717"))
	_info.add_theme_color_override("font_outline_color", Color("f3ead0"))
	_info.add_theme_constant_override("outline_size", 6)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_info)
	InputSource.register()
	view.reduce_effects = true
	view.manual = true
	var args := OS.get_cmdline_user_args()
	if id == "":
		id = args[0] if not args.is_empty() else (Level.order()[0] as String)
	open(id)

static func blank() -> Dictionary:
	return {"name": {"es": "Página nueva", "en": "New page"}, "hint": {"es": "", "en": ""},
		"mode": "combinado", "composition": "tinta", "spawn": [200, 90],
		"target": {"pos": [900, 500], "radius": 30}, "require": {"strokes": 1, "both": false},
		"strokes": [{"curve": [[120, 260], [220, 440], [400, 440], [520, 330]], "width": [14, 20, 14]}],
		"hazards": [], "art": []}

func path_of(page: String) -> String:
	return "%s/%s.json" % [directory, page]

func open(page: String) -> void:
	id = page
	selected = 0
	_undo.clear()
	dirty = false
	if FileAccess.file_exists(path_of(id)):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path_of(id)))
		if parsed is Dictionary and not Level.parse(parsed).has("errors"):
			data = parsed
			message = "Abierta"
		else:
			message = "El archivo tiene errores; se abre una página en blanco SIN sobrescribirlo"
			data = blank()
			id = page + "-nueva"
	else:
		data = blank()
		message = "Página nueva. Añádela a content/chapters.json para jugarla"
	segment = 0
	rebuild()
	frame_all()

func frame_all() -> void:
	view.camera.zoom = view.camera.overview_zoom()
	view.camera.center = sim.size * 0.5

func rebuild() -> void:
	var level := Level.parse(data)
	if level.has("errors"):
		message = "; ".join(level.errors)
	else:
		var center := view.camera.center
		var zoom := view.camera.zoom
		sim.setup(level.mode, level)
		sim.start_segment(segment)
		segment = sim.segment
		view.setup(sim, level)
		view.camera.center = center
		view.camera.zoom = zoom
	selected = clampi(selected, 0, data.strokes.size() - 1)
	queue_redraw()

## Aplica un cambio; si deja la página inválida, lo revierte.
func change(action: Callable) -> bool:
	var before := data.duplicate(true)
	action.call()
	var level := Level.parse(data)
	if level.has("errors"):
		message = "Cambio rechazado: " + "; ".join(level.errors)
		data = before
		rebuild()
		return false
	_undo.append(before)
	if _undo.size() > 100:
		_undo.pop_front()
	dirty = true
	message = ""
	rebuild()
	return true

func undo() -> void:
	if not _undo.is_empty():
		data = _undo.pop_back()
		dirty = true
		rebuild()

func save_page() -> bool:
	if Level.parse(data).has("errors"):
		return false
	var temp := path_of(id) + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		message = "No se puede escribir"
		return false
	file.store_string(JSON.stringify(data, " ", false))
	file.close()
	var ok := DirAccess.rename_absolute(temp, path_of(id)) == OK
	dirty = not ok
	message = "Guardada" if ok else "No se pudo guardar"
	return ok

func _handles() -> Array:
	var out: Array = [data.spawn, data.target.pos]
	for r in data.get("rests", []):
		out.append(r.pos)
	for h in data.hazards:
		out.append(h.pos)
	out.append_array(data.strokes[selected].curve)
	return out

func _stroke_under(p: Vector2) -> Array:
	var best: Array = []
	var distance := 30.0
	for i in sim.strokes.size():
		var hit: Array = sim.strokes[i].closest(p)
		if hit[0] < distance:
			distance = hit[0]
			best = [i, hit[1] / sim.strokes[i].total]
	return best

func add_stroke(at: Vector2) -> bool:
	var x := clampf(at.x, 130, sim.size.x - 130)
	var y := clampf(at.y, 80, sim.size.y - 100)
	var ok := change(func(): data.strokes.append({"curve": [[x - 110, y], [x - 40, y + 70], [x + 40, y + 70], [x + 110, y]], "width": [14, 20, 14]}))
	if ok:
		selected = data.strokes.size() - 1
	return ok

func check_page() -> String:
	var level := Level.parse(data)
	var r := Planner.analyse(level, 2500, 20, 1, segment)
	return ("Tramo %d: " % (segment + 1)) + "azar %.2f%% · %s · margen %s ms / %s px%s" % [r.rate,
		"tiene solución" if not r.best.is_empty() else "SIN solución válida",
		"-" if r.best.is_empty() or r.ms >= 1000 else "%.0f" % r.ms,
		"-" if r.best.is_empty() or r.px >= 40 else "%.0f" % r.px,
		" · SE GANA SIN DECIDIR" if r.passive else ""]

func _unhandled_input(event: InputEvent) -> void:
	var mouse := view.to_local(get_global_mouse_position())
	if not playing:
		_navigate(event)
	if event is InputEventKey and event.pressed:
		_key(event, mouse)
		return
	if playing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = []
		if event.pressed:
			for h in _handles():
				if mouse.distance_to(Vector2(h[0], h[1])) < 14.0 / view.camera.zoom:
					_undo.append(data.duplicate(true))
					_drag = h
					return
			var under := _stroke_under(mouse)
			if not under.is_empty():
				selected = under[0]
	elif event is InputEventMouseMotion and not _drag.is_empty():
		var p := mouse.clamp(Vector2(4, 4), sim.size - Vector2(4, 4)).round()
		_drag[0] = p.x
		_drag[1] = p.y
		dirty = true
		rebuild()

func _navigate(event: InputEvent) -> void:
	var cam := view.camera
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		cam.zoom = clampf(cam.zoom * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89), 0.1, 2.0)
	elif event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
		cam.center -= event.relative / cam.zoom
	elif event is InputEventKey and event.pressed and event.keycode == KEY_HOME:
		frame_all()

func _key(event: InputEventKey, mouse: Vector2) -> void:
	if event.keycode == KEY_F5:
		playing = not playing
		view.reduce_effects = not playing
		view.manual = not playing
		rebuild()
		if playing:
			view.camera.snap(sim.pos, sim.target)
		else:
			frame_all()
		return
	if not playing and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		segment = event.keycode - KEY_1
		rebuild()
		message = "Tramo %d" % (segment + 1)
		return
	if playing:
		if event.keycode == KEY_R:
			sim.reset()
			view.restart()
		return
	var under := _stroke_under(mouse)
	match event.keycode:
		KEY_S:
			if event.ctrl_pressed: save_page()
		KEY_Z:
			if event.ctrl_pressed: undo()
			else: change(func(): data.target.radius -= 2)
		KEY_X:
			change(func(): data.target.radius += 2)
		KEY_Q, KEY_A:
			if not under.is_empty():
				var third := clampi(int(under[1] * 3.0), 0, 2)
				selected = under[0]
				change(func(): data.strokes[selected].width[third] += 2 if event.keycode == KEY_Q else -2)
		KEY_D:
			if not under.is_empty():
				selected = under[0]
				var u: float = under[1]
				change(func():
					var zones: Array = data.strokes[selected].get("dry", [])
					var kept: Array = zones.filter(func(z): return u < z[0] or u > z[1])
					if kept.size() == zones.size():
						kept.append([snappedf(maxf(u - 0.15, 0.0), 0.01), snappedf(minf(u + 0.15, 1.0), 0.01)])
					data.strokes[selected]["dry"] = kept)
		KEY_N:
			add_stroke(mouse)
		KEY_H:
			change(func(): data.hazards.append({"pos": [roundi(mouse.x), roundi(mouse.y)], "radius": 34}))
		KEY_DELETE:
			var hit: Array = data.hazards.filter(func(h): return mouse.distance_to(Vector2(h.pos[0], h.pos[1])) < h.radius)
			if not hit.is_empty():
				change(func(): data.hazards.erase(hit[0]))
			else:
				change(func(): data.strokes.remove_at(selected))
		KEY_M:
			var modes := Level.MODES.keys()
			change(func(): data.mode = modes[(modes.find(data.mode) + 1) % modes.size()])
		KEY_J, KEY_L:
			change(func():
				var r: Dictionary = data.get("require", {})
				r["strokes"] = r.get("strokes", 1) + (1 if event.keycode == KEY_L else -1)
				data["require"] = r)
		KEY_K:
			change(func():
				var r: Dictionary = data.get("require", {})
				r["both"] = not r.get("both", false)
				data["require"] = r)
		KEY_C:
			message = check_page()
		KEY_F1:
			_show_help = not _show_help
		KEY_PAGEUP, KEY_PAGEDOWN:
			var order := Level.order()
			if dirty:
				message = "Hay cambios sin guardar (Ctrl+S, o Ctrl+Z para deshacerlos)"
			elif not order.is_empty():
				open(order[posmod(order.find(id) + (1 if event.keycode == KEY_PAGEDOWN else -1), order.size())])

func _physics_process(_delta: float) -> void:
	if not playing:
		return
	if sim.is_over():
		sim.reset()
		view.restart()
		return
	var held := Input.is_action_pressed("grip")
	view.holding = held
	view.pointer = get_global_mouse_position()
	sim.step(held, view.pointer)
	view.advance()
	segment = sim.segment

func _process(_delta: float) -> void:
	var require: Dictionary = data.get("require", {})
	_info.text = "%s%s   modo %s   trazos exigidos %d%s   %s\n%s" % [id, " *" if dirty else "", data.mode,
		require.get("strokes", 1), "   exige combinar" if require.get("both", false) else "",
		message, HELP if _show_help and not playing else ""]
	_info.position = Vector2(12, 792.0 - _info.get_minimum_size().y)
	_overlay.transform = view.transform
	_overlay.queue_redraw()

func _draw_overlay() -> void:
	if playing:
		return
	var curve: Array = data.strokes[selected].curve
	var points := PackedVector2Array(curve.map(func(p): return Vector2(p[0], p[1])))
	_overlay.draw_polyline(points, Color("2f4a6b"), 1.0, true)
	for h in _handles():
		_overlay.draw_arc(Vector2(h[0], h[1]), 9.0 / view.camera.zoom, 0, TAU, 20, Color("b8402f"), 2.0 / view.camera.zoom, true)
