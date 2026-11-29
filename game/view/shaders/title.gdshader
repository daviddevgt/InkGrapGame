shader_type canvas_item;
// El título se escribe en el orden de sus pinceladas y el sello se estampa al final.
// La imagen es la de siempre: aquí solo se decide cuándo aparece cada punto.

uniform sampler2D order : filter_linear, repeat_disable;   // R: momento; G: zona del sello
uniform float progress = 2.0;       // 0 nada escrito; 1,05 todo
uniform float seal_alpha = 1.0;
uniform float seal_scale = 1.0;
uniform vec2 seal_centre = vec2(0.9, 0.5);   // en UV
uniform float seal_glow = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 o = texture(order, UV);
	if (o.g > 0.5) {
		vec2 uv = seal_centre + (UV - seal_centre) / max(seal_scale, 0.01);
		float inside = texture(order, uv).g;
		vec4 c = texture(TEXTURE, uv);
		c.rgb += vec3(0.16, 0.07, 0.03) * seal_glow;
		c.a *= seal_alpha * step(0.5, inside);
		COLOR = c * tint;
	} else {
		vec4 c = texture(TEXTURE, UV);
		float shown = 1.0 - smoothstep(progress - 0.018, progress + 0.002, o.r);
		// El frente del pincel va más cargado de tinta.
		float wet = (1.0 - smoothstep(0.0, 0.05, progress - o.r)) * step(progress, 1.0);
		c.rgb *= 1.0 - 0.35 * wet;
		c.a *= shown;
		COLOR = c * tint;
	}
}
