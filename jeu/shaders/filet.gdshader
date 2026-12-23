shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Un filet de couleur qui coule dans sa rigole (UV.x en travers, UV.y d'un bout à l'autre).
uniform vec3 c = vec3(1.0);
uniform float avance = 0.0;
uniform float longueur = 10.0;
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float l = UV.y * longueur;
	float bord = 0.80 + 0.10 * sin(l * 2.3 - TIME * 3.0) + 0.06 * sin(l * 5.1 + TIME * 2.0);
	float tete = avance * longueur * 1.05 - l + 0.35 * (1.0 - x * x);
	if (x > bord || tete < 0.0 || avance <= 0.0) discard;
	float v = sin(l * 3.4 - TIME * 7.0 + sin(UV.x * 7.0) * 0.8) * 0.5 + 0.5;
	vec3 k = c * (0.92 + 0.10 * v) + vec3(0.16) * smoothstep(0.88, 0.97, v) * (1.0 - x);
	k = mix(k, vec3(1.0), 0.55 * smoothstep(bord - 0.16, bord - 0.03, x));
	ALBEDO = k;
}
