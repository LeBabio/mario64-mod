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
		haut = Image.create(T, T, false, Image.FORMAT_R8)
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
	if l[0].size() == T * T * 4 and l[1].size() == T * T and l[2].size() == G * G * 2:
		_gardees[nom] = [Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, l[0]), Image.create_from_data(T, T, false, Image.FORMAT_R8, l[1]), l[2]]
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

func poser(p: Vector3, k: String, rayon: float) -> void:
	if cadre.size.x <= 0.0: return
	var u := (Vector2(p.x, p.z) - cadre.position) / cadre.size
	if u.x < 0.01 or u.y < 0.01 or u.x > 0.99 or u.y > 0.99: return
	var r := maxi(2, roundi(rayon / cadre.size.x * T))
	var o := Vector2i(u * T) - Vector2i(r, r)
	var b := _touche(k, r, randi() % 4)
	teinte.blend_rect(b, Rect2i(0, 0, r * 2 + 1, r * 2 + 1), o)
	haut.fill_rect(Rect2i(o - Vector2i(3, 3), Vector2i(r * 2 + 7, r * 2 + 7)), Color(_h(p.y), 0, 0))
	var g := Vector2i(u * G)
	var q := maxi(1, roundi(rayon * 0.85 / cadre.size.x * G))
	var id := COULEURS.find(k) + 1
	for y in range(-q, q + 1):
		for x in range(-q, q + 1):
			var c := g + Vector2i(x, y)
			if x * x + y * y <= q * q and c.x >= 0 and c.y >= 0 and c.x < G and c.y < G:
				grille[(c.y * G + c.x) * 2] = id
				grille[(c.y * G + c.x) * 2 + 1] = roundi(_h(p.y) * 255.0)
	sale = true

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
