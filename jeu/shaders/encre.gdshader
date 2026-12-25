shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "roue.gdshaderinc"
// Le trait de plume et les ombres de contact, tirés de la profondeur de l'image.
uniform sampler2D profondeur : hint_depth_texture, filter_nearest, repeat_disable;
uniform float mer = -1000.0;     // la hauteur de la mer, s'il y en a une : la plume ne dessine pas ce qui est dessous (ses traits passeraient par-dessus l'eau)
global uniform float fondu;      // plus près que ça (en mètres), quelque chose s'efface en pointillés devant la caméra : la plume ne le dessine plus
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float p(vec2 u, float ici, float bord) { float x = texture(profondeur, u).r; return x > bord ? ici : x; }
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec4 f = PROJECTION_MATRIX * vec4(0.0, 0.0, -fondu, 1.0);
	float bord = fondu > 0.0 ? (f.z / f.w) * 0.5 + 0.5 : 9.0;
	float d = texture(profondeur, SCREEN_UV).r;
	vec2 u = SCREEN_UV + vec2(sin(SCREEN_UV.y * 190.0), cos(SCREEN_UV.x * 230.0)) * px * 0.7;   // (la main tremble un peu)
	float c = p(u, d, bord);
	float e = 1.1 * max(1.0, VIEWPORT_SIZE.y / 900.0);
	float l = abs(p(u + vec2(px.x * e, 0), c, bord) + p(u - vec2(px.x * e, 0), c, bord) - 2.0 * c) + abs(p(u + vec2(0, px.y * e), c, bord) + p(u - vec2(0, px.y * e), c, bord) - 2.0 * c);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	float loin = -v.z / v.w;
	float t = smoothstep(0.022 + loin * 0.0007, 0.085 + loin * 0.0012, l / max(c, 0.00002)) * (1.0 - smoothstep(60.0, 230.0, loin) * 0.85);
	if (d <= 0.000001) t *= 0.6;
	t *= d > bord ? 0.0 : 0.60;
	t *= 1.0 - smoothstep(180.0, 300.0, loin);
	// les creux : combien de voisins sont devant le plan de cette surface ? (la profondeur brute vaut ~1/distance)
	float ao = 0.0;
	if (d > 0.000001 && loin < 140.0 && d <= bord) {
		float k = PROJECTION_MATRIX[1][1] * 0.5;
		float g = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) * 6.283;
		for (int i = 0; i < 5; i++) {
			float a = g + float(i) * 2.513 * 0.5;
			vec2 o = vec2(cos(a), sin(a)) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * k / loin * (0.22 + 0.17 * float(i));
			float x = (p(SCREEN_UV + o, d, bord) + p(SCREEN_UV - o, d, bord)) * 0.5 / d - 1.0;     // 0 sur un plan, > 0 dans un creux
			float m = x * loin;
			ao += smoothstep(0.03, 0.35, m) * (1.0 - smoothstep(0.9, 2.2, m));
		}
		ao = ao / 5.0 * (1.0 - smoothstep(70.0, 140.0, loin));
	}
	ao *= 0.62;
	if (CAMERA_POSITION_WORLD.y > mer) {
		float sous = 1.0 - smoothstep(0.0, 0.8, mer - (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).y);
		t *= sous; ao *= sous;
	}
	vec3 encre = vec3(0.17, 0.11, 0.19), creux = vec3(0.16, 0.10, 0.26);
	ALPHA = 1.0 - (1.0 - t) * (1.0 - ao);
	ALBEDO = connu(mix(creux, encre, t / max(t + ao, 0.0001)));
}
