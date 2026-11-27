class_name Brush
extends RefCounted
## Construye pinceladas (cinta de malla + material) a partir de una línea con grosor.

const SHADER := preload("res://view/shaders/ink.gdshader")
const MARGIN := 3.0

static func material(pigment: Color, length: float, seed_value: float, opacity := 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("pigment", pigment)
	mat.set_shader_parameter("total", maxf(length, 1.0))
	mat.set_shader_parameter("seed", seed_value)
	mat.set_shader_parameter("opacity", opacity)
	return mat

static func lengths(points: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, points.size()):
		out.append(out[i - 1] + points[i - 1].distance_to(points[i]))
	return out

## drys y loads: un valor por punto. at: longitudes acumuladas.
static func ribbon(points: PackedVector2Array, widths: PackedFloat32Array, at: PackedFloat32Array,
		drys: PackedFloat32Array, loads: PackedFloat32Array) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var n := points.size()
	# Un par extra en cada extremo para el remate redondeado.
	for k in range(-1, n + 1):
		var i := clampi(k, 0, n - 1)
		var t := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var half := maxf(widths[i] * 0.5, 0.5)
		var wide := half + MARGIN
		var p := points[i]
		var l := at[i]
		if k < 0:
			p -= t * wide
			l -= wide
		elif k >= n:
			p += t * wide
			l += wide
		var color := Color(drys[i], loads[i], half / 128.0)
		for side in [-1.0, 1.0]:
			vertices.append(p + t.orthogonal() * wide * side)
			uvs.append(Vector2(l, side * wide / half))
			colors.append(color)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh

## Pincelada libre (ilustración, huella) a partir de puntos y grosores.
static func node(points: PackedVector2Array, widths: PackedFloat32Array, pigment: Color,
		seed_value: float, dry := 0.12) -> MeshInstance2D:
	var at := lengths(points)
	var drys := PackedFloat32Array()
	var loads := PackedFloat32Array()
	for i in points.size():
		var u: float = at[i] / maxf(at[-1], 1.0)
		drys.append(dry + (1.0 - dry) * 0.55 * smoothstep(0.75, 1.0, u))
		loads.append(clampf(widths[i] / 30.0, 0.0, 1.0))
	var out := MeshInstance2D.new()
	out.mesh = ribbon(points, widths, at, drys, loads)
	out.material = material(pigment, at[-1], seed_value)
	return out
