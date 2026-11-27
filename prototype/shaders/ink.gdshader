shader_type canvas_item;
// Pincelada sobre una cinta de malla.
// UV.x: longitud en px. UV.y: distancia lateral (1 = borde de colisión).
// COLOR.r: sequedad (el mismo dato que usa la física). COLOR.g: carga. COLOR.b: semiancho / 32.

uniform float art = 1.0;
uniform float used = 0.0;
uniform float total = 100.0;
uniform float seed = 0.0;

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
	float dry = COLOR.r;
	float load = COLOR.g;
	float half_w = COLOR.b * 32.0;
	float over = max(max(-UV.x, UV.x - total), 0.0) / half_w;
	float d = length(vec2(over, UV.y));
	float px = max(fwidth(d), 0.001);
	// El borde irregular se aparta como mucho 1,5 px de la colisión.
	float ragged = (noise(vec2(UV.x * 0.13 + seed, sign(UV.y) * 7.0)) - 0.5) * 2.0
		+ (noise(vec2(UV.x * 0.45, sign(UV.y) * 3.0 + seed)) - 0.5);
	float edge = 1.0 + art * ragged / half_w;
	float alpha = 1.0 - smoothstep(edge - px, edge + px, d);

	float bristle = noise(vec2(UV.x * 0.018 + seed, UV.y * 5.5)) * 0.65
		+ noise(vec2(UV.x * 0.07, UV.y * 12.0 + seed)) * 0.35;
	float broken = mix(0.14, 1.0, smoothstep(0.46, 0.62, bristle));
	float stripes = mix(0.18, 1.0, step(0.5, fract(UV.y * 1.6 + 0.25)));
	alpha *= mix(1.0, mix(stripes, broken, art), dry);

	vec3 ink = vec3(0.09);
	float pool = noise(vec2(UV.x * 0.03 + seed * 2.0, UV.y * 1.4));
	vec3 washed = mix(ink, vec3(0.23, 0.17, 0.13), smoothstep(0.35, 0.8, pool) * (1.0 - load * 0.8));
	washed = mix(washed, vec3(0.03, 0.035, 0.06), smoothstep(0.5, 0.9, abs(UV.y)) * load * 0.8);
	vec3 col = mix(ink, washed, art);
	col = mix(col, vec3(0.54, 0.52, 0.47), used);
	COLOR = vec4(col, alpha * mix(1.0, 0.8, used));
}
