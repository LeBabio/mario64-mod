shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_always, blend_mix;
#include "couleurs.gdshaderinc"
// L'herbe et les fleurs : dessinées après l'encre, pour rester douces.
varying vec3 pm;
varying float pied;
varying float crayon;
uniform vec2 portee = vec2(48.0, 74.0);      // d'ici à là, elle rentre dans le sol
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	pied = clamp(VERTEX.y / 0.32, 0.0, 1.0);
	float s = sin(TIME * 1.7 + p.x * 0.35 + p.z * 0.25) + 0.5 * sin(TIME * 3.1 + p.x * 1.3);
	VERTEX.x += s * 0.16 * VERTEX.y;
	VERTEX *= 1.0 - smoothstep(portee.x, portee.y, distance(p, CAMERA_POSITION_WORLD));      // au loin, elle rentre dans le sol
	if (distance(p, frole.xyz) < 1.5) VERTEX += (inverse(MODEL_MATRIX) * vec4(ecarte((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) * vec3(0.8, 1.0, 0.8) * pied, 0.0)).xyz;
	NORMAL = normalize((vec4(0.0, 1.0, 0.0, 0.0) * MODEL_MATRIX).xyz);
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = COLOR.a < 0.4 ? vec3(1.0, 0.80, 0.26) : (COLOR.a < 0.8 ? vec3(0.42, 0.72, 0.30) : COLOR.rgb);
	float g = bruit(pm.xz * 0.09 + pm.y * 0.05) * 0.6 + bruit(pm.xz * 0.31) * 0.4;
	vec2 s = couleur_du_lieu(c, pm);
	c *= mix(vec3(0.84, 0.90, 1.0), vec3(1.14, 1.08, 0.92), g) * (COLOR.a < 0.95 ? 1.0 : mix(0.98, 1.24, pied));
	vec3 neuf = c;
	trace_ici(neuf, pm, vec3(0.0, 1.0, 0.0), s);
	c = mix(c, neuf, 0.85);
	crayon = 1.0 - s.x;
	ALBEDO = mix(mix(vec3(0.60, 0.585, 0.56), vec3(0.85, 0.83, 0.79), pied), c, s.x);
	if ((CAMERA_VISIBLE_LAYERS & 6u) == 4u) ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.32, 0.46, 0.22))) * vec3(0.84, 0.78, 1.30), 0.66);      // le soir du Reflet
	ALBEDO = couche_teinte(ALBEDO, pm);
	EMISSION = s.y * vec3(0.8, 0.72, 0.55) + ALBEDO * lueur_jaune(pm) * vec3(1.0, 0.82, 0.42);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = 1.0;
}
void light() {
	float t = min(smoothstep(0.34, 0.74, dot(NORMAL, LIGHT) * 0.5 + 0.5), ATTENUATION);
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + bleu_d_ombre() * (1.0 - t) * (1.0 - crayon)) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) / PI;
}
