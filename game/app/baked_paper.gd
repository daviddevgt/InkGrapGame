class_name BakedPaper
extends Node
## El papel de los menús, pintado una sola vez. Su sombreador es caro (ruido en cada
## píxel) y la imagen no cambia: se guarda en una textura y solo se rehace al cambiar el
## tamaño de la pantalla.

const SHADER := preload("res://view/shaders/paper.gdshader")

var sheet := ColorRect.new()          # lo que se pinta, en píxeles reales
var picture := TextureRect.new()      # lo que se ve, en medidas de la vista
var _viewport := SubViewport.new()
var _material := ShaderMaterial.new()

func _init() -> void:
	_material.shader = SHADER
	sheet.material = _material
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_viewport.add_child(sheet)
	add_child(_viewport)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

## view: tamaño en medidas del juego; pixels: tamaño real en pantalla.
func fit(view: Vector2, pixels: Vector2) -> void:
	var real := Vector2i(pixels.max(Vector2.ONE).ceil())
	_viewport.size = real
	sheet.size = Vector2(real)
	_material.set_shader_parameter("size", view)
	picture.texture = _viewport.get_texture()
	picture.size = view
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
