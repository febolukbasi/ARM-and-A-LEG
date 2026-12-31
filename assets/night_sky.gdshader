shader_type sky;
// Low cloud lit from below by the city, and a moon that is minding its own business.
uniform vec3 low : source_color = vec3(0.115, 0.085, 0.085);
uniform vec3 high : source_color = vec3(0.022, 0.026, 0.042);
uniform vec3 moon_way = vec3(0.62, 0.42, -0.66);
uniform float fever = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * n(p); p = p * 2.1 + 3.7; a *= 0.5; } return s; }
void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(low, high, pow(up, 0.45));
	vec2 p = d.xz / (up + 0.18);
	float cloud = fbm(p * 1.3 + TIME * 0.006);
	c += low * smoothstep(0.42, 0.85, cloud) * (1.0 - up) * 0.9;
	float m = dot(d, normalize(moon_way));
	float disc = smoothstep(0.9982, 0.9986, m);
	float face = 0.72 + 0.28 * fbm(d.xy * 60.0);
	vec3 glow = vec3(0.55, 0.58, 0.66) * (disc * face + pow(max(m, 0.0), 420.0) * 0.30 + pow(max(m, 0.0), 40.0) * 0.05);
	c += glow * (1.0 - 0.75 * smoothstep(0.45, 0.75, cloud));
	COLOR = c + vec3(0.25, 0.02, 0.10) * fever * (1.0 - up);
}
