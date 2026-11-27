shader_type canvas_item;
// Papel artesanal: pigmentación irregular, fibras, grano y bordes envejecidos.

uniform float calm = 0.0;   // alto contraste: papel más liso y claro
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

// Fibras sueltas: cortas, curvadas y poco frecuentes.
float fibres(vec2 p, float angle, float seed) {
	mat2 r = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
	vec2 q = r * p;
	q.y += (noise(q * 0.03 + seed) - 0.5) * 9.0;
	float n = noise(vec2(q.x * 0.035, q.y * 0.6) + seed);
	return smoothstep(0.82, 0.95, n);
}

void fragment() {
	vec2 p = UV * size;
	vec3 paper = vec3(0.912, 0.852, 0.716);
	paper = mix(paper, vec3(0.855, 0.757, 0.575), smoothstep(0.42, 0.8, fbm(p * 0.0038)) * 0.55);
	paper = mix(paper, vec3(0.953, 0.922, 0.826), smoothstep(0.5, 0.82, fbm(p * 0.008 + 40.0)) * 0.5);
	paper -= (noise(p * 0.75) - 0.5) * 0.03;
	paper += (fbm(p * 0.07) - 0.5) * 0.028;
	paper -= fibres(p, 0.35, 3.0) * 0.032;
	paper -= fibres(p, -1.1, 71.0) * 0.024;
	paper += fibres(p, 1.9, 13.0) * 0.03;
	paper -= smoothstep(0.93, 0.99, noise(p * 0.21 + 9.0)) * 0.045;   // motas
	// Pliegue central, como en un libro encuadernado.
	// En un rollo largo, una junta entre hojas cada cierto trecho.
	float seam = size.x > 1400.0 ? mod(p.x, 1180.0) - 590.0 : p.x - size.x * 0.5;
	float fold = exp(-pow(seam / 22.0, 2.0));
	paper -= fold * 0.016;
	vec2 e = min(p, size - p);
	float edge = 1.0 - smoothstep(0.0, 130.0, min(e.x, e.y) + (fbm(p * 0.02) - 0.5) * 75.0);
	paper = mix(paper, vec3(0.72, 0.60, 0.41), edge * 0.38);
	COLOR = vec4(mix(paper, vec3(0.945, 0.915, 0.83), calm * 0.85), 1.0);
}
