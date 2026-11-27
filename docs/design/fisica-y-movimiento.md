# Física y movimiento

Especificación de `game/core/sim.gd` (igual que la versión 2 del prototipo, más la convergencia al contacto). Todos los valores son **iniciales**: se ajustan jugando.

## Modelo

- Integración propia a 120 pasos por segundo, sin el motor de física de Godot.
- La gota es un círculo; cada trazo, una curva Bézier cúbica muestreada en 72 segmentos con grosor variable.
- Mismas entradas, mismo resultado (comprobado en el mismo equipo y la misma compilación; **no** comprobado entre equipos).
- Página de 1280 × 800.

## Parámetros

| Parámetro | Valor | Decisión que genera |
|---|---|---|
| Gravedad | 1100 px/s² | Ritmo y arco de vuelo |
| Radio de la gota | 9 px | Tolerancia de contacto |
| Velocidad conservada al entrar | 92 % de la componente tangencial | Llegar paralelo conserva impulso |
| Rozamiento base | 0,08 /s | Deslizamiento en seco |
| Rozamiento por carga | 1,2 × carga × (1 − sequedad) /s | Grueso frena, seco corre |
| Zona muerta | 24 px | Separa Corriente de Arco |
| Arrastre máximo | 160 px | Límite de fuerza |
| Potencia | 5,0 px/s por px | Escala del disparo |
| Factor de carga | 0,7 (fino) a 1,3 (grueso) | Grueso dispara más |
| Pérdida en seco | 65 % | Seco apenas dispara |
| Reinicio | 0,45 s | Repetición |
| Duración máxima | 20 s de vuelo y recorrido por tramo; apuntar y esperar en un remate no cuentan (desde `VERSION` 5) | Corta intentos atascados sin meter prisa |

`carga` va de 0 (6 px) a 1 (30 px). `sequedad` va de 0 a 1 con una rampa en el 4 % de la longitud.

## Fórmulas

```text
Corriente:  v += g·tangente·dt ;  v -= v·(0,08 + 1,2·carga·(1−seco))·dt
Entrada:    v = (velocidad · tangente) · 0,92
Arco:       salida = −tirón·5,0·(0,7 + 0,6·carga)·(1 − 0,65·seco)
```

Velocidad máxima de disparo: 160 × 5,0 × 1,3 = 1040 px/s (trazo grueso y húmedo).

## Variables eliminadas respecto a la versión 1

| Variable | Motivo |
|---|---|
| Estirado máximo según la posición en el trazo | Es propia de cualquier cuerda y no se leía |
| Desvío del disparo hacia la perpendicular según grosor | Cambiaba la dirección sin que se viera por qué |
| Presión y exigencia de la curva | Mecánica descartada |

La **curvatura** influye solo a través de la tangente y de la pendiente. La **longitud** fija la ventana para decidir. El **sentido de la pincelada** no tiene efecto.

## Colisiones y aterrizaje

- Hay contacto cuando la distancia al eje es menor que el semigrosor más el radio.
- La gota queda en el lado desde el que llegó.
- No hay rebote: sin botón, atraviesa los trazos.
- Peligro, salir de la página o agotar el tiempo termina el intento.
- Aterrizaje: se registra la *alineación* (1 paralelo, 0 de frente).

## Criterios de validación

| Criterio | Cómo se comprueba | Estado |
|---|---|---|
| Determinismo | `tests/test_sim.gd` | Cumple |
| Reglas de cada modo | `tests/test_sim.gd` | Cumple |
| Efecto de carga y sequedad | `tests/test_sim.gd` | Cumple |
| Propósito de cada sala | `tests/solve.gd` | Cumple |
| Cambios pequeños dan resultados proporcionados | Analizar dispersión en los registros | Pendiente |
| Se percibe el efecto del grosor y la sequedad | Pruebas con personas | Pendiente |
| Latencia de entrada aceptable | Pantalla real | Pendiente |
| Sin atravesar trazos a alta velocidad | Prueba específica | Pendiente |
