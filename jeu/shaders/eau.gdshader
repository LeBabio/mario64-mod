shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "couleurs.gdshaderinc"
// Sans le bleu, l'eau n'est que du papier : des vagues dessinées, sur lesquelles on marche.
uniform float force = -1.0;
uniform vec4 choc = vec4(0.0, 0.0, 1.0, 0.0);   // où la feuille vient de plier : x, z, avancée, force
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (couche.y > 0.5 && abs(couche_de(pm) - 2.0) > 0.5) discard;      // (à Sépia, il n'y a d'eau que dans la peinture)
	vec2 q = pm.xz * vec2(0.55, 0.9);
	vec3 b0 = vec3(0.05, 0.36, 0.72), b1 = b0;
	float s = force >= 0.0 ? force : couche.y > 0.5 ? couleur_du_lieu(b0, pm).x : min(couleur_du_lieu(b0, pm).x, couleur_vive(b1, pm));      // (un éclat ne rend pas l'eau à lui tout seul)
	float tps = TIME * s;
	float a = bruit(q + vec2(tps * 0.35, tps * 0.12)) + bruit(q * 2.1 - vec2(tps * 0.28, 0.0)) * 0.6;
	float ligne = smoothstep(0.045, 0.0, abs(fract(a * 1.6) - 0.5) - 0.02);
	vec3 bleu = mix(vec3(0.03, 0.30, 0.52), vec3(0.10, 0.60, 0.72), a * 0.62);
	bleu = mix(bleu, vec3(0.85, 0.97, 0.95), ligne * 0.75);
	float fr = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	bleu = mix(bleu, vec3(0.55, 0.80, 0.92), fr * 0.5);
	// des vaguelettes au crayon, en écailles
	vec2 v = pm.xz * vec2(0.42, 0.75);
	v.x += 0.5 * mod(floor(v.y), 2.0);
	vec2 f = fract(v) - vec2(0.5, 0.15);
	float arc = 1.0 - smoothstep(0.012, 0.035, abs(length(f * vec2(1.0, 1.25)) - 0.40)) * 1.0;
	arc *= step(0.0, f.y) * step(0.35, h2(floor(v)));
	vec3 papier = vec3(0.80, 0.755, 0.66) * (0.95 + 0.07 * bruit(pm.xz * 9.0)) * (1.0 - 0.45 * arc);
	float dc = length(pm.xz - choc.xy) - choc.z * (3.0 + choc.w * 0.16);
	float rond = (1.0 - smoothstep(0.03, 0.10, abs(dc))) + 0.6 * (1.0 - smoothstep(0.03, 0.08, abs(dc + 0.7)));
	papier *= 1.0 - 0.6 * rond * (1.0 - choc.z) * step(0.1, choc.w) - 0.22 * step(0.1, choc.w) * (1.0 - choc.z) * smoothstep(0.0, -2.5, dc);
	ALBEDO = mix(papier, bleu, s);
	ALPHA = mix(1.0, 0.70 + 0.22 * ligne + 0.2 * fr, s);
	if (onde.y > 0.0 && s > 0.5) {            // vue de dessous : un plafond de lumière, clair juste au-dessus de soi
		float v = smoothstep(0.10, 0.80, abs(normalize(CAMERA_POSITION_WORLD - pm).y));
		vec3 c = mix(vec3(0.10, 0.44, 0.62), vec3(0.58, 0.90, 0.95), v);
		ALBEDO = mix(ALBEDO, mix(c, vec3(0.93, 1.0, 0.98), ligne * 0.85), onde.y);
		ALPHA = mix(ALPHA, 0.80, onde.y);
	}
	ROUGHNESS = 1.0;
}
