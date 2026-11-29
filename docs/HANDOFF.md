# Traspaso: Ink Grap (estado a 2026-11-29)

Para el agente que continúe el proyecto. Lee esto, luego `CLAUDE.md`.

## Qué es

Videojuego 2D de plataformas de precisión sobre manuscritos japoneses y chinos, en Godot 4, para publicarse en Steam y Google Play. El jugador es una gota de tinta, dibujada como un pequeño ninja. El autor quiere un juego comercial con calidad de producción alta, no más demostraciones.

- Godot 4.7.2. Los guiones usan `$GODOT`; si no está definida, buscan el ejecutable en `~/Downloads/`
- Sin pantalla, usar `xvfb-run` (render por software)
- `GameFactory-3A` es otro repositorio, referencia opcional de solo lectura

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
| `game/` | Producción. `probar.sh` sin fallos el 2026-11-27 con los ocho recorridos (267 comprobaciones) |
| `prototype/`, `prototype-v1/` | Congelados; no modificar |
| Git | Remoto `origin` desde el 2026-11-29 (`produccion` y `main`). `vistas/` (capturas y vídeos) queda fuera del repositorio y se retiró de su historial |
| Contenido | `r1-01`..`r8-01`. Solo `r2-01` se diseñó a mano; los demás los construyó `tools/forge.gd` desde `tools/recetas/`. **No consta que nadie haya jugado los siete generados** |
| Arte de los recorridos | [Iteración aprobada](design/direccion-artistica-iteracion.md) y ejecutada. **El autor no ha visto aún el resultado** |
| Interfaz | 2026-11-28: [letra y botones pintados](../game/arte/README.md) y vista que llena la pantalla. **El autor no lo ha visto aún** |
| Arte de menús | Portada ensanchada para pantallas alargadas; el centro mantiene la composición. Las capturas locales de `vistas/para-companero/` son anteriores a la interfaz nueva |
| Protagonista | Ninja de tinta, solo visual ([diseño](design/protagonista.md)). **El autor no lo ha visto aún** |
| Animación | 2026-11-28: [revisión completa](design/animacion-informe.md) (protagonista, efectos, cámara, paisaje, transiciones) y segunda entrega de [menús y niveles](design/animacion.md) (`vistas/menus-y-niveles/`). Física intacta. **El autor no la ha visto.** Grabaciones en `vistas/animacion/` |
| Google Play | 2026-11-28: [materiales](../tienda/README.md) y AAB firmado (`com.daviddevgt.inkgrap`). Faltan correo, publicar la privacidad y probar en un teléfono. Nada subido |
| Audio | Primera entrega integrada. **El autor no la ha escuchado**. [Informe](design/audio-informe.md) |
| Rendimiento | Solo medido por software; falta `./game/medir.sh` en la GPU real |
| Mando | Solo probado con eventos simulados |
| Android | Toque, botones de pausa y zoom, "atrás" e icono; solo probado con eventos simulados. Sin franjas (comprobado en 20 : 9, 21 : 9 y 4 : 3 por software). Pendiente en un teléfono real: tamaño del personaje, botones y letra, y márgenes de cámara frontal y esquinas |

## Órdenes

```bash
./game/jugar.sh
./game/probar.sh                 # todas las pruebas (varios minutos)
./arte/produccion/efectos.py     # texturas de efectos
./arte/produccion/ambiente.py    # paisaje animado y máscaras de viento (tras cambiar un nivel)
./arte/produccion/menu.py        # máscaras de la portada y del título (tras cambiarlos)
./game/editor.sh p1-01           # editor
./game/medir.sh                  # rendimiento en pantalla real
./game/publicar.sh               # AAB firmado para Google Play (ver tienda/README.md)
# Windows (sale en game/build/windows/, ignorado por git):
# $GODOT --headless --path game --export-release Windows build/windows/InkGrap.exe
# Android, APK de depuración con controles táctiles (requiere JDK 17 y el SDK; sin probar en aparato):
# $GODOT --headless --path game --export-debug Android build/android/InkGrap.apk
./game/tools/resumen.py          # resumen de partidas
./audio/produccion/producir.py   # regenerar el audio (no editar los archivos a mano)
./audio/produccion/verificar.py  # medidas de los recursos
./arte/produccion/pintar.py      # título, portada e ilustraciones sueltas
./arte/produccion/alfabeto.py      # letra de la interfaz (unos 30 s)
./arte/produccion/interfaz.py      # botones, hojas, casillas y deslizadores
./arte/produccion/laminas.py     # láminas de los recorridos (todas menos r2-01; unos 2 min y 6 GB cada una)
./arte/produccion/laminas.py r4-01
./game/tools/forjar.sh r3-01     # construir un recorrido que no exista, en 2 núcleos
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

**Ocho recorridos (2026-11-27):** construidos según `docs/design/rediseno-niveles.md` y la indicación del autor de usar `r2-01` como modelo. No añadir más hasta que el autor los juegue.

**Regla del arte:** `r2-01` es la referencia y **no se repinta ni se modifica**. Cada otro nivel tiene su composición en `arte/produccion/nivel_rN.py`, sobre `comun.py` y `arquitectura.py`. La composición está escrita sobre las coordenadas de la geometría actual: si un recorrido cambia, hay que revisar su archivo, no basta con repintar.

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
4. ¿Se lleva `produccion` a `main`?
5. ¿Quién ilustra? ¿Se graban intérpretes y materiales reales?
8. Audio: ¿se aprueban la tradición musical y P30–P35 tras escuchar?
6. ¿Se aprueba la premisa de "la página inacabada"? (`direccion-creativa.md`)
7. ¿Se aprueban P36–P40 tras jugar los recorridos nuevos?

## Siguiente paso recomendado (propuesta, no aprobado)

1. Copia fuera del equipo de la clave de firma (`tienda/README.md`).
2. Que el autor juegue los ocho y opine del arte.
3. `tools/check.gd` sobre los recorridos generados (no se ejecutó tras construirlos).
4. Medir en la GPU real.

## Trampas conocidas

- **El jugador de pruebas (`core/planner.gd`) no demuestra nada sobre personas.** Ya dio un falso "exige combinar" porque no podía saltarse trazos (corregido). Si el autor encuentra una ruta que él niega, el equivocado es el verificador.
- Al repetir una solución dentro del juego hay que llamar antes a `game.restart()`; si no, la pulsación inicial se adelanta y diverge.
- Cambiar física o geometría invalida `tests/solutions/`: regenerar con `check.gd -- --write` y mirar capturas.
- Validar siempre los JSON: un valor fuera de rango impide abrir la página.
- El 2026-11-27 hacia las 10:03 un corte de luz dejó vacíos archivos recién escritos y borró `/tmp`. Los scripts y registros que importen no deben vivir ahí.
- La generación de recorridos satura el equipo si se lanzan varios procesos: usar `tools/forjar.sh`.
- Las cifras de margen temporal de `evaluacion.md` estaban mal (ya anotado allí).
- El 2026-11-26 a las 17:37 la máquina se reinició y dejó archivos vacíos. Hacer `sync` tras cambios grandes.
- La animación no debe escribir en la simulación: comprobar con `tools/trace.gd -- --game` y `tests/test_anim.gd`.
- No tocar `progreso.json` ni los registros del autor; las pruebas usan rutas `prueba_*`.
- Nombre: "Ink Grap" puede leerse como errata de *Grab*; pendiente de revisar.
