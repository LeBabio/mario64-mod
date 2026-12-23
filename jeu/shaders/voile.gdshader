shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Un grand voile de gaze, peint ou non : la lumière passe à travers.
uniform vec3 c = vec3(0.97, 0.95, 0.90);
uniform float peint = 0.0;          // la peinture coule du haut vers le bas
uniform float ondule = 1.0;
varying vec3 pl;
void vertex() {
	float bas = 1.0 - UV.y;
	float k = UV.y;
	VERTEX.z += (0.16 * sin(VERTEX.x * 2.6 + TIME * 1.3) + 0.07 * sin(VERTEX.x * 5.3 - TIME * 1.9 + VERTEX.y)) * (0.25 + k) * ondule;
	pl = VERTEX;
}
void fragment() {
	float pli = 0.5 + 0.5 * sin(pl.x * 5.2 + sin(pl.y * 0.8) * 0.6 + TIME * 0.5);
	float coule = peint * 1.25 - UV.y + 0.05 * sin(pl.x * 9.0) + 0.03 * sin(pl.x * 23.0);
	float d = smoothstep(0.0, 0.02, coule);
	vec3 blanc = vec3(0.97, 0.95, 0.90);
	ALBEDO = mix(blanc, c, d) * (0.86 + 0.18 * pli) + 0.05;
	float ourlet = max(step(0.965, UV.y), step(0.475, abs(UV.x - 0.5)));
	ALPHA = mix(mix(0.42, 0.62, d) + 0.10 * pli, 0.92, ourlet);
}
