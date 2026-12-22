shader_type canvas_item;
// Le changement de lieu : la peinture envahit l'écran, puis se retire.
uniform float couvre = 0.0;
uniform float rapport = 1.777;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(rapport, 1.0);
	float d = length(p) + (bruit(p * 5.0) - 0.5) * 0.22 + (bruit(p * 17.0) - 0.5) * 0.05;
	float r = (1.0 - couvre) * 1.35 - 0.12;
	float bande = (d - r) * 5.0;
	vec3 c = vec3(0.13, 0.10, 0.19);
	if (bande < 0.35) c = vec3(0.95, 0.76, 0.20);
	else if (bande < 0.75) c = vec3(0.89, 0.30, 0.19);
	else if (bande < 1.2) c = vec3(0.12, 0.55, 0.56);
	COLOR = vec4(c, smoothstep(r, r + 0.006, d));
}
