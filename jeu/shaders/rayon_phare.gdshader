shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
#include "roue.gdshaderinc"
// le rayon du petit phare du bourg (scripts/port.gd) : un cône couché, fort près de la lampe, qui s'efface au loin (UV.y : 0 au loin)
uniform float force = 0.0;
void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float loin = smoothstep(0.0, 0.42, UV.y / 0.5);
	ALBEDO = connu(vec3(1.0, 0.82, 0.45) * bord * loin * force * 0.20);
	ALPHA = 1.0;
}
