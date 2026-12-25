shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "couleurs.gdshaderinc"
// Une chute d'eau (scripts/cascade.gd) : UV.x d'un bord à l'autre (0 à 1), UV.y en mètres depuis le haut. Sans le bleu, un dessin arrêté.
uniform float long_ = 10.0;
uniform float large_ = 3.0;
uniform float coule = 1.0;                        // 0 : à sec, 1 : elle coule (la carte qu'on peint peut l'ouvrir)
uniform float avance = 1.0;                       // jusqu'où l'eau est descendue, quand elle s'ouvre (0 à 1)
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 b0 = vec3(0.05, 0.36, 0.72);
	float s = min(couleur_du_lieu(b0, pm).x, couleur_vive(b0, pm));
	float x = (UV.x - 0.5) * large_, y = UV.y;
	float t = TIME * s;
	// des filets qui tombent, de plus en plus vite
	float v = y * 0.55 - t * 3.4;
	float n = bruit(vec2(x * 2.3, v)) * 0.6 + bruit(vec2(x * 5.7 + 3.0, v * 1.7)) * 0.4;
	float fil = smoothstep(0.47, 0.62, n);
	float mince = smoothstep(0.045, 0.0, abs(n - 0.46) - 0.02);
	float bord = abs(UV.x - 0.5) * 2.0 + 0.30 * (bruit(vec2(y * 0.9 - t * 2.2, floor(UV.x * 2.0) * 7.0)) - 0.5);
	if (bord > 0.97 || y > avance * long_ + 0.6 * (bruit(vec2(x * 3.0, TIME)) - 0.5) || coule < 0.01) discard;
	vec3 eau = mix(vec3(0.26, 0.66, 0.86), vec3(0.62, 0.90, 0.97), n);
	eau = mix(eau, vec3(0.97, 1.0, 1.0), clamp(fil + 0.75 * mince, 0.0, 1.0));
	float pied = smoothstep(long_ - 2.2, long_, y + 0.8 * bruit(vec2(x * 1.7, t * 1.5)));      // l'écume du bas, et la lèvre du haut
	eau = mix(eau, vec3(0.97, 1.0, 1.0), max(pied * 0.85, smoothstep(0.7, 0.0, y) * 0.55));
	// au crayon : des traits qui tombent, sans bouger
	vec4 pal = mix(pal_avant, pal_apres, clamp(pal_plus.w, 0.0, 1.0));
	float col = floor(x * 3.2);
	float tr = smoothstep(0.10, 0.03, abs(fract(x * 3.2) - 0.5 - 0.18 * sin(y * 0.7 + col * 2.1))) * step(0.42, bruit(vec2(col * 3.7, y * 0.55 + col)));
	vec3 papier = mix(vec3(0.90, 0.88, 0.85), vec3(0.90, 0.85, 0.75), pal.x) * (0.95 + 0.07 * bruit(pm.xy * 9.0)) * (1.0 - 0.50 * tr) * (1.0 - 0.5 * smoothstep(0.90, 0.96, bord));
	ALBEDO = mix(papier, eau, s);
	EMISSION = eau * s * 0.42;
	ALPHA = mix(1.0, mix(0.74, 1.0, clamp(fil + mince + pied, 0.0, 1.0)), s) * coule;
	ROUGHNESS = 1.0;
}
