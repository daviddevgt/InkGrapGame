shader_type canvas_item;
// Aguada que se retira y deja ver la pantalla siguiente. progress: 0 cubre todo, 1 nada.

uniform vec4 tone : source_color = vec4(0.14, 0.17, 0.25, 1.0);
uniform vec4 rim : source_color = vec4(0.05, 0.05, 0.07, 1.0);
uniform float progress = 0.0;
uniform float grain = 1.0;     // 1: mancha de pincel; 0: velo liso
uniform vec2 size = vec2(1280.0, 800.0);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * size;
	// Barrido de izquierda a derecha, deshecho en cerdas.
	float blot = noise(p / 190.0) * 0.6 + noise(p / 57.0) * 0.25 + noise(vec2(p.x / 140.0, p.y / 9.0)) * 0.15;
	float t = UV.x * 0.55 + blot * 0.45;
	float edge = progress * 1.3 - 0.15;
	float cover = smoothstep(edge - 0.07, edge + 0.07, t);
	float front = 1.0 - smoothstep(0.0, 0.16, abs(t - edge));
	vec3 col = mix(tone.rgb, rim.rgb, front * 0.8);
	float alpha = mix(1.0 - progress, cover, grain);
	COLOR = vec4(col, alpha * tone.a);
}
