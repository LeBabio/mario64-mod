shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "roue.gdshaderinc"
// L'arc-en-ciel d'un lieu qui a retrouvé toutes ses couleurs : six bandes à la craie, et les pieds dans la brume.
uniform float force = 0.0;              // 0 : rien, 1 : tout l'arc (il se dessine d'un pied à l'autre)
varying vec2 p;
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { p = VERTEX.xy; }
void fragment() {
	float r = length(p), a = atan(p.y, -p.x) / PI;                  // 0 : le pied gauche, 1 : le pied droit
	float k = (r - 0.80) / 0.17;
	float w = bruit(vec2(a * 40.0, k * 6.0)) * 0.10 - 0.05;
	float b = (k + w) * 6.0;
	vec3 c = b < 1.0 ? vec3(0.55, 0.42, 0.85) : b < 2.0 ? vec3(0.22, 0.58, 0.90) : b < 3.0 ? vec3(0.45, 0.78, 0.32) : b < 4.0 ? vec3(0.99, 0.84, 0.28) : b < 5.0 ? vec3(0.98, 0.60, 0.22) : vec3(0.93, 0.33, 0.27);
	float bord = smoothstep(0.0, 0.05, k + w) * smoothstep(1.0, 0.95, k + w);
	float craie = 0.72 + 0.28 * smoothstep(0.30, 0.62, bruit(p * 90.0) * 0.6 + bruit(p * 210.0) * 0.4);
	ALBEDO = mix(c, vec3(1.0), 0.16);
	ALBEDO = connu(ALBEDO);
	ALPHA = clamp(bord * craie * smoothstep(0.02, 0.34, p.y) * smoothstep(a - 0.02, a + 0.02, force * 1.06) * 0.62, 0.0, 1.0);
}
