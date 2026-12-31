shader_type spatial;
// Wet asphalt or paving with puddles. Position based, so it never repeats visibly.
uniform vec3 base : source_color = vec3(0.075, 0.075, 0.082);
uniform float slabs = 0.0;
uniform float wet = 1.0;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 3.0) * 0.15 + noise(p * 9.0) * 0.08; }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = at.xz;
	float n = fbm(p * 1.4), grit = mix(noise(p * 90.0), 0.5, clamp(fwidth(p.x) * 60.0, 0.0, 1.0));
	vec3 c = base * mix(0.7, 1.25, n) * mix(0.8, 1.2, grit);
	if (slabs > 0.5) {
		vec2 s = p * vec2(0.9, 0.95);
		vec2 g = abs(fract(s) - 0.5);
		c *= mix(0.8, 1.15, hash(floor(s))) * mix(1.0, 0.45, smoothstep(0.475, 0.495, max(g.x, g.y)));
	}
	float puddle = smoothstep(0.55, 0.62, fbm(p * 0.55 + 11.0)) * wet;
	float ring = sin(length(fract(p * 1.3) - 0.5) * 60.0 - TIME * 9.0) * puddle * 0.02 * step(0.6, hash(floor(p * 1.3) + floor(TIME * 1.5)));
	ALBEDO = mix(c, c * 0.62, puddle);
	ROUGHNESS = mix(mix(0.75, 0.38, wet), 0.09, puddle) + grit * 0.06 * (1.0 - puddle);
	SPECULAR = 0.6;
	float graze = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.20, 0.14, 0.115) * puddle * mix(0.35, 1.0, graze);   // sky glow, for when screen reflections are off
	NORMAL = normalize(NORMAL + vec3(ring, ring, 0.0));
}
