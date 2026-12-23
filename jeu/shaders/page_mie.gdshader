shader_type spatial;
render_mode cull_disabled, specular_disabled;
// La page de Mie : une feuille noircie au fusain. Là où la gomme passe, le papier revient ; à la fin, tout le dessin se montre.
uniform sampler2D image : filter_linear_mipmap_anisotropic;      // r : le dessin, g : les points numérotés, b : les coups de fusain
uniform sampler2D masque : filter_linear;                        // là où Mie est passée
uniform float montre = 0.0;
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 t = texture(image, UV).rgb;
	float g = texture(masque, UV).r * (0.72 + 0.40 * t.b);
	float front = smoothstep(0.0, 0.22, montre * 1.25 - UV.x);
	float b = max(g * (1.0 - front), t.r * front);
	vec3 noir = mix(vec3(0.15, 0.14, 0.18), vec3(0.36, 0.34, 0.40), t.b);
	vec3 papier = vec3(0.985, 0.960, 0.890);
	noir = mix(noir, vec3(0.62, 0.60, 0.66), t.g * 0.75 * (1.0 - front));
	vec3 c = mix(noir, papier, clamp(b, 0.0, 1.0));
	vec2 e = min(UV, 1.0 - UV) * vec2(11.0, 8.0);                 // une marge de papier propre, au bord un peu déchiré
	float m = min(e.x, e.y) + 0.05 * sin(pm.x * 5.0) * sin(pm.z * 6.3) + 0.03 * sin((pm.x + pm.z) * 17.0);
	c = mix(papier * 0.98, c, smoothstep(0.26, 0.34, m));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if (m < 0.03) discard;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float t = min(smoothstep(0.34, 0.74, nl), ATTENUATION);
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + vec3(0.10, 0.10, 0.26) * (1.0 - t)) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) / PI;
}
