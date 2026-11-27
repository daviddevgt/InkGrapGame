# Entrega 1 de producción: auditoría, vertical slice e informe (2026-11-26)

> **Corrección (2026-11-26):** el criterio "la página 7 exige combinar" era **falso**. El jugador de pruebas mantenía siempre el botón en el aire y no veía soluciones que saltan trazos. El autor la superó solo con Corriente. La herramienta se corrigió; ver [entrega-2.md](entrega-2.md).

## 1. Diagnóstico de preparación

**Se puede producir sobre `game/`.** No está listo para publicar ni demostrado con personas.

| Sistema | Estado | Comentario |
|---|---|---|
| Reglas y física | Base de producción | Deterministas en un equipo y versión |
| Formato y validación de páginas | Base de producción | Rechaza datos dañados con explicación |
| Guardado y opciones | Base de producción | Copia anterior, archivos dañados apartados |
| Menús y flujo | Primera versión | Título, páginas, pausa, resultado, opciones, créditos |
| Herramientas | Primera versión | Diseño de metas, comprobación, editor, medición |
| Material visual | Primera versión | Papel, pincel, composición; sin artista |
| Ilustraciones | **Provisional** | Pinceladas definidas por coordenadas; sustituir por dirección artística real |
| Audio | **Provisional** | Sintetizado; nadie lo ha escuchado |
| Capítulo | **Sin validar** | Ocho páginas comprobadas por programa, ninguna por personas |
| Mando | Experimental | Probado solo con eventos simulados |
| Compilación y exportación | Falta | Sin plantillas ni integración continua |

### Auditoría de transición

| Hallazgo | Acción |
|---|---|
| Una página mal formada provocaba errores de ejecución y se aceptaba | Validación reescrita; 24 casos dañados rechazados |
| Una entrada extraña en el guardado rompía el registro | Cada entrada se sanea; hay copia anterior |
| Sin telemetría en `game/` | Registro local, desactivable |
| Flujo, pausa y progreso en un solo script | Separados en navegación y partida |
| Simulación duplicada entre `prototype/` y `game/` | Aceptado: el prototipo queda congelado |
| `game/levels/` y `game/tests/solutions/0*.json` ya no se usan | **Pendiente de borrar por el autor** |
| Todo el trabajo reciente sin commit ni copia remota | **Pendiente de autorización** |

## 2. Riesgos y decisiones, por prioridad

| # | Riesgo | Qué lo resuelve |
|---|---|---|
| 1 | Pérdida de trabajo (ya hubo un reinicio con daños) | Commit y copia remota |
| 2 | El gesto combinado confunde o ancla sin querer | Páginas 7 y 8 con personas |
| 3 | La tinta no se percibe como mecánica | Páginas 5 y 6 con personas |
| 4 | El capítulo no enseña o la curva falla | Sesiones sin explicación verbal |
| 5 | La huella no resulta bella ni personal | Juicio del autor sobre las páginas 3, 6 y 8 |
| 6 | Sin ilustrador ni diseño sonoro | Decidir quién |
| 7 | Rendimiento y latencia desconocidos | `game/medir.sh` en pantalla real |
| 8 | Arco domina: anclar sin límite de tiempo | Registros del capítulo |
| 9 | Determinismo entre equipos | Comparar repeticiones en Windows |
| 10 | Nombre con posible lectura errónea | Revisión antes de la tienda |

Decisiones que **dependen de las pruebas**: gesto de anclar, zona muerta de 24 px, vuelo sin control, no reutilizar el último trazo, tiempo ilimitado al apuntar, valores de carga y sequedad, premisa de la página inacabada.

## 3. Pruebas ejecutadas

| Comprobación | Resultado |
|---|---|
| `game/probar.sh`: núcleo (contenido, validación, física, guardado, entrada, composición, sonido, textos) | Sin fallos |
| `game/probar.sh`: juego completo con entrada simulada, las ocho páginas, opciones, persistencia, registro y editor | Sin fallos |
| `tools/check.gd`: criterios por página | 8 de 8 |
| Carga de reglas por página | Peor caso 0,4 ms |
| Apertura de página con dibujo, **render por software** | 7–22 ms |
| Fotograma, **render por software** | Mediana 4,4–6,1 ms; peor 9,7 ms |

| Página | Aciertos al azar | Ventana de la mejor solución | Tolerancia del tirón |
|---|---|---|---|
| 1 | 8,88 % | 117 ms | — |
| 2 | 7,42 % | 158 ms | — |
| 3 | 2,97 % | 67 ms | — |
| 4 | 1,97 % | — | 12 px |
| 5 | 0,95 % | — | 12 px |
| 6 | 4,15 % | 67 ms | — |
| 7 | 4,75 % | 383 ms | 12 px |
| 8 | 3,15 % | 367 ms | — |

### Qué no demuestran

- El azar no mide dificultad ni aprendizaje.
- El margen es el de **una** solución encontrada, no el de todas.
- 7 de 8 soluciones dejan de servir con tinta uniforme: la tinta cambia la física. Es una prueba débil, porque casi cualquier cambio rompe una repetición, y no dice nada de lo que percibe una persona.
- El render por software no representa una GPU.
- Las capturas se revisaron a ojo; nadie ha visto el juego en movimiento ni oído el sonido.

### Pruebas manuales pendientes

| Qué | Se supera si (hipótesis) |
|---|---|
| Capítulo entero sin explicaciones, 3 o más personas | Llegan al final; ninguna se atasca sin entender por qué |
| Páginas 1–2 | Entienden mantener y soltar en menos de 2 minutos |
| Páginas 4–5 | Eligen el trazo grueso a propósito |
| Página 6 | Notan que lo seco corre |
| Páginas 7–8 | Combinan a propósito; pocos anclajes involuntarios |
| Sonido | Distinguen anclar, disparar y soltar sin mirar |
| Control | Ratón en pantalla real sin retardo molesto; mando utilizable |
| Obra | El autor quiere conservar o repetir alguna |

Registros: `game/tools/resumen.py`.

## 4. Limitaciones conocidas

- Cada página enseña, practica **o** aplica; no todas hacen las tres cosas por separado. Introducen: 1, 4, 5, 6. Practican: 2, 3. Aplican: 7, 8.
- La ruta de las páginas 7 y 8 no necesita el tercer trazo.
- Peligros solo en las páginas 7 y 8.
- Se puede alternar sin fin entre dos trazos.
- En el menú no hay música; solo hay volumen de efectos.
- Fuente tipográfica por defecto.
- Las opciones cambiadas desde la pausa reabren la página.
- Los créditos no incluyen avisos de terceros más allá de la licencia principal de Godot.
