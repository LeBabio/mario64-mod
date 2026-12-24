class_name Ribambelle
extends Node3D
# Les cinq amis de Miel, perdus depuis la Nuit Blanche : ils étaient si bien cachés que personne n'est venu leur dire que c'était fini.
# On les trouve, ils suivent Ocre à la queue leu leu, et on les ramène à Miel, près de la fontaine.
#   enfant_i : trouvé (il suit Ocre, même après une pause ou un détour par un autre lieu) ; rendu_i : revenu auprès de Miel

const NOMS := ["grain", "bulle", "ficelle", "noyau", "mousse"]
const TAILLES := [0.66, 0.58, 0.63, 0.55, 0.61]
const TENUES := [["7ab648", "a8683c"], ["2f7fd0", "ffcb3d"], ["8a63d2", "f2553d"], ["a8683c", "5fa53c"], ["5fa53c", "f08a2c"]]
# ce qu'ils disent quand on les trouve
const DITS := [
	[["grain", "Chut ! Baisse-toi ! ...Ah non. C'est toi."], ["grain", "D'ici, j'ai tout vu devenir blanc. Alors j'ai fermé les yeux. J'ai compté jusqu'à mille. Trois fois."]],
	[["bulle", "J'ai cru que le lac allait revenir, si je restais à côté."], ["bulle", "Je connais le chemin pour me cacher. Pas celui pour revenir."]],
	[["ficelle", "Quelqu'un vient ? Pour de vrai ? Je suis derrière la Galerie. Je suis TOUJOURS derrière la Galerie."], ["ficelle", "D'habitude, on me trouve en premier. Là, personne."]],
	[["noyau", "J'ai gagné ?"], ["noyau", "...J'ai perdu, alors ? Ça m'est égal. Je veux rentrer."]],
	[["mousse", "Je ne pleure pas. C'est mes yeux qui jouent sans moi."], ["mousse", "C'était long, comme nuit."]]]
const PLACES := [Vector2(1.5, -0.2), Vector2(0.6, 1.4), Vector2(-1.1, 1.2), Vector2(-1.5, -0.4), Vector2(0.2, -1.5)]      # autour de Miel

const CHEZ := Vector3(-7.0, 1.2, 12.0)

var monde
var fil := PackedVector3Array()          # là où Ocre est passé, du plus récent au plus ancien
var file: Array[Petit] = []              # ceux qui le suivent, dans l'ordre
var ronde: Array[Petit] = []             # ceux qui jouent avec Miel
var _dit := 0.0

static func trouves() -> int: return range(5).filter(func(i): return Jeu.fait("enfant_%d" % i)).size()
static func rendus() -> int: return 5 if Jeu.fait("miel") else range(5).filter(func(i): return Jeu.fait("rendu_%d" % i)).size()

func _init(w) -> void: monde = w
func _ready() -> void:
	add_to_group("ribambelle")
	if Jeu.fait("nuit") and Jeu.pigment("jaune"):
		for i in 5:
			if Jeu.fait("miel") or Jeu.fait("rendu_%d" % i): _pose(i, ronde)
			elif Jeu.fait("enfant_%d" % i): _pose(i, file)
	await get_tree().physics_frame
	_efface(monde.heros.global_position)
	for x in ronde: x.global_position = place(x)
func _pose(i: int, ou: Array[Petit]) -> Petit:
	var p := Petit.new(self, i)
	ou.append(p)
	add_child(p)
	return p
func _efface(p: Vector3) -> void:                       # (arrivé ailleurs d'un coup : ils sont déjà là, derrière lui)
	fil = PackedVector3Array([p])
	var a: Vector3 = -monde.heros.avant()
	for k in 24: fil.append(_sol(p + a * 0.3 * (k + 1)))
	for k in file.size(): file[k].global_position = _sur_le_fil(ecart(k))
func _sol(p: Vector3) -> Vector3:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 3.0, 1))
	return r.position if not r.is_empty() else p
func ecart(k: int) -> float: return 1.35 + 0.95 * k
func _sur_le_fil(d: float) -> Vector3:
	for i in fil.size() - 1:
		var l := fil[i].distance_to(fil[i + 1])
		if d <= l: return fil[i].lerp(fil[i + 1], d / maxf(l, 0.001))
		d -= l
	return fil[-1]
func miel() -> Node3D: return monde.trouve("miel")
func place(p: Petit) -> Vector3:
	var q: Vector2 = PLACES[p.i]
	return _sol(CHEZ + Vector3(q.x, 0, q.y))

# trouvé ! il sort de sa cachette, il raconte, et il se met dans la file
func trouve(i: int, p: Vector3, a: float) -> void:
	var x := _pose(i, file)
	x.global_position = p
	x.rotation.y = a
	x.joie = 1.4
	Jeu.faire("enfant_%d" % i)
	Jeu.son("vermillon", 1.0 + 0.08 * trouves())
	var l: Array = DITS[i].duplicate()
	if not Jeu.fait("enfants_perdus"):
		Jeu.faire("enfants_perdus")
		l += [["plume", "La nuit est finie. Tu es perdu ?"], [NOMS[i], "Un petit peu. Je sais me cacher. Je ne sais pas revenir."], ["plume", "Alors suis-nous. On te ramène à Miel, sur la place."]]
	elif trouves() == 5: l += [["plume", "Et de cinq ! Tout le monde se tient bien ? On rentre !"]]
	await monde.histoire.dit(l)
	Jeu.message.emit("%s te suit  -  ramène-le à Miel" % monde.histoire.NOMS[NOMS[i]] if trouves() < 5 else "Les cinq sont là  -  ramène-les à Miel", 3.0)

func _physics_process(dt: float) -> void:
	var h: Heros = monde.heros
	var p := h.global_position
	var eau: float = monde.eau_a(p + Vector3.UP * 0.3)
	if h.etat == Heros.E.NAGE and eau > -99.0: p.y = maxf(p.y, eau - 0.42)              # (il plonge ? eux, ils flottent)
	if h.etat not in [Heros.E.SOL, Heros.E.NAGE, Heros.E.AIR] or h.etat == Heros.E.AIR and p.y < h._sur.y - 8.0: pass      # (il tombe, il vole, on l'emporte : ils l'attendent)
	elif fil.is_empty() or p.distance_to(fil[0]) > 6.0: _efface(p)
	elif p.distance_to(fil[0]) > 0.22:
		fil.insert(0, p)
		if fil.size() > 90: fil.resize(90)
	for k in file.size(): file[k].suit(_sur_le_fil(ecart(k)), dt)
	for x in ronde: x.joue(dt)
	_dit = maxf(0.0, _dit - dt)
	var m := miel()
	if file.is_empty() or m == null or monde.histoire.scene or monde.occupe: return
	if Vector2(p.x - m.global_position.x, p.z - m.global_position.z).length() < 5.0 and absf(p.y - m.global_position.y) < 2.5: _rend(m)

func _rend(m) -> void:                                   # on les a ramenés : ils courent vers Miel
	var n := file.size()
	for x in file:
		Jeu.faire("rendu_%d" % x.i)
		x.arrive = 0.25 * ronde.size() * 0.5
		ronde.append(x)
	file.clear()
	m._joie = 1.7
	for k in n:
		get_tree().create_timer(0.18 * k).timeout.connect(func(): Jeu.son("vermillon", 1.1 + 0.07 * k))
	Jeu.message.emit("Revenus auprès de Miel :   %d / 5" % rendus(), 3.0)
	Jeu.sauver()
	if rendus() == 5 and not Jeu.fait("miel"):
		await get_tree().create_timer(1.6).timeout
		if is_inside_tree() and not monde.histoire.scene and not monde.occupe and not Jeu.fait("miel"): await monde.histoire._miel()

# ---------------------------------------------------------------- un des cinq
class Petit extends Node3D:
	var r: Ribambelle
	var i: int
	var qui: String
	var corps := Corps.new("pantin_miel", true)
	var age := 0.0
	var joie := 0.0
	var arrive := 0.0
	var v := 0.0
	var _pas := 0.0
	var _dy := 0.0
	var _repos := 0.0
	var _coin := Vector3.INF
	func _init(x: Ribambelle, k: int) -> void:
		r = x; i = k; qui = NOMS[k]; age = k * 1.7
	func _ready() -> void:
		add_child(corps)
		Ribambelle.habille(corps, i)
		for x in r.monde.infos["objets"]: if x["genre"] == "enfant" and int(x["id"]) == i: set_meta("code", x.get("code", ""))
		add_to_group("parleurs")
		corps.mine("sourire", 0.8)
	# à la queue leu leu, dans les pas d'Ocre
	func suit(but: Vector3, dt: float) -> void: _va(but, maxf(3.4, absf(r.monde.heros.v) * 1.12), dt)
	func joue(dt: float) -> void:                        # près de Miel : il court, il s'arrête, il saute
		_repos -= dt
		if _coin == Vector3.INF or _repos <= 0.0:
			_repos = randf_range(2.0, 6.0)
			_coin = r.place(self) + Vector3(randf_range(-0.45, 0.45), 0, randf_range(-0.45, 0.45))
			if randf() < 0.3 and age > 3.0: joie = 0.9
		_va(_coin, 3.6 if global_position.distance_to(_coin) > 3.0 else 1.5, dt)
	func _va(but: Vector3, vite: float, dt: float) -> void:
		age += dt
		var d := but - global_position
		var plat := Vector2(d.x, d.z).length()
		if d.length() > 14.0:
			Formes.particules(r, global_position + Vector3.UP * 0.4, Color("fff6e4"), 10, 3.0)
			global_position = but; plat = 0.0; d = Vector3.ZERO
		var marche := plat > 0.12 and joie <= 0.0
		v = move_toward(v, minf(vite, plat * 6.0) if marche else 0.0, 26.0 * dt)
		if marche:
			var n := Vector3(d.x, 0, d.z) / plat
			global_position += n * minf(v * dt, plat)
			rotation.y = rotate_toward(rotation.y, atan2(n.x, n.z), 11.0 * dt)
		else:                                             # arrêté : il regarde Ocre
			var o: Vector3 = r.monde.heros.global_position - global_position
			if o.length() < 8.0: rotation.y = rotate_toward(rotation.y, atan2(o.x, o.z), 4.0 * dt)
		global_position.y = lerpf(global_position.y, but.y, 1.0 - exp(-(16.0 if marche else 9.0) * dt))
		_anime(dt)
	func _anime(dt: float) -> void:
		var o := corps.os
		var m := clampf(v / 2.5, 0.0, 1.0)
		var k := 1.0 - exp(-14.0 * dt)
		_pas += dt * (6.0 + 3.2 * v)
		var w := sin(_pas) * 0.75 * m
		var bg := Vector3(-0.1 - w, 0, 0.22); var bd := Vector3(-0.1 + w, 0, -0.22)
		var ag := Vector3(-0.4 - 0.6 * m, 0, 0); var ad := ag
		var te := Vector3(0.03 * sin(age * 1.3), 0.22 * sin(age * 0.9) * (1.0 - m), 0.06 * sin(age * 1.9))
		var dy := 0.06 * absf(cos(_pas)) * m
		if joie > 0.0:
			joie -= dt
			dy = 0.38 * absf(sin(joie * 6.6))
			bg = Vector3(-0.3, 0, 2.5 + 0.2 * sin(age * 14.0)); bd = Vector3(-0.3, 0, -2.5 - 0.2 * sin(age * 14.0)); ag = Vector3.ZERO; ad = ag; te.x = -0.2
			corps.mine("bouche", 0.8 if joie > 0.0 else 0.0)
		elif corps.parle > 0.0: bg = Vector3(-0.75 + 0.35 * sin(age * 5.0), 0, 0.25); ag.x = -1.1 + 0.3 * sin(age * 4.1); te.x = 0.08 * sin(age * 7.0)
		_dy = lerpf(_dy, dy, 1.0 - exp(-24.0 * dt))
		corps.position.y = _dy
		o["brasG"].vers(bg, k); o["brasD"].vers(bd, k); o["avbrasG"].vers(ag, k); o["avbrasD"].vers(ad, k); o["tete"].vers(te, k)
		o["torse"].vers(Vector3(0.14 * m, 0, 0.05 * sin(_pas) * m), k)
		o["cuisseG"].vers(Vector3(w, 0, 0), k); o["cuisseD"].vers(Vector3(-w, 0, 0), k)
		o["tibiaG"].vers(Vector3(maxf(0.0, -w) * 0.9, 0, 0), k); o["tibiaD"].vers(Vector3(maxf(0.0, w) * 0.9, 0, 0), k)
		corps.vit(dt)

# à chacun sa taille, ses couleurs, et la chose dont il ne se sépare jamais
static func habille(c: Corps, i: int) -> void:
	c.scale = Vector3.ONE * TAILLES[i]
	var de := PackedVector3Array(); var en := PackedVector3Array()
	for k in 2:
		var a := Color(["4fa3e0", "f2553d"][k]); var b := Color(TENUES[i][k])
		de.append(Vector3(a.r, a.g, a.b)); en.append(Vector3(b.r, b.g, b.b))
	for k in 2: de.append(Vector3(-9, 0, 0)); en.append(Vector3.ZERO)
	for m in c.matieres:
		if m.shader == c._shader_perso: m.set_shader_parameter("de", de); m.set_shader_parameter("en", en); m.set_shader_parameter("echanges", 2)
	var n := Node3D.new()
	var vert := Formes.matiere(Color("5fa53c")); var brun := Formes.matiere(Color("8a5a34"))
	match i:
		0:                                                # Grain : un bateau de papier sur la tête, pour voir plus loin
			c.attache("tete", n); n.position.y = 0.60
			var pa := Formes.matiere(Color("fff6e4"))
			Formes.pose(n, Formes.tour([Vector2(0.0, 0.26), Vector2(0.02, 0.25), Vector2(0.17, 0.02), Vector2(0.23, 0.05), Vector2(0.24, 0.0), Vector2(0.15, -0.02), Vector2(0, -0.02)], 4), pa, Vector3.ZERO, Vector3(1.25, 1.0, 0.75), Vector3(0, PI / 4, 0))
		1:                                                # Bulle : sa bouée
			c.attache("torse", n); n.position.y = 0.05
			for k in 8:
				var a := TAU * k / 8
				Formes.pose(n, Formes.boule(0.085, 10), Formes.matiere(Color("fff6e4") if k % 2 else Color("e2492f")), Vector3(cos(a) * 0.23, 0, sin(a) * 0.21), Vector3(1.0, 0.85, 1.25), Vector3(0, -a, 0))
		2:                                                # Ficelle : un gros nœud
			c.attache("tete", n); n.position = Vector3(0.0, 0.60, 0.0)
			var ro := Formes.matiere(Color("f2553d"))
			for s in [-1.0, 1.0]: Formes.pose(n, Formes.boule(0.12, 12), ro, Vector3(0.12 * s, 0.05, 0), Vector3(1.15, 0.75, 0.45), Vector3(0, 0, 0.45 * s))
			Formes.pose(n, Formes.boule(0.055, 10), ro, Vector3(0, 0.03, 0))
		3:                                                # Noyau : un chapeau de gland
			c.attache("tete", n); n.position.y = 0.45
			Formes.pose(n, Formes.tour([Vector2(0.0, 0.20), Vector2(0.13, 0.17), Vector2(0.25, 0.07), Vector2(0.29, -0.03), Vector2(0.24, -0.05), Vector2(0.0, -0.02)], 18), brun)
			Formes.pose(n, Formes.cylindre(0.02, 0.03, 0.13, 8), brun, Vector3(0.01, 0.25, 0), Vector3.ONE, Vector3(0, 0, -0.25))
		4:                                                # Mousse : deux feuilles
			c.attache("tete", n); n.position.y = 0.55
			for s in [-1.0, 1.0]: Formes.pose(n, Formes.boule(0.10, 12), vert, Vector3(0.09 * s, 0.10, 0), Vector3(1.0, 0.28, 0.55), Vector3(0, 0, 0.6 * s))
			Formes.pose(n, Formes.cylindre(0.015, 0.02, 0.10, 6), vert, Vector3(0, 0.03, 0))
