class_name TitleArt
extends TextureRect
## El título pintado. Al entrar se escribe trazo a trazo, salpica, y el sello cae
## encima; después solo el sello respira de vez en cuando. El dibujo no cambia.

const SHADER := preload("res://view/shaders/title.gdshader")
const ORDER: Texture2D = preload("res://arte/titulo_orden.png")
const WRITE := 1.7           # primera vez
const AGAIN := 0.7           # al volver al menú
const STAMP := 0.34          # lo que tarda en caer el sello
const BEAT := 7.0            # cada cuánto late el sello
const SPARKS := [0, 3, 8, 12, 16]   # trazos al final de los cuales salpica

signal spattered(at: Vector2, power: float)
signal stamped(at: Vector2, radius: float)

var progress := 2.0
var _duration := 0.0
var _age := 0.0
var _idle := 0.0
var _next := 0
var _sealed := true
var _info := {}
var _material := ShaderMaterial.new()
var _shown := []             # lo último enviado al sombreador

func _init() -> void:
	texture = preload("res://arte/titulo.png")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = SHADER
	_material.set_shader_parameter("order", ORDER)
	material = _material
	_info = MenuScene.info().get("titulo", {})
	if _info.has("sello"):
		_material.set_shader_parameter("seal_centre",
			Vector2(_info.sello[0], _info.sello[1]) / texture.get_size())

## El sello pintado del título, suelto: para firmar un logro.
static func seal() -> Texture2D:
	var out := AtlasTexture.new()
	out.atlas = preload("res://arte/titulo.png")
	var info: Dictionary = MenuScene.info().get("titulo", {})
	if info.has("sello"):
		var half: float = info.sello[2]
		out.region = Rect2(info.sello[0] - half, info.sello[1] - half, half * 2.0, half * 2.0)
	return out

## full: escritura completa; si no, una pasada rápida y sin salpicar.
func play(full: bool) -> void:
	_duration = WRITE if full else AGAIN
	_age = 0.0
	_idle = 0.0
	_next = 0 if full else SPARKS.size()
	_sealed = false
	progress = 0.0
	_apply(0.0, 1.0, 0.0)

func writing() -> bool:
	return not _sealed

func _apply(alpha: float, scale_to: float, glow: float) -> void:
	var now := [progress, alpha, scale_to, glow]
	if now == _shown:
		return
	_shown = now
	_material.set_shader_parameter("progress", progress)
	_material.set_shader_parameter("seal_alpha", alpha)
	_material.set_shader_parameter("seal_scale", scale_to)
	_material.set_shader_parameter("seal_glow", glow)

func _process(delta: float) -> void:
	var step := minf(delta, 1.0 / 30.0)
	if _duration <= 0.0:
		# Escrito: el sello respira apenas, de tarde en tarde.
		_idle += step
		var beat := Motion.pulse(fposmod(_idle, BEAT) - (BEAT - 1.1), 0.35, 0.75)
		if Ui.calm:
			beat = 0.0
		_apply(1.0, 1.0 + 0.045 * beat, 0.7 * beat)
		return
	_age += step
	var k := clampf(_age / _duration, 0.0, 1.0)
	# El pincel arranca decidido y remata despacio.
	progress = 1.05 * (k * k * (3.0 - 2.0 * k) * 0.5 + k * 0.5)
	var strokes: Array = _info.get("trazos", [])
	while _next < SPARKS.size() and SPARKS[_next] < strokes.size() and progress >= strokes[SPARKS[_next]][2]:
		var s: Array = strokes[SPARKS[_next]]
		spattered.emit(global_position + Vector2(s[0], s[1]), 0.35)
		_next += 1
	var t := (_age - _duration) / STAMP
	if t < 0.0:
		_apply(0.0, 1.14, 0.0)
		return
	if not _sealed and t >= 0.45:
		_sealed = true
		if _info.has("sello"):
			stamped.emit(global_position + Vector2(_info.sello[0], _info.sello[1]), _info.sello[2])
	# Cae acelerando, golpea y se asienta.
	var fall := clampf(t / 0.45, 0.0, 1.0)
	var after := maxf(t - 0.45, 0.0) * STAMP
	var size_now := lerpf(1.14, 1.0, fall * fall) - 0.07 * sin(after * 28.0) * exp(-after * 12.0)
	progress = 2.0
	_apply(clampf(fall * 1.6, 0.0, 1.0), size_now, 0.0)
	if t >= 1.4:
		_duration = 0.0
		_sealed = true
