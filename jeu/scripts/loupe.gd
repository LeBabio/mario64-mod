class_name Loupe
extends Control
# La loupe de Safran : quand on regarde par les yeux d'Ocre, ce qui est caché brille, et ce qu'on vise dit son nom.
# (La longue-vue du belvédère s'en sert aussi, de bien plus loin.)
const PORTEE := 60.0
const LAITON := Color("d9a441")
const ENCRE := Color("3a2a35")
var monde
var visee: Node3D                          # ce qu'on vise
var t_visee := 0.0
var _liste := []                           # [[nœud, genre]]
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func ouverte() -> bool: return monde.cam.jumelles or monde.cam.premiere and Jeu.geste("loupe")
func portee() -> float: return 600.0 if monde.cam.jumelles else PORTEE

func _cherche() -> void:
	_liste = []
	for g in ["eclats", "croquis", "trouvailles", "caches", "perles", "dons", "pinceaux_perdus", "coins", "seches", "grosses_huitres"]:
		for x in get_tree().get_nodes_in_group(g):
			if not x.is_inside_tree() or not monde.lieu.is_ancestor_of(x) or not x.visible: continue
			if g == "eclats" and Jeu.a("eclats", monde.nom, x.id): continue
			if g == "coins" and (not x.actif or x.fini) or g in ["seches", "grosses_huitres"] and x._ouverte: continue
			_liste.append([x, g])

static func couleur(g: String) -> Color:
	return {"eclats": Color("ffd84a"), "croquis": Color("fffaf0"), "trouvailles": Color("a8e08a"), "caches": Color("d3a8ff"), "perles": Color("ff9ad2"), "dons": Color("ffd84a"), "pinceaux_perdus": Color("ff9d5a"), "coins": Color("fffaf0"), "seches": Color("8fd0ff"), "grosses_huitres": Color("ffc6d8")}[g]
static func nom_de(x: Node3D, g: String) -> String:
	match g:
		"eclats": return "Un éclat : %s" % x.titre
		"croquis": return "Un croquis perdu"
		"trouvailles": return "Quelqu'un a perdu ça"
		"caches": return "Il y a un dessin, là-dessous..."
		"dons": return "Un cadeau de Garance"
		"pinceaux_perdus": return "Un pinceau que tu n'as pas"
		"coins": return "Un coin oublié"
		"seches": return "Une grosse goutte sèche"
		"grosses_huitres": return "Une grosse huître, bien fermée"
	return "Une perle %s" % {"jaune": "jaune", "bleu": "bleue", "rouge": "rouge", "vert": "verte", "orange": "orange", "violet": "violette"}[x.couleur]
static func milieu(x: Node3D) -> Vector3: return x.centre() if x.has_method("centre") else x.global_position

func _process(dt: float) -> void:
	if get_tree().paused: return
	if monde == null or monde.lieu == null or not ouverte() or monde.histoire.scene or monde.occupe:
		if visible: visible = false; visee = null; t_visee = 0.0; _liste = []
		return
	visible = true
	_t -= dt
	if _t <= 0.0: _t = 0.5; _cherche()
	var cam: Camera3D = monde.cam.oeil
	var c := size / 2
	var mieux: Node3D = null
	var pres: float = 74.0
	for q in _liste:
		if not is_instance_valid(q[0]) or not q[0].is_inside_tree(): continue
		var p := milieu(q[0])
		if cam.is_position_behind(p) or p.distance_to(cam.global_position) > portee(): continue
		var d := _ecran(p).distance_to(c)
		if d < pres: pres = d; mieux = q[0]
	if mieux != visee:
		visee = mieux
		t_visee = 0.0
		if mieux != null: Jeu.son("loupe", 1.0, 0.5)
	elif visee != null: t_visee += dt
	if visee is ObjetsK.Cache:
		visee.vu = t_visee
		if t_visee > ObjetsK.Cache.DUREE and visee.centre().distance_to(cam.global_position) < 22.0: visee.revele(); visee = null; _t = 0.0
	queue_redraw()

func _ecran(p: Vector3) -> Vector2:               # (la fenêtre du monde peut être dessinée plus petite que l'écran)
	var v: Vector2 = monde.cam.oeil.get_viewport().get_visible_rect().size
	return monde.cam.oeil.unproject_position(p) * size / v

func _etoile(p: Vector2, r: float, c: Color, tour: float) -> void:
	for e in [[1.0, Color(ENCRE, 0.85 * c.a)], [0.72, c], [0.36, Color(1, 1, 1, c.a)]]:
		var l := PackedVector2Array()
		for i in 8: l.append(p + Vector2(0, -r * e[0] * (1.0 if i % 2 == 0 else 0.34)).rotated(tour + i * PI / 4))
		draw_colored_polygon(l, e[1])

func _draw() -> void:
	var c := size / 2
	var cam: Camera3D = monde.cam.oeil
	var s := Time.get_ticks_msec() * 0.001
	var z: float = 1.0 if monde.cam.jumelles else monde.cam.zoom
	for q in _liste:
		if not is_instance_valid(q[0]) or not q[0].is_inside_tree(): continue
		var p := milieu(q[0])
		var d := p.distance_to(cam.global_position)
		if cam.is_position_behind(p) or d > portee(): continue
		var e := _ecran(p)
		if not Rect2(Vector2.ZERO, size).has_point(e): continue
		var k := clampf(1.0 - d / portee(), 0.0, 1.0)
		var col: Color = couleur(q[1])
		col.a = 0.8 + 0.2 * k
		_etoile(e, (13.0 + 15.0 * k) * (1.0 + 0.18 * sin(s * 5.0 + p.x)) * (1.5 if q[0] == visee else 1.0), col, 0.25 * sin(s * 1.7 + p.z))
		if q[1] == "caches" and q[0] == visee: draw_arc(e, 48.0, -PI / 2, -PI / 2 + TAU * clampf(t_visee / ObjetsK.Cache.DUREE, 0.0, 1.0), 40, couleur("caches"), 7.0, true)
	if z > 0.02:                                       # le verre, et son cercle de laiton
		var r := size.y * lerpf(0.75, 0.43, smoothstep(0.0, 1.0, z))
		var w := size.length()
		draw_arc(c, r + w / 2, 0, TAU, 96, Color(ENCRE, 0.62 * z), w, true)
		draw_arc(c, r, 0, TAU, 96, ENCRE, 26.0, true)
		draw_arc(c, r, 0, TAU, 96, LAITON, 16.0, true)
		draw_arc(c, r - 3, PI * 1.05, PI * 1.45, 24, Color(1, 1, 1, 0.55), 4.0, true)
	if visee != null and is_instance_valid(visee) and t_visee > 0.25:
		var g := "eclats"
		for q in _liste: if q[0] == visee: g = q[1]
		var f := get_theme_default_font()
		var t := nom_de(visee, g)
		var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26)
		var p := c + Vector2(-l.x / 2, size.y * 0.20)
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 10, ENCRE)
		draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("fff6dd"))
