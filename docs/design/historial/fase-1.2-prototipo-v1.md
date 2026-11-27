> **Documento histórico** de la primera versión del prototipo (carpeta `prototype-v1/`). La guía vigente es [prototipo.md](../prototipo.md).

## Datos de las partidas del autor con la versión 1 (2026-11-26)

| Mecánica | Sala | Reutilizar | Intentos | Aciertos | Mejor racha |
|---|---|---|---|---|---|
| Arco | 1 | no | 20 | 3 | 1 |
| Arco | 1 | sí | 4 | 0 | 0 |
| Arco | 2 | no | 16 | 3 | 2 |
| Arco | 2 | sí | 3 | 0 | 0 |
| Arco (genérico) | 2 | sí | 3 | 0 | 0 |
| Corriente | 1 | no | 6 | 0 | 0 |
| Corriente | 1 | sí | 27 | 0 | 0 |
| Corriente | 2 | sí | 12 | 10 | 5 |
| Presión | 1 | no | 15 | 0 | 0 |
| Presión | 1 | sí | 13 | 0 | 0 |

Son pocos intentos, de una persona, con condiciones mezcladas. No permiten comparar mecánicas. Dos observaciones a vigilar: Corriente no se resolvió en la sala 1 y se resolvió casi siempre en la sala 2, lo que apunta a una dificultad muy desigual entre salas; y la prueba del reemplazo apenas se jugó.

# Fase 1.2: Prototipo en gris

**Estado:** en comparación. El autor ha jugado Arco; faltan Corriente, Presión y la prueba del reemplazo. No hay mecánica elegida.

## Ejecutar

```bash
./prototype/jugar.sh
```

## Controles

El juego no muestra instrucciones, para observar si cada interacción se entiende sola. El número de mecánica es la única etiqueta visible.

| Mecánica | Hipótesis | Cómo se juega |
|---|---|---|
| 1 | Arco | Clic para empezar. La gota se queda en el trazo que toca. Clic sobre ese trazo para elegir el agarre, arrastrar y soltar |
| 2 | Corriente | Mantener el botón para adherirse; soltar para salir |
| 3 | Presión | Clic para empezar. Ratón arriba/abajo regula la presión, sin mantener ningún botón |

| Tecla (facilitador) | Función |
|---|---|
| 1, 2, 3 | Cambiar de mecánica |
| Tab | Cambiar de sala |
| R | Reiniciar el intento |
| T | Mostrar u ocultar los tres últimos intentos |
| G | Prueba del reemplazo |
| X | Permitir reutilizar trazos |
| M | Marcar un momento satisfactorio |
| H | Ayuda |
| Esc | Salir |

## Equidad entre mecánicas

Comparten salas, objetivos, gravedad, tamaño de la gota, reinicio (0,45 s), rastros y registro. Cada una tiene respuesta visual propia para la acción, el contacto, la salida y el recorrido.

Las salas se eligieron con una búsqueda automática para que un jugador que actúa al azar acierte con una frecuencia parecida en las tres (20 000 intentos por caso):

| Sala | Arco | Corriente | Presión |
|---|---|---|---|
| 1 | 0,75 % | 0,77 % | 1,18 % |
| 2 | 1,58 % | 1,68 % | 1,68 % |

Esto demuestra que los objetivos **se pueden alcanzar** y que ninguna mecánica tiene una ventaja evidente de geometría. **No mide la dificultad para una persona.**

## Diferencias respecto a la fase 1.1

| Tema | Lo implementado | Motivo o consecuencia |
|---|---|---|
| Arco: contacto | La gota queda sujeta automáticamente al tocar un trazo | Hace falta que repose en la cuerda para disparar |
| Arco: tiempo al apuntar | No se compara tiempo detenido y corriendo | La gota está quieta y nada se mueve: no habría diferencia |
| Presión: control | Posición vertical absoluta del ratón, sin botón | La misma posición da siempre la misma presión |
| Salas | El segundo trazo es un arco convexo | Con trazos cóncavos la curva nunca exigía presión y H-C no tenía oportunidad |
| Prueba del reemplazo | Misma forma con grosor uniforme | Un raíl también puede curvarse |

## Hallazgos y límites conocidos

- **Huella:** ver la hipótesis anterior.
- **Prueba del reemplazo:** la única propiedad que hoy distingue un trazo de un raíl curvo es el grosor. Si no se percibe al jugar, el prototipo no pasa la prueba.
- En la sala 2, con grosor uniforme, un jugador al azar acierta cerca del 50 % en Corriente y Presión. El grosor cambia mucho el resultado, pero esa sala **no sirve para comparar** en modo genérico. Usar la sala 1.
- En Presión, la curva solo exige más de 0,2 de presión en el 7–10 % del recorrido (jugador al azar). Buena parte de su precisión está en regular el rozamiento y en cuándo soltar presión.
- Quitar la presión desprende la gota, así que Presión se solapa en parte con Corriente.
- En Arco se puede disparar a través del trazo que sujeta la gota.
- No se exige tocar el tercer trazo de cada sala.
- Sin sonido en las tres.
- Probado en pantalla virtual con renderizado por software; falta verlo en la pantalla real.

## Primera impresión del autor (2026-11-26)

- Arco se siente divertido y dio ganas de seguir jugando.
- Es una opinión sobre una sola de las tres mecánicas, de quien conoce las hipótesis.

## Hipótesis a explorar: la huella es parte de la obra

> El movimiento del jugador debería dejar una huella que forme parte de la obra. La precisión de cada movimiento debe transformar el resultado gráfico de la página. No basta con un efecto bonito.

Preguntas (**propuesta**):

- ¿Qué se ve distinto entre una ejecución precisa y una torpe que también llega a la meta?
- ¿El jugador puede leer en la huella qué hizo y qué cambiar?
- ¿La huella permanece solo con el éxito, o también con los fallos?
- ¿Estorba la lectura de los trazos?

Hoy la huella **no es equivalente**: Presión varía su grosor, Corriente la deja constante y Arco solo deja la línea de vuelo. No se modifica durante la comparación.

## Resumen de sesiones

```bash
./prototype/resumen.py
```

## Prueba del reemplazo en Arco: qué cambia con G

| Propiedad | Normal | Con G |
|---|---|---|
| Fuerza del disparo según grosor | de 0,85 a 1,15 | fija, cerca de 0,95 |
| Desvío hacia la perpendicular del trazo | mayor cuanto más grueso (8 % a 43 %) | fijo, cerca de 20 % |
| Estirado máximo: mayor en el centro que en los extremos | Sí | **Sí, no cambia** |

El grosor **no** modifica el estirado máximo, aunque la fase 1.1 hablaba de rigidez. La diferencia centro/extremos la tiene también una cuerda cualquiera.

## Protocolo de sesión (propuesta)

1. Alternar el orden entre sesiones: 123, 231, 312, 132, 213, 321.
2. Para cada mecánica:
   1. **Comprensión:** sala 1, sin explicar nada. Anotar cuándo entiende la acción. Si no la entiende en 3 minutos, explicarla y anotarlo.
   2. **Exactitud y causa:** tras varios fallos, preguntar "¿qué vas a cambiar?".
   3. **Repetibilidad:** después del primer acierto, 10 intentos más.
   4. **Transferencia:** sala 2. Contar intentos hasta el primer acierto.
   5. **Reemplazo:** sala 1 con G. Preguntar qué cambió.
3. Al terminar cada una: control sentido (1 a 5) y la maniobra más satisfactoria.
4. Al final: cuál quiere seguir jugando y por qué.

Observar además si el vuelo sin control produce precisión o frustración, y si prohibir la reutilización obliga a decidir o solo castiga.

El autor puede hacer una primera ronda para ajustar la física, pero conoce las hipótesis: su opinión no sustituye a la de otras personas.

## Registro

Cada sesión se guarda en `~/.local/share/godot/app_userdata/Ink Grap - Prototipo/sesiones/`, un intento por línea: mecánica, sala, resultado, duración, distancia mínima al objetivo, eventos y entradas.

## Comprobaciones automáticas

Desde `prototype/`, con `GODOT` apuntando al ejecutable:

| Comando | Comprueba |
|---|---|
| `$GODOT --headless --path . -s tests/test_sim.gd` | Reglas y determinismo |
| `$GODOT --headless --path . -s tests/solve.gd -- --n=20000` | Objetivos alcanzables (`--generic` para el reemplazo) |
| `$GODOT --headless --path . -s tests/demand.gd` | Cuánta presión exigen las curvas |
| `xvfb-run -a $GODOT --path . --rendering-driver opengl3 -s tests/test_input.gd` | Teclado, ratón y registro |
