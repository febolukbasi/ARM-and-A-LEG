shader_type spatial;
// One building front: bricks, grime and rows of windows, some with the light on. Drawn from position, so any box works.
uniform vec3 brick : source_color = vec3(0.30, 0.15, 0.11);
uniform float seed = 1.0;
uniform float shop_height = 3.7;
uniform float lit = 0.35;
global uniform float fever;
varying vec3 at;
varying vec3 face;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.3) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; face = abs(NORMAL); }
void fragment() {
	vec2 p = vec2(face.x > 0.5 ? at.z : at.x, at.y);
	vec2 b = p * vec2(4.2, 12.5);
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec2 cell = floor(b), g = fract(b);
	float soft = clamp(fwidth(b.y) * 1.5, 0.0, 1.0);
	float mortar = 1.0 - (smoothstep(0.02, 0.07, g.x) * smoothstep(0.98, 0.93, g.x) * smoothstep(0.05, 0.14, g.y) * smoothstep(0.95, 0.86, g.y));
	mortar = mix(mortar, 0.25, soft);
	float dirt = noise(p * vec2(0.7, 0.35)) * 0.6 + noise(p * vec2(5.0, 0.8)) * 0.4;
	vec3 c = brick * mix(0.65, 1.2, hash(cell)) * mix(0.45, 1.1, dirt);
	c = mix(c, vec3(0.13, 0.12, 0.11), mortar * 0.8);
	float rough = 0.85, metal = 0.0;
	vec3 glow = vec3(0.0);
	if (p.y > shop_height && face.y < 0.5) {
		vec2 w = vec2(p.x / 2.3, (p.y - shop_height) / 2.9);
		vec2 id = floor(w), q = fract(w);
		q.y += (hash(id + 3.0) - 0.5) * 0.03 + (q.x - 0.5) * (hash(id + 9.0) - 0.5) * 0.08;   // nobody owns a level
		float frame = step(0.24, q.x) * step(q.x, 0.76) * step(0.20, q.y) * step(q.y, 0.80);
		float pane = step(0.28, q.x) * step(q.x, 0.72) * step(0.24, q.y) * step(q.y, 0.765) * step(0.018, abs(q.x - 0.5)) * step(0.012, abs(q.y - 0.52));
		float sill = step(0.21, q.x) * step(q.x, 0.79) * step(0.165, q.y) * step(q.y, 0.20);
		c = mix(c, vec3(0.24, 0.22, 0.19) * mix(0.6, 1.0, dirt), max(frame, sill));
		if (pane > 0.5) {
			float on = step(1.0 - lit, hash(id));
			float curtain = smoothstep(0.30 + 0.12 * hash(id + 5.0), 0.28, q.x) + smoothstep(0.70 - 0.12 * hash(id + 6.0), 0.72, q.x);
			vec3 warm = mix(vec3(1.0, 0.62, 0.27), vec3(0.62, 0.80, 0.55), step(0.8, hash(id + 7.0)));
			// feverish windows look back
			vec2 e = (q - vec2(0.5, 0.52)) * vec2(2.3, 2.9);
			vec2 gaze = clamp((CAMERA_POSITION_WORLD.xy - at.xy) * 0.03, vec2(-0.22), vec2(0.22));
			if (face.x > 0.5) { gaze.x = clamp((CAMERA_POSITION_WORLD.z - at.z) * 0.03, -0.22, 0.22); }
			float shut = step(0.97, sin(TIME * 0.7 + hash(id) * 40.0));
			float iris = 1.0 - smoothstep(0.20, 0.23, length(e - gaze));
			float pupil = 1.0 - smoothstep(0.09, 0.11, length(e - gaze));
			float watching = smoothstep(0.45, 0.75, fever) * step(hash(id + 21.0), 0.25 + fever * 0.6);
			warm = mix(warm, mix(warm, vec3(0.55, 0.10, 0.05), iris) * (1.0 - pupil) * (1.0 - 0.9 * shut), watching);
			c = vec3(0.015, 0.018, 0.025);
			glow = warm * on * mix(0.95, 0.28, clamp(curtain, 0.0, 1.0)) * mix(0.55, 1.1, noise(p * 3.0 + 40.0));
			rough = 0.08;
		}
		c *= 1.0 - 0.5 * step(0.24, q.x) * step(q.x, 0.76) * smoothstep(0.0, 0.17, q.y) * step(q.y, 0.17) * noise(p * vec2(14.0, 1.0));
	}
	ALBEDO = c;
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
}
