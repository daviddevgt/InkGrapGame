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

## Comprobado y no comprobado

Comprobado por programa en el recorrido: la gota siempre en pantalla, sin saltos (máximo ≈1100 px/s), la meta siguiente visible desde cada descanso. **No comprobado:** comodidad, mareo y si permite anticipar. Requiere personas.
