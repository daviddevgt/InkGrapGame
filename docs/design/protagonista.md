# Protagonista: ninja de tinta

**Estado: implementado el 2026-11-27 a petición del autor, pendiente de que lo vea y lo juegue.** Las decisiones de diseño son revisables. Hoja de referencia: se genera con `tools/hero_sheet.gd`.

La física no cambia: el jugador sigue siendo el círculo de `Sim.RADIUS` (9 px). El ninja es solo su dibujo.

## Concepto

Un espíritu de tinta nacido de un pincel: cuerpo redondo e irregular, capucha integrada en la mancha, rostro pequeño, máscara de tela y bandana. Sin armas ni armadura.

La imagen de referencia mencionada en el encargo no llegó con él; el diseño parte solo del texto.

## Piezas

| Pieza | Archivo en `game/arte/ninja/` | Color | Función visual |
|---|---|---|---|
| Reserva de papel | `halo` | papel claro | Separa al personaje de la tinta oscura |
| Cuerpo y capucha | `cuerpo_0..2` | carbón y gris azulado | Tres contornos que se alternan: tinta viva |
| Rostro | `rostro` | beige cálido | La franja clara que se reconoce de lejos |
| Ojos | `ojos_abiertos`, `foco`, `cerrados`, `feliz`, `dolor` | carbón | Expresión y mirada |
| Máscara | `mascara` | gris azulado | Tapa la parte baja del rostro |
| Fajín | `fajin` | oliva y oro apagado | Detalle secundario |
| Bandana | `bandana` | bermellón | Acento principal |
| Cintas | `cinta` (dos), `bufanda` (una) | bermellón y azul pálido | Movimiento |
| Estela | `estela` | tinta | Disparo y trazos de tensión |

Se pintan con `./arte/produccion/ninja.py` sobre el taller propio (pocos segundos). Las importaciones llevan mipmaps.

## Reglas de lectura

- Centro del lienzo = centro físico. 100 px de textura = 9 px de juego.
- El borde del cuerpo queda en el radio de colisión (mediana 1,01 R en la mitad inferior). Cerdas sueltas, nudos y punta de la capucha sobresalen hasta 1,6 R; las cintas, algo más. Nada de eso colisiona.
- Las cintas son cortas y, al tensar, se apartan de la línea de puntería.
- El rostro recibe la mitad de la deformación que el cuerpo.
- Mira a izquierda o derecha; nunca se pone boca abajo.

El bermellón también señala la meta. En el personaje ocupa poca superficie y se mueve; falta comprobar con personas que no compita con los sellos.

## Estados

Desde el 2026-11-28 las posturas, la deformación, la mirada y las cintas están descritas en [animacion.md](animacion.md#protagonista).

## Código

`view/hero_view.gd` (`HeroView`) es un nodo de `LevelView`, entre la capa de ayudas y la montura del rollo. Lee `Sim` y no escribe en ella. Se quitó `LevelView._draw_drop`; los aros de agarre y espera se conservan con los mismos radios.

| Herramienta | Uso |
|---|---|
| `tools/hero_sheet.gd -- ARCHIVO.png` | Hoja de referencia dibujada por el juego |
| `tools/hero_motion.gd -- ID CARPETA [TRAMOS]` | Fotogramas del personaje durante la solución guardada |
