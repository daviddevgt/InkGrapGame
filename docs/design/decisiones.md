# Decisiones

## Tomadas

| Fecha | Decisión | Origen |
|---|---|---|
| 2026-11-26 | PC, Godot 4, 2D puro | Pitch |
| 2026-11-26 | Una sola mecánica central de interacción con trazos | Pitch |
| 2026-11-26 | Vertical slice con cinco desafíos | Pitch |
| 2026-11-26 | Proyecto en dos etapas: diseño, y desarrollo a producción | Autor |
| 2026-11-26 | El proyecto vive en su propia carpeta, separado de GameFactory-3A | Autor |
| 2026-11-26 | Etapa 1 con cinco fases, en el orden del plan. Primero se valida la mecánica | Autor |
| 2026-11-26 | Prototipo desechable, sin preocuparse por la arquitectura definitiva | Autor |
| 2026-11-26 | Legibilidad: reinicio rápido, comportamiento consistente y revisión de intentos anteriores | Autor |
| 2026-11-26 | La fase 1.5 prueba el prototipo con una representación visual cercana a la dirección artística final | Autor |
| 2026-11-26 | Los umbrales numéricos son hipótesis hasta tener resultados de pruebas | Autor |
| 2026-11-26 | La prioridad es la precisión: maniobra exacta, comprensible y repetible por aprendizaje | Autor |
| 2026-11-26 | No se elige aún la interacción. Se comparan hipótesis, sin asumir que son las únicas | Autor |
| 2026-11-26 | La interacción con los trazos debe justificar el juego: no un gancho convencional con estética de tinta | Autor |
| 2026-11-26 | Sin implementación definitiva ni sistemas fuera del alcance del prototipo | Autor |
| 2026-11-26 | Fase 1.1 cerrada. Se prototipan las tres hipótesis con la misma oportunidad | Autor |
| 2026-11-26 | El pitch es una primera visión y puede modificarse si aparece una mecánica mejor | Autor |
| 2026-11-26 | Experimental: vuelo sin control directo entre trazos | Autor |
| 2026-11-26 | Experimental: no se reutiliza un trazo antes de tocar otro | Autor |
| 2026-11-26 | Aprobadas la definición de precisión y la prueba del reemplazo | Autor |
| 2026-11-26 | Mismo escenario, objetivos y condiciones para las tres | Autor |
| 2026-11-26 | En H-C se investiga cómo representar la presión | Autor |
| 2026-11-26 | No se elige mecánica hasta completar la comparación de las tres. Sin commit del prototipo mientras tanto | Autor |
| 2026-11-26 | La fase 1.4 no se adelanta: primero la mecánica debe merecer su identidad artística | Autor |
| 2026-11-26 | Hipótesis importante: la huella del jugador forma parte de la obra y su precisión transforma la página | Autor |
| 2026-11-26 | Pendiente de validar: papel cálido de pergamino japonés y tinta con efecto de pincel seco, idealmente ligada a la física. Sin cambiar el prototipo | Autor |
| 2026-11-26 | Referencia artística: manuscritos japoneses y chinos con ilustraciones, no solo tinta negra. Amplía el pitch; pendiente de validar | Autor |
| 2026-11-26 | **Arco y Corriente aprobadas. Presión descartada** | Autor |
| 2026-11-26 | Objetivo de producto: juego comercial para Steam; el prototipo sigue siendo una herramienta | Autor |
| 2026-11-26 | La paleta se amplía con pigmentos tradicionales | Autor |
| 2026-11-26 | Empezar a construir el juego comercial, tras una evaluación honesta; si falta algo fundamental, terminarlo antes | Autor |
| 2026-11-26 | **Inicio de producción del juego comercial.** Las pruebas con personas continúan sin detener el desarrollo; las decisiones que dependan de ellas siguen abiertas | Autor |
| 2026-11-26 | Entrega por vertical slice con capítulo introductorio, tinta como material, audio, editor y tres páginas de prueba de la premisa | Autor |

## Entrega 1 de producción (por delegación, revisables)

| # | Decisión | Razón |
|---|---|---|
| P15 | Ocho páginas: introducir, practicar y aplicar, con `mode` por página | Enseña un verbo cada vez |
| P16 | No añadir propiedades físicas nuevas todavía | Faltan datos sobre las dos actuales |
| P17 | La dirección de la pincelada es respuesta visual al abrir la página | Aporta lectura sin otra regla |
| P18 | La obra usa la trayectoria sin deformarla | Respeta libertad y habilidad |
| P19 | Arte y sonido generados por código, declarados provisionales | No hay artista ni grabaciones |
| P20 | El acierto no avanza solo: se contempla la obra y se elige | La huella necesita tiempo |
| P21 | P12 queda revocada para la vertical slice | Indicación del autor |
| 2026-11-26 | Arco debe ser esencial, sin bloqueos arbitrarios | Autor |
| 2026-11-26 | Niveles largos como travesías en un manuscrito, con cámara dinámica y mundo continuo; primero una de calidad | Autor |
| 2026-11-26 | **Los demás niveles serán también niveles grandes con el estilo de pergamino**: recorrido continuo, cámara y paisaje ilustrado, como *La travesía del río*. Sustituye a P28 como destino de los "Estudios". Implementado el 2026-11-27 | Autor |
| 2026-11-27 | Cambiar la fuente del menú por una acorde al juego y su arte | Autor |
| 2026-11-27 | **Autorizado guardar todo el trabajo en commits** | Autor |
| 2026-11-27 | **Rehacer ya los demás niveles**, sin esperar a las pruebas con personas | Autor |
| 2026-11-26 | **Producir la identidad sonora del juego**: banda sonora original, música adaptativa, diseño sonoro y sistema de audio, con una primera entrega jugable | Autor |

## Entrega 2 (por delegación, revisables)

| # | Decisión | Razón |
|---|---|---|
| P22 | La necesidad de Arco nace de la altura y la distancia, no de limitar modos | Corriente no añade energía |
| P23 | Toda la travesía en modo combinado | La elección es del jugador |
| P24 | Descansos que detienen la gota | Ritmo, guardado y tramos repetibles |
| P25 | Remate *tome*. Deja sin efecto P16 solo para esta propiedad | Pedido de una aplicación nueva; da sitio natural al paso de Corriente a Arco |
| P26 | Entrada en píxeles de pantalla | La cámara no altera la precisión |
| P27 | Sin paralaje | Mantener un rollo plano y 2D |
| P28 | Los 8 niveles anteriores pasan a "Estudios" (**sin efecto**: sustituidos por `p1-01` a `p1-03`) | No se amplía un diseño que no cumple |
| P29 | Controles fundamentales sin cambios | No hay prueba de que otra opción sea mejor |

## Audio, primera entrega (por delegación, revisables)

Ninguna se ha validado escuchando.

| # | Decisión | Razón |
|---|---|---|
| P30 | Una sola tradición musical, china de letrados: guqin, guzheng y xiao | Coherencia con el rollo; no mezclar tradiciones |
| P31 | Pentatónica de re y motivo «El trazo» | Gesto de tirar, soltar y dejar caer |
| P32 | Recursos sintetizados con código propio | Procedencia clara; no hay intérpretes ni grabaciones. Provisional |
| P33 | Cinco capas sincronizadas guiadas por un impulso | El movimiento influye sin convertir cada acción en nota |
| P34 | Solo combinar Corriente y Arco recibe una respuesta musical directa | Reforzar el núcleo sin imponerlo |
| P35 | Tres materiales sonoros: grueso, fino y seco | Diferencias reconocibles que ya cambian las reglas |

P19 queda sustituida para el audio por P32.

## Nuevos recorridos (por delegación, revisables)

| # | Decisión | Razón |
|---|---|---|
| P36 | Los ocho Estudios se agrupan en tres recorridos: Corriente, Arco y combinar | Cada Estudio era una idea suelta; juntas forman tramos |
| P37 | Van antes de la travesía | Enseñan lo que ella exige |
| P38 | El primero permite solo Corriente | Un verbo cada vez; evita anclajes involuntarios al empezar |
| P39 | Algunos tramos exigen soltar por geometría | En los registros casi no se soltaba |
| P40 | Identificadores nuevos | El progreso y los registros antiguos no se mezclan |
| P41 | Título en Ma Shan Zheng y textos en Shippori Mincho | Pincel para el nombre, imprenta para leer; licencias abiertas |

## Evaluación de salida del prototipo

Resultado: faltan fundamentos ([evaluación](evaluacion.md)). Base técnica creada en `game/`. Compuerta G1 pendiente. **La etapa 1 sigue abierta hasta que el autor decida.**

| # | Decisión por delegación | Razón |
|---|---|---|
| P11 | Código de producción nuevo en `game/`; el prototipo se congela | El prototipo mezcla responsabilidades; la simulación se reutiliza |
| P12 | Producción de arte y contenido condicionada a G1 | El combinado y la tinta no están probados con personas |
| P13 | Ventana mínima de 50 ms en cualquier decisión obligatoria | La entrada llega por fotograma |
| P14 | Premisa "la página inacabada" y capítulos por los tesoros del estudio | Une mecánica y universo. Pendiente de aprobación |

## Decisiones de diseño tomadas por delegación

El autor delegó estas decisiones. Siguen siendo **revisables** hasta probarlas.

| # | Decisión | Alternativas descartadas | Razón |
|---|---|---|---|
| P1 | Un solo verbo: mantener, arrastrar, soltar | Tecla para cambiar de mecánica; dos botones; tipos de trazo; elegir según la velocidad; que lo imponga el nivel | La transición es parte de la maniobra y no añade controles; las otras obligan o esconden la elección |
| P2 | Trazos universales; las propiedades favorecen, no obligan | Trazos exclusivos de Arco o Corriente | Evita que una mecánica exista solo cuando el nivel la exige |
| P3 | Anclar pierde el impulso; recorrer lo conserva | Convertir el impulso en fuerza del arco | Da límites distintos y reduce el dominio de Arco |
| P4 | El momento decisivo de Arco es cuándo se ancla; soltar no depende del tiempo | Tensión que oscila o caduca | Separa identidades y no mete prisa. Se aparta del paso "elegir el momento de liberación" para Arco |
| P5 | Arco exige mantener y usa arrastre relativo | Captura automática y clic sobre el trazo (versión 1) | Control igual en todos los modos. **Cambia la versión que gustó** |
| P6 | Tinta con dos propiedades: carga y sequedad | Añadir remates, sentido o secado | Se leen y afectan a las dos en sentidos opuestos |
| P7 | Quitar el estirado según posición y el desvío por grosor | Mantenerlos | No se percibían |
| P8 | Sin límite de tiempo ni guía de trayectoria | Ralentizar o limitar; previsualizar | Precisión antes que velocidad; la guía quita mérito |
| P9 | Modos separados y combinado en el mismo prototipo | Solo combinado | Hace falta comparar |
| P10 | Prueba técnica de papel y pincel, desactivable | Esperar a la fase 1.4 | El encargo pide demostrar viabilidad. No cierra la fase |

## Desviaciones del pitch

| Pitch | Ahora | Motivo |
|---|---|---|
| Una mecánica principal | Una interacción con dos formas de dominarla | Decisión del autor y P1 |
| Cuatro acciones: enganchar, tensionar, soltar, aterrizar | Se mantienen; tensionar es opcional | Corriente no tensa |
| Negro, papel, bermellón y grafito | Pigmentos adicionales | Decisión del autor |
| Referencia japonesa | Japonesa y china | Decisión del autor |

## Abiertas

| # | Pregunta | Se decide en |
|---|---|---|
| 1 | ¿Funciona el modo combinado o conviene separarlas por capítulos? | Hito A |
| 2 | ¿Arco domina? | Hito A |
| 3 | ¿La zona muerta de 24 px evita anclajes involuntarios? | Hito A |
| 4 | ¿Pretensar en vuelo es técnica o error? | Hito A |
| 5 | ¿Se perciben carga y sequedad? | Hito A |
| 6 | ¿Vuelo sin control y no reutilizar se mantienen? | Hito A |
| 7 | ¿Soporte para mando? | Hito A |
| 8 | ¿Cómo mide la huella la precisión? | Hito C |
| 9 | ¿Quién hace el arte final y el audio? | Hito C |
| 10 | ¿Qué umbrales cierran la validación? | Hito D, con datos |
| 11 | ¿Plataformas, precio y nombre definitivo? | Hito E |

