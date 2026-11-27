# Traspaso: Ink Grap (estado a 2026-11-26, 22:56)

Para el agente que continúe el proyecto. Lee esto, luego `CLAUDE.md`.

## Qué es

Videojuego 2D de plataformas de precisión sobre manuscritos japoneses y chinos, en Godot 4, para publicarse en Steam. El jugador es una gota de tinta. El autor quiere un juego comercial con calidad de producción alta, no más demostraciones.

- Proyecto: `~/SideProjects/InkGrap`
- Godot: `~/Downloads/Godot_v4.7.2-stable_linux.x86_64`
- El terminal del agente no tiene pantalla; usar `xvfb-run` (render por software)
- `~/SideProjects/GameFactory-3A` es otro repositorio, solo referencia de lectura

## Cómo trabaja el autor

- Escribe en español; la documentación va en español.
- Da encargos largos y delega decisiones: quiere cambios reales en el juego y un informe al final.
- Juega las versiones y su experiencia manda sobre cualquier métrica.
- Pide separar lo aprobado de las hipótesis y no inventar resultados.
- **Sin commits ni publicaciones sin autorización expresa.** Autorizó los dos primeros y, el 2026-11-27, guardar el trabajo acumulado; no es un permiso permanente.

## Historia en breve

1. Pitch y fase de diseño (commits `6eabda1`, `3fa152d`).
2. Prototipo con tres mecánicas (Arco, Corriente, Presión). Aprobadas **Arco** y **Corriente**; **Presión descartada**.
3. Base de producción en `game/`, vertical slice de 8 páginas.
4. El autor jugó y señaló: Arco casi no se usa, niveles pequeños, cámara fija, estética abstracta.
5. Entrega 2: *La travesía del río* (nivel largo, descansos, cámara, rollo ilustrado, remate *tome*).

## Estado real

| Área | Estado |
|---|---|
| `game/` | Producción. `probar.sh` sin fallos al último commit |
| `prototype/`, `prototype-v1/` | Congelados; no modificar |
| Git | Todo guardado en la rama `produccion` (autorizado el 2026-11-27); `main` conserva solo el diseño inicial. Sin remoto |
| Contenido | `p1-01`..`p1-03` (4 tramos cada uno) y `c2-01` (travesía, 5). **Nadie ha jugado los tres nuevos.** Estudios archivados en `design/historial/estudios/` |
| Arte | Generado por código; provisional |
| Audio | Primera entrega integrada (música adaptativa, efectos, ambientes). **El autor no la ha escuchado**. [Informe](design/audio-informe.md) |
| Rendimiento | Solo medido por software; falta `./game/medir.sh` en la GPU real |
| Mando | Solo probado con eventos simulados |

## Órdenes

```bash
./game/jugar.sh
./game/probar.sh                 # todas las pruebas (varios minutos)
./game/editor.sh p1-01           # editor
./game/medir.sh                  # rendimiento en pantalla real
./game/tools/resumen.py          # resumen de partidas
./audio/produccion/producir.py   # regenerar el audio (no editar los archivos a mano)
./audio/produccion/verificar.py  # medidas de los recursos
```

Desde `game/`, con `$GODOT`:

```bash
$GODOT --headless --path . -s tools/check.gd -- --only=c2-01 --n=15000 --write   # ~10-15 min
$GODOT --headless --path . -s tools/design.gd -- ID --segment=k                  # proponer metas
xvfb-run -a $GODOT --path . --rendering-driver opengl3 -s tools/shots.gd -- c2-01 CARPETA
```

Registros de partidas: `~/.local/share/godot/app_userdata/Ink Grap/registros/` (JSONL; incluye entradas y eventos).

## Diseño vigente

- Un verbo: **mantener** agarra, **arrastrar** tensa (Arco), **soltar** sale (Corriente).
- Corriente no añade energía: no puede subir por encima de donde empieza.
- Arco pierde el impulso previo; potencia según grosor (carga) y sequedad.
- Descansos: detienen la gota; reintento y guardado parten de ellos.
- La entrada se mide en píxeles de pantalla: la cámara no altera la precisión.
- **Aprobado e implementado:** todos los niveles son grandes y con pergamino.
- Niveles en JSON (`game/content/pages/`). **El JSON es la fuente de verdad**; los guiones temporales que generaron `c2-01` no se conservan.

Detalle: `docs/design/arquitectura.md`, `mecanicas.md`, `camara.md`, `diseno-de-niveles.md`, `decisiones.md`, `entrega-2.md`.

## Lo último que sabemos de las personas

El autor es el único que ha jugado. En `c2-01` (33 registros):

- Completó la travesía usando sobre todo Arco, anclando tras recorrer.
- **Casi no suelta con Corriente** (2 sueltas frente a 21 disparos en la sesión completa). El desequilibrio puede haberse invertido.
- En una sesión superó el tramo 1, pensado para Corriente, solo con Arco.
- Puede haber jugado más después: revisar los registros antes de decidir.

## Preguntas sin responder

1. ¿La cámara ayudó a anticipar o estorbó?
2. ¿El recorrido parece un manuscrito y tiene ritmo?
3. ¿Se aprueban saltos largos que solo se logren conservando la velocidad de Corriente?
4. ¿Se lleva `produccion` a `main`? ¿Se configura un remoto de respaldo?
5. ¿Quién ilustra? ¿Se graban intérpretes y materiales reales?
8. Audio: ¿se aprueban la tradición musical y P30–P35 tras escuchar?
6. ¿Se aprueba la premisa de "la página inacabada"? (`direccion-creativa.md`)
7. ¿Se aprueban P36–P40 tras jugar los recorridos nuevos?

## Siguiente paso recomendado (propuesta, no aprobado)

1. Hacer una copia fuera del equipo (no hay remoto).
2. Recoger la impresión del autor y releer los registros.
3. Devolver utilidad a **soltar con Corriente**: metas fuera del alcance de Arco que exijan velocidad acumulada. El disparo máximo es 1040 px/s; comprobar si un recorrido puede superarlo con los valores actuales, porque quizá haga falta ajustar la física y justificarlo.
4. Después: rutas alternativas, peligros y altura en la travesía; arte dirigido.

## Trampas conocidas

- **El jugador de pruebas (`core/planner.gd`) no demuestra nada sobre personas.** Ya dio un falso "exige combinar" porque no podía saltarse trazos (corregido). Si el autor encuentra una ruta que él niega, el equivocado es el verificador.
- Al repetir una solución dentro del juego hay que llamar antes a `game.restart()`; si no, la pulsación inicial se adelanta y diverge.
- Cambiar física o geometría invalida `tests/solutions/`: regenerar con `check.gd -- --write` y mirar capturas.
- Validar siempre los JSON: un valor fuera de rango impide abrir la página.
- Las cifras de margen temporal de `evaluacion.md` estaban mal (ya anotado allí).
- El 2026-11-26 a las 17:37 la máquina se reinició y dejó archivos vacíos. Hacer `sync` tras cambios grandes.
- No tocar `progreso.json` ni los registros del autor; las pruebas usan rutas `prueba_*`.
- Quedan sin uso `game/levels/` y `game/tests/solutions/0*.json`; un control de seguridad bloqueó borrarlos y el borrado quedó en manos del autor.
- Nombre: "Ink Grap" puede leerse como errata de *Grab*; pendiente de revisar.
