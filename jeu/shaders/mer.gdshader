shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled;
#include "couleurs.gdshaderinc"
// La mer, jusqu'à l'horizon (outils/mer.py peint le rivage, scripts/mer.gd tient les règles).
// Sans le bleu, c'est une feuille : des vagues au crayon qui s'effacent quand on s'éloigne, puis plus rien de dessiné.
uniform sampler2D rivage : filter_linear, repeat_disable;       // rouge : la profondeur ; vert : là où il y a de la mer
uniform sampler2D large : filter_linear, repeat_disable;        // rouge : à combien on est de la terre ; vert : du pont
uniform float d = 75.0;                          // le demi-côté du terrain
uniform float e = 295.0;                         // celui de l'image du large
uniform float temps = 0.0;                       // (le même que dans mer.gd : les vagues qu'on voit sont celles qui portent Ocre)
uniform float vraie = 0.0;                       // le bleu est revenu
uniform float pont = 0.0;                        // la porte est ouverte : le long du pont, on est chez soi
uniform vec4 choc = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec3 soleil = vec3(0.0, 1.0, 0.0);
uniform vec3 jour = vec3(1.27, 1.24, 1.17);      // la lumière que reçoit une surface à plat
uniform float soir = 0.0;
uniform float nuit = 0.0;
varying vec3 pm;
varying float loin;                              // à combien on est de la terre
float terre(vec2 p) {
	vec4 t = textureLod(large, clamp((p + e) / (2.0 * e), 0.0, 1.0), 0.0) * 255.0;
	return min(t.r, mix(999.0, t.g + 10.0, pont));
}
float houle(vec2 p, float t, float a) {          // (la même chose dans mer.gd)
	return 0.05 * sin(t * 0.8 + p.x * 0.05) + a * (0.55 * sin(p.x * 0.16 + p.y * 0.09 + t * 1.1) + 0.45 * sin(p.y * 0.21 - p.x * 0.07 + t * 1.45));
}
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	loin = terre(pm.xz);
	pm.y += houle(pm.xz, temps, 0.95 * smoothstep(28.0, 80.0, loin)) * vraie;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(pm, 1.0)).xyz;
}
void fragment() {
	vec2 u = (pm.xz + d) / (2.0 * d);
	vec4 r = texture(rivage, clamp(u, 0.0, 1.0));
	float dehors = max(abs(pm.x), abs(pm.z)) - d;                              // (au-delà du carré, la mer passe sous le pays qui continue)
	if (r.g < 0.5 && dehors < 0.0) discard;
	vec4 gr = texture(large, clamp((pm.xz + e) / (2.0 * e), 0.0, 1.0));
	float ici = gr.r * 255.0;
	vec2 o = pm.xz - CAMERA_POSITION_WORLD.xz;
	float dist = length(o), fin = 1.0 - smoothstep(35.0, 170.0, dist);          // de loin, les petits traits se fondent
	vec4 pal = mix(pal_avant, pal_apres, pal_plus.w);
	// l'horizon : la même couleur que le bas du ciel (shaders/ciel.gdshader)
	vec3 ho = mix(vec3(0.955, 0.92, 0.84), mix(vec3(1.0, 0.89, 0.54), vec3(1.0, 0.74, 0.40), pal.w), pal.x * 0.85);
	ho = mix(ho, mix(vec3(0.76, 0.90, 0.97), mix(vec3(0.99, 0.945, 0.76), vec3(1.0, 0.90, 0.74), pal.w), 0.67 * pal.x), pal.y);
	ho = mix(ho, vec3(1.0, 0.725, 0.443), soir);
	ho = mix(ho, vec3(0.096, 0.115, 0.29), nuit);
	ho = connu(ho);
	// la vraie eau
	vec3 b0 = vec3(0.05, 0.36, 0.72), b1 = b0;
	float s = couleur_vive(b1, pm), vif = couleur_du_lieu(b0, pm).x;            // (un lieu délavé a une mer délavée, mais c'est de l'eau)
	vec2 q = pm.xz * vec2(0.40, 0.66);
	float t = temps * s;
	float a = bruit(q + vec2(t * 0.35, t * 0.12)) + bruit(q * 2.1 - vec2(t * 0.28, 0.0)) * 0.6;
	float ligne = smoothstep(0.045, 0.0, abs(fract(a * 1.6) - 0.5) - 0.02) * fin;
	float prof = mix(r.r, max(gr.b, smoothstep(e - 40.0, e, max(abs(pm.x), abs(pm.z)))), smoothstep(-3.0, 3.0, dehors)) * 7.0;
	vec3 bleu = mix(vec3(0.40, 0.84, 0.80), vec3(0.10, 0.62, 0.75), smoothstep(0.1, 2.0, prof));
	bleu = mix(bleu, vec3(0.04, 0.36, 0.60), smoothstep(1.5, 6.5, prof));
	bleu = mix(bleu, vec3(0.03, 0.29, 0.53), smoothstep(30.0, 90.0, ici));
	float gros = bruit(pm.xz * 0.045 + t * 0.03) * 0.6 + bruit(pm.xz * vec2(0.13, 0.20) - t * 0.05) * 0.4;
	bleu *= 0.88 + 0.26 * gros;
	bleu = mix(dot(bleu, vec3(0.25, 0.50, 0.25)) * vec3(0.94, 1.06, 1.10), bleu, 0.45 + 0.55 * clamp(vif, 0.0, 1.0));
	bleu = mix(bleu, vec3(0.85, 0.97, 0.95), ligne * 0.62);
	// l'écume, qui va et vient sur le sable
	float bo = prof + 0.10 * sin(t * 0.8 + pm.x * 0.05) + 0.28 * (bruit(pm.xz * 0.8) - 0.5);
	float ec = smoothstep(0.30, 0.12, bo) + smoothstep(0.10, 0.03, abs(fract(bo * 0.95 + t * 0.10) - 0.5)) * smoothstep(1.7, 0.5, bo) * 0.65;
	ec *= mix(1.0, smoothstep(0.30, 0.62, bruit(pm.xz * 2.3 + t * 0.12)), 0.55);
	bleu = mix(bleu, vec3(0.97, 0.99, 0.96), clamp(ec, 0.0, 1.0) * mix(0.55, 1.0, fin));
	// le soleil sur l'eau : une traînée d'éclats
	vec3 v = normalize(pm - CAMERA_POSITION_WORLD);
	float tr = pow(max(0.0, dot(normalize(v.xz + 0.0001), normalize(soleil.xz + 0.0001))), 40.0);
	vec2 g = pm.xz * vec2(1.3, 1.3) / (1.0 + dist * 0.02);
	float ecl = step(0.80, bruit(g + t * 0.6)) * tr * smoothstep(8.0, 60.0, dist);
	bleu = mix(bleu, vec3(1.0, 0.97, 0.80), ecl * 0.8 * (1.0 - nuit));
	// le papier : des vaguelettes au crayon, de plus en plus légères
	vec2 w = pm.xz * vec2(0.36, 0.62);
	w.x += 0.5 * mod(floor(w.y), 2.0);
	vec2 f = fract(w) - vec2(0.5, 0.15);
	float arc = 1.0 - smoothstep(0.012, 0.035, abs(length(f * vec2(1.0, 1.25)) - 0.40));
	arc *= step(0.0, f.y) * step(0.35 + 0.65 * smoothstep(12.0, 56.0, loin), h2(floor(w))) * fin;
	float nu = smoothstep(14.0, 60.0, loin);
	vec3 feuille = mix(mix(vec3(0.80, 0.778, 0.742), vec3(0.80, 0.755, 0.66), pal.x), mix(vec3(0.980, 0.970, 0.952), vec3(0.985, 0.972, 0.94), pal.x), nu) * (0.96 + 0.05 * bruit(pm.xz * 9.0) * fin) * (1.0 - 0.42 * arc);
	float cote = smoothstep(0.06, 0.02, abs(prof - 0.10 - 0.05 * bruit(pm.xz * 1.5))) + 0.6 * smoothstep(0.05, 0.02, abs(prof - 0.55 - 0.12 * bruit(pm.xz * 0.9)));
	feuille *= 1.0 - 0.45 * clamp(cote, 0.0, 1.0) * fin;                          // le trait de côte
	float dc = length(pm.xz - choc.xy) - choc.z * (3.0 + choc.w * 0.16);
	float rond = (1.0 - smoothstep(0.03, 0.10, abs(dc))) + 0.6 * (1.0 - smoothstep(0.03, 0.08, abs(dc + 0.7)));
	feuille *= 1.0 - 0.6 * rond * (1.0 - choc.z) * step(0.1, choc.w) - 0.22 * step(0.1, choc.w) * (1.0 - choc.z) * smoothstep(0.0, -2.5, dc);
	vec2 sj = vec2(0.0);
	if (s < 0.5) trace_ici(feuille, pm, vec3(0.0, 1.0, 0.0), sj);
	vec3 c = mix(feuille, bleu, s);
	float k = smoothstep(60.0, 1500.0, dist);
	k = 1.0 - (1.0 - k) * (1.0 - k);
	k = max(k, nu * (1.0 - s) * smoothstep(20.0, 200.0, dist));
	ho = mix(ho, mix(connu(vec3(0.36, 0.67, 0.84)), ho * vec3(0.72, 0.66, 0.80), max(soir, nuit)), 0.72 * s);      // (avec le bleu, on garde une ligne à l'horizon)
	ALPHA = mix(1.0, clamp(0.50 + 0.50 * smoothstep(0.1, 3.6, prof) + 0.3 * ligne + ec, 0.0, 1.0), s);
	ALBEDO = mix(c * mix(1.0, 0.45, nuit), ho / max(jour, vec3(0.05)), k);        // (pas d'EMISSION : mêlée à la lumière, elle ferait un anneau sombre)
	EMISSION = feuille * sj.y;
	if (onde.y > 0.0 && s > 0.5) {                // vue de dessous
		float h = smoothstep(0.10, 0.80, abs(v.y));
		vec3 p = mix(vec3(0.10, 0.44, 0.62), vec3(0.58, 0.90, 0.95), h);
		p = mix(p, vec3(0.93, 1.0, 0.98), ligne * 0.85);
		p = mix(p, vec3(0.08, 0.36, 0.56), smoothstep(8.0, 44.0, dist));
		ALBEDO = mix(ALBEDO, p, onde.y);
		EMISSION *= 1.0 - onde.y;
		ALPHA = mix(ALPHA, mix(0.80, 1.0, smoothstep(20.0, 44.0, dist)), onde.y);
	}
	ROUGHNESS = 1.0;
}
