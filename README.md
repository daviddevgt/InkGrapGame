# Ink Grap

> **El manuscrito está vivo. Cada trazo es un camino. Cada movimiento es una decisión.**

Videojuego 2D de plataformas y movimiento de precisión sobre manuscritos japoneses y chinos, en Godot 4. Para PC (Steam) y Android (Google Play). Creado por daviddevgt.

## Estado

**En producción.** Ocho recorridos grandes sobre pergamino, con música, sonido y animación. Comprobado por programa; **pendiente de pruebas con personas y en un teléfono real** ([traspaso](docs/HANDOFF.md)).

## Requisitos

- Godot 4.7.2. Define `GODOT=/ruta/al/ejecutable`.
- `xvfb-run` para las pruebas que dibujan, en equipos sin pantalla.
- Para regenerar arte y audio: Python 3 con NumPy, SciPy y Pillow.
- Para Android: JDK 17, Android SDK y las plantillas de exportación de Godot.

```bash
./game/jugar.sh            # el juego
./game/probar.sh           # todas las comprobaciones
./game/editor.sh r1-01     # editor de páginas
./game/medir.sh            # rendimiento en tu pantalla
./game/publicar.sh         # paquetes firmados para Android (ver tienda/README.md)
./game/tools/resumen.py    # resumen de partidas
```

## Documentos

| Documento | Contenido |
|---|---|
| [Entrega 2](docs/design/entrega-2.md) | Travesía, cámara, Arco: qué cambió y qué falta |
| [Entrega 1](docs/design/entrega-1.md) | Diagnóstico inicial de producción |
| [Cámara](docs/design/camara.md) | Cómo encuadra y por qué no altera la precisión |
| [Criterios de calidad](docs/design/calidad.md) | Qué significa que algo esté terminado |
| [Pitch](docs/00-pitch.md) | Visión original |
| [Plan](docs/01-plan.md) | Etapas y fases |
| [Evaluación](docs/design/evaluacion.md) | Qué está demostrado y qué falta |
| [Dirección creativa](docs/design/direccion-creativa.md) | La identidad del juego |
| [Arquitectura](docs/design/arquitectura.md) | Cómo está construido |
| [Mecánicas](docs/design/mecanicas.md) | Arco, Corriente y cómo conviven |
| [Física y movimiento](docs/design/fisica-y-movimiento.md) | Parámetros, fórmulas y validación |
| [Tinta y materiales](docs/design/tinta-y-materiales.md) | Propiedades de la tinta y su representación |
| [Dirección artística](docs/design/direccion-artistica.md) | Papel, pigmentos, ilustración |
| [Animación](docs/design/animacion.md) | Movimiento, impacto, cámara, paisaje y transiciones |
| [Informe de animación](docs/design/animacion-informe.md) | Auditoría, resultados, rendimiento y pendientes |
| [Audio](docs/design/audio.md) | Diseño sonoro, sistema y mezcla |
| [Dirección musical](docs/design/audio-direccion.md) | Música e instrumentos (propuesta) |
| [Informe de audio](docs/design/audio-informe.md) | Qué se probó y qué falta |
| [Inventario de audio](docs/design/audio-inventario.md) | Recursos y procedencia |
| [Diseño de niveles](docs/design/diseno-de-niveles.md) | Progresión y variedad |
| [Rediseño de niveles](docs/design/rediseno-niveles.md) | Ocho recorridos construidos; sin probar con personas |
| [Iteración artística](docs/design/direccion-artistica-iteracion.md) | Aprobada y ejecutada; resultado pendiente de revisión |
| [Plan de producción](docs/design/roadmap.md) | Camino hasta Steam |
| [Decisiones](docs/design/decisiones.md) | Qué se decidió, por qué y qué falta |
| [Guía del prototipo](docs/design/prototipo.md) | Cómo jugarlo y evaluarlo |
| [Historial](docs/design/historial/) | Fase 1.1 y primera versión |

## Carpetas

- `game/`: código de producción.
- `tienda/`: materiales para Google Play.
- `audio/produccion/`: genera la música y los sonidos.
- `arte/produccion/`: pinta el título, la portada, el paisaje y las láminas de los recorridos.
- `prototype/`: versión 2 del prototipo, congelada.
- `prototype-v1/`: primera versión jugada, conservada para comparar.
