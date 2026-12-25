class_name Objets
# La fabrique : d'une ligne du fichier de niveau à un objet du jeu.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"goutte": return Goutte.new(monde)
		"perle": return Perle.new(monde, o)
		"plume_perdue": return PlumePerdue.new(monde)
		"eclat": return Eclat.new(monde, o)
		"tache": return Tache.new(monde, o.get("encre", "violet"))
		"gomme": return Gomme.new(monde)
		"pantin": return Pantin.new(monde, o)
		"grenat": return Grenat.Homme.new(monde, {"qui": "grenat"}.merged(o))
		"duel":                                          # devant la forge froide, quand les trois soufflets marchent ; ensuite au bord du gouffre, pour qui veut rejouer
			if o.get("forge", false): return Duel.new(monde, o) if monde.histoire.soufflets() == 3 and not ObjetsQ.forge() else null
			return Duel.new(monde, o) if ObjetsQ.forge() and (Jeu.fait("fusain2") or Jeu.fait("fusain1") and Jeu.pigment("rouge")) else null
		"poursuite": return Poursuite.new(monde) if Jeu.fait("ombre_vue") and not Jeu.fait("fusain3") else null      # (il a tout vu ; et avant le violet)
		"fusain_ami": return Poursuite.Ami.new(monde)
		"fusain": return null if Jeu.fait("blanc_bourg") and not Jeu.fait("bourg_sauve") else Course.new(monde)
		"enfant": return Enfant.new(monde, o)
		"pot": return Pot.new(monde, o["couleur"])
		"pigment": return Pigment.new(monde, o)
		"porte": return Porte.new(monde, o)
		"passage": return Sas.new(monde, o) if o.has("dec") else Passage.new(monde, o)
		"engrenage": return Engrenage.new(monde, o)
		"roue": return Roue.new(monde, o)
		"cadre": return Cadre.new(monde, o)
		"chevalet": return Chevalet.new(o)
		"decor": return Decor.new(o)
		"miroir": return Miroir.new(monde, o)
		"caisse": return Caisse.new(monde)
		"arbre": return Decor.new({"nom": o["nom"] if o.has("nom") else ["arbre_a", "arbre_b"][absi(int(o["pos"][0] * 7.0 + o["pos"][2] * 3.0)) % 2], "taille": o["taille"], "solide": 0.34})
		"toile": return Toile.new(monde, o)
		"sortie": return Sortie.new(monde, o)
		"foret": return Foret.new(monde, o)
		"cascade": return Cascade.new(monde, o)
		"grand_portrait":
			var gp := GrandPortrait.new()
			gp.monde = monde; gp.o = o
			return gp
	var x := ObjetsC.creer(o, monde)
	if x == null: x = ObjetsV.creer(o, monde)
	if x == null: x = ObjetsB.creer(o, monde)
	if x == null: x = Habitants.creer(o, monde)
	if x == null: x = Reveils.creer(o, monde)
	if x == null: x = ObjetsK.creer(o, monde)
	if x == null: x = ObjetsP.creer(o, monde)
	if x == null: x = ObjetsT.creer(o, monde)
	if x == null: x = ObjetsM.creer(o, monde)
	if x == null: x = ObjetsL.creer(o, monde)
	if x == null: x = ObjetsS.creer(o, monde)
	if x == null: x = ObjetsO.creer(o, monde)
	if x == null: x = Eclairage.creer(o, monde)
	if x == null: x = Finale.creer(o, monde)
	if x == null: x = ObjetsR.creer(o, monde)
	if x == null: x = ObjetsH.creer(o, monde)
	if x == null: x = ObjetsU.creer(o, monde)
	if x == null: x = Compas.creer(o, monde)
	if x == null: x = ObjetsE.creer(o, monde)
	if x == null: x = ObjetsN.creer(o, monde)
	if x == null: x = Veille.creer(o, monde)
	if x == null: x = Observatoire.creer(o, monde)
	if x == null: x = ObjetsF.creer(o, monde)
	if x == null: x = Matin.creer(o, monde)
	if x == null: x = Port.creer(o, monde)
	if x == null: x = ObjetsG.creer(o, monde)
	if x == null: x = ObjetsD.creer(o, monde)
	if x == null: x = ObjetsQ.creer(o, monde)
	if x == null: x = ObjetsW.creer(o, monde)
	if x == null: x = Betes.creer(o, monde)
	if x == null: x = Stands.creer(o, monde)
	if x == null and o["genre"] not in Chantiers.GENRES: x = null
	elif x == null: return Chantiers.creer(o, monde)
	if x: return x
	push_warning("objet inconnu : %s" % o["genre"])
	return null

# ---------------------------------------------------------------- les gouttes de peinture
# Chaque goutte a une vraie couleur (Monde.colorer_gouttes), mais elle reste grise tant qu'Ocre ne connaît pas cette couleur.
class Goutte extends Node3D:
	const TEINTES := {"gris": Color("b3aca2"), "jaune": Color("f4b81f"), "bleu": Color("3f97e8"), "rouge": Color("ee4a34"), "vert": Color("5cb83c"), "orange": Color("f58a1f"), "violet": Color("9a5fd8")}
	static var forme: ArrayMesh
	static var mats := {}
	var monde
	var vraie := "gris"                # sa couleur
	var teinte := "gris"               # celle qu'on voit
	var repousse := false              # dans un coin repeint par un éclat, ou près de sa source, elle revient
	var combien := 3.0                 # ce qu'elle verse dans un bocal
	var perdue := 0.0                  # de la peinture qu'on vient de renverser : elle sèche au bout de quelques secondes
	var m: MeshInstance3D
	var dort := false                  # (elle est de l'autre côté du Reflet)
	var saute := Vector3.ZERO          # lancée par un ennemi ou une caisse
	var vole := false
	var age := 0.0
	func _init(w) -> void: monde = w
	static func prepare() -> void:
		if forme != null: return
		var p := []
		for i in 13:
			var a := PI * i / 12.0
			p.append(Vector2(0.2 * sin(a) * (1.0 - 0.45 * i / 12.0), -0.2 * cos(a) + 0.16 * pow(i / 12.0, 3)))
		forme = Formes.tour(p, 14)
		for k in TEINTES:
			mats[k] = Formes.matiere(TEINTES[k], 0.24)
			mats[k].set_shader_parameter("vivant", 1.0)
	func _ready() -> void:
		prepare()
		add_to_group("gouttes")
		m = Formes.pose(self, forme, mats[teinte])
		m.visibility_range_end = 75.0
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		age = randf() * 6.0
	func teinter(fete := false) -> void:       # on connaît sa couleur ? elle la montre
		var k: String = vraie if Jeu.couleurs_a_soi().has(vraie) else "gris"
		if k == teinte: return
		teinte = k
		m.material_override = mats[k]
		if fete and visible:
			if global_position.distance_to(monde.heros.global_position) < 40.0: Formes.particules(monde.lieu, global_position, TEINTES[k], 8, 3.5, 0.07, 0.5)
			m.scale = Vector3.ONE * 1.9
			create_tween().tween_property(m, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	func _process(dt: float) -> void:
		age += dt
		m.position.y = sin(age * 2.4) * 0.07
		m.rotation.y += dt * 2.0
	func _physics_process(dt: float) -> void:
		if vole:
			saute.y -= 24.0 * dt
			var a := global_position
			var b := a + saute * dt
			var h: Dictionary = monde.heros._rayon(a, b + Vector3.DOWN * 0.4)
			if h.is_empty(): global_position = b
			else:
				global_position = h.position + h.normal * 0.45
				if h.normal.y > 0.5 and saute.length() < 4.0: vole = false
				saute = saute.bounce(h.normal) * 0.5
			if global_position.y < monde.fond: queue_free()
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if dort: return
		if perdue > 0.0:
			perdue -= dt
			m.visible = perdue > 2.4 or fmod(perdue, 0.24) < 0.15
			if perdue <= 0.0:
				Formes.particules(get_parent(), global_position, TEINTES[teinte], 5, 1.6, 0.05, 0.3)
				queue_free()
				return
		if absf(d.y) < 1.25 and Vector2(d.x, d.z).length() < 0.85 and (not vole or saute.y < 2.0):
			var sert: bool = monde.goutte(teinte, combien, perdue <= 0.0)      # (elle se ramasse toujours, même quand on a déjà tout)
			Jeu.son("goutte", 1.0 + 0.02 * (monde.gouttes % 5), 1.0 if sert else 0.55)
			Formes.particules(get_parent(), global_position, TEINTES[teinte], 7, 3.5, 0.07, 0.4)
			if repousse and not vole: _dort()
			else: queue_free()
			return
		if not vole and Jeu.partie["achats"].has("aimant") and d.length() < 4.5 and monde.goutte_utile(teinte):      # le foulard aimanté les attire
			global_position += d.normalized() * dt * (11.0 - 2.0 * d.length())
	func _dort() -> void:                      # la zone est vivante : une autre pousse à la même place
		var p := position
		set_physics_process(false)
		visible = false
		await get_tree().create_timer(30.0).timeout
		position = p
		visible = true
		m.scale = Vector3.ONE * 0.05
		create_tween().tween_property(m, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		set_physics_process(true)

# des gouttes qui jaillissent (une caisse, un ennemi) : de la peinture qui sert, et une fois de temps en temps une goutte mélangée, qui soigne
static func jeter_gouttes(monde, p: Vector3, n: int, k := "") -> void:
	var miens: Array = Jeu.pots_a_soi()
	var mel: Array = Jeu.couleurs_a_soi().filter(func(q): return Jeu.RECETTES.has(q))
	for i in n:
		var c: String = k
		if k == "": c = mel.pick_random() if not mel.is_empty() and randf() < 0.10 else miens.pick_random() if not miens.is_empty() else Jeu.POTS.pick_random()
		_lancer(monde, p, c, TAU * i / n + randf() * 0.5, 2.4)
static func _lancer(monde, p: Vector3, c: String, a: float, loin: float) -> Goutte:
	var g := Goutte.new(monde)
	g.vole = true
	g.vraie = c
	g.saute = Vector3(cos(a) * loin, 7.5, sin(a) * loin)
	g.position = p
	monde.lieu.add_child(g)
	g.teinter()
	return g
# ce qu'un choc a renversé : la même couleur, la même quantité, quelques secondes pour tout reprendre
const PERDUE := 8.0
static func renverser(monde, p: Vector3, c: String, q: float) -> void:
	var n := clampi(ceili(q / 2.0), 1, 6)
	for i in n:
		var g := _lancer(monde, p, c, TAU * i / n + randf() * 0.4, 3.2)
		g.combien = q / n
		g.perdue = PERDUE * Jeu.large()
		g.scale = Vector3.ONE * clampf(pow(g.combien / 3.0, 0.34), 0.6, 1.1)

# une goutte mélangée qui se sépare : deux filets de peinture partent vers les pots
class Separee extends Node3D:
	var monde
	var c: Color
	var t := 0.0
	var cote := 1.0
	var m: MeshInstance3D
	func _init(w, k: String, s: float) -> void:
		monde = w
		c = Goutte.TEINTES[k]
		cote = s
	func _ready() -> void:
		var mat := Formes.matiere(c, 0.5)
		mat.set_shader_parameter("vivant", 1.0)
		m = Formes.pose(self, Formes.boule(0.13, 10), mat)
	func _process(dt: float) -> void:
		t += dt / 0.55
		var a: float = t * 5.0 * cote
		var r := 0.95 * sin(PI * clampf(t, 0.0, 1.0))
		global_position = monde.heros.global_position + Vector3(cos(a) * r * cote, 0.8 + 1.1 * t, sin(a) * r)
		m.scale = Vector3.ONE * (1.2 - 0.7 * t)
		if t >= 1.0: Formes.particules(monde.lieu, global_position, c, 5, 2.0, 0.05, 0.3); queue_free()

# ---------------------------------------------------------------- la plume perdue : une plume de papier qui flotte. Attrapée en l'air, elle donne un saut de plus, une fois
class PlumePerdue extends Node3D:
	const REVIENT := 4.0
	var monde
	var c: Corps
	var age := randf() * 6.0
	var loin := 0.0                          # le temps qu'il lui reste avant de revenir
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("plumes_perdues")
		c = Corps.new("plume_perdue", true)
		c.scale = Vector3.ONE * 1.25
		add_child(c)
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func _process(dt: float) -> void:
		age += dt
		c.position = Vector3(0.10 * sin(age * 1.1), 0.12 * sin(age * 1.9), 0)
		c.rotation = Vector3(0.18 * sin(age * 1.3), age * 0.9, 0.42 + 0.22 * sin(age * 1.7))
		if fmod(age, 0.7) < dt and loin <= 0.0 and global_position.distance_to(monde.heros.global_position) < 26.0: Formes.particules(monde.lieu, global_position + Vector3.DOWN * 0.3, Color("fffaf0"), 1, 0.5, 0.05, 1.0)
	func _physics_process(dt: float) -> void:
		if loin > 0.0:
			loin -= dt
			if loin <= 0.0:
				c.visible = true
				c.scale = Vector3.ONE * 0.05
				create_tween().tween_property(c, "scale", Vector3.ONE * 1.25, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			return
		var h: Heros = monde.heros
		if h.etat != Heros.E.AIR or h.plume_perdue or (h.global_position + Vector3.UP * 0.7).distance_to(global_position) > 1.35: return
		h.plume_perdue = true
		loin = REVIENT
		c.visible = false
		Jeu.son("feuille", 1.3, 0.8)
		Formes.particules(monde.lieu, global_position, Color("fffaf0"), 12, 3.0, 0.09, 0.7)
		if not Jeu.fait("vu_plume_perdue"):
			Jeu.faire("vu_plume_perdue")
			Jeu.message.emit("Une plume perdue ! %s, encore : un saut de plus, une seule fois." % Jeu.touche("saut"), 4.5)

# ---------------------------------------------------------------- les perles : l'argent. Uniques, et invisibles tant qu'on ne connaît pas leur couleur
class Perle extends Node3D:
	static var mats := {}
	static var or_: ShaderMaterial
	static var anneau: TorusMesh
	var monde
	var id := 0
	var couleur := "jaune"
	var m: Node3D
	var r: MeshInstance3D
	var dort := false
	var chez := ""                       # le lieu, ou la région, où elle compte
	var apres := ""                      # elle attend qu'une chose soit faite (la corbeille du plateau)
	var dessous := false                 # cachée sous une chose : on la trouve en la couchant dans son ombre (ombres.gd)
	var age := randf() * 6.0
	var _pas := 0.0
	func _init(w, o: Dictionary) -> void:
		monde = w
		id = int(o["id"])
		chez = w.chez(o)
		dessous = o.get("dessous", false)
		apres = o.get("apres", "")
		couleur = o["couleur"]
	func _ready() -> void:
		if prise(): queue_free(); return
		if mats.is_empty():
			for k in Jeu.ROUE:
				mats[k] = Formes.matiere(Goutte.TEINTES[k].lightened(0.12), 0.34)
				mats[k].set_shader_parameter("vivant", 1.0)
				mats[k].set_shader_parameter("brillant", 1.0)
			or_ = Formes.matiere(Color("ffe08a"), 0.4)
			or_.set_shader_parameter("vivant", 1.0)
			anneau = TorusMesh.new()
			anneau.inner_radius = 0.38
			anneau.outer_radius = 0.44
			anneau.rings = 28
			anneau.ring_segments = 8
		add_to_group("perles_ici")
		m = Formes.noeud(self)
		Formes.pose(m, Formes.boule(0.27, 20), mats[couleur])
		r = Formes.pose(m, anneau, or_)
		for x in m.get_children():
			x.visibility_range_end = 90.0
			x.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		montre()
	func prise() -> bool: return Jeu.partie["perles"].get(chez, []).has(id)
	func montre(fete := false) -> void:
		var v: bool = Jeu.a_couleur(couleur) and (not dessous or Jeu.a_couleur("violet")) and (apres == "" or Jeu.fait(apres))
		if fete and v and not visible and not dessous:
			Formes.particules(monde.lieu, global_position, Goutte.TEINTES[couleur], 16, 5.0, 0.09, 0.8)
			m.scale = Vector3.ONE * 0.05
			create_tween().tween_property(m, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		visible = v
		if v: add_to_group("perles")
		set_process(v)
		set_physics_process(v)
	func _process(dt: float) -> void:
		age += dt
		m.position.y = 0.09 * sin(age * 2.0)
		r.rotation = Vector3(0.5 + 0.35 * sin(age * 0.9), age * 1.7, 0.3)
	func _physics_process(dt: float) -> void:
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if dort: return
		if absf(d.y) < 1.3 and Vector2(d.x, d.z).length() < 1.0:
			Formes.particules(get_parent(), global_position, Goutte.TEINTES[couleur], 16, 5.0, 0.09, 0.7)
			Formes.particules(get_parent(), global_position, Color("fff3c8"), 8, 3.5, 0.06, 0.7)
			monde.perle(self)
			queue_free()
		elif Jeu.partie["achats"].has("grelot") and d.length() < 16.0:       # le grelot tinte de plus en plus vite
			_pas -= dt
			if _pas <= 0.0:
				_pas = 0.35 + d.length() * 0.13
				Jeu.son("grelot", 1.25 - 0.02 * d.length(), 0.55 - 0.025 * d.length())

# ---------------------------------------------------------------- les éclats de couleur
class Eclat extends Node3D:
	var monde
	var id: int
	var titre: String
	var chez := ""
	var condition: String
	var rang := 0
	var actif := true
	var dort := false
	var m: Node3D
	var mat: ShaderMaterial
	var age := 0.0
	var lumiere: OmniLight3D
	func _init(w, o: Dictionary) -> void:
		monde = w
		id = int(o["id"])
		chez = w.chez(o)
		titre = o["nom"]
		condition = o.get("condition", "")
		rang = int(o.get("rang", 0))
	func _ready() -> void:
		add_to_group("eclats")
		m = Formes.noeud(self)
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/eclat.gdshader")
		var deja: bool = Jeu.a("eclats", chez, id)
		mat.set_shader_parameter("pris", 1.0 if deja else 0.0)
		var trait_ := Formes.matiere(Color.WHITE).next_pass
		mat.next_pass = trait_
		# un cristal : un grand éclat et des petits autour
		var grand := Formes.tour([Vector2(0.0, -0.62), Vector2(0.34, 0.02), Vector2(0.22, 0.3), Vector2(0.0, 0.66)], 6)
		Formes.pose(m, grand, mat)
		for i in 4:
			var a := TAU * i / 4.0
			Formes.pose(m, grand, mat, Vector3(cos(a) * 0.55, -0.12 + 0.12 * (i % 2), sin(a) * 0.55), Vector3.ONE * 0.36, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4))
		lumiere = OmniLight3D.new()
		lumiere.light_color = Color(1.0, 0.85, 0.6)
		lumiere.light_energy = 0.0 if deja else 1.6
		lumiere.omni_range = 5.0
		add_child(lumiere)
		if condition != "" or not Jeu.pigment("jaune"):
			actif = false
			visible = false
	func pret() -> bool: return Jeu.pigment("jaune") and (condition == "" or monde.condition(condition, chez))      # (avant la première couleur, on n'en voit aucun)
	func apparait() -> void:
		actif = true
		visible = true
		if condition == "" or Jeu.a("eclats", chez, id): return          # il est là, sans se faire annoncer
		Jeu.son("miroir")
		Formes.particules(monde.lieu, global_position, Color("f2c233"), 24, 7.0)
		m.scale = Vector3.ONE * 0.01
		create_tween().tween_property(m, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Jeu.message.emit("Un éclat est apparu !", 2.0)
	func _physics_process(dt: float) -> void:
		age += dt
		m.rotation.y += dt * 1.6
		m.position.y = sin(age * 1.8) * 0.12
		if not actif:
			if pret() and not monde.occupe and not monde.histoire.scene: apparait()
			return
		if dort: return
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if absf(d.y) < 1.4 and Vector2(d.x, d.z).length() < 1.15 and not monde.occupe and monde.heros.etat != Heros.E.FIGE:
			if Jeu.a("eclats", chez, id):                         # déjà trouvé : il rend la forme, sans interrompre le jeu
				Formes.particules(monde.lieu, global_position, Color("fffaf0"), 14, 5.0)
				Jeu.son("goutte", 0.8)
				monde.heros.remplir()
				queue_free()
				return
			Formes.particules(monde.lieu, global_position, Color("f2c233"), 20, 7.0)
			Formes.particules(monde.lieu, global_position, Color("1f8a8c"), 20, 6.0)
			Formes.particules(monde.lieu, global_position, Color("d8402b"), 20, 5.0)
			monde.eclat_pris(self, id, titre, rang)
			queue_free()

# ---------------------------------------------------------------- la tache d'encre : elle rôde, bondit, éclate en couleur
class Tache extends CharacterBody3D:
	const COULEURS := {"violet": Color("9a6ae0"), "orange": Color("f58a2a"), "rouge": Color("ec4a34"), "vert": Color("5fbf4a"), "bleu": Color("3fa0ea"), "jaune": Color("ffc928")}
	const TREMBLE := 0.9               # touchée par sa couleur contraire, elle tremble, puis elle éclate de lumière
	const SONNEE := 3.5
	const MECHE := 0.85                # une orange : tout près de nous, elle gonfle et grésille...
	const SOUFFLE := 2.5               # ... elle éclate en étincelles, à cette distance...
	const ESSOUFFLEE := 3.2            # ... puis elle reprend son souffle : c'est là qu'on la peint
	const CHARGE := 10.0               # une rouge : elle gratte le sol, puis elle fonce tout droit en laissant des braises
	const BOND := 12.5                 # une verte : elle avance par bonds ; son ombre montre où elle retombe
	const PATINE := 12.0               # une bleue : elle patine, trop vite pour qu'on la rattrape
	const EBLOUIT := 7.5               # une jaune : de face et de près, on n'y voit plus rien
	const SUITE := {"rouge": "gratte", "vert": "bond", "bleu": "tourne", "jaune": "guette"}      # (après nous avoir vus ; les autres courent)
	const LIBRE := ["charge", "bond", "vise", "fonce", "flash"]                                  # (là, elle ne regarde plus où elle met les pieds)
	const CONSEIL := {"rouge": "Une tache rouge ! Elle gratte le sol, puis elle charge tout droit. Plante du vert sur son chemin.",
		"vert": "Une tache verte ! Elle saute par-dessus les traits. Son ombre montre où elle retombe : peins-y du rouge.",
		"bleu": "Une tache bleue ! Bien trop rapide pour toi. Une étincelle orange, de loin, ou une flaque sur sa route.",
		"jaune": "Une tache jaune ! Quand elle gonfle, elle va t'éblouir : passe derrière elle, et peins son ombre en violet."}
	var monde
	var encre := "violet"
	var rayon := 0.5
	var gros := 1.0                    # la grosse du clocher : à la première lumière, elle rapetisse ; à la deuxième, elle est guérie
	var _forme: CollisionShape3D
	var corps: Node3D
	var peau: Corps
	var etoiles: Node3D
	var depart := Vector3.ZERO
	var cap := 0.0
	var vy := 0.0
	var age := randf() * 5.0
	var mode := "rode"
	var t := 0.0
	var poussee := Vector3.ZERO
	var _barree := 0.0                 # devant un trait qu'elle n'ose pas franchir
	var _cote := 1.0
	var sage := false                  # une scène : elle reste où elle est
	var sol: Sol
	var detour: Detour
	var elan := Vector3.ZERO           # la vitesse d'une bleue ; celle du bond d'une verte
	var cible: Node3D                  # le rond sombre là où une verte va retomber ; l'ombre d'une jaune, étirée derrière elle
	var braises: Encres.Braises
	var _pause := 0.0
	var _sens := 1.0
	var _feu := 0.0
	var _tasse := 1.0
	var _bruit := Vector3.ZERO         # elle a entendu quelque chose par là
	var _curieuse := 0.0
	signal guerie
	func _init(w, k := "violet") -> void: monde = w; encre = k
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("taches")
		add_to_group("ennemis")
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.3
		_forme = CollisionShape3D.new()
		_forme.shape = SphereShape3D.new()
		add_child(_forme)
		depart = global_position
		cap = randf() * TAU
		corps = Formes.noeud(self)
		peau = Corps.new("tache", true)
		corps.add_child(peau)
		if encre != "violet": peau.encrer(COULEURS[encre])
		sol = Sol.new(self, monde, [encre, contraire(), "jaune"] + (["rouge"] if encre == "orange" else []))
		detour = Detour.new(self, monde)
		if encre in ["vert", "jaune"]:
			cible = Encres.rond_sombre(0.62 if encre == "vert" else 0.5)
			cible.top_level = true; cible.visible = false
			add_child(cible)
		etoiles = Objets.etourdi(self, 1.25)
		taille(gros)
		teindre()
	func taille(g: float) -> void:
		gros = g
		rayon = 0.5 * g
		if detour: detour.large = rayon
		_forme.shape.radius = 0.42 * g; _forme.position.y = 0.42 * g + 0.01
		peau.scale = Vector3.ONE * 0.98 * g
		etoiles.position.y = 1.25 * g
	func teindre(fete := false) -> void:      # son encre ne se voit que le jour où l'on a de quoi la battre
		var su := Jeu.a_couleur(contraire())
		peau.regle("vivant", 2.0 if su else -1.0)
		if fete and su: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, COULEURS[encre], 14, 4.0, 0.09, 0.6, true)
	func contraire() -> String: return Jeu.CONTRAIRES[encre]
	func _touchee(p := global_position, r := 0.28 * gros) -> bool:           # du frais, de la couleur contraire, sous elle
		for q in [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
			if monde.trace.fraiche(p + q) == contraire(): return true
		if encre == "jaune" and p == global_position:                   # son ombre s'étire derrière elle : c'est là qu'on peint
			for e in [0.8, 1.3, 1.8]: if monde.trace.fraiche(p - Vector3(sin(cap), 0, cos(cap)) * e) == "violet": return true
		return false
	func _barre(a: float, d := 0.95 * lerpf(1.0, gros, 0.7)) -> bool:      # y a-t-il, de ce côté, un trait qu'elle ne franchit pas ?
		var av := Vector3(sin(a), 0, cos(a))
		return monde.trace.fraiche(global_position + av * d) == contraire() or _touchee(global_position + av * 0.35 * gros, 0.42 * gros)
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		t += dt
		age += dt
		var vit := 1.3
		var peur := 0.0
		if mode in ["vu", "court"] and monde.parle():      # on se parle : elle s'écarte un peu, et elle attend
			mode = "rode"; t = 1.0
			if plat.length() < 5.0: cap = atan2(-plat.x, -plat.z)
		if mode != "touchee" and is_on_floor() and _touchee():
			_prise()
		if mode != "touchee" and Engine.get_physics_frames() % 4 == get_instance_id() % 4 and _se_battent(): return
		match mode:
			"touchee":
				vit = 0.0
				if t >= TREMBLE: guerit(); return
			"sonnee":
				vit = 0.0
				if t > SONNEE: mode = "rode"; t = 0.0; vy = 5.0
			"meche":
				vit = 0.0
				if t >= MECHE: _etincelles()
			"essoufflee":
				vit = 0.0
				if t > ESSOUFFLEE: mode = "rode"; t = 0.0; vy = 4.0; Jeu.son("feu", 1.6, 0.25)
			"rode" when sage:
				vit = 0.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 2.0 * dt)
			"rode":
				if t > 2.5:
					t = 0.0
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 5.0 else randf() * TAU
				_curieuse = maxf(0.0, _curieuse - dt)
				if _curieuse > 0.0:                       # un bruit par là : elle va voir
					var r := _bruit - global_position
					cap = rotate_toward(cap, atan2(r.x, r.z), 7.0 * dt); vit = 3.2; t = 0.0
					if Vector2(r.x, r.z).length() < 1.3: _curieuse = 0.0
				if encre == "vert": vit = _petits_bonds(dt)
				elif encre == "bleu": vit = 0.0; cap += 0.9 * sin(age * 0.8) * dt; _patine(Vector3(sin(cap), 0, cos(cap)) * 4.2, 9.0, dt)
				if plat.length() < {"bleu": 11.0, "jaune": 10.0, "rouge": 10.0}.get(encre, 8.5) and absf(d.y) < 3.0 and h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue():
					mode = "vu"
					t = 0.0
					vy = 6.0
					Jeu.son("menu", 0.6, 0.6)
			"vu":
				vit = 0.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 9.0 * dt)
				if t > 0.55:
					mode = SUITE.get(encre, "court"); t = 0.0
					if CONSEIL.has(encre) and Jeu.a_couleur(contraire()) and not Jeu.fait("vu_" + encre): Jeu.faire("vu_" + encre); Jeu.message.emit(CONSEIL[encre], 5.5)
			"court":
				vit = 5.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 2.4 * dt)
				if plat.length() > 13.0 or absf(d.y) > 6.0 or h.etat == Heros.E.OMBRE or global_position.distance_to(depart) > 22.0:
					mode = "rode"
					t = 0.0
				elif encre == "orange" and plat.length() < 2.1 and absf(d.y) < 1.8: mode = "meche"; t = 0.0; Jeu.son("gresille", 1.0, 0.6)
			_: vit = _a_sa_facon(dt, h, d, plat)
		# devant un trait de lumière, elle longe, elle cherche un passage ; s'il n'y en a pas, elle trépigne
		_barree = maxf(0.0, _barree - dt)
		if vit > 0.0 and mode not in LIBRE and _barre(cap):
			peur = 1.0
			if _barree <= 0.0: _cote = 1.0 if randf() < 0.5 else -1.0; Jeu.son("menu", 0.45, 0.35)
			_barree = 0.6
			var libre := false
			for i in range(1, 9):
				var e := 0.38 * i * _cote
				if not _barre(cap + e): cap += e; libre = true; break
				if not _barre(cap - e): cap -= e; _cote = -_cote; libre = true; break
			vit = vit * 0.55 if libre else 0.0
			if not libre and mode == "court": cap = atan2(plat.x, plat.z)
		var av := Vector3(sin(cap), 0, cos(cap))
		if is_on_floor() and h._rayon(global_position + av * 0.9 + Vector3.UP * 0.5, global_position + av * 0.9 + Vector3.DOWN * 1.4).is_empty():
			vit = 0.0                       # pas de saut dans le vide
			if mode == "rode": cap += 2.5 * dt
			elif mode == "charge": _freine()
			if encre == "bleu" and elan.dot(av) > 0.0: elan = -elan * 0.5; _sens = -_sens
		poussee = poussee.move_toward(Vector3.ZERO, 20.0 * dt)
		vy = maxf(vy - 26.0 * dt, -25.0)
		if encre == "vert" and is_on_floor() and vy <= 0.0 or encre == "bleu" and mode in ["touchee", "sonnee", "vu"]: elan = elan.move_toward(Vector3.ZERO, 60.0 * dt)
		velocity = av * vit * Jeu.allure() + elan * (Jeu.allure() if encre == "bleu" else 1.0) + poussee + Vector3(0, vy, 0)
		if mode not in ["touchee", "sonnee"] or sol.glisse > 0.0:
			velocity = sol.pas(dt, velocity)
			if sol.glisse > 0.0: cap = atan2(sol.dir.x, sol.dir.z); elan = Vector3.ZERO
			elif vit > 0.0 and mode not in LIBRE and poussee == Vector3.ZERO:                  # un poteau devant elle : elle passe à côté (mais pas sur un trait qui l'arrête)
				var w := detour.pas(dt, velocity)
				if w == velocity or not _barre(atan2(w.x, w.z)): velocity = w
		if process_mode == PROCESS_MODE_DISABLED: return      # (du violet : un monstre des ombres a pris sa place)
		move_and_slide()
		if is_on_floor(): vy = maxf(vy, -1.0) if vy < 0 else vy
		if mode == "charge" and is_on_wall() and get_wall_normal().dot(av) < -0.45: _s_assomme(av)
		if encre == "bleu" and is_on_wall() and elan.dot(get_wall_normal()) < 0.0: elan = elan.bounce(get_wall_normal()) * 0.7; elan.y = 0.0; _sens = -_sens
		rotation.y = cap
		var o := sin(age * (11.0 if mode in ["court", "tourne", "guette"] else 5.0))
		corps.scale = Vector3(1.0 - 0.07 * o, 1.0 + 0.10 * o, 1.0 - 0.07 * o)
		corps.rotation.x = 0.16 if mode in ["court", "charge", "fonce"] else 0.0
		corps.position = Vector3.ZERO
		if mode == "touchee":                # elle gonfle, elle tremble, la lumière passe au travers
			var k := t / TREMBLE
			corps.position = Vector3(sin(t * 71.0), 0, cos(t * 83.0)) * 0.05 * (0.5 + k)
			corps.scale = Vector3.ONE * (1.0 + 0.28 * k * k + 0.05 * sin(t * 40.0))
			peau.regle("lueur", 1.6 * k)
			peau.regle("clignote", 0.55 * k * (0.5 + 0.5 * sin(t * (14.0 + 26.0 * k))))
		elif mode == "sonnee":
			corps.scale = Vector3(1.22, 0.66 + 0.05 * sin(age * 6.0), 1.22)
		elif mode == "meche":                # elle gonfle, de plus en plus vite
			var k := t / MECHE
			corps.scale = Vector3.ONE * (1.0 + 0.42 * k * k + 0.05 * sin(t * 45.0))
			corps.position.x = 0.03 * sin(t * 90.0)
			peau.regle("lueur", 0.9 * k * k)
			if fmod(t, 0.09) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * (0.9 + 0.4 * k), Color("ffb24a"), 2, 2.5, 0.06, 0.4)
		elif mode == "essoufflee":           # toute petite, toute grise : elle souffle
			var k := 1.0 - smoothstep(ESSOUFFLEE - 0.7, ESSOUFFLEE, t)
			corps.scale = Vector3.ONE * (1.0 - 0.34 * k) * Vector3(1.0 + 0.05 * sin(t * 9.0), 1.0 - 0.09 * sin(t * 9.0), 1.0 + 0.05 * sin(t * 9.0))
			peau.regle("lueur", 0.0)
			if fmod(t, 0.5) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.8, Color("b9b2ab"), 2, 0.7, 0.09, 0.8)
		elif peur > 0.0: corps.position.x = sin(age * 38.0) * 0.03
		if SUITE.has(encre): _formes(dt)
		etoiles.visible = mode == "sonnee"
		etoiles.rotation.y += 4.0 * dt
		peau.vit(dt)
		peau.mine("humeur", -1.0 if mode in ["touchee", "sonnee", "essoufflee"] or _barree > 0.0 else {"rode": 0.1, "vu": -0.8, "freine": -0.6, "eteinte": -0.5}.get(mode, 1.0))
		peau.os["pointe"].rotation = Vector3(0.35 * sin(age * 6.0), 0, 0.3 * sin(age * 4.3))
		peau.os["haut"].rotation = Vector3(0, 0, 0.10 * sin(age * 5.0 + 1.0))
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.3:
			if encre == "orange" and Jeu.a_couleur("bleu") and global_position.y > monde.fond: Jeu.son("feu", 1.8, 0.4); guerit(); return      # l'eau éteint une orange
			_part(false)
			return
		# la rencontre
		if plat.length() < 0.95 + 0.5 * (gros - 1.0) and d.y < 1.15 * gros and d.y > -1.3 and h.etat not in [Heros.E.FIGE, Heros.E.CORNICHE, Heros.E.OMBRE]:
			if h.vy < -0.5 and d.y > 0.35 * gros and h.etat == Heros.E.AIR:
				h.rebond()
				sonne()
			elif mode in ["touchee", "sonnee", "meche", "essoufflee", "freine", "eteinte"]: pass
			elif h.blesser(global_position):
				poussee = -plat.normalized() * 6.0
				mode = "rode"
				t = 0.0
	func _prise() -> void:                       # sa couleur contraire, toute fraîche : elle tremble. Une rouge, sur du vert, s'envole
		mode = "touchee"; t = 0.0
		elan = Vector3.ZERO
		if cible: cible.visible = false
		Jeu.son("miroir", 1.5, 0.5)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, COULEURS[contraire()], 10, 3.0, 0.08, 0.5)
		if encre == "rouge" and gros < 1.2:
			vy = 15.5
			Jeu.son("boing", 0.85)
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.2, COULEURS["vert"], 18, 6.0, 0.12)
	func _se_battent() -> bool:                  # deux encres contraires qui se rentrent dedans se battent l'une l'autre
		if sage or has_meta("lecon") or not Jeu.a_couleur(contraire()): return false
		for x in get_tree().get_nodes_in_group("taches"):
			if x == self or x.encre != contraire() or x.sage or x.mode == "touchee" or x.process_mode == PROCESS_MODE_DISABLED: continue
			if x.global_position.distance_to(global_position) > 0.55 * (gros + x.gros) + 0.12: continue
			var m: Vector3 = (global_position + x.global_position) * 0.5
			Lueur.sur(monde, m, Color("fff2c8"), 4.5)
			Jeu.son("eclat", 0.8)
			if not Jeu.fait("vu_contraires"): Jeu.faire("vu_contraires"); Jeu.message.emit("Deux couleurs contraires : elles se sont battues l'une l'autre !", 4.0)
			x.guerit(); guerit()
			return true
		return false
	func entend(p: Vector3) -> void:             # (Encres.bruit)
		if mode != "rode" or sage or encre == "": return
		_bruit = p; _curieuse = 4.0
		if is_on_floor(): vy = 4.0
	# --- ce que le sol lui fait (Sol)
	func expulse(e: Vector3) -> void:            # le bout du trait bleu : elle s'envole, et elle voit des étoiles
		poussee = e * 0.9; mode = "sonnee"; t = SONNEE - 1.9
		if cible: cible.visible = false
	func recule(e: Vector3) -> void:
		poussee = e; elan = Vector3.ZERO
		if cible: cible.visible = false
		if mode != "sonnee": mode = "vu"; t = -0.35
	func bondit() -> void:
		if cible: cible.visible = false
	func revenu() -> void:                       # du jaune : ce n'est plus un monstre des ombres. Elle cligne des yeux
		mode = "sonnee"; t = SONNEE - 1.4; elan = Vector3.ZERO; poussee = Vector3.ZERO; vy = 4.0
	# --- la rouge, la verte, la bleue et la jaune : chacune sa façon d'attaquer
	func _loin_de_nous(h, d: Vector3, plat: Vector3) -> bool:
		if plat.length() > 15.0 or absf(d.y) > 6.0 or h.etat == Heros.E.OMBRE or monde.parle() or global_position.distance_to(depart) > 24.0:
			mode = "rode"; t = 0.0
			if cible: cible.visible = false
			return true
		return false
	func _freine() -> void:
		mode = "freine"; t = 0.0
		if braises: braises.fini = true; braises = null
	func _s_assomme(av: Vector3) -> void:        # une rouge en plein dans un mur
		_freine()
		Jeu.son("coince", 0.9)
		if monde.heros.global_position.distance_to(global_position) < 16.0: monde.cam.secoue(0.14)
		sonne(-av * 4.0)
	func _a_sa_facon(dt: float, h, d: Vector3, plat: Vector3) -> float:
		var vers := atan2(plat.x, plat.z)
		match mode:
			"gratte":                                # elle gratte le sol : on voit d'où elle va partir
				if t < 0.6: cap = rotate_toward(cap, vers, 8.0 * dt)
				if fmod(t, 0.17) < dt:
					Jeu.son("frotte", randf_range(1.2, 1.4), 0.45)
					Formes.particules(monde.lieu, global_position - Vector3(sin(cap), 0, cos(cap)) * 0.45 + Vector3.UP * 0.1, Jeu.connue(Color("ff9a4a")), 4, 2.6, 0.08, 0.4)
				if t > 0.95:
					if _loin_de_nous(h, d, plat): return 0.0
					mode = "charge"; t = 0.0; _feu = 0.0
					Jeu.son("feu", 0.9, 0.6)
					braises = Encres.Braises.new(monde); monde.lieu.add_child(braises)
			"charge":
				if t < 0.35: cap = rotate_toward(cap, vers, 0.7 * dt)
				_feu += CHARGE * dt
				if _feu > 0.62 and is_on_floor(): _feu = 0.0; braises.pose(global_position)
				if t > 1.35 or monde.parle(): _freine(); return 0.0
				return CHARGE * smoothstep(0.0, 0.16, t)
			"freine":                                # elle a tout donné : elle souffle
				if t > 1.5: mode = "rode"; t = 0.0
				return 3.0 * (1.0 - smoothstep(0.0, 0.3, t))
			"bond":
				if not is_on_floor():
					cap = rotate_toward(cap, atan2(elan.x, elan.z), 9.0 * dt) if elan.length() > 0.2 else cap
					_pause = 0.0
					return 0.0
				if _pause == 0.0 and cible.visible:      # elle vient de retomber
					cible.visible = false
					Jeu.son("splotch", 0.8, 0.4)
					Formes.particules(monde.lieu, global_position + Vector3.UP * 0.1, COULEURS[encre] if Jeu.a_couleur("rouge") else Color("8f8a86"), 8, 4.0, 0.10, 0.4)
				if _loin_de_nous(h, d, plat): return 0.0
				_pause += dt
				cap = rotate_toward(cap, vers, 10.0 * dt)
				if _pause > 0.5: _bondit_vers(h.global_position + Vector3(h.velocity.x, 0, h.velocity.z) * 0.35, 6.5, BOND)
			"tourne":                                # elle patine autour de nous
				if _loin_de_nous(h, d, plat): return 0.0
				var n := plat.normalized()
				var but := n.cross(Vector3.UP) * _sens * 8.0 + n * (plat.length() - 5.2) * 3.0
				if _barre(atan2(elan.x, elan.z), 1.2): elan = -elan * 0.6; _sens = -_sens
				else: _patine(but, 26.0, dt)
				if t > 1.9 and plat.length() < 8.0 and is_on_floor(): mode = "vise"; t = 0.0; Jeu.son("frotte", 1.8, 0.5)
			"vise":
				elan = elan.move_toward(Vector3.ZERO, 24.0 * dt)
				cap = rotate_toward(cap, vers, 12.0 * dt)
				if t > 0.5:
					mode = "fonce"; t = 0.0
					elan = Vector3(sin(cap), 0, cos(cap)) * PATINE
					Jeu.son("elan", 1.4, 0.6)
			"fonce":
				if fmod(t, 0.06) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.05, Color("dff1ff"), 2, 1.5, 0.07, 0.4)
				if t > 0.85: mode = "tourne"; t = randf() * 0.7; _sens = 1.0 if randf() < 0.5 else -1.0
			"guette":                                # elle s'approche, bien en face, et elle s'allume
				if _loin_de_nous(h, d, plat): return 0.0
				cap = rotate_toward(cap, vers, 2.2 * dt)
				if plat.length() < 6.2 and t > 0.9 and absf(angle_difference(cap, vers)) < 0.5: mode = "flash"; t = 0.0; Jeu.son("lampe_souffle", 1.6, 0.6)
				return 2.8 if plat.length() > 4.2 else 0.0
			"flash":
				cap = rotate_toward(cap, vers, 0.7 * dt)
				if t > 1.05: _eblouit(h, d, plat); mode = "eteinte"; t = 0.0
			"eteinte":                               # toute pâle, elle ne bouge plus : c'est là qu'on passe derrière
				if t > 2.8: mode = "guette"; t = 0.0
		return 0.0
	func _patine(but: Vector3, force: float, dt: float) -> void:
		elan = elan.move_toward(but, force * dt)
		if elan.length() > 0.5: cap = rotate_toward(cap, atan2(elan.x, elan.z), 9.0 * dt)
	func _petits_bonds(dt: float) -> float:
		if is_on_floor():
			_pause += dt
			if cible.visible: cible.visible = false
			if _pause > (0.35 if _curieuse > 0.0 else 0.8): _bondit_vers(global_position + Vector3(sin(cap), 0, cos(cap)) * 1.9, 3.0, 7.5, false)
		else: _pause = 0.0
		return 0.0
	func _bondit_vers(p: Vector3, loin: float, force: float, montre := true) -> void:
		var e := p - global_position
		var saut := Vector3(e.x, 0, e.z).limit_length(loin)
		var r := {}
		for i in 6:                                  # jamais dans le vide, ni dans l'eau
			r = monde.heros._rayon(global_position + saut + Vector3.UP * 2.2, global_position + saut + Vector3.DOWN * 3.0)
			if not r.is_empty() and monde.eau_a(r.position) < r.position.y + 0.1 and r.normal.y > 0.6: break
			saut *= 0.66; r = {}
		_pause = 0.0
		if r.is_empty(): saut = Vector3.ZERO; r = {"position": global_position, "normal": Vector3.UP}
		vy = force
		var dy: float = r.position.y - global_position.y
		elan = saut / ((vy + sqrt(maxf(1.0, vy * vy - 2.0 * 26.0 * dy))) / 26.0)
		Jeu.son("boing", 1.5 if montre else 1.9, 0.5 if montre else 0.15)
		if montre:
			cible.global_position = r.position + r.normal * 0.03
			cible.quaternion = Quaternion(Vector3.UP, r.normal)
			cible.visible = true
	func _eblouit(h, d: Vector3, plat: Vector3) -> void:
		var p := global_position + Vector3.UP * 0.7
		Lueur.sur(monde, global_position, COULEURS["jaune"], 5.0)
		Jeu.son("eclat", 1.6, 0.5)
		if plat.length() > EBLOUIT or absf(d.y) > 3.0 or plat.normalized().dot(Vector3(sin(cap), 0, cos(cap))) < 0.25: return
		if not h._rayon(p, h.global_position + Vector3.UP * 0.9).is_empty(): return      # (on s'est caché derrière quelque chose)
		if h.etat == Heros.E.OMBRE: h.eblouit()
		monde.ui.eblouir()
	func _formes(dt: float) -> void:
		var but := 1.0
		match mode:
			"gratte": corps.position.x = sin(t * 60.0) * 0.03; corps.rotation.x = 0.26 * smoothstep(0.1, 0.5, t); but = 0.88
			"freine": corps.rotation.x = -0.24 * (1.0 - smoothstep(0.0, 0.6, t)); but = 1.0 + 0.08 * sin(age * 12.0)
			"bond", "rode" when encre == "vert": but = clampf(1.0 + vy * 0.022, 0.8, 1.28) if not is_on_floor() else 1.0 - 0.36 * smoothstep(0.1, 0.45, _pause)
			"vise": but = 0.8
			"flash":
				var k := t / 1.05
				corps.scale = Vector3.ONE * (1.0 + 0.34 * k * k)
				peau.regle("lueur", 1.5 * k * k)
				return
			"eteinte": but = 0.9; peau.regle("lueur", 0.0)
			"touchee" when encre == "rouge": corps.rotation.x = t * 13.0; corps.position.y = 0.5
		_tasse = lerpf(_tasse, but, 1.0 - exp(-18.0 * dt))
		if mode not in ["touchee", "sonnee"]: corps.scale *= Vector3(1.0 / sqrt(_tasse), _tasse, 1.0 / sqrt(_tasse))
		if encre == "bleu" and elan.length() > 1.0: corps.rotation.z = clampf(-angle_difference(cap, atan2(elan.x, elan.z)) * 0.6, -0.4, 0.4)
		elif encre == "bleu": corps.rotation.z = 0.0
		if encre == "jaune":
			cible.visible = is_on_floor() and mode != "touchee"
			if cible.visible:
				var n := get_floor_normal()
				var ar := -Vector3(sin(cap), 0, cos(cap)).slide(n).normalized()
				cible.global_transform = Transform3D(Basis(n.cross(ar).normalized(), n, ar) * Basis.from_scale(Vector3(0.95, 1.0, 2.3)), global_position + ar * 1.05 + n * 0.03)
	func _etincelles() -> void:                  # une orange éclate : qui est trop près s'y brûle ; les autres taches aussi
		mode = "essoufflee"; t = 0.0
		var p := global_position + Vector3.UP * 0.5
		Jeu.son("feu", 0.8, 0.8); Jeu.son("splotch", 0.7, 0.6)
		Lueur.sur(monde, global_position, COULEURS["orange"])
		Formes.particules(monde.lieu, p, Color("ff9a3a"), 34, 9.0, 0.13, 0.5, true)
		Formes.particules(monde.lieu, p, Color("ffe08a"), 16, 6.0, 0.08, 0.45)
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if Vector2(d.x, d.z).length() < SOUFFLE and absf(d.y) < 1.7 and h.etat not in [Heros.E.FIGE, Heros.E.OMBRE]: h.blesser(global_position)
		for x in get_tree().get_nodes_in_group("taches"): if x != self and x.encre != "orange" and x.global_position.distance_to(global_position) < SOUFFLE + 0.6: x.sonne((x.global_position - global_position).normalized() * 7.0)
		Encres.bruit(monde, global_position)
		if not Jeu.fait("vu_orange"):
			Jeu.faire("vu_orange")
			Jeu.message.emit("Une tache orange ! Elle éclate quand on s'approche. Recule, puis peins du bleu sous elle pendant qu'elle souffle.", 5.0)
	func sonne(d := Vector3.ZERO) -> void:       # un coup, un saut sur la tête : elle voit des étoiles. Elle n'est pas guérie pour autant
		if mode == "touchee": return
		mode = "sonnee"; t = 0.0
		elan = Vector3.ZERO
		if cible: cible.visible = false
		if braises: braises.fini = true; braises = null
		peau.regle("lueur", 0.0)
		poussee = d
		Jeu.son("boing", 1.35, 0.6)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, COULEURS[encre] if Jeu.a_couleur(contraire()) else Color("8f8a86"), 10, 5.0, 0.10)
	func frappe(genre: String, h) -> void:
		if genre == "etincelle" and encre == "bleu":      # la seule chose qui aille plus vite qu'elle
			if mode != "touchee": _prise()
			return
		var r: Vector3 = global_position - h.global_position
		sonne(Vector3(r.x, 0, r.z).normalized() * 9.0)
	func eclate(_gagne := true) -> void: guerit()
	func guerit() -> void:                       # elle éclate de lumière : la couleur qui lui manquait est entrée
		if is_queued_for_deletion(): return
		if gros > 1.2:
			var h: Heros = monde.heros
			var w := global_position - h.global_position; w.y = 0.0
			taille(1.0)
			if has_meta("lecon"): Jeu.faire("lecon_grosse")
			mode = "vu"; t = -0.6; vy = 9.0; poussee = (w.normalized() if w.length() > 0.2 else Vector3.BACK) * 9.0
			peau.regle("lueur", 0.0); peau.regle("clignote", 0.0)
			Jeu.son("eclat", 0.9, 0.5); Jeu.son("boing", 0.7)
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.8, COULEURS[contraire()], 26, 6.0, 0.13, 0.7, true)
			Jeu.message.emit("Elle a rapetissé ! Encore une fois !", 2.6)
			return
		guerie.emit()
		var c: Color = COULEURS[contraire()]
		Jeu.son("eclat", 1.35, 0.5)
		Lueur.sur(monde, global_position, c)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, c, 26, 7.5, 0.14)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.6, Color("fffbe8"), 14, 4.5, 0.09, 0.9)
		if Jeu.a_couleur(contraire()):
			var p := contraire() if Jeu.POTS.has(contraire()) else ""
			Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.7, 2, p)
			Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.9, 1)
			if not Jeu.fait("tache_guerie"): Jeu.faire("tache_guerie")
		_part(true)
	func _part(gagne: bool) -> void:
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		if braises: braises.fini = true
		Jeu.son("splotch", randf_range(0.9, 1.15), 0.7 if gagne else 1.0)
		if not gagne: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, COULEURS[encre], 22, 7.0, 0.14, 0.6, true)
		queue_free()

# trois petites étoiles qui tournent au-dessus d'une tête
static func etourdi(sur: Node3D, y: float, r := 0.55) -> Node3D:
	var n := Formes.noeud(sur, Vector3(0, y, 0))
	var m := Formes.matiere(Color("ffd34d"), 0.5)
	m.set_shader_parameter("vivant", 1.0)
	for i in 3: Formes.pose(n, Formes.boule(0.09, 6), m, Vector3(cos(TAU * i / 3) * r, 0, sin(TAU * i / 3) * r))
	n.visible = false
	return n

# un éclat de lumière : une boule claire qui grandit et s'efface, un anneau au sol, et une vraie lumière
class Lueur extends Node3D:
	static func sur(monde, p: Vector3, c: Color, r := 2.4) -> void:
		var n := Node3D.new()
		monde.lieu.add_child(n)
		n.global_position = p
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(c.lightened(0.45), 0.85)
		var b := Formes.pose(n, Formes.boule(1.0, 16), m, Vector3(0, 0.5, 0), Vector3.ONE * 0.2)
		var an := TorusMesh.new(); an.inner_radius = 0.86; an.outer_radius = 1.0; an.rings = 36; an.ring_segments = 4
		var m2: StandardMaterial3D = m.duplicate()
		var a := Formes.pose(n, an, m2, Vector3(0, 0.08, 0), Vector3(0.2, 0.2, 0.2))
		for x in [b, a]: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new(); l.light_color = c.lightened(0.3); l.light_energy = 3.0; l.omni_range = r * 3.0; l.position.y = 0.8
		n.add_child(l)
		var w := n.create_tween().set_parallel()
		w.tween_property(b, "scale", Vector3.ONE * r * 0.55, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		w.tween_property(a, "scale", Vector3(r, 0.2, r), 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		w.tween_property(m, "albedo_color:a", 0.0, 0.34)
		w.tween_property(m2, "albedo_color:a", 0.0, 0.52)
		w.tween_property(l, "light_energy", 0.0, 0.55)
		w.chain().tween_callback(n.queue_free)

# une flaque de couleur qui reste au sol
static func flaque(monde, p: Vector3, c: Color) -> void:
	var h: Dictionary = monde.heros._rayon(p + Vector3.UP * 0.5, p + Vector3.DOWN * 2.0)
	if h.is_empty(): return
	var f := Node3D.new()
	monde.lieu.add_child(f)
	f.global_position = h.position + h.normal * 0.02
	f.quaternion = Quaternion(Vector3.UP, h.normal)
	var m := Formes.matiere(c, 0.1, false)
	m.set_shader_parameter("vivant", 1.0)
	for i in 7:
		var a := TAU * i / 7.0 + randf() * 0.6
		var r := 0.0 if i == 0 else randf_range(0.4, 0.95)
		var t := 0.62 if i == 0 else randf_range(0.14, 0.36)
		Formes.pose(f, Formes.cylindre(t, t * 0.92, 0.02, 14), m, Vector3(cos(a) * r, 0.004 * i, sin(a) * r))
	f.scale = Vector3(0.1, 1, 0.1)
	f.create_tween().tween_property(f, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- la gomme : elle trottine en effaçant la peinture, et fait des plats sur qui l'approche
class Gomme extends CharacterBody3D:
	const PLAT := 1.65                       # la portée de son plat (en mètres)
	var monde
	var rayon := 0.65
	var mode := "attend"
	var t := 0.0
	var age := randf() * 5.0
	var cap := 0.0
	var vy := 0.0
	var vh := Vector3.ZERO
	var depart := Vector3.ZERO
	var but := Vector3.ZERO
	var corps: Node3D
	var peau: Corps
	var rond: StandardMaterial3D
	var cible: Node3D
	var etoiles: Node3D
	var _bascule := 0.0
	var _tasse := 1.0
	var _frotte := 0.0
	var detour: Detour
	func _init(w) -> void: monde = w; detour = Detour.new(self, w, 0.55)
	var usure := 0.0                         # chaque bouchée la fait rapetisser ; à 1, il n'en reste que des miettes
	func _mange(r: float) -> void:             # elle efface la peinture sous elle ; pas au pied d'un lampion, dont la lumière l'éblouit
		for x in get_tree().get_nodes_in_group("lampions"): if x.global_position.distance_to(global_position) < r + 1.7: return
		if monde.trace.ici(global_position) != "":
			usure += 0.07 if r < 1.0 else 0.20
			if usure > 0.25 and not Jeu.fait("vu_usure"): Jeu.faire("vu_usure"); Jeu.message.emit("Regarde : plus elle mange de peinture, plus elle rapetisse !", 4.0)
		monde.trace.effacer(global_position, r)
	func _odeur() -> float:                    # de la peinture tout près ? elle y va, par gourmandise
		for i in 12:
			var a := cap + 0.52 * (i / 2 + 1) * (1.0 if i % 2 else -1.0) if i > 0 else cap
			for e in [1.3, 2.6]: if monde.trace.ici(global_position + Vector3(sin(a), 0, cos(a)) * e) != "": return a
		return INF
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("gommes")
		add_to_group("ennemis")
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.3
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.48
		c.shape = s
		c.position.y = 0.49
		add_child(c)
		corps = Formes.noeud(self)
		peau = Corps.new("gomme", true)
		corps.add_child(peau)
		cap = rotation.y
		rotation = Vector3.ZERO
		# où elle va tomber : un rond blanc qui se referme
		var blanc := StandardMaterial3D.new()
		blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rond = blanc
		blanc.albedo_color = Jeu.connue(Color(1.0, 0.36, 0.48, 0.55))
		cible = Node3D.new()
		cible.top_level = true
		add_child(cible)
		var an := TorusMesh.new()
		an.inner_radius = 0.90; an.outer_radius = 1.0; an.rings = 40; an.ring_segments = 5
		Formes.pose(cible, an, blanc, Vector3.ZERO, Vector3(PLAT, 0.25, PLAT))
		Formes.pose(cible, Formes.cylindre(1.0, 1.0, 0.02, 32), blanc, Vector3.ZERO, Vector3(0.1, 1.0, 0.1))
		for x in cible.get_children(): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cible.visible = false
		# sonnée : trois petites étoiles tournent au-dessus d'elle
		etoiles = Objets.etourdi(self, 1.15)
	func _va(m: String) -> void:
		mode = m
		t = 0.0
	func _sol(p: Vector3) -> Dictionary: return monde.heros._rayon(p + Vector3.UP * 1.4, p + Vector3.DOWN * 2.2)
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		t += dt
		age += dt
		if mode == "attend":                 # le temps que le sol soit là : elle se pose dessus
			var r: Dictionary = h._rayon(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 12.0)
			if r.is_empty() and t < 1.0: return
			if not r.is_empty(): global_position = r.position + Vector3.UP * 0.02
			depart = global_position
			_va("flane")
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		if plat.length() < 9.0 and not Jeu.fait("vu_gomme"): Jeu.faire("vu_gomme")
		var vers := atan2(plat.x, plat.z)
		var libre: bool = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue()
		var vit := 0.0
		var penche := 0.0                     # couchée sur le ventre : 1
		var tasse := 1.0
		var hum := 0.35; var sou := 0.7; var bou := 0.0
		match mode:
			"flane":
				vit = 1.5
				if t > 3.0:
					t = randf() * 1.0
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 5.0 else randf() * TAU
				if fmod(age, 7.0) > 5.6: vit = 0.0; tasse = 1.0 + 0.03 * sin(age * 9.0)      # elle souffle un peu
				if Engine.get_physics_frames() % 12 == get_instance_id() % 12:
					var o := _odeur()
					if o != INF: cap = lerp_angle(cap, o, 0.6); t = 0.0
				if libre and plat.length() < 9.0 and absf(d.y) < 3.0:
					_va("vu")
					vy = 5.5
					Jeu.son("boing", 1.25, 0.6)
			"vu":
				cap = rotate_toward(cap, vers, 10.0 * dt)
				hum = -0.6; sou = 0.0; bou = 0.7
				if t > 0.55: _va("court")
			"court":
				vit = 3.6
				hum = 1.0; sou = 0.3
				cap = rotate_toward(cap, vers, 3.2 * dt)
				if not libre or plat.length() > 14.0 or absf(d.y) > 5.0 or global_position.distance_to(depart) > 20.0: _va("flane"); t = 3.0
				elif plat.length() < 4.4 and absf(d.y) < 1.8 and is_on_floor(): _va("elan"); Jeu.son("frotte", 1.2, 0.5)
			"elan":                               # elle se ramasse, tremble : c'est le moment de filer
				cap = rotate_toward(cap, vers, 5.0 * dt * (1.0 if t < 0.35 else 0.0))
				tasse = 1.0 - 0.32 * smoothstep(0.0, 0.35, t)
				corps.position.x = sin(t * 62.0) * 0.04
				hum = 1.0; sou = -0.4
				if t < 0.36:
					but = global_position + (plat + h.vh * 0.10).limit_length(5.0)
					var r := _sol(but)
					for i in 6:                       # jamais dans le vide
						if not r.is_empty(): break
						but = global_position.lerp(but, 0.72)
						r = _sol(but)
					if not r.is_empty(): but = r.position
				rond.albedo_color = Jeu.connue(Color(1.0, 0.36, 0.48, 0.55))
				cible.visible = true
				cible.global_position = but + Vector3.UP * 0.05
				var k := smoothstep(0.0, 1.0, t / 1.2)
				cible.get_child(1).scale = Vector3(PLAT * k, 1.0, PLAT * k)
				if t > 0.72:
					corps.position.x = 0.0
					_va("saute")
					vy = 12.0
					var dy := but.y - global_position.y
					var duree := (vy + sqrt(maxf(1.0, vy * vy - 2.0 * 30.0 * dy))) / 30.0
					vh = Vector3(but.x - global_position.x, 0, but.z - global_position.z) / duree
					Jeu.son("boing", 0.9)
			"saute":
				tasse = 1.12
				penche = smoothstep(0.18, 0.62, t)
				hum = 1.0; bou = 1.0
				cible.get_child(1).scale = Vector3(PLAT, 1.0, PLAT) * smoothstep(0.0, 1.0, 0.6 + t * 0.5) + Vector3(0, 1.0, 0)
				if is_on_floor() and t > 0.15:
					vh = Vector3.ZERO
					cible.visible = false
					_va("plat")
					_tasse = 0.55
					Jeu.son("gomme")
					_mange(PLAT * 1.15)
					Formes.particules(monde.lieu, global_position + Vector3.UP * 0.2, Color("fff3df"), 18, 6.0, 0.13)
					Formes.particules(monde.lieu, global_position + Vector3.UP * 0.2, Color("ff9fb0"), 10, 5.0, 0.11)
					if plat.length() < 14.0: monde.cam.secoue(0.18)
					if plat.length() < PLAT and d.y < 0.9 and d.y > -1.2: h.blesser(global_position)
			"plat":                               # à plat ventre, sonnée : c'est là qu'on l'a
				penche = 1.0
				hum = -1.0; sou = -1.0
				if t > 2.6: _va("leve"); vy = 5.0
			"leve":
				penche = 1.0 - smoothstep(0.0, 0.45, t)
				hum = -0.3
				if t > 0.8: _va("court")
			"rebond":                             # on lui a sauté sur la tête : du caoutchouc !
				tasse = 1.0 + 0.45 * sin(t * 26.0) * exp(-t * 5.0)
				hum = -1.0; sou = -0.6; bou = 0.8
				if t > 0.55: _va("plat"); t = 0.4
		var av := Vector3(sin(cap), 0, cos(cap))
		if vit > 0.0 and is_on_floor() and h._rayon(global_position + av * 0.95 + Vector3.UP * 0.5, global_position + av * 0.95 + Vector3.DOWN * 1.4).is_empty():
			vit = 0.0                         # pas de saut dans le vide
			if mode == "flane": cap += 2.5 * dt
		if vit > 0.0 and is_on_wall() and mode == "flane": cap += 3.0 * dt
		vy = maxf(vy - 30.0 * dt, -25.0)
		velocity = av * vit * Jeu.allure() + (vh if mode == "saute" else Vector3.ZERO) + Vector3(0, vy, 0)
		if mode == "court": velocity = detour.pas(dt, velocity)
		move_and_slide()
		if is_on_floor() and vy < 0.0: vy = -1.0
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.5:
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, Color("ff9fb0"), 18, 6.0, 0.13)
			queue_free()
			return
		# en trottinant, elle efface ce qu'Ocre a peint
		if vit > 0.0 and is_on_floor():
			_frotte -= dt
			if _frotte <= 0.0:
				_frotte = 0.12
				if monde.trace.ici(global_position) != "":
					_mange(0.75)
					Formes.particules(monde.lieu, global_position + Vector3.UP * 0.1, Color("ff9fb0"), 3, 2.0, 0.07)
					if plat.length() < 14.0: Jeu.son("frotte", randf_range(0.9, 1.1), 0.35)
		# le corps
		_bascule = lerpf(_bascule, penche, 1.0 - exp(-24.0 * dt))
		_tasse = lerpf(_tasse, tasse, 1.0 - exp(-(9.0 if mode == "plat" else 22.0) * dt))
		var pas := age * (13.0 if mode == "court" else 8.0)
		var marche := (1.0 if vit > 0.0 else 0.0) * (1.0 - _bascule)
		rotation.y = cap
		corps.rotation = Vector3(_bascule * PI / 2, 0, sin(pas) * 0.13 * marche)
		corps.position.y = 0.36 * _bascule + absf(sin(pas)) * 0.09 * marche
		corps.position.z = -0.62 * _bascule
		var large := 1.0 / sqrt(maxf(0.3, _tasse))
		corps.scale = (Vector3(large, _tasse, large) if _bascule < 0.5 else Vector3(large, large, _tasse)) * (1.0 - 0.45 * minf(usure, 1.0))
		if usure >= 1.0 and mode != "saute": _vaincue(); return
		etoiles.visible = mode == "plat" and t > 0.15
		etoiles.rotation.y += 4.0 * dt
		peau.vit(dt)
		peau.mine("humeur", hum); peau.mine("sourire", sou); peau.mine("bouche", bou)
		var o := peau.os
		var agite := sin(age * 22.0) if mode in ["plat", "saute"] else 0.0
		for i in 2:
			var c := "G" if i == 0 else "D"
			var s := 1.0 if i == 0 else -1.0
			var leve := 1.3 if mode in ["saute", "vu", "plat"] else (0.7 if mode == "court" else 0.1)
			o["bras" + c].rotation = Vector3(-0.5 * sin(pas + PI * i) * marche, 0, s * (leve + 0.35 * agite * s))
			o["pied" + c].rotation = Vector3(0.75 * maxf(0.0, sin(pas + PI * i)) * marche + 0.6 * agite * s, 0, 0)
			o["pied" + c].decale = Vector3(0, 0.10 * maxf(0.0, sin(pas + PI * i)) * marche, 0)
		# on lui saute dessus
		if h.etat == Heros.E.AIR and h.vy < -0.5 and plat.length() < 1.0 and d.y > (0.25 if penche > 0.5 else 0.75) and d.y < 1.7 and libre:
			if mode == "plat":
				h.rebond()
				_vaincue()
			elif mode not in ["saute", "rebond"]:
				h.rebondir(13.0)
				Jeu.son("boing", 1.0)
				cible.visible = false
				corps.position.x = 0.0
				_va("rebond")
	func frappe(genre: String, h) -> void:
		if is_queued_for_deletion() or mode in ["attend", "saute"]: return
		if mode == "plat" or genre == "pilon": _vaincue()
		elif mode != "rebond":                    # debout, elle est en caoutchouc : le coup rebondit
			Jeu.son("boing", 1.1)
			cible.visible = false
			corps.position.x = 0.0
			var r: Vector3 = global_position - h.global_position
			cap = atan2(-r.x, -r.z)
			_va("rebond")
			vy = 6.0
	func _vaincue() -> void:
		remove_from_group("frappable")
		remove_from_group("gommes")
		Jeu.son("splotch", 0.8)
		Jeu.son("boing", 1.5, 0.5)
		for k in [["ff9fb0", 24, 0.15], ["5b86e6", 14, 0.13], ["fff3df", 12, 0.11]]: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color(k[0]), k[1], 7.0, k[2])
		Objets.flaque(monde, global_position, Color("ff9fb0"))
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.9, 4)
		queue_free()

# ---------------------------------------------------------------- les pantins de bois : les habitants
class Pantin extends AnimatableBody3D:
	const PLAT := 0.10                 # l'épaisseur d'un dessin
	var monde
	var qui: String
	var fiche: Dictionary
	var corps: Corps
	var outil: Node3D
	var balles := []
	var angle0 := 0.0
	var age := randf() * 5.0
	var fige := false                  # sans sa couleur : un dessin plat, immobile
	var tourne = null                  # une scène lui dit où regarder
	var tour_ := []                    # sa promenade
	var _i := 0
	var _pause := 2.0
	var _marche := 0.0
	var _pas := 0.0
	var _salut := 0.0
	var _salue_quand := 0.0
	var _t_surprise := 0.0
	var _joie := 0.0
	var _coup := 0.0
	var _dy := 0.0
	var leve := 0.0                    # une scène lui dit de lever sa lanterne (Grenat)
	var _haut := 0.0                   # où elle en est
	func _init(w, o: Dictionary) -> void:
		monde = w
		qui = o["qui"]
		fiche = Habitants.FICHES.get(qui, {})
		sync_to_physics = false
	func _ready() -> void:
		add_to_group("pantins")
		collision_layer = 1
		var e: Array = fiche.get("taille", [1.0, 1.0])
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.40 * e[0]
		k.height = 1.65 * e[1]
		c.shape = k
		c.position.y = k.height / 2
		add_child(c)
		angle0 = rotation.y
		corps = Corps.new("garance" if qui == "garance" else "pantin_" + qui, qui == "garance")
		add_child(corps)
		corps.scale = Vector3(e[0], e[1], e[0])
		if qui == "garance":
			var p := Corps.new("pinceau")
			p.scale = Vector3.ONE * 0.36
			p.rotation = Vector3(PI * 0.55, 0, 0)
			corps.attache("mainD", p)
		elif fiche.has("outil"):
			outil = Corps.new("outil_" + fiche["outil"])
			match fiche["outil"]:
				"plateau": corps.attache("torse", outil); outil.position = Vector3(0, 0.23, 0.42)
				"accordeon": corps.attache("torse", outil); outil.position = Vector3(0, 0.22, 0.30)
				"balai": corps.attache("avbrasD", outil); outil.position = Vector3(0.10, -0.15, 0.04); outil.rotation.x = 1.0
				"panier": corps.attache("avbrasG", outil); outil.position = Vector3(0.0, -0.28, 0.06); outil.rotation.x = 1.1
				_: corps.attache("avbrasD", outil); outil.position = Vector3(-0.012, -0.155, 0.02); outil.rotation.x = {"canne": 1.15, "arrosoir": 1.0, "marteau": 1.5, "perche": 1.0, "plumeau": 1.7, "lettre": 1.5, "ciseaux": 1.7, "pelle": 1.35, "cle": 1.6, "battoir": 1.5, "craie": 1.9}.get(fiche["outil"], 1.4)
		if fiche.get("outil", "") == "pelle": outil.basis = Basis(Vector3.RIGHT, 1.35) * Basis(Vector3.UP, PI)      # (la miche dessus !)
		if fiche.get("geste", "") == "jongle":
			for co in ["f2553d", "ffcb3d", "4fa3e0"]: balles.append(Formes.pose(corps, Formes.boule(0.075, 12), Formes.matiere(Color(co))))
		var sa: String = Histoire.COULEUR.get(qui, "")
		fige = sa != "" and (not Jeu.pigment(sa) or not Jeu.fait("eveil_" + qui))
		if fiche.has("cherche") and not Jeu.fait("rendu_" + qui): corps.mine("efface", 1.0)      # (Sépia : elle a oublié de lui faire un visage)
		if fige: _dessine()
		elif sa != "": _vivant()
		if qui == "miel" and Jeu.fait("a_coin"): ObjetsU.ballon(self)
		if qui == "prune": _au_kiosque()
		tour_ = fiche.get("tour", {}).get(monde.nom, [])
	func _dessine() -> void:                   # figé au milieu d'un geste, plat comme une feuille
		var g := RandomNumberGenerator.new()
		g.seed = hash(qui)
		corps.os["brasG"].rotation = Vector3(g.randf_range(-0.6, 0.0), 0, g.randf_range(0.5, 1.5))
		corps.os["brasD"].rotation = Vector3(g.randf_range(-0.6, 0.0), 0, -g.randf_range(0.2, 0.9))
		corps.os["avbrasG"].rotation = Vector3(-0.5, 0, 0)
		corps.os["avbrasD"].rotation = Vector3(-0.4, 0, 0)
		corps.os["tete"].rotation = Vector3(0.05, 0.0, g.randf_range(-0.12, 0.12))
		corps.mine("ouvert", 1.0)
		corps.mine("bouche", 0.5)
		corps.scale.z = PLAT
		for x in [corps, outil]: if x: x.regle("vivant", -1.0)
		for x in balles: x.visible = false
	func _vivant() -> void:
		for x in [corps, outil]: if x: x.regle("vivant", 1.0)
		for x in balles: x.visible = true; x.material_override.set_shader_parameter("vivant", 1.0)
	func eveille() -> void:                    # la couleur revient : la feuille se gonfle, et la vie reprend
		if not fige or not Jeu.pigment(Histoire.COULEUR[qui]): return
		fige = false
		Jeu.faire("eveil_" + qui)
		_joie = 1.7
		var e: Array = fiche.get("taille", [1.0, 1.0])
		var co: Color = Histoire.TEINTES[Histoire.COULEUR[qui]]
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.9, co, 26, 5.0, 0.14)
		Jeu.son("splotch", 1.3, 0.7); Jeu.son("vermillon", 1.25, 0.6)
		_vivant()
		corps.mine("bouche", 0.0); corps.mine("sourire", 1.3)
		if Jeu.vite: corps.scale.z = e[0]; return
		var tw := create_tween()
		tw.tween_property(corps, "scale", Vector3(e[0] * 0.8, e[1] * 1.15, e[0] * 1.35), 0.16)
		tw.tween_property(corps, "scale", Vector3(e[0], e[1], e[0]), 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	func surprise() -> void: _t_surprise = 9.0
	func _au_kiosque() -> void:                 # Prune, une fois son kiosque construit (scripts/chantiers.gd)
		var p := Chantiers.place_prune(monde)
		if p.size(): position = p[0]; rotation.y = p[1]; angle0 = p[1]
	func visage_rendu() -> void:                # Sépia : son esquisse est retrouvée, il a enfin un visage
		Jeu.faire("rendu_" + qui)
		_joie = 1.9
		Formes.particules(monde.lieu, global_position + Vector3.UP * 1.1, Color("ffe2a8"), 26, 5.0, 0.13)
		Jeu.son("miroir", 1.2); Jeu.son("vermillon", 1.3, 0.7)
		corps.mine("sourire", 1.3)
		create_tween().tween_method(func(v: float): corps.mine("efface", v), 1.0, 0.0, 0.05 if Jeu.vite else 0.8)
	func _physics_process(dt: float) -> void:
		age += dt
		var d: Vector3 = monde.heros.global_position - global_position
		var plat := Vector2(d.x, d.z).length()
		if plat > 60.0: return
		var pres: bool = plat < 2.4 and absf(d.y) < 1.5
		if has_meta("couche"):                       # couché dans son ombre : il ne bouge plus, mais il parle encore
			corps.parle = maxf(0.0, corps.parle)
		elif fige and plat < 7.0 and absf(d.y) < 5.0 and not monde.occupe and not monde.histoire.scene: eveille()
		if not fige and not has_meta("couche"): _vit(dt, d, plat, pres)
		if pres and not monde.occupe and not monde.histoire.scene: monde.ui.invite(self)
		if pres and monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): aborde()
	func aborde() -> void: monde.histoire.parler(qui)
	func _vit(dt: float, d: Vector3, plat: float, pres: bool) -> void:
		var occupe: bool = plat < 3.4 and absf(d.y) < 2.0 or corps.parle > 0.0 or monde.histoire.scene or tourne != null or _t_surprise > 0.0 or _joie > 0.0
		# la promenade
		var marche := false
		if tour_.size() > 1 and not occupe:
			var but := Vector3(tour_[_i][0], global_position.y, tour_[_i][1])
			var e := but - global_position
			if e.length() < 0.15:
				_pause -= dt
				if _pause <= 0.0:
					_i = (_i + 1) % tour_.size()
					_pause = float(tour_[_i][2])
			else:
				marche = true
				rotation.y = rotate_toward(rotation.y, atan2(e.x, e.z), 5.0 * dt)
				if absf(angle_difference(rotation.y, atan2(e.x, e.z))) < 0.7:
					var p := global_position + e.normalized() * minf(e.length(), float(fiche.get("vite", 1.25)) * dt)
					var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 1.2, 1, [get_rid()]))
					if not r.is_empty(): p.y = r.position.y
					global_position = p
		_marche = move_toward(_marche, 1.0 if marche else 0.0, dt * 4.0)
		_pas += dt * (7.0 + 1.6 * float(fiche.get("vite", 1.25)))
		if not marche:
			var but := atan2(d.x, d.z) if plat < 6.0 and (pres or _salut > 0.0 or plat < 3.4) else (angle0 if tour_.is_empty() else rotation.y)
			if monde.histoire.scene and corps.parle > 0.0 and tourne == null: but = atan2(d.x, d.z)
			if qui == "garance" and plat < 6.0: but = atan2(d.x, d.z)
			if tourne != null: but = tourne
			rotation.y = rotate_toward(rotation.y, but, 3.5 * dt)
		# il salue une fois quand on arrive, puis il retourne à son affaire
		_salut = maxf(0.0, _salut - dt); _salue_quand = maxf(0.0, _salue_quand - dt)
		if plat < 9.0 and not pres and _salue_quand <= 0.0 and not monde.histoire.scene and qui != "garance": _salut = 2.2; _salue_quand = 40.0
		var o := corps.os
		var k := 1.0 - exp(-9.0 * dt)
		var bg := Vector3(-0.05, 0, 0.16 + 0.03 * sin(age * 1.7)); var bd := Vector3(-0.05, 0, -0.16 - 0.03 * sin(age * 1.7))
		var ag := Vector3(-0.35, 0, 0); var ad := Vector3(-0.35, 0, 0)
		var te := Vector3(0.02 * sin(age * 1.3), 0.10 * sin(age * 0.8), 0.05 * sin(age * 1.7))
		var to := Vector3(0.015 * sin(age * 1.7), 0.04 * sin(age * 0.9), 0)
		_dy = 0.0
		var w := sin(_pas) * 0.55 * _marche
		bg.x -= w; bd.x += w
		match fiche.get("geste", ""):
			"plateau", "accordeon":
				bg = Vector3(-0.55, 0, 0.10); bd = Vector3(-0.55, 0, -0.10); ag = Vector3(-0.95, 0, -0.25); ad = Vector3(-0.95, 0, 0.25)
				if fiche["geste"] == "accordeon":
					var s := sin(age * 2.6)
					bg.z += 0.16 * s; bd.z -= 0.16 * s
					to.z = 0.07 * sin(age * 1.3); te.z = 0.12 * sin(age * 1.3)
					if outil: outil.scale.x = 1.0 + 0.28 * s
					if plat < 22.0 and fmod(age, 1.15) < dt: _note()
				else: te.y = 0.2 * sin(age * 0.7)
			"plumeau":
				if not marche: bd = Vector3(-1.9 + 0.35 * sin(age * 7.0), 0, -0.25); ad = Vector3(-0.3, 0, 0); te.x = -0.15
				else: bd = Vector3(-0.3, 0, -0.15); ad.x = -1.1
			"canne":
				bd = Vector3(-0.75 - (0.35 * maxf(0.0, sin(age * 9.0)) if fmod(age, 7.0) < 0.7 else 0.0), 0, -0.10); ad = Vector3(-0.55, 0, 0); bg = Vector3(-0.60, 0, 0.0); ag = Vector3(-0.9, 0, -0.45)
			"arrose":
				var p := smoothstep(0.0, 0.4, sin(age * 0.8))
				bd = Vector3(-0.55 - 0.25 * p, 0, -0.12); ad = Vector3(-0.55, 0, 0)
				if outil: outil.rotation.x = 1.0 + 0.55 * p
				if p > 0.9 and plat < 25.0 and fmod(age, 0.12) < dt and outil: Formes.particules(monde.lieu, outil.global_transform * Vector3(0, -0.03, 0.42), Color("8fd0f0"), 2, 1.0, 0.05, 0.5)
			"forge":
				var c := fmod(age, 1.5)
				var leve := smoothstep(0.0, 0.9, c) * (1.0 - smoothstep(0.95, 1.05, c))
				bd = Vector3(-0.55 - 1.5 * leve, 0, -0.12); ad = Vector3(-0.5 - 0.5 * leve, 0, 0); to.x = 0.10 - 0.16 * leve; bg = Vector3(-0.35, 0, 0.25); ag.x = -0.7; k = 1.0 - exp(-22.0 * dt)
				if c > 1.04 and _coup < 1.04 and plat < 25.0:
					Formes.particules(monde.lieu, global_position + global_basis.z * 0.55 + Vector3.UP * 0.55, Color("ffb24a"), 5, 3.5, 0.06, 0.35)
				_coup = c
			"jongle":
				var c := age * 5.0
				bg = Vector3(-0.55 + 0.2 * sin(c), 0, 0.15); bd = Vector3(-0.55 - 0.2 * sin(c), 0, -0.15); ag.x = -0.95; ad.x = -0.95; te.x = -0.22
				for i in balles.size():
					var u := fposmod(age * 0.75 + i / 3.0, 1.0)
					var sens := 1.0 if int(floor(age * 0.75 + i / 3.0)) % 2 == 0 else -1.0
					balles[i].position = Vector3(lerpf(-0.26, 0.26, u) * sens, 0.62 + 1.35 * 4.0 * u * (1.0 - u) * 0.75, 0.36)
			"coud": bd = Vector3(-0.85, 0, 0.12); ad = Vector3(-0.85 + 0.25 * absf(sin(age * 5.0)), 0, 0.15); bg = Vector3(-0.80, 0, -0.05); ag = Vector3(-0.8, 0, -0.35); te.x = 0.22
			"joue":
				if not marche: _dy = 0.16 * absf(sin(age * 6.0)); bg = Vector3(-0.2, 0, 1.2 + 0.4 * sin(age * 12.0)); bd = Vector3(-0.2, 0, -1.2 + 0.4 * sin(age * 12.0))
			"lettre": bd = Vector3(-0.75, 0, 0.0); ad = Vector3(-0.85, 0, 0.1); te.x = 0.0 if marche else 0.24
			"perche":
				if marche: bd = Vector3(-0.25, 0, -0.18); ad.x = -0.75
				else: bd = Vector3(-1.25 - 0.10 * sin(age * 2.0), 0, -0.10); ad = Vector3(-0.35, 0, 0); te.x = -0.32
			"balaie":
				var s := sin(age * 3.2)
				bd = Vector3(-0.50, 0, 0.10); ad = Vector3(-0.50, 0, 0.1); bg = Vector3(-0.70, 0, -0.10); ag = Vector3(-0.7, 0, -0.5); to.y = 0.35 * s; te.y = -0.25 * s
			"enfourne":
				var s := sin(age * 1.7)
				bd = Vector3(-0.70 - 0.22 * s, 0, 0.12); ad = Vector3(-0.75 + 0.30 * s, 0, 0.1); bg = Vector3(-0.85 - 0.22 * s, 0, -0.05); ag = Vector3(-0.55 + 0.30 * s, 0, -0.35); to.x = 0.08 + 0.10 * s
			"regle":
				bd = Vector3(-1.05, 0, 0.14); ad = Vector3(-0.80, 0.55 * sin(age * 3.0), 0); bg = Vector3(-0.75, 0, -0.05); ag = Vector3(-1.05, 0, -0.35); te.x = 0.20
			"bat":
				var c := fmod(age, 1.3)
				var leve := smoothstep(0.0, 0.7, c) * (1.0 - smoothstep(0.78, 0.88, c))
				bd = Vector3(-0.60 - 1.2 * leve, 0, -0.10); ad = Vector3(-0.4 - 0.5 * leve, 0, 0); to.x = 0.14 - 0.14 * leve; bg = Vector3(-0.5, 0, 0.15); ag.x = -0.6; k = 1.0 - exp(-20.0 * dt)
				if c > 0.87 and _coup < 0.87 and plat < 22.0: Formes.particules(monde.lieu, global_position + global_basis.z * 0.55 + Vector3.UP * 0.45, Color("bfe6ee"), 5, 2.6, 0.05, 0.4)
				_coup = c
			"dessine":
				to.x = 0.42; te.x = 0.18; bd = Vector3(-0.95, 0.25 * sin(age * 2.1), 0.05); ad = Vector3(-0.35 + 0.22 * sin(age * 6.0), 0, 0); bg = Vector3(0.25, 0, 0.35); ag.x = -0.2
			"miettes":
				var c := fmod(age, 3.2)
				bg = Vector3(-0.45, 0, 0.05); ag = Vector3(-1.2, 0, -0.5)
				bd = Vector3(-0.35 - 0.9 * smoothstep(0.0, 0.5, c) * (1.0 - smoothstep(0.7, 1.0, c)), 0, -0.35); ad = Vector3(-0.45, 0, 0); te.x = 0.16
				if c > 0.6 and _coup < 0.6 and plat < 20.0 and not marche: Formes.particules(monde.lieu, global_position + global_basis.z * 0.5 + Vector3.UP * 0.8, Color("f6e2bf"), 5, 1.6, 0.045, 0.6)
				_coup = c
			"panier": bg = Vector3(-0.15 + w * 0.3, 0, 0.25); ag = Vector3(-1.25, 0, 0); bd.x -= 0.1
			"lanterne":                              # il écoute, la tête penchée, une main à l'oreille ; et quand quelqu'un sonne, il lève sa lampe
				bd = Vector3(-0.45, 0, -0.12).lerp(Vector3(-2.35 + 0.10 * sin(age * 5.0), 0, -0.30), _haut); ad = Vector3(-0.55, 0, 0).lerp(Vector3(-0.35, 0, 0), _haut)
				bg = Vector3(-0.9, 0, 1.15).lerp(Vector3(-0.2, 0, 0.3), _haut); ag = Vector3(-0.5, 0, -2.0).lerp(Vector3(-0.35, 0, 0), _haut)
				te.z = lerpf(-0.20 + 0.03 * sin(age * 0.9), 0.0, _haut); te.y += lerpf(0.25, 0.0, _haut)
		if _joie > 0.0:                          # il saute, bras en l'air, en regardant ses mains
			_joie -= dt
			_dy = 0.42 * absf(sin(_joie * 6.4))
			bg = Vector3(-0.3, 0, 2.5 + 0.2 * sin(age * 14.0)); bd = Vector3(-0.3, 0, -2.5 - 0.2 * sin(age * 14.0)); ag = Vector3(-0.1, 0, 0); ad = ag; te.x = -0.2; k = 1.0 - exp(-16.0 * dt)
			corps.mine("bouche", 0.8)
			if _joie <= 0.0: corps.mine("bouche", 0.0); corps.mine("sourire", 0.9)
		elif _t_surprise > 0.0:
			_t_surprise -= dt
			bg = Vector3(-1.5, 0, 0.7); bd = Vector3(-1.5, 0, -0.7); ag.x = -1.0; ad.x = -1.0; te.x = -0.25
			corps.mine("humeur", -1.0); corps.mine("bouche", 1.0)
		elif corps.parle > 0.0:
			te.x = 0.08 * sin(age * 7.0)
			if fiche.get("outil", "") not in ["plateau", "accordeon"]: bg = Vector3(-0.75 + 0.35 * sin(age * 5.0), 0, 0.25); ag.x = -1.1 + 0.3 * sin(age * 4.1)
			if qui == "garance": bd = Vector3(-0.75 + 0.35 * sin(age * 5.0), 0, -0.25); ad.x = -1.1 + 0.3 * sin(age * 4.1)
		elif _salut > 0.0 and fiche.get("outil", "") not in ["plateau", "accordeon"]:
			bg = Vector3(0, 0, 2.6 - sin(age * 9.0) * 0.35); ag = Vector3.ZERO       # il fait signe
		elif qui == "garance" and (plat >= 6.0 or tourne != null):                          # elle peint
			bd = Vector3(-1.35 + 0.22 * sin(age * 2.6), 0.2 * sin(age * 1.9), -0.05); ad = Vector3(-0.45 + 0.2 * sin(age * 3.3), 0, 0); te = Vector3(0.05, 0, 0.12 * sin(age * 0.7))
		o["brasG"].vers(bg, k); o["brasD"].vers(bd, k); o["avbrasG"].vers(ag, k); o["avbrasD"].vers(ad, k); o["tete"].vers(te, k)
		o["torse"].vers(to, k)
		o["cuisseG"].vers(Vector3(w, 0, 0), k); o["cuisseD"].vers(Vector3(-w, 0, 0), k)
		if o.has("tibiaG"): o["tibiaG"].vers(Vector3(maxf(0.0, -w) * 0.9, 0, 0), k); o["tibiaD"].vers(Vector3(maxf(0.0, w) * 0.9, 0, 0), k)
		corps.position.y = lerpf(corps.position.y, _dy + 0.035 * absf(cos(_pas)) * _marche, 1.0 - exp(-24.0 * dt))
		corps.vit(dt)

	func _note() -> void:                      # une note de musique s'envole
		var n := Label3D.new()
		n.text = ["♪", "♫"][randi() % 2]
		n.font_size = 96; n.pixel_size = 0.0035; n.outline_size = 24
		n.modulate = Color("8a63d2"); n.outline_modulate = Color("fff6e4")
		n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		monde.lieu.add_child(n)
		n.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 1.35, 0) + global_basis.z * 0.4
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "position", n.position + Vector3(randf_range(-0.7, 0.7), 1.5, 0), 1.7)
		tw.tween_property(n, "modulate:a", 0.0, 1.7).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "outline_modulate:a", 0.0, 1.7).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(n.queue_free)

# ---------------------------------------------------------------- les petits pantins qui jouent à cache-cache
class Enfant extends Node3D:
	var monde
	var id: int
	var corps := Corps.new("pantin_miel", true)
	var age := randf() * 4.0
	func _init(w, o: Dictionary) -> void:
		monde = w
		id = int(o["id"])
	func _ready() -> void:
		add_child(corps)
		Ribambelle.habille(corps, id)
		add_to_group("enfants")
	func _physics_process(dt: float) -> void:
		age += dt
		corps.vit(dt)
		var d: Vector3 = monde.heros.global_position - global_position
		corps.os["tete"].rotation = Vector3(0.35, 0.4 * sin(age * 1.6), 0)
		corps.os["brasG"].rotation = Vector3(-2.2, 0, 0.1); corps.os["avbrasG"].rotation = Vector3(-1.5, 0, 0)
		corps.os["brasD"].rotation = Vector3(-2.2, 0, -0.1); corps.os["avbrasD"].rotation = Vector3(-1.5, 0, 0)
		if d.length() < 1.7 and not monde.occupe and not monde.histoire.scene:
			var bande: Ribambelle = get_tree().get_first_node_in_group("ribambelle")       # trouvé : il se met dans la file (ribambelle.gd)
			if bande == null: return
			bande.trouve(id, global_position, atan2(d.x, d.z))
			queue_free()

# ---------------------------------------------------------------- pots de couleur et pigments
class Pot extends Node3D:
	var monde
	var couleur: String
	var corps := Corps.new("pot", true)
	var age := 0.0
	func _init(w, c: String) -> void:
		monde = w
		couleur = c
	func _ready() -> void:
		corps.teinte = Histoire.TEINTES[couleur]
		add_child(corps)
		corps.scale = Vector3.ONE * 1.7
	func _physics_process(dt: float) -> void:
		age += dt
		corps.rotation.y += 1.4 * dt
		corps.position.y = 0.12 + 0.1 * sin(age * 2.4)
		var d: Vector3 = monde.heros.global_position - global_position
		if absf(d.y) < 1.7 and Vector2(d.x, d.z).length() < 1.1 and not monde.histoire.scene:
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.6, Histoire.TEINTES[couleur], 30, 6.0)
			monde.histoire.pot(couleur)
			queue_free()

class Pigment extends Node3D:                # une goutte de lumière, dans son anneau
	var monde
	var couleur: String
	var cond: String
	var m: Node3D
	var actif := true
	var age := 0.0
	func _init(w, o: Dictionary) -> void:
		monde = w
		couleur = o["couleur"]
		cond = o.get("condition", "")
	static func goutte(parent: Node3D, k: String, e := 1.0) -> MeshInstance3D:
		var mat := Formes.matiere(Histoire.TEINTES[k], 0.9)
		mat.set_shader_parameter("vivant", 2.0)              # (il garde sa couleur, même quand le monde n'en a plus aucune)
		mat.set_shader_parameter("brillant", 1.0)
		var p := []
		for i in 15:
			var a := PI * i / 14.0
			p.append(Vector2(0.62 * sin(a) * (1.0 - 0.5 * i / 14.0), -0.6 * cos(a) + 0.5 * pow(i / 14.0, 3)))
		return Formes.pose(parent, Formes.tour(p, 22), mat, Vector3.ZERO, Vector3.ONE * e)
	func _ready() -> void:
		m = Formes.noeud(self)
		var c: Color = Histoire.TEINTES[couleur]
		goutte(m, couleur)
		var or_ := Formes.matiere(Color("f4d27a"), 0.3)
		or_.set_shader_parameter("vivant", 2.0)
		for k in 2:
			var t := TorusMesh.new()
			t.inner_radius = 1.0 + 0.16 * k
			t.outer_radius = 1.07 + 0.16 * k
			var n := Formes.pose(self, t, or_)
			n.name = "anneau%d" % k
		var l := OmniLight3D.new()
		l.light_color = c.lightened(0.3)
		l.light_energy = 1.5
		l.omni_range = 9.0
		add_child(l)
		actif = cond == "" or monde.condition(cond)
		visible = actif
	func _physics_process(dt: float) -> void:
		age += dt
		m.rotation.y += 1.2 * dt
		m.position.y = 0.12 * sin(age * 1.9)
		get_node("anneau0").rotation = Vector3(age * 0.9, 0, 0.4)
		get_node("anneau1").rotation = Vector3(0.5, 0, age * -0.7)
		if not actif:
			if monde.condition(cond):
				actif = true
				visible = true
				Jeu.son("miroir", 0.7)
				Formes.particules(monde.lieu, global_position, Histoire.TEINTES[couleur], 50, 9.0)
				Jeu.message.emit("Le pigment %s est apparu !" % couleur, 3.0)
			return
		if fmod(age, 0.35) < dt: Formes.particules(monde.lieu, global_position, Histoire.TEINTES[couleur], 2, 2.0, 0.08, 0.8)
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if absf(d.y) < 1.7 and Vector2(d.x, d.z).length() < 1.4 and not monde.occupe and not monde.histoire.scene:
			monde.histoire.pigment(couleur, global_position)
			queue_free()

# ---------------------------------------------------------------- portes, passages, décor sculpté
class Decor extends StaticBody3D:
	var o: Dictionary
	var buisson := false
	var corps: Corps
	var _p := Vector2.ZERO                  # il penche, et il revient : un petit ressort
	var _pv := Vector2.ZERO
	func _init(d: Dictionary) -> void: o = d
	func _ready() -> void:
		var t: float = o.get("taille", 1.0)
		var nom: String = o["nom"]
		if nom == "rocher":                             # trois pierres différentes ; sous terre, celle qui n'a pas de mousse
			var ici := posmod(floori(position.x * 3.7 + position.z * 5.3), 5)
			nom = ["rocher", "rocher_b", "rocher_c", "rocher", "rocher_b"][ici] if not o.has("nue") else "rocher_c"
		elif nom == "buisson": nom = ["buisson", "buisson_c", "buisson_b", "buisson", "buisson_c"][posmod(floori(position.x * 2.9 + position.z * 4.7), 5)]
		buisson = nom.begins_with("buisson") and not o.has("solide")
		set_process(false)
		var c := Corps.new(nom)
		add_child(c)
		corps = c
		c.scale = Vector3.ONE * t
		c.rotation.y = position.x * 1.7
		collision_layer = 1 if o.has("solide") or nom.begins_with("rocher") else 0
		if nom.begins_with("rocher"):                   # une coque par pierre : on bute dedans, on monte dessus
			for q in Corps.charger(nom)["coques"]:
				var s := CollisionShape3D.new()
				var k := ConvexPolygonShape3D.new()
				k.points = PackedVector3Array(q.map(func(x): return Vector3(x[0], x[1], x[2]) * t))
				s.shape = k
				s.rotation.y = c.rotation.y
				add_child(s)
		elif o.has("solide"):
			var s := CollisionShape3D.new()
			var k := CylinderShape3D.new()
			k.radius = float(o["solide"]) * t
			k.height = 3.0 * t
			s.shape = k
			s.position.y = 1.5 * t
			add_child(s)

	func boite() -> AABB:
		var b := AABB()
		for mi in corps.find_children("*", "MeshInstance3D", true, false):
			var q: AABB = mi.global_transform * mi.get_aabb()
			b = q if b.size == Vector3.ZERO else b.merge(q)
		return b
	func secoue(v: Vector3, force: float) -> void:         # Ocre vient de le traverser
		if has_meta("couche"): return
		var d := global_basis.inverse() * v.limit_length(6.0)
		_pv += Vector2(d.x, d.z) * 0.30 * force
		set_process(true)
	func _process(dt: float) -> void:
		dt = minf(dt, 0.03)
		_pv += (-_p * 160.0 - _pv * 7.0) * dt
		_p += _pv * dt
		corps.rotation = Vector3(_p.y, position.x * 1.7, -_p.x)
		if _p.length() < 0.002 and _pv.length() < 0.02: corps.rotation = Vector3(0, position.x * 1.7, 0); set_process(false)

class Porte extends StaticBody3D:             # vers : elle mène quelque part ; sinon, elle reste fermée. timide : elle ne s'ouvre que si on lui tourne le dos
	const DEHORS := ["bourg", "vallee", "jardin", "grandpays", "fete"]
	var monde
	var _dos := 0.0
	var o: Dictionary
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		if o.has("nu"): return                        # (la porte est sculptée avec la maison)
		var c := Corps.new("porte")
		add_child(c)
		c.scale = Vector3.ONE * float(o.get("taille", 1.0))
	func _physics_process(dt: float) -> void:
		var d := to_local(monde.heros.global_position)
		var ouverte: bool = o.has("vers") and (not o.has("cle") or monde.vrai(o["cle"]))
		if ouverte and d.length() < 5.0 and not monde.occupe: Avance.prepare(o["vers"])          # (la pièce se prépare pendant qu'on approche)
		if absf(d.x) > 1.3 or absf(d.y) > 1.2 or d.z > 2.0 or d.z < -0.3 or monde.occupe or monde.histoire.scene: _dos = 0.0; return
		var timide: bool = ouverte and o.has("timide") and not Jeu.fait(o["timide"])
		if timide:
			var avant := _dos
			_dos = _dos + dt if monde.heros.avant().dot(global_basis.z) > 0.4 else 0.0
			if avant < 0.8 and _dos >= 0.8: Jeu.son("grince", 1.1, 0.8)
			ouverte = _dos >= 0.8
			if ouverte: monde.ui.invite(self, "entrer à reculons, sans regarder")
			elif _dos > 0.0: return
		if not (ouverte and timide): monde.ui.invite(self, ("sortir" if o["vers"] in DEHORS and monde.infos.get("interieur", false) else "entrer") if ouverte else ("frapper à la porte" if o.has("nu") else "regarder"))
		if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			if ouverte:
				if o.has("timide"): Jeu.faire(o["timide"])
				if o.has("serrure") and not Jeu.fait(o["serrure"]):                # la première fois : la clé est sur la porte
					Jeu.faire(o["serrure"])
					Jeu.son("cle")
					await monde.histoire.dit([["plume", "Fermé à clé, comme tou... Attends. La clé est sur la porte."], ["plume", "Il y a un petit mot, avec : « Pour Ocre. Entre quand tu veux. »"]])
				Jeu.son("porte")
				monde.aller(o["vers"])
			else:
				if o.has("nu"): Jeu.son("chute", 1.7, 0.7)
				monde.histoire.dit([[o.get("qui", "plume") if Jeu.fait("plume") else "", o.get("texte", "C'est fermé.") if Jeu.pigment("jaune") or not o.has("gris") else o["gris"]]])

class Passage extends Node3D:                 # une zone qui mène ailleurs dès qu'on y marche. planches : elles le ferment, tant qu'on n'est pas venu par l'autre côté
	var monde
	var o: Dictionary
	var _dit := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func ferme() -> bool: return o.has("planches") and not Jeu.fait(o["planches"])
	func _ready() -> void:
		if not ferme(): return
		var bois := Formes.matiere(Color("9a6b42")); var clou := Formes.matiere(Color("4a4356"))
		for k in 4:
			var p := Vector3(0.10 * (k % 2) - 0.05, 0.62 + 0.80 * k, 1.0 + 0.05 * (k % 2)); var a: float = [0.07, -0.16, 0.12, -0.05][k]
			Formes.pose(self, Formes.boite(Vector3(4.3, 0.36, 0.09)), bois, p, Vector3.ONE, Vector3(0, 0, a))
			for s in [-1.0, 1.0]: Formes.pose(self, Formes.boule(0.05, 8), clou, p + Vector3(s * 1.95, s * 1.95 * tan(a), 0.05))
		var c := StaticBody3D.new(); var f := CollisionShape3D.new(); var b := BoxShape3D.new()
		b.size = Vector3(4.4, 4.0, 0.2); f.shape = b; f.position = Vector3(0, 1.9, 1.0); c.set_meta("matiere", "bois"); c.add_child(f); add_child(c)
	func _physics_process(dt: float) -> void:
		var d := to_local(monde.heros.global_position)
		if ferme():
			_dit -= dt
			if _dit <= 0.0 and absf(d.x) < o["l"] and absf(d.y) < 2.5 and d.z > 0.0 and d.z < 2.0 and not monde.occupe: _dit = 14.0; Jeu.message.emit(o.get("dit", "Des planches. Elles ont été clouées de l'autre côté."), 3.5)
			return
		if absf(d.x) < 34.0 and absf(d.z) < 34.0: Avance.prepare(o["vers"])         # (le pays d'à côté se prépare pendant qu'on approche)
		if absf(d.x) < o["l"] and absf(d.y) < 4.0 and absf(d.z) < 0.8 and not monde.occupe and not monde.histoire.scene:
			if o.has("par"): Jeu.faire(o["par"])
			monde.passer(o["vers"], o.get("par", ""))

class Chevalet extends Node3D:                # le dernier tableau, dans la nuit d'avant : encore presque vide
	func _init(_o) -> void: pass
	var mat: ShaderMaterial
	func _ready() -> void:
		mat = Toile.chevalet(self, "vide", 3.6, 2.7)
		get_child(0).add_child(Veille.LanternePeinte.new())

class Cadre extends Node3D:                   # un tableau voilé de la Galerie
	var monde
	var o: Dictionary
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		var q := QuadMesh.new()
		q.size = Vector2(o["l"], o["h"])
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/toile.gdshader")
		mat.set_shader_parameter("image", load("res://assets/textures/toile_voile.png"))
		mat.set_shader_parameter("teinte", Histoire.TEINTES[o["couleur"]])
		Formes.pose(self, q, mat, Vector3(0, o["centre"], 0.05))
	func _physics_process(_dt: float) -> void:
		var d := to_local(monde.heros.global_position)
		if absf(d.x) > 3.0 or d.z > 3.2 or d.z < 0.0 or absf(d.y) > 1.5 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "regarder")
		if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			var p := [["plume", o["texte"]]]
			if o.has("eclats"): p.append(["plume", ("Le voile est encore épais. Trouvons ce pays à pied, et il tombera tout seul. Ou bien il s'usera : %d éclats. On en a %d." if o.has("pied") else "Le voile est encore épais. Il s'envolera quand on aura %d éclats. On en a %d.") % [int(o["eclats"]), Jeu.total_eclats()] if Jeu.total_eclats() < int(o["eclats"]) else o.get("attend", "...")])
			monde.histoire.dit(p)

# ---------------------------------------------------------------- ce qui tourne
class Engrenage extends AnimatableBody3D:
	var vit: float
	var taille: float
	func _init(_w, o: Dictionary) -> void:
		vit = o["vitesse"]
		taille = o["taille"]
	func _ready() -> void:
		sync_to_physics = false
		collision_layer = 1
		collision_mask = 0
		var c := Corps.new("engrenage")
		add_child(c)
		c.scale = Vector3(taille, 1.0, taille)
		var s := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 3.1 * taille
		k.height = 0.44
		s.shape = k
		add_child(s)
	func _physics_process(dt: float) -> void: rotate_y(vit * dt)

class Roue extends Node3D:                    # la roue du moulin : ses planches restent à plat et portent Ocre
	var r: float
	var planches: Array[AnimatableBody3D] = []
	var rayons: Node3D
	var a := 0.0
	var tourne := false
	var monde
	var riviere := false               # celle du moulin du Grand Pays ne tourne que si la rivière coule (parcelles.gd)
	func _init(w, o: Dictionary) -> void: monde = w; r = o["r"]; riviere = o.get("eau", "") == "riviere"
	func _ready() -> void:
		tourne = Jeu.pigment("bleu")
		rayons = Formes.noeud(self)
		var bois := Formes.matiere(Color("a8643a"))
		var fonce := Formes.matiere(Color("6b3f22"))
		for s in [-0.55, 0.55]:
			var t := TorusMesh.new()
			t.inner_radius = r - 0.28
			t.outer_radius = r - 0.02
			t.rings = 48
			t.ring_segments = 8
			Formes.pose(rayons, t, bois, Vector3(s, 0, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
			for i in 4: Formes.pose(rayons, Formes.boite(Vector3(0.16, r * 2 - 0.3, 0.22)), fonce, Vector3(s, 0, 0), Vector3.ONE, Vector3(TAU * i / 8, 0, 0))
		Formes.pose(rayons, Formes.cylindre(0.5, 0.5, 1.7, 16), bois, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2))
		for i in 8:
			var p := AnimatableBody3D.new()
			p.sync_to_physics = false
			p.collision_layer = 1
			p.collision_mask = 0
			var c := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(1.7, 0.2, 1.7)
			c.shape = b
			p.add_child(c)
			Formes.pose(p, Formes.boite(b.size), bois)
			add_child(p)
			planches.append(p)
		_physics_process(0.0)
	func _physics_process(dt: float) -> void:
		if riviere: tourne = monde.parcelles != null and monde.parcelles.niveau > 0.75
		if tourne: a -= TAU / 24.0 * dt
		elif dt > 0.0: return
		rayons.rotation.x = -a
		for i in 8:
			var b := a + TAU * i / 8.0
			planches[i].position = Vector3(0, sin(b) * r, cos(b) * r)

# ---------------------------------------------------------------- les miroirs endormis
class Miroir extends Node3D:
	var monde
	var id: int
	var rayon := 1.1
	var glace: ShaderMaterial
	var disque: Node3D
	var o: Dictionary
	var _dit := -99.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
		id = int(o["id"])
	func pret() -> bool: return not o.has("pret") or Jeu.fait(o["pret"]) or Jeu.a("miroirs", monde.nom, id)
	func pret_() -> void:                        # son aventure est finie : il ouvre un œil, il attend le coup
		if Jeu.a("miroirs", monde.nom, id): return
		glace.set_shader_parameter("teinte", Color("dfe9f2"))
		glace.set_shader_parameter("lueur", 0.45)
		glace.set_shader_parameter("brillant", 1.0)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.3, Color("eef3fa"), 16, 4.0, 0.08, 0.7, true)
	func tain(n: int) -> void: if not pret(): glace.set_shader_parameter("teinte", Color("6f7480").lerp(Color("dfe9f2"), n / 3.0))
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("miroirs")
		disque = Formes.noeud(self)
		Formes.pose(disque, Formes.cylindre(1.35, 1.35, 0.09, 28), Formes.matiere(Color("e0a92e")), Vector3(0, 0.03, 0))
		glace = Formes.matiere(Color("8a8f9c"), 0.0, false)
		Formes.pose(disque, Formes.cylindre(1.15, 1.15, 0.04, 28), glace, Vector3(0, 0.07, 0))
		if Jeu.a("miroirs", monde.nom, id): _eveille()
		elif o.has("pret") and pret(): pret_()
		elif id == 1: tain(ObjetsG.gueries())
	func _eveille() -> void:
		glace.set_shader_parameter("teinte", Color("8fe0f2"))
		glace.set_shader_parameter("lueur", 0.7)
		var r := MeshInstance3D.new()
		r.mesh = Formes.cylindre(0.9, 1.1, 40.0, 20)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.7, 0.95, 1.0, 0.16)
		r.material_override = m
		r.position.y = 20.0
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
	func frappe(genre: String, _h) -> void:
		if genre != "pilon" or Jeu.a("miroirs", monde.nom, id): return
		if not pret():
			Jeu.son("verre", 0.7, 0.8)
			Jeu.message.emit(o.get("refus", "Il dort trop bien."), 3.4)
			return
		Jeu.noter("miroirs", monde.nom, id)
		Jeu.son("miroir")
		_eveille()
		Formes.particules(monde.lieu, global_position, Color("8fe0f2"), 26, 8.0)
		var n := Jeu.nombre("miroirs", monde.nom)
		if n >= 3 and monde.nom == "vallee" and not Jeu.pigment("bleu"): monde.histoire.marine_lumieres.call_deferred()
		else: Jeu.message.emit("Un miroir s'éveille ! %d / 3" % n, 2.0)

# ---------------------------------------------------------------- caisses, arbres
class Caisse extends StaticBody3D:
	var monde
	var rayon := 0.7
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("frappable")
		collision_layer = 1
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3.ONE * 1.1
		c.shape = b
		c.position.y = 0.55
		add_child(c)
		add_child(Corps.new("caisse"))
	func frappe(_genre: String, _h) -> void:
		if is_queued_for_deletion(): return
		Jeu.son("chute", 1.5)
		Jeu.son("splotch", 1.6, 0.4)
		for q in 9:                                       # les planches volent, tombent, et rentrent dans le papier
			var m := Formes.pose(monde.lieu, Formes.boite(Vector3(0.22, 0.05, randf_range(0.5, 0.95))), Formes.matiere(Color("d79a55") if q % 3 else Color("9a6132")), Vector3.ZERO)
			m.global_position = global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 0.9), randf_range(-0.4, 0.4))
			var a := TAU * q / 9.0 + randf() * 0.5
			var but := global_position + Vector3(cos(a) * randf_range(1.0, 1.9), 0.04, sin(a) * randf_range(1.0, 1.9))
			var tw := m.create_tween()
			tw.tween_method(func(k: float): m.global_position = m.global_position.lerp(but, k) + Vector3.UP * (0.20 * (1.0 - k)), 0.0, 1.0, 0.45)
			tw.parallel().tween_property(m, "rotation", Vector3(TAU * (q % 2), randf() * TAU, 0.0), 0.45)
			tw.tween_interval(0.5)
			tw.tween_property(m, "scale", Vector3.ONE * 0.02, 0.3)
			tw.tween_callback(m.queue_free)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.8, 3)
		remove_from_group("frappable")
		queue_free()

# ---------------------------------------------------------------- la toile : on saute dedans
class Toile extends Node3D:
	var monde
	var vers: String
	var l := 3.6
	var h := 2.7
	var y := 2.2
	var mur := false                   # accrochée à un mur de la Galerie, sans chevalet
	var mat: ShaderMaterial
	var onde := 0.0
	var pousse := 0.0                  # depuis combien de temps on marche contre elle
	func _init(w, o: Dictionary) -> void:
		monde = w
		vers = o["vers"]
		mur = o.has("l")
		if mur:
			l = o["l"]; h = o["h"]; y = o["centre"]
	static func chevalet(n: Node3D, image: String, l_: float, h_: float) -> ShaderMaterial:
		var bois := Formes.matiere(Color("a8703c"))
		var or_ := Formes.matiere(Color("e0a92e"))
		var c := Formes.noeud(n, Vector3(0, 2.2, 0))
		var m := _toile(c, image, l_, h_)
		Formes.pose(c, Formes.boite(Vector3(l_, h_, 0.06)), bois, Vector3(0, 0, -0.05))
		for s in [-1, 1]:
			Formes.pose(c, Formes.boite(Vector3(0.2, h_ + 0.4, 0.2)), or_, Vector3(s * (l_ / 2 + 0.08), 0, 0))
			Formes.pose(c, Formes.boite(Vector3(l_ + 0.36, 0.2, 0.2)), or_, Vector3(0, s * (h_ / 2 + 0.08), 0))
			Formes.pose(n, Formes.boite(Vector3(0.14, 4.4, 0.14)), bois, Vector3(s * 1.2, 2.1, -0.4), Vector3.ONE, Vector3(-0.09, 0, s * 0.12))
		Formes.pose(n, Formes.boite(Vector3(l_ * 0.8, 0.14, 0.4)), bois, Vector3(0, 0.72, 0.0))
		Formes.pose(n, Formes.boite(Vector3(0.14, 4.3, 0.14)), bois, Vector3(0, 2.0, -1.0), Vector3.ONE, Vector3(0.22, 0, 0))
		planche(n, Vector3(l_ + 0.3, h_ / 2 + 2.4, 0.24), Vector3(0, (h_ / 2 + 2.4) / 2.0, -0.12))
		planche(n, Vector3(0.3, 2.4, 1.1), Vector3(0, 1.2, -0.75))
		c.add_to_group("chevalets")
		return m
	static func planche(n: Node3D, taille: Vector3, p: Vector3) -> StaticBody3D:      # du solide, là où l'on voit du bois et de la toile
		var c := StaticBody3D.new()
		c.collision_layer = 1; c.collision_mask = 0
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = taille
		cs.shape = b
		c.position = p
		c.add_child(cs)
		n.add_child(c)
		return c
	static func _toile(n: Node3D, image: String, l_: float, h_: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/toile.gdshader")
		m.set_shader_parameter("image", load("res://assets/textures/toile_%s.png" % image))
		var q := QuadMesh.new()
		q.size = Vector2(l_, h_)
		Formes.pose(n, q, m, Vector3(0, 0, 0.05))
		return m
	func _ready() -> void:
		add_to_group("toiles")
		mat = _toile(Formes.noeud(self, Vector3(0, y, 0)), vers, l, h) if mur else chevalet(self, vers, l, h)
	func _physics_process(dt: float) -> void:
		onde = move_toward(onde, 0.0, dt * 0.7)
		var q: Vector3 = to_local(monde.heros.global_position + Vector3.UP * 0.75)
		_aide(q, dt)
		if absf(q.x) < l / 2 and q.y - y < h / 2 + 0.2 and q.y - y > -h / 2 - (1.3 if mur else 0.2) and q.z < (1.0 if mur else 0.75) and q.z > -0.5 and not monde.occupe and not monde.histoire.scene and monde.heros.etat != Heros.E.SOL:
			mat.set_shader_parameter("point", Vector2(q.x / l + 0.5, 0.5 - (q.y - y) / h))
			onde = 1.0
			monde.heros.visible = false
			monde.aller(vers)
		mat.set_shader_parameter("rides", onde)
	func _aide(q: Vector3, dt: float) -> void:             # on marche contre la toile sans sauter : Ocre comprend, et saute tout seul
		var h_: Heros = monde.heros
		var devant := absf(q.x) < l / 2 - 0.1 and q.z > 0.0 and q.z < 1.35 and absf(q.y - 0.75) < 0.7
		if not devant or h_.etat != Heros.E.SOL or not h_.controle or monde.occupe or monde.histoire.scene or -global_basis.z.normalized().dot(h_._voulu()) < 0.55: pousse = 0.0; return
		pousse += dt
		if pousse < (0.35 if mur else 0.02): return          # (sous un chevalet, rien n'arrête : il passerait dessous)
		pousse = 0.0
		h_._saute(Heros.SAUT_1, -global_basis.z.normalized() * 3.0, "saut", false)
		Jeu.son("saut")

class Sortie extends Node3D:
	var monde
	var o: Dictionary
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		var t := Toile.new(monde, o)
		t.rotation.y = PI
		add_child(t)
