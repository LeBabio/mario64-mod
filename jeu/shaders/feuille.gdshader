shader_type spatial;
render_mode unshaded, cull_disabled;
#include "couleurs.gdshaderinc"
// Une feuille de papier peinte : une affiche, au mur ou dans le vent.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic;
uniform float vent = 0.0;
varying vec3 pm;
void vertex() {
	float k = vent * (0.25 + UV.y * 0.0 + (1.0 - UV.y) * 0.75);
	VERTEX.z += k * (0.10 * sin(TIME * 7.0 + VERTEX.y * 4.0 + VERTEX.x * 2.0) + 0.05 * sin(TIME * 11.0 + VERTEX.x * 6.0));
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = texture(image, FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y)).rgb;
	float s = couleur_vive(c, pm);
	c = mix(au_crayon(c, 0.0), c, s);
	if (!FRONT_FACING) c = mix(c, vec3(0.965, 0.930, 0.830), 0.86);      // le dos : on devine l'encre à travers
	ALBEDO = c;
}
