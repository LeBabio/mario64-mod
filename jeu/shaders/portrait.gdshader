shader_type spatial;
render_mode unshaded, cull_disabled;
// le grand portrait : au crayon, puis chacun retrouve ses couleurs (places : dans quel souvenir on est, de 1 à 9, et un grain)
#include "couleurs.gdshaderinc"
uniform sampler2D couleurs : filter_linear_mipmap;
uniform sampler2D crayon : filter_linear_mipmap;
uniform sampler2D places : filter_nearest;
uniform float fait = 0.0;
void fragment() {
	vec2 q = texture(places, UV).rg;
	float n = floor(q.r * 255.0 / 25.0 + 0.5);                 // 1 à 9
	float g = q.g;
	float p = clamp(fait - (n - 1.0), 0.0, 1.0);
	float k = smoothstep(g - 0.10, g + 0.02, p * 1.14 - 0.10);
	float bord = smoothstep(0.0, 0.5, k) * (1.0 - smoothstep(0.5, 1.0, k)) * step(0.001, p) * step(p, 0.999);
	vec3 a = texture(crayon, UV).rgb;
	vec3 b = texture(couleurs, UV).rgb;
	float s = couleur_vive(b, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	b = mix(a, b, s);
	ALBEDO = mix(a, b, k) * (1.0 - 0.25 * bord);
}
