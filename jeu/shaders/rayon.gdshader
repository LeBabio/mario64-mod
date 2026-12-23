shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
// Le rayon d'un phare, debout jusqu'au ciel (UV.y : 0 en haut).
uniform vec3 teinte = vec3(1.0);
uniform float force = 0.75;
void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), VIEW)), 1.5);
	float vague = 0.86 + 0.14 * sin(UV.y * 60.0 + TIME * 1.7) * sin(UV.x * 18.85 + TIME * 0.4);
	float haut = smoothstep(0.0, 0.35, UV.y);
	ALBEDO = mix(teinte, vec3(1.0), 0.45 * bord * bord);
	ALPHA = clamp(bord * vague * haut * force * (FRONT_FACING ? 0.62 : 0.30), 0.0, 1.0);
}
