shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Le trait de plume. La profondeur brute est linéaire à l'écran sur une face plane : sa dérivée seconde
// ne s'allume donc que sur les arêtes et les silhouettes.
uniform sampler2D profondeur : hint_depth_texture, filter_nearest, repeat_disable;
global uniform float couleur_ciel;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float p(vec2 u) { return texture(profondeur, u).r; }
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float d = p(SCREEN_UV);
	// (la main tremble un peu)
	vec2 u = SCREEN_UV + vec2(sin(SCREEN_UV.y * 190.0), cos(SCREEN_UV.x * 230.0)) * px * 0.7;
	float c = p(u);
	float e = 1.1 * max(1.0, VIEWPORT_SIZE.y / 900.0);
	float l = abs(p(u + vec2(px.x * e, 0)) + p(u - vec2(px.x * e, 0)) - 2.0 * c) + abs(p(u + vec2(0, px.y * e)) + p(u - vec2(0, px.y * e)) - 2.0 * c);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	float loin = -v.z / v.w;
	float t = smoothstep(0.022 + loin * 0.0007, 0.085 + loin * 0.0012, l / max(c, 0.00002)) * (1.0 - smoothstep(60.0, 230.0, loin) * 0.85);
	if (d <= 0.000001) t *= 0.6;
	ALBEDO = mix(vec3(0.30, 0.26, 0.27), vec3(0.15, 0.10, 0.17), couleur_ciel);
	ALPHA = t * mix(0.85, 0.55, couleur_ciel);
}
