shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "roue.gdshaderinc"
// Le vent : de longs traits de pinceau qui filent le long d'un ruban, tournés vers l'œil, et qui s'effilent aux deux bouts.
// Sommet : le milieu du ruban ; NORMAL : le sens du vent ; UV : (distance le long du ruban, -1 ou 1) ; UV2 : (graine, longueur du ruban).
uniform float vitesse = 13.0;
uniform float pas = 17.0;            // la distance entre deux traits
uniform float trait = 9.0;           // la longueur d'un trait
uniform float large = 0.085;
uniform float force = 0.0;
uniform vec3 clair : source_color = vec3(1.0);
uniform vec3 bord : source_color = vec3(0.45, 0.66, 0.86);
uniform vec2 pres = vec2(1.6, 4.5);
varying vec2 d;
varying vec2 g;
varying float loin;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = CAMERA_POSITION_WORLD - p;
	loin = length(v);
	vec3 c = cross(t, v / max(loin, 0.001));
	c /= max(length(c), 0.05);
	d = UV; g = UV2;
	// de loin, le trait garde au moins un pixel et demi : il ne scintille pas
	float l = max(large * (0.75 + 0.5 * fract(UV2.x * 7.31)), loin * 0.0026);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + c * UV.y * l, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(v, 0.0)).xyz);
}
void fragment() {
	float x = (d.x - TIME * vitesse * (0.86 + 0.28 * fract(g.x * 3.7))) / pas + g.x;
	float n = floor(x);
	float h = fract(sin((n + floor(g.x * 97.0)) * 78.233) * 43758.5453);
	float q = fract(x) * pas / (trait * (0.55 + 0.6 * h));          // 0 : la queue ; 1 : la tête
	float dedans = step(q, 1.0) * step(0.18, h);
	float effile = pow(clamp(q, 0.0, 1.0), 0.8) * smoothstep(1.0, 0.86, q) * dedans;      // fin derrière, plein devant
	float bouts = smoothstep(0.0, 3.0, d.x) * smoothstep(0.0, 3.0, g.y - d.x);
	float v = abs(d.y);
	float larg = effile * bouts;
	float a = smoothstep(larg, larg - 0.35 * larg - fwidth(d.y), v) * step(0.02, larg);
	float coeur = smoothstep(larg * 0.72, larg * 0.40, v);
	ALBEDO = mix(bord, clair, coeur);
	ALBEDO = connu(ALBEDO);
	ALPHA = clamp(a * mix(0.55, 0.95, coeur) * force * smoothstep(pres.x, pres.y, loin), 0.0, 1.0);
}
