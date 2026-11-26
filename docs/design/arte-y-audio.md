# Arte y audio

**Estado:** borrador. La paleta y las referencias vienen del pitch; las reglas de uso son **propuesta**.

## Paleta y uso

| Color | Hex | Uso propuesto |
|---|---|---|
| Tinta | `#171717` | Gota, trazos enganchables, peligros |
| Papel | `#EEE8D9` | Fondo |
| Bermellón | `#C74432` | Solo meta e información crítica |
| Grafito | `#9A958B` | Decoración no interactiva y rastro del intento anterior |

## Legibilidad

Trazos enganchables, peligros y decoración deben distinguirse **por forma además de color**. Los peligros y los trazos comparten tinta, así que hay que definir una forma propia para cada uno (por ejemplo, trazo continuo frente a salpicadura de bordes agudos).

## Técnica en Godot (a validar)

- Trazos como curvas (`Path2D`): la misma curva dibuja la tinta y calcula la física.
- Grosor variable y bordes irregulares mediante textura de pincel o shader.
- Papel como capa de textura estática.
- Decoración siempre con menor contraste que lo interactivo.

## Sonido

| Evento | Referencia | Información que da al jugador |
|---|---|---|
| Enganche | Golpe seco de pincel sobre papel | Confirmación del enganche |
| Tensión | Fricción y estiramiento | Fuerza acumulada (el tono sube) |
| Movimiento | Deslizamiento sutil | Velocidad |
| Liberación | Chasquido de tinta | Instante exacto de salida |
| Aterrizaje | Impacto húmedo y contenido | Calidad del aterrizaje |

La música acompaña la concentración y nunca tapa estos sonidos.

## Entregables de la fase 1.4

- Maqueta de una pantalla con papel, trazos, peligro, gota y meta.
- Una muestra por cada sonido.
- Registro de origen y licencia de cada recurso externo.
