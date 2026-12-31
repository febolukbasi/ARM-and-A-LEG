shader_type spatial;
// Black harbour water with the city's lights lying on it.
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
varying vec3 w;
float wave(vec2 p) { return n(p * 0.7 + TIME * 0.25) * 0.6 + n(p * 2.3 - TIME * 0.4) * 0.3 + n(p * 7.0 + TIME * 0.7) * 0.1; }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 e = vec2(0.08, 0.0);
	float a = wave(w.xz), b = wave(w.xz + e.xy), c = wave(w.xz + e.yx);
	vec3 nn = normalize(vec3((a - b) * 1.6, 1.0, (a - c) * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.020, 0.022);
	ROUGHNESS = 0.10;
	SPECULAR = 0.6;
	float shine = smoothstep(0.62, 0.86, a) * smoothstep(70.0, 5.0, w.x - 100.0);
	EMISSION = vec3(0.30, 0.16, 0.06) * shine * 0.35;
}
