shader_type spatial;
render_mode cull_back, specular_disabled;
// La grande toile de la fin : là où Ocre passe son pinceau, sa couleur sèche, et le monde apparaît dessous. (scripts/grande_toile.gd)
uniform sampler2D monde : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D masque : filter_linear, repeat_disable;      // la couleur posée, et sa force
uniform sampler2D age : filter_linear, repeat_disable;         // quand
uniform vec2 taille = vec2(44.0, 33.0);
uniform float maintenant = 0.0;
uniform vec2 tout_ou = vec2(0.0);      // à la fin, le reste vient tout seul, en rond
uniform float tout = 0.0;
uniform vec4 tache = vec4(0.0);        // la première tache : x, z, sa taille, son dessin
uniform vec3 tache_c : source_color = vec3(1.0, 0.8, 0.2);
uniform vec4 tache2 = vec4(0.0);       // celle qui signe
uniform vec3 tache2_c : source_color = vec3(0.17, 0.64, 0.67);
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float bruit(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
vec4 doux(sampler2D s, vec2 uv) {      // sans marches d'escalier
	vec2 ts = vec2(textureSize(s, 0));
	vec2 p = uv * ts - 0.5, f = fract(p);
	p = floor(p);
	vec2 q = 1.0 - f, w0 = q * q * q / 6.0, w3 = f * f * f / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0, w2 = 1.0 - w0 - w1 - w3, g = w2 + w3;
	vec4 o = vec4((p - 0.5 + w1 / (w0 + w1)) / ts, (p + 1.5 + w3 / g) / ts);
	return mix(mix(texture(s, o.xy), texture(s, o.zy), g.x), mix(texture(s, o.xw), texture(s, o.zw), g.x), g.y);
}
float eclabousse(vec4 t, vec2 p) {     // une tache, de travers, avec ses gouttes
	if (t.z <= 0.0) return 0.0;
	vec2 d = p - t.xy;
	float a = atan(d.y, d.x) + t.w, r = length(d);
	float R = t.z * (0.78 + 0.17 * sin(a * 2.0 + 0.6) + 0.13 * sin(a * 3.0 + 1.9) + 0.10 * sin(a * 7.0 + 0.4) + 0.06 * bruit(vec2(a * 9.0, t.w)));
	float s = smoothstep(R, R - 0.06, r);
	for (int i = 0; i < 9; i++) {
		float b = float(i) * 2.399 + t.w * 1.7, l = t.z * (1.10 + 0.55 * h2(vec2(float(i), t.w)));
		s = max(s, smoothstep(0.02, -0.03, length(d - l * vec2(cos(b), sin(b))) - t.z * (0.05 + 0.10 * h2(vec2(t.w, float(i) + 3.0)))));
	}
	return s;
}
void fragment() {
	vec2 p = (UV - 0.5) * taille;
	float n = bruit(p * 1.9) * 0.6 + bruit(p * 6.0) * 0.4;
	vec4 m = doux(masque, UV);
	float a = m.a + 0.20 * (n - 0.5) + 0.06 * (bruit(p * 17.0) - 0.5);
	float peint = smoothstep(0.40, 0.45, a);
	float d = distance(p, tout_ou) + 5.0 * (bruit(p * 0.5) - 0.5) + 1.6 * (n - 0.5);
	float vague = tout > 0.0 ? smoothstep(tout, tout - 0.8, d) : 0.0;
	float front = vague * smoothstep(tout - 3.4, tout - 0.4, d);
	// la toile nue : le tissage, et ce qu'elle a effacé
	vec3 nu = vec3(0.925, 0.920, 0.905) - 0.050 * bruit(p * 34.0) - 0.030 * bruit(p * 0.6);
	float t = smoothstep(0.05, 0.02, abs(p.y + 3.5 - 2.6 * sin(p.x * 0.16) - 0.8 * bruit(p * 0.4)));
	t = max(t, smoothstep(0.05, 0.02, abs(length(p - vec2(9.0, -4.0)) - 3.4 - 0.2 * bruit(p))));
	nu = mix(nu, vec3(0.74, 0.72, 0.76), t * 0.30);
	// le monde, avec ses coups de pinceau
	vec2 w = UV + (vec2(bruit(p * 3.1), bruit(p * 3.1 + 40.0)) - 0.5) * 0.0065;
	vec3 c = texture(monde, w).rgb;
	float poil = bruit(vec2(p.x * 1.1 + p.y * 0.4, p.y * 9.0 - p.x * 2.0));
	c *= 0.90 + 0.20 * poil;
	// la couleur fraîche, puis elle sèche et le monde remonte
	float frais = 1.0 - smoothstep(0.35, 1.7, maintenant - doux(age, UV).r + 0.5 * n);
	float bord = peint * (1.0 - smoothstep(0.42, 0.56, a));
	vec3 coul = m.rgb / max(m.a, 0.05) * (0.86 + 0.28 * poil);
	vec3 fini = mix(c, coul, max(frais, 0.30 * bord));
	fini = mix(fini, c, vague);
	fini = mix(fini, vec3(1.0, 0.93, 0.70), front * 0.75);
	c = mix(nu, fini, max(peint, vague));
	float s1 = eclabousse(tache, p), s2 = eclabousse(tache2, p);
	c = mix(c, tache_c * (0.88 + 0.24 * poil), s1);
	c = mix(c, tache2_c * (0.88 + 0.24 * poil), s2);
	ALBEDO = c;
	EMISSION = vec3(0.10, 0.08, 0.04) * front;
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float t = min(smoothstep(0.32, 0.76, nl), ATTENUATION);
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + vec3(0.10, 0.10, 0.26) * (1.0 - t)) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) / PI;
}
