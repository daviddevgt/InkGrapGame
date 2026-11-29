# Iteración de dirección artística: auditoría y plan

**Estado (2026-11-27): APROBADO por el autor**, para ejecutarse completo. Los apartados 1 y 2 describen el arte **antes** de la iteración.

Material revisado: vista completa y tres encuadres de juego (tramos 1, 4 y 7) de r1-01 a r7-01. **r8-01 aún no está construido.** Capturas y huella de la geometría en `vistas/antes/` (local; las carpetas de `vistas/` no se versionan).

## 1. Por qué funciona r2

| Aspecto | Qué hace r2 (`laminas.py`) | Qué hacen los demás (`temas.py`) |
|---|---|---|
| Composición | Colocada a mano: macizo a la derecha, monte central, pared de salida, valle | Rejilla de picos y una ladera por franja de igual anchura: de ahí las bandas |
| Apoyos | Las repisas se funden con montes mayores detrás | Peñascos sueltos y palos que no nacen de nada |
| Color | Ocre, siena y cinabrio cerca; azurita y gris lejos: la temperatura separa planos | Un solo tono por tema en casi todo |
| Relato | Cascada entre las paredes, grullas que marcan altura, nido en la cima | Aves, pabellón y árboles repartidos por regla |
| Densidad | Masas grandes y vacíos amplios | Elementos pequeños repartidos por igual |

r2 también tiene un defecto: de cerca, sus masas se transparentan unas sobre otras. **r2 no se toca**, pero ese cruce no se copiará.

## 2. Problemas comunes

1. **Bandas:** r3, r4 y r6 tienen además recorridos anchos y bajos. El arte puede romper la banda con masas verticales, no cambiar la silueta del recorrido.
2. **Soportes repetidos:** el mismo peñasco colgante en r1, r3, r4 y r6; el mismo puente en r5 y r7.
3. **Palos flotantes:** el tronco de `_branch` sale en diagonal y termina en el aire (r1, r3, r4).
4. **Un mismo pabellón** en aleros y metas, a veces junto a manchas o aves (r3, r4, r6). Se confunde con algo jugable.
5. **Sin zonas reservadas:** la decoración se coloca sin mirar manchas, sellos ni trazos.
6. **Escala de juego:** muchos encuadres son casi papel en blanco y el fondo se ve borroso (lámina lejana a 0,34, ampliada casi tres veces).
7. **Dos planos:** solo hay lámina lejana y cercana; falta un primer plano reconocible.

## 3. Plan por nivel

| Nivel | Problema visual | Asset afectado | Modificación propuesta | Se conserva | Impacto esperado |
|---|---|---|---|---|---|
| r1 Alba | Árboles muy parecidos; flores como puntos; palos flotantes | `_blossom`, `_branch`, laderas | Tres tipos de ciruelo (viejo inclinado, joven, en grupo) arraigados en roca; flores de cinco toques en racimos; ramas que brotan de la ladera; rocas y hierba | Paleta verde y rosa, río, tamaño de los árboles actuales | Subir una montaña al empezar la primavera |
| r3 Garganta | Banda horizontal; cascadas como franjas rectas | montes, `waterfall`, repisas | Dos paredes de garganta que enmarcan y se cruzan en profundidad; cascadas que nacen de grietas, se quiebran en saltos y caen a pozas; roca húmeda; niebla entre planos; fondo que se estrecha | Azurita, pinos, río | Atravesar una garganta, no plataformas sobre azul |
| r4 Bambú | Cañas uniformes que forman una rejilla y compiten con los trazos | `_bamboo`, reparto | Matas de densidad distinta; joven y maduro con silueta propia; inclinación y grosor variados; hojas en racimos de pincel; bambú lejano en aguada; claros reservados alrededor de cada tramo | Verdes, montes suaves | El bambú enmarca y deja leer |
| r5 Puentes | Mismo puente colgando en el vacío | `_bridge`, apoyos | Cuatro tipos (arco, pilotes, voladizo, pasarela) con barandilla, uniones y estribos sobre roca o agua; peñascos y vegetación en los apoyos | Paleta de atardecer, río, mejor reparto vertical | Construcciones artesanales dentro del paisaje |
| r6 Faroles | Faroles como puntos; pabellones junto a manchas | `_lantern`, `eave`, niebla | Farol con tapa, costillas, cuerpo, borla y poste o cuerda; halo cálido; menos y mayores; pabellones lejos de las manchas, con aureola de papel alrededor de cada mancha; tres planos de niebla | Gris violeta, bermellón como acento | Misterio y calma sin perder lectura |
| r7 Torre de la luna | Repite los puentes de r5; halo de la luna cortado arriba | apoyos, `_moon` | Torre y galerías ancladas en un pináculo que sube hacia la luna; noche índigo en aguadas; la chimenea como grieta de la torre; faroles escasos | Índigo, luna, pilares de roca | Una ascensión nocturna con identidad propia |
| r8 Montaña interior | Sin construir | por definir | Gran macizo con vanos y grutas, nieve y pinos; cima abierta al final. **Se concretará al ver su geometría** | Tema `montana` | Cierre de la colección |

## 4. Base compartida (antes de r1)

- Constructor de macizos a partir de grupos de trazos, para que los apoyos pertenezcan a una montaña.
- Zonas reservadas: manchas, sellos, salida y alrededor de cada trazo.
- Masas opacas entre sí, sin transparencias cruzadas.
- Un archivo por nivel y piezas comunes aparte. El código y las láminas de r2 quedan intactos; `laminas.py` sin argumentos dejará de repintarlo.
- Mayor resolución partiendo la lámina cercana en mosaicos, midiendo memoria y rendimiento.

## 5. Verificación

| Comprobación | Cómo |
|---|---|
| Geometría intacta | Huella de cada página sin `plates` frente a `vistas/antes/huella.json` |
| r2 intacto | Huella de sus láminas y su página |
| Recorridos y cámara | `game/probar.sh` y soluciones guardadas |
| Lectura | Capturas antes y después, completas y a escala de juego |
| Rendimiento | Por software aquí; en la GPU real solo puede medirlo el autor |

Hoy `probar.sh` no pasa (páginas que faltaban y la composición `tinta` de r1 y r2, sin investigar). Hay que dejarlo en verde antes de dar la iteración por verificada.

Ninguna de estas comprobaciones mide si el arte gusta: eso lo decide el autor.

## 6. Resultado (2026-11-27)

Ejecutados los apartados 3 y 4 en los siete niveles. Capturas en `vistas/antes/`, `vistas/despues/` y `vistas/comparativa/`.

| Comprobación | Resultado |
|---|---|
| `probar.sh` | 267 comprobaciones, sin fallos |
| Geometría de r1 a r7 sin `plates` | Idéntica a la línea base |
| r8 | Sin línea base previa al arte; el pintor solo escribe `plates` y las pruebas recorren su solución |
| r2: página y láminas | Idénticas byte a byte |
| Uniones entre mosaicos | Sin salto medible frente a píxeles vecinos |
| Fotograma (render por software) | Medianas de 6,0 a 6,9 ms, como antes |
| Carga de página (software) | De 115–234 ms a 148–430 ms en r1–r6 |
| Memoria de textura estimada por nivel | De 33–55 MB a 44–80 MB en r1–r6 |

**Cambios en las pruebas**, para que no dependan de cómo salga un nivel generado: el remate se prueba en una sala propia; la composición `tinta` ya no exige adornos que ese estilo no dibuja; la vista previa abre la página cerrada solo durante su comprobación.

**Desviación visible:** en los siete niveles repintados se quitó el paralaje del plano lejano (`depth` 1) para evitar transparencias cruzadas. La cámara no cambia.

**Pendiente**

- La opinión del autor y partidas de personas: ninguna cifra dice si el arte gusta o se lee bien en movimiento.
- r3, r4 y r6 siguen siendo recorridos anchos y bajos; el arte lo disimula con masas verticales.
- r3, r4, r6 y r8 comparten la forma de apoyo en columna de roca; varía color, textura y vegetación más que la silueta.
- Parejas de manchas pegadas o solapadas en r4, r6 y r8: es geometría y no se ha tocado.
- De cerca, algunas aguadas pálidas aún se leen como capas superpuestas, sobre todo en r8.
- Varios encuadres de r1 siguen siendo en gran parte papel.
- La lámina cercana (escala 0,75) se amplía 1,33 veces con la cámara más cerca.
- Rendimiento sin medir en la GPU real.
