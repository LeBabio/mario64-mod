shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "couleurs.gdshaderinc"
// Sans le bleu, l'eau n'est que du papier : des vagues dessinées, sur lesquelles on marche.
uniform float force = -1.0;
uniform vec4 choc = vec4(0.0, 0.0, 1.0, 0.0);   // où la feuille vient de plier : x, z, avancée, force
// ce qui vit sous la feuille (Marine, dans la Vallée) : elle la soulève, elle la déchire, et on voit son ombre au travers
uniform float piece = 0.0;                       // 1 : le morceau de feuille qui se bombe ; 0 : tout le lac, qui s'efface dessous
uniform vec4 bosse = vec4(0.0);                  // x, z, rayon, hauteur
uniform vec3 trou = vec3(0.0);                   // x, z, rayon
uniform vec4 dessous = vec4(0.0);                // son ombre : x, z, où elle regarde, et combien on la voit
uniform float yeux = 0.0;
uniform float coeur = 0.0;                       // le bleu qu'elle serre dans ses bras
uniform float clair = 0.0;                       // les trois lumières passent au travers
uniform vec3 fenetres[3];                        // les ronds de lumière qu'on lui a faits : x, z, rayon
varying vec3 pm;
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (piece > 0.5 && bosse.w > 0.0) {
		vec2 d = pm.xz - bosse.xy;
		float R = bosse.z, r = (R * R + bosse.w * bosse.w) / (2.0 * bosse.w), l = min(length(d), R);
		float y = sqrt(max(r * r - l * l, 0.0)) - (r - bosse.w);
		pm.y += max(y, 0.0);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(pm, 1.0)).xyz;
		NORMAL = normalize(vec3(d.x, sqrt(max(r * r - l * l, 0.01)), d.y));
	}
}
// son ombre, vue d'en haut : une grosse goutte, deux nageoires, une queue
float ombre_de(vec2 q) {
	float c = length(q / vec2(1.55, 1.70)) - 1.0;
	c = min(c, length((q + vec2(0.0, 1.55)) / vec2(0.85, 1.55)) - 1.0);
	c = min(c, length((vec2(abs(q.x), q.y) - vec2(1.75, -0.15)) / vec2(0.95, 0.42)) - 1.0);
	c = min(c, length((vec2(abs(q.x), q.y) - vec2(0.55, -3.15)) / vec2(0.70, 0.34)) - 1.0);
	return c;
}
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
	vec4 pal = mix(pal_avant, pal_apres, clamp(pal_plus.w, 0.0, 1.0));
	vec3 papier = mix(vec3(0.80, 0.778, 0.742), vec3(0.80, 0.755, 0.66), pal.x) * (0.95 + 0.07 * bruit(pm.xz * 9.0)) * (1.0 - 0.45 * arc);
	float dc = length(pm.xz - choc.xy) - choc.z * (3.0 + choc.w * 0.16);
	float rond = (1.0 - smoothstep(0.03, 0.10, abs(dc))) + 0.6 * (1.0 - smoothstep(0.03, 0.08, abs(dc + 0.7)));
	papier *= 1.0 - 0.6 * rond * (1.0 - choc.z) * step(0.1, choc.w) - 0.22 * step(0.1, choc.w) * (1.0 - choc.z) * smoothstep(0.0, -2.5, dc);
	if (s < 0.5) {
		float lb = length(pm.xz - bosse.xy);
		if (piece < 0.5 && bosse.w > 0.0 && lb < bosse.z - 0.02) discard;
		if (piece > 0.5 && lb > bosse.z) discard;
		if (trou.z > 0.0) {
			vec2 dt = pm.xz - trou.xy;
			float an = atan(dt.y, dt.x);
			if (length(dt) < trou.z * (0.93 + 0.10 * abs(fract(an * 2.546) - 0.5) + 0.05 * sin(an * 7.0))) discard;
		}
		papier = mix(papier, mix(papier, vec3(0.99, 0.975, 0.93), 0.72), clair * (0.70 + 0.30 * bruit(pm.xz * 0.35 + TIME * 0.15)));      // (presque blanc : ce qu'on y peint se voit)
		if (dessous.w > 0.0) {
			vec2 d = pm.xz - dessous.xy;
			float cs = cos(dessous.z), sn = sin(dessous.z);
			vec2 q = vec2(d.x * cs - d.y * sn, d.x * sn + d.y * cs);
			q.x += 0.16 * sin(TIME * 2.3 + q.y * 1.3) * smoothstep(0.3, -3.0, q.y);
			float o = smoothstep(0.42, -0.30, ombre_de(q) + 0.10 * (bruit(pm.xz * 1.7) - 0.5)) * dessous.w * (piece > 0.5 ? 0.45 : 1.0);
			float h_ = smoothstep(0.30, 0.70, abs(fract((pm.x + pm.z) * 2.6) - 0.5) * 2.0);
			papier *= mix(vec3(1.0), vec3(0.50, 0.50, 0.56) * (0.90 + 0.16 * h_), o);
			float b_ = smoothstep(1.35, 0.15, length(q - vec2(0.0, 0.10))) * coeur * dessous.w;
			papier = mix(papier, vec3(0.20, 0.58, 0.95), b_ * 0.85);
			float y_ = smoothstep(0.30, 0.20, length((vec2(abs(q.x), q.y) - vec2(0.58, 0.92)) * vec2(1.0, 1.0 + 6.0 * (1.0 - yeux)))) * yeux * dessous.w;
			papier = mix(papier, vec3(0.97, 0.95, 0.88), y_ * 0.92);
		}
		if (piece > 0.5) {                        // tendue à craquer : des plis partent du sommet
			float an = atan(pm.z - bosse.y, pm.x - bosse.x), k = lb / max(bosse.z, 0.01);
			papier *= 1.0 - 0.20 * smoothstep(0.10, 0.02, abs(fract(an * 1.75 + 0.3 * sin(k * 5.0)) - 0.5)) * smoothstep(0.05, 0.35, k) * smoothstep(1.0, 0.6, k) * min(bosse.w, 1.0);
			papier *= 1.0 - 0.45 * smoothstep(0.05, 0.0, abs(k - 0.985));
		}
		vec2 sj = vec2(0.0);
		trace_ici(papier, pm, vec3(0.0, 1.0, 0.0), sj);
		for (int i = 0; i < 3; i++) {
			if (fenetres[i].z <= 0.0) continue;
			float l = length(pm.xz - fenetres[i].xy);
			float f = smoothstep(fenetres[i].z, fenetres[i].z - 0.5, l + 0.25 * (bruit(pm.xz * 1.3) - 0.5));
			papier = mix(papier, vec3(1.0, 0.89, 0.54), f * 0.80);
			sj.y = max(sj.y, f * (0.35 + 0.12 * sin(TIME * 1.7 + float(i) * 2.0)));
		}
		EMISSION = papier * sj.y;
	}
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
