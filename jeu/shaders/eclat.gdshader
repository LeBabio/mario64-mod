shader_type spatial;
render_mode unshaded;
#include "couleurs.gdshaderinc"
uniform float pris = 0.0;
varying vec3 o;
varying vec3 pm;
void vertex() { o = VERTEX; pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float f = dot(n, normalize(vec3(0.4, 0.8, 0.5))) * 0.5 + 0.5;
	vec3 arc = 0.58 + 0.42 * cos(6.283 * (vec3(0.0, 0.33, 0.67) + o.y * 0.5 + f * 0.55 + TIME * 0.22));
	vec3 a = arc;                          // un éclat contient toutes les couleurs ; on n'y voit que celles qu'on connaît
	float s = couleur_vive(a, pm);
	arc = mix(vec3(0.74, 0.73, 0.72) * (0.80 + 0.34 * dot(arc, vec3(0.3, 0.55, 0.15))), a, s);
	ALBEDO = mix(arc * (0.6 + 0.65 * f) + pow(f, 9.0) * 0.6, connu(vec3(0.62, 0.7, 0.86)) * (0.5 + 0.6 * f), pris);
}
