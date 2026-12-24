shader_type canvas_item;
// une page de carnet (outils/pages.py) : le crayon la trace, l'aquarelle s'étale... et un matin, la couleur s'en va, sauf là où « couleur » est opaque (Ocre)
uniform sampler2D couleur : filter_linear;
uniform float dessin = 0.0;
uniform float lavis = 0.0;
uniform float parti = 0.0;
uniform vec3 papier = vec3(0.9647, 0.9333, 0.8667);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec3 t = texture(TEXTURE, UV).rgb;
	vec4 c = texture(couleur, UV);
	c.a = clamp(c.a * 2.0 - 1.0, 0.0, 1.0);
	vec2 q = UV * vec2(1.7778, 1.0);
	float g = n(q * 6.0) * 0.6 + n(q * 17.0) * 0.28 + n(q * 60.0) * 0.12 - 0.5;
	float s = n(vec2(dot(q, vec2(0.6, 0.8)) * 95.0, dot(q, vec2(0.8, -0.6)) * 2.2)) - 0.5;      // des coups de crayon, tous dans le même sens
	float d = smoothstep(-0.10, 0.05, dessin * 1.42 - 0.16 - (UV.x * 0.55 + UV.y * 0.45) - 0.26 * s - 0.12 * g);
	float r = length((UV - vec2(0.5)) * vec2(1.05, 1.0));
	float w = lavis * 1.05 - r - 0.30 * g;
	float k = smoothstep(0.0, 0.05, w) * step(0.001, lavis);
	float mouille = smoothstep(0.0, 0.02, w) * (1.0 - smoothstep(0.02, 0.09, w)) * step(0.001, lavis) * step(lavis, 0.999);
	float e = smoothstep(0.0, 0.10, parti * 1.30 - 0.05 - (0.85 - r) - 0.34 * g) * (1.0 - c.a) * step(0.001, parti);
	vec3 l = mix(mix(vec3(1.0), c.rgb, k), vec3(1.0), e);
	l *= 1.0 - 0.16 * mouille * (1.0 - e);
	COLOR = vec4(papier * mix(vec3(1.0), t, d) * l, COLOR.a);
}
