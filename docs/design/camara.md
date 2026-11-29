# Cámara

`game/view/camera_rig.gd`. Solo afecta a lo que se ve.

## Regla que protege la precisión

La simulación recibe el puntero en **píxeles de pantalla** y usa únicamente la diferencia entre donde se pulsó y donde está. Mover o escalar la cámara **no cambia el tirón ni el resultado**. El indicador de tiro se dibuja en tamaño de pantalla, tal como se mueve la mano.

## Comportamiento

| Situación | Encuadre |
|---|---|
| Siempre | Rectángulo que contiene la gota, su avance previsto (0,3 s, máx. 260 px) y la meta del tramo, con 170 px de aire |
| No cabe todo | Se mira desde la gota hacia la meta |
| Apuntando | Se abre sitio hacia donde saldrá el disparo y se mueve más despacio |
| Fallo | Vuelve deprisa al descanso, sin bloquear la entrada |
| Seguridad | La gota no sale del 82 % central; la vista no sale del manuscrito |
| Presentación | El rollo se despliega entero (1,6 s) y viaja al inicio (1,5 s); cualquier pulsación la salta |
| Final | Se aleja hasta ver la obra completa |
| Reducir efectos | Sin presentación; cambios de encuadre inmediatos donde procede |
| Página de una pantalla | Fija |

Zoom entre 0,56 y 1. Sigue con un muelle sin rebote, para que un cambio brusco de meta no produzca tirones.

El rollo se desenrolla hasta 900 px más allá de la meta actual; al descansar, sigue abriéndose.

## Zoom del jugador (pedido por el autor, sin validar)

| Control | Efecto |
|---|---|
| Rueda abajo, `-`, LB | Aleja un paso (15 %) |
| Rueda arriba, `+`, RB | Vuelve un paso hacia el encuadre automático |

Es un factor entre 0,5 y 1 sobre el encuadre automático o de zona: puede bajar del zoom mínimo de 0,56, pero nunca enseña fuera del manuscrito ni acerca más de lo automático. Se mantiene entre intentos, descansos y páginas hasta cerrar el juego. No afecta a la presentación, la vista previa ni el final. En páginas de una pantalla no hace nada. No cambia la física ni el alcance del disparo. Al alejar, el rollo se despliega hasta donde alcanza la vista.

## Zonas por tramo (rediseño, sin validar)

Una página puede describir en `views`, para cada tramo, zonas de encuadre y una vista previa.

| Pieza | Efecto |
|---|---|
| `zones[].area` | La zona manda mientras la gota está dentro |
| `x`, `y` | Eje fijo; si falta, acompaña a la gota con `lead` y la velocidad |
| `zoom` | Nunca por debajo del mínimo general |
| Apuntando | El encuadre de zona no depende del tirón: la vista no se mueve al tensar |
| `preview` | Tras un descanso, panorámica hasta esa región y vuelta (2,5 s); cualquier pulsación la salta; sin ella con «reducir efectos» |

La regla de precisión no cambia: el tirón se mide en píxeles de pantalla.

## Inercia e impacto (2026-11-28, sin validar)

La anticipación usa la velocidad suavizada y mira algo más abajo al caer; el zoom arranca y frena. En golpes fuertes, salidas potentes, derrota contra mancha, descansos y sello final la imagen se sacude un máximo de 5 px durante 0,34 s y se acerca hasta un 1,6 %. Nunca al apuntar ni con «reducir efectos». No cambia la medida del puntero. Detalle en [animación](animacion.md).

## Comprobado y no comprobado

Comprobado por programa en el recorrido: la gota siempre en pantalla, sin saltos (máximo ≈1100 px/s), la meta siguiente visible desde cada descanso. **No comprobado:** comodidad, mareo y si permite anticipar. Requiere personas.
