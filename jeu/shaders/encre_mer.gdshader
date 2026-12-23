shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "couleurs.gdshaderinc"
// La mer d'encre, sous le livre : presque noire, avec des reflets de plume qui passent lentement.
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = pm.xz * vec2(0.13, 0.20);
	float a = bruit(q + vec2(TIME * 0.05, TIME * 0.02)) + 0.6 * bruit(q * 2.3 - vec2(TIME * 0.07, 0.0));
	float loin = smoothstep(60.0, 260.0, length(VERTEX));
	float l = abs(fract(a * 1.5) - 0.5);
	float ligne = smoothstep(0.05, 0.0, l - 0.012) * (1.0 - loin);
	float nappe = smoothstep(0.75, 1.35, a);
	vec3 c = mix(vec3(0.115, 0.115, 0.235), vec3(0.185, 0.180, 0.355), nappe);
	c = mix(c, vec3(0.50, 0.51, 0.76), ligne * 0.55);
	float fr = pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0);
	c = mix(c, vec3(0.62, 0.58, 0.72), fr * 0.55);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += vec3(0.62) * (LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0) / 1.0; }
