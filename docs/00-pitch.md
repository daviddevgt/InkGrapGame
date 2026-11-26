# Ink Grap — Game Pitch

> **The manuscript is alive. Every stroke is a path. Every movement is a decision.**

## 1. High Concept

**Ink Grap** es un videojuego independiente de plataformas y movimiento de precisión en 2D, ambientado en un manuscrito japonés que parece estar vivo.

El jugador controla una pequeña forma de tinta que debe desplazarse a través de páginas ilustradas, utilizando los trazos del propio manuscrito para impulsarse, cambiar de dirección y atravesar espacios peligrosos.

No se trata de moverse rápido sin pensar. Se trata de aprender a dominar una habilidad difícil: interpretar el movimiento, calcular trayectorias y ejecutar cada acción con precisión milimétrica.

El objetivo es que cada movimiento exitoso se sienta aprendido, no regalado.

## 2. La experiencia central

**Fantasía del jugador:** dominar una técnica de movimiento que inicialmente parece imposible.

El jugador debe experimentar tres etapas:

1. **Desorientación:** el movimiento exige atención. Cada error revela algo sobre la física y el entorno.
2. **Aprendizaje:** comienza a reconocer trayectorias, anticipar impulsos y comprender cómo interactuar con los trazos.
3. **Dominio:** ejecuta movimientos precisos, encadena acciones y atraviesa desafíos que antes parecían imposibles.

La satisfacción no viene de desbloquear una habilidad más poderosa, sino de descubrir que el jugador se ha vuelto mejor.

## 3. La mecánica principal

### Movimiento mediante trazos de tinta

El manuscrito contiene trazos que funcionan como elementos físicos del mundo.

El jugador puede interactuar con ellos para modificar su trayectoria y desplazarse por el escenario.

La mecánica gira alrededor de cuatro acciones:

- **Enganchar:** conectar la forma de tinta con un trazo disponible.
- **Tensionar:** controlar la trayectoria y preparar el movimiento.
- **Soltar:** elegir el instante exacto para liberar el impulso.
- **Aterrizar:** controlar la dirección y precisión del siguiente movimiento.

La geometría de cada trazo importa. Su longitud, curvatura y orientación condicionan las posibilidades de movimiento.

La habilidad del jugador está en leer el escenario y ejecutar la combinación correcta.

### Principio de diseño

El juego debe ser fácil de comprender visualmente, pero difícil de dominar.

No queremos que la dificultad provenga de controles arbitrarios, sino de la precisión necesaria para utilizarlos correctamente.

## 4. Dirección artística

**Japanese woodblock printing · Ink · Handmade paper**

El mundo debe sentirse como un manuscrito ilustrado que ha adquirido vida propia.

La identidad visual toma inspiración de los grabados japoneses tradicionales, la caligrafía y las imperfecciones de los materiales artesanales.

### Lenguaje visual

- Textura de papel artesanal.
- Tinta negra con variaciones de densidad.
- Trazos de pincel con bordes irregulares.
- Composiciones inspiradas en grabados japoneses.
- Espacios negativos utilizados como parte del diseño.
- Imperfecciones de impresión y superposición de pigmentos.
- Ilustraciones que parecen cambiar sutilmente cuando el jugador interactúa con ellas.

### Paleta inicial

| Elemento | Color |
|---|---|
| Tinta principal | `#171717` |
| Papel envejecido | `#EEE8D9` |
| Bermellón | `#C74432` |
| Grafito | `#9A958B` |

El bermellón debe utilizarse con intención, no como un color decorativo constante.

### Regla artística

El juego no debe parecer una acuarela genérica ni un escenario de fantasía con filtros de papel.

Cada elemento debe sentirse dibujado, impreso o escrito dentro del mismo manuscrito.

## 5. El mundo: un manuscrito vivo

El escenario no es simplemente un conjunto de niveles decorados con papel.

Es un manuscrito que parece tener voluntad propia.

Sus ilustraciones pueden reaccionar al movimiento del jugador. Los trazos pueden extenderse, deformarse o cambiar de posición. Las composiciones pueden revelar nuevas rutas a medida que se avanza.

El entorno debe conservar una sensación de misterio sin depender de una explicación narrativa extensa.

**El manuscrito es el mundo, el lenguaje visual y parte fundamental de la mecánica.**

## 6. Diseño de niveles

Los niveles deben funcionar como pequeños desafíos de habilidad.

Cada uno introduce una situación espacial que obliga al jugador a comprender mejor el movimiento.

Ejemplos de situaciones:

- Calcular el momento exacto para soltar un trazo.
- Aprovechar una curva para cambiar la dirección del impulso.
- Encadenar varios enganches sin tocar una superficie peligrosa.
- Atravesar una abertura con un margen mínimo de error.
- Mantener el control después de una aceleración.
- Encontrar una trayectoria alternativa mediante una ejecución más precisa.

La dificultad debe crecer mediante nuevas combinaciones de situaciones conocidas, no mediante la acumulación constante de mecánicas.

## 7. Pilares del diseño

### 1. Precision over speed

La precisión importa más que la velocidad. El jugador debe sentir que controla cada movimiento.

### 2. Mastery through repetition

Los errores deben enseñar. Repetir un desafío debe permitir experimentar una mejora perceptible.

### 3. Art is gameplay

La tinta no es una decoración aplicada sobre el juego. Sus propiedades visuales y físicas deben formar parte de la experiencia.

### 4. Less, but better

Una mecánica central, bien ejecutada, vale más que una colección de habilidades secundarias.

### 5. Readable difficulty

Los desafíos pueden ser difíciles, pero el jugador siempre debe poder entender por qué falló.

## 8. Alcance del proyecto

**Formato:** videojuego indie para PC.

**Motor:** Godot 4.

**Tecnología visual:** 2D puro, renderizado mediante técnicas de dibujo vectorial y composición 2D.

**Alcance inicial:** pequeño y realizable por un desarrollador independiente.

### Primer vertical slice

- Un personaje controlable.
- Una mecánica principal de movimiento.
- Un escenario inspirado en un manuscrito japonés.
- Un conjunto reducido de interacciones con tinta.
- Cinco desafíos diseñados alrededor de la precisión.
- Efectos visuales y sonoros integrados con cada acción.
- Una curva de aprendizaje que permita comprobar si dominar el movimiento resulta satisfactorio.

No se necesitan múltiples biomas, árboles de habilidades, jefes, inventarios ni sistemas RPG para validar el concepto.

## 9. Identidad sonora

El sonido debe reforzar la sensación física de interactuar con tinta y papel.

Referencias sonoras:

- Enganche: golpe seco de pincel sobre papel.
- Tensión: fricción y estiramiento.
- Movimiento: deslizamiento sutil.
- Liberación: chasquido breve de tinta.
- Aterrizaje: impacto húmedo y contenido.

La música debe acompañar la concentración, sin competir con la lectura del movimiento.

## 10. Qué NO es Ink Grap

Para proteger su identidad, el proyecto evita deliberadamente:

- Ser otro plataformas de fantasía con un personaje adorable.
- Depender de una historia extensa para justificar su mundo.
- Utilizar partículas y efectos luminosos como sustitutos de identidad artística.
- Añadir habilidades que diluyan la mecánica principal.
- Confundir dificultad con frustración.
- Construir escenarios visualmente complejos que dificulten leer las trayectorias.

## 11. Criterio de éxito

El concepto todavía debe demostrar que su mecánica es suficientemente interesante y diferenciada.

Antes de ampliar el proyecto, el prototipo debe superar estas pruebas:

- **Comprensión:** una persona entiende la acción principal al observar unos segundos de juego.
- **Lectura:** puede anticipar razonablemente qué ocurrirá al interactuar con un trazo.
- **Aprendizaje:** después de varios intentos, mejora su ejecución.
- **Satisfacción:** completar una maniobra difícil produce una sensación clara de dominio.
- **Identidad:** una captura del juego resulta reconocible sin depender de su logotipo.

Si el movimiento no resulta satisfactorio por sí solo, el proyecto debe rediseñar su mecánica antes de añadir contenido.

---

## La visión

**Ink Grap trata sobre dominar el movimiento dentro de un mundo dibujado.**

Un juego donde la tinta no solo representa el mundo: define sus posibilidades.

Un manuscrito que parece respirar. Un movimiento que exige precisión. Una habilidad que se conquista mediante práctica.

**Simple de entender. Difícil de dominar. Imposible de confundir con otro mundo.**
