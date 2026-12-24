shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled, shadows_disabled;
#include "couleurs.gdshaderinc"
// Un lieu vu de loin (scripts/lointains.gd) : une couleur par sommet ; l'alpha dit où la peinture s'arrête (1 : peint, 0 : pas encore).
uniform vec3 jour = vec3(1.27, 1.24, 1.17);
uniform float soir = 0.0;
uniform float nuit = 0.0;
uniform float delave = 0.0;
varying vec3 pm;
varying float crayon;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = COLOR.rgb;
	float dist = length(pm - CAMERA_POSITION_WORLD);
	float s = couleur_vive(c, pm);
	float g = dot(c, vec3(0.25, 0.50, 0.25));
	c = mix(c, mix(vec3(g), vec3(0.93, 0.90, 0.83), 0.35), 0.62 * delave);
	c *= mix(vec3(0.90, 0.94, 1.0), vec3(1.08, 1.04, 0.95), bruit(pm.xz * 0.05 + pm.y * 0.05));
	vec3 papier = au_crayon(c, 0.0);
	crayon = 1.0 - s;
	vec3 a = mix(papier, c, s);
	vec4 pal = mix(pal_avant, pal_apres, pal_plus.w);
	// (la même couleur que le bas du ciel : shaders/ciel.gdshader, shaders/mer.gdshader)
	vec3 ho = mix(vec3(0.955, 0.92, 0.84), mix(vec3(1.0, 0.89, 0.54), vec3(1.0, 0.74, 0.40), pal.w), pal.x * 0.85);
	ho = mix(ho, mix(vec3(0.76, 0.90, 0.97), mix(vec3(0.99, 0.945, 0.76), vec3(1.0, 0.90, 0.74), pal.w), 0.67 * pal.x), pal.y);
	ho = mix(ho, vec3(1.0, 0.725, 0.443), soir);
	ho = mix(ho, vec3(0.096, 0.115, 0.29), nuit);
	ho = connu(ho);
	vec3 brume = mix(ho, mix(connu(vec3(0.62, 0.82, 0.92)), ho * vec3(0.80, 0.76, 0.90), max(soir, nuit)), 0.55 * pal.y);
	float k = 0.62 * smoothstep(40.0, 520.0, dist);
	a = mix(a * mix(1.0, 0.45, nuit), brume / max(jour, vec3(0.05)), k);
	ALBEDO = mix(ho / max(jour, vec3(0.05)), a, smoothstep(0.0, 1.0, COLOR.a));
	ROUGHNESS = 1.0;
	crayon = max(crayon, 0.0);
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float t = 0.22 + 0.78 * smoothstep(0.30, 0.74, nl);          // (de loin, l'ombre est plus claire et plus chaude)
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + bleu_d_ombre() * (1.0 - t) * (1.0 - crayon)) / PI;
}
