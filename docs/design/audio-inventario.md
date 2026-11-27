# Inventario y procedencia del audio

Generado por `audio/produccion/producir.py`. **No editar a mano.**

**Procedencia (todos):** síntesis propia por código, sin grabaciones, samples, SoundFonts ni modelos generativos de audio. El código y las composiciones se escribieron con asistencia de IA (Claude); ver las notas de derechos en [audio.md](audio.md).

**Licencia (todos):** Obra original del proyecto, generada por código. Sin material de terceros.

| Recurso | Tipo | Segundos | Pico (dBFS) | Herramienta | Modificaciones | Uso |
|---|---|---|---|---|---|---|
| `musica/menu.ogg` | música | 80.00 | -6.5 | `musica.py` | Síntesis aditiva, reverberación sintética circular, nivel a -19 LUFS | Menú, selección de páginas, opciones desde el título y créditos |
| `musica/travesia_base.ogg` | música (capa) | 91.43 | -8.3 | `musica.py` | Capa sincronizada de un mismo bucle; ganancia común de la mezcla completa | Exploración: siempre suena durante una página |
| `musica/travesia_corriente.ogg` | música (capa) | 91.43 | -11.1 | `musica.py` | Capa sincronizada de un mismo bucle; ganancia común de la mezcla completa | Capa al recorrer un trazo y con impulso |
| `musica/travesia_pulso.ogg` | música (capa) | 91.43 | -5.6 | `musica.py` | Capa sincronizada de un mismo bucle; ganancia común de la mezcla completa | Capa de intensidad: impulso, encadenar, tramos difíciles |
| `musica/travesia_arco.ogg` | música (capa) | 91.43 | -12.6 | `musica.py` | Capa sincronizada de un mismo bucle; ganancia común de la mezcla completa | Capa al tensar el Arco |
| `musica/travesia_canto.ogg` | música (capa) | 91.43 | -15.4 | `musica.py` | Capa sincronizada de un mismo bucle; ganancia común de la mezcla completa | Capa de melodía: cerca de la meta, cadenas fluidas y resultado |
| `remates/apertura.wav` | remate musical | 6.00 | -6.3 | `musica.py` | Reverberación sintética, nivel a -18 LUFS | Presentación de una página (narrativo) |
| `remates/descubrimiento.wav` | remate musical | 4.20 | -4.4 | `musica.py` | Reverberación sintética, nivel a -18 LUFS | Llegada a un descanso: nueva parte del manuscrito |
| `remates/final.wav` | remate musical | 7.00 | -5.4 | `musica.py` | Reverberación sintética, nivel a -18 LUFS | Página completada |
| `remates/enlace.wav` | remate musical | 2.20 | -8.1 | `musica.py` | Reverberación sintética, nivel a -18 LUFS | Corriente seguida de un Arco que llega a un trazo o descanso |
| `efectos/contacto_grueso_1.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/contacto_grueso_2.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/contacto_grueso_3.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/roce_grueso.ogg` | efecto en bucle | 2.40 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Bucle al recorrer (según material) |
| `efectos/contacto_fino_1.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/contacto_fino_2.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/contacto_fino_3.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/roce_fino.ogg` | efecto en bucle | 2.40 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Bucle al recorrer (según material) |
| `efectos/contacto_seco_1.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/contacto_seco_2.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/contacto_seco_3.wav` | efecto | 0.28 | -7.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | La gota toca un trazo (según material) |
| `efectos/roce_seco.ogg` | efecto en bucle | 2.40 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Bucle al recorrer (según material) |
| `efectos/tension.ogg` | efecto en bucle | 2.00 | -10.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Bucle al tensar |
| `efectos/vuelo.ogg` | efecto en bucle | 3.00 | -12.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Bucle en el aire |
| `efectos/tirante_1.wav` | efecto | 0.35 | -12.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Marca de fuerza del Arco: poca, media, máxima |
| `efectos/tirante_2.wav` | efecto | 0.35 | -11.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Marca de fuerza del Arco: poca, media, máxima |
| `efectos/tirante_3.wav` | efecto | 0.35 | -10.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Marca de fuerza del Arco: poca, media, máxima |
| `efectos/disparo_suave_1.wav` | efecto | 0.55 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida con Arco (suave o fuerte) |
| `efectos/disparo_suave_2.wav` | efecto | 0.55 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida con Arco (suave o fuerte) |
| `efectos/disparo_suave_3.wav` | efecto | 0.55 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida con Arco (suave o fuerte) |
| `efectos/disparo_fuerte_1.wav` | efecto | 0.55 | -5.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida con Arco (suave o fuerte) |
| `efectos/disparo_fuerte_2.wav` | efecto | 0.55 | -5.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida con Arco (suave o fuerte) |
| `efectos/disparo_fuerte_3.wav` | efecto | 0.55 | -5.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida con Arco (suave o fuerte) |
| `efectos/ancla_1.wav` | efecto | 0.16 | -10.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Anclaje |
| `efectos/ancla_2.wav` | efecto | 0.16 | -10.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Anclaje |
| `efectos/ancla_3.wav` | efecto | 0.16 | -10.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Anclaje |
| `efectos/remate_1.wav` | efecto | 0.50 | -8.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Nudo de tinta que detiene la gota |
| `efectos/remate_2.wav` | efecto | 0.50 | -8.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Nudo de tinta que detiene la gota |
| `efectos/cancela_1.wav` | efecto | 0.25 | -13.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Soltar sin tensión |
| `efectos/cancela_2.wav` | efecto | 0.25 | -13.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Soltar sin tensión |
| `efectos/sello_1.wav` | efecto | 0.75 | -6.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Sello de página completada |
| `efectos/sello_2.wav` | efecto | 0.75 | -6.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Sello de página completada |
| `efectos/pagina_1.wav` | efecto | 1.10 | -12.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Papel que se despliega |
| `efectos/pagina_2.wav` | efecto | 1.10 | -12.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Papel que se despliega |
| `efectos/llegada_1.wav` | efecto | 1.60 | -14.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Campanilla de llegada; más clara cuanto más centrada |
| `efectos/suelta_1.wav` | efecto | 0.34 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida de Corriente decidida |
| `efectos/suelta_2.wav` | efecto | 0.34 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida de Corriente decidida |
| `efectos/suelta_3.wav` | efecto | 0.34 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida de Corriente decidida |
| `efectos/extremo_1.wav` | efecto | 0.34 | -13.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida por final del trazo |
| `efectos/extremo_2.wav` | efecto | 0.34 | -13.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida por final del trazo |
| `efectos/extremo_3.wav` | efecto | 0.34 | -13.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Salida por final del trazo |
| `efectos/fallo_fuera_1.wav` | efecto | 0.80 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Caída o peligro |
| `efectos/fallo_fuera_2.wav` | efecto | 0.80 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Caída o peligro |
| `efectos/fallo_peligro_1.wav` | efecto | 0.80 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Caída o peligro |
| `efectos/fallo_peligro_2.wav` | efecto | 0.80 | -9.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Caída o peligro |
| `efectos/ui_foco_1.wav` | efecto | 0.07 | -22.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Interfaz |
| `efectos/ui_aceptar_1.wav` | efecto | 0.18 | -15.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Interfaz |
| `efectos/ui_volver_1.wav` | efecto | 0.18 | -17.0 | `efectos.py` | Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado | Interfaz |
| `ambiente/estudio.ogg` | ambiente | 31.00 | -15.4 | `efectos.py` | Ruido periódico y eventos sintetizados; nivel a -31 LUFS | Ambiente de menús y Estudios del pincel |
| `ambiente/cumbre.ogg` | ambiente | 43.00 | -15.8 | `efectos.py` | Ruido periódico y eventos sintetizados; nivel a -31 LUFS | Ambiente, tramo 1 |
| `ambiente/pinos.ogg` | ambiente | 37.00 | -15.2 | `efectos.py` | Ruido periódico y eventos sintetizados; nivel a -31 LUFS | Ambiente, tramo 2 |
| `ambiente/rio.ogg` | ambiente | 41.00 | -16.5 | `efectos.py` | Ruido periódico y eventos sintetizados; nivel a -31 LUFS | Ambiente, tramo 3 |
| `ambiente/bambu.ogg` | ambiente | 47.00 | -13.4 | `efectos.py` | Ruido periódico y eventos sintetizados; nivel a -31 LUFS | Ambiente, tramo 4 |
| `ambiente/pabellon.ogg` | ambiente | 53.00 | -18.1 | `efectos.py` | Ruido periódico y eventos sintetizados; nivel a -31 LUFS | Ambiente, tramo 5 |
| `detalles/pajaro_1.wav` | detalle ambiental | 1.60 | -18.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/pajaro_2.wav` | detalle ambiental | 1.60 | -18.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/pajaro_3.wav` | detalle ambiental | 1.60 | -18.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/pajaro_4.wav` | detalle ambiental | 1.60 | -18.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/ave_lejana_1.wav` | detalle ambiental | 1.60 | -19.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/ave_lejana_2.wav` | detalle ambiental | 1.60 | -19.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/cana_1.wav` | detalle ambiental | 1.40 | -17.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/cana_2.wav` | detalle ambiental | 1.40 | -17.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/cana_3.wav` | detalle ambiental | 1.40 | -17.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/gota_1.wav` | detalle ambiental | 1.20 | -18.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/gota_2.wav` | detalle ambiental | 1.20 | -18.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/gota_3.wav` | detalle ambiental | 1.20 | -18.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/campana_1.wav` | detalle ambiental | 3.50 | -20.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
| `detalles/campana_2.wav` | detalle ambiental | 3.50 | -20.0 | `efectos.py` | Síntesis con sala; pico ajustado | Detalle ambiental |
