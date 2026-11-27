# Primera entrega de audio: informe de pruebas (2026-11-26)

> Informe del 26 de noviembre. El 27 los Estudios se sustituyeron por tres recorridos, cada uno con paisaje por tramo; las cifras actuales de pruebas están en el [traspaso](../HANDOFF.md).

## En una frase

El juego tiene música, efectos y ambientes integrados y se recorre entero con ellos. **Nadie los ha escuchado todavía.**

## Entregado

| Pedido | Resultado |
|---|---|
| Menú, exploración e intensidad | Una pieza de menú y un bucle de travesía en 5 capas |
| Efectos de Arco, Corriente y tinta | 48 archivos; 3 materiales reconocibles por diseño |
| Ambientación | 6 paisajes y 14 detalles aleatorios |
| Finalización | Remate final y sello; además apertura, descubrimiento y enlace |
| Mezcla y volumen | Canales y 4 controles |
| Integración | La travesía completa; los Estudios usan la misma música con paisaje de estudio |
| Procedencia | [Inventario](audio-inventario.md): 78 recursos, todos de síntesis propia |

## Comprobado por programa

`./game/probar.sh`: **191 comprobaciones, 0 fallos** (67 de núcleo, 51 de audio, 73 de juego). `./audio/produccion/verificar.py`: 0 fallos. Los avisos del registro son del entorno sin pantalla ni tarjeta de sonido, salvo uno que la prueba de guardado provoca a propósito.

| Pregunta | Cómo | Resultado |
|---|---|---|
| ¿Suena en el momento correcto? | Repetición de las 9 soluciones | Cada suceso suena en su paso de simulación |
| ¿Se acumulan reproducciones? | Máximos, esperas y 200 cambios rápidos | No; el número de reproductores no crece |
| ¿Se cortan mal? | Reintento y pausa | Reintentar deja terminar la salpicadura; pausar calla la jugada |
| ¿La música sobrevive a pausas y cambios? | Juego completo | Sigue sin reiniciarse; fundidos entre pistas |
| ¿Funcionan los volúmenes? | Los 4 controles | Cada uno gobierna su canal; a cero, silencia |
| ¿Bucles sin costura? | Salto en la unión | 17 bucles, ninguno destaca sobre su variación normal |
| ¿Afinación? | Guqin, guzheng, armónico y xiao | Desviación máxima 0,5 centésimas de semitono |
| ¿Recorte? | Archivos y mezcla grabada | Ninguno |
| ¿Cambió el juego? | Comparación con la copia previa | Reglas, páginas y soluciones idénticas |

## Mezcla medida dentro del juego

Grabación de 73 s del juego real (menú, una caída, una pausa y los 5 tramos) con `tools/record.gd`, volúmenes por defecto.

| Señal | Sonoridad | Pico real |
|---|---|---|
| Mezcla completa | −23,0 LUFS | −6,6 dBTP |
| Solo efectos | −26,8 | −5,9 |
| Solo música | −23,7 | −8,4 |
| Solo ambiente | −33,8 | −18,7 |

Ventaja de cada efecto sobre música y ambiente, **en la banda de frecuencia donde más destaca**, en sus primeros 150 ms:

| Efecto | Casos | Mediana | Mínimo |
|---|---|---|---|
| Anclar y marcas de fuerza | 4 | +35 dB | +25 |
| Disparo | 4 | +36 dB | +34 |
| Contacto | 6 | +20 dB | +16 |
| Nudo | 1 | +21 dB | |
| Sello | 1 | +14 dB | |
| Final del trazo | 1 | +9 dB | |
| Llegada y papel (suenan bajo un remate) | 10 | +8 dB | −2 |

Es una medida **favorable**: indica que hay una banda libre para el efecto, no que una persona lo perciba. Hay pocos casos, y de soltar solo uno.

## Solo lo puede juzgar una persona

| Cuestión | Cómo probarlo |
|---|---|
| ¿Gusta? ¿Emociona? ¿Se recuerda el motivo? | Escuchar el menú y jugar la travesía |
| ¿Suenan a instrumentos y materiales, o a sintetizador? | Auriculares |
| ¿Distingues grueso, fino y seco sin mirar? | Recorrer y cerrar los ojos |
| ¿Distingues soltar de que se acabe el trazo? | Tramo 1 |
| ¿Las marcas de fuerza ayudan o molestan? | Tensar repetidamente |
| ¿Se percibe la música adaptativa? | Comparar esperar con encadenar |
| ¿Cansa? | 20 minutos seguidos |
| ¿Se oye bien en altavoces y a volumen bajo? | Dos equipos |

## Cómo escucharlo

```bash
./game/jugar.sh
```

Muestras locales en `audio/muestras/` (no se versionan): `0-menu.ogg`, `1-exploracion.ogg`, `2-intensidad.ogg` y `travesia-en-juego.mp4` (la grabación del juego; imagen generada por software).

## Límites conocidos

- Todo es síntesis: el xiao y el agua son los candidatos a sonar artificiales.
- La música repite cada 91 s y no tiene secciones propias por tramo.
- El menú empieza de cero al volver de una partida; la travesía también.
- No se probó en una tarjeta de sonido real, ni latencia, ni auriculares o altavoces.
- El rendimiento con audio no se midió en la GPU real.
- «Situaciones de peligro» no tiene música propia: la travesía no tiene peligros.

## Pendiente para la producción final

| Prioridad | Recurso |
|---|---|
| 1 | Valoración del autor y ajustes de nivel y timbre |
| 1 | Pruebas con otras personas, sin explicación |
| 2 | Intérprete o asesor de guqin, guzheng y xiao; grabación |
| 2 | Grabaciones reales de pincel, papel, tinta, agua y sello |
| 3 | Secciones de música por región y transiciones entre ellas |
| 3 | Música narrativa y de cierre de capítulo |
| 3 | Música propia para los tres recorridos nuevos (hoy comparten la de la travesía) |
| 3 | Sonidos propios de peligros y objetos cuando existan |
| 4 | Exportación (incluir los JSON), Windows, revisión de derechos y declaración en Steam |
