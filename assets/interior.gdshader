shader_type spatial;
// Room surfaces: 0 striped wallpaper, 1 floorboards, 2 casino carpet, 3 plaster. All stained.
uniform int kind = 0;
uniform vec3 a : source_color = vec3(0.36, 0.33, 0.22);
uniform vec3 b : source_color = vec3(0.27, 0.27, 0.17);
uniform float stains = 0.6;
varying vec3 at;
varying vec3 face;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 3.0) * 0.15 + noise(p * 9.0) * 0.08; }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; face = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 p = face.y > 0.5 ? at.xz : vec2(face.x > 0.5 ? at.z : at.x, at.y);
	float n = fbm(p * 1.6), fine = mix(noise(p * 140.0), 0.5, clamp(fwidth(p.x) * 90.0, 0.0, 1.0));
	float rough = 0.85;
	vec3 c = a;
	if (kind == 0) {
		float w = 0.17, s = fract(p.x / (w * 2.0));
		float edge = fwidth(p.x) / w;
		c = mix(a, b, smoothstep(0.5 - edge, 0.5 + edge, abs(s - 0.5) * 2.0));
		vec2 m = vec2(fract(p.x / (w * 2.0)) - 0.5, fract(p.y / 0.42 + step(0.5, fract(p.x / (w * 4.0))) * 0.5) - 0.5) * vec2(w * 2.0, 0.42);
		float petal = length(m) - 0.036 - 0.017 * cos(atan(m.y, m.x) * 5.0);      // a flower, or possibly a hand
		c = mix(c, a * 1.5, 0.6 * smoothstep(0.006, -0.004, petal));
		float seam = smoothstep(0.006, 0.0, abs(fract(p.x / 1.02) - 0.5) * 1.02);
		c *= 1.0 - 0.35 * seam;
		float drip = smoothstep(0.45, 0.75, noise(vec2(p.x * 5.0, p.y * 0.35 + 4.0))) * noise(p * vec2(20.0, 1.0));
		c *= 1.0 - stains * 0.5 * drip;
	} else if (kind == 1) {
		float row = floor(p.y / 0.145), x = p.x + hash(vec2(row, 1.0)) * 7.0, plank = floor(x / 1.9);
		float h = hash(vec2(row, plank));
		float grain = noise(vec2(x * 1.4 + h * 30.0, p.y * 46.0)) * 0.6 + noise(vec2(x * 5.0, p.y * 150.0)) * 0.4;
		c = mix(a, b, h) * mix(0.65, 1.15, grain);
		float gap = smoothstep(0.004, 0.0, min(abs(fract(p.y / 0.145) - 0.5) * -0.145 + 0.0725, abs(fract(x / 1.9) - 0.5) * -1.9 + 0.95));
		c *= 1.0 - 0.75 * gap;
		rough = mix(0.62, 0.32, n);
	} else if (kind == 2) {
		vec2 g = p / 0.62; vec2 id = floor(g); vec2 q = fract(g) - 0.5; q.x *= mod(id.x + id.y, 2.0) * 2.0 - 1.0;
		float ring = abs(length(q) - 0.36) - 0.035;
		float eye = max(length(q * vec2(1.0, 1.9)) - 0.23, -(length(q) - 0.075));                 // the carpet looks back
		float px = fwidth(g.x) + 0.01;
		c = mix(a, b, smoothstep(px, -px, ring));
		c = mix(c, vec3(0.55, 0.36, 0.12), smoothstep(px, -px, eye) * 0.85);
		c *= mix(0.75, 1.2, fine);
		rough = 0.95;
	} else {
		c = a * mix(0.85, 1.05, fine);
		float crack = smoothstep(0.012, 0.0, abs(fbm(p * 0.8) - 0.5)) * step(0.55, noise(p * 0.5 + 2.0));
		c *= 1.0 - 0.45 * crack;
	}
	float stain = smoothstep(0.52, 0.72, fbm(p * 0.7 + 20.0));
	c = mix(c, c * vec3(0.55, 0.46, 0.34), stain * stains);
	c *= mix(0.86, 1.10, n);
	if (face.y < 0.5 && kind == 0) c *= mix(1.0, 0.55, smoothstep(2.0, 3.7, at.y) * stains);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
