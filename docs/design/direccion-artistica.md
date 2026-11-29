# Dirección artística

Referencia: manuscritos japoneses y chinos, grabado en madera, caligrafía e ilustración artesanal. No una acuarela genérica.

**Estado:** las indicaciones del autor están **APROBADAS como dirección**. Valores, paleta y composición son **PROPUESTA**. La fase 1.4 sigue abierta.

## Principios

1. La página es el mundo: cada elemento parece dibujado, impreso o escrito en ella.
2. El espacio vacío es composición.
3. La lectura jugable manda: lo interactivo tiene el mayor contraste.
4. Forma antes que color: nada se distingue solo por el color.

## Papel (indicado por el autor)

No blanco: marfil y beige cálidos, algo amarillentos; variaciones de antigüedad, fibras, irregularidades y zonas algo más oscuras, sin parecer sucio.

| Capa | Valor actual en `paper.gdshader` |
|---|---|
| Base | `#E9DAB6` |
| Manchas cálidas | hacia `#DBC291` |
| Zonas claras | hacia `#F2EBD1` |
| Bordes envejecidos | hacia `#BD9E6E` |
| Fibras | tres direcciones, contraste bajo |

El `#EEE8D9` del pitch queda como referencia a comparar. Las fibras actuales pueden estar demasiado marcadas.

## Tinta (indicada por el autor)

Pinceladas con grosor variable, bordes orgánicos, cobertura incompleta, huecos, densidad variable, extremos secos y concentraciones de pigmento. Ver [tinta-y-materiales.md](tinta-y-materiales.md).

## Pigmentos

Nombres tradicionales con base documentada; los valores en pantalla son aproximaciones propuestas.

| Pigmento | Referencia | Color propuesto | Función propuesta |
|---|---|---|---|
| Tinta de carbón | *sumi* / *mo* | `#171717` | Todo lo interactivo y los peligros |
| Bermellón | *shu*, cinabrio | `#C74432` | Meta e información crítica |
| Índigo | *ai* | `#2F4A6B` | Huella del jugador |
| Azurita | *gunjō* | `#2E5C8A` | Ilustración: cielo, agua |
| Malaquita | *rokushō* | `#4F7A5E` | Ilustración: montañas, vegetación |
| Ocre | tierras | `#A9793D` | Ilustración: ramas, tierra |
| Blanco de concha | *gofun* | `#F4F0E4` | Realces, nieve, flores |
| Grafito | del pitch | `#9A958B` | Trazo ya usado y rastros |

- Un color no define una mecánica.
- Las ilustraciones usan pigmentos aguados, con menos contraste que lo jugable.
- La huella índigo debe revisarse junto a la azurita para que no se confundan.

## Tipografía (propuesta, implementada)

| Uso | Fuente | Razón |
|---|---|---|
| Nombre del juego | Letras propias, pintadas | Ninguna fuente revisada tenía presión, cerdas ni blanco volante |
| Menús, botones, indicaciones y textos | Letra propia «Ink Grap Pincel», pintada con el mismo pincel (2026-11-28) | El autor pidió letra dibujada a mano, como el título |
| Texto de licencias y signos que falten | Shippori Mincho Medium | Legible en texto largo y pequeño |

Botones, hojas, casillas y deslizadores son piezas pintadas (`arte/produccion/interfaz.py`). El elegido se moja en bermellón; lo que no cambia de fondo lleva un marco bermellón.

Shippori Mincho tiene licencia SIL OFL 1.1 ([detalle](../../game/fuentes/README.md)); es de autoría japonesa y el estilo *mincho* procede de la imprenta china de época Ming.

## Pintura (propuesta, implementada)

Todo el arte sale de un [taller propio](../../game/arte/README.md): pincel de cerdas con presión y pincel seco, aguadas con borde húmedo y granulado. Reglas de composición: cada árbol o edificio **se apoya** en roca, loma u orilla; el plano cercano tapa al lejano; el menú ocupa un vacío reservado; en las páginas el paisaje queda más pálido que lo jugable.

## Ilustraciones

| Elemento | Papel en la composición |
|---|---|
| Montañas y nubes | Fondo y sensación de escala |
| Ramas y árboles | Enmarcan sin cruzar trayectorias |
| Animales | Reacciones sutiles al paso del jugador |
| Sellos | Meta y registro de logros |
| Arquitectura y ornamento | Identidad de cada capítulo |

Capas, de atrás adelante: papel → ilustración tenue → huella → trazos y peligros → gota y meta → interfaz.

Producción realista (**propuesta**): una biblioteca pequeña de elementos reutilizables, compuestos de forma distinta en cada página, antes que una ilustración completa por nivel. Está pendiente decidir quién la dibuja.

## Láminas de los recorridos (implementado 2026-11-27)

**Aprobado:** `r2-01` es el estándar; cada recorrido tiene composición propia en el mismo lenguaje ([plan y resultado](direccion-artistica-iteracion.md)). Oficio común: masas que se tapan sin transparentarse, apoyos que nacen del paisaje, textura de pincel según la roca, niebla en reserva, aire alrededor de las manchas y arquitectura bajo el trazo pisable.

## El rollo (implementado en la travesía)

**Aprobado:** es el formato de todos los niveles ([detalle](diseno-de-niveles.md)).

El nivel es un manuscrito horizontal que se recorre por partes, montado en seda, con la parte sin recorrer aún enrollada.

| Rasgo del rollo | Uso en el juego |
|---|---|
| Se mira por tramos, desenrollando | Descansos que abren la sección siguiente |
| Progresión en el espacio y el tiempo | De la cumbre al río |
| Zonas densas y vacíos de agua y niebla | Alternancia entre tramos técnicos y respiro |
| Visión cercana y de conjunto | Cámara de juego y alejamiento final |
| Montura, junturas de papel, sellos | Marco, ritmo y cierre |

Referencias: [rollos chinos (Metropolitan Museum)](https://www.metmuseum.org/en/essays/chinese-handscrolls), [colofones y apertura por secciones](https://www.metmuseum.org/perspectives/chinese-handscroll-colophon), y *Mil li de ríos y montañas* de Wang Ximeng ([comentario](https://www.dailyartmagazine.com/one-thousand-li-of-rivers-and-mountains/)). La investigación sobre *emakimono* japonés y técnicas de textura (*cun*) **está pendiente**: la búsqueda no dio resultados útiles.

### Integración entre dibujo y juego

| Trazo jugable | Motivo que cuelga de él |
|---|---|
| Lomo de montaña | Aguada y texturas bajo el trazo |
| Rama de pino | Tronco, ramillas y agujas |
| Tablero de puente | Pilotes hacia el agua |
| Alero de pabellón | Columnas y suelo |

**Legibilidad:** solo lo jugable usa tinta negra densa. El escenario se pinta con pigmentos aguados y queda por debajo de los trazos. El escenario se pinta una vez en textura.

**Límites:** el paisaje se compone por regla con 21 ilustraciones, así que se repiten; sin animales terrestres, escritura ni animación. Falta la dirección de un ilustrador.

## La huella como obra (hipótesis importante del autor)

El movimiento deja una huella que forma parte de la obra, y su precisión transforma la página.

Hoy: el último acierto queda en índigo, más grueso donde la gota iba despacio. Es un primer experimento, no la solución. Falta definir qué distingue visualmente una ejecución precisa de una torpe y si la huella permanece entre intentos.

## Composición de una página (propuesta)

Una idea jugable por página; recorrido legible de un vistazo; meta como sello; márgenes libres; ninguna ilustración con forma de pincelada interactiva.

## Referencias a estudiar

- *Manual de pintura del jardín del grano de mostaza* (primera parte, 1679), grabado en color: ficha del [Metropolitan Museum](https://www.metmuseum.org/art/collection/search/63331). Revisar la licencia de cada imagen antes de usarla.
- [Pigmentos en pintura japonesa tardía](https://asia-archive.si.edu/wp-content/uploads/2017/06/Fitzhugh-Pigments-in-later-Japanese-Paintings.pdf) (Smithsonian).
- [Estudio sobre el *gofun*](https://revistas.ucm.es/index.php/ARIS/en/article/view/100593).

No copiar obras: estudiar su construcción.
