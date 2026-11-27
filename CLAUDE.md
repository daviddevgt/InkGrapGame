# Ink Grap: guía para agentes

- Si retomas el proyecto, empieza por `docs/HANDOFF.md`.
- Lee `README.md`, `docs/design/roadmap.md` y `docs/design/decisiones.md` antes de trabajar.
- `game/` es el código de producción: respeta `docs/design/arquitectura.md` y ejecuta `game/probar.sh` tras cada cambio.
- Los tres recorridos que sustituyeron a los Estudios se autorizaron el 2026-11-27. No produzcas más capítulos hasta que los actuales se prueben con personas.
- **Ocho recorridos (2026-11-27):** el autor pidió rediseñar todos los niveles tomando *El acantilado de las grullas* (`r2-01`) como modelo, ocho en total (`r1-01` a `r8-01`). Sustituye a la regla de construir uno cada vez. Los anteriores están archivados en `docs/design/historial/`. No añadas más recorridos hasta que el autor juegue estos.
- Las cifras del jugador de pruebas no prueban diversión ni dificultad; los registros de personas mandan.
- Tras cambiar contenido o física: `tools/check.gd -- --write` y revisa las capturas.
- `prototype/` está congelado. `prototype-v1/` es una referencia congelada: no la modifiques.
- `docs/00-pitch.md` define la visión original; las desviaciones aprobadas están en `decisiones.md`. No lo cambies sin que el autor lo pida.
- Presión está descartada: no la recuperes.
- No hagas commits sin autorización.
- Lo marcado como **propuesta** no está aprobado. Cuando se apruebe algo, regístralo en `docs/design/decisiones.md`.
- Motor: Godot 4, 2D puro.
- Referencia opcional, solo lectura: `../GameFactory-3A` (guías de game feel y de pruebas). El juego no depende de ese repositorio.
- Documentación en español.
