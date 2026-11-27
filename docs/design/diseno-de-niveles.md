# Diseño de niveles

## Principios

1. Cada página enseña, practica o aplica **una** idea.
2. Primero un espacio seguro, después la versión exigente.
3. El fallo se entiende desde la pantalla.
4. La dificultad no se obtiene solo estrechando márgenes.
5. Cada nivel es un recorrido grande sobre pergamino, con cámara, paisaje ilustrado y descansos (**aprobado** y cumplido por las cuatro páginas).
6. Las ideas reaparecen con otra forma, para premiar transferencia.

## La travesía del río (`c2-01`, sin validar con personas)

Un recorrido de unas 4 pantallas de ancho en un mundo de 5900 × 2600, con cuatro descansos. Fallar devuelve al último descanso.

| Tramo | Paisaje | Idea | Por qué la mecánica |
|---|---|---|---|
| 1 | Cumbre | Corriente | Descenso: basta recorrer y soltar |
| 2 | Acantilado y pinos | Arco | El sello está **más alto** que la salida |
| 3 | Puente y agua | Unir | Recorrer hasta el extremo útil y disparar |
| 4 | Bambú y luna | Remate | El nudo detiene; se apunta sin prisa |
| 5 | Río y pabellón | Encadenar | Pincel seco, salto, nudo y último disparo |

La geometría se escribió a mano tramo a tramo; la posición de cada sello se eligió con `tools/design.gd`.

Falta: rutas alternativas, retos opcionales, peligros y variedad de alturas (solo el tramo 2 sube respecto a su salida; el conjunto desciende).

## Auditoría de los niveles anteriores

Con los registros del autor:

| Páginas | Qué ocurrió | Veredicto |
|---|---|---|
| 1, 2, 3, 6 | Solo permiten Corriente | Pasan a "Estudios"; útiles como ejercicios |
| 4, 5 | Solo permiten Arco | Igual |
| 7 | "Exige combinar": 41 intentos, **ningún anclaje**, superada con Corriente | **Rediseño completo**; el criterio automático estaba mal |
| 8 | 5 intentos, ningún anclaje | **Rediseño completo** |
| Todas | Ninguna meta más alta que la salida | Causa principal de que Arco no hiciera falta |

Esas páginas se sustituyeron por los recorridos descritos arriba.

## Los primeros trazos (`p1-01` a `p1-03`, sin validar con personas)

Sustituyen a los ocho Estudios, [archivados](historial/estudios/README.md). Van **antes** de la travesía.

| Recorrido | Tramo | Idea | Jugador al azar | Qué exige |
|---|---|---|---|---|
| 1. El primer trazo (solo Corriente) | 1 | Mantener y soltar | 12,6 % | — |
| | 2 | El instante cambia la dirección | 12,4 % | — |
| | 3 | Dos pinceladas seguidas | 11,1 % | Dos trazos |
| | 4 | Pincel seco y vuelo largo | 7,0 % | — |
| 2. La cuerda tensa (combinado) | 1 | Tensar para subir | 1,0 % | Arco |
| | 2 | Dónde anclar | 0,4 % | Arco |
| | 3 | Grosor | 0,3 % | Arco |
| | 4 | Nudo | 5,4 % | Arco |
| 3. El jardín de tinta (combinado) | 1 | Recorrer antes de tensar | 0,9 % | Combinar |
| | 2 | Soltar en pincel seco | 2,8 % | **Soltar** (anclando: 0,01 %) |
| | 3 | Salto al nudo | 0,25 % | Combinar |
| | 4 | Todo junto | 2,4 % | Combinar |

«Jugador al azar» es la medida de `check.gd`; **no es una medida de dificultad humana**.

«Exige Arco» significa que el jugador de pruebas no llegó solo con Corriente. No es una demostración.

### Cómo se montaron

`tools/travel.gd` recibe pinceladas relativas al sello anterior y coloca cada sello donde la física cumple lo que el tramo enseña, con ventana de 50 ms, tolerancia de 3 px, sin atajos y sin cruzar pinceladas de otros tramos. El paisaje se generó con un guion temporal según la región sonora de cada tramo. **El JSON es la fuente de verdad.**

### Límites

- Las formas se repiten, sobre todo en los recorridos 1 y 3.
- Cada tramo se parece en estructura: caer, recorrer y salir hacia la derecha; el conjunto desciende.
- El nudo (*tome*) se parece a la gota y puede confundir.
- Sin rutas alternativas ni peligros.
- Paisaje compuesto por regla, sin dirección de ilustrador.

## Criterios automáticos (propuesta)

Por tramo: válido; con solución; no se gana solo manteniendo pulsado; sin atajos; margen de 50 ms y 3 px; donde se declara combinar, ni Corriente sola ni Arco sin colocarse superan el 35 % de los aciertos de un jugador sin restricciones; y donde se declara soltar, anclando se acierta menos de un 10 % de lo que se acierta soltando.

**No son pruebas de experiencia.** Un jugador de pruebas puede no encontrar rutas que una persona sí.

## Palancas sin mecánicas nuevas

Altura relativa de los sellos, longitud de recorrido hasta el punto de disparo, carga, sequedad, remates, peligros, rutas alternativas y composición que sugiere el camino.
