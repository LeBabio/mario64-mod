shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// L'écriture de Garance : des lignes à la main, qui ne luisent qu'en violet.
uniform float force = 0.0;
uniform float graine = 0.0;
uniform float lu = 0.0;
float h1(float x) { return fract(sin(x * 91.7 + graine) * 4371.3); }
void fragment() {
	vec2 p = vec2(UV.x * 2.4, UV.y * 1.6);
	float ligne = floor(p.y / 0.32);
	float y = fract(p.y / 0.32) - 0.5;
	float x = p.x;
	float fin = 1.5 + 0.75 * h1(ligne + 3.0);
	float mot = step(0.22, fract(x * (1.6 + 0.5 * h1(ligne)) + h1(ligne * 2.0)));
	float ecrit = 0.17 * sin(x * 31.0 + ligne * 5.0) * (0.55 + 0.45 * sin(x * 9.0 + graine)) + 0.05 * sin(x * 13.0);
	float t = smoothstep(0.17, 0.05, abs(y - ecrit) - 0.02 * sin(x * 40.0)) * mot;
	t *= step(0.15, x) * step(x, fin) * step(0.5, ligne + 0.6) * step(ligne, 3.5);
	float halo = smoothstep(1.0, 0.2, length((UV - 0.5) * vec2(1.7, 1.9)));
	vec3 c = mix(vec3(0.80, 0.60, 1.0), vec3(1.0, 0.88, 0.62), lu);
	ALBEDO = mix(c * 0.5, c * 1.4, t);
	ALPHA = force * max(t, 0.20 * halo) * (0.88 + 0.12 * sin(TIME * 2.0 + UV.x * 5.0));
}
