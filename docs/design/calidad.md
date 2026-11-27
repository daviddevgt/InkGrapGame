# Criterios de calidad

Los umbrales son **propuestas** hasta fijarlos con datos.

| Área | Criterio | Cómo se verifica | Estado |
|---|---|---|---|
| Precisión | Cada página tiene una solución con margen ≥ 50 ms y ≥ 3 px | `tools/check.gd` | Cumple |
| Precisión | La persona explica su fallo | Sesiones | Pendiente |
| Consistencia | Mismas entradas, mismo resultado | `test_core.gd` | Cumple en un equipo |
| Consistencia | Contacto sin saltos (≤ 14 px de exceso por paso) | `test_core.gd` | Cumple (6,3) |
| Rendimiento | 60 fps estables; p99 < 16,7 ms en equipo modesto | `medir.sh` | Sin medir en GPU |
| Latencia | No se percibe retardo | Sesiones | Pendiente |
| Carga | Abrir una página < 200 ms | `medir.sh` | Solo por software |
| Estabilidad | Ningún cierre ni error en una sesión completa | Pruebas y registro de Godot | Pruebas automáticas sin fallos |
| Guardado | Un archivo dañado nunca borra progreso recuperable | `test_core.gd` | Cumple; falta corte real |
| Accesibilidad | Se completa sin sonido, sin distinguir color, alternando el agarre | Sesiones | Opciones listas, sin validar |
| Legibilidad | Trazo, seco, peligro y meta se distinguen por forma | Sesiones y alto contraste | Pendiente |
| Animación | Cada acción tiene respuesta visible inmediata | Revisión en vídeo | Pendiente |
| Audio | Cada acción suena y se distingue | Sesiones | Pendiente |
| Interfaz | Todo se maneja con ratón, teclado y mando | Sesiones | Mando sin hardware |
| Contenido | Ningún tramo se gana sin decidir ni por atajo | `tools/check.gd` | Cumple según el jugador de pruebas |
| Mecánicas | La persona usa Arco y Corriente a propósito y sabe por qué | Sesiones y registros (`positioned`, disparos, sueltas) | Pendiente |
| Cámara | La gota siempre visible, sin saltos, meta visible desde el descanso | `test_core.gd`, `test_app.gd` | Cumple |
| Cámara | No marea y permite anticipar | Sesiones | Pendiente |
