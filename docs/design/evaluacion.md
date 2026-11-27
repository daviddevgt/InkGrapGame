# Evaluación para salir del prototipo (2026-11-26)

## Veredicto

**Faltan cosas fundamentales.** La base técnica se construyó en esta evaluación (`game/`). Lo que queda no se resuelve con código: hay que **jugar el modo combinado y comprobar que la tinta se percibe**.

| Frente | Veredicto |
|---|---|
| Base técnica de producción | Puede avanzar ya |
| Arte, audio y niveles en cantidad | Esperan a la compuerta G1 del [plan](roadmap.md) |

El criterio de salida de la etapa 1 **no se ha cumplido**: solo ha jugado el autor. Cerrar la etapa es decisión del autor.

> **Corrección (2026-11-26):** las ventanas de tiempo de la sección 2 (108 ms, 25 ms, 17 ms) estaban **subestimadas** por un error en la forma de desplazar la pulsación. No deben usarse. La medición vigente está en [entrega-1.md](entrega-1.md) y usa otro método.

## Evidencia

| Fuente | Contenido |
|---|---|
| Partidas, versión 1 | Arco, Corriente y Presión; pocos intentos y condiciones mezcladas ([datos](historial/fase-1.2-prototipo-v1.md)) |
| Partidas, versión 2 | Una sesión: **28 intentos, todos en Arco** (salas 1, 2 y 4), 4 aciertos. Sin Corriente, Combinado ni prueba del reemplazo |
| Opinión del autor | Arco y Corriente son muy buenas y se complementan |
| Auditoría automática | `prototype/tests/audit.gd`: jugador al azar en las cuatro salas |

En la versión 2, la distancia mediana al objetivo bajó entre la primera y la segunda mitad (sala 1: 465 → 179 px; sala 4: 663 → 76 px). Son muy pocos intentos: es una señal, no una prueba de aprendizaje.

## 1. Mecánicas: parcialmente definidas

- Arco: jugado y gustó en las dos versiones.
- Corriente: gustó; en la versión 2 no hay partidas registradas.
- **Combinación: no demostrada.** El modo combinado no tiene ningún intento terminado registrado. La complementariedad es hoy una impresión y un resultado de simulación.

Casos límite:

| Caso | Observación | Acción |
|---|---|---|
| Ida y vuelta entre dos trazos | La regla solo bloquea el último: se puede alternar sin fin | Decidir en G1 |
| Gota que atraviesa el trazo usado | En cerca del 70 % de los disparos al azar la gota vuelve a cruzarlo | Comprobar si confunde |
| Salida automática | En 89 de 160 soluciones de Corriente, la última salida fue el final del trazo, sin decisión | Diseñar niveles que exijan soltar |
| Mantener sin más | No gana ninguna sala, pero llega a 33–49 px en tres (acierto: 31 px) | Alejar metas del recorrido pasivo |
| Anclaje involuntario y pretensado | Sin datos | G1 |

## 2. Física y controles: buena base, todavía no comercial

| Medida (auditoría, versión 2) | Resultado |
|---|---|
| Determinismo en el mismo equipo | Cumple |
| Trazos atravesados con el botón pulsado | 0 detectados en unos 91 000 contactos |
| Salto al tocar un trazo | Hasta 35 px. **Corregido** en `game/`: exceso máximo de 8,5 px por paso |
| Tirón desviado 6 px en la última decisión | Sigue acertando el 89 % (Arco) y 93 % (Combinado) |
| Ventana para soltar en Corriente | Mediana 108 ms; 10 % de los casos ≤ 25 ms; 9 % ≤ 17 ms |

- Con estas salas el disparo **perdona bastante**. La precisión "milimétrica" del pitch no está demostrada; se regula con metas y geometría.
- La entrada llega una vez por fotograma (unos 17 ms a 60 Hz). Las ventanas de ese orden no son justas: **mínimo propuesto, 50 ms**.
- El prototipo no interpolaba el dibujo. **Corregido** en `game/`.
- Sin medir: latencia en pantalla real, determinismo entre equipos, mando.

## 3. Identidad de la tinta: no demostrada

Grosor y sequedad cambian la simulación y se ven. No hay ningún intento de persona con la prueba del reemplazo en la versión 2. Con dos propiedades, un jugador podría verlas como "plataforma rápida" y "plataforma fuerte". Falta comprobar que cambian sus decisiones, y dar a la **huella** un papel.

## 4. Dirección artística: visión sí, producción no

Hay papel, pincel seco, paleta y referencias. Faltan: guía de composición probada, ilustraciones, animación de la gota, pruebas de rendimiento en GPU y **quién dibuja**. Ver [dirección creativa](direccion-creativa.md).

## 5. Niveles: principios sí, niveles no

Las cuatro salas se encontraron por búsqueda automática: sirven para probar, no para enseñar. Ya existe un formato de nivel validado; **falta un editor visual** y una primera secuencia diseñada a mano.

## 6. Arquitectura: el prototipo no; `game/` sí como base

En el prototipo, un solo script mezclaba flujo, dibujo y registro, y las salas estaban en código. `game/` separa reglas, vista, aplicación y contenido. Ver [arquitectura](arquitectura.md). Aún faltan menús, opciones, audio, telemetría y editor.

## 7. Producto para Steam: casi todo pendiente

Menús, tutorial, selección de páginas, opciones, reasignación de controles, accesibilidad, audio, arte, contenido, mando, localización, compilación y página de tienda. Detalle en el [plan](roadmap.md).
