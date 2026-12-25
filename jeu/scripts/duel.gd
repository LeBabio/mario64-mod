class_name Duel
extends Rival
# La deuxième rencontre avec Fusain, dans la Mine : il est assis devant la forge et ne veut pas qu'on la rallume. Alors, un duel de pinceaux. Il dessine une arène au-dessus du gouffre, des pavés à six côtés.
# Lui les noircit en courant ; Ocre les colorie. À la fin de la manche, celui qui en a le plus gagne. Deux manches gagnées, et c'est fini.
# Ce que Fusain ne sait pas faire : une couleur qui fait le tour d'un trou le remplit toute seule.

static var en_cours: Duel = null                    # (le pinceau et la grille de peinture passent par lui pendant le duel)
const CENTRE := Vector3(-25, 8.5, 0)
const RANGS := 5
const PAS := 1.8                                     # d'un pavé à l'autre
const MANCHE := 40.0
const VITE := [5.7, 6.2, 6.6]                        # il s'applique de plus en plus
const VOISINS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]

var rayon := 0.8
var place := Vector3.ZERO                            # où il attend : devant la forge froide, puis au bord du gouffre
var forge := false
var mode := "attend"                                 # attend, compte, joue, fini
var paves: Array[Pave] = []
var index := {}
var arene: StaticBody3D
var manche := 0
var points := [0, 0]                                 # manches gagnées : Ocre, Fusain
var reste := 0.0
var ratees := 0
var combien := [0, 0]                                # pavés de chacun
var but := -1
var sonne := 0.0
var fier := 0.0                                      # après un coup, il ne se laisse plus surprendre
var bond := 7.0
var _rond: MeshInstance3D
var _craie: MeshInstance3D                           # un cercle de craie à ses pieds : sur ses pavés noirs, on le perdrait de vue
var _bout := -1

func _init(w, o := {}) -> void:
	super(w)
	forge = o.get("forge", false)
func _ready() -> void:
	super()
	place = global_position
	if forge: cap = 0.0; modele.geste = "assis"
	add_to_group("frappable")
func centre() -> Vector3: return global_position + Vector3.UP * 0.9
func _exit_tree() -> void:
	if en_cours == self: en_cours = null; niveau.cam.dessus = null

# --- l'arène
func pose_arene() -> void:
	arene = StaticBody3D.new()
	arene.collision_layer = 1; arene.collision_mask = 0
	arene.set_meta("matiere", "pierre")
	niveau.lieu.add_child(arene)
	arene.global_position = CENTRE
	var pts := PackedVector3Array()
	paves = []; index = {}
	for q in range(-RANGS, RANGS + 1):
		for r in range(-RANGS, RANGS + 1):
			if absi(q + r) > RANGS: continue
			var p := Pave.new()
			p.position = Vector3(PAS * (q + r * 0.5), 0, PAS * 0.8660254 * r)
			index[Vector2i(q, r)] = paves.size()
			p.k = Vector2i(q, r)
			paves.append(p)
			arene.add_child(p)
			for a in 6: pts.append(p.position + Vector3(sin(TAU * a / 6), 0, cos(TAU * a / 6)) * PAS * 0.577 + Vector3.DOWN * 0.0)
	for i in pts.size(): pts.append(pts[i] + Vector3.DOWN * 0.5)
	var f := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	f.shape = s
	arene.add_child(f)
	for i in paves.size(): paves[i].apparait(0.02 * paves[i].position.length())
	var a := TorusMesh.new()
	a.inner_radius = 0.62; a.outer_radius = 0.72; a.rings = 32; a.ring_segments = 5
	var mat := Formes.matiere(Color("fffaf0"), 0.6, false); mat.set_shader_parameter("vivant", 1.0)
	_craie = Formes.pose(self, a, mat, Vector3.UP * 0.06, Vector3(1, 0.3, 1))
	en_cours = self
	get_tree().call_group("anneaux", "hide")             # (les chaînes du compas pendent juste là)
	if niveau.sombre > 0.0: niveau.jour_doux(0.3)
func ote_arene() -> void:
	en_cours = null
	get_tree().call_group("anneaux", "show")
	if niveau and niveau.sombre > 0.0: niveau.jour_doux(0.3)
	if niveau and niveau.cam: niveau.cam.dessus = null
	if is_instance_valid(arene):
		for p in paves: Formes.particules(niveau.lieu, p.global_position, CHARBON if p.a_qui() != 1 else Color("fffaf0"), 3, 2.0, 0.1)
		arene.queue_free()
	paves = []; index = {}
	for x in [_rond, _craie]: if is_instance_valid(x): x.queue_free()

func sous(p: Vector3) -> int:                        # le pavé sous ce point (-1 : dehors)
	if paves.is_empty() or absf(p.y - CENTRE.y) > 1.2: return -1
	var r := (p.z - CENTRE.z) / (PAS * 0.8660254)
	var q := (p.x - CENTRE.x) / PAS - r * 0.5
	var c := Vector3(q, -q - r, r); var a := c.round(); var d := (a - c).abs()      # l'arrondi des grilles à six côtés
	if d.x > d.y and d.x > d.z: a.x = -a.y - a.z
	elif d.y <= d.z: a.z = -a.x - a.y
	return index.get(Vector2i(int(a.x), int(a.z)), -1)
func dedans(p: Vector3) -> bool: return mode == "joue" and sous(p) >= 0
func ici(p: Vector3) -> String:
	var i := sous(p)
	return "" if i < 0 or paves[i].c == "charbon" else paves[i].c
func noir(p: Vector3) -> bool:
	var i := sous(p)
	return i >= 0 and paves[i].c == "charbon"

func pres(p: Vector3, r: float) -> Array:
	var l := []
	for i in paves.size(): if Vector2(paves[i].global_position.x - p.x, paves[i].global_position.z - p.z).length() < r: l.append(i)
	return l
func met(i: int, c: String, apres := 0.0) -> bool:
	if i < 0 or paves[i].c == c or paves[i].c != "charbon" and paves[i].c != "" and c != "charbon": return false
	paves[i].tourne(c, niveau.heros.couleur_vive() if c != "charbon" else CHARBON, apres)
	combien = [0, 0]
	for p in paves: if p.a_qui() >= 0: combien[p.a_qui()] += 1
	return true
func colorie(p: Vector3, c: String, r: float) -> void:
	if mode != "joue": return
	var n := 0
	for i in pres(p, r): if met(i, c): n += 1
	if n == 0: return
	Jeu.son("peinture", randf_range(1.0, 1.3), 0.6)
	remplit(p, c)
func remplit(p: Vector3, c: String) -> void:         # tout ce que ses couleurs entourent se colorie
	var dehors := {}; var file := []
	for i in paves.size():
		var k: Vector2i = paves[i].k
		if paves[i].a_qui() != 0 and maxi(absi(k.x), maxi(absi(k.y), absi(k.x + k.y))) == RANGS: dehors[i] = true; file.append(i)
	while not file.is_empty():
		var k: Vector2i = paves[file.pop_back()].k
		for v in VOISINS:
			var j: int = index.get(k + v, -1)
			if j >= 0 and not dehors.has(j) and paves[j].a_qui() != 0: dehors[j] = true; file.append(j)
	var n := 0
	var lui := sous(global_position) if etat != E.AIR else -1
	if lui >= 0 and not dehors.has(lui) and paves[lui].a_qui() != 0: return      # tant qu'il est dedans, ça ne prend pas
	for i in paves.size():
		if paves[i].a_qui() != 0 and not dehors.has(i): met(i, c, 0.05 * paves[i].global_position.distance_to(p)); n += 1
	if n >= 3:
		Jeu.son("eclat", 1.4, 0.7)
		Jeu.message.emit("Boucle fermée : %d pavés d'un coup !" % n, 1.6)

# --- le déroulé
func commence() -> void:                              # l'arène est là, chacun à sa place
	points = [0, 0]; manche = 0
	prepare()
func prepare() -> void:
	for p in paves: p.vide()
	combien = [0, 0]; but = -1; sonne = 0.0; fier = 0.0; bond = 7.0; reste = MANCHE; _bout = -1
	var h: Heros = niveau.heros
	h.placer(CENTRE + Vector3(-6.0, 0.1, 0), PI / 2)
	h.remplir()
	global_position = CENTRE + Vector3(6.0, 0, 0); cap = -PI / 2; _avant = Vector3.INF
	va(E.SOL); v = 0.0
	mode = "compte"; t = 0.0
	h.controle = false
	niveau.cam.changer_vue(false)
	niveau.cam.lacet = 0.0
	niveau.cam.dessus = CENTRE
	Jeu.message.emit(["Première manche", "Deuxième manche", "La dernière !"][mini(manche, 2)], 1.6)
func vite() -> float:                                   # quand il mène de loin, il fait le malin et il traîne ; après chaque duel perdu, il ralentit un peu
	return (VITE[mini(manche, 2)] - 0.4 * mini(ratees + 2 * int(forge), 6)) * clampf(1.0 - 0.012 * (combien[1] - combien[0]), 0.5, 1.06) * Jeu.allure()

func joue(dt: float) -> void:
	var h: Heros = niveau.heros
	fier = maxf(0.0, fier - dt)
	match mode:
		"attend":
			arret(dt)
			var d := h.global_position.distance_to(global_position)
			if d < 16.0 and not forge and not Jeu.fait("duel_vu") and not niveau.occupe and not niveau.histoire.scene:
				Jeu.faire("duel_vu"); Jeu.message.emit("Il y a une silhouette toute noire, au bord du gouffre...", 3.0)
			if d < 2.7 and h.etat == E.SOL and not niveau.occupe and not niveau.histoire.scene:
				niveau.ui.invite(self)
				if h.controle and Input.is_action_just_pressed("parler"): niveau.histoire.fusain_duel(self)
		"compte":
			arret(dt)
			if niveau.occupe or niveau.histoire.scene: t = 0.0; return
			var k := int(t / 0.7)
			if k != _bout and k in [0, 1, 2]: _bout = k; Jeu.son("tic", 1.0 + 0.1 * k)
			if t > 2.1:
				mode = "joue"
				h.controle = true
				Jeu.son("carillon", 1.5, 0.6)
				Jeu.message.emit("Coloriez !", 1.0)
		"joue":
			reste -= dt
			niveau.ui.duel(self)
			if reste < 5.5 and int(reste) != _bout: _bout = int(reste); Jeu.son("tic", 1.3)
			if reste <= 0.0: _fin_manche(); return
			if h.global_position.y < CENTRE.y - 3.5: _repeche(h)
			_dessine(dt)
		"fini": arret(dt)
func _repeche(h: Heros) -> void:                       # tombé de l'arène : il remonte au milieu, et ça fait une tache
	h.placer(CENTRE + Vector3.UP * 3.0, h.cap)
	Jeu.son("splotch", 0.8)
	for i in pres(CENTRE, 2.0): met(i, "charbon")
func _dessine(dt: float) -> void:                       # Fusain joue
	if sonne > 0.0:
		sonne -= dt
		v = 0.0
		modele.rotation.z = 0.16 * sin(sonne * 22.0) * minf(1.0, sonne)
		if fmod(sonne, 0.35) < dt: Formes.particules(niveau.lieu, global_position + Vector3.UP * 1.9, Color("ffe08a"), 3, 1.6, 0.08, 0.5)
		if sonne <= 0.0: modele.rotation.z = 0.0
		return
	if etat == E.AIR:
		if en_vol(dt): _retombe()
		return
	for i in pres(global_position, 1.12): if met(i, "charbon"): coup = 0.2; coup_n = 1 - coup_n
	peint = true
	bond -= dt
	if bond <= 0.0: _bondit(); return
	if but < 0 or paves[but].c == "charbon": but = _choisit()
	if but >= 0 and court(Vector3(paves[but].global_position.x, CENTRE.y, paves[but].global_position.z), vite(), dt): but = _choisit()
func _choisit() -> int:                                 # le pavé le plus tentant : près, devant lui, et de préférence colorié par Ocre
	var m := -1; var mieux := 1e9
	for i in paves.size():
		if paves[i].c == "charbon": continue
		var d := paves[i].global_position - global_position
		var l := Vector2(d.x, d.z).length()
		var cout := l + 1.1 * absf(angle_difference(cap, atan2(d.x, d.z))) - (1.0 if paves[i].c != "" else 0.0) + randf() * 0.7
		if cout < mieux: mieux = cout; m = i
	return m
func _bondit() -> void:                                  # un grand saut, et sept pavés d'un coup : le rond dit où il retombe
	bond = randf_range(7.0, 9.5)
	var m := -1; var mieux := 2
	for i in paves.size():
		var d := paves[i].global_position.distance_to(global_position)
		if d < 4.0 or d > 11.0: continue
		var n := 0
		for v_ in VOISINS + [Vector2i.ZERO]:
			var j: int = index.get(paves[i].k + v_, -1)
			if j >= 0 and paves[j].c != "charbon": n += 2 if paves[j].c != "" else 1
		if n > mieux: mieux = n; m = i
	if m < 0: return
	var p := Vector3(paves[m].global_position.x, CENTRE.y, paves[m].global_position.z)
	if not is_instance_valid(_rond):
		var a := TorusMesh.new()
		a.inner_radius = 1.9; a.outer_radius = 2.25; a.rings = 40; a.ring_segments = 6
		var mat := Formes.matiere(Color("4a4560"), 0.3, false); mat.set_shader_parameter("vivant", 1.0)
		_rond = Formes.pose(niveau.lieu, a, mat)
		_rond.scale.y = 0.2
	_rond.global_position = p + Vector3.UP * 0.08
	_rond.visible = true
	saute(p, 3.6, 6.0, "triple")
	_saut["duree"] = maxf(1.0, _saut["duree"])
func _retombe() -> void:
	if is_instance_valid(_rond): _rond.visible = false
	for i in pres(global_position, 2.1): met(i, "charbon")
	Formes.particules(niveau.lieu, global_position + Vector3.UP * 0.2, CHARBON, 30, 7.0, 0.14)
	Jeu.son("splotch", 0.6)
	niveau.cam.secoue(0.14)
	but = -1
	var h: Heros = niveau.heros
	var d := h.global_position - global_position
	if d.length() < 2.4 and h.is_on_floor():             # un souffle de poussière : il fait sauter Ocre, sans lui faire mal
		d.y = 0
		h._saute(8.0, (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 5.0, "saut", false)
func frappe(_genre: String, h) -> void:                 # un coup de pinceau : il voit des étoiles, et la couleur éclabousse
	if mode != "joue" or fier > 0.0: return
	if etat == E.AIR: return
	sonne = 1.2; fier = 6.5; but = -1
	Jeu.son("boing", 0.8)
	Jeu.son("splotch", 1.2)
	Formes.particules(niveau.lieu, centre(), h.couleur_vive(), 34, 7.0, 0.13)
	for i in pres(global_position, 2.1): if paves[i].c == "charbon": paves[i].c = ""; met(i, h.couleur if h.couleur != "" else "jaune")
	remplit(global_position, h.couleur if h.couleur != "" else "jaune")

func _fin_manche() -> void:
	mode = "fini"
	reste = 0.0
	if etat == E.AIR: global_position.y = CENTRE.y; va(E.SOL)
	if is_instance_valid(_rond): _rond.visible = false
	modele.rotation.z = 0.0; sonne = 0.0; peint = false; v = 0.0
	Jeu.son("carillon", 1.0, 0.8)
	niveau.heros.controle = false
	niveau.histoire.fusain_manche.call_deferred(self, combien[0] >= combien[1])
func arrete() -> void:                                   # l'arène s'efface, et il retourne attendre
	ote_arene()
	mode = "attend"
	global_position = place; _avant = Vector3.INF
	va(E.SOL)

# ---------------------------------------------------------------- un pavé : du papier, du charbon ou une couleur. Il se retourne quand il change
class Pave extends Node3D:
	static var forme: CylinderMesh
	var k := Vector2i.ZERO
	var c := ""
	var m: MeshInstance3D
	var mat: ShaderMaterial
	var _tw: Tween
	func a_qui() -> int: return -1 if c == "" else (1 if c == "charbon" else 0)
	func _ready() -> void:
		if forme == null:
			forme = CylinderMesh.new()
			forme.top_radius = Duel.PAS * 0.545; forme.bottom_radius = Duel.PAS * 0.50; forme.height = 0.30; forme.radial_segments = 6; forme.rings = 1
		mat = Formes.matiere(Color("fbf1da"), 0.42)
		mat.set_shader_parameter("vivant", 1.0)
		m = Formes.pose(self, forme, mat, Vector3(0, -0.15, 0))
	func apparait(s: float) -> void:
		scale = Vector3.ONE * 0.01
		var tw := create_tween()
		tw.tween_interval(s)
		tw.tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func vide() -> void:
		if _tw: _tw.kill()
		c = ""; m.rotation.x = 0.0; m.position.y = -0.15
		mat.set_shader_parameter("teinte", Color("fbf1da")); mat.set_shader_parameter("lueur", 0.42)
	func tourne(n: String, t: Color, apres := 0.0) -> void:
		c = n
		if _tw: _tw.kill()
		_tw = create_tween()
		if apres > 0.0: _tw.tween_interval(apres)
		_tw.tween_property(m, "rotation:x", PI / 2, 0.09)
		_tw.parallel().tween_property(m, "position:y", 0.12, 0.09)
		_tw.tween_callback(func(): mat.set_shader_parameter("teinte", t); mat.set_shader_parameter("lueur", 0.0 if n == "charbon" else 0.35))
		_tw.tween_property(m, "rotation:x", PI, 0.12)
		_tw.parallel().tween_property(m, "position:y", -0.15, 0.12)
		_tw.tween_callback(func(): m.rotation.x = 0.0)
