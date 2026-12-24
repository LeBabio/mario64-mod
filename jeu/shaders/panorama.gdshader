shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "couleurs.gdshaderinc"
// Un lointain peint, derrière une porte : le haut et les bords se perdent dans le ciel.
uniform sampler2D image : filter_linear_mipmap, repeat_disable;
uniform bool plein = false;             // au fond d'un tunnel : pas de fondu
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(image, UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec2 s = couleur_du_lieu(c, pm);
	ALBEDO = mix(mix(vec3(g), vec3(0.96, 0.94, 0.89), 0.45), c, s.x);
	ALPHA = plein ? 1.0 : smoothstep(0.0, 0.22, UV.y) * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
}
