class_name Trace
extends Node
# Ce qu'Ocre peint : la traînée au sol (une carte vue du ciel, lue par les shaders et par le jeu) et les maisons repeintes.

const T := 1024                       # l'image, vue du ciel
const G := 384                        # la grille que le jeu consulte (qu'y a-t-il sous mes pieds ?)
const COULEURS := ["ocre", "jaune", "bleu", "vert", "rouge", "violet"]
const TEINTES := {"ocre": Color(0.5, 0.5, 0.5), "jaune": Color("ffc928"), "bleu": Color("3fa0ea"), "vert": Color("5fbf4a"), "rouge": Color("ec4a34"), "violet": Color("9a6ae0")}
const MURS := {"jaune": Color("ffd766"), "bleu": Color("86c4f2"), "vert": Color("a4da8c"), "rouge": Color("f78c78"), "violet": Color("c3a4f0")}

static var _gardees := {}             # un lieu quitté garde sa peinture tant que le jeu est ouvert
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
	cadre = c
	_touches = {}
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
