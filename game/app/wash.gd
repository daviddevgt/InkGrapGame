class_name Wash
extends CanvasLayer
## Transición entre pantallas: la nueva ya está puesta y la anterior «se retira» como
## una aguada. No retrasa nada ni intercepta la entrada.

const SHADER := preload("res://view/shaders/wash.gdshader")
const PAGE_TIME := 0.42      # al entrar o salir de una página

const LEAVE_TIME := 0.3      # lo que tarda en irse la pantalla anterior

var _rect := ColorRect.new()
var _old := TextureRect.new()
var _old_age := 0.0
var _material := ShaderMaterial.new()
var _age := 0.0
var _time := 0.0

func _init() -> void:
	layer = 5
	_material.shader = SHADER
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)
	_old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_old.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_old.visible = false
	add_child(_old)

## Barrido de tinta al cambiar de lugar.
func page() -> void:
	_start(PAGE_TIME, Color(0.14, 0.17, 0.25, 1.0), Color(0.05, 0.05, 0.07), 1.0)

## La pantalla anterior, tal como se veía, se desvanece y se aleja sobre la nueva.
## Devuelve false si no hay imagen que mostrar.
func leave() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return false
	_old.texture = ImageTexture.create_from_image(image)
	_old.size = get_viewport().get_visible_rect().size
	_old.pivot_offset = _old.size * 0.5
	_old.modulate.a = 1.0
	_old.scale = Vector2.ONE
	_old.visible = true
	_old_age = 0.0
	return true

func busy() -> bool:
	return _rect.visible or _old.visible

func clear() -> void:
	_rect.visible = false
	_old.visible = false
	_old.texture = null

func _start(time: float, tone: Color, rim: Color, grain: float) -> void:
	_age = 0.0
	_time = time
	_material.set_shader_parameter("tone", tone)
	_material.set_shader_parameter("rim", rim)
	_material.set_shader_parameter("grain", grain)
	_material.set_shader_parameter("progress", 0.0)
	_material.set_shader_parameter("size", get_viewport().get_visible_rect().size)
	_rect.visible = true

func _process(delta: float) -> void:
	if _old.visible:
		_old_age += minf(delta, 1.0 / 30.0)
		var k := _old_age / LEAVE_TIME
		if k >= 1.0:
			_old.visible = false
			_old.texture = null
		else:
			_old.modulate.a = 1.0 - smoothstep(0.0, 1.0, k)
			_old.scale = Vector2.ONE * (1.0 + 0.025 * Motion.ease_out(k))
	if not _rect.visible:
		return
	# El primer fotograma tras cargar una página puede ser largo: no se salta el barrido.
	_age += minf(delta, 1.0 / 30.0)
	if _age >= _time:
		_rect.visible = false
		return
	_material.set_shader_parameter("progress", smoothstep(0.0, 1.0, _age / _time))
