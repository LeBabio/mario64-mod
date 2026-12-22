shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float couleur_ciel;
varying vec3 pm;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = pm.xz * vec2(0.55, 0.9);
	float a = bruit(q + vec2(TIME * 0.35, TIME * 0.12)) + bruit(q * 2.1 - vec2(TIME * 0.28, 0.0)) * 0.6;
	float ligne = smoothstep(0.045, 0.0, abs(fract(a * 1.6) - 0.5) - 0.02);
	vec3 bleu = mix(vec3(0.05, 0.36, 0.55), vec3(0.14, 0.62, 0.72), a * 0.6);
	bleu = mix(bleu, vec3(0.85, 0.97, 0.95), ligne * 0.75);
	vec3 gris = mix(vec3(0.72, 0.69, 0.66), vec3(0.98, 0.95, 0.88), a * 0.5 + ligne * 0.5);
	ALBEDO = mix(gris, bleu, couleur_ciel);
	ALPHA = 0.66 + 0.25 * ligne;
	ROUGHNESS = 1.0;
}
