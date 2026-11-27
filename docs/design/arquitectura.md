# Arquitectura de producción (`game/`)

```text
game/
├── core/     sim, stroke, level, planner, storage        reglas y datos, sin nodos
├── view/     level_view, stroke_view, brush, composition, palette, shaders
├── audio/    audio_director, sim_audio, music_mood, datos/, recursos/
├── app/      main (navegación), game_screen (partida), input_source,
│             settings, save_game, telemetry, texts, ui, page_card
├── content/  chapters.json, texts.json, pages/*.json
├── tools/    editor, design, check, bench, resumen.py
└── tests/    test_core, test_app, solutions/
```

| Orden | Uso |
|---|---|
| `./jugar.sh` | Jugar |
| `./probar.sh` | Todas las pruebas |
| `./editor.sh [id]` | Editar o crear una página |
| `./medir.sh` | Rendimiento en la pantalla real |

## Recorridos

| Pieza | Función |
|---|---|
| `size`, `rests` en la página | Mundo mayor que la pantalla y puntos de descanso |
| `Sim.segment` | Al llegar a un descanso la gota queda quieta; el tramo empieza desde un estado fijo y repetible |
| `view/camera_rig.gd` | Encuadre; ver [cámara](camara.md) |
| `view/scenery.gd` | Escenario descrito en `scenery` y motivos en cada trazo (`motif`) |
| `view/baked_canvas.gd` | Papel y escenario pintados una vez en baldosas de 2048 px |
| `tome` en un trazo | Remate que detiene la gota |
| `tools/shots.gd` | Capturas de un recorrido |

Guardado: último descanso y lo pintado hasta él.

## Dependencias

`app` usa `view`, `audio` y `core`. De `audio`, solo `sim_audio` y `music_mood` conocen la partida. `view` y `audio` leen `core`. `core` no conoce a nadie. La vista y el sonido reaccionan a `sim.events` y al estado: no cambian reglas.

## Decisiones

| Tema | Decisión | Motivo |
|---|---|---|
| Física | Propia, 120 Hz | Repetibilidad |
| Fluidez | Interpolación en la vista | Cualquier frecuencia de pantalla |
| Contenido | Un JSON por página, validado | Editable y revisable sin tocar código |
| Repeticiones | Una solución guardada por página | Detecta cambios de física que rompan contenido |
| Planificador | Un plan de decisiones medidas desde cada contacto | Busca soluciones y mide márgenes |
| Persistencia | JSON versionado, escritura aparte, copia `.bak`, dañados apartados | Cortes y errores |
| Obras | Se guarda la trayectoria; la pintura se reconstruye | Poco espacio; se puede mejorar el arte |
| Sonido | Archivos generados fuera del juego y descritos en datos ([audio](audio.md)) | Cambiar o añadir sonidos sin tocar las mecánicas |
| Textos | Interfaz en un archivo; cada página con sus textos | Traducción |
| Entrada | Acciones reasignables; mando como puntero virtual | La simulación no distingue dispositivos |

## Flujo para crear una página

1. `./editor.sh c2-01`: dibujar trazos; F5 para probar.
2. Guardar y ejecutar `tools/design.gd -- c2-01` para proponer metas, o montar un recorrido entero con `tools/travel.gd`.
3. Añadir el identificador a `content/chapters.json`.
4. `tools/check.gd -- --write --only=c2-01` guarda la solución.
5. Jugarla y observar a otras personas.

Formato: `name`, `hint`, `mode`, `composition`, `spawn`, `target {pos, radius}`, `require {strokes, both}`, `strokes [{curve, width, dry}]`, `hazards`, `art`. La condición de victoria es alcanzar la meta; `require` es un criterio de diseño que comprueba la herramienta, **no** una regla del juego.

## Deuda y límites

- `main.gd` construye las pantallas por código; separarlas cuando crezcan.
- Las miniaturas recalculan la composición al abrir la selección.
- El trazo es una sola Bézier.
- El editor no edita ilustraciones ni textos.
- Cambiar la física obliga a regenerar soluciones y revisar páginas.
- Sin exportación ni integración continua.
