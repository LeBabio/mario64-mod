shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec3 encre : source_color = vec3(0.16, 0.10, 0.17);
uniform float trait = 0.011;
uniform bool par_sommet = false;
void vertex() {
	float loin = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	float e = trait * clamp(loin * 0.18, 0.45, 2.6);
	VERTEX += NORMAL * e * (par_sommet ? COLOR.a : 1.0);
	if (par_sommet && COLOR.a < 0.05) VERTEX = vec3(0.0);
}
void fragment() { ALBEDO = par_sommet ? mix(encre, COLOR.rgb * 0.18, 0.55) : encre; }
