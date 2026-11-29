# Publicación en Google Play

| Pieza | Dónde | Estado |
|---|---|---|
| Paquete firmado | `../game/publicar.sh` genera `game/build/android/InkGrap.aab` | Generado y comprobado el 2026-11-28 (versión 0.1, código 1, API 36, sin permisos). Sin probar en un teléfono |
| Identificador | `com.daviddevgt.inkgrap` | **Definitivo al subir el primer paquete.** Revísalo antes |
| Política de privacidad | `web/privacidad.html` y, dentro del juego, Créditos › Privacidad | Falta el correo y publicarla |
| Formularios | [formularios.md](formularios.md) | Respuestas propuestas |
| Ficha | [ficha.md](ficha.md) y `graficos/` | Falta el correo y la URL |

## Clave de firma

Está en `~/.config/inkgrap/` (fuera del repositorio): `inkgrap-subida.keystore` y `firma.env`, que contiene la contraseña.

**Guarda una copia de los dos archivos en otro sitio** (gestor de contraseñas o disco externo). Es la clave de *subida*: con Play App Signing, si se pierde se puede pedir a Google que la cambie, pero lleva trámite. No la compartas ni la metas en git.

## Antes de subir

1. Sustituir `[CORREO DE CONTACTO]` en `web/privacidad.html`, `ficha.md` y `formularios.md`. Será público.
2. Publicar `web/privacidad.html` en una dirección pública y permanente (por ejemplo, GitHub Pages) que no sea un PDF ni exija iniciar sesión.
3. Poner esa dirección en `PRIVACY_URL`, en `game/app/main.gd`, y volver a compilar.
4. Probar el juego en un teléfono real.
5. En cada subida nueva, aumentar `version/code` en el ajuste «Google Play» de `game/export_presets.cfg`.
