class_name Wash
extends CanvasLayer
## Transición entre pantallas: la nueva ya está puesta y la anterior «se retira» como
## una aguada. No retrasa nada ni intercepta la entrada.

const SHADER := preload("res://view/shaders/wash.gdshader")
const PAGE_TIME := 0.42      # al entrar o salir de una página

var _rect := ColorRect.new()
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

## Barrido de tinta al cambiar de lugar.
func page() -> void:
	_start(PAGE_TIME, Color(0.14, 0.17, 0.25, 1.0), Color(0.05, 0.05, 0.07), 1.0)

func busy() -> bool:
	return _rect.visible

func clear() -> void:
	_rect.visible = false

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
	if not _rect.visible:
		return
	# El primer fotograma tras cargar una página puede ser largo: no se salta el barrido.
	_age += minf(delta, 1.0 / 30.0)
	if _age >= _time:
		_rect.visible = false
		return
	_material.set_shader_parameter("progress", smoothstep(0.0, 1.0, _age / _time))
