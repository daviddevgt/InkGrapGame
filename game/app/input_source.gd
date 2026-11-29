class_name InputSource
extends Node
## Traduce ratón, teclado y mando a la entrada de la simulación (agarre, puntero).
## Las acciones se declaran aquí para poder reasignarlas.

## Códigos: "m:botón" ratón, "k:tecla", "j:botón" mando, "a:eje" gatillo.
const ACTIONS := {
	"grip": ["m:1", "k:32", "j:0", "a:5"],
	"restart": ["k:82", "j:3"],
	"pause": ["k:4194305", "j:6"],
	"zoom_out": ["m:5", "k:45", "k:4194435", "j:9"],   # rueda abajo, -, - numérico, LB
	"zoom_in": ["m:4", "k:43", "k:61", "k:4194437", "j:10"],   # rueda arriba, +, =, + numérico, RB
}
const REBINDABLE := ["grip", "restart"]
const PAD_BASE := Vector2(640, 400)   # origen virtual del puntero con mando
const PAD_DEAD := 0.12

var toggle := false
var sensitivity := 1.0
var using_pad := false
var shields: Array = []      # botones en pantalla: pulsar sobre ellos no agarra
var touch := false           # el puntero es el dedo, no el ratón del sistema

var _latch := false
var _toggled := false
var _was_held := false
var _held_before := false
var _anchor := Vector2.INF
var _down := false
var _shielded := false       # la pulsación en curso empezó sobre un botón
var _pointer := Vector2.ZERO  # último toque o clic, en coordenadas de la vista
var _press_at := Vector2.INF  # dónde empezó la pulsación; INF si no fue con puntero

func _ready() -> void:
	Input.use_accumulated_input = false

## overrides: acción -> código propio, que sustituye a los de teclado y ratón.
static func register(overrides := {}) -> void:
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.5)
		var codes: Array = ACTIONS[action]
		var own = overrides.get(action)
		if action in REBINDABLE and own is String and decode(own) != null:
			var pad_own: bool = own.begins_with("j:") or own.begins_with("a:")
			codes = codes.filter(func(c): return (c.begins_with("j:") or c.begins_with("a:")) != pad_own)
			codes.append(own)
		for code in codes:
			InputMap.action_add_event(action, decode(code))

static func decode(code: String) -> InputEvent:
	var parts := code.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	var n := parts[1].to_int()
	match parts[0]:
		"m":
			var e := InputEventMouseButton.new()
			e.button_index = n
			# Cualquier ratón, incluido el que Godot emula a partir del toque.
			e.device = -1
			return e
		"k":
			var e := InputEventKey.new()
			e.keycode = n
			return e
		"j":
			var e := InputEventJoypadButton.new()
			e.button_index = n
			return e
		"a":
			var e := InputEventJoypadMotion.new()
			e.axis = n
			e.axis_value = 1.0
			return e
	return null

static func encode(e: InputEvent) -> String:
	if e is InputEventMouseButton and e.pressed:
		return "m:%d" % e.button_index
	if e is InputEventKey and e.pressed and not e.echo and e.keycode != KEY_ESCAPE:
		return "k:%d" % e.keycode
	if e is InputEventJoypadButton and e.pressed and e.button_index != JOY_BUTTON_START:
		return "j:%d" % e.button_index
	if e is InputEventJoypadMotion and e.axis_value > 0.7 and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return "a:%d" % e.axis
	return ""

static func label(action: String) -> String:
	var names := PackedStringArray()
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			names.append(OS.get_keycode_string(e.keycode))
		elif e is InputEventMouseButton:
			names.append("Mouse %d" % e.button_index)
	return " / ".join(names)

func reset() -> void:
	_latch = false
	_toggled = false
	_was_held = false
	_held_before = false
	_anchor = Vector2.INF
	_down = false
	_shielded = false

func _on_shield(at: Vector2) -> bool:
	for control in shields:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(at):
			return true
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		using_pad = true
	elif event is InputEventMouse or event is InputEventKey:
		using_pad = false
	if event is InputEventMouse:
		_pointer = event.position
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_press_at = event.position
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		_press_at = Vector2.INF

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("grip") and not event is InputEventJoypadMotion:
		_latch = true # no perder pulsaciones más cortas que un paso

## [agarre, puntero]. El motor entrega la entrada una vez por fotograma.
func sample(canvas: CanvasItem) -> Array:
	var pressed := Input.is_action_pressed("grip") or _latch
	if pressed and not _down:
		_shielded = _on_shield(_press_at)
	_down = pressed
	if _shielded:
		pressed = false
		_latch = false
	var raw: Vector2
	if using_pad:
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if stick.length() < PAD_DEAD:
			stick = Vector2.ZERO
		raw = PAD_BASE + stick.limit_length(1.0) * Sim.MAX_PULL
	elif touch:
		raw = canvas.get_canvas_transform().affine_inverse() * _pointer
	else:
		raw = canvas.get_global_mouse_position()
	return process(pressed, raw)

## Separado para poder probarlo sin dispositivos.
func process(pressed: bool, raw: Vector2) -> Array:
	_latch = false
	var held := pressed
	if toggle:
		if pressed and not _was_held:
			_toggled = not _toggled
		held = _toggled
	_was_held = pressed
	if held and not _held_before:
		_anchor = raw
	_held_before = held
	# La sensibilidad escala el arrastre desde donde se pulsó, también al soltar.
	var point := raw if using_pad or _anchor == Vector2.INF else _anchor + (raw - _anchor) * sensitivity
	return [held, point]
