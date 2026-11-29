# Informe de la revisión de animación (2026-11-28)

**Nadie ha jugado esta versión.** Lo revisado son grabaciones y capturas con render por software; la fluidez y la comodidad en pantalla real están sin comprobar. Diseño: [animacion.md](animacion.md).

## Auditoría: cómo estaba

| Área | Había | Faltaba o fallaba |
|---|---|---|
| Reposo | Respiración de un ritmo, parpadeo cada 3,4 s exactos | Gestos, miradas, variación |
| Apuntado | Inclinación, compresión, marcas de tensión | Progresión y acumulación |
| Salida | Estirón y estela corta | La gota saltaba hasta 72 px al soltar; fuerza poco distinguible |
| Corriente | Estirón fijo | Relación con la velocidad, contacto con el trazo |
| Vuelo | Un solo estado | Subida, cima, caída |
| Contacto | Un aplastamiento y nueve círculos en corona | Intensidad, dirección, respuesta del trazo |
| Derrota | Postura de dolor congelada 0,45 s | Ningún efecto de la propia gota |
| Descanso, reinicio | Cambio instantáneo de sitio | Transición |
| Cámara | Muelle, presentación, vista previa, final | Anticipación que no saltara, inercia del zoom, impacto |
| Paisaje | Inmóvil; solo latían la mancha y el sello | Todo |
| Menús | Cambios instantáneos | Transiciones |
| Errores | — | En pausa y tras un fallo la gota vibraba entre dos posiciones |

## Qué cambió

Los nueve bloques del encargo están hechos: arquitectura, protagonista, Arco y Corriente, contactos y llegadas, cámara, efectos, paisaje, transiciones y pruebas. El detalle está en [animacion.md](animacion.md).

| Archivos | Cambio |
|---|---|
| `view/motion.gd`, `view/ink_fx.gd`, `view/ambient.gd`, `app/wash.gd`, `view/shaders/wash.gdshader` | Nuevos |
| `view/hero_view.gd` | Reescrito |
| `view/level_view.gd`, `view/camera_rig.gd` | Sucesos, estela, sellos, impacto |
| `app/main.gd`, `app/ui.gd`, `app/game_screen.gd` | Transiciones, botones, pausa |
| `content/ambiente.json`, `arte/efectos/` | Datos y texturas nuevos |
| `arte/produccion/efectos.py`, `ambiente.py` | Nuevos |
| `tests/test_anim.gd`, `tools/anim_demo.gd`, `anim_bench.gd`, `ambient_shots.gd`, `trace.gd` | Nuevos; `probar.sh` ejecuta la prueba nueva |
| `tools/hero_sheet.gd` | Adaptado |

## Comparaciones y grabaciones (`vistas/animacion/`, locales, fuera del repositorio)

| Archivo | Contenido |
|---|---|
| `comparativa.mp4` | Antes (izquierda) y después (derecha), mismas entradas, 66 s |
| `protagonista-primer-plano.mp4` | Primer plano ampliado, antes y después, a media velocidad |
| `despues.mp4` | Versión nueva a 1280 × 800 |
| `paisaje.mp4` | Un rincón de cada recorrido en movimiento |
| `01`–`08*.jpg` | Fotogramas antes (arriba) y después (abajo): reposo, arco, contacto, vuelo, Corriente, llegada, derrota y reinicio, victoria |
| `09`–`11*.jpg` | Paisaje, faroles y transición |
| `hoja-protagonista.png` | Posturas |

El antes es el estado del árbol de trabajo al empezar, no el último commit. Las grabaciones no tienen sonido.

## Pruebas

| Comprobación | Resultado |
|---|---|
| `probar.sh` antes | 336 comprobaciones, 0 fallos |
| `probar.sh` después | 378 comprobaciones, 0 fallos (42 son de animación) |
| Huella paso a paso de las ocho soluciones, antes y después | Idéntica |
| La misma huella con el juego completo animando | Idéntica en los ocho |
| `core/`, páginas, soluciones y láminas | Sin cambios (sumas SHA-256) |
| Sucesos de las escenas grabadas | Los mismos 65, en el mismo fotograma |
| Muelles, protagonista, cámara y efectos a distintas tasas de refresco | Coinciden |

## Rendimiento

`tools/anim_bench.gd`, render por software (llvmpipe), 4 núcleos, 300 fotogramas por recorrido. **No representa una GPU real.**

| Media de los ocho | Antes | Después |
|---|---|---|
| Fotograma completo | 9,49 ms | 9,24 ms |
| Lógica de la vista (`_process`) | 0,056 ms | 0,122 ms |
| CPU de dibujo medida por el motor | 4,62 ms | 6,94 ms |
| Órdenes de dibujo, máximo por recorrido | 458–561 | 248–352 |
| Nodos / memoria | 212 / 53,2 MB | 214 / 54,0 MB |

El fotograma completo no empeora y la memoria no crece entre vueltas. La CPU de dibujo sube unos 2,3 ms en esta medida y **no he identificado la causa**: quitar el ambiente no la reduce. Conviene medir en la máquina real con `./game/medir.sh`, sobre todo antes de Android. En la grabación de escenas (modo vídeo) esa misma cifra pasó de 5,1 a 9,2 ms.

## Límites y pendientes

1. **Rebote y suelo:** no existen en la física. No se añadieron; solo hay recuperación elástica.
2. **Anticipación del disparo:** es la postura de apuntado; no se retrasa la salida.
3. **Desfase visual:** al soltar un arco, el dibujo alcanza a la posición real en una décima de segundo; en las llegadas, en unas dos. La colisión es la de siempre, pero conviene comprobar jugando que no confunde.
4. ~~**Faroles y bambú:** inmóviles.~~ Resuelto el mismo día en una segunda entrega con un sombreador de viento, sin repintar ([animación](animacion.md#paisaje)). Los ramilletes superpuestos se retiraron.
5. **Efectos sutiles:** a tamaño real (la gota mide unos 18 px) parpadeos, miradas y salpicaduras suaves se ven poco. Las cascadas siguen discretas sobre el papel claro.
6. **Paisaje:** revisado en un punto por recorrido, no en los recorridos enteros.
7. **Sacudida de cámara:** sin ajuste propio; se apaga con «reducir efectos».
8. **Sonido:** no se sincronizó nada nuevo con los efectos (ráfagas, gestos, transiciones).
9. **Sin probar:** GPU real, Android, mando físico y personas.
