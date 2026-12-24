shader_type spatial;
render_mode cull_back, depth_draw_always, specular_disabled;
// Une grosse goutte de peinture qui a séché : deux couleurs mal mélangées, prises dans le vernis. On devine ce qu'il y a dedans.
uniform vec3 a = vec3(0.24, 0.5, 0.9);
uniform vec3 b = vec3(0.93, 0.3, 0.2);
uniform vec3 m = vec3(0.55, 0.38, 0.85);
uniform float part = 0.0;            // -1 : la moitié de la première couleur, 1 : celle de la seconde, 0 : encore mêlées
uniform float force = 0.80;
uniform float gris = 0.0;            // sa couleur n'est pas encore trouvée : un gros caillou lisse, opaque, sans indice
varying vec3 pl;
void vertex() { pl = VERTEX; }
void fragment() {
	float an = pl.y * 3.1 + 1.1 * sin(pl.x * 2.3 + pl.y * 1.7) + 0.9 * sin(pl.z * 2.9 - pl.y * 1.1);
	float v = 0.5 + 0.5 * sin(an * 1.9);
	vec3 mele = mix(mix(a, b, smoothstep(0.30, 0.70, v)), m, 0.62 - 0.40 * abs(v - 0.5) * 2.0);
	vec3 c = part < -0.5 ? a : part > 0.5 ? b : mele;
	vec3 terne = mix(vec3(0.70, 0.67, 0.63), vec3(0.80, 0.78, 0.74), smoothstep(-1.0, 2.6, pl.y));
	c = mix(c, terne, gris);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bord = pow(1.0 - nv, 2.2);
	float haut = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	vec3 r = reflect(-VIEW, NORMAL);
	float eclat = smoothstep(0.90, 0.95, dot(r, normalize(vec3(-0.45, 0.75, 0.50))));
	ALBEDO = c * (0.82 + 0.26 * haut);
	EMISSION = c * mix(0.22, 0.06, gris) + vec3(1.0) * (0.75 * eclat + 0.28 * bord * smoothstep(-0.2, 0.8, haut));
	ALPHA = mix(clamp(force * (0.62 + 0.55 * bord) + 0.6 * eclat, 0.0, 1.0), 1.0, gris);
	ROUGHNESS = 1.0;
}
