# Entrega 2: la travesía (2026-11-26)

## 0. Primeros datos del autor en la travesía

Registrados mientras se terminaba esta entrega. Una persona que conoce las mecánicas; el registro puede seguir creciendo.

### Sesión de las 22:38

| Tramo | Intentos | Superado | Disparos (Arco) | Anclajes tras recorrer | Sueltas (Corriente) |
|---|---|---|---|---|---|
| 1 | 2 | sí | 2 | 0 | 0 |
| 2 | 5 | sí | 6 | 3 | 0 |
| 3 | 7 | sí | 9 | 8 | 0 |
| 4 | 4 | sí | 2 | 2 | 1 |
| 5 | 2 | sí | 2 | 2 | 1 |

### Sesión de las 22:54

| Tramo | Intentos | Superado | Disparos (Arco) | Anclajes tras recorrer | Sueltas (Corriente) |
|---|---|---|---|---|---|
| 1 | 1 | sí | 0 | 0 | 1 |
| 2 | 6 | sí | 7 | 7 | 0 |
| 3 | 3 | no | 2 | 2 | 0 |

**Lectura:** Arco ya se usa y el autor combina (ancla después de recorrer) en casi todos los tramos. El desequilibrio puede haberse **invertido**: soltar con Corriente apenas aparece, y Corriente sirve sobre todo para colocarse. El tramo 1, pensado para Corriente, se superó en una sesión disparando. A vigilar y, probablemente, siguiente cambio de diseño.

## 1. Auditoría tras la partida del autor

| Páginas | Intentos | Anclajes |
|---|---|---|
| 1, 2, 3, 6 (solo Corriente) | 53 | Imposible |
| 4, 5 (solo Arco) | 6 | Obligatorios |
| **7 y 8 (combinadas)** | **46** | **Ninguno**; ambas superadas con Corriente |

### Causas

1. La mitad de las páginas prohibía Arco.
2. Ninguna meta estaba por encima de su salida: la gravedad bastaba.
3. Las páginas combinadas admitían soluciones de una sola mecánica.
4. El verificador no lo veía: su jugador mantenía siempre el botón en el aire y no podía saltarse trazos. Afirmaba que la página 7 exigía combinar, y era falso.
5. Anclar en movimiento no se había enseñado donde hacía falta.

Con el verificador corregido, la página 7 se resuelve con Corriente sola en 47 de 20 000 intentos al azar.

## 2. Decisiones

- Arco necesario por **altura y alcance**, sin prohibiciones: toda la travesía permite las dos.
- Un nivel largo con cuatro descansos.
- Cámara propia que no afecta a la precisión ([cámara](camara.md)).
- Remate *tome* como nueva aplicación de la tinta.
- Rollo ilustrado con trazos integrados en el paisaje.
- Controles fundamentales sin cambios.

## 3. Niveles

Nuevo: `c2-01`, *La travesía del río*. Los ocho anteriores pasan a "Estudios del pincel" sin rediseñar; 7 y 8 quedan marcados para rehacer ([auditoría](diseno-de-niveles.md)).

## 4. Verificación del recorrido

Jugador de pruebas, 30 000 intentos al azar por tramo y estilo:

| Tramo | Sin restricciones | Solo Corriente | Arco sin colocarse |
|---|---|---|---|
| 1 Corriente | 10,37 % | 15,95 % | 1,55 % |
| 2 Arco | 0,53 % | 0,00 % | 1,07 % |
| 3 Unir | 0,49 % | 0,00 % | 0,01 % |
| 4 Remate | 0,62 % | 0,00 % | 0,04 % |
| 5 Encadenar | 0,23 % | 0,00 % | 0,00 % |

- Tramo 2: Corriente **no puede** resolverlo; la meta está más alta que la salida y no hay forma de ganar energía.
- Tramos 3 a 5: la búsqueda no encontró soluciones de una sola mecánica (o casi ninguna). **No es una demostración.**
- Existe en cada tramo una solución con 12 px de tolerancia en el tiro y una ventana de tiempo de 400 ms o más (tope de la medición).
- El remate **ayuda pero no se exige**: las soluciones guardadas pueden anclar antes de llegar al nudo.

## 5. Pruebas

| Prueba | Resultado |
|---|---|
| `test_core.gd` (68 comprobaciones): contenido, validación, física, guardado, entrada, cámara, descansos, remate | Sin fallos |
| `test_app.gd` (61): juego completo, presentación, descanso guardado, nueve páginas, opciones, editor | Sin fallos |
| Gota en pantalla durante el recorrido | Margen mínimo 136 px |
| Velocidad máxima de cámara | 1107 px/s, sin saltos |
| Apertura de la travesía, **render por software** | 221 ms |
| Fotograma, **render por software** | Mediana 2,6 ms; peor 6,6 ms |

El escenario pasó de bloquear las capturas a pintarse una sola vez en textura.

## 6. Preguntas de calidad: todas pendientes de personas

| Pregunta | Qué mirar |
|---|---|
| ¿Hace falta dominar ambas? | Registros: disparos, sueltas y `positioned` por tramo |
| ¿La combinación es natural? | Anclajes involuntarios; si explican cuándo tensar |
| ¿Hay ritmo? | Intentos por descanso; dónde abandonan |
| ¿La cámara ayuda? | Mareo; si anticipan el siguiente trazo |
| ¿Parece un manuscrito? | Juicio del autor y de quien no conozca el juego |
| ¿Tiene profundidad? | Si repiten buscando otra ruta |
| ¿Entienden por qué funciona? | Que predigan el resultado antes de soltar |
| ¿Se siente comercial? | Juicio del autor |

## 7. Pendiente

- Ilustración sencilla y repetitiva, hecha por código; sin dirección de un ilustrador.
- Un solo recorrido y corto: cinco tramos de uno o dos trazos.
- Sin rutas alternativas, retos opcionales ni peligros en la travesía.
- El conjunto desciende; solo el tramo 2 sube.
- Investigación de *emakimono* y técnicas de textura sin completar.
- Sin medir en GPU; unos 60 MB de texturas para el rollo.
- Mando sin hardware; sonido sin escuchar.
- `game/levels/` y soluciones `01-` a `04-` antiguas, sin uso.
- Sin commit.
