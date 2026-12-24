shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
#include "couleurs.gdshaderinc"
uniform vec3 encre : source_color = vec3(0.16, 0.10, 0.17);
uniform float trait = 0.009;
uniform vec3 teinte = vec3(1.0);          // une tache d'une autre encre
uniform bool par_sommet = false;
uniform float pres = 0.0;
uniform float vent = 0.0;
void vertex() {
	if (vent > 0.5) {
		VERTEX = vent_feuilles(VERTEX, MODEL_MATRIX[3].xyz);
		if (distance(MODEL_MATRIX[3].xyz, frole.xyz) < 4.0) VERTEX += (inverse(MODEL_MATRIX) * vec4(ecarte((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 0.0)).xyz;
	}
	float loin = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	float e = trait * clamp(loin * 0.18, 0.45, 2.6);
	VERTEX += NORMAL * e * (par_sommet ? COLOR.a : 1.0);
	if (par_sommet && COLOR.a < 0.05) VERTEX = vec3(0.0);
}
void fragment() {
	if (pres > 0.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < pres) discard;      // (tout près de la caméra : on voit à travers)
	vec3 c = par_sommet ? mix(encre, COLOR.rgb * teinte * 0.34, 0.72) : encre;
	ALBEDO = mix(vec3(dot(c, vec3(0.30, 0.55, 0.15))) * vec3(1.04, 1.0, 0.96), c, clamp(0.5 * pal_apres.w + 0.3 * pal_apres.y + 0.2 * pal_apres.x, 0.0, 1.0)); }      // l'encre du trait aussi : du crayon gris au début
