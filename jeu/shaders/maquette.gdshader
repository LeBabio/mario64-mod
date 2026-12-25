shader_type spatial;
render_mode cull_back, specular_disabled;
#include "couleurs.gdshaderinc"
// Le pays posé sur une table (scripts/maquette.gd) : la même couleur que là-bas, à l'endroit qu'elle représente.
uniform sampler2D image : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool par_image = false;       // le sol : l'image peinte du pays ; sinon, une couleur par sommet
uniform vec3 centre = vec3(0.0);      // le milieu de la maquette, dans le vrai pays
uniform float bord = 1000.0;          // (en mètres du vrai pays)
uniform vec2 milieu = vec2(1.0e6);    // le rond de la table, si « centre » est celui d'une pièce
uniform vec4 teinte = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 vrai;                    // l'endroit du vrai pays
varying vec3 pm;
varying float crayon;
void vertex() { vrai = VERTEX + centre; pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (length(vrai.xz - (milieu.x < 1.0e5 ? milieu : centre.xz)) > bord) discard;
	vec3 c = COLOR.rgb;
	float trait = 0.0;
	if (par_image) {
		vec4 m = texture(image, UV);
		c = m.rgb * COLOR.rgb;
		trait = 1.0 - smoothstep(0.42, 0.72, m.a);
	}
	c = mix(c, teinte.rgb * (0.35 + 0.65 * dot(c, vec3(0.30, 0.55, 0.15)) / 0.62), teinte.a);
	vec2 s = couleur_du_lieu(c, vrai);
	c *= 0.95 + 0.10 * bruit(pm.xz * 46.0 + pm.y * 30.0);          // (du papier mâché, peint à la main)
	c *= 1.0 - 0.35 * trait;
	crayon = 1.0 - s.x;
	ALBEDO = mix(au_crayon(c, trait * 0.5), c, s.x);
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float t = min(smoothstep(0.34, 0.74, nl), ATTENUATION);
	vec3 c = LIGHT_COLOR * t + bleu_d_ombre() * (1.0 - t) * (1.0 - crayon) + rose_du_bord() * t * (1.0 - t) * 4.0 * (1.0 - crayon);
	DIFFUSE_LIGHT += c * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) / PI;
}
