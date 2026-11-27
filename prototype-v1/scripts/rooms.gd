extends RefCounted
## Salas de prueba. Idénticas para las tres mecánicas.
## Descienden de izquierda a derecha: B y C solo ganan velocidad con la gravedad.

static func all() -> Array:
	return [
		{ # Sala 1: exactitud y repetibilidad
			"spawn": Vector2(130, 80),
			"strokes": [
				{"ctrl": [Vector2(80, 190), Vector2(130, 340), Vector2(260, 420), Vector2(420, 360)], "w": [10.0, 28.0, 10.0]},
				{"ctrl": [Vector2(412, 517), Vector2(492, 367), Vector2(692, 367), Vector2(772, 567)], "w": [22.0, 16.0, 8.0]},
				{"ctrl": [Vector2(784, 520), Vector2(864, 580), Vector2(974, 560), Vector2(1054, 480)], "w": [8.0, 20.0, 24.0]},
			],
			"target": Vector2(960, 640),
			"target_radius": 22.0,
			"hazards": [[Vector2(640, 250), 34.0]],
		},
		{ # Sala 2: transferencia (geometría nueva)
			"spawn": Vector2(1160, 70),
			"strokes": [
				{"ctrl": [Vector2(1210, 170), Vector2(1120, 360), Vector2(980, 360), Vector2(880, 300)], "w": [24.0, 18.0, 8.0]},
				{"ctrl": [Vector2(923, 465), Vector2(833, 325), Vector2(633, 345), Vector2(553, 545)], "w": [8.0, 14.0, 28.0]},
				{"ctrl": [Vector2(524, 529), Vector2(434, 599), Vector2(314, 569), Vector2(244, 449)], "w": [20.0, 26.0, 10.0]},
			],
			"target": Vector2(500, 720),
			"target_radius": 22.0,
			"hazards": [[Vector2(610, 270), 34.0]],
		},
	]
