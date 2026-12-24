shader_type canvas_item;
#include "roue.gdshaderinc"
// Les menus, les messages, les images : ils perdent leurs couleurs avec le monde, et les retrouvent une par une (scripts/papeterie.gd).
void fragment() { COLOR.rgb = connu(COLOR.rgb); }
