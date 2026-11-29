# Arquitectura de producción (`game/`)

```text
game/
├── core/     sim, stroke, level, planner, storage        reglas y datos, sin nodos
├── view/     level_view, stroke_view, brush, composition, palette, shaders
├── audio/    audio_director, sim_audio, music_mood, datos/, recursos/
├── arte/     ilustraciones pintadas (se generan en ../arte/produccion/)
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
| `view/hero_view.gd` | Dibujo y animación del protagonista; solo lee la simulación ([diseño](protagonista.md)) |
| `view/motion.gd`, `ink_fx.gd`, `ambient.gd`, `app/wash.gd` | Muelles, efectos de tinta, vida del paisaje y transiciones ([animación](animacion.md)) |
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
| Fluidez | Interpolación en la vista; animación con muelles exactos o paso fijo | Cualquier frecuencia de pantalla |
| Contenido | Un JSON por página, validado | Editable y revisable sin tocar código |
| Repeticiones | Una solución guardada por página | Detecta cambios de física que rompan contenido |
| Planificador | Un plan de decisiones medidas desde cada contacto | Busca soluciones y mide márgenes |
| Persistencia | JSON versionado, escritura aparte, copia `.bak`, dañados apartados | Cortes y errores |
| Obras | Se guarda la trayectoria; la pintura se reconstruye | Poco espacio; se puede mejorar el arte |
| Sonido | Archivos generados fuera del juego y descritos en datos ([audio](audio.md)) | Cambiar o añadir sonidos sin tocar las mecánicas |
| Textos | Interfaz en un archivo; cada página con sus textos | Traducción |
| Entrada | Acciones reasignables; mando como puntero virtual; en táctil, el puntero es el dedo y los botones en pantalla no agarran | La simulación no distingue dispositivos |
| Pantalla | La vista mide al menos 1280 × 800 y crece por el lado que sobre (`expand`). La cámara y los menús usan el tamaño real; 1280 × 800 es solo la composición de referencia. En móvil se respeta la zona segura | Llenar cualquier pantalla sin deformar ni cambiar la física |

## Flujo para crear una página

1. `./editor.sh c2-01`: dibujar trazos; F5 para probar.
2. Guardar y ejecutar `tools/design.gd -- c2-01` para proponer metas, o montar un recorrido entero con `tools/travel.gd`.
3. Añadir el identificador a `content/chapters.json`.
4. `tools/check.gd -- --write --only=c2-01` guarda la solución.
5. Jugarla y observar a otras personas.

Formato: `name`, `hint`, `mode`, `composition`, `spawn`, `target {pos, radius}`, `require {strokes, both}`, `strokes [{curve, width, dry}]`, `hazards`, `art`. La condición de victoria es alcanzar la meta; `require` es un criterio de diseño que comprueba la herramienta, **no** una regla del juego.

## Rediseño de niveles

| Pieza | Función |
|---|---|
| `core/search.gd` | Búsqueda guiada contacto a contacto y holgura de cada decisión |
| `tools/verify.gd`, `tools/probe.gd` | Examen por tramo: ruta propuesta, márgenes y búsqueda sin cada capacidad |
| `verify` en la página | `busqueda`: `check.gd` usa la búsqueda en lugar del azar |
| `require.own`, `require.force`, `require.ride` | Trazos del tramo; hay que medir la fuerza; hay que recorrer antes de anclar |
| `views` | Cámara por tramo ([cámara](camara.md)) |
| `plates` | Láminas de `arte/laminas/`, recortadas al manuscrito; `depth` < 1 da paralaje (solo lo usa `r2-01`; las demás van a 1 para que los planos no se transparenten) |

```bash
# Un proceso por tramo y después unir las soluciones
for k in 0 1 2 3 4 5 6 7; do $GODOT --headless --path . -s tools/probe.gd -- r2-01 --segment=$k --plays=14000 --out=/tmp/sol & done; wait
$GODOT --headless --path . -s tools/probe.gd -- r2-01 --join=/tmp/sol
```

Que la búsqueda no encuentre una ruta es un indicio, no una demostración.

## Deuda y límites

- `main.gd` construye las pantallas por código; separarlas cuando crezcan.
- Las miniaturas recalculan la composición al abrir la selección.
- El trazo es una sola Bézier.
- El editor no edita ilustraciones ni textos.
- Cambiar la física obliga a regenerar soluciones y revisar páginas.
- Sin exportación ni integración continua.
