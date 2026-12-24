shader_type spatial;
render_mode specular_disabled;
#include "couleurs.gdshaderinc"
// Le fond de la mer, autour du terrain.
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = vec3(0.52, 0.70, 0.66) * (0.90 + 0.12 * bruit(pm.xz * 0.6));
	vec3 l = sous_l_eau(c, pm, vec3(0.0, 1.0, 0.0));
	vec3 g = vec3(0.86, 0.84, 0.79);
	ALBEDO = mix(g, c, couleur_vive(c, pm));
	EMISSION = l * 0.5;
	ROUGHNESS = 1.0;
}
