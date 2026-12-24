class_name Trace
extends Node
# Ce qu'Ocre peint : la traînée au sol (une carte vue du ciel, lue par les shaders et par le jeu) et les maisons repeintes.

const T := 1024                       # l'image, vue du ciel
const G := 384                        # la grille que le jeu consulte (qu'y a-t-il sous mes pieds ?)
const COULEURS := ["ocre", "jaune", "bleu", "vert", "rouge", "violet", "orange"]
const TEINTES := {"ocre": Color(0.5, 0.5, 0.5), "jaune": Color("ffc928"), "bleu": Color("3fa0ea"), "vert": Color("5fbf4a"), "rouge": Color("ec4a34"), "violet": Color("9a6ae0"), "orange": Color("f58a2a")}
const MURS := {"jaune": Color("ffd766"), "bleu": Color("86c4f2"), "vert": Color("a4da8c"), "rouge": Color("f78c78"), "violet": Color("c3a4f0"), "orange": Color("f9b178")}

static var _gardees := {}             # la peinture des lieux déjà visités ; elle est aussi écrite sur le disque, avec la partie
static var courante: Trace
var _nom := ""
var _a_ecrire := false
var _t_ecrire := 0.0
var monde
var cadre := Rect2()
var teinte: Image
var haut: Image
var grille := PackedByteArray()
var t_teinte: ImageTexture
var t_haut: ImageTexture
var sale := false
var _touches := {}
var _attente := 0.0

func ouvrir(nom: String, c: Rect2) -> void:
	courante = self
	ecrire()
	_nom = nom
	cadre = c
	_touches = {}
	if not _gardees.has(nom) and not Jeu.essais: _lire(nom)
	if _gardees.has(nom) and not Jeu.essais:
		teinte = _gardees[nom][0]; haut = _gardees[nom][1]; grille = _gardees[nom][2]
	else:
		teinte = Image.create(T, T, false, Image.FORMAT_RGBA8)
		haut = Image.create(T, T, false, Image.FORMAT_RG8)       # rouge : la hauteur ; vert : le pinceau et sa direction (voir _code)
		grille = PackedByteArray()
		grille.resize(G * G * 2)                      # (couleur, hauteur)
		_gardees[nom] = [teinte, haut, grille]
	t_teinte = ImageTexture.create_from_image(teinte)
	t_haut = ImageTexture.create_from_image(haut)
	RenderingServer.global_shader_parameter_set("carte_teinte", t_teinte)
	RenderingServer.global_shader_parameter_set("carte_haut", t_haut)
	Jeu._g("carte_cadre", Vector4(c.position.x, c.position.y, c.end.x, c.end.y))

# --- sur le disque : l'image, les hauteurs et la grille, bien serrées
static func _fichier(nom: String) -> String:
	return "user://peinture_%s.dat" % nom if Jeu.partie_n == 1 else "user://peinture%d_%s.dat" % [Jeu.partie_n, nom]      # (la partie 1 garde les anciens noms)
func ecrire() -> void:
	if not _a_ecrire or Jeu.essais or _nom == "": return
	_a_ecrire = false
	var f := FileAccess.open_compressed(_fichier(_nom), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null: return
	for o in [teinte.get_data(), haut.get_data(), grille]: f.store_32(o.size()); f.store_buffer(o)
func _lire(nom: String) -> void:
	if not FileAccess.file_exists(_fichier(nom)): return
	var f := FileAccess.open_compressed(_fichier(nom), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null: return
	var l := []
	for i in 3: l.append(f.get_buffer(f.get_32()))
	if l[0].size() == T * T * 4 and l[1].size() in [T * T, T * T * 2] and l[2].size() == G * G * 2:
		var h := Image.create_from_data(T, T, false, Image.FORMAT_R8 if l[1].size() == T * T else Image.FORMAT_RG8, l[1])
		h.convert(Image.FORMAT_RG8)                       # (les peintures d'avant la collection n'ont que la hauteur)
		_gardees[nom] = [Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, l[0]), h, l[2]]
static func oublier(i: int) -> void:                   # une partie effacée : toute sa peinture s'en va
	if Jeu.essais: _gardees = {}; return
	if i == Jeu.partie_n:
		_gardees = {}
		if is_instance_valid(courante): courante._a_ecrire = false
	var debut := "peinture_" if i == 1 else "peinture%d_" % i
	for n in DirAccess.get_files_at("user://"): if n.begins_with(debut) and n.ends_with(".dat"): DirAccess.remove_absolute("user://" + n)
static func fermer() -> void:                          # on change de partie : on range la peinture de celle-ci
	if is_instance_valid(courante): courante.ecrire(); courante._nom = ""
	_gardees = {}
func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_CLOSE_REQUEST or q == NOTIFICATION_EXIT_TREE: ecrire()

# un coup de brosse rond, aux bords irréguliers (dessiné une fois par couleur et par taille)
func _touche(k: String, r: int, sorte: int) -> Image:
	var cle := "%s/%d/%d" % [k, r, sorte]
	if not _touches.has(cle):
		var i := Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8)
		var c: Color = TEINTES[k]
		for y in r * 2 + 1:
			for x in r * 2 + 1:
				var d := Vector2(x - r, y - r)
				var a := d.angle()
				var bord := 0.80 + 0.10 * sin(a * 5.0 + sorte * 2.1) + 0.08 * sin(a * 9.0 + sorte)
				i.set_pixel(x, y, Color(c.r, c.g, c.b, clampf((bord - d.length() / r) * 4.0 + 0.5, 0.0, 1.0)))
		_touches[cle] = i
	return _touches[cle]

static func _h(y: float) -> float: return clampf((y + 30.0) / 100.0, 0.0, 1.0)

# le numéro du trait (0 à 7) et sa direction, en seize, dans un seul octet
static func _code(style: int, sens: Vector3) -> float:
	var a := posmod(roundi(atan2(sens.z, sens.x) / PI * 16.0), 16)
	return (style * 32 + a) / 255.0

# le mélange, à même le sol : du bleu posé sur du jaune donne du vert, si Ocre sait déjà le faire
# et si les trois primaires y sont (une couleur, et le mélange des deux autres), chaque chose retrouve sa vraie couleur : « ocre »
static func complements(a: String, b: String) -> bool: return Jeu.RECETTES.has(a) and Jeu.POTS.has(b) and not Jeu.RECETTES[a].has(b)
static func melange(dessous: String, k: String) -> String:
	if dessous == "" or dessous == k or dessous == "ocre" or k == "ocre": return k
	if (complements(dessous, k) or complements(k, dessous)) and Jeu.POTS.all(Jeu.a_couleur): return k if is_instance_valid(courante) and courante.sans_juste else "ocre"
	for m in Jeu.RECETTES:
		if not Jeu.a_couleur(m): continue
		if dessous == m and Jeu.RECETTES[m].has(k): return m                       # (il y en a déjà dedans)
		if Jeu.RECETTES[m].has(k) and Jeu.RECETTES[m].has(dessous): return m
	return k

# la peinture est fraîche tant qu'on tient le pinceau : ce qui vient de retrouver sa couleur la garde, jusqu'au prochain trait
var _frais := {}
var sans_juste := false                                # (pendant un combat où la couleur du sol compte)
func nouveau_trait() -> void: _frais = {}
var dessous := ""                                      # ce qu'il y avait sous le dernier coup, là où ça s'est mélangé

# poser(où, quelle couleur, le rayon, quel trait, vers où il va) ; rend la couleur obtenue
func poser(p: Vector3, k: String, rayon: float, style := 0, sens := Vector3.RIGHT) -> String:
	if cadre.size.x <= 0.0: return k
	var u := (Vector2(p.x, p.z) - cadre.position) / cadre.size
	if u.x < 0.01 or u.y < 0.01 or u.x > 0.99 or u.y > 0.99: return k
	var r := maxi(2, roundi(rayon / cadre.size.x * T))
	var o := Vector2i(u * T) - Vector2i(r, r)
	var sorte := randi() % 4
	var g := Vector2i(u * G)
	var q := maxi(1, roundi(rayon * 0.85 / cadre.size.x * G))
	# ce qu'il y a déjà dessous : chaque couleur y donne son mélange
	var trouve := {}
	if k != "ocre":
		for y in range(-q, q + 1):
			for x in range(-q, q + 1):
				var c := g + Vector2i(x, y)
				if c.x < 0 or c.y < 0 or c.x >= G or c.y >= G: continue
				var i: int = (c.y * G + c.x) * 2
				if grille[i] > 0 and absf(grille[i + 1] / 255.0 - _h(p.y)) < 0.014:
					var d: String = COULEURS[grille[i] - 1]
					if d == "ocre" and _frais.has(i): trouve[d] = d
					elif not trouve.has(d) and melange(d, k) != k: trouve[d] = melange(d, k)
	if trouve.is_empty(): teinte.blend_rect(_touche(k, r, sorte), Rect2i(0, 0, r * 2 + 1, r * 2 + 1), o)
	else: _touche_melee(k, r, sorte, o)
	haut.fill_rect(Rect2i(o - Vector2i(3, 3), Vector2i(r * 2 + 7, r * 2 + 7)), Color(_h(p.y), _code(style, sens), 0))
	var id := COULEURS.find(k) + 1
	var obtenu := k
	for y in range(-q, q + 1):
		for x in range(-q, q + 1):
			var c := g + Vector2i(x, y)
			if x * x + y * y <= q * q and c.x >= 0 and c.y >= 0 and c.x < G and c.y < G:
				var i: int = (c.y * G + c.x) * 2
				var ici_ := id
				if not trouve.is_empty() and grille[i] > 0:
					var d: String = COULEURS[grille[i] - 1]
					if d == "ocre":
						if _frais.has(i): ici_ = 1
					elif trouve.has(d):
						ici_ = COULEURS.find(trouve[d]) + 1; obtenu = trouve[d]; dessous = d
						if obtenu == "ocre": _frais[i] = true
				grille[i] = ici_
				grille[i + 1] = roundi(_h(p.y) * 255.0)
	sale = true
	return obtenu

func pose_pure(p: Vector3, k: String, rayon: float) -> void:      # l'ombre d'Ocre ne se mélange pas : elle recouvre
	var s := sans_juste
	sans_juste = true
	poser(p, k, rayon)
	sans_juste = s

# la même touche, point par point : là où la couleur du dessous se mélange, c'est le mélange qui se pose
func _touche_melee(k: String, r: int, sorte: int, o: Vector2i) -> void:
	var b := _touche(k, r, sorte)
	var donne := []                                       # pour chaque couleur du dessous, ce qui se pose
	for d in COULEURS: donne.append([TEINTES[d], TEINTES[melange(d, k)]])
	for y in r * 2 + 1:
		for x in r * 2 + 1:
			var a := b.get_pixel(x, y).a
			var c := o + Vector2i(x, y)
			if a <= 0.01 or c.x < 0 or c.y < 0 or c.x >= T or c.y >= T: continue
			var t := teinte.get_pixelv(c)
			var n: Color = TEINTES[k]
			if t.a > 0.20:
				var pres := INF
				for d in donne:                             # la couleur connue la plus proche de ce point
					var e: Color = d[0]
					var f := absf(t.r - e.r) + absf(t.g - e.g) + absf(t.b - e.b)
					if f < pres: pres = f; n = d[1] if d[0] != TEINTES["ocre"] or not _frais.has(((c.y * G / T) * G + c.x * G / T) * 2) else d[0]
			var s := a if t.a > 0.01 else 1.0
			teinte.set_pixelv(c, Color(lerpf(t.r, n.r, s), lerpf(t.g, n.g, s), lerpf(t.b, n.b, s), maxf(t.a, a)))

# un coup de gomme : la peinture s'en va
var _ronds := {}
func effacer(p: Vector3, rayon: float) -> void:
	if cadre.size.x <= 0.0: return
	var u := (Vector2(p.x, p.z) - cadre.position) / cadre.size
	if u.x < 0.01 or u.y < 0.01 or u.x > 0.99 or u.y > 0.99: return
	var r := maxi(2, roundi(rayon / cadre.size.x * T))
	if not _ronds.has(r):
		var m := Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8)
		for y in r * 2 + 1:
			for x in r * 2 + 1: if Vector2(x - r, y - r).length() <= r: m.set_pixel(x, y, Color.WHITE)
		_ronds[r] = [Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8), m]
	teinte.blit_rect_mask(_ronds[r][0], _ronds[r][1], Rect2i(0, 0, r * 2 + 1, r * 2 + 1), Vector2i(u * T) - Vector2i(r, r))
	var g := Vector2i(u * G)
	var q := maxi(1, roundi(rayon / cadre.size.x * G))
	for y in range(-q, q + 1):
		for x in range(-q, q + 1):
			var c := g + Vector2i(x, y)
			if x * x + y * y <= q * q and c.x >= 0 and c.y >= 0 and c.x < G and c.y < G: grille[(c.y * G + c.x) * 2] = 0
	sale = true

# la couleur peinte à cet endroit ("" : rien)
func ici(p: Vector3) -> String:
	if Duel.en_cours: return Duel.en_cours.ici(p)              # (sur les pavés du duel)
	if cadre.size.x <= 0.0: return ""
	var g := Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)
	if g.x < 0 or g.y < 0 or g.x >= G or g.y >= G: return ""
	var i := (g.y * G + g.x) * 2
	if grille[i] == 0 or absf(grille[i + 1] / 255.0 * 100.0 - 30.0 - p.y) > 1.3: return ""
	return COULEURS[grille[i] - 1]

func _process(dt: float) -> void:
	_attente -= dt
	if sale: _a_ecrire = true
	_t_ecrire += dt
	if _t_ecrire > 25.0: _t_ecrire = 0.0; ecrire()
	if sale and _attente <= 0.0:                       # (l'image part vers la carte graphique 15 fois par seconde, pas plus)
		sale = false
		_attente = 0.066
		t_teinte.update(teinte)
		t_haut.update(haut)

# --- les maisons : la couleur part du coup de pinceau et gagne toute la maison ; elle est gardée pour toujours
func _regle(f: Dictionary, k: String, v) -> void:
	for m in f["mats"]: if m is ShaderMaterial: m.set_shader_parameter(k, v)
func _mur(k: String) -> Vector4:
	if not MURS.has(k): return Vector4.ZERO
	var c: Color = MURS[k]
	return Vector4(c.r, c.g, c.b, 1.0)

func couleur_maison(i: int) -> String: return Jeu.partie["maisons"].get(str(i), "")

func remettre() -> void:                               # au chargement d'un lieu
	for i in monde.facades:
		var k := couleur_maison(i)
		if k == "": continue
		_regle(monde.facades[i], "mur_avant", _mur(k))
		_regle(monde.facades[i], "vive_avant", 1.0)

func repeindre(i: int, p: Vector3, k: String) -> void:
	var f: Dictionary = monde.facades[i]
	var avant := couleur_maison(i)
	_regle(f, "mur_avant", _mur(avant))
	_regle(f, "vive_avant", 1.0 if avant != "" else 0.0)
	_regle(f, "mur", _mur(k))
	_regle(f, "impact", p)
	Jeu.partie["maisons"][str(i)] = k
	Jeu.sauver()
	create_tween().tween_method(func(r): _regle(f, "etendue", r), 0.1, 26.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
