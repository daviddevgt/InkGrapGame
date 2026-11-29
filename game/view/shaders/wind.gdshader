shader_type canvas_item;
// Mueve partes de una ilustración ya pintada: ramas, bambú, faroles, aves y agua.
// La máscara (arte/produccion/viento.py y menu.py) dice dónde y cómo: R cuánto,
// G clase × 24, B desfase. El archivo de la lámina no cambia.

uniform sampler2D wind_mask : filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_default_black, filter_linear, repeat_disable;
uniform vec2 mask_origin = vec2(0.0);          // en el mundo
uniform vec2 mask_size = vec2(1.0);
uniform vec2 plate_origin = vec2(0.0);         // esquina de esta lámina en el mundo
uniform vec2 plate_size = vec2(1.0);
uniform float time = 0.0;
uniform float strength = 1.0;                  // 0 con «reducir efectos»
uniform float reach = 1.0;                     // escala de la amplitud
uniform vec2 passer = vec2(-100000.0);         // quien pasa cerca remueve las hojas
uniform float passer_power = 0.0;
uniform vec2 parallax = vec2(0.0);             // desplazamiento según la profundidad

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// Viento que llega en oleadas y recorre el paisaje: no todo se mueve a la vez.
float gust(vec2 p) {
	float a = sin(time * 0.41 - p.x * 0.0017 + p.y * 0.0006);
	float b = sin(time * 0.27 - p.x * 0.0009 + 2.1);
	return smoothstep(-0.35, 0.95, a * 0.6 + b * 0.4);
}

vec2 sway(int kind, vec2 p, float ph) {
	float g = gust(p);
	float t = time;
	float slow = sin(t * 0.93 + ph) * 0.62 + sin(t * 1.71 + ph * 1.7) * 0.24;
	float flutter = sin(t * 5.3 + p.x * 0.061 + ph) * sin(t * 3.1 + p.y * 0.047);
	if (kind == 1) {           // cañas de bambú: se doblan y vuelven
		return vec2(slow * (2.4 + 3.4 * g) + g * 5.0 + flutter * 1.1 * g, abs(slow) * 0.9 + flutter * 0.6 * g);
	}
	if (kind == 2) {           // copas y ramas finas
		return vec2(slow * (1.8 + 2.2 * g) + g * 3.0 + flutter * 1.8 * g, flutter * (0.5 + 1.3 * g));
	}
	if (kind == 3) {           // hierba
		return vec2(sin(t * 1.9 + ph + p.x * 0.021) * (1.4 + 2.2 * g) + g * 2.6, 0.0);
	}
	if (kind == 4) {           // colgantes: sauce, cuerdas
		float s = sin(t * 1.15 + ph + p.x * 0.012 + p.y * 0.006);
		return vec2(s * (3.0 + 4.0 * g) + g * 5.0, -abs(s) * 0.8);
	}
	if (kind == 5) {           // faroles: péndulo lento
		float s = sin(t * 1.35 + ph) * (0.7 + 0.5 * g) + sin(t * 0.52 + ph * 2.3) * 0.35;
		return vec2(s * 5.5, -abs(s) * 0.7);
	}
	if (kind == 6) {           // aves pintadas: suben y bajan planeando
		return vec2(sin(t * 0.47 + ph * 1.3) * 5.0, sin(t * 0.9 + ph) * 5.5 + sin(t * 2.3 + ph) * 1.2);
	}
	if (kind == 7) {           // agua quieta: ondas
		return vec2(sin(p.y * 0.115 + t * 1.5 + ph) * 3.2 + sin(p.x * 0.017 - t * 0.8) * 1.6,
			sin(p.x * 0.031 + t * 1.15 + ph) * 1.1);
	}
	if (kind == 8) {           // agua que cae: los hilos resbalan
		return vec2(sin(p.y * 0.047 - t * 4.6 + p.x * 0.037) * 2.4,
			sin(p.y * 0.029 - t * 6.4 + ph) * 5.0 + sin(p.y * 0.071 - t * 9.0 + p.x * 0.09) * 1.8);
	}
	if (kind == 9) {           // nubes
		return vec2(sin(t * 0.11 + ph) * 16.0, sin(t * 0.07 + ph * 2.0) * 3.0);
	}
	return vec2(0.0);
}

void fragment() {
	vec2 world = plate_origin + UV * plate_size;
	vec2 at = (world - mask_origin) / mask_size;
	vec2 shift = vec2(0.0);
	float w = texture(wind_mask, at).r;
	if (w > 0.004 && strength > 0.0) {
		// Clase y desfase sin mezclar entre vecinos.
		ivec2 side = textureSize(wind_mask, 0);
		vec4 exact = texelFetch(wind_mask, clamp(ivec2(at * vec2(side)), ivec2(0), side - 1), 0);
		int kind = int(exact.g * 255.0 / 24.0 + 0.5);
		shift = sway(kind, world, exact.b * 6.2832);
		if (kind >= 1 && kind <= 5) {
			vec2 away = world - passer;
			float near = max(1.0 - length(away) / 190.0, 0.0);
			shift.x += sign(away.x) * near * near * passer_power * 14.0 + sin(time * 17.0) * near * passer_power * 3.0;
		}
		shift *= w * strength * reach;
	}
	shift += parallax * (texture(depth_map, at).r - 0.4) * step(0.001, dot(parallax, parallax));
	COLOR = texture(TEXTURE, UV - shift / plate_size) * tint;
}
