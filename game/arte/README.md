# Arte

Generado por `arte/produccion/`. **No editar las imágenes a mano.**

| Archivo | Contenido | Uso |
|---|---|---|
| `titulo.png` | «Ink Grap» pintado trazo a trazo, firmado con el sello 墨 | Título |
| `portada.png` | Paisaje de montañas y agua en tres planos | Fondo de los menús |
| `trazo_foco.png`, `trazo_reposo.png` | Pinceladas | Menú del título |
| `escenario/*.png` y `escenario.json` | 21 ilustraciones con su punto de apoyo | Páginas anteriores |
| `laminas/<id>/*.png` | Lámina lejana y cercana de cada recorrido; la cercana en mosaicos si pasa de 4096 px | Recorridos |
| `mancha.png` | La mancha de tinta mortal | Obstáculos |

```bash
./arte/produccion/pintar.py       # pinta todo (algo más de un minuto)
./arte/produccion/pintar.py --solo titulo,portada
./arte/produccion/componer.py     # coloca el paisaje de las páginas
./arte/produccion/laminas.py      # láminas de todos los recorridos menos r2-01, y la mancha
./arte/produccion/laminas.py r4-01  # una sola (unos 2 minutos y 6 GB de memoria)
```

`portada.py` contiene las montañas, el pino y el peñasco, que **solo usa la portada**; se pueden cambiar sin tocar las páginas. El pabellón, la barca, el agua, las aves y el bambú salen de `paisaje.py`, compartido con los niveles: un cambio ahí altera las dos cosas.

### Recorridos

| Archivo | Contenido |
|---|---|
| `laminas.py` | Primitivas y la composición de `r2-01`, la referencia. **No cambiar lo que usa r2** |
| `comun.py` | Montañas que se tapan, apoyos, texturas, niebla, claros y guardado en mosaicos |
| `arquitectura.py` | Tejados, tableros, vigas y faroles |
| `nivel_rN.py` | Composición propia de cada nivel |

**Si cambia la geometría de un recorrido, revisa su `nivel_rN.py` y repíntalo:** los apoyos siguen a los trazos, pero grutas, macizos y árboles están colocados a mano. `r2-01` solo se pinta si se pide por su nombre.

## Procedencia

Pintado por código propio (Python, NumPy, SciPy, Pillow), sin imágenes de terceros ni modelos generativos de imagen. Las letras, el pincel y las composiciones se escribieron con asistencia de IA (Claude).

La única excepción es el carácter 墨 («tinta») del sello, trazado con **Noto Serif CJK** (SIL OFL 1.1), que debe estar instalada en el equipo para repintar el título.

Antes de publicar: revisar derechos y declaración de contenido hecho con IA, como en el audio.
