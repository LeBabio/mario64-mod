shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// la trace de charbon que laisse l'ombre de Fusain : pleine au milieu, poudreuse au bord
varying vec3 m;
varying vec2 p;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 q) {
	vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; p = VERTEX.xz / 0.62; }
void fragment() {
	float grain = bruit(m.xz * 9.0) * 0.6 + bruit(m.xz * 31.0) * 0.4;
	float bord = 1.0 - length(p);
	ALBEDO = mix(vec3(0.17, 0.16, 0.20), vec3(0.27, 0.25, 0.31), step(0.62, grain));
	ALPHA = smoothstep(0.0, 0.10, bord - 0.34 * grain + 0.05) * 0.93;
}
