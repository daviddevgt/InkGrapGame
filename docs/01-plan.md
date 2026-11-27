# Plan del proyecto

> El plan vigente y su estado están en el [plan de producción](design/roadmap.md). Esta página conserva la definición original de las etapas.

El proyecto tiene dos etapas. El detalle hasta el lanzamiento está en la [hoja de ruta](design/roadmap.md).

 La segunda no empieza hasta cumplir el criterio de salida de la primera.

## Etapa 1: Diseño

**Objetivo:** definir el juego con suficiente detalle para construirlo y demostrar que el movimiento es satisfactorio por sí solo.

El pitch exige validar la mecánica antes de añadir contenido, y eso no se puede comprobar solo en papel. Por eso esta etapa incluye un **prototipo desechable**: código rápido que no pasa a producción. Empieza en gris y recibe una representación artística antes de la fase 1.5.

| Fase | Trabajo | Entregable |
|---|---|---|
| 1.1 Mecánica en papel | Definir y comparar hipótesis de interacción, reglas y pruebas | [mecanicas.md](design/mecanicas.md) aprobado |
| 1.2 Prototipo en gris | Comparar las hipótesis en Godot | Interacción elegida y valores de física |
| 1.3 Niveles | Bocetar y probar en gris los cinco desafíos | [diseno-de-niveles.md](design/diseno-de-niveles.md) aprobado |
| 1.4 Arte y audio | Maqueta de una pantalla y muestras de sonido | [direccion-artistica.md](design/direccion-artistica.md) aprobado |
| 1.5 Validación | Pruebas con personas, sobre el prototipo con arte cercano al final | Resultados y decisión: seguir o rediseñar |

### Requisito de la fase 1.5

El prototipo se prueba con una representación visual suficientemente cercana a la dirección artística final, para comprobar que la estética no dificulta entender la mecánica.

### Criterio de salida

Los umbrales son **hipótesis** y se revisan con los resultados de las pruebas. Punto de partida: 5 personas que no conozcan el juego.

| Criterio del pitch | Cómo se comprueba | Umbral (hipótesis) |
|---|---|---|
| Comprensión | Ven 10 segundos de juego y explican la acción principal | 4 de 5 aciertan |
| Lectura | Antes de soltar, señalan hacia dónde irá la gota | 4 de 5 aciertan la dirección tras unos minutos de juego |
| Aprendizaje | Intentos para superar un mismo desafío | Bajan al repetirlo en 4 de 5 |
| Satisfacción | Pueden seguir o dejarlo tras superar la maniobra difícil | 3 de 5 siguen por voluntad propia |
| Identidad | Ven la maqueta sin logotipo, junto a capturas de otros juegos, más tarde | 4 de 5 la reconocen |

Si no se cumplen, se rediseña la mecánica y se repite la prueba.

## Etapa 2: Desarrollo a producción

**Objetivo:** llevar el diseño validado a una versión publicada. Se detallará al cerrar la etapa 1.

| Fase | Trabajo | Salida |
|---|---|---|
| 2.1 Base técnica | Repositorio, estructura Godot, pruebas y compilación automática | Cada cambio genera un ejecutable |
| 2.2 Vertical slice | Mecánica definitiva, cinco desafíos, arte y sonido | Slice jugable de principio a fin |
| 2.3 Producción | Contenido adicional, menús, guardado y opciones | Contenido completo |
| 2.4 Calidad | Rendimiento, controles, accesibilidad, errores | Versión candidata |
| 2.5 Lanzamiento | Exportación, página de tienda, publicación | Juego publicado |
| 2.6 Soporte | Parches según los informes | Versiones estables |

Pendiente de decidir para la etapa 2: plataformas de PC (Linux, Windows, macOS), tienda, precio y alcance después del slice.
