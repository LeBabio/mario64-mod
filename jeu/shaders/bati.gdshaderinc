// Les bâtiments et le terrain des lieux sculptés : couleur par sommet x matière peinte. L'alpha de la matière porte le trait de crayon.
uniform sampler2D image : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float echelle = 0.4;          // motifs par mètre (projection sur les trois axes)
uniform bool par_uv = false;
uniform bool sol = false;
uniform bool falaise = false;         // les pentes raides du terrain montrent la roche
uniform sampler2D image_roche : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool a_plat = false;         // de la roche : ce qui est à plat (le dessus, le sol d'une grotte) a son propre dessin, sans les couches
uniform sampler2D image_dessus : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 teinte_roche : source_color = vec3(0.86, 0.68, 0.50);
uniform float lueur = 0.0;
uniform bool souple = false;         // des fleurs : elles s'écartent
// une maison repeinte : la couleur part du coup de pinceau et gagne toute la maison
uniform vec4 mur = vec4(0.0);         // couleur, force
uniform vec4 mur_avant = vec4(0.0);
uniform float vive_avant = 0.0;
uniform vec4 su = vec4(1.0);          // ce qu'elle a retrouvé au dernier coup de pinceau : jaune, bleu, vert, rouge ; et le violet
uniform float su_violet = 1.0;
uniform vec4 su_avant = vec4(1.0);
uniform float su_violet_avant = 1.0;
uniform vec3 impact = vec3(0.0);
uniform float etendue = 0.0;
#ifdef PAR_COUCHE
uniform int presence = 7;             // dans quelles couches il existe : 1 l'esquisse, 2 la peinture, 4 le blanc
#endif
uniform vec4 enduit = vec4(0.0);      // une parcelle de la carte qu'on peint : sa teinte, et combien elle couvre
uniform vec3 enduit_ou = vec3(0.0);   // où (x, z), et jusqu'où
uniform float lavis = 0.0;            // la ville retrouve sa teinte de sépia, en rond autour de « lavis_ou »
uniform vec3 lavis_ou = vec3(0.0);
varying vec3 pm;
varying vec3 nm;
varying float crayon;
void vertex() {
	if (souple) VERTEX += (inverse(MODEL_MATRIX) * vec4(ecarte((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 0.0)).xyz;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = NORMAL;
}
vec4 matiere(vec2 uv, vec3 pos, vec3 nor) {
	if (par_uv) return texture(image, uv);
	vec3 p = pos * echelle;
	vec3 b = pow(abs(normalize(nor)), vec3(6.0));
	b /= b.x + b.y + b.z;
	vec4 d = a_plat ? texture(image_dessus, p.xz) : texture(image, p.xz);
	return texture(image, p.zy * vec2(1.0, -1.0)) * b.x + d * b.y + texture(image, p.xy * vec2(1.0, -1.0)) * b.z;
}
void fragment() {
#ifdef PAR_COUCHE
	if ((presence & (1 << (int(couche_de(pm) + 0.5) - 1))) == 0) discard;
#endif
#ifdef PAR_REFLET
	if ((CAMERA_VISIBLE_LAYERS & 1u) == 0u && pm.y < 0.0) discard;        // vu dans le miroir : rien ne dépasse sous l'eau
#endif
	vec4 m = matiere(UV, pm, nm);
	if (sol) {                       // de près, le trait reste net même si l'image est étirée
		float pres = 1.0 - smoothstep(20.0, 32.0, length(VERTEX));
		if (pres > 0.0 && par_uv) {
			vec4 o; vec2 g;
			lisse_poids(UV, vec2(textureSize(image, 0)), o, g);
			vec4 b = mix(mix(textureLod(image, o.xy, 0.0), textureLod(image, o.zy, 0.0), g.x),
				mix(textureLod(image, o.xw, 0.0), textureLod(image, o.zw, 0.0), g.x), g.y);
			m = mix(m, b, pres);
		}
		m.a = smoothstep(0.42, 0.72, m.a);
		// de près : des touches de pinceau et du grain, pour que le sol ne soit pas flou
		float fin = 1.0 - smoothstep(9.0, 22.0, length(VERTEX));
		if (fin > 0.0) {
			float t = bruit(pm.xz * vec2(3.0, 9.0)) * 0.5 + bruit(pm.zx * vec2(7.0, 23.0) + 5.0) * 0.3 + bruit(pm.xz * 41.0) * 0.2;
			m.rgb *= mix(1.0, 0.78 + 0.44 * t, fin);
		}
	}
	if (falaise) {
		float r = 1.0 - smoothstep(0.60, 0.72, normalize(nm).y + 0.22 * (bruit(pm.xz * 0.9 + pm.y * 0.7) - 0.5));
		vec3 gn = normalize(cross(dFdx(pm), dFdy(pm)));       // la vraie pente du triangle : un mur étroit a des normales trop douces
		float raide = 1.0 - smoothstep(0.42, 0.52, abs(gn.y));
		r = max(r, raide);
		vec3 q = pm * 0.13;
		vec3 b = pow(abs(mix(normalize(nm), gn, raide)), vec3(5.0)) * vec3(1.0, 0.35, 1.0);
		b /= b.x + b.y + b.z;
		vec4 t = texture(image_roche, q.zy * vec2(1.0, -1.0)) * b.x + texture(image_roche, q.xz) * b.y + texture(image_roche, q.xy * vec2(1.0, -1.0)) * b.z;
		m = mix(m, vec4(t.rgb * teinte_roche * (0.86 + 0.22 * smoothstep(-6.0, 16.0, pm.y)), t.a), r);
	}
	vec3 vc = COLOR.rgb;
	float dedans = 0.0, front = 0.0;
	if (etendue > 0.0) {
		float d = distance(pm, impact) + bruit(pm.xz * 1.3 + pm.y * 1.7) * 1.3 - 0.6;
		dedans = smoothstep(etendue, etendue - 0.35, d);
		front = dedans * smoothstep(etendue - 1.1, etendue - 0.2, d) * step(etendue, 24.0);
	}
	if (COLOR.a > 0.5) {
		vec4 k = mix(mur_avant, mur, dedans);
		vc = mix(vc, k.rgb, k.a);
	}
	vec3 peint = m.rgb * vc;
	if (enduit.a > 0.0) {
		float d = length(pm.xz - enduit_ou.xy) + (bruit(pm.xz * 0.8) - 0.5) * 1.5 + (bruit(pm.xz * 3.1) - 0.5) * 0.4;
		float k = enduit.a * smoothstep(enduit_ou.z, enduit_ou.z - 0.35, d);
		peint = mix(peint, enduit.rgb * (0.30 + 0.62 * dot(m.rgb, vec3(0.30, 0.55, 0.15))) * (0.90 + 0.2 * bruit(pm.xz * vec2(0.5, 4.0))), k);
	}
	if (lavis > 0.0) {
		float d = distance(pm, lavis_ou) + bruit(pm.xz * 0.9 + pm.y * 1.1) * 3.0;
		float k = smoothstep(lavis, lavis - 1.6, d);
		float gris = dot(peint, vec3(0.30, 0.55, 0.15));
		vec3 se = mix(vec3(0.25, 0.13, 0.08), vec3(0.86, 0.64, 0.40), smoothstep(0.15, 1.05, gris + 0.16 * (bruit(pm.xz * 0.6 + pm.y * 0.8) - 0.5)));
		se = mix(se, vec3(0.62, 0.36, 0.20), 0.45 * smoothstep(0.55, 0.75, bruit(floor(pm.xz * 0.45) * 3.7 + 1.3)));
		peint = mix(peint, se, k);
	}
	if (sol) peint *= 0.93 + 0.14 * bruit(pm.xz * 5.0) * bruit(pm.zx * 11.0 + 3.0) * 2.0;
	float g = bruit(pm.xz * 0.09 + pm.y * 0.05) * 0.6 + bruit(pm.xz * 0.31 + pm.y * 0.3) * 0.4;
	vec3 vrai = peint;
	vec2 s = couleur_du_lieu(peint, pm);
	if (vive_avant > 0.0 || dedans > 0.0) {
		vec4 fa; float vi, gr;
		familles(vrai, fa, vi, gr);
		s.x = max(s.x, mix(vive_avant * part(su_avant, su_violet_avant, fa, vi, gr), part(su, su_violet, fa, vi, gr), dedans));
	}
	if (couche.y < 3.5) peint *= mix(vec3(0.88, 0.92, 1.0), vec3(1.10, 1.05, 0.94), g);
	peint = couche_teinte(peint, pm);              // (la peinture d'Ocre, elle, tient dans toutes les couches)
	if (couche.y < 3.5 && (couche.y > 2.5 || couche.x > 2.5)) {        // le blanc : les murs tirent vers le lilas, avec de longues coulures ; le dessus reste clair
		float bl = step(2.5, couche_de(pm));
		float mur3 = 1.0 - smoothstep(0.35, 0.86, abs(normalize(nm).y));
		float coul = bruit(vec2((pm.x + pm.z) * 1.7, pm.y * 0.16)) * 0.65 + bruit(vec2((pm.x - pm.z) * 5.0, pm.y * 0.35)) * 0.35;
		vec3 v = mix(vec3(0.945, 0.94, 0.93) * (0.95 + 0.09 * bruit(pm.xz * 0.35)), vec3(0.74, 0.76, 0.92) * (0.86 + 0.24 * smoothstep(0.34, 0.66, coul)), mur3);
		peint *= mix(vec3(1.0), v, bl);
	}
	trace_ici(peint, pm, normalize(nm), s);
#ifdef PAR_REFLET
	if (sol && (CAMERA_VISIBLE_LAYERS & 6u) == 4u) peint = mix(peint, vec3(dot(peint, vec3(0.32, 0.46, 0.22))) * vec3(0.86, 0.78, 1.28), 0.62);      // le soir, l'herbe est bleue
#endif
	float trait = 1.0 - m.a;
	peint *= 1.0 - (sol ? 0.20 : 0.30) * trait;
	vec3 papier = au_crayon(peint, trait) * (0.96 + 0.07 * bruit(pm.xz * 14.0 + pm.y * 11.0));
	crayon = 1.0 - s.x;
	vec3 feu_;
	vec3 a = eclaire(mix(papier, peint, s.x), pm, feu_);
	vec3 dans = sous_l_eau(a, pm, normalize(nm));
	float lj = lueur_jaune(pm);
	ALBEDO = a;
	EMISSION = dans + feu_ + (s.y + front * 1.2) * vec3(0.80, 0.72, 0.55) + peint * lueur * s.x + a * lj * vec3(1.0, 0.82, 0.42);
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float t = min(smoothstep(0.32, 0.76, nl), ATTENUATION);
	vec3 ombre = bleu_d_ombre() * (1.0 - t) * (1.0 - crayon);
	float lim = t * (1.0 - t) * 4.0;
	vec3 c = LIGHT_COLOR * t + ombre + rose_du_bord() * lim * (1.0 - crayon);
	DIFFUSE_LIGHT += c * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) * hachures(FRAGCOORD.xy, t, crayon) / PI;
}
