class_name MenuCover
extends Node2D
## La portada partida en casillas: solo las que contienen algo que se mueve pasan por el
## sombreador de viento; el resto se dibuja tal cual. Las casillas no se solapan.

const CELL := Vector2(96, 80)

var texture: Texture2D
var wind: ShaderMaterial
var still := false:                    # sin viento: toda la portada en reposo
	set(value):
		if still != value:
			still = value
			_moving.material = null if value else wind
var moving_cells: Array[Rect2] = []
var still_cells: Array[Rect2] = []

var _plain := Node2D.new()
var _moving := Node2D.new()

func _init(art: Texture2D, mask: Texture2D, material_in: ShaderMaterial) -> void:
	texture = art
	wind = material_in
	_sort(mask.get_image())
	_moving.material = wind
	for layer in [_plain, _moving]:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(layer)
	_plain.draw.connect(_paint.bind(_plain, still_cells))
	_moving.draw.connect(_paint.bind(_moving, moving_cells))

## Una casilla se mueve si su máscara, con un margen, no está vacía.
func _sort(mask: Image) -> void:
	if mask.is_compressed():
		mask.decompress()
	var size := texture.get_size()
	var ratio := Vector2(mask.get_size()) / size
	var bounds := Rect2i(Vector2i.ZERO, mask.get_size())
	for y in ceili(size.y / CELL.y):
		for x in ceili(size.x / CELL.x):
			var cell := Rect2(Vector2(x, y) * CELL, CELL).intersection(Rect2(Vector2.ZERO, size))
			var area := Rect2i(Rect2(cell.position * ratio, cell.size * ratio).grow(2.0)).intersection(bounds)
			var moves := false
			for py in range(area.position.y, area.end.y):
				for px in range(area.position.x, area.end.x):
					if mask.get_pixel(px, py).r > 0.004:
						moves = true
						break
				if moves:
					break
			(moving_cells if moves else still_cells).append(cell)

func _paint(layer: Node2D, cells: Array[Rect2]) -> void:
	for cell in cells:
		layer.draw_texture_rect_region(texture, cell, cell)
