# Mecánicas: Arco y Corriente

**Estado:** las dos mecánicas están **APROBADAS** por el autor. Cómo conviven es una **PROPUESTA** implementada y sin validar con personas. Presión está **DESCARTADA**.

Parámetros y fórmulas: [fisica-y-movimiento.md](fisica-y-movimiento.md). Propiedades del trazo: [tinta-y-materiales.md](tinta-y-materiales.md).

## 1. Cómo conviven: un solo verbo (PROPUESTA)

> **Mantener** es adherirse. **Arrastrar** es tensar. **Soltar** es salir.

No hay botón de cambio de mecánica ni tipos de trazo. Sobre cualquier trazo:

```text
VUELO ──mantener y tocar──▶ CORRIENTE ──soltar──▶ VUELO (sale por la tangente)
                               │
                               └──arrastrar──▶ ARCO (anclado ahí) ──soltar──▶ VUELO (disparo)
```

La misma acción final, soltar, cierra las dos. La diferencia es lo que hizo la mano antes.

**Por qué la transición debería sentirse natural:** el jugador ya tiene el botón pulsado; basta mover el ratón. El punto donde se ancla lo decide el momento en que empieza a arrastrar, así que la habilidad de Corriente (leer y elegir el instante) alimenta a Arco. Esto hay que comprobarlo jugando.

## Combinar (definición vigente en `game/`)

Un tramo se considera combinado si se dispara con Arco **y además** se ha soltado con Corriente, o se ha recorrido el trazo más de 100 ms antes de anclarse. Anclar nada más tocar no combina.

**Por qué hace falta cada una, sin bloqueos:** Corriente no puede subir por encima de donde empieza (no añade energía): una meta más alta que el descanso exige Arco. Arco anclado donde se aterriza tiene alcance limitado: para llegar lejos hay que recorrer hasta un buen punto.

**Remate (*tome*):** un nudo de tinta al final de un trazo detiene la gota mientras se mantiene. Desde ahí se tensa sin presión de tiempo. Soltar sin tensar deja caer.

## 2. Identidad de cada una

| | Arco | Corriente |
|---|---|---|
| Frase | "Calculé el lanzamiento y acerté" | "Leí la trayectoria y solté a tiempo" |
| Control | Vector: dirección y fuerza | Instante |
| Decisiones | Dónde anclar, hacia dónde, cuánta fuerza | Dónde entrar, cuándo salir |
| Dirección de salida | Libre dentro del lado exterior del trazo | La tangente en ese punto |
| Energía | La pone el jugador, limitada por la tinta | La pone la gravedad y el impulso que traías |
| Impulso previo | **Se pierde** al anclar | **Se conserva** |
| Ventaja | Gana altura y cambia de dirección | Recorre distancia y encadena sin detenerse |
| Límite | Alcance acotado; débil en pincel seco | No puede inventar energía ni elegir cualquier dirección |
| Trazo que la favorece | Grueso y húmedo | Seco y descendente |
| Curva de dominio | Calibrar fuerza por grosor; anclar con precisión | Anticipar tangentes; conservar impulso al aterrizar |
| Momento satisfactorio | Un disparo largo que entra limpio | Una salida exacta a gran velocidad |

**Combinadas:** recorrer para llegar a un buen punto de anclaje y disparar desde ahí; o disparar para llegar paralelo al siguiente trazo y conservar velocidad.

## 3. Reglas

| Tema | Regla | Estado |
|---|---|---|
| Contacto | Solo hay adherencia con el botón mantenido | Propuesta |
| Vuelo | Sin control directo | Aprobada como experimento |
| Reutilización | No se reusa un trazo antes de tocar otro | Aprobada como experimento |
| Origen del arrastre | Donde se pulsó. El gesto es relativo: vale en cualquier parte de la pantalla | Propuesta |
| Zona muerta | Un arrastre de hasta 24 px no tensa | Propuesta |
| Anclaje | Al superar la zona muerta es definitivo en ese trazo | Propuesta |
| Cancelar | Volver a la zona muerta y soltar: la gota cae sin impulso | Propuesta |
| Lado de salida | Un disparo no atraviesa el trazo; si apunta hacia dentro, sale rasante | Propuesta |
| Tiempo al apuntar | Sin límite ni ralentización. No cuenta para los 20 s de ejecución, tampoco la espera en un remate | **Aprobada** (2026-11-27) |
| Final del trazo | En Corriente se sale por la tangente | Propuesta |
| Reinicio | Automático tras 0,45 s, o con R | Propuesta |

## 4. Control

| Controla el jugador | Controla el juego |
|---|---|
| Cuándo agarrar y soltar | Gravedad y rozamiento |
| Cuándo empezar a tensar | Recorrido sobre la curva |
| Vector del disparo | Lado de contacto y velocidad conservada |

El jugador pierde el control durante el vuelo y al soltar. Puede cancelar un anclaje (cayendo) o reiniciar.

| Información visible | Qué comunica |
|---|---|
| Anillo en la gota | Botón mantenido; más grueso si está adherida |
| Trazo curvado y gota aplastada | Está tensando |
| Semicírculo y zona muerta | Hacia dónde puede arrastrar y cuánto |
| Grosor de la línea bermellón | Velocidad de salida según la tinta |
| Mancha de contacto | Más abierta cuanto más de frente llegó |
| Rastros grises | Tres últimos intentos: contacto, anclaje, disparo y suelta |
| Línea discontinua | Cuánto faltó en el último fallo |
| Huella índigo | Último acierto |

No hay guía de trayectoria futura.

## 5. Curva de aprendizaje

| Paso | Aprende | Situación |
|---|---|---|
| 1 | Mantener y soltar | Un trazo, meta amplia |
| 2 | Leer la geometría | Curvas que cambian la tangente |
| 3 | Controlar la trayectoria | Arco con dirección y fuerza |
| 4 | Precisión al soltar | Salidas con poco margen |
| 5 | Combinar | Anclar en mitad de un recorrido |
| 6 | Ejecución avanzada | Pretensar en vuelo, rutas rápidas |
| 7 | Transferencia | Composiciones nuevas con las mismas propiedades |

**Pretensar:** si se arrastra durante el vuelo manteniendo el botón, la gota se ancla al primer contacto con la tensión ya hecha. Surge de las reglas; falta ver si es una técnica avanzada o un error frecuente.

## 6. Riesgos abiertos

1. **Arco puede dominar:** anclar permite detenerse y apuntar sin límite. Contrapesos actuales: pierde el impulso, alcance acotado y pincel seco.
2. **Anclaje involuntario:** un pulso de 24 px durante Corriente ancla la gota.
3. **Probar píxel a píxel:** la física determinista y el tiempo ilimitado lo permiten.
4. **El instante de soltar no afecta a Arco:** su momento decisivo es cuándo se ancla. Es intencionado, para separar identidades.
5. **Cambio sobre la versión que gustó:** antes la gota se sujetaba sola y se elegía el punto de agarre con otro clic. Ahora hay que mantener, y el punto es donde aterriza (o donde se empieza a arrastrar). Compararlo con `prototype-v1/`.
