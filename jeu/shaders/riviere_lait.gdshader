shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "couleurs.gdshaderinc"
// La rivière de lait d'étoiles : un ruban de grands coups de brosse clairs, des étoiles qui descendent le courant.
uniform float longueur = 100.0;     // elle se perd dans le ciel, à chaque bout
varying vec3 pm;
void vertex() {
	VERTEX.y += 0.20 * sin(UV.y * 0.34 - TIME * 0.9 + UV.x * 2.0);
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float v = UV.y - TIME * 2.2;
	float ondule = 0.10 * sin(UV.y * 0.31 + 1.0) + 0.06 * sin(UV.y * 0.83);
	float xx = x + ondule;
	float a = bruit(vec2(xx * 6.0, v * 0.30)) * 0.62 + bruit(vec2(xx * 15.0 + 5.0, v * 0.55)) * 0.38;
	float b = bruit(vec2(xx * 3.0 + 9.0, v * 0.16));
	vec3 c = mix(vec3(0.36, 0.56, 0.95), vec3(0.72, 0.86, 1.0), smoothstep(0.30, 0.62, a));
	c = mix(c, vec3(1.0, 0.985, 0.93), smoothstep(0.52, 0.74, a) * 0.9 + 0.25 * (1.0 - abs(x)));
	c = mix(c, vec3(1.0, 0.90, 0.62), smoothstep(0.60, 0.78, b) * 0.45);
	vec2 e = vec2(UV.x * 7.0, v * 0.95);
	vec2 ce = floor(e);
	vec2 q = fract(e) - 0.5 - 0.28 * (vec2(h2(ce), h2(ce + 5.3)) - 0.5);
	float et = step(0.62, h2(ce + 2.0)) * smoothstep(0.20, 0.10, length(q * vec2(1.0, 0.95)) * (1.0 + 0.45 * cos(5.0 * atan(q.y, q.x))));
	c = mix(c, vec3(1.0, 0.97, 0.74), et);
	float bord = smoothstep(1.0, 0.72, abs(x) + 0.26 * (bruit(vec2(sign(x) * 4.0, v * 0.42)) - 0.35));
	vec2 s = couleur_ici(vec3(0.25, 0.45, 0.85), pm);
	ALBEDO = mix(vec3(dot(c, vec3(0.33))) * vec3(1.0, 0.97, 0.92), c, s.x);
	bord *= smoothstep(0.0, 26.0, UV.y) * smoothstep(0.0, 26.0, longueur - UV.y);
	ALPHA = clamp(bord * (0.70 + 0.30 * smoothstep(0.35, 0.6, a)), 0.0, 1.0);
}
