shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "roue.gdshaderinc"
// la lueur des lampadaires, le soir et la nuit (scripts/chantiers.gd) : une boule de lumière, et sa flaque au sol
uniform float force = 0.0;
uniform bool flaque = false;
uniform vec3 teinte = vec3(1.0, 0.76, 0.40);
void vertex() {
	if (!flaque) MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = flaque ? pow(max(0.0, 1.0 - r), 1.3) * 0.60 : 0.95 * pow(max(0.0, 1.0 - r), 2.0) + 0.6 * smoothstep(0.20, 0.02, r);
	ALBEDO = teinte * a * force;
	ALBEDO = connu(ALBEDO);
	ALPHA = 1.0;
}
