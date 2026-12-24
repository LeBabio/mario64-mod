shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Deux ou trois couleurs posées l'une sur l'autre : elles tournent, se resserrent, et n'en font plus qu'une.
uniform vec3 ca;
uniform vec3 cb;
uniform vec3 cc;
uniform vec3 fin;                   // la couleur obtenue
uniform float nb = 2.0;             // combien de bras
uniform float juste = 0.0;          // 1 : elles s'effacent dans la lumière, chaque chose reprend sa couleur
uniform float t = 0.0;              // de 0 à 1
varying vec2 p;
void vertex() { p = UV * 2.0 - 1.0; }
void fragment() {
	float r = length(p);
	float a = atan(p.y, p.x) + 7.0 * t * (1.4 - r) + 2.4 * r;
	float q = fract(a / 6.2831853) * nb;
	float o = 0.10 * sin(a * 3.0 + r * 9.0);
	int i = int(floor(mod(q + o + nb, nb)));
	vec3 c = i == 0 ? ca : (i == 1 ? cb : cc);
	float bras = abs(fract(q + o) - 0.5) * 2.0;
	float ouvre = smoothstep(0.0, 0.22, t), ferme = 1.0 - smoothstep(0.62, 1.0, t);
	float bord = r + 0.05 * sin(atan(p.y, p.x) * 7.0 + t * 9.0);
	float plein = 1.0 - smoothstep(0.86 * ouvre - 0.05, 0.86 * ouvre, bord);
	c = mix(c, fin, smoothstep(0.35, 0.75, t) * (1.0 - 0.75 * juste));
	c = mix(c, vec3(1.0, 0.99, 0.93), 0.75 * smoothstep(0.80, 0.97, bras) * (1.0 - r) + juste * 0.6 * smoothstep(0.45, 0.85, t));
	float anneau = smoothstep(0.10, 0.0, abs(r - mix(0.2, 0.98, t))) * (1.0 - t);
	ALBEDO = mix(c, vec3(1.0, 0.98, 0.88), anneau);
	ALPHA = clamp(max(plein * ferme * 0.92, anneau * 0.9), 0.0, 1.0);
}
