shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
#include "roue.gdshaderinc"
// Le faisceau d'un projecteur (un cône ; UV.y va de la lampe au bout).
void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float poussiere = 0.85 + 0.15 * sin(UV.x * 40.0 + TIME) * sin(UV.y * 30.0 - TIME * 0.6);
	ALBEDO = vec3(1.0, 0.84, 0.48) * bord * poussiere * mix(0.10, 0.42, smoothstep(0.35, 1.0, UV.y));
ALBEDO = connu(ALBEDO);
}
