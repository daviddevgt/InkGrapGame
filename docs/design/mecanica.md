# Mecánica de movimiento

**Estado:** borrador. Todo es **propuesta** salvo las cuatro acciones, que vienen del pitch.

## Variantes a comparar

| | A. Cuerda de arco | B. Deslizamiento |
|---|---|---|
| Enganchar | La gota se pega al punto más cercano del trazo | Igual |
| Tensionar | Arrastrar doblando el trazo | La gota recorre el trazo; mantener acumula velocidad |
| Soltar | Disparo según la tensión y la curvatura | Salida por la tangente de la curva |
| Habilidad principal | Puntería y dosificar la fuerza | Ritmo y momento exacto |
| Riesgo | Puede sentirse lento y estático | Puede dar poco control |

Recomendación: prototipar ambas y elegir jugando.

## Estados (variante A)

```text
En vuelo --clic cerca de un trazo--> Enganchada
Enganchada --arrastrar--> Tensionando
Tensionando --soltar--> En vuelo
Enganchada --soltar sin arrastrar--> En vuelo (conserva solo la gravedad)
En vuelo --tocar peligro o salir de la página--> Fallo --> Reinicio
```

## Acciones

| Acción | Entrada | Regla | Respuesta visible |
|---|---|---|---|
| Enganchar | Mantener clic izquierdo | Solo trazos dentro del radio de alcance | El trazo candidato se marca antes del clic |
| Tensionar | Arrastrar | La tensión tiene un máximo | El trazo se dobla y su grosor indica la fuerza |
| Soltar | Levantar el clic | Dirección opuesta al arrastre, modificada por la curvatura | Chasquido y salpicadura breve |
| Aterrizar | Enganchar el siguiente trazo | El ángulo de llegada decide cuánto impulso se conserva | La mancha muestra el ángulo de impacto |

## Reglas para que la dificultad sea legible

- La misma entrada produce siempre el mismo resultado (física con paso fijo).
- Reinicio en menos de medio segundo, sin pantallas intermedias.
- El último intento deja un rastro tenue para comparar.
- Pequeño margen de tolerancia al hacer clic (buffer), sin alterar la trayectoria.
- Sin ayudas que apunten por el jugador.

## Parámetros a ajustar en el prototipo

Los valores se fijan jugando: gravedad, radio de enganche, tensión máxima, relación entre tensión y velocidad, influencia de la curvatura, impulso conservado según el ángulo, duración del buffer.

## Preguntas abiertas

1. ¿Variante A o B?
2. ¿Se muestra una guía de trayectoria? Ayuda a la lectura, pero puede quitar mérito.
3. ¿El tiempo se detiene o se ralentiza al tensionar?
4. ¿Se puede enganchar un trazo varias veces seguidas?
5. ¿Habrá soporte para mando? El diseño actual asume ratón.
