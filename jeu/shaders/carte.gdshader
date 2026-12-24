shader_type canvas_item;
#include "roue.gdshaderinc"
// La carte de Sienne : l'aquarelle du pays, et du papier là où personne n'est encore allé regarder.
uniform sampler2D bruit : repeat_enable, filter_linear;
uniform vec3 zones[8];
uniform int nb = 0;
uniform bool tout = false;
uniform float vif = 1.0;

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float g = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(vec3(g), c, vif);
	float n = texture(bruit, UV * 1.7).r - 0.5;
	float n2 = texture(bruit, UV * 9.0).r - 0.5;
	float d = tout ? -1.0 : 1.0;
	for (int i = 0; i < nb; i++) d = min(d, distance(UV, zones[i].xy) - zones[i].z);
	d += 0.075 * n + 0.012 * n2;
	vec3 papier = vec3(0.970, 0.940, 0.875) * (1.0 + 0.05 * n2);
	// au loin, juste les grandes lignes au crayon
	float l = dot(texture(TEXTURE, UV + vec2(0.0025, 0.0)).rgb - texture(TEXTURE, UV - vec2(0.0025, 0.0)).rgb, vec3(0.33));
	float m = dot(texture(TEXTURE, UV + vec2(0.0, 0.0025)).rgb - texture(TEXTURE, UV - vec2(0.0, 0.0025)).rgb, vec3(0.33));
	vec3 vide = papier * (1.0 - 0.16 * smoothstep(0.10, 0.45, abs(l) + abs(m)));
	float k = smoothstep(0.010, -0.014, d);
	vec3 r = mix(vide, c * (1.0 + 0.10 * n2), k);
	r *= 1.0 - 0.35 * smoothstep(0.006, 0.0, abs(d - 0.002)) * float(!tout);
	// le bord de la feuille, un peu jauni
	vec2 b = min(UV, 1.0 - UV);
	r = mix(r, papier * vec3(0.93, 0.87, 0.76), 0.55 * smoothstep(0.035 + 0.02 * n, 0.0, min(b.x, b.y)));
	COLOR = vec4(connu(r), 1.0);
}
