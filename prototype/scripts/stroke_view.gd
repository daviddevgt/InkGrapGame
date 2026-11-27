extends MeshInstance2D
## Dibuja un trazo como cinta de malla generada desde la misma curva que usa la física.

const Stroke := preload("res://scripts/stroke.gd")
const INK := preload("res://shaders/ink.gdshader")
const MARGIN := 3.0

var stroke: Stroke
var _deformed := false

func setup(st: Stroke, index: int) -> void:
	stroke = st
	var mat := ShaderMaterial.new()
	mat.shader = INK
	mat.set_shader_parameter("total", st.total)
	mat.set_shader_parameter("seed", 13.7 * (index + 1))
	material = mat
	rebuild(st.points)

func set_look(art: bool, used: bool) -> void:
	material.set_shader_parameter("art", 1.0 if art else 0.0)
	material.set_shader_parameter("used", 1.0 if used else 0.0)

## Curva la cinta alrededor del punto anclado.
func deform(at: float, offset: Vector2) -> void:
	var pts: PackedVector2Array = stroke.points.duplicate()
	for k in pts.size():
		var l: float = stroke.lengths[k]
		var f: float = l / maxf(at, 0.001) if l < at else (stroke.total - l) / maxf(stroke.total - at, 0.001)
		pts[k] += offset * clampf(f, 0.0, 1.0)
	rebuild(pts)
	_deformed = true

func restore() -> void:
	if _deformed:
		rebuild(stroke.points)
		_deformed = false

func rebuild(pts: PackedVector2Array) -> void:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var n := pts.size()
	# Un par extra en cada extremo para el remate redondeado.
	for k in range(-1, n + 1):
		var i := clampi(k, 0, n - 1)
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var half: float = stroke.widths[i] * 0.5
		var wide := half + MARGIN
		var p := pts[i]
		var l: float = stroke.lengths[i]
		if k < 0:
			p -= t * wide
			l -= wide
		elif k >= n:
			p += t * wide
			l += wide
		var color := Color(stroke.dry_at(stroke.lengths[i]), stroke.load_at(stroke.lengths[i]), half / 32.0)
		for side in [-1.0, 1.0]:
			vertices.append(p + t.orthogonal() * wide * side)
			uvs.append(Vector2(l, side * wide / half))
			colors.append(color)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	mesh = out
