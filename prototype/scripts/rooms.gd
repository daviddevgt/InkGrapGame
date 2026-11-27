extends RefCounted
## Salas de prueba, iguales para los tres modos. Elegidas por búsqueda automática:
## cada una pone a prueba algo distinto (ver docs/design/diseno-de-niveles.md).
## "w": grosor inicio/centro/final. "dry": zonas de pincel seco (fracción de longitud).

static func all() -> Array:
	return [
		{ # Sala 1. Corriente: descenso largo
			"spawn": Vector2(130, 80),
			"strokes": [
				{"ctrl": [Vector2(67, 196), Vector2(155, 402), Vector2(295, 497), Vector2(383, 412)], "w": [10.0, 12.0, 18.0]},
				{"ctrl": [Vector2(464, 471), Vector2(546, 455), Vector2(675, 429), Vector2(757, 412)], "w": [12.0, 22.0, 25.0]},
				{"ctrl": [Vector2(798, 588), Vector2(910, 605), Vector2(1085, 632), Vector2(1197, 649)], "w": [23.0, 27.0, 21.0]},
			],
			"target": Vector2(840, 400),
			"target_radius": 22.0,
			"hazards": [[Vector2(696, 281), 34.0]],
		},
		{ # Sala 2. Arco: ganar altura o dirección
			"spawn": Vector2(130, 80),
			"strokes": [
				{"ctrl": [Vector2(77, 217), Vector2(175, 326), Vector2(328, 377), Vector2(426, 333)], "dry": [[0.5, 0.75]], "w": [14.0, 18.0, 15.0]},
				{"ctrl": [Vector2(440, 523), Vector2(523, 543), Vector2(653, 581), Vector2(736, 610)], "dry": [[0.35, 0.75]], "w": [14.0, 10.0, 10.0]},
				{"ctrl": [Vector2(949, 465), Vector2(1010, 369), Vector2(1107, 359), Vector2(1168, 443)], "w": [26.0, 9.0, 20.0]},
			],
			"target": Vector2(620, 660),
			"target_radius": 22.0,
			"hazards": [[Vector2(793, 133), 34.0]],
		},
		{ # Sala 3. Combinación
			"spawn": Vector2(130, 80),
			"strokes": [
				{"ctrl": [Vector2(96, 233), Vector2(172, 349), Vector2(290, 411), Vector2(366, 375)], "w": [11.0, 18.0, 22.0]},
				{"ctrl": [Vector2(391, 458), Vector2(506, 359), Vector2(686, 349), Vector2(801, 435)], "dry": [[0.3, 0.5]], "w": [18.0, 16.0, 21.0]},
				{"ctrl": [Vector2(937, 637), Vector2(996, 689), Vector2(1088, 598), Vector2(1147, 430)], "dry": [[0.35, 0.65]], "w": [19.0, 9.0, 11.0]},
			],
			"target": Vector2(880, 440),
			"target_radius": 22.0,
			"hazards": [[Vector2(779, 193), 34.0]],
		},
		{ # Sala 4. Transferencia
			"spawn": Vector2(1150, 80),
			"strokes": [
				{"ctrl": [Vector2(1183, 176), Vector2(1073, 355), Vector2(900, 410), Vector2(790, 300)], "dry": [[0.4, 0.7]], "w": [24.0, 28.0, 25.0]},
				{"ctrl": [Vector2(806, 409), Vector2(738, 358), Vector2(630, 376), Vector2(562, 450)], "w": [27.0, 20.0, 19.0]},
				{"ctrl": [Vector2(334, 617), Vector2(293, 707), Vector2(229, 669), Vector2(188, 531)], "w": [16.0, 23.0, 16.0]},
			],
			"target": Vector2(460, 500),
			"target_radius": 22.0,
			"hazards": [[Vector2(462, 258), 34.0]],
		},
	]
