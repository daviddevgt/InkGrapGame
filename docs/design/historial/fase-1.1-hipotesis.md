> **Documento histórico.** Sustituido por [mecanicas.md](../mecanicas.md). H-C (Presión) fue descartada.

# Fase 1.1: Mecánica en papel

**Estado:** fase cerrada y aprobada el 2026-11-26. Las reglas de juego son **experimentales**: se revisan con lo que muestre el prototipo. El pitch es una primera visión: si una mecánica mejor lo contradice, se modifica el concepto.

## 1. Pregunta de la fase

> ¿Qué interacción con un trazo produce la sensación más satisfactoria de precisión, control y dominio?

La prioridad es la **precisión**.

## 2. Qué entendemos por precisión

Una maniobra es precisa cuando se cumplen las cuatro condiciones:

| Condición | Significado | Cómo se rompe |
|---|---|---|
| **Exactitud** | Una diferencia pequeña en la entrada produce una diferencia pequeña pero visible en el resultado | Hay un margen tan amplio que todo funciona, o cambios mínimos dan resultados caóticos |
| **Causa visible** | El jugador puede decir por qué acertó o falló | "No sé qué pasó" |
| **Repetibilidad** | Puede volver a ejecutarla a propósito | Acertó por suerte |
| **Transferencia** | Resuelve mejor una situación nueva gracias a lo aprendido | Solo memorizó una solución |

La transferencia separa aprender de memorizar.

## 3. Prueba del reemplazo

> Si sustituimos los trazos por puntos de anclaje, cuerdas o raíles genéricos y se juega igual, la hipótesis falla.

El trazo debe aportar algo que un gancho no tiene. Propiedades candidatas:

| Propiedad del trazo | Posible efecto físico | Primer prototipo |
|---|---|---|
| Curvatura | Cambia la dirección y la fuerza necesaria para seguirlo | Sí |
| Grosor (presión del pincel) | Cambia rigidez, fricción o agarre | Sí |
| Sentido de escritura | El trazo se comporta distinto a favor o en contra | No |
| Remate: *tome* (detención), *hane* (gancho), *harai* (barrido) | El final decide cómo se sale: frenado, desvío brusco o salida suave | No |
| Densidad (tinta húmeda o pincel seco) | Cambia el agarre | No |

Se empieza con dos propiedades. Las demás entran solo si una hipótesis las necesita.

## 4. Hipótesis de interacción

No son las únicas soluciones posibles. Si las pruebas sugieren otra, se añade aquí.

### H-A: Arco (apuntar y disparar)

**Experiencia:** "Calculé la forma exacta del disparo".

- **Entrada:** pulsar sobre un trazo, arrastrar y soltar.
- **Interacción:** el trazo es la cuerda. Cede mucho cerca del centro y poco cerca de los extremos; el grosor define su rigidez.
- **Dónde está la precisión:** punto de agarre, profundidad y ángulo del arrastre.
- **El trazo importa porque:** el mismo arrastre produce disparos distintos según dónde y qué se agarre.
- **Riesgos:** sentirse como una honda; resolverse probando píxel a píxel; romper el flujo.

### H-B: Corriente (deslizar y soltar)

**Experiencia:** "Salí en el instante exacto".

- **Entrada:** mantener para adherirse; soltar para salir.
- **Interacción:** la gota recorre el trazo. La curvatura cambia la dirección y el grosor, la velocidad.
- **Dónde está la precisión:** momento de contacto y momento de salida.
- **El trazo importa porque:** su forma es la lista de salidas posibles y su grosor marca el ritmo.
- **Riesgos:** sentirse como un raíl; que la precisión sea solo reflejos.

### H-C: Presión (gobernar el agarre)

**Experiencia:** "Dosifiqué la tinta justa para tomar esa curva".

- **Entrada:** un control continuo de presión (propuesta: distancia vertical del ratón mientras se mantiene pulsado).
- **Interacción:** la gota recorre el trazo. Con más presión se adhiere y frena; con menos corre, pero la curva la expulsa. No hay enganche ni disparo.
- **Dónde está la precisión:** la modulación de la presión a lo largo del trazo.
- **El trazo importa porque:** cada cambio de curvatura y grosor exige una presión distinta.
- **Riesgos:** causa menos visible; difícil de entender al mirar; control analógico fatigoso.

### Comparación previa (expectativas, no resultados)

| | H-A Arco | H-B Corriente | H-C Presión |
|---|---|---|---|
| Tipo de precisión | Espacial | Temporal | Continua |
| Causa visible | Probablemente alta | Probablemente media o alta | Dudosa |
| Distancia a un gancho convencional | Media | Media | Alta |
| Comprensión al observar | Probablemente alta | Probablemente alta | Probablemente baja |
| Margen de dominio | Dudoso | Medio | Probablemente alto |

La precisión temporal está limitada por la latencia del equipo y la pantalla. En H-B hay que vigilar que un fallo no se deba al retardo.

## 5. Reglas comunes

- Física con paso fijo: la misma entrada produce el mismo resultado.
- Reinicio rápido, sin pantallas intermedias.
- Se pueden revisar intentos anteriores: rastro de trayectoria y marca de la entrada (punto, ángulo, instante o presión).
- Sin guía de trayectoria futura en la primera comparación.
- Sin ralentización del tiempo en H-B y H-C. En H-A se prueban ambas opciones, tiempo detenido y tiempo corriendo.
- Representación en gris. El trazo muestra su grosor y curvatura.

## 6. Cómo se comparan

Cada hipótesis usa la misma sala y los mismos objetivos, con trazos de igual forma.

| Prueba | Tarea | Qué se observa |
|---|---|---|
| Exactitud | Alcanzar una marca pequeña | Si el error disminuye y las correcciones son intencionadas |
| Causa | Tras cada fallo, decir qué cambiará | Si la explicación coincide con el siguiente intento |
| Repetibilidad | Acertar la marca varias veces seguidas | Dispersión de las entradas y rachas de aciertos |
| Transferencia | Alcanzar una marca nueva en un trazo distinto | Intentos necesarios frente a la primera marca |
| Satisfacción | Seguir jugando libremente | Si continúa, qué maniobra busca y cómo la describe |
| Reemplazo | Repetir con un anclaje o raíl genérico | Si la experiencia cambia |

Criterios que se evalúan en las tres:

1. Se entiende la interacción sin instrucciones.
2. Cuánto control siente el jugador.
3. Identifica por qué falló.
4. Mejora al repetir.
5. Aplica lo aprendido a una situación nueva.
6. Produce momentos satisfactorios de precisión.

Condiciones de equidad: mismo escenario, objetivos y condiciones, y el mismo cuidado de implementación y respuesta visual. No gana la más fácil de programar ni la más vistosa.

El prototipo registra la entrada y el resultado de cada intento. El orden de las hipótesis se alterna entre sesiones, porque la última se beneficia de lo aprendido en las anteriores.

## 7. Señales para descartar

- Los aciertos se perciben como suerte.
- No mejora la ejecución al repetir.
- La solución es probar sin criterio hasta acertar.
- No supera la prueba del reemplazo.
- Requiere ayudas que apuntan por el jugador para ser jugable.

No hay umbrales numéricos todavía: se registran datos y se decide comparando.

## 8. Condiciones aprobadas para el primer experimento

- Se prototipan H-A, H-B y H-C.
- Entre trazos la gota vuela sin control directo. Hay que observar si produce precisión o solo frustración.
- Un trazo no se reutiliza antes de tocar otro. Es una regla experimental.
- Cada hipótesis se prueba por separado, sin combinarlas.

## 9. H-C: cómo se comunica la presión

Si la relación entre la mano y la tinta no se ve, la mecánica pierde su valor. Análisis de diseño, sin probar todavía:

| Qué debe leer el jugador | Representación elegida | Alternativa descartada |
|---|---|---|
| Cuánta presión aplico ahora | La gota se aplasta y ensancha; marca de pincel en el cursor | Solo una barra en una esquina: obliga a apartar la vista |
| Dónde está mi mano en el rango | Indicador vertical fino junto al borde | Número en pantalla |
| Cuánta presión pide la curva ahora | Anillo bermellón alrededor de la gota: si sobresale de la tinta, se desprende | Colorear el trazo por delante: apunta por el jugador |
| Qué hice a lo largo del trazo | La gota deja una huella cuyo grosor es la presión aplicada | Gráfica posterior |
| Por qué me solté | Salpicadura en el punto de desprendimiento | Solo reiniciar |

Preguntas para las pruebas: ¿se descubre que el ratón vertical es la presión? ¿El anillo se entiende como aviso o distrae? ¿La huella ayuda a corregir el siguiente intento?
