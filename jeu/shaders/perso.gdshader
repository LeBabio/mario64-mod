shader_type spatial;
render_mode specular_disabled;
#include "couleurs.gdshaderinc"
// Les personnages et les objets : aplats doux, ombre franche et chaude, liseré de lumière.
uniform vec3 teinte : source_color = vec3(1.0);
uniform bool par_sommet = false;
uniform float vivant = 0.0;       // 1 : garde toujours ses couleurs (Ocre, les éclats...)
uniform float lueur = 0.0;
uniform float clignote = 0.0;
uniform float brillant = 0.0;
uniform float feuillage = 0.0;
uniform vec3 de[4];               // des teintes remplacées par d'autres : les tenues d'Ocre
uniform vec3 en[4];
uniform int echanges = 0;
varying vec3 pm;
varying float crayon;
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = teinte * (par_sommet ? COLOR.rgb : vec3(1.0));
	for (int i = 0; i < echanges; i++) if (distance(c, de[i]) < 0.035) { c = en[i]; break; }
	if (feuillage > 0.5) {               // des touches de pinceau, en écailles
		vec3 q = pm * 3.1;
		float b = bruit(q.xy + q.z * 0.7) * 0.5 + bruit(q.zy * 2.3 + q.x) * 0.5;
		c *= mix(vec3(0.74, 0.84, 0.92), vec3(1.22, 1.13, 0.86), smoothstep(0.30, 0.70, b));
	}
	vec2 s = vivant > 0.5 ? vec2(1.0, 0.0) : couleur_ici(c, pm);
	crayon = 1.0 - s.x;
	vec3 a = mix(au_crayon(c, 0.0), c, s.x);
	ALBEDO = mix(a, vec3(1.0), clignote);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float haut = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.6 + 0.5, 0.0, 1.0);
	EMISSION = a * lueur * s.x + mix(a, vec3(1.0), 0.35) * fr * haut * 0.34 * s.x;
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float o = mix(0.0, 1.0, ATTENUATION);
	float t = min(smoothstep(0.40, 0.62, nl), LIGHT_IS_DIRECTIONAL ? o : 1.0);
	float dem = smoothstep(0.30, 0.50, nl) * (1.0 - smoothstep(0.50, 0.70, nl)) * o * (1.0 - crayon);
	float att = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + vec3(0.62, 0.20, 0.10) * dem * 0.55 * LIGHT_COLOR) * att * hachures(FRAGCOORD.xy, t, crayon) / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR * att * o * smoothstep(0.90, 0.96, dot(NORMAL, h)) * brillant * (1.0 - crayon) / PI;
}
