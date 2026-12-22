shader_type sky;
global uniform float couleur_ciel;
uniform vec3 haut : source_color = vec3(0.18, 0.47, 0.86);
uniform vec3 bas : source_color = vec3(0.98, 0.90, 0.78);
uniform vec3 fond : source_color = vec3(0.62, 0.78, 0.92);
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float nues(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * bruit(p); p = p * 2.03 + 17.0; a *= 0.5; }
	return s;
}
void sky() {
	vec3 d = EYEDIR;
	float y = clamp(d.y, -1.0, 1.0);
	vec3 c = mix(bas, haut, smoothstep(-0.05, 0.38, y));
	c = mix(c, fond, smoothstep(0.0, -0.35, y));
	// des nuages posés à larges coups de brosse
	vec2 p = d.xz / (abs(y) + 0.16) * 1.1;
	float n = nues(p * vec2(0.8, 1.7) + TIME * 0.012);
	float m = smoothstep(y < 0.0 ? 0.36 : 0.50, y < 0.0 ? 0.50 : 0.60, n) * smoothstep(0.02, 0.22, abs(y));
	float ombre = smoothstep(0.56, 0.74, n);
	c = mix(c, mix(vec3(1.0, 0.97, 0.92), vec3(0.80, 0.82, 0.93), ombre), m * 0.92);
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 papier = vec3(0.97, 0.92, 0.82) * mix(0.84, 1.03, smoothstep(0.35, 1.0, g));
	COLOR = mix(papier, c, couleur_ciel);
}
