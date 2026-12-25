class_name Stands
# Les trois stands de la Fête (docs/lot4.md, 4.3). Un lampion rallumé ouvre son stand ; chaque stand a pour lot un quartier de la roue des couleurs.
# 0, le tape-taches : la bonne couleur, la contraire. 1, le marteau : du vert, et on retombe de haut. 2, les palets : du bleu, et ils suivent le trait.
# Et ceux qui ne veulent pas que la roue tourne : les freineuses.

const NOMS := ["Le tape-taches", "Le marteau", "Les palets"]
const REGLES := ["Huit taches en carton à taper, chacune avec la couleur qu'elle craint. Un coup de gong, et ça commence !",
	"Retombe assis sur le plateau, et fais sonner la cloche, tout en haut !",
	"Un seul coup de pinceau dans le palet, et il doit s'arrêter dans le rond !"]
const R := 1.75                        # la roue

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"stand": return [TapeTaches, Marteau, Palets][int(o["id"])].new(monde, o)
	return null
static func gagne(k: int) -> bool: return Jeu.fait("quartier_%d" % k) or Jeu.a_couleur("orange")
static func gagnes() -> int: return range(3).filter(func(k): return gagne(k)).size()
static func ouvert(k: int) -> bool: return Jeu.fait("brasero_fete_%d" % k)
static func roue(monde) -> Node3D: return monde.get_tree().get_first_node_in_group("roue_couleurs")

# ---------------------------------------------------------------- un quartier de la roue : un huitième rouge, un huitième jaune, le bout de cercle, et deux boules dorées
static func secteur(d: float, l: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [1.0, -1.0]:
		st.set_normal(Vector3(0, 0, f))
		for i in 8:
			var x := d + l * i / 8.0; var y := d + l * (i + 1) / 8.0
			var q := [Vector3(0, 0, 0.07 * f), Vector3(cos(x) * R, sin(x) * R, 0.07 * f), Vector3(cos(y) * R, sin(y) * R, 0.07 * f)]
			if f > 0: q = [q[0], q[2], q[1]]
			for p in q: st.add_vertex(p)
	return st.commit()
static func arc(r: float, gros: float, d: float, l: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var a := d + l * i / 12.0
		var e := Vector3(cos(a), sin(a), 0)
		for j in 9:
			var b := TAU * j / 8.0
			var n := e * cos(b) + Vector3.BACK * sin(b)
			st.set_normal(n); st.add_vertex(e * r + n * gros)
	for i in 12:
		for j in 8:
			var q := i * 9 + j
			for x in [q, q + 1, q + 9, q + 1, q + 10, q + 9]: st.add_index(x)
	return st.commit()
static func quart(mats: Dictionary, k := 0) -> Array:                # [le quartier, ses deux boules dorées]
	var n := Node3D.new()
	var bois := Formes.matiere(Color("9a6238")); var fonce := Formes.matiere(Color("6f4428"))
	n.rotation.z = PI / 2 * k
	var boules := []
	for i in 2:
		var a := TAU * i / 8.0
		Formes.pose(n, secteur(a, TAU / 8.0), mats[["rouge", "jaune"][i]])
		Formes.pose(n, Formes.boite(Vector3(R - 0.1, 0.045, 0.16)), fonce, Vector3(cos(a), sin(a), 0) * (R + 0.1) / 2, Vector3.ONE, Vector3(0, 0, a))
		var o := Formes.matiere(Color("e8b23a"), 0.1)
		Formes.pose(n, Formes.boule(0.11, 10), o, Vector3(cos(a + 0.06), sin(a + 0.06), 0.0) * (R + 0.18))
		boules.append(o)
	Formes.pose(n, arc(R + 0.06, 0.10, 0.0, PI / 2), bois)
	return [n, boules]
static func pales() -> Dictionary:
	var d := {}
	for k in ["rouge", "jaune"]: d[k] = ObjetsM._vive(Color("efe6d6").lerp(ObjetsM._teinte(k), 0.24), 0.08, false)
	return d

# ---------------------------------------------------------------- ce que les trois ont en commun : l'enseigne, ses ampoules, et le lot pendu dessous
class Stand extends Node3D:
	var monde
	var o: Dictionary
	var k := 0
	var lot: Node3D
	var ampoules: ShaderMaterial
	var essais := 0
	var t := 0.0
	var _dit := -99.0
	func _init(w, d: Dictionary) -> void: monde = w; o = d; k = int(d["id"])
	func ouvert() -> bool: return Stands.ouvert(k)
	func gagne() -> bool: return Stands.gagne(k)
	func _ready() -> void:
		add_to_group("stands")
		construit()
		_eclaire()
	func construit() -> void: pass
	func _eclaire() -> void: ampoules.set_shader_parameter("lueur", 1.3 if ouvert() else 0.0)
	func ouvre() -> void:                                  # son lampion vient de prendre
		_eclaire()
		_dit = -99.0
		Jeu.son("retrouve", 1.1, 0.7)
		Jeu.message.emit(NOMS[k] + " est ouvert !" if k < 2 else NOMS[k] + " sont ouverts !", 3.0)
		Formes.particules(monde.lieu, lot.global_position, Color("ffe08a"), 20, 5.0, 0.10, 0.8, true)
	func corps_dur(formes: Array, metal := false) -> StaticBody3D:      # [[la forme, où], …]
		var b := StaticBody3D.new()
		b.collision_layer = 1; b.collision_mask = 0
		if metal: b.set_meta("matiere", "metal")
		else: b.set_meta("matiere", "bois")
		for f in formes:
			var c := CollisionShape3D.new()
			c.shape = f[0]; c.position = f[1]
			if f.size() > 2: c.rotation = f[2]
			b.add_child(c)
		add_child(b)
		return b
	func cyl(r: float, h: float) -> CylinderShape3D: var c := CylinderShape3D.new(); c.radius = r; c.height = h; return c
	func bte(e: Vector3) -> BoxShape3D: var c := BoxShape3D.new(); c.size = e; return c
	func enseigne(p: Vector3, a: float) -> Node3D:          # deux montants, un fronton arrondi, des ampoules, et le lot
		var n := Formes.noeud(self, p)
		n.rotation.y = a
		var bois := Formes.matiere(Color("9a6238")); var creme := Formes.matiere(Color("f7ecd6")); var vif := Formes.matiere([Color("e2574c"), Color("4f9a5a"), Color("4f86c8")][k])
		ampoules = Formes.matiere(Color("ffe6a0"), 0.0)
		for s in [-1.0, 1.0]:
			Formes.pose(n, Formes.cylindre(0.09, 0.11, 3.5, 12), bois, Vector3(1.25 * s, 1.70, 0))
			for i in 4: Formes.pose(n, Formes.cylindre(0.125, 0.125, 0.18, 12), vif, Vector3(1.25 * s, 0.5 + 0.85 * i, 0))
			Formes.pose(n, Formes.boule(0.17, 12), vif, Vector3(1.25 * s, 3.52, 0))
		Formes.pose(n, Formes.boite(Vector3(2.7, 0.10, 0.12)), bois, Vector3(0, 2.74, 0))
		var f := Formes.noeud(n, Vector3(0, 3.42, 0))
		Formes.pose(f, Formes.boule(0.72, 22), vif, Vector3.ZERO, Vector3(1.62, 0.98, 0.13))
		Formes.pose(f, Formes.boule(0.60, 22), creme, Vector3(0, 0, 0.045), Vector3(1.66, 0.96, 0.13))
		for i in 14:
			var b := TAU * i / 14.0
			Formes.pose(f, Formes.boule(0.062, 8), ampoules, Vector3(1.07 * cos(b), 0.64 * sin(b), 0.09))
		dessin(Formes.noeud(f, Vector3(0, 0, 0.12)))
		var c := corps_dur([[cyl(0.13, 3.5), Vector3(1.25, 1.75, 0)], [cyl(0.13, 3.5), Vector3(-1.25, 1.75, 0)]])
		c.position = p; c.rotation.y = a
		lot = Formes.noeud(n, Vector3(0, 2.66, 0.0))
		for s in [-0.5, 0.5]: Formes.pose(lot, Formes.gelule(0.014, 0.42), bois, Vector3(s * 0.86, -0.16, 0))
		var q: Node3D = Stands.quart(Stands.pales())[0]
		lot.add_child(q)
		q.scale = Vector3.ONE * 0.62
		q.rotation.z = PI / 4 + PI                          # la pointe en bas, le bout de cercle... en bas aussi : pendu par ses rayons
		q.position = Vector3(0, -0.34, 0)
		lot.visible = not gagne()
		return n
	func dessin(_n: Node3D) -> void: pass
	func _physics_process(dt: float) -> void:
		t += dt
		lot.rotation.z = 0.07 * sin(t * 1.7 + k); lot.rotation.y = 0.35 * sin(t * 0.8 + 2.0 * k)
		var h: Heros = monde.heros
		if gagne() or t - _dit < 25.0 or monde.histoire.scene or monde.occupe or h.global_position.distance_to(global_position) > 6.5: return
		_dit = t
		Jeu.message.emit(REGLES[k] if ouvert() else NOMS[k] + (" est fermé" if k < 2 else " sont fermés") + " : son lampion est éteint.", 4.0)
	func ferme() -> bool:                                   # on essaie, mais personne n'a allumé
		if ouvert(): return false
		Jeu.son("coince", 1.2, 0.5)
		Jeu.message.emit("Fermé ! Il faut d'abord allumer son lampion.", 2.4)
		return true
	func remporte() -> void:
		if gagne(): return
		Jeu.faire("quartier_%d" % k)
		Jeu.sauver()
		monde.histoire.quartier.call_deferred(self)

# ---------------------------------------------------------------- 0. le tape-taches : on se met au milieu, elles sortent tout autour
class TapeTaches extends Stand:
	const DUREE := 45.0
	const BUT := 8
	const TENUE := 4.4
	var cartons := []
	var reste := 0.0
	var points := 0
	var gong: Gong
	var _suite := 0.0
	func construit() -> void:
		var bois := Formes.matiere(Color("b9794a")); var clair := Formes.matiere(Color("d79a62")); var noir := Formes.matiere(Color("4a3428")); var rouge := Formes.matiere(Color("e2574c"))
		Formes.pose(self, Formes.cylindre(3.55, 3.70, 0.50, 40), rouge, Vector3(0, -0.02, 0))
		Formes.pose(self, Formes.cylindre(3.42, 3.42, 0.50, 40), bois, Vector3(0, 0.02, 0))
		Formes.pose(self, Formes.cylindre(1.05, 1.05, 0.50, 28), clair, Vector3(0, 0.035, 0))
		for i in 5:                                          # l'étoile du milieu : c'est là qu'on se met
			var a := TAU * i / 5.0
			Formes.pose(self, Formes.boite(Vector3(0.10, 0.02, 0.80)), rouge, Vector3(sin(a) * 0.36, 0.29, cos(a) * 0.36), Vector3.ONE, Vector3(0, a, 0))
		corps_dur([[cyl(3.55, 0.54), Vector3.ZERO]])
		for i in 7:
			var a := TAU * (i + 0.5) / 7.0
			var p := Vector3(sin(a), 0, cos(a)) * 2.35
			Formes.pose(self, Formes.cylindre(0.60, 0.60, 0.50, 22), noir, p + Vector3(0, 0.032, 0))
			var c := Carton.new(self)
			c.position = p + Vector3(0, 0.28, 0); c.rotation.y = a + PI
			add_child(c); cartons.append(c)
		gong = Gong.new(self)
		gong.position = Vector3(2.0, 0, 4.0); gong.rotation.y = 0.45
		add_child(gong)
		enseigne(Vector3(0, 0, -4.15), 0.0)
	func dessin(n: Node3D) -> void:
		var m := Formes.matiere(Color("6a5a8a")); var b := Formes.matiere(Color("fffaf0"))
		Formes.pose(n, Formes.boule(0.30, 14), m, Vector3(0, -0.06, 0), Vector3(1.15, 1, 0.25))
		Formes.pose(n, Formes.cylindre(0.13, 0.0, 0.24, 10), m, Vector3(0.05, 0.30, 0), Vector3(1, 1, 0.4), Vector3(0, 0, -0.35))
		for s in [-1.0, 1.0]: Formes.pose(n, Formes.boule(0.075, 8), b, Vector3(0.12 * s, 0.0, 0.07), Vector3(1, 1.25, 0.4))
		for s in [-1.0, 1.0]: Formes.pose(n, Formes.gelule(0.035, 0.34), Formes.matiere(Color("e2574c")), Vector3(0.62 * s, 0.10, 0.0), Vector3.ONE, Vector3(0, 0, 0.7 * s))
	func encres() -> Array: return Objets.Tache.COULEURS.keys().filter(func(e): return Jeu.a_couleur(Jeu.CONTRAIRES[e]))
	func commence() -> void:
		if gagne() or reste > 0.0 or ferme(): return
		points = 0; _suite = 1.6
		reste = DUREE * Jeu.large() + 1.6
		Jeu.message.emit("Au milieu, vite ! La couleur contraire, et tape !", 3.0)
	func _physics_process(dt: float) -> void:
		super(dt)
		if reste <= 0.0: return
		_dit = t
		if monde.histoire.scene or monde.occupe: return
		var avant := ceili(reste)
		reste -= dt; _suite -= dt
		if monde.heros.global_position.distance_to(global_position) > 14.0: reste = 0.0
		if reste <= 0.0:
			_range()
			essais += 1
			Jeu.son("coince")
			Jeu.message.emit("%d sur %d... Retape sur le gong pour recommencer !" % [points, BUT], 4.0)
			return
		if ceili(reste) != avant and avant <= 6: Jeu.son("tic", 1.3, 0.6)
		var dehors := cartons.filter(func(c): return c.encre != "")
		if _suite > 0.0 or dehors.size() >= 3: return
		_suite = 0.75
		var libres := cartons.filter(func(c): return c.encre == "" and c.haut <= 0.0)
		var choix := encres().filter(func(e): return not dehors.any(func(c): return c.encre == e))
		if libres.is_empty() or choix.is_empty(): return
		libres.pick_random().sort_(choix.pick_random(), TENUE * Jeu.large())
	func _range() -> void: for c in cartons: c.rentre()
	func tape(c: Carton, couleur: String) -> void:
		var veut: String = Jeu.CONTRAIRES[c.encre]
		if couleur != veut:
			c.rit()
			Jeu.son("boing", 0.7, 0.6)
			Jeu.message.emit("Raté ! Une %s craint %s. Change de couleur !" % [{"violet": "violette", "vert": "verte", "bleu": "bleue"}.get(c.encre, c.encre), {"orange": "l'orange"}.get(veut, "le " + veut)], 2.2)
			return
		points += 1
		Jeu.son("eclat", 1.0 + 0.07 * points, 0.5)
		Formes.particules(monde.lieu, c.global_position + Vector3.UP * 0.8, Objets.Tache.COULEURS[veut], 20, 6.0, 0.12)
		c.tombe()
		if points >= BUT:
			reste = 0.0
			_range()
			remporte()
		else: Jeu.message.emit("%d / %d   -   %d s" % [points, BUT, ceili(reste)], 1.2)

class Carton extends Node3D:                             # une tache découpée dans du carton, au bout d'un ressort
	var stand
	var encre := ""
	var haut := 0.0
	var rayon := 0.55
	var peau: Corps
	var pied: Node3D
	var _t := 0.0
	var _tenue := 0.0
	var _rit := 0.0
	func _init(s) -> void: stand = s
	func _ready() -> void:
		pied = Formes.noeud(self)
		peau = Corps.new("tache", true)
		pied.add_child(peau)
		peau.scale = Vector3(1.05, 1.05, 0.20)
		peau.position.y = 0.42
		var fer := Formes.matiere(Color("8a8590"))
		for i in 5:
			var r := TorusMesh.new()
			r.inner_radius = 0.10; r.outer_radius = 0.15; r.rings = 14; r.ring_segments = 6
			Formes.pose(pied, r, fer, Vector3(0, 0.05 + 0.09 * i, 0))
		_montre()
	func coeur() -> Vector3: return global_position + Vector3.UP * (0.1 + 0.8 * haut)
	func _montre() -> void:
		pied.visible = haut > 0.02
		pied.scale = Vector3(1, maxf(0.02, haut), 1)
	func sort_(e: String, tenue: float) -> void:
		encre = e; _tenue = tenue; _t = 0.0; _rit = 0.0
		peau.encrer(Objets.Tache.COULEURS[e])
		peau.regle("vivant", 2.0)
		add_to_group("frappable")
		Jeu.son("boing", 1.7, 0.35)
	func rentre() -> void: encre = ""; remove_from_group("frappable")
	func tombe() -> void:
		rentre()
		create_tween().tween_property(pied, "rotation:x", -1.5, 0.16)
	func rit() -> void: _rit = 0.6
	func frappe(g: String, h) -> void: if g == "coup" and encre != "" and haut > 0.5 and _rit <= 0.0: stand.tape(self, h.couleur)
	func _physics_process(dt: float) -> void:
		if encre == "" and haut <= 0.0: return
		_t += dt; _rit = maxf(0.0, _rit - dt)
		haut = move_toward(haut, 1.0 if encre != "" else 0.0, dt * 6.0)
		if encre != "" and _t > _tenue: rentre()
		_montre()
		if haut <= 0.0: pied.rotation = Vector3.ZERO; return
		if encre != "":
			pied.rotation.z = 0.10 * sin(_t * 5.0) + (0.25 * sin(_t * 40.0) if _rit > 0.0 else 0.0)
			pied.scale.y *= 1.0 + 0.10 * exp(-_t * 5.0) * sin(_t * 26.0) * 2.0
			if _tenue - _t < 0.8: pied.position.x = 0.03 * sin(_t * 50.0)
			else: pied.position.x = 0.0

class Gong extends Node3D:
	var stand
	var rayon := 0.6
	var disque: Node3D
	var _b := 0.0
	var _t := 0.0
	func _init(s) -> void: stand = s
	func coeur() -> Vector3: return global_position + Vector3.UP * 0.95
	func _ready() -> void:
		add_to_group("frappable")
		var bois := Formes.matiere(Color("9a6238")); var or_ := Formes.matiere(Color("e8b23a"), 0.12)
		for s in [-1.0, 1.0]: Formes.pose(self, Formes.cylindre(0.05, 0.07, 1.7, 10), bois, Vector3(0.62 * s, 0.82, 0))
		Formes.pose(self, Formes.boite(Vector3(1.5, 0.10, 0.12)), bois, Vector3(0, 1.66, 0))
		disque = Formes.noeud(self, Vector3(0, 1.62, 0))
		Formes.pose(disque, Formes.cylindre(0.44, 0.44, 0.06, 26), or_, Vector3(0, -0.62, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(disque, Formes.boule(0.13, 12), or_, Vector3(0, -0.62, 0.04), Vector3(1, 1, 0.5))
		var c := StaticBody3D.new(); c.collision_layer = 1; c.collision_mask = 0
		for s in [-1.0, 1.0]:
			var f := CollisionShape3D.new(); var y := CylinderShape3D.new(); y.radius = 0.08; y.height = 1.7; f.shape = y; f.position = Vector3(0.62 * s, 0.85, 0); c.add_child(f)
		add_child(c)
	func frappe(g: String, _h) -> void:
		if g != "coup": return
		_b = 1.0; _t = 0.0
		Jeu.son("carillon", 0.55, 0.9)
		stand.commence()
	func _process(dt: float) -> void:
		_t += dt; _b = move_toward(_b, 0.0, dt * 0.7)
		disque.rotation.x = 0.5 * _b * sin(_t * 9.0)

# ---------------------------------------------------------------- 1. le marteau : on n'a pas de marteau. On se laisse tomber dessus, et d'assez haut
class Marteau extends Stand:
	const HAUT := 7.0
	const FAUT := 6.0                                     # (m) de quoi faire sonner la cloche : ni un saut, ni un saut après une attaque au sol n'y suffisent
	var plateau: Node3D
	var curseur: Node3D
	var cloche: Node3D
	var _monte := 0.0
	var _v := 0.0
	var _but := 0.0
	var _tasse := 0.0
	var _sonne := 0.0
	var _haut := -999.0
	var _pose := 0.0
	func construit() -> void:
		var bois := Formes.matiere(Color("9a6238")); var creme := Formes.matiere(Color("f7ecd6")); var vert := Formes.matiere(Color("4f9a5a")); var rouge := Formes.matiere(Color("e2574c")); var or_ := Formes.matiere(Color("e8b23a"), 0.12); var fer := Formes.matiere(Color("8a8590"))
		Formes.pose(self, Formes.cylindre(1.62, 1.75, 0.34, 32), vert, Vector3(0, 0.0, 0))
		plateau = Formes.noeud(self, Vector3(0, 0.17, 0))
		Formes.pose(plateau, Formes.cylindre(0.92, 0.92, 0.16, 30), rouge, Vector3(0, 0.08, 0))
		Formes.pose(plateau, Formes.cylindre(0.60, 0.60, 0.16, 26), creme, Vector3(0, 0.09, 0))
		Formes.pose(plateau, Formes.cylindre(0.28, 0.28, 0.16, 20), rouge, Vector3(0, 0.10, 0))
		var m := Formes.noeud(self, Vector3(0, 0, -1.75))
		Formes.pose(m, Formes.boite(Vector3(0.86, HAUT + 0.6, 0.20)), creme, Vector3(0, HAUT / 2 + 0.1, 0))
		for s in [-1.0, 1.0]: Formes.pose(m, Formes.cylindre(0.09, 0.11, HAUT + 0.9, 12), bois, Vector3(0.47 * s, HAUT / 2 + 0.2, 0))
		for i in 9:                                          # les degrés
			Formes.pose(m, Formes.boite(Vector3(0.24 if i % 2 else 0.40, 0.05, 0.03)), [vert, or_, rouge][i / 3], Vector3(0.20, 0.8 + 0.75 * i, 0.11))
		for i in 3:                                          # trois têtes, de plus en plus contentes
			var q := Formes.noeud(m, Vector3(-0.21, 1.7 + 2.05 * i, 0.12))
			Formes.pose(q, Formes.boule(0.15 + 0.02 * i, 12), [vert, or_, rouge][i], Vector3.ZERO, Vector3(1, 1, 0.3))
			for s in [-1.0, 1.0]: Formes.pose(q, Formes.boule(0.026, 6), bois, Vector3(0.055 * s, 0.03, 0.045))
			for j in 5:
				var x := (j - 2) * 0.035
				Formes.pose(q, Formes.boule(0.015, 5), bois, Vector3(x, -0.05 + (i - 1) * (x * x * 14.0 - 0.012), 0.045))
		curseur = Formes.noeud(m, Vector3(0, 0.55, 0.16))
		Formes.pose(curseur, Formes.boule(0.17, 14), rouge, Vector3.ZERO, Vector3(2.1, 0.7, 0.6))
		cloche = Formes.noeud(m, Vector3(0, HAUT + 0.95, 0.16))
		Formes.pose(m, Formes.boite(Vector3(1.1, 0.12, 0.5)), bois, Vector3(0, HAUT + 0.98, 0.05))
		Formes.pose(cloche, Formes.tour([Vector2(0, 0), Vector2(0.12, -0.02), Vector2(0.20, -0.16), Vector2(0.24, -0.34), Vector2(0.36, -0.48), Vector2(0.33, -0.50), Vector2(0, -0.44)], 20), or_)
		Formes.pose(cloche, Formes.boule(0.07, 8), fer, Vector3(0, -0.52, 0))
		corps_dur([[cyl(1.70, 0.34), Vector3.ZERO], [cyl(0.92, 0.34), Vector3(0, 0.15, 0)], [bte(Vector3(1.05, HAUT + 1.4, 0.26)), Vector3(0, HAUT / 2 + 0.4, -1.75)]])
		enseigne(Vector3(-2.75, 0, -1.1), 0.5)
		monde.heros.impact.connect(_impact)
	func dessin(n: Node3D) -> void:
		var b := Formes.matiere(Color("9a6238")); var r := Formes.matiere(Color("e2574c"))
		var m := Formes.noeud(n); m.rotation.z = 0.6
		Formes.pose(m, Formes.gelule(0.05, 0.75), b, Vector3(0, -0.10, 0))
		Formes.pose(m, Formes.cylindre(0.17, 0.17, 0.46, 14), r, Vector3(0, 0.27, 0), Vector3(1, 1, 0.45), Vector3(0, 0, PI / 2))
	func _physics_process(dt: float) -> void:
		super(dt)
		var h: Heros = monde.heros
		_pose = _pose + dt if h.is_on_floor() else 0.0
		_haut = h.global_position.y if _pose > 0.12 else maxf(_haut, h.global_position.y)
		_tasse = move_toward(_tasse, 0.0, dt * 3.0)
		plateau.position.y = 0.17 - 0.10 * _tasse
		if _but > 0.0:                                       # il monte, il ralentit, et il s'arrête où il doit
			_monte = minf(_monte + dt * maxf(0.6, 11.0 * (_but - _monte) + 0.5), _but)
			if _monte >= _but - 0.004:
				if _but >= 1.0: _ding()
				_but = 0.0; _v = 0.0
		elif _monte > 0.0: _v += 1.6 * dt; _monte = maxf(0.0, _monte - _v * dt)
		curseur.position.y = 0.55 + (HAUT - 0.22) * _monte
		_sonne = move_toward(_sonne, 0.0, dt * 0.5)
		cloche.rotation.z = 0.6 * _sonne * sin(t * 15.0)
	func _impact(p: Vector3) -> void:
		var d := to_local(p)
		if Vector2(d.x, d.z).length() > 1.0 or absf(d.y - 0.32) > 0.4: return
		var f := clampf((_haut - p.y) / FAUT, 0.05, 1.0)
		_haut = p.y
		_tasse = 1.0
		if ferme(): return
		_but = f; _monte = 0.0
		Jeu.son("coince", 1.3, 0.6); Jeu.son("elan", 0.8 + 0.6 * f, 0.6)
		if f >= 1.0: return
		essais += 1
		await get_tree().create_timer(0.8).timeout
		if not is_inside_tree() or gagne(): return
		Jeu.message.emit("Un moustique s'est posé ?" if f < 0.3 else ("Un petit pantin ! Il faut retomber de plus haut." if f < 0.6 else "Presque ! Encore plus haut !") if essais % 3 else "Tu sais ce qui renvoie très haut ? Du vert, par terre, bien frais. Et on garde le saut appuyé.", 3.4)
	func _ding() -> void:
		_sonne = 1.0
		Jeu.son("carillon", 1.25); Jeu.son("eclat", 1.2, 0.6)
		Formes.particules(monde.lieu, cloche.global_position, Color("ffe08a"), 30, 7.0, 0.13, 1.0, true)
		remporte()

# ---------------------------------------------------------------- 2. les palets : il glisse sur le bleu, il suit le trait, et il file encore un peu
class Palets extends Stand:
	const CIBLE := Vector3(0, 0, -11.8)
	const ROND := 1.55
	var palet: Palet
	var cible: Node3D
	func construit() -> void:
		var creme := Formes.matiere(Color("f7ecd6")); var bleu := Formes.matiere(Color("4f86c8")); var rouge := Formes.matiere(Color("e2574c")); var bois := Formes.matiere(Color("9a6238"))
		Formes.pose(self, Formes.cylindre(1.0, 1.0, 0.10, 28), bois, Vector3(0, -0.02, 0))
		Formes.pose(self, Formes.cylindre(0.80, 0.80, 0.10, 28), creme, Vector3(0, -0.01, 0))
		cible = Formes.noeud(self, CIBLE)
		cible.position.y = to_local(ObjetsQ.au_sol(monde, to_global(CIBLE) + Vector3.UP)).y if is_inside_tree() else 0.0
		for i in 4: Formes.pose(cible, Formes.cylindre(ROND * (1.0 - 0.26 * i), ROND * (1.0 - 0.26 * i), 0.05, 34), [bleu, creme, rouge, creme][i], Vector3(0, 0.005 + 0.006 * i, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := []                                          # la barrière : pas de ligne droite
		for i in 5:
			var p := Vector3(-1.6 + 0.8 * i, 0, -6.0)
			var y := to_local(ObjetsQ.au_sol(monde, to_global(p) + Vector3.UP)).y
			Formes.pose(self, Formes.cylindre(0.10, 0.13, 1.0, 12), [rouge, creme][i % 2], p + Vector3(0, y + 0.42, 0))
			Formes.pose(self, Formes.boule(0.15, 12), bleu, p + Vector3(0, y + 0.98, 0))
			if i == 2: for s in [0.35, 0.68]: Formes.pose(self, Formes.boite(Vector3(3.5, 0.11, 0.07)), bois, p + Vector3(0, y + s, 0))
			if i == 2: l.append([bte(Vector3(3.6, 1.6, 0.26)), p + Vector3(0, y + 0.4, 0)])
		corps_dur(l)
		palet = Palet.new(self)
		palet.position = Vector3(0, 0.10, 0)
		add_child(palet)
		enseigne(Vector3(-2.9, 0, -0.6), 0.45)
	func dessin(n: Node3D) -> void:
		var r := Formes.matiere(Color("e2574c")); var b := Formes.matiere(Color("4f86c8"))
		Formes.pose(n, Formes.cylindre(0.17, 0.17, 0.16, 18), r, Vector3(0.42, 0.10, 0), Vector3(1, 1, 0.5))
		for i in 9: Formes.pose(n, Formes.boule(0.055, 7), b, Vector3(-0.62 + 0.10 * i, 0.02 + 0.13 * sin(i * 0.75), 0), Vector3(1, 1, 0.5))
	func arrive(p: Vector3) -> void:                       # il s'est arrêté
		var d := p - cible.global_position
		d.y = 0.0
		if d.length() < ROND + 0.12:
			Jeu.son("eclat", 1.1); Formes.particules(monde.lieu, p + Vector3.UP * 0.3, Color("ffe08a"), 26, 6.0, 0.12, 0.9, true)
			remporte()
			return
		essais += 1
		var z := to_local(p).z - CIBLE.z
		Jeu.son("coince", 0.9, 0.7)
		Jeu.message.emit("Il ne glisse que sur du bleu, tout frais. Trace-lui un chemin, et il le suivra." if z > 9.0 else ("Trop court !" if z > ROND else ("Trop loin ! Il file encore quatre grands pas après la fin du trait." if z < -ROND else "À côté !")), 3.6)
		await get_tree().create_timer(1.2).timeout
		if is_inside_tree(): palet.revient()

class Palet extends CharacterBody3D:
	const FREIN := 14.0
	var stand
	var monde
	var sol: Sol
	var rayon := 0.5
	var vy := 0.0
	var mode := "pret"
	var elan := Vector3.ZERO
	var t := 0.0
	var dessin: Node3D
	var _dep := Vector3.ZERO
	var _passe := []                       # par où il est passé, il y a un instant
	func _init(s) -> void: stand = s; monde = s.monde
	func _ready() -> void:
		add_to_group("frappable")
		collision_layer = 0; collision_mask = 1
		floor_snap_length = 0.3
		var c := CollisionShape3D.new(); var y := SphereShape3D.new(); y.radius = 0.24; c.shape = y; c.position.y = 0.24; add_child(c)
		dessin = Formes.noeud(self)
		var r := Formes.matiere(Color("e2574c")); var b := Formes.matiere(Color("fffaf0")); var n := Formes.matiere(Color("4a3428"))
		Formes.pose(dessin, Formes.cylindre(0.46, 0.46, 0.22, 26), r, Vector3(0, 0.12, 0))
		Formes.pose(dessin, Formes.cylindre(0.36, 0.36, 0.05, 24), b, Vector3(0, 0.235, 0))
		for s in [-1.0, 1.0]: Formes.pose(dessin, Formes.boule(0.045, 8), n, Vector3(0.12 * s, 0.26, -0.05), Vector3(1, 0.4, 1.4))
		for i in 7: Formes.pose(dessin, Formes.boule(0.024, 6), n, Vector3((i - 3) * 0.05, 0.26, 0.12 - (i - 3) * (i - 3) * 0.008), Vector3(1, 0.4, 1))
		_dep = position
		sol = Sol.new(self, monde, ["violet", "rouge", "jaune", "vert", "orange", "ocre"])
	func frappe(g: String, h) -> void:
		if g != "coup" or mode != "pret" or stand.gagne() and stand.lot.visible: return
		if stand.ferme(): return
		var d: Vector3 = global_position - h.global_position
		d.y = 0.0
		mode = "file"; t = 0.0
		elan = (d.normalized() if d.length() > 0.1 else h.avant()) * 5.6
		Jeu.son("toc", 1.2)
	func expulse(e: Vector3) -> void:                      # le bout du trait : il garde la direction de ses derniers mètres, pas celle du dernier instant
		var d: Vector3 = global_position - _passe[0] if not _passe.is_empty() else e
		d.y = 0.0
		elan = (d.normalized() if d.length() > 0.4 else e.normalized()) * e.length(); vy = 0.0; velocity = elan
	func recule(_e: Vector3) -> void: pass
	func bondit() -> void: pass
	func _physics_process(dt: float) -> void:
		if mode != "file": return
		t += dt
		vy = maxf(vy - 26.0 * dt, -20.0)
		if is_on_floor() and vy < 0.0: vy = -1.0
		if sol.glisse <= 0.0: elan = elan.move_toward(Vector3.ZERO, FREIN * dt)
		var glissait := sol.glisse > 0.0
		var w := sol.pas(dt, elan + Vector3(0, vy, 0))
		if glissait and sol.glisse <= 0.0: w = Vector3(elan.x, w.y, elan.z)      # (il vient de quitter le trait : expulse a donné la direction)
		if sol.glisse > 0.0:
			elan = sol.dir * sol.glisse
			_passe.append(global_position)
			if _passe.size() > 16: _passe.pop_front()
		else: _passe.clear()
		velocity = Vector3(w.x, minf(w.y, 0.0), w.z)
		var e0 := elan
		move_and_slide()
		if is_on_wall() and e0.dot(get_wall_normal()) < 0.0: elan = e0.bounce(get_wall_normal()) * 0.35; elan.y = 0.0; sol.arrete(); Jeu.son("toc", 0.9, minf(1.0, e0.length() / 8.0))
		dessin.rotation.y += elan.length() * 0.35 * dt
		if t > 0.3 and elan.length() < 0.15 or t > 9.0 or global_position.y < monde.fond or position.distance_to(_dep) > 30.0:
			mode = "arrete"; elan = Vector3.ZERO; velocity = Vector3.ZERO
			stand.arrive(global_position)
	func revient() -> void:
		var tw := create_tween()
		tw.tween_property(dessin, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(func(): position = _dep; reset_physics_interpolation(); Jeu.son("boing", 1.6, 0.4))
		tw.tween_property(dessin, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): mode = "pret"; sol.arrete(); vy = 0.0; dessin.rotation.y = 0.0)

# ---------------------------------------------------------------- les freineuses : des taches bleues que l'orange terrifie. Elles se collent à la roue pour qu'elle s'arrête
class Freineuse extends Objets.Tache:
	const PLACES := [Vector3(1.92, -0.62, 0.1), Vector3(-1.92, -0.62, 0.1), Vector3(1.36, -1.42, 0.1), Vector3(-1.36, -1.42, 0.1), Vector3(0.75, -1.72, -0.62), Vector3(-0.75, -1.72, -0.62)]
	var roue
	var place := 0
	var _coince := 0.0
	var _avant := Vector2.ZERO
	func _init(w, r, k: int) -> void:
		super(w, "bleu")
		roue = r; place = k
	func _ready() -> void:
		super()
		add_to_group("freineuses")
		mode = "roue"; t = 0.0
	func but() -> Vector3: return roue.roue.global_position + roue.global_basis * PLACES[place % PLACES.size()]
	func collee() -> bool: return mode == "colle"
	func _physics_process(dt: float) -> void:
		if mode in ["rode", "vu", "tourne", "vise", "fonce"] and t >= 0.0: mode = "roue"; t = 0.0
		if mode == "roue":
			var b := but() - global_position
			var plat := Vector3(b.x, 0, b.z)
			if plat.length() < 0.8:
				mode = "colle"; t = 0.0; elan = Vector3.ZERO; poussee = Vector3.ZERO; vy = 0.0
				Jeu.son("splotch", 1.3, 0.5)
				return
			var d := plat.normalized()
			var la := Vector2(global_position.x, global_position.z)
			_coince = _coince + dt if la.distance_to(_avant) < 1.2 * dt else maxf(0.0, _coince - 2.0 * dt)
			_avant = la
			if _coince > 0.35 and is_on_floor(): _coince = 0.0; vy = 8.5; global_position.y += 0.05
			_patine((d + d.cross(Vector3.UP) * 0.45 * sin(age * 3.0 + place)).normalized() * minf(9.0, 2.5 + 2.2 * plat.length()), 26.0, dt)
			if fmod(t, 0.08) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.05, Color("dff1ff"), 1, 1.5, 0.07, 0.4)
		elif mode == "colle":
			t += dt; age += dt
			var w: float = clampf(roue.vitesse / 20.0, 0.0, 1.0)
			global_position = global_position.lerp(but() - Vector3.UP * 0.35, 1.0 - exp(-14.0 * dt))
			var d: Vector3 = roue.roue.global_position - global_position
			cap = lerp_angle(cap, atan2(d.x, d.z), 1.0 - exp(-10.0 * dt)); rotation.y = cap
			corps.position = Vector3(sin(age * 61.0), sin(age * 53.0), 0) * 0.05 * w
			corps.scale = Vector3(1.12, 0.88 + 0.05 * sin(age * 9.0), 0.92)
			corps.rotation = Vector3(0.25, 0, 0.12 * sin(age * 23.0) * w)
			peau.vit(dt); peau.mine("humeur", -0.8)
			if fmod(t, 0.22) < dt and w > 0.2: Formes.particules(monde.lieu, global_position + d.normalized() * 0.4 + Vector3.UP * 0.4, Color("ffe6b0"), 2, 4.0, 0.06, 0.35); Jeu.son("frotte", randf_range(1.6, 1.9), 0.25)
			return
		super(dt)
	func recule(e: Vector3) -> void:                       # du rouge : ça la brûle, elle saute en arrière, et elle hésite
		poussee = e * 1.25; elan = Vector3.ZERO
		mode = "sonnee"; t = SONNEE - 1.5
	func sonne(d := Vector3.ZERO) -> void:
		if mode == "colle": d = (global_position - roue.global_position) * Vector3(1, 0, 1); d = d.normalized() * 10.0; vy = 5.0
		super(d)
		t = [0.0, 0.4, 0.55][Jeu.niveau()]                              # (celles-ci se remettent plus vite que les autres)
	func frappe(g: String, h) -> void:                      # accrochée, elle ne lâche que si l'on se tourne vers elle : un coup dans la roue ne suffit pas
		if mode == "colle" and g == "coup":
			var d: Vector3 = (global_position - h.global_position) * Vector3(1, 0, 1)
			if d.length() > 0.5 and h.avant().dot(d.normalized()) < 0.72: return
		super(g, h)
	func s_en_va() -> void:
		Formes.poussiere(monde.lieu, global_position)
		queue_free()
