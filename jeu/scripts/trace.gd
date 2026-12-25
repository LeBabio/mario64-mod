class_name Trace
extends Node
# Ce qu'Ocre peint : la traînée au sol (une carte vue du ciel, lue par les shaders et par le jeu) et les maisons repeintes.

static var T := 1024                  # l'image, vue du ciel (plus fine pour un très grand lieu : ouvrir)
static var G := 384                        # la grille que le jeu consulte (qu'y a-t-il sous mes pieds ?)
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
# --- fraîche, puis sèche : la peinture reste pour toujours, mais son pouvoir ne dure qu'un moment. Repasser dessus le réveille
const SECHE := 20.0                    # (en secondes ; l'huile lente en donne cinq de plus)
const FAIBLIT := 5.0                   # les dernières secondes : elle ternit, on le voit venir
var horloge := 0.0                     # le temps passé dans ce lieu
var fin := PackedFloat32Array()        # pour chaque case, quand sa peinture sera sèche
var t_temps: ImageTexture
var _num := PackedInt32Array()         # le numéro du coup de brosse qui l'a peinte : pour savoir quand un trait se recoupe
var _coup := 0
# --- fixée (le flacon de Fusain) : elle ne sèche plus, même quand on revient, et ni les gommes ni les buvards ne l'emportent
const FIXE := 1.0e9
var fixees := {}                       # les cases fixées ; gardées avec la peinture du lieu
static func duree() -> float: return (SECHE + 5.0 * int(Jeu.partie["cadeaux"].get("medium", 0)) + 5.0 * int(Jeu.partie["achats"].get("medium", 0))) * Jeu.large()

func ouvrir(nom: String, c: Rect2) -> void:
	_lueurs = []
	courante = self
	if lave > 0.0: _tout_part()                           # (on est parti pendant que l'eau courait encore)
	ecrire()
	_nom = nom
	cadre = c
	T = 1280 if c.size.x > 320.0 else 1024
	G = 480 if c.size.x > 320.0 else 384
	_touches = {}
	if not _gardees.has(nom) and not Jeu.essais: _lire(nom)
	if _gardees.has(nom) and not Jeu.essais:
		teinte = _gardees[nom][0]; haut = _gardees[nom][1]; grille = _gardees[nom][2]; fixees = _gardees[nom][3]
	else:
		teinte = Image.create(T, T, false, Image.FORMAT_RGBA8)
		haut = Image.create(T, T, false, Image.FORMAT_RG8)       # rouge : la hauteur ; vert : le pinceau et sa direction (voir _code)
		grille = PackedByteArray()
		grille.resize(G * G * 2)                      # (couleur, hauteur)
		fixees = {}
		_gardees[nom] = [teinte, haut, grille, fixees]
	horloge = 0.0; _coup = 0; _a_remplir = []             # ce qu'on avait peint avant est sec
	fin = PackedFloat32Array(); fin.resize(G * G); fin.fill(-1.0)
	for i in fixees: fin[i] = FIXE
	_a_rallumer = not fixees.is_empty()
	_num = PackedInt32Array(); _num.resize(G * G)
	t_teinte = ImageTexture.create_from_image(teinte)
	t_haut = ImageTexture.create_from_image(haut)
	t_temps = ImageTexture.create_from_image(_image_temps())
	RenderingServer.global_shader_parameter_set("carte_temps", t_temps)
	RenderingServer.global_shader_parameter_set("carte_teinte", t_teinte)
	RenderingServer.global_shader_parameter_set("carte_haut", t_haut)
	Jeu._g("carte_cadre", Vector4(c.position.x, c.position.y, c.end.x, c.end.y))

func _image_temps() -> Image: return Image.create_from_data(G, G, false, Image.FORMAT_RF, fin.to_byte_array())

# --- sur le disque : l'image, les hauteurs et la grille, bien serrées
static func _fichier(nom: String) -> String:
	return "user://peinture_%s.dat" % nom if Jeu.partie_n == 1 else "user://peinture%d_%s.dat" % [Jeu.partie_n, nom]      # (la partie 1 garde les anciens noms)
func ecrire() -> void:
	if not _a_ecrire or Jeu.essais or _nom == "": return
	_a_ecrire = false
	var f := FileAccess.open_compressed(_fichier(_nom), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null: return
	for o in [teinte.get_data(), haut.get_data(), grille, PackedInt32Array(fixees.keys()).to_byte_array()]: f.store_32(o.size()); f.store_buffer(o)
func _lire(nom: String) -> void:
	if not FileAccess.file_exists(_fichier(nom)): return
	var f := FileAccess.open_compressed(_fichier(nom), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null: return
	var l := []
	for i in 3: l.append(f.get_buffer(f.get_32()))
	var fi := {}
	if f.get_position() < f.get_length(): for i in f.get_buffer(f.get_32()).to_int32_array(): if i >= 0 and i < G * G: fi[i] = true      # (les peintures d'avant le fixatif s'arrêtent là)
	if l[0].size() == T * T * 4 and l[1].size() in [T * T, T * T * 2] and l[2].size() == G * G * 2:
		var h := Image.create_from_data(T, T, false, Image.FORMAT_R8 if l[1].size() == T * T else Image.FORMAT_RG8, l[1])
		h.convert(Image.FORMAT_RG8)                       # (les peintures d'avant la collection n'ont que la hauteur)
		_gardees[nom] = [Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, l[0]), h, l[2], fi]
static func oublier(i: int) -> void:                   # une partie effacée : toute sa peinture s'en va
	if Jeu.essais: _gardees = {}; return
	if i == Jeu.partie_n:
		_gardees = {}
		if is_instance_valid(courante): courante._a_ecrire = false
	var debut := "peinture_" if i == 1 else "peinture%d_" % i
	for n in DirAccess.get_files_at("user://"): if n.begins_with(debut) and n.ends_with(".dat"): DirAccess.remove_absolute("user://" + n)
func oublier_ici() -> void:                            # la Nuit Blanche : ce qu'on avait peint dans ce lieu s'en va avec le reste
	var n := _nom
	_a_ecrire = false; _nom = ""; _gardees.erase(n)
	if n != "" and not Jeu.essais and FileAccess.file_exists(_fichier(n)): DirAccess.remove_absolute(_fichier(n))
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
		if not Jeu.a_couleur(m) and m != essai: continue
		if dessous == m and Jeu.RECETTES[m].has(k): return m                       # (il y en a déjà dedans)
		if Jeu.RECETTES[m].has(k) and Jeu.RECETTES[m].has(dessous): return m
	return k

# la peinture est fraîche tant qu'on tient le pinceau : ce qui vient de retrouver sa couleur la garde, jusqu'au prochain trait
var _frais := {}
static var essai := ""                                 # un mélange qu'on ne sait pas encore faire, mais que cet endroit laisse passer (le Roi des taches)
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
	var seche_a := horloge + duree()
	_coup += 1
	recoupe = false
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
				if grille[i] == ici_ and fin[i >> 1] > horloge and _num[i >> 1] < _coup - 5: recoupe = true
				var reste: bool = fin[i >> 1] >= FIXE and grille[i] == ici_      # (fixée, elle le reste tant qu'elle ne change pas de couleur)
				if not reste and not fixees.is_empty(): fixees.erase(i >> 1)
				grille[i] = ici_
				grille[i + 1] = roundi(_h(p.y) * 255.0)
				if not reste: fin[i >> 1] = seche_a
				_num[i >> 1] = _coup
	sale = true
	if obtenu == "jaune" and monde.sombre > 0.0: _eclaire(p)
	return obtenu

# --- dans le noir, la peinture jaune éclaire : quelques vraies lumières le long du trait, qui baissent quand il sèche
const LUEURS := 7
var _lueurs := []                                      # [lumière, quand elle s'éteint]
func _eclaire(p: Vector3, fini := horloge + duree()) -> void:
	for l in _lueurs:
		if l[0].global_position.distance_to(p + Vector3.UP * 0.9) < 1.5: l[1] = maxf(l[1], fini); return
	var l: Array
	if _lueurs.size() < LUEURS:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.84, 0.46); o.omni_range = 7.5; o.omni_attenuation = 0.9; o.light_energy = 0.0; o.shadow_enabled = false
		o.set_meta("vraie", o.light_color)
		monde.lieu.add_child(o)
		l = [o, 0.0]; _lueurs.append(l)
	else:                                                # la plus ancienne vient ici
		l = _lueurs.reduce(func(a, b): return a if a[1] < b[1] else b)
		l[0].light_energy = 0.0
	l[0].global_position = p + Vector3.UP * 0.9
	l[1] = fini
func _lueurs_baissent(dt: float) -> void:
	for l in _lueurs: l[0].light_energy = move_toward(l[0].light_energy, 1.4 * clampf((l[1] - horloge) / FAIBLIT, 0.0, 1.0), 3.0 * dt)

func pose_pure(p: Vector3, k: String, rayon: float) -> void:      # l'ombre d'Ocre ne se mélange pas : elle recouvre ; et elle est déjà sèche (elle ne fait rien aux ennemis)
	var s := sans_juste
	sans_juste = true
	poser(p, k, rayon)
	sans_juste = s
	if cadre.size.x <= 0.0: return
	var g := Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)
	var q := maxi(1, roundi(rayon * 0.85 / cadre.size.x * G))
	for y in range(maxi(0, g.y - q), mini(G, g.y + q + 1)):
		for x in range(maxi(0, g.x - q), mini(G, g.x + q + 1)): if Vector2i(x, y).distance_squared_to(g) <= q * q and fin[y * G + x] < FIXE: fin[y * G + x] = horloge

# --- fixer : un nuage de fixatif, et la peinture fraîche autour de ce point le reste pour toujours ; rend ce qui a pris (m²)
func a_fixer(p: Vector3) -> bool:                              # y a-t-il ici de la peinture encore fraîche, et pas déjà fixée ?
	for k in 7:
		var q := p + (Vector3.ZERO if k == 0 else Vector3(cos(k * PI / 3), 0, sin(k * PI / 3)) * 1.2)
		if not fraiche(q) in ["", "ocre"] and fin[_case(q)] < FIXE: return true
	return false
func fixee(p: Vector3) -> bool: return ici(p) != "" and fixees.has(_case(p))
func _case(p: Vector3) -> int:
	var g := (Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)).clamp(Vector2i.ZERO, Vector2i(G - 1, G - 1))
	return g.y * G + g.x
func fixer(p: Vector3, rayon: float) -> float:
	if cadre.size.x <= 0.0: return 0.0
	var g := Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)
	var q := maxi(1, roundi(rayon / cadre.size.x * G))
	var h0 := roundi(_h(p.y) * 255.0)
	var n := 0
	for y in range(maxi(0, g.y - q), mini(G, g.y + q + 1)):
		for x in range(maxi(0, g.x - q), mini(G, g.x + q + 1)):
			var i := y * G + x
			if grille[i * 2] < 2 or fin[i] <= horloge or fin[i] >= FIXE or absi(grille[i * 2 + 1] - h0) > 8 or Vector2i(x, y).distance_squared_to(g) > q * q: continue
			fin[i] = FIXE; fixees[i] = true; n += 1
	if n: sale = true
	for l in _lueurs: if l[0].global_position.distance_to(p) < rayon + 0.6: l[1] = FIXE
	return n * pow(cadre.size.x / G, 2)
var _a_rallumer := false
func _rallume() -> void:                                       # dans le noir, la peinture jaune fixée éclaire toujours quand on revient
	_a_rallumer = false
	if monde.sombre <= 0.0: return
	var jaune := COULEURS.find("jaune") + 1
	var l: Array[Vector2] = []
	for i in fixees:
		if grille[i * 2] != jaune: continue
		var u := (Vector2(i % G, i / G) + Vector2(0.5, 0.5)) / G * cadre.size + cadre.position
		if l.any(func(o): return o.distance_to(u) < 1.6): continue
		l.append(u)
		_eclaire(Vector3(u.x, grille[i * 2 + 1] / 255.0 * 100.0 - 30.0, u.y), FIXE)
		if l.size() >= LUEURS: return

# ce qu'il y a de frais sous un point ("" : rien, ou de la peinture sèche), et la force qui lui reste (1, puis elle faiblit)
func force(p: Vector3) -> float:
	if Jeu.veille(): return 0.0                                  # (la veille, les couleurs ne font que colorer)
	if Duel.en_cours: return 1.0
	if cadre.size.x <= 0.0: return 0.0
	var g := Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)
	if g.x < 0 or g.y < 0 or g.x >= G or g.y >= G: return 0.0
	return clampf((fin[g.y * G + g.x] - horloge) / FAIBLIT, 0.0, 1.0)
func age(p: Vector3) -> float:                                    # depuis combien de temps cette peinture est là (elle sèche au bout de duree())
	if cadre.size.x <= 0.0: return 0.0
	var g := Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)
	if g.x < 0 or g.y < 0 or g.x >= G or g.y >= G: return 0.0
	if fin[g.y * G + g.x] >= FIXE: return 99.0
	return duree() - (fin[g.y * G + g.x] - horloge)
func fraiche(p: Vector3) -> String:
	var k := ici(p)
	return k if k != "" and force(p) > 0.0 else ""

# --- le cercle : quand le trait se referme sur lui-même, l'intérieur se remplit tout seul
const GRAND := 75.0                    # (m²) plus grand que ça, ce n'est plus un cercle, c'est une promenade
var _pris := {}                        # les cases qui attendent leur couleur : déjà dans un cercle
var recoupe := false                   # le dernier coup de brosse a touché un trait plus ancien, encore frais
var _a_remplir := []                   # [dans combien de temps, où, quelle couleur]
signal cercle(k: String, b: Dictionary)
func boucle(p: Vector3, k: String, rayon: float) -> Dictionary:      # à appeler après poser() : ce que le trait vient d'enfermer
	if not recoupe or k == "ocre" or cadre.size.x <= 0.0: return {}
	var pas := cadre.size.x / G
	var mur := PackedByteArray(); mur.resize(COULEURS.size() + 1)      # ce qui ferme : cette couleur, ou un mélange où elle est
	for i in COULEURS.size(): mur[i + 1] = 1 if COULEURS[i] == k or Jeu.RECETTES.has(COULEURS[i]) and Jeu.RECETTES[COULEURS[i]].has(k) else 0
	var limite := ceili(GRAND / (pas * pas))
	var g := Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)
	var q := maxi(1, roundi(rayon * 0.85 / cadre.size.x * G)) + 1
	var vu := {}
	var h0 := roundi(_h(p.y) * 255.0)
	var dedans := {}
	for a in 24:
		var c0 := g + Vector2i((Vector2.from_angle(TAU * a / 24) * (q + 0.4)).round())
		if c0.x < 1 or c0.y < 1 or c0.x >= G - 1 or c0.y >= G - 1: continue
		var i0 := c0.y * G + c0.x
		if vu.has(i0) or _ferme(i0, mur, h0) or _pris.get(i0, 0.0) > horloge: continue
		var file := PackedInt32Array([i0]); var n := 0
		vu[i0] = true
		var ouvert := false
		while n < file.size():
			var i := file[n]; n += 1
			if n > limite or i % G < 1 or i % G >= G - 1 or i < G or i >= G * (G - 1): ouvert = true; break
			for j: int in [i - 1, i + 1, i - G, i + G]:
				if not vu.has(j) and not _ferme(j, mur, h0) and _pris.get(j, 0.0) <= horloge: vu[j] = true; file.append(j)
		if not ouvert: for i in file: dedans[i] = true
	if dedans.size() * pas * pas < 0.35: return {}
	# le milieu, le rayon, et les coups de brosse qui rempliront : du bord vers le milieu
	var m := Vector2.ZERO
	for i in dedans: m += Vector2(i % G, i / G) + Vector2(0.5, 0.5)
	m = m / dedans.size() / G * cadre.size + cadre.position
	var b := {"cases": dedans, "milieu": Vector3(m.x, p.y, m.y), "rayon": sqrt(dedans.size() * pas * pas / PI), "aire": dedans.size() * pas * pas}
	var e := maxi(1, roundi(0.75 / pas))
	var loin := 0.1
	var l := []
	for i in dedans:
		if (i % G) % e == 0 and (i / G) % e == 0 or l.is_empty():
			var u := (Vector2(i % G, i / G) + Vector2(0.5, 0.5)) / G * cadre.size + cadre.position
			l.append(u); loin = maxf(loin, u.distance_to(m))
	for u in l: _a_remplir.append([0.05 + 0.40 * (1.0 - u.distance_to(m) / loin), Vector3(u.x, p.y, u.y), k])
	for i in dedans: _pris[i] = horloge + 0.9
	if b["aire"] >= 0.8: cercle.emit(k, b)                 # (les petits trous se bouchent sans rien dire)
	return b
func _ferme(i: int, mur: PackedByteArray, h0: int) -> bool:
	return mur[grille[i * 2]] == 1 and fin[i] > horloge and absi(grille[i * 2 + 1] - h0) < 6
func dans(b: Dictionary, p: Vector3) -> bool:          # ce point est-il dans le cercle ?
	var g := Vector2i((Vector2(p.x, p.z) - cadre.position) / cadre.size * G)
	return g.x >= 0 and g.y >= 0 and g.x < G and g.y < G and b["cases"].has(g.y * G + g.x) and absf(p.y - b["milieu"].y) < 3.0
func _physics_process(dt: float) -> void:
	horloge += dt
	if _a_rallumer and horloge > 0.4: _rallume()
	if not _lueurs.is_empty(): _lueurs_baissent(dt)
	if lave > 0.0: _lave(dt)
	RenderingServer.global_shader_parameter_set("trace_heure", horloge)
	for x in _a_remplir: x[0] -= dt
	while not _a_remplir.is_empty():                   # (la liste n'est pas triée : on prend ce qui est mûr)
		var j := _a_remplir.find_custom(func(x): return x[0] <= 0.0)
		if j < 0: break
		var x: Array = _a_remplir.pop_at(j)
		var r: Dictionary = monde.heros._rayon(x[1] + Vector3.UP * 1.6, x[1] + Vector3.DOWN * 2.4)
		if not r.is_empty() and r.normal.y > 0.4: poser(r.position, x[2], 0.92)
	recoupe = false
	if not _pris.is_empty() and _a_remplir.is_empty() and Engine.get_physics_frames() % 60 == 0: _pris = {}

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
func effacer(p: Vector3, rayon: float, tout := false) -> void:      # tout : même ce qui est fixé
	if cadre.size.x <= 0.0: return
	var u := (Vector2(p.x, p.z) - cadre.position) / cadre.size
	if u.x < 0.01 or u.y < 0.01 or u.x > 0.99 or u.y > 0.99: return
	var r := maxi(2, roundi(rayon / cadre.size.x * T))
	if not _ronds.has(r):
		var m := Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8)
		for y in r * 2 + 1:
			for x in r * 2 + 1: if Vector2(x - r, y - r).length() <= r: m.set_pixel(x, y, Color.WHITE)
		_ronds[r] = [Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8), m]
	var g := Vector2i(u * G)
	var q := maxi(1, roundi(rayon / cadre.size.x * G))
	var garde := not tout and not fixees.is_empty() and _pres_fixees(g, q + 1)
	if not garde: teinte.blit_rect_mask(_ronds[r][0], _ronds[r][1], Rect2i(0, 0, r * 2 + 1, r * 2 + 1), Vector2i(u * T) - Vector2i(r, r))
	else:                                                # point par point, en contournant ce qui est fixé
		var o := Vector2i(u * T)
		for y in range(maxi(0, o.y - r), mini(T, o.y + r + 1)):
			for x in range(maxi(0, o.x - r), mini(T, o.x + r + 1)):
				if Vector2i(x, y).distance_squared_to(o) <= r * r and not fixees.has((y * G / T) * G + x * G / T): teinte.set_pixel(x, y, Color(0, 0, 0, 0))
	for y in range(-q, q + 1):
		for x in range(-q, q + 1):
			var c := g + Vector2i(x, y)
			if x * x + y * y <= q * q and c.x >= 0 and c.y >= 0 and c.x < G and c.y < G:
				if garde and fixees.has(c.y * G + c.x): continue
				grille[(c.y * G + c.x) * 2] = 0
				if tout: fixees.erase(c.y * G + c.x); fin[c.y * G + c.x] = -1.0
	sale = true
func _pres_fixees(g: Vector2i, q: int) -> bool:
	for y in range(maxi(0, g.y - q), mini(G, g.y + q + 1)):
		for x in range(maxi(0, g.x - q), mini(G, g.x + q + 1)): if fixees.has(y * G + x): return true
	return false

# --- le grand lavage (l'eau claire) : une vague part d'ici, et derrière elle il n'y a plus un seul coup de pinceau d'Ocre
const VAGUE := 26.0                    # (m/s)
var lave := 0.0                        # jusqu'où elle est allée
var _lave_ou := Vector2.ZERO
signal lavee
func laver(p: Vector3) -> void:
	if lave > 0.0 or cadre.size.x <= 0.0: return
	_lave_ou = Vector2(p.x, p.z)
	lave = 0.5
func _lave(dt: float) -> void:
	lave += dt * VAGUE * minf(1.0, 0.25 + lave / 14.0)
	Jeu._g("lavage", Vector4(_lave_ou.x, _lave_ou.y, lave, 0.0))
	var loin := 0.0
	for c in [cadre.position, cadre.end, Vector2(cadre.position.x, cadre.end.y), Vector2(cadre.end.x, cadre.position.y)]: loin = maxf(loin, c.distance_to(_lave_ou))
	if lave > loin + 3.0: _tout_part(); lavee.emit()
func _tout_part() -> void:
	lave = 0.0
	Jeu._g("lavage", Vector4.ZERO)
	teinte.fill(Color(0, 0, 0, 0)); grille.fill(0); fin.fill(-1.0); fixees.clear()
	_a_remplir = []; _pris = {}
	for l in _lueurs: l[1] = horloge
	sale = true; _a_ecrire = true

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
		t_temps.update(_image_temps())

# --- les maisons : la couleur part du coup de pinceau et gagne toute la maison ; elle est gardée pour toujours
func _regle(f: Dictionary, k: String, v) -> void:
	for m in f["mats"]: if m is ShaderMaterial: m.set_shader_parameter(k, v)
func _mur(k: String) -> Vector4:
	if not MURS.has(k): return Vector4.ZERO
	var c: Color = MURS[k]
	return Vector4(c.r, c.g, c.b, 1.0)

func couleur_maison(i: int) -> String: return Jeu.partie["maisons"].get(str(i), "")

# faut-il (re)peindre cette maison ? un mur d'une autre couleur, ou des couleurs trouvées depuis le dernier passage
func maison_a_peindre(i: int, k: String) -> bool:
	return couleur_maison(i) != k or Jeu.partie["pigments"].any(func(p): return not Jeu.partie["maisons_su"].get(str(i), []).has(p))

func _su(f: Dictionary, i: int, suite := "") -> void:      # les pigments qu'on avait la dernière fois qu'on l'a peinte
	var l: Array = Jeu.partie["maisons_su"].get(str(i), [])
	_regle(f, "su" + suite, Vector4(float(l.has("jaune")), float(l.has("bleu")), float(l.has("vert")), float(l.has("rouge"))))
	_regle(f, "su_violet" + suite, float(l.has("violet")))

func remettre() -> void:                               # au chargement d'un lieu
	for i in monde.facades:
		var k := couleur_maison(i)
		if k == "": continue
		_regle(monde.facades[i], "mur_avant", _mur(k))
		_regle(monde.facades[i], "vive_avant", 1.0)
		_su(monde.facades[i], i, "_avant")

func repeindre(i: int, p: Vector3, k: String) -> void:
	var f: Dictionary = monde.facades[i]
	var avant := couleur_maison(i)
	_regle(f, "mur_avant", _mur(avant))
	_regle(f, "vive_avant", 1.0 if avant != "" else 0.0)
	_su(f, i, "_avant")
	_regle(f, "mur", _mur(k))
	_regle(f, "impact", p)
	Jeu.partie["maisons"][str(i)] = k
	Jeu.partie["maisons_su"][str(i)] = Jeu.partie["pigments"].duplicate()
	_su(f, i)
	Jeu.sauver()
	create_tween().tween_method(func(r): _regle(f, "etendue", r), 0.1, 26.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
