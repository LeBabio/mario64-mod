class_name Carte
extends Control
# La carte d'un lieu : une aquarelle vue du ciel (outils/peindre_cartes.py), Ocre, les éclats, les points de vue, les chemins vers les autres lieux.

const ENCRE := Color("20182c")
const COTE := 478.0
static var _bruit: NoiseTexture2D
static var _lus := {}
var monde
var nom := ""
var infos: Dictionary
var age := 0.0

static func existe(n: String) -> bool: return ResourceLoader.exists("res://assets/textures/carte_%s.webp" % n)
static func lire(n: String) -> Dictionary:
	if not _lus.has(n): _lus[n] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % n))
	return _lus[n]

static func points(inf: Dictionary) -> Array: return inf["vues"] if inf.get("vues") is Array else []      # (les points de vue de Sienne ; ailleurs, « vues » nomme des caméras)
static func carre(inf: Dictionary) -> Rect2:                # la carte est carrée, même quand le lieu est tout en long
	var c: Array = inf["carte"]
	var l := maxf(c[2] - c[0], c[3] - c[1])
	return Rect2((c[0] + c[2] - l) / 2.0, (c[1] + c[3] - l) / 2.0, l, l)

func _init(w, n: String) -> void:
	monde = w
	nom = n
	infos = lire(n)
	custom_minimum_size = Vector2(COTE, COTE)
	process_mode = Node.PROCESS_MODE_ALWAYS

static func vue_faite(i: int) -> bool: return Jeu.fait("vue_%d" % i) or Jeu.fait("t_sienne_%d" % i)      # (on a regardé d'ici, ou peint la table)
# un endroit de la carte est-il déjà dessiné ? (dans le Grand Pays : seulement ce qu'on a regardé d'un point de vue)
func dessine(p: Vector2) -> bool:
	if points(infos).is_empty(): return true
	for i in infos["vues"].size():
		var z: Array = infos["vues"][i]
		if vue_faite(i) and p.distance_to(Vector2(z[3], z[4])) < float(z[5]): return true
	return false

# a-t-on déjà trouvé ce secret ?
func deja(o: Dictionary) -> bool:
	match o["genre"]:
		"croquis": return ObjetsB.a_croquis(int(o["id"]))
		"cache", "dechiree": return Jeu.fait("vu_" + o["vers"])
		"don": return Jeu.fait("don_" + o["don"])
		"pinceau_perdu": return Pinceaux.a(o["pinceau"])
		"trouvaille": return Jeu.fait("t_%s_%d" % [o["quete"], int(o["id"])]) or not Jeu.fait("q_" + o["quete"])
	return true

func ici(x: float, z: float) -> Vector2:
	var c := carre(infos)
	return (Vector2(x, z) - c.position) / c.size * COTE

func _ready() -> void:
	if _bruit == null:
		_bruit = NoiseTexture2D.new()
		var f := FastNoiseLite.new()
		f.frequency = 0.022; f.fractal_octaves = 3
		_bruit.noise = f; _bruit.seamless = true; _bruit.width = 256; _bruit.height = 256
	var t := TextureRect.new()
	t.texture = load("res://assets/textures/carte_%s.webp" % nom)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2(COTE, COTE)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/carte.gdshader")
	m.set_shader_parameter("bruit", _bruit)
	m.set_shader_parameter("tout", points(infos).is_empty())
	m.set_shader_parameter("vif", 0.30 + 0.14 * Jeu.partie["pigments"].size() if Jeu.fait("nuit") else 1.0)
	if not points(infos).is_empty():
		var l := PackedVector3Array()
		for i in infos["vues"].size():
			var z: Array = infos["vues"][i]
			if vue_faite(i): var p := ici(z[3], z[4]) / COTE; l.append(Vector3(p.x, p.y, float(z[5]) / carre(infos).size.x))
		m.set_shader_parameter("nb", l.size())
		while l.size() < 8: l.append(Vector3(9, 9, 0))
		m.set_shader_parameter("zones", l)
	t.material = m
	t.show_behind_parent = true
	add_child(t)

func _process(dt: float) -> void:
	age += dt
	queue_redraw()

func _mot(p: Vector2, s: String, taille: int, c := Color("fff6e4"), centre := true) -> void:
	var f := preload("res://assets/polices/patrick-hand-latin-400-normal.woff2")
	var l := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	if centre: p.x = clampf(p.x - l / 2, 6.0, COTE - l - 6.0)
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 7, ENCRE)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)

func _cristal(p: Vector2, r: float, pris: bool) -> void:
	var f := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.62, -r * 0.1), p + Vector2(0, r), p + Vector2(-r * 0.62, -r * 0.1)])
	draw_colored_polygon(PackedVector2Array(Array(f).map(func(q): return p + (q - p) * 1.42)), ENCRE)
	if not pris:
		draw_colored_polygon(f, Color("fff6e4"))
		draw_string(preload("res://assets/polices/grandstander-latin-700-normal.woff2"), p + Vector2(-3.6, 4.6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("a82c1e"))
		return
	draw_colored_polygon(PackedVector2Array([f[0], f[1], f[2]]), Color("f2a53c"))
	draw_colored_polygon(PackedVector2Array([f[0], f[2], f[3]]), Color("ffd86a"))
	draw_colored_polygon(PackedVector2Array([f[3], f[1], f[2]]), Color(0.89, 0.28, 0.18, 0.45))

func _fanion(p: Vector2, vu: bool) -> void:
	draw_line(p, p + Vector2(0, -19), ENCRE, 4.0)
	draw_line(p, p + Vector2(0, -19), Color("d9b98a"), 1.6)
	var s := 2.0 * sin(age * 3.0 + p.x)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-1, -22), p + Vector2(18, -15.5 + s), p + Vector2(-1, -8)]), ENCRE)
	draw_colored_polygon(PackedVector2Array([p + Vector2(1.4, -19), p + Vector2(13.5, -15.2 + s * 0.7), p + Vector2(1.4, -11)]), Color("6cc05a") if vu else Color("ea4a34"))

func _draw() -> void:
	# le cadre
	draw_rect(Rect2(-5, -5, COTE + 10, COTE + 10), ENCRE, false, 12.0)
	draw_rect(Rect2(-5, -5, COTE + 10, COTE + 10), Color("c98a52"), false, 6.0)
	# les noms des coins qu'on a regardés
	if not points(infos).is_empty():
		for i in infos["vues"].size():
			var z: Array = infos["vues"][i]
			if vue_faite(i): _mot(ici(z[3], z[4]) + Vector2(0, 34), z[6], 19)
	# les chemins vers les autres lieux
	for o in infos["objets"]:
		if o["genre"] not in ["passage", "sortie"] or not o.has("vers"): continue
		if o.has("si") and not monde.vrai(o["si"]) or o.has("sauf") and monde.vrai(o["sauf"]): continue
		var p := Vector2(o["pos"][0], o["pos"][2])
		var connu: bool = Jeu.fait("ici_" + o["vers"])
		if not connu and not dessine(p): continue
		var q := ici(p.x, p.y).clamp(Vector2(14, 22), Vector2(COTE - 14, COTE - 14))
		draw_circle(q, 8.5, ENCRE); draw_circle(q, 5.5, Color("4fa3e0"))
		var s := "?"
		for l in Menus.LIEUX: if l[0] == o["vers"] and connu: s = l[1]
		_mot(q + Vector2(0, -13), s, 18, Color("bfe4ff"))
	for i in points(infos).size(): _fanion(ici(infos["vues"][i][0], infos["vues"][i][2]), Jeu.fait("t_sienne_%d" % i))
	# les éclats : ceux qu'on a, et ceux qui restent dans ce qui est dessiné (dans le Grand Pays seulement : ailleurs, on cherche)
	var secrets: bool = Jeu.fait("don_secrets")
	if secrets:
		for o in infos["objets"]:
			var c := {"croquis": Color("fffaf0"), "cache": Color("d3a8ff"), "dechiree": Color("d3a8ff"), "don": Color("ffb0c8"), "trouvaille": Color("a8e08a")}
			if not c.has(o["genre"]) or deja(o): continue
			var p := ici(o["pos"][0], o["pos"][2])
			for q in [[7.5, ENCRE], [5.0, c[o["genre"]]]]:
				var l := PackedVector2Array()
				for i in 8: l.append(p + Vector2(0, -float(q[0]) * (1.5 if i % 2 == 0 else 0.6)).rotated(0.3 * sin(age * 1.7 + p.x) + i * PI / 4))
				draw_colored_polygon(l, q[1])
	for o in infos["objets"]:
		if o["genre"] != "eclat": continue
		var pris: bool = Jeu.a("eclats", o.get("lieu", nom), int(o["id"]))
		if not pris and not secrets and (points(infos).is_empty() or not dessine(Vector2(o["pos"][0], o["pos"][2]))): continue
		_cristal(ici(o["pos"][0], o["pos"][2]), 9.0, pris)
	# Ocre : une flèche, qui respire
	if monde.nom == nom:
		var h: Heros = monde.heros
		var p := ici(h.global_position.x, h.global_position.z)
		var a := Vector2(sin(h.cap), cos(h.cap)); var b := Vector2(-a.y, a.x)
		draw_circle(p, 13.0 + 3.0 * sin(age * 4.0), Color(1, 1, 1, 0.45))
		draw_colored_polygon(PackedVector2Array([p + a * 17, p - a * 11 + b * 12, p - a * 5, p - a * 11 - b * 12]), ENCRE)
		draw_colored_polygon(PackedVector2Array([p + a * 11.5, p - a * 7 + b * 7.5, p - a * 2.6, p - a * 7 - b * 7.5]), Color("ffcf33"))
	# le nord
	var n := Vector2(COTE - 30, 36)
	draw_circle(n, 19, ENCRE); draw_circle(n, 16, Color("fff3df"))
	draw_colored_polygon(PackedVector2Array([n + Vector2(0, -14), n + Vector2(5, 2), n + Vector2(-5, 2)]), Color("ea4a34"))
	draw_colored_polygon(PackedVector2Array([n + Vector2(0, 14), n + Vector2(5, 0), n + Vector2(-5, 0)]), Color("8a7a70"))
