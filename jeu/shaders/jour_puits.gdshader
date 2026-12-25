shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
#include "roue.gdshaderinc"
// Le jour qui tombe dans le puits : une colonne de lumière pâle, plus douce vers le bas.
varying float bas;
void vertex() { bas = clamp(0.5 - VERTEX.y / 42.0, 0.0, 1.0); }
void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), VIEW)), 1.4);
	float a = atan(NORMAL.x, NORMAL.z);
	float ray = 0.7 + 0.3 * sin(UV.x * 44.0 + TIME * 0.12) * sin(UV.x * 17.0 - TIME * 0.07);
	ALBEDO = vec3(0.62, 0.84, 1.0) * bord * ray * 0.20 * pow(1.0 - bas, 1.2);
	ALBEDO = connu(ALBEDO);
}
