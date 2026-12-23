shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "couleurs.gdshaderinc"
// L'eau du Reflet : elle montre l'autre monde (scripts/reflet.gd), avec des rides au crayon et les ronds des pas d'Ocre. Elle ne le montre pas, lui.
uniform sampler2D image : filter_linear, repeat_disable;
uniform float soir = 0.0;
uniform vec4 ronds[10];               // x, z, âge, force
uniform vec4 moi = vec4(0.0);         // Ocre : où il va retomber
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(VERTEX);
	float pres = 1.0 - smoothstep(10.0, 60.0, d);
	vec2 q = pm.xz * vec2(0.50, 0.95);
	float a = bruit(q + vec2(TIME * 0.16, TIME * 0.07)) + bruit(q * 2.1 - vec2(TIME * 0.13, 0.0)) * 0.6;
	vec2 pente = vec2(bruit(pm.xz * 0.9 + TIME * 0.22) - 0.5, bruit(pm.zx * 1.1 - TIME * 0.18) - 0.5);
	float anneau = 0.0;
	for (int i = 0; i < 10; i++) {
		if (ronds[i].w <= 0.0) continue;
		vec2 v = pm.xz - ronds[i].xy;
		float r = length(v), k = ronds[i].z / 1.8, f = ronds[i].w;
		float e = r - ronds[i].z * (1.6 + 2.2 * f);
		float o = (exp(-e * e * 14.0) + 0.6 * exp(-(e + 0.6) * (e + 0.6) * 22.0)) * (1.0 - k) * min(1.0, f * 1.4);
		anneau += o;
		pente += v / max(r, 0.05) * o * 2.2 * sin(e * 6.0);
	}
	vec2 u = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + pente * vec2(0.010, 0.016) * mix(0.35, 1.0, pres);
	vec3 c = texture(image, clamp(u, vec2(0.002), vec2(0.998))).rgb;
	float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 fond = mix(vec3(0.20, 0.55, 0.66), vec3(0.24, 0.22, 0.50), soir);
	c = mix(mix(c, fond, 0.24), c, fr);                       // de haut, on devine l'eau ; de loin, c'est un miroir
	float ligne = smoothstep(0.040, 0.0, abs(fract(a * 1.5) - 0.5) - 0.012) * pres;
	vec3 clair = mix(vec3(1.0, 0.97, 0.90), vec3(0.86, 0.82, 1.0), soir);
	c = mix(c, clair, ligne * 0.30 + min(1.0, anneau) * 0.65);
	if (moi.w > 0.5 && moi.y > 0.25) {                        // l'ombre de ses pieds : c'est là qu'il touchera l'eau
		float r = length(pm.xz - moi.xz);
		c *= 1.0 - 0.38 * (1.0 - smoothstep(0.30, 0.44, r));
		c = mix(c, clair, 0.55 * (1.0 - smoothstep(0.03, 0.06, abs(r - 0.52))));
	}
	vec2 s = vec2(1.0, 0.0);
	trace_ici(c, pm, vec3(0.0, 1.0, 0.0), s);
	ALBEDO = c;
}
