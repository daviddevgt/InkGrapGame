# Rediseño de niveles: diagnóstico y propuesta

**Estado (2026-11-27): APROBADA por el autor** (progresión y las cinco decisiones del apartado 10). Construido solo el [primer prototipo](#11-primer-prototipo-el-acantilado-de-las-grullas); los otros cuatro recorridos esperan su aprobación. **Actualización del mismo día:** el autor pidió ocho en total; `r1-01` y `r3-01` a `r8-01` se construyeron con `tools/forge.gd` ([estado](../HANDOFF.md)). Los apartados 1 y 2 describen el juego **antes** del rediseño.

Contenido: [investigación](#1-cómo-funciona-hoy) · [diagnóstico](#2-diagnóstico) · [progresión](#3-progresión-propuesta) · [recorridos](#4-recorridos) · [retos y combinaciones](#5-retos-y-combinaciones) · [arte](#6-dirección-artística) · [cámara](#7-cámara) · [cambios técnicos](#8-cambios-técnicos) · [iteraciones](#9-iteraciones) · [decisiones](#10-decisiones-pendientes)

## 1. Cómo funciona hoy

### Reglas leídas en `core/sim.gd` y comprobadas en la simulación

| Comportamiento | Detalle | ¿Lo usa algún nivel? |
|---|---|---|
| Sin mantener, la gota atraviesa los trazos | Elegir cuál agarrar es una decisión | Apenas |
| Mantener adhiere por cualquier cara | Se recorre incluso por debajo de un trazo | No |
| Un disparo no atraviesa su trazo | La cara de llegada decide hacia qué lado se puede disparar (desde abajo, hacia abajo) | No |
| Entrar a ras conserva velocidad | De 800 px/s quedan 736 a 0°, 637 a 30°, 368 a 60° y 64 a 85° | Solo de forma implícita |
| Corriente no añade energía | Nunca sube por encima de donde partió el impulso | Un tramo de 17 |
| Anclar borra la velocidad | El disparo depende solo de punto, tirón y tinta | Sí |
| Tinta gruesa y húmeda | Lanza lejos y frena mucho al recorrer | Una vez |
| Tinta seca | Lanza poco y casi no frena | Dos veces |
| Solo se prohíbe repetir el último trazo | **Alternando dos trazos se escala sin límite** | No |
| Arrastrar durante el vuelo | La gota se ancla al tocar, con la tensión ya hecha | No se enseña |
| Remate (*tome*) | Detiene la gota mientras se mantiene | Sí |
| Manchas (`hazards`) | Matan al tocarlas. Implementadas, validadas y dibujadas | **Ninguno** |
| El paisaje no colisiona | Solo existen trazos, manchas, sellos y la línea de caída de cada tramo | — |
| Límite de 20 s por tramo | **Cuenta también el tiempo apuntando** | Un fallo registrado por tiempo |

El límite contradice `mecanicas.md`, que dice que se apunta sin límite.

### Alcance de las mecánicas

| Tinta | Disparo máximo | Alcance a 45° | Altura máxima |
|---|---|---|---|
| Gruesa (30) | 1040 px/s | 983 px | 492 px |
| Media (18) | 800 px/s | 582 px | 291 px |
| Fina (6) | 560 px/s | 285 px | 143 px |
| Gruesa seca | 364 px/s | 120 px | 60 px |

| Recorrido de 600 px | Gruesa húmeda | Fina húmeda | Seca |
|---|---|---|---|
| Pendiente 15° | 218 px/s | 517 | 555 |
| Pendiente 30° | 399 | 748 | 786 |
| Pendiente 50° | 571 | 950 | 984 |

### Interacciones verificadas que ningún nivel aprovecha

| Interacción | Medida |
|---|---|
| **Impulso y curva**: disparo bajo y subida por una rampa curva | Un disparo de hasta 30° solo sube unos 123 px; enlazado a una rampa seca llega a 433 px, y a una húmeda a 341 |
| **Chimenea**: disparar alternando dos trazos verticales separados 260 px | Ganancia por salto de 130, 219 y 293 px con tiros de 40°, 55° y 65° |
| **Paso estrecho**: mancha baja y manchas altas | El sello admite 15 ángulos con tirón máximo sin manchas y 1 con ellas; a 120 px de tirón quedan 32. **La fuerza pasa a importar** |
| **Tiro desde abajo** | Adherida por debajo, el disparo sale hacia abajo |

Las cifras vienen de entradas perfectas en la simulación. Demuestran que la maniobra existe, no que sea cómoda.

## 2. Diagnóstico

### Datos de tus partidas

| Medida | Valor | Lectura |
|---|---|---|
| Juego activo de una solución | 9,5 a 14,4 s por nivel | Muy cortos |
| Tu juego total, con fallos | `p1-01` 37 s, `p1-02` 43 s, `c2-01` 4 min en cuatro sesiones | Igual |
| Tramos con meta más alta que su salida | 1 de 17 | Arco casi nunca es necesario por altura |
| Disparos con tirón de 150 px o más | **94 % de 66** (mediana 160, el máximo) | La fuerza no es una decisión |
| Anclajes antes de 100 ms desde el contacto | 18 de 66 | Una cuarta parte, sin elegir punto |
| Patrón de los aciertos con Arco | Posarse, tensar a tope, disparar | Un solo gesto repetido |
| `p1-03`, el nivel de combinar | Registrado hasta el tramo 2, sin completar | Sin constancia de que lo terminaras |

Matiz sobre «Arco no se aprovecha»: en tus registros se usa mucho (en `c2-01`, 53 disparos frente a 11 sueltas). Lo que falta es **profundidad**: casi siempre es la misma acción.

Sobre `p1-03`: si lo terminaste con el registro desactivado o en otro equipo, dímelo. Los únicos datos humanos son tuyos.

### Problemas comunes

1. **Un tramo, un trazo, una acción.** De 17 tramos, 13 se resuelven con una sola suelta o un solo disparo.
2. **La misma figura.** Casi todos los trazos son una cuna que baja y sale hacia la derecha.
3. **Siempre hacia abajo y a la derecha.** Sin subidas, giros ni retrocesos.
4. **Nada limita la trayectoria.** Sin manchas, el tiro máximo sirve casi siempre.
5. **Combinar es opcional o es una espera.** «Recorrer y anclar» se parece a «anclar».
6. **El texto enseña, el escenario no.** Una frase arriba por tramo.
7. **Paisaje decorativo.** Las mismas 21 ilustraciones, montañas triangulares y translúcidas bajo todos los niveles; no describen el recorrido.
8. **Cámara contenida.** Encuadra gota y meta, a una pantalla de distancia: casi no se mueve (zoom entre 0,69 y 1).

### Por nivel

| Nivel | Qué funciona | Problemas |
|---|---|---|
| `p1-01` El primer trazo | Enseña mantener y soltar; márgenes amplios (233–408 ms) | Cuatro veces el mismo problema; azar 7–13 %; solo el pincel seco añade idea |
| `p1-02` La cuerda tensa | Aísla Arco | Cuatro disparos iguales. El texto dice «el sello está más alto», pero está 60 px **por debajo** de la salida (sí sobre el trazo). El grosor se menciona y no obliga a decidir |
| `p1-03` El jardín de tinta | Único con soltar y combinar exigidos | Salto de dificultad (azar 0,25–2,8 %) sin práctica previa suficiente; mismo dibujo que los anteriores |
| `c2-01` La travesía | Mejor estructura y variedad (remate, seco) | Cinco tramos cortos; el 2 es el único ascendente; se resuelve sobre todo anclando |

## 3. Progresión propuesta

Cinco recorridos sustituyen a los cuatro actuales, que se archivan. Los nombres son provisionales.

| # | Etapa | Recorrido | Idea central | Forma en el espacio | Tramos | Solución activa estimada |
|---|---|---|---|---|---|---|
| 1 | A. Descubrimiento | **La ladera del alba** | Soltar lleva lejos; tensar sube | Ladera que baja y vuelve a subir | 6 | 25–35 s |
| 2 | B. Dominio de Arco | **El acantilado de las grullas** | Dirección, fuerza, grosor y cara | Ascenso vertical | 7 | 35–50 s |
| 3 | B. Dominio de Corriente | **La garganta de seda** | Conservar, frenar, atravesar | Descenso en zigzag | 7 | 35–50 s |
| 4 | C. Interacción | **El puente de las nueve vueltas** | Cada acción prepara la siguiente | Horizontal, con idas y vueltas | 8 | 50–70 s |
| 5 | D. Maestría | **La montaña interior** | Todo, hasta un clímax | Subida, cima y gran bajada | 9 | 60–90 s |

Hoy son unos 49 s de solución en total; la propuesta, entre 3,5 y 5 minutos. Con fallos, el tiempo real será varias veces mayor: **es una hipótesis que hay que medir contigo**.

Reglas de ritmo: cada tramo aporta algo nuevo; descanso cada 2–4 decisiones; tras cada tramo difícil, uno de respiro y paisaje; la primera aparición de una idea no castiga (la caída recoge o el reintento es inmediato).

## 4. Recorridos

Leyenda: `◉` salida, `□` descanso, `■` meta, `‿ ╱ │` trazos, `═` trazo grueso, `┄` pincel seco, `●` remate, `✸` mancha. Los mapas son conceptuales, sin escala.

### 1. La ladera del alba

Primavera, niebla de mañana, ciruelos en flor, un sendero que reaparece. Momento memorable: la primera subida, que abre el valle.

```text
◉ ‿                                                      ┌─■ pabellón
     □ ‿                                          □ ═ ╱──┘
          □ ‿   ‿                         □ ═ ‿
                    □ ┄┄‿┄                ╱
                            □ ═ ───disparo
```

| Tramo | Función | Qué hace el jugador | Cómo se garantiza |
|---|---|---|---|
| 1.1 | Presentar | Mantener, deslizar, soltar | Solo Corriente; meta amplia |
| 1.2 | Primera aplicación | Elegir el instante: dos sellos posibles a la vista | Solo Corriente |
| 1.3 | Encadenar | Soltar y volver a agarrar | Solo Corriente |
| 1.4 | Respiro y velocidad | Pincel seco hasta el fondo del valle | La meta pide velocidad |
| 1.5 | Descubrir Arco | El sello queda arriba; en el fondo, una cuerda dibujada se comba sola | Meta sobre la salida: Corriente no llega |
| 1.6 | Culminar | Recorrer, tensar y llegar al pabellón | Meta alta y lejana |

### 2. El acantilado de las grullas

Paredes ocres y bermellón, pinos colgados, grullas que marcan alturas. Desafío central: **controlar la fuerza**. Momento memorable: la chimenea.

```text
                                   ■ nido
                         □ ═●   ╱──
                       ✸   ✸
                  □ ‿ ‾‾‾ (tiro desde abajo)
                 │     │
                 │  □  │   chimenea
                 │     │
          ✸      │
       ═     □ ─ fino/grueso
   ◉ ═   ✸
```

| Tramo | Función | Reto de Arco | Cómo se garantiza |
|---|---|---|---|
| 2.1 | Recordar | Subir a un saliente | Meta alta |
| 2.2 | Fuerza | Pasar entre dos manchas: ni flojo ni a tope | Paso estrecho |
| 2.3 | Punto de anclaje | Un trazo que va de fino a grueso: solo la parte gruesa alcanza | Grosor variable |
| 2.4 | Descubrimiento | Chimenea: alternar dos paredes | Meta 700–900 px más arriba |
| 2.5 | Respiro | Remate con vista de todo lo subido | Sin presión |
| 2.6 | Cara del trazo | Llegar por debajo y disparar hacia abajo bajo un alero | Manchas encima |
| 2.7 | Culminación | Tres disparos de fuerza distinta hasta el nido | Manchas y grosores |

Mezcla con Corriente: en 2.3 hay que recorrer hasta la parte gruesa.

### 3. La garganta de seda

Azurita, cascadas verticales como pintura de seda, agua abajo, puentes de cuerda. Desafío central: **gobernar la velocidad**. Momento memorable: la caída larga a través de cortinas de agua.

```text
◉ ╲___
       □ ╲ ╱ (frenar)
            □ ┄┄╮
                │ cortinas ‖ ‖ ‖
            □ ◡─╯
          ◜
        (por debajo)  □ ┄┄‿┄┄ gran salto ────────■
```

| Tramo | Función | Reto de Corriente | Cómo se garantiza |
|---|---|---|---|
| 3.1 | Recordar | Salida con ángulo exacto | Meta menor |
| 3.2 | Frenar | Entrar de frente para detener la caída y salir despacio | Mancha tras la llegada rápida |
| 3.3 | Conservar | Entrar a ras para llegar arriba del otro lado | Meta solo alcanzable con el impulso |
| 3.4 | Atravesar | Soltar para cruzar trazos que no convienen y agarrar el bueno | Trazos señuelo |
| 3.5 | Respiro | Descenso por la cascada | Sin riesgo |
| 3.6 | Descubrimiento | Recorrer la cara inferior de un arco | Manchas arriba |
| 3.7 | Culminación | Cadena seca con un gran salto sobre el río | Tres trazos sin descanso |

Mezcla con Arco: un solo disparo en 3.6 y 3.7, para recuperar altura.

### 4. El puente de las nueve vueltas

Atardecer en ocre e índigo, aleros, faroles, un puente en zigzag que es el propio recorrido. Desafío central: **la combinación**. Momento memorable: el disparo que entra a ras en un alero y sube hasta el tejado.

```text
                      □ ╭── tejado
          ═ ──disparo ╱
   ◉ ┄┄‿ □          ╯        □ ═●
              □ ←──── vuelta ────  ╲
                   ┄┄╲___● □ ═──────────■
```

| Tramo | Función | Combinación | Por qué una sola no basta |
|---|---|---|---|
| 4.1 | Presentar | Recorrer hasta el punto grueso y disparar | Anclar al llegar no alcanza |
| 4.2 | Preparar | Disparo bajo y rampa curva (impulso y curva) | Manchas impiden el tiro directo; Corriente no tiene altura |
| 4.3 | Variar | Lo mismo en seco, hasta más arriba | El tiro directo choca |
| 4.4 | Invertir | Recorrer, soltar, y disparar hacia atrás | El sello queda detrás y arriba |
| 4.5 | Respiro | Remate y panorámica del puente | — |
| 4.6 | Consecuencias | La cara de llegada decide si se puede disparar hacia arriba o abajo | Dos entradas, una útil |
| 4.7 | Dificultad | Pretensar en vuelo para disparar sin recorrer | Trazo seco tras el primer contacto: anclar tarde es débil |
| 4.8 | Culminación | Disparo, curva, suelta y disparo | Cuatro decisiones |

### 5. La montaña interior

Noche: tinta densa, luna, oro tenue, nieve en reserva de papel. Es la primera página que se lee de abajo arriba y vuelve. Clímax: bajar de la cima en un solo trazo continuo de decisiones.

```text
                    □ cima ☾
                  ╱│        ╲┄┄
        □ ═ ─ ╱  │  chimenea  ┄┄╲ □
   ◉ ┄‿ □ ╱                       ┄┄‿  ✸
                                       □ ═ ‿ ───────■ sello final
```

| Tramo | Función | Reúne |
|---|---|---|
| 5.1–5.2 | Presentar la montaña | Recorrer y disparar |
| 5.3 | Variar | Paso estrecho tras un recorrido |
| 5.4–5.5 | Ascender | Chimenea con paredes de grosor distinto |
| 5.6 | Cima: respiro y vista del manuscrito entero | — |
| 5.7 | Descender | Conservar, frenar, atravesar |
| 5.8 | Dificultad | Impulso y curva por debajo |
| 5.9 | Clímax | Cinco o seis decisiones con remate intermedio |

Transiciones: la meta de cada recorrido es el comienzo del paisaje siguiente (pabellón → pared; nido → cascada; río → puente; puente → montaña).

## 5. Retos y combinaciones

| Reto | Mecánica | Aparece (enseña → exige → combina) |
|---|---|---|
| Meta sobre la salida | Arco | 1.5 → 2.1 → 5.4 |
| Paso estrecho | Arco: fuerza | 2.2 → 2.7 → 5.3 |
| Grosor variable | Arco: punto | 2.3 → 4.1 → 5.4 |
| Tiro desde abajo | Arco: cara | 2.6 → 4.6 → 5.8 |
| Chimenea | Arco encadenado | 2.4 → 2.7 → 5.5 |
| Instante | Corriente | 1.2 → 3.1 |
| Frenar y conservar | Corriente: ángulo | 3.2 → 3.7 → 5.7 |
| Atravesar | Soltar | 3.4 → 5.7 |
| Cara inferior | Corriente | 3.6 → 5.8 |
| Recorrer y disparar | Ambas | 1.6 → 4.1 → 5.1 |
| Impulso y curva | Ambas | 4.2 → 4.3 → 5.8 |
| Soltar y disparar atrás | Ambas | 4.4 → 5.9 |
| Pretensar | Ambas | 4.7 → 5.9 |

**Criterio de «exige»:** cada tramo declara qué debe ser imprescindible, y la herramienta lo comprueba quitándolo: sin anclar, sin soltar, sin recorrer antes de anclar y, nuevo, solo con tirón máximo. Si aun así se supera, el tramo se rehace. Una búsqueda automática no puede demostrar que no exista otra ruta.

## 6. Dirección artística

**Propuesta:** cada recorrido se pinta como una lámina propia a partir de su geometría, con el taller de la portada (aguadas opacas, crestas con quiebros, pincel seco, tres planos).

| Elemento de juego | Representación | Regla de lectura |
|---|---|---|
| Trazo grueso | Lomo de roca o viga cargada de tinta; gotas de tinta acumulada | Más cuerpo = más fuerza |
| Pincel seco | Cerdas abiertas; en agua, espuma en reserva | Ya existe en el trazo; se refuerza con el entorno |
| Remate | Nudo con forma de gota detenida, rama anudada | Debe distinguirse de la gota |
| Mancha | Borrón de tinta con salpicaduras, **dentro de su círculo de colisión** | Única tinta densa que mata |
| Punto útil de anclaje | Marca de pincel o anotación al margen, solo en la primera aparición | Señala, no traza la trayectoria |
| Combinación | Pinceladas pálidas de un intento «del maestro» en un lugar seguro | Muestra la idea, nunca la solución del reto |

Solo lo jugable y lo mortal usan tinta negra densa. Las rocas del paisaje no colisionan, así que se pintan en pigmento y por detrás. Identidad por recorrido: alba verde y rosa; acantilado ocre y bermellón; garganta azurita; puente atardecer índigo; montaña nocturna.

## 7. Cámara

| Hoy | Propuesta |
|---|---|
| Caja que contiene gota, avance y meta | Encuadre por tramo descrito en la página: zonas con foco y límites de zoom |
| Mismo criterio en todo | Anticipación según la velocidad también en vertical; en caídas largas, mirar abajo antes |
| Presentación solo al abrir | Al descansar, panorámica breve y saltable hasta el siguiente reto y vuelta |
| Apuntando abre sitio al disparo | Se mantiene, y el encuadre **no cambia mientras se tensa** una vez asentado |
| Zoom 0,56–1 | Preferir desplazamiento; no bajar de 0,65 jugando |

Se conserva la regla actual: el tirón se mide en píxeles de pantalla, así que la cámara no altera resultados. Pruebas nuevas: gota siempre visible, velocidad y aceleración máximas, foco declarado visible y simulación idéntica con cualquier cámara. La comodidad solo la puede juzgar una persona.

## 8. Cambios técnicos

| # | Cambio | Dónde | ¿Cambia reglas? | Motivo |
|---|---|---|---|---|
| T1 | Búsqueda guiada: avanzar contacto a contacto guardando los mejores planes | `core/planner.gd`, `tools/` | No | Con 4 o más decisiones, el azar casi no encuentra soluciones (con 2 ya baja a 0,25 %) |
| T2 | Comprobaciones por ausencia, incluida la de fuerza y las manchas | `tools/check.gd` | No | Garantizar lo que cada tramo exige |
| T3 | El tiempo apuntando no cuenta para los 20 s; límite de vuelo y recorrido | `core/sim.gd` | **Sí** | Cumplir «apuntar sin límite» en tramos largos. Sube `VERSION` |
| T4 | Modo por tramo (`rests[].mode`) | `core/level.gd`, `sim.gd` | **Sí** (alcance) | Enseñar Corriente sin anclajes involuntarios dentro del recorrido 1 |
| T5 | Dibujo de manchas más claro y fiel al círculo; reacción al tocarlas | `view/level_view.gd` | No | Se estrenan en contenido |
| T6 | Láminas por nivel pintadas desde el JSON, con un tipo de escenario nuevo | `arte/produccion/`, `view/scenery.gd` | No | Identidad propia. El motor de la portada trabaja a pantalla completa y hay que adaptarlo a recortes |
| T7 | Cargar el fondo por baldosas visibles y pintarlo a media resolución | `view/baked_canvas.gd` | No | Hoy ~60 MB por nivel; un mundo de 14000 × 4000 serían ~214 MB. Dos o tres planos con paralaje lo multiplican |
| T8 | Datos de cámara por tramo | `level.gd`, `camera_rig.gd` | No | Apartado 7 |
| T9 | Identificadores nuevos, entradas de música y paisaje sonoro, pruebas | `content/`, `audio/datos/`, `tests/` | No | `test_core` depende de las páginas actuales |

No se propone ninguna mecánica nueva. Presión sigue descartada.

## 9. Iteraciones

| It. | Entrega | Se cierra cuando |
|---|---|---|
| 0 | T1, T2 y las reglas aprobadas | La herramienta resuelve y examina un tramo de 4 decisiones |
| 1 | Recorrido 2 en **boceto jugable** (geometría y manchas, arte provisional) | Lo juegas y los registros muestran fuerzas variadas |
| 2 | Recorrido 2 terminado: lámina y cámara, como patrón | Apruebas arte y cámara; rendimiento medido en tu GPU |
| 3 | Bocetos de 1, 3 y 4 | Juegas cada uno |
| 4 | Arte y cámara de 1, 3 y 4 | Capturas y pruebas por nivel |
| 5 | Recorrido 5 | Se diseña con lo aprendido |
| 6 | Transiciones, archivo de los antiguos, documentación | Pruebas completas |

Se empieza por el recorrido 2 porque ataca lo más grave (Arco sin profundidad) y prueba las manchas, la chimenea y la herramienta nueva.

Por cada nivel: capturas, geometría validada, solución guardada, recorrido completo, búsqueda de bloqueos (cada tramo se supera desde su descanso), pruebas de cámara y medida de dificultad. **Las cifras automáticas no miden dificultad humana.**

## 10. Decisiones pendientes

| # | Pregunta | Recomendación |
|---|---|---|
| 1 | ¿Se aprueban la progresión de cinco recorridos y el archivo de los cuatro actuales? | Sí; se archivan al terminar los nuevos |
| 2 | ¿T3: el tiempo apuntando deja de contar? | Sí |
| 3 | ¿T4: modo por tramo? | Sí. Alternativa: dividir el recorrido 1 en dos páginas |
| 4 | ¿Se estrenan las manchas como obstáculo? | Sí: son lo único existente que obliga a medir la fuerza |
| 5 | ¿Primero boceto jugable y después arte? | Sí: pintar geometría sin probar se desperdicia |

`CLAUDE.md` pide no producir más capítulos hasta probar los actuales con personas. Aprobar esta propuesta lo sustituye para este rediseño; hay que tener presente que la única persona que ha jugado eres tú.

## Reproducir las medidas

Las cifras de partidas salen de `~/.local/share/godot/app_userdata/Ink Grap/registros/` (186 intentos, incluidos los de los Estudios archivados). Las de la simulación salieron de guiones temporales sobre `core/` y `view/camera_rig.gd` que no forman parte del repositorio; la iteración 0 los convierte en pruebas. Las probabilidades al azar proceden de `diseno-de-niveles.md` y de una ejecución parcial de `check.gd --n=5000`.

## 11. Primer prototipo: El acantilado de las grullas

`r2-01`, 3800 × 4000, ocho tramos. **Nadie lo ha jugado.** Se abre desde Páginas o con `./game/jugar.sh -- --pagina=r2-01`.

| Tramo | Función | Ruta propuesta (trazos) | ¿Qué se comprueba como imprescindible? |
|---|---|---|---|
| 1 | Recordar | Dos repisas | Arco |
| 2 | Encadenar | Dos repisas | Arco |
| 3 | Fuerza | Un tiro entre dos manchas | **Medir**: tensar a tope acierta 0,10 %; midiendo, 0,91 %; sin manchas, a tope 5,39 % |
| 4 | Grosor | Un trazo de fino a grueso | Recorrer, en la ruta directa; hay un rodeo por trazos vecinos |
| 5 | Chimenea | Seis tiros entre dos paredes | Arco |
| 6 | Mirador | Remate y repisa | Arco |
| 7 | Alero | Repisa y cara inferior | Arco. **El alero se puede esquivar** |
| 8 | Nido | Seis tiros, incluido el alero por arriba | Arco |

La solución guardada dura 37,7 s de entradas perfectas y hace 22 disparos (la travesía anterior: 14,4 s y 4). Va 2520 px hacia arriba.

### Diferencias con la propuesta

| Propuesto | Construido | Motivo |
|---|---|---|
| Varias situaciones de fuerza (2.2, 2.7) | Solo el tramo 3 la exige | En los demás, el tirón máximo también llega |
| Alero obligatorio (2.6) | Opcional | La repisa siguiente también alcanza el sello |
| Tres tiros hasta el nido | Entre cuatro y seis | Geometría resultante |
| Modo por tramo (T4) | Pendiente | Lo necesita el recorrido 1 |
| Marcas de ayuda dibujadas | Solo grullas como guía de altura | Falta probar si hacen falta |
| Cargar el fondo por baldosas (T7) | Dos láminas, sin carga parcial | Memoria estimada asumible; sin medir en GPU |

### Qué hay que mirar al jugarlo

1. ¿Se entiende que en las repisas se llega mejor cayendo, y que mantener al subir agarra por debajo?
2. ¿La chimenea, con seis tiros sin descanso, emociona o desespera?
3. ¿Se nota la diferencia entre medir y tensar a tope fuera del tramo 3?
4. ¿La cámara y la vista previa ayudan o cansan?
5. ¿Las manchas se perciben como parte del manuscrito y se entiende dónde matan?
