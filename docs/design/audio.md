# Diseño sonoro y sistema de audio

**Estado:** primera entrega integrada. Comprobada por programa; **sin escuchar por personas**. Música: [dirección](audio-direccion.md). Recursos: [inventario y procedencia](audio-inventario.md). Pruebas: [informe](audio-informe.md).

## Principios

1. Material antes que señal: pincel, tinta, seda, madera y papel. Sin pitidos ni láseres.
2. Cada diferencia audible debe informar de algo.
3. La música nunca tapa la jugada.

## Efectos y qué informan

| Suceso | Sonido | Cambia con | Información |
|---|---|---|---|
| Contacto / aterrizaje | Golpe de tinta (3 materiales × 3 tomas) | Material, ángulo, velocidad | Dónde y cómo caíste |
| Recorrer grueso | Roce grave con burbujas | Velocidad | Tinta cargada |
| Recorrer fino | Roce claro | Velocidad | Poca carga |
| Recorrer seco | Raspado de fibras | Velocidad | Pincel seco |
| Anclar | Madera y papel | — | Dejaste de deslizar |
| Tensar | Seda que cruje | Fuerza: volumen y tono | Cuánto disparas |
| Marcas de fuerza | Tres cuerdas: re, la, re agudo | 30 %, 60 %, 85 % | Fuerza sin mirar; el seco no llega a la tercera |
| Disparo | Cuerda, chasquido y silbido (suave o fuerte) | Potencia y carga | Potencia |
| Soltar (Corriente) | Pincel que se levanta, ascendente | Velocidad | Salida decidida |
| Final del trazo | Roce apagado y gotas | Velocidad | **Salida involuntaria**, distinta de soltar |
| Vuelo | Aire | Velocidad | Aceleración |
| Cancelar | Gota | — | Sin impulso |
| Nudo (*tome*) | Gota grave y madera | — | Estás detenido |
| Fallo | Salpicadura; más golpe si es peligro | Causa | Por qué fallaste |
| Descanso | Campanilla, papel y remate | — | Punto guardado |
| Meta | Campanilla, remate y sello | Más clara cuanto más centrada | Precisión |
| Interfaz | Escobilla y madera | Elegir o volver | Respuesta |

Las propiedades se reducen a tres materiales (**grueso, fino, seco**) para que se distingan. Densidad, concentración de pigmento y elasticidad no tienen sonido propio: aún no cambian las reglas.

Aterrizar y entrar en un trazo son el mismo suceso en el juego y comparten sonido. No hay sonido de cambio de dirección en el aire porque esa acción no existe.

## Paisajes

| Región | Tramo | Fondo | Detalles aleatorios | Bucle |
|---|---|---|---|---|
| Estudio | Menús y primer tramo del recorrido 1 | Habitación en calma | — | 31 s |
| Cumbre | 1 de la travesía | Viento con rachas | Ave lejana | 43 s |
| Pinos | 2 | Viento y agujas | Pájaros | 37 s |
| Río | 3 | Agua y gotas | Gotas, pájaros | 41 s |
| Bambú | 4 | Hojas y grillos | Cañas, gotas | 47 s |
| Pabellón | 5 | Agua mansa y grillos | Campana de alero, gotas | 53 s |

Cada visita empieza en un punto distinto del bucle; los cambios se funden en 3,5 s.

## Sistema

```text
Sim (reglas) ──eventos──▶ SimAudio ──pide──▶ AudioDirector ──▶ buses
                             └── MusicMood (impulso → capas)
```

| Pieza | Función |
|---|---|
| `audio/audio_director.gd` | Buses, voces, bucles, música, ambiente. No conoce la simulación |
| `audio/sim_audio.gd` | Único punto que traduce la partida a sonido |
| `audio/music_mood.gd` | Reglas de la música adaptativa, sin nodos |
| `audio/datos/catalogo.json` | Eventos: archivos, volumen, tono, máximo, espera, prioridad |
| `audio/datos/musica.json` | Pistas, capas, tiempos de entrada y salida, intensidad por tramo |
| `audio/datos/paisajes.json` | Regiones, detalles y región de cada tramo |
| `audio/datos/manifiesto.json` | Registro generado de cada recurso |
| `audio/recursos/` | 78 archivos, 23 MB |

El director pertenece a `main`, así que la música continúa entre pantallas y páginas.

### API

```gdscript
director.event("contacto", {"variante": "seco", "volumen": 0.8, "tono": 1.0})
director.loop("tension", 0.6, 1.2)
director.music("travesia")
director.layers({"pulso": 0.5})
director.stinger("final")
director.ambience("rio")
director.set_paused(true)
```

### Añadir contenido sin tocar el juego

| Quiero | Dónde |
|---|---|
| Otro archivo para un efecto | Añadirlo a `catalogo.json` |
| Paisaje para una página nueva | `paisajes.json` → `paginas` |
| Intensidad por tramo | `musica.json` → `tramos` |
| Sustituir un recurso por una grabación | Cambiar la ruta y registrar su licencia en el manifiesto |

Un suceso o una pista **nuevos** sí necesitan una línea en `sim_audio.gd`.

## Mezcla

| Canal | Contenido | Tratamiento |
|---|---|---|
| General | Todo | Limitador a −1 dB |
| Música | Música y remates | Cede ante los efectos (compresor lateral); filtro velado en pausa y fallo |
| Efectos | Jugada e interfaz | — |
| Ambiente | Paisajes y detalles | Baja en pausa |

| Recurso | Nivel de producción |
|---|---|
| Menú | −19 LUFS |
| Travesía completa / solo base | −18 / −23 LUFS |
| Remates | −18 LUFS |
| Ambientes | −31 LUFS |

Cuatro controles: general (100 %), música (70 %), efectos (80 %) y ambiente (75 %).

Antirrepetición: varias tomas sin repetir la anterior, variación de tono y volumen, máximo de voces por sonido, espera mínima y 16 voces con prioridad.

Sin atenuación por distancia ni paneo: la cámara sigue a la gota, que es la única fuente de la jugada.

## Producir de nuevo

```bash
./audio/produccion/producir.py     # unos 2 min; regenera recursos, manifiesto e inventario
./audio/produccion/verificar.py    # picos, sonoridad, bucles, afinación
```

Necesita Python 3, NumPy, SciPy y ffmpeg. No editar los archivos de `audio/recursos/` a mano.

## Derechos y publicación

- Los recursos se generan desde código del proyecto, sin material de terceros. No se usaron los SoundFonts instalados (su licencia complica el uso) ni modelos generativos de audio.
- Código y composiciones se escribieron **con asistencia de IA**. La protección por derechos de autor de obras así puede ser limitada: consultarlo antes de publicar.
- Steam pregunta por el contenido generado con IA que consume el jugador. [Fuentes secundarias](https://www.itechguides.com/steam-ai-disclosure-how-to-complete-the-content-survey/) indican que habría que declararlo; **confirmar en la documentación oficial de Steamworks**.
- Los JSON de `audio/datos/` deberán incluirse en la exportación, igual que los de contenido.
