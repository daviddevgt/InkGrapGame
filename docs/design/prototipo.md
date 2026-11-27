# Guía del prototipo (versión 2)

**Estado:** construido y comprobado de forma automática. **Nadie lo ha jugado.** La versión 1, la que el autor jugó, está en `prototype-v1/`.

## Ejecutar

```bash
./prototype/jugar.sh       # versión 2
./prototype-v1/jugar.sh    # versión 1: Arco original, Corriente y Presión
```

## Controles

En los tres modos: **mantener** para adherirse y **soltar** para salir.

| Tecla | Función |
|---|---|
| 1 / 2 / 3 | Arco / Corriente / Combinado |
| Tab, Mayús+Tab | Sala siguiente o anterior |
| R | Reiniciar |
| G | Prueba del reemplazo |
| V | Papel y pincel, o gris |
| T | Huellas y rastros |
| X | Permitir reutilizar trazos |
| M | Marcar un momento satisfactorio |
| H | Ayuda |
| Esc | Salir |

Para comparar, dejar **X** y **G** apagadas salvo en su prueba.

## Qué se quiere saber

| Pregunta | Prueba | Qué observar |
|---|---|---|
| ¿Son satisfactorias las dos? | Modos 1 y 2 en las salas 2 y 1 | Ganas de repetir, momentos marcados |
| ¿Domina una? | Modo 3 en la sala 4 | Con qué acciones acierta; si evita una |
| ¿Mejor separadas o combinadas? | Comparar modo 3 con 1 y 2 | Confusión, anclajes involuntarios, maniobras nuevas |
| ¿La tinta aporta? | Salas 1 a 3, con y sin G | Si cambia dónde ancla o cuándo suelta |
| ¿Entiende por qué falla? | Tras cada fallo: "¿qué vas a cambiar?" | Si lo hace y si acierta la causa |
| ¿Hay dominio? | 20 intentos por sala y volver más tarde | Distancia al objetivo, rachas |
| ¿Transfiere? | Sala 4 al final | Intentos hasta el primer acierto |
| ¿El arte estorba? | Alternar V | Errores al leer grosor o zonas secas |

## Protocolo

1. Sin explicar controles. Si a los 3 minutos no los entiende, explicarlos y anotarlo.
2. Alternar entre participantes el orden de los modos 1 y 2; el 3 después de ambos, y en algunas sesiones primero.
3. Recorrer salas: 1 (Corriente), 2 (Arco), 3 (Combinar) y 4 (Transferencia). Las salas 1 a 3 no se pueden resolver bien con todos los modos; avisar de que se puede pasar a otra.
4. Preguntar al final de cada modo: control sentido (1 a 5) y mejor maniobra.

Las estadísticas automáticas no eligen ganadora.

## Registro

```bash
./prototype/resumen.py
```

Los registros están en `~/.local/share/godot/app_userdata/Ink Grap - Prototipo/sesiones_v2/`. No son comparables con los de la versión 1: la física cambió.

## Comprobaciones

Desde `prototype/`, con `GODOT` apuntando al ejecutable:

| Comando | Comprueba |
|---|---|
| `$GODOT --headless --path . -s tests/test_sim.gd` | Reglas, tinta y determinismo |
| `$GODOT --headless --path . -s tests/solve.gd` | Propósito de cada sala (`-- --generic` para el reemplazo) |
| `xvfb-run -a $GODOT --path . --rendering-driver opengl3 -s tests/test_input.gd` | Teclado, ratón y registro |
| `xvfb-run -a $GODOT --path . --rendering-driver opengl3 -s tests/shot.gd -- --out=CARPETA` | Capturas |
