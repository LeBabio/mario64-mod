shader_type spatial;
render_mode specular_disabled;
#include "couleurs.gdshaderinc"
// Les personnages et les objets : aplats doux, ombre franche et chaude, liseré de lumière.
uniform vec3 teinte : source_color = vec3(1.0);
uniform bool par_sommet = false;
uniform float doux = 0.0;          // les ombres restent claires sur les visages et les habits
uniform float vivant = 0.0;       // 0 : le décor ; 1 : toutes les couleurs trouvées (Plume, les gouttes...) ; 2 : toujours les siennes (Ocre, et lui seul) ; -1 : jamais
uniform float lueur = 0.0;
uniform float clignote = 0.0;
uniform float brillant = 0.0;
uniform float pres = 0.0;
uniform float feuillage = 0.0;
uniform float vent = 0.0;
uniform float encre = 0.0;         // de l'encre épaisse : plus claire en bas, un reflet net
uniform vec3 encre_bas = vec3(1.35, 1.25, 1.45);
uniform vec3 encre_haut = vec3(0.72, 0.66, 0.92);
uniform float meches = 0.0;        // des cheveux : des mèches, et un reflet en couronne
uniform vec3 de[4];               // des teintes remplacées par d'autres : les tenues d'Ocre
uniform vec3 en[4];
uniform int echanges = 0;
varying vec3 pm;
varying vec3 pl;
varying float crayon;
void vertex() {
	pl = VERTEX;
	if (vent > 0.5) {
		VERTEX = vent_feuilles(VERTEX, MODEL_MATRIX[3].xyz);
		if (distance(MODEL_MATRIX[3].xyz, frole.xyz) < 4.0) VERTEX += (inverse(MODEL_MATRIX) * vec4(ecarte((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 0.0)).xyz;
	}
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (pres > 0.0 && !IN_SHADOW_PASS && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < pres) discard;      // (tout près de la caméra : on voit à travers)
	vec3 c = teinte * (par_sommet ? COLOR.rgb : vec3(1.0));
	for (int i = 0; i < echanges; i++) if (distance(c, de[i]) < 0.035) { c = en[i]; break; }
	if (feuillage > 0.5) {               // des touches de pinceau, en écailles
		vec3 q = pm * 3.1;
		float b = bruit(q.xy + q.z * 0.7) * 0.5 + bruit(q.zy * 2.3 + q.x) * 0.5;
		c *= mix(vec3(0.74, 0.84, 0.92), vec3(1.22, 1.13, 0.86), smoothstep(0.30, 0.70, b));
	}
	if (encre > 0.5) c = mix(c * encre_bas, c * encre_haut, smoothstep(0.05, 0.75, pl.y));
	if (meches > 0.5) {
		float a = atan(pl.x, pl.z);
		float b = bruit(vec2(a * 9.0, pl.y * 2.2)) * 0.6 + bruit(vec2(a * 21.0 + 7.0, pl.y * 3.0)) * 0.4;
		c *= 0.86 + 0.30 * b;
		float ny = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + (b - 0.5) * 0.55;
		c = mix(c, c * 1.5 + vec3(0.10, 0.07, 0.04), smoothstep(0.10, 0.20, ny) * (1.0 - smoothstep(0.34, 0.44, ny)) * 0.55);
	}
	vec2 s = vec2(vivant > 1.5 ? 1.0 : 0.0, 0.0);
	if (abs(vivant) < 0.5) s = couleur_du_lieu(c, pm);
	else if (vivant > 0.5 && vivant < 1.5) s.x = couleur_vive(c, pm);
	crayon = 1.0 - s.x;
	vec3 a = mix(au_crayon(c, 0.0), c, s.x);
	if (abs(vivant) < 0.5) a = couche_teinte(a, pm);
	vec3 feu_ = vec3(0.0);
	if (feux.x > 1.5) {                  // l'essai de la nuit : les choses attendent qu'on les éclaire ; Ocre et les siens gardent un peu de couleur
		vec3 e = eclaire(a, pm, feu_);
		a = mix(e, a, vivant > 0.5 ? 0.62 : 0.0);
		feu_ *= vivant > 0.5 ? 0.30 : 1.0;
	}
	vec3 sec = a;
	vec3 dans = sous_l_eau(a, pm, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) * 0.7;
	if (vivant > 1.5) a = mix(sec, a, 0.45);                       // (Ocre bleuit moins : sa peau deviendrait grise)
	ALBEDO = mix(a, vec3(1.0), clignote);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float haut = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.6 + 0.5, 0.0, 1.0);
	EMISSION = dans + feu_ + a * lueur_jaune(pm) * vec3(1.0, 0.82, 0.42) + a * lueur * s.x + mix(a, vec3(1.0), 0.35) * fr * haut * 0.24 * s.x;
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float o = mix(0.0, 1.0, ATTENUATION);
	float t = mix(LIGHT_IS_DIRECTIONAL ? doux : 0.0, 1.0, min(smoothstep(0.40, 0.62, nl), LIGHT_IS_DIRECTIONAL ? o : 1.0));
	float dem = smoothstep(0.30, 0.50, nl) * (1.0 - smoothstep(0.50, 0.70, nl)) * o * (1.0 - crayon);
	float att = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + vec3(0.55, 0.16, 0.10) * dem * 0.22 * LIGHT_COLOR) * att * hachures(FRAGCOORD.xy, t, crayon) / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR * att * o * smoothstep(0.970, 0.982, dot(NORMAL, h)) * brillant * (1.0 - crayon) / PI;
}
