shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "couleurs.gdshaderinc"
// Un mur du Blanc : une grande feuille froissée, qui brûle à partir d'un point.
uniform vec2 taille = vec2(4.0);
uniform vec2 point = vec2(0.5);
uniform float brule = 0.0;
uniform float mouille = 0.0;            // trempé : gris-bleu, plus sombre
uniform bool rond = false;             // un bouchon : on ne garde que le disque
varying vec3 pm;
void vertex() {
	vec2 p = UV * taille;
	float b = bruit(p * 0.9) + 0.5 * bruit(p * 2.3);
	VERTEX.z += (b - 0.75) * 0.34 * smoothstep(0.0, 0.5, min(UV.x, 1.0 - UV.x) * taille.x);
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (rond && length(UV - 0.5) > 0.5) discard;
	vec2 p = UV * taille;
	float pli = bruit(p * 0.8) + 0.5 * bruit(p * 2.1 + 4.0);
	float arete = smoothstep(0.06, 0.0, abs(fract(pli * 3.0) - 0.5));
	vec3 c = mix(vec3(0.93, 0.90, 0.83), vec3(0.99, 0.98, 0.95), smoothstep(0.5, 1.1, pli)) * (1.0 - 0.14 * arete);
	float g = smoothstep(0.02, 0.0, abs(fract((p.x + p.y) * 0.9 + 0.2 * pli) - 0.5)) * step(0.62, bruit(p * 0.5 + 9.0));
	c *= 1.0 - 0.22 * g;                       // quelques traits de crayon oubliés
	c = mix(c, c * vec3(0.62, 0.70, 0.80), mouille);
	float d = length((UV - point) * taille) + 1.3 * (bruit(p * 1.8) - 0.5);
	float r = brule * (length(taille) + 1.0);
	float bord = brule > 0.0 ? smoothstep(r - 0.1, r + 0.55, d) : 1.0;
	if (brule > 0.0 && d < r) discard;
	ALBEDO = mix(vec3(0.16, 0.09, 0.07), c, bord);
	EMISSION = vec3(1.6, 0.55, 0.12) * (1.0 - smoothstep(r, r + 0.25, d)) * step(0.001, brule) + c * 0.10 * bord;
	ROUGHNESS = 1.0;
}
