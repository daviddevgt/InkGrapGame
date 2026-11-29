# Animación

**Estado: implementada el 2026-11-28 a petición del autor, pendiente de que la vea y la juegue.** Las cifras y decisiones son revisables. Nada de aquí cambia física, geometría, colisiones, controles ni condiciones de victoria.

Comparaciones y grabaciones: `vistas/animacion/` (locales, fuera del repositorio). Informe: [animacion-informe.md](animacion-informe.md).

## Reglas

1. **La presentación solo lee.** Nada en `view/` escribe en la simulación. Lo comprueban `tests/test_anim.gd` y `tools/trace.gd --game`.
2. **Sin esperas.** Ninguna animación retrasa la entrada ni alarga los tiempos de la partida. La anticipación de un disparo es la propia postura de apuntado.
3. **Igual a cualquier refresco.** Muelles con solución exacta o paso fijo de 1/120 s; efectos calculados desde su nacimiento; azar con semilla.
4. **Lo jugable manda.** El ambiente va detrás de trazos, manchas y sellos. Los efectos duran poco. La cámara no se sacude al apuntar.
5. **Cada movimiento dice algo:** fuerza, dirección, contacto o estado.
6. **«Reducir efectos»** quita ambiente, partículas, sacudidas, gestos, desfases, transiciones y copias de velocidad. El alto contraste quita el ambiente.

## Piezas

| Archivo | Función |
|---|---|
| `view/motion.gd` | Muelles, curvas y ruido repetible |
| `view/hero_view.gd` | Protagonista: posturas, deformación, mirada, cintas |
| `view/ink_fx.gd` | Hasta 220 partículas de tinta reutilizadas |
| `view/ambient.gd` | Vida del paisaje, solo lo visible |
| `view/level_view.gd` | Reparte los sucesos: estela, sellos, sacudidas |
| `view/camera_rig.gd` | Anticipación suavizada, zoom con inercia, impacto |
| `app/wash.gd`, `view/shaders/wash.gdshader` | Transiciones entre pantallas |
| `content/ambiente.json`, `arte/viento/` | Qué se mueve en cada página (los genera `arte/produccion/ambiente.py`) |
| `view/wind.gd`, `view/shaders/wind.gdshader` | Viento sobre la pintura |
| `arte/efectos/` | Texturas (`arte/produccion/efectos.py`) |

## Protagonista

| Momento | Qué se ve |
|---|---|
| Reposo | Respiración de dos ritmos, parpadeos desiguales (a veces dobles), miradas al sello, a los lados y al puntero cercano; cada 3–6 s un gesto: saltito, sacudida, suspiro, vistazo atrás o golpe de cintas |
| Apuntado | Se inclina y mira hacia la salida; se comprime en la dirección del tirón; cejas, párpados, cintas tensas, motas de tinta que acuden y temblor por encima del 70 % |
| Salida de arco | Estirón, copias que se quedan atrás, salpicadura desde el arco y desfase de un instante desde la postura tensada; todo proporcional a la velocidad real |
| Corriente | Estirada según la tangente y aplastada contra el trazo, inclinada hacia donde acelera, silueta que late y hierve más deprisa, salpicaduras por distancia recorrida |
| Vuelo | Estirada al subir y al caer, recogida y redonda en la cima, ojos muy abiertos en caída rápida, trazos de velocidad |
| Antes del contacto | Si se mantiene pulsado y va a tocar en 0,13 s, se alarga y mira hacia la superficie |
| Contacto | Fuerza de 0 a 1 según la velocidad contra el trazo: aplastamiento con la base apoyada, cerrar los ojos, salpicadura y, si es fuerte, sacudida. El trazo no se mueve |
| Llegada a un sello | Se desliza hasta el centro, se comprime, ojos felices; el sello se estampa con rebote y suelta un aro |
| Derrota | Gesto de dolor y se deshace; contra una mancha, la mancha la arrastra dentro |
| Reaparición | Las gotas vuelven al centro y la silueta rebota |
| Victoria | Dos saltos, se recoge en el sello y se funde antes de que se estampe |

Fuerza del golpe: `(v·√(1−a²)·0,8 + v·0,2 − 90) / 640`, acotada a 0–1; `v` es la velocidad y `a` la alineación que ya registra la simulación.

La física no tiene **rebote** ni suelo: la gota se agarra o atraviesa. «Rebote» es solo la recuperación elástica del cuerpo y del trazo.

## Cámara

La anticipación usa una velocidad suavizada (rápida al arrancar, lenta al frenar) y mira algo más abajo en las caídas. El zoom arranca y frena. Sacudidas de 5 px como máximo y 0,34 s, con un acercamiento de hasta 1,6 %, solo en golpes fuertes, salidas de más del 60 % de fuerza, derrota contra mancha, descanso y sello final. No cambia la medida del puntero ([cámara](camara.md)).

## Paisaje

Dos capas, ambas detrás de lo jugable:

- **Viento sobre la pintura** (`view/shaders/wind.gdshader`): desplaza unos píxeles las partes ya pintadas de cada lámina según su máscara (`arte/viento/`), con oleadas que recorren el paisaje. Los archivos de las láminas no cambian y nada se mueve bajo trazos, sellos ni manchas.
- **Lo que pasa por encima** (`view/ambient.gd`): partículas, agua, bruma, luces y aves.

| Recorrido | Pintura que se mueve | Encima |
|---|---|---|
| r1 La ladera del alba | Ciruelos, hierba, aguas, aves | Pétalos a ráfagas, polen, bruma |
| r2 El acantilado de las grullas | Pinos, hierba, cascada, río, grullas pintadas | Grullas en vuelo, rocío, plumas, bruma |
| r3 La garganta de seda | Cascadas, pozas, pinos, aves | Hilos de agua, vapor, motas |
| r4 El bosque de bambú | Cañas y hojas, hierba | Hojas a ráfagas, motas, claros de luz |
| r5 El puente de las nueve vueltas | Sauces, cuerdas colgantes, pinos, hierba, agua, aves | Hojas, claros de atardecer, bandada, bruma |
| r6 Los faroles de la niebla | Faroles que oscilan, pinos, agua | Luz que late, luciérnagas, velos |
| r7 La torre de la luna | Faroles, nubes, pinos, aves | Luna, estrellas, motas, bruma |
| r8 La montaña interior | Pinos, agua, aves | Nieve en dos distancias, grutas, niebla fría |

Al cambiar la composición de un nivel hay que volver a ejecutar `arte/produccion/ambiente.py`.

## Menús

| Pieza | Qué hace |
|---|---|
| `app/menu_scene.gd` | Portada: copas del pino, bambú, hierba, agua, barca y aves se mecen (`portada_viento.png`); desplazamiento según la distancia de 7 px como máximo; bruma, grullas ocasionales y ondas |
| `app/title_art.gd` | El título se escribe en el orden de sus pinceladas, salpica y el sello cae encima; luego el sello respira cada 7 s |
| `app/ink_button.gd` | La hoja se extiende al entrar; una pincelada bermellón cruza el botón elegido |
| `app/ui.gd` | Entradas escalonadas, hoja que se asienta, salpicadura al pulsar |
| `app/wash.gd` | Entre menús la pantalla anterior se desvanece; al entrar o salir de una página, barrido de tinta |
| `app/page_card.gd`, `main.gd` | La página elegida se levanta y se subraya; un sello firma el resultado |

No hay pantalla de derrota: un fallo reintenta al momento.

Las posiciones de las piezas de la portada están repetidas en `arte/produccion/menu.py`; si cambia `portada.py`, actualizarlas.

## Órdenes

```bash
./arte/produccion/efectos.py      # texturas de efectos (2 s)
./arte/produccion/ambiente.py     # paisaje animado y máscaras de viento (1 min)
./arte/produccion/menu.py         # máscaras de la portada y orden del título (2 min)
$GODOT --headless --path . -s tests/test_anim.gd
xvfb-run -a $GODOT --path . --rendering-driver opengl3 -s tools/trace.gd -- --game
$GODOT --path . --write-movie SALIDA.avi --fixed-fps 60 -s tools/anim_demo.gd
xvfb-run -a $GODOT --path . --rendering-driver opengl3 -s tools/anim_bench.gd
xvfb-run -a $GODOT --path . --rendering-driver opengl3 -s tools/ambient_shots.gd -- CARPETA
$GODOT --path . --write-movie SALIDA.avi --fixed-fps 60 -s tools/menu_demo.gd
```
