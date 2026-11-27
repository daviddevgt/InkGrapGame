class_name BakedCanvas
extends Node2D
## Pinta una sola vez lo que no cambia (papel y escenario) en baldosas de textura.
## Un rollo largo tiene cientos de pinceladas: dibujarlas en cada fotograma es caro.

const TILE := 2048

## content: nodos en coordenadas del mundo. Pasan a ser propiedad de este nodo.
func bake(content: Array, size: Vector2) -> void:
	clear()
	var world: World2D = null
	for y in ceili(size.y / TILE):
		for x in ceili(size.x / TILE):
			var origin := Vector2(x, y) * TILE
			var extent := (size - origin).min(Vector2(TILE, TILE))
			var viewport := SubViewport.new()
			viewport.size = Vector2i(extent.ceil())
			viewport.disable_3d = true
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			# Todas las baldosas miran el mismo mundo, cada una a su región.
			if world != null:
				viewport.world_2d = world
			add_child(viewport)
			# La transformación solo puede fijarse cuando el mundo ya está asignado.
			viewport.canvas_transform = Transform2D(0.0, -origin)
			if world == null:
				world = viewport.find_world_2d()
				for node in content:
					viewport.add_child(node)
			var sprite := Sprite2D.new()
			sprite.centered = false
			sprite.position = origin
			sprite.texture = viewport.get_texture()
			add_child(sprite)

func clear() -> void:
	for child in get_children():
		child.free()
