shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "couleurs.gdshaderinc"
// Le décor : peint à la gouache là où la couleur est revenue, croquis sur papier crème ailleurs.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float vent = 0.0;
varying vec3 pm;
varying vec3 nm;
varying float crayon;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (vent > 0.0) {
		float s = sin(TIME * 1.7 + p.x * 0.35 + p.z * 0.25) + 0.5 * sin(TIME * 3.1 + p.x * 1.3);
		VERTEX.x += s * vent * max(0.0, VERTEX.y);
	}
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = NORMAL;
}
void fragment() {
	vec3 peint = texture(image, UV).rgb * teinte;
	// de grandes variations de teinte, pour casser la répétition des motifs
	float g = bruit(pm.xz * 0.09 + pm.y * 0.05) * 0.6 + bruit(pm.xz * 0.31) * 0.4;
	vec2 s = couleur_ici(peint, pm);
	peint *= mix(vec3(0.84, 0.90, 1.0), vec3(1.14, 1.08, 0.92), g);
	trace_ici(peint, pm, normalize(nm), s);
	float trait = 0.0;
	{                  // le motif de la texture, repassé au crayon
		vec2 e = vec2(1.6 / 256.0, 0.0);
		vec3 k = vec3(0.3, 0.55, 0.15);
		float gx = dot(texture(image, UV + e.xy).rgb - texture(image, UV - e.xy).rgb, k);
		float gy = dot(texture(image, UV + e.yx).rgb - texture(image, UV - e.yx).rgb, k);
		trait = smoothstep(0.035, 0.16, length(vec2(gx, gy)));
	}
	vec3 papier = au_crayon(peint, trait);
	papier *= 0.96 + 0.07 * bruit(pm.xz * 14.0 + pm.y * 11.0);
	crayon = 1.0 - s.x;
	vec3 a = couche_teinte(mix(papier, peint, s.x), pm);
	vec3 dans = sous_l_eau(a, pm, normalize(nm));
	ALBEDO = a;
	EMISSION = dans + s.y * mix(vec3(1.0, 0.86, 0.5), vec3(1.0), 0.4) * 0.8;
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	// (là où la lumière rase, l'ombre portée d'une forme sur elle-même fait des dents : elle s'efface, le dégradé suffit)
	float t = min(smoothstep(0.38, 0.75, nl), mix(1.0, ATTENUATION, smoothstep(0.50, 0.63, nl)));
	// à l'ombre, la couleur tourne au bleu-violet ; à la limite, elle s'échauffe
	vec3 ombre = vec3(0.10, 0.10, 0.26) * (1.0 - t) * (1.0 - crayon);
	float lim = t * (1.0 - t) * 4.0;
	vec3 c = LIGHT_COLOR * t + ombre + vec3(0.20, 0.07, 0.0) * lim * (1.0 - crayon);
	DIFFUSE_LIGHT += c * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) * hachures(FRAGCOORD.xy, t, crayon) / PI;
}
