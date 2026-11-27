class_name StrokeView
extends MeshInstance2D
## Dibuja un trazo desde la misma curva que usa la física.

var stroke: Stroke
var _deformed := false

func setup(st: Stroke, index: int, pigment := Palette.of("tinta"), opacity := 1.0) -> void:
	stroke = st
	material = Brush.material(pigment, st.total, 13.7 * (index + 1), opacity)
	rebuild(st.points)

func set_param(name: String, value: float) -> void:
	material.set_shader_parameter(name, value)

## Curva la cinta alrededor del punto indicado.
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
	var drys := PackedFloat32Array()
	var loads := PackedFloat32Array()
	for l in stroke.lengths:
		drys.append(stroke.dry_at(l))
		loads.append(stroke.load_at(l))
	mesh = Brush.ribbon(pts, stroke.widths, stroke.lengths, drys, loads)
