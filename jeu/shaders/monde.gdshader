shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Le décor : peint à la gouache là où la couleur est revenue, croquis sur papier crème ailleurs.
uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float vent = 0.0;
uniform bool par_sommet = false;
global uniform vec3 couleur_centre;
global uniform float couleur_rayon;
global uniform float couleur_avant;
global uniform float couleur_apres;
varying vec3 pm;
varying float crayon;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (vent > 0.0) {
		float s = sin(TIME * 1.7 + p.x * 0.6 + p.z * 0.4) + 0.5 * sin(TIME * 3.1 + p.x * 1.3);
		VERTEX.x += s * vent * max(0.0, VERTEX.y);
	}
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 peint = texture(image, UV).rgb * teinte;
	if (par_sommet) peint = COLOR.rgb * teinte;
	// de grandes variations de teinte, pour casser la répétition des motifs
	float g = bruit(pm.xz * 0.09 + pm.y * 0.05) * 0.6 + bruit(pm.xz * 0.31) * 0.4;
	peint *= mix(vec3(0.84, 0.88, 0.98), vec3(1.12, 1.08, 0.94), g);
	float d = distance(pm, couleur_centre) + bruit(pm.xz * 0.45 + pm.y * 0.3) * 5.0 + bruit(pm.xz * 1.7 + pm.y) * 1.2;
	float dedans = smoothstep(couleur_rayon, couleur_rayon - 1.2, d);
	float sat = mix(couleur_avant, couleur_apres, dedans);
	float l = dot(peint, vec3(0.3, 0.55, 0.15));
	vec3 papier = mix(vec3(0.27, 0.22, 0.20), vec3(0.86, 0.79, 0.65), smoothstep(0.0, 0.34, l));
	// le motif de la texture, repassé au crayon
	if (!par_sommet) {
		vec2 e = vec2(1.6 / 256.0, 0.0);
		vec3 k = vec3(0.3, 0.55, 0.15);
		float gx = dot(texture(image, UV + e.xy).rgb - texture(image, UV - e.xy).rgb, k);
		float gy = dot(texture(image, UV + e.yx).rgb - texture(image, UV - e.yx).rgb, k);
		papier *= 1.0 - 0.6 * smoothstep(0.035, 0.16, length(vec2(gx, gy)));
	}
	papier *= 0.96 + 0.07 * bruit(pm.xz * 14.0 + pm.y * 11.0);
	crayon = 1.0 - sat;
	ALBEDO = mix(papier, peint, sat);
	float bord = smoothstep(couleur_rayon - 3.2, couleur_rayon - 0.8, d) * dedans * step(0.01, couleur_rayon) * step(couleur_avant + 0.001, couleur_apres);
	EMISSION = bord * (0.5 + 0.5 * cos(6.283 * (vec3(0.0, 0.33, 0.67) + d * 0.07))) * 0.9;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = NORMAL;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float a = mix(0.25, 1.0, ATTENUATION);
	float t = smoothstep(0.32, 0.78, nl) * a;
	// dans le croquis, les ombres sont des hachures de crayon
	vec2 e = FRAGCOORD.xy;
	float trait = smoothstep(0.35, 0.65, abs(fract((e.x + e.y) / 7.0) - 0.5) * 2.0);
	float hach = mix(1.0, 0.72 + 0.28 * trait, crayon * (1.0 - smoothstep(0.25, 0.6, t)));
	DIFFUSE_LIGHT += LIGHT_COLOR * t * hach / PI;
}
