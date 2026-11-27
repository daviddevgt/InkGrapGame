# Tinta y materiales

**Regla (PROPUESTA): lo que se ve es lo que ocurre.** Cada propiedad física tiene una forma visible, y dibujo y simulación leen el mismo dato. Una imperfección sin efecto no debe parecer que lo tiene.

## Propiedades activas

| Propiedad | Se ve como | En Corriente | En Arco | Decisión del jugador |
|---|---|---|---|---|
| **Carga** (grosor) | Ancho y densidad del pigmento | Frena más | Dispara más fuerte | Dónde anclar y cuánto tirar |
| **Sequedad** (pincel seco) | Hebras separadas con papel visible | Casi no frena | Pierde hasta el 65 % de fuerza | Correr o disparar |

Las dos tiran en sentidos opuestos: lo que favorece a Arco perjudica a Corriente. Ningún trazo obliga a usar una; solo la favorece.

## Remate *tome* (añadido en la travesía)

| Se ve como | Efecto | Decisión |
|---|---|---|
| Nudo redondo con punto claro y aro, al final del trazo | Detiene la gota | Llegar a él y elegir el disparo con calma, en vez de acertar un instante |

Se introduce en el tramo 4 y se reutiliza en el 5. Pendiente de comprobar si se reconoce antes de tocarlo.

## Las propiedades pedidas, en `game/`

| Propiedad | Física | Respuesta visual o sonora | Decisión |
|---|---|---|---|
| Grosor | Sí: carga | Ancho; sonido del disparo | Activa |
| Pincel seco y cobertura | Sí: sequedad (son el mismo dato) | Hebras y huecos; raspado | Activa |
| Curvatura | Sí, a través de la pendiente y la tangente | — | Activa, sin variable propia |
| Densidad del pigmento | No añade: depende de la carga | Bordes más oscuros en lo cargado | Solo visual, redundante a propósito |
| Dirección de la pincelada | No | La página se "escribe" al abrirse, en orden y sentido | Visual: sugiere el recorrido. Física en reserva: no se leería durante el juego |
| Bordes irregulares | No | ±1,5 px | Estética sin engañar a la colisión |
| Diferencias entre trazos | Resultan de grosor y sequedad | — | Sin tipos de trazo |

La demostración jugable son las páginas 5 (carga) y 6 (sequedad). Pendiente de comprobar con personas.

## Propiedades en reserva

| Propiedad | Posible efecto | Por qué espera |
|---|---|---|
| Remates *tome*, *hane*, *harai* | Frenar, desviar o suavizar la salida | Muy propios de la caligrafía; añaden otra regla. Primer candidato |
| Sentido de la pincelada | Comportamiento distinto a favor o en contra | Difícil de leer |
| Concentración de pigmento | Más agarre | Se confunde con la carga |
| Tinta húmeda que se seca | Estado que cambia en el tiempo | Complica la repetibilidad |
| Curvatura como esfuerzo | Desprenderse en curvas cerradas | Pertenecía a Presión |
| Bordes irregulares | Ninguno: son estéticos | Se limitan a ±1,5 px para no mentir sobre la colisión |

## Prueba del reemplazo

Con **G** los trazos conservan la forma y pasan a grosor uniforme sin zonas secas. Aciertos de un jugador al azar (20 000 intentos por caso):

| Sala | Modo | Con tinta | Genérico |
|---|---|---|---|
| 1 | Corriente | 4,88 % | 7,34 % |
| 2 | Arco | 2,57 % | 1,37 % |
| 3 | Combinado | 4,68 % | 2,96 % |
| 4 | Combinado | 3,49 % | 2,46 % |

La tinta **cambia el resultado de la simulación**. Esto no demuestra que una persona lo perciba ni que aporte decisiones. Además, las salas se eligieron con la tinta puesta, así que quitarla parte con desventaja. La prueba válida es jugada: si el jugador no cambia lo que hace entre ambas versiones, la tinta no aporta lo suficiente.

## Representación en Godot 4 (implementada como prueba técnica)

| Efecto | Técnica | Archivo |
|---|---|---|
| Trazo dinámico | Malla en cinta generada desde la curva; se deforma al tensar | `scripts/stroke_view.gd` |
| Borde orgánico | Ruido sobre la distancia al borde | `shaders/ink.gdshader` |
| Pincel seco | Ruido alargado; intensidad igual a la sequedad física | `shaders/ink.gdshader` |
| Pigmento | Variación de tono según carga y ruido | `shaders/ink.gdshader` |
| Remates | Extremos redondeados que coinciden con la colisión | ambos |
| Modo gris | Las zonas secas se ven como rayas | `V` en el juego |

Sin imágenes: todo se calcula al ejecutar.

**Pendiente:** extremos que pierden tinta, huecos finos en zonas húmedas, rendimiento en GPU real, aspecto en curvas muy cerradas y legibilidad para personas con baja visión.
