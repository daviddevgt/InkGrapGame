class_name Wind
extends RefCounted
## Material que mueve partes de una ilustración (view/shaders/wind.gdshader) y la misma
## cuenta en GDScript para lo que debe acompañarla, como la luz de un farol.

const SHADER := preload("res://view/shaders/wind.gdshader")

## mask: textura; area: región del mundo que cubre; plate: región de la ilustración.
static func material(mask: Texture2D, area: Rect2, plate: Rect2, depth: Texture2D = null) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("wind_mask", mask)
	mat.set_shader_parameter("mask_origin", area.position)
	mat.set_shader_parameter("mask_size", area.size)
	mat.set_shader_parameter("plate_origin", plate.position)
	mat.set_shader_parameter("plate_size", plate.size)
	if depth != null:
		mat.set_shader_parameter("depth_map", depth)
	return mat

## Oleada de viento en un punto, de 0 a 1. Igual que en el sombreador.
static func gust(p: Vector2, time: float) -> float:
	var a := sin(time * 0.41 - p.x * 0.0017 + p.y * 0.0006)
	var b := sin(time * 0.27 - p.x * 0.0009 + 2.1)
	return smoothstep(-0.35, 0.95, a * 0.6 + b * 0.4)

## Balanceo de un farol (clase 5 del sombreador). phase de 0 a 1.
static func lantern(p: Vector2, time: float, phase: float) -> Vector2:
	var ph := phase * 6.2832
	var s := sin(time * 1.35 + ph) * (0.7 + 0.5 * gust(p, time)) + sin(time * 0.52 + ph * 2.3) * 0.35
	return Vector2(s * 5.5, -absf(s) * 0.7)
