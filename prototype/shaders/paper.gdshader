shader_type canvas_item;
// Papel artesanal procedural: pigmentación irregular, fibras y bordes envejecidos.

uniform float art = 1.0;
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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// Fibras cortas y alargadas en una dirección.
float fibres(vec2 p, float angle, float seed) {
	mat2 r = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
	vec2 q = r * p;
	float n = noise(vec2(q.x * 0.045, q.y * 0.55) + seed);
	return smoothstep(0.76, 0.92, n);
}

void fragment() {
	vec2 p = UV * size;
	vec3 grey = vec3(0.84, 0.83, 0.80);
	vec3 paper = vec3(0.915, 0.855, 0.715);
	paper = mix(paper, vec3(0.86, 0.76, 0.57), smoothstep(0.42, 0.78, fbm(p * 0.0042)) * 0.55);
	paper = mix(paper, vec3(0.95, 0.92, 0.82), smoothstep(0.5, 0.8, fbm(p * 0.009 + 40.0)) * 0.45);
	paper -= (noise(p * 0.7) - 0.5) * 0.035;
	paper -= fibres(p, 0.35, 3.0) * 0.045;
	paper -= fibres(p, -1.1, 71.0) * 0.035;
	paper += fibres(p, 1.9, 13.0) * 0.035;
	vec2 e = min(p, size - p);
	float edge = 1.0 - smoothstep(0.0, 120.0, min(e.x, e.y) + (fbm(p * 0.02) - 0.5) * 70.0);
	paper = mix(paper, vec3(0.74, 0.62, 0.43), edge * 0.35);
	COLOR = vec4(mix(grey, paper, art), 1.0);
}
