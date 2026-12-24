class_name Chantiers
# Les chantiers du bourg : ce que les perles réparent. Un habitant a dessiné quelque chose qui n'existe pas encore ; on paie, et ça se construit pour de bon.
# Un panneau par chantier (genre « chantier »), et ce qu'on y fait une fois construit (genre « ouvrage »). Les formes sculptées : outils/bourg.py (portique, kiosque, tonnelle).

const TOUS := [
	{"k": "balancoire", "nom": "La grande balançoire", "qui": "miel", "couleur": "jaune", "prix": 12, "bati": "portique",
		"mot": ["Un dessin d'enfant, très appuyé : une planche, deux cordes, et le lac avec un grand « PLOUF ».", "« On veut une balançoire. Une GRANDE. J'ai compté les planches qui manquent, ça fait 12 perles. Signé : nous cinq. »"],
		"fini": [["miel", "Elle est... elle est ÉNORME."], ["miel", "Assieds-toi, pousse avec tes jambes, et saute au bon moment. Le record, c'est zéro. Personne n'a osé !"]],
		"quoi": "Prends de l'élan, puis saute : elle vise le lac."},
	{"k": "robinets", "nom": "La fontaine aux trois robinets", "qui": "azur", "couleur": "bleu", "prix": 18,
		"mot": ["Un plan de la fontaine, tout délavé. Trois robinets y sont entourés, deux fois.", "« Elle coule, mais elle ne sait faire que du bleu. J'ai retrouvé les vieux robinets. Il manque 18 perles pour les joints. — Azur »"],
		"fini": [["azur", "Un robinet par couleur. Approche-toi : tes pots se remplissent tout seuls."], ["azur", "Garance les avait dessinés tous les trois, tu sais. Puis elle les avait rangés, et oubliés."]],
		"quoi": "Reste près de la fontaine : elle remplit tes pots."},
	{"k": "tonnelle", "nom": "Le banc d'Olive", "qui": "olive", "couleur": "vert", "prix": 22, "bati": "tonnelle",
		"mot": ["Un banc, des feuilles au-dessus, et le trait qui tremble un peu.", "« Je voudrais regarder le soir tomber. Il ne tombe jamais, ici : personne ne s'assoit pour l'attendre. 22 perles, si tu les as. — Olive »"],
		"fini": [["olive", "Oh. Il est exactement comme je l'avais tremblé."], ["olive", "Assieds-toi un moment. Si tu attends assez, le soir vient. Et puis la nuit. Et puis, à force, le matin."]],
		"quoi": "Assieds-toi, et choisis l'heure qu'il est."},
	{"k": "manege", "nom": "Le petit manège", "qui": "carmin", "couleur": "rouge", "prix": 28,
		"mot": ["Deux écritures se disputent la même feuille.", "« Un manège. Il ira VITE. 28 perles pour les engrenages. — Carmin »", "Et dessous, tout petit : « Pas trop vite. — Vermeil »"],
		"fini": [["carmin", "Il tourne ! Et encore, je l'ai bridé."], ["vermeil", "Mesdames et messieurs, le pompon ! Celui qui l'attrape a gagné... eh bien, le pompon !"]],
		"quoi": "Monte, et saute pour attraper le pompon au passage."},
	{"k": "maison", "nom": "La maison de l'apprenti", "qui": "safran", "couleur": "orange", "prix": 40,
		"mot": ["« MAISON À FINIR. Il y a des murs et un toit. Il manque un lit, une table, et quelqu'un. »", "« Pour la serrure, ne t'en fais pas : la clé est à mon clou depuis toujours. 40 perles pour les meubles. — Safran »"],
		"fini": [["safran", "Tiens. La clé en étoile. Garance me l'avait laissée : « Pour le jour où il voudra un chez-lui. »"], ["plume", "On a une maison ? ON A UNE MAISON !"]],
		"quoi": "Tes pinceaux, tes chapeaux, tes croquis : tout y a sa place. Et on vient te voir."},
	{"k": "kiosque", "nom": "Le kiosque à musique", "qui": "prune", "couleur": "violet", "prix": 34, "bati": "kiosque",
		"mot": ["Une partition. Les notes y sont, mais elles sont posées par terre, faute de toit.", "« J'ai retrouvé toutes mes notes. Il me reste à savoir où les mettre. Un kiosque : 34 perles. — Prune »"],
		"fini": [["prune", "Oh, l'écho ! Écoute l'écho !"], ["prune", "Demande-moi un air, celui que tu veux. Tout le bourg l'entendra."]],
		"quoi": "Choisis la musique du bourg, au pupitre."},
]
const PALIERS := [Color("ffcb3d"), Color("4fa3e0"), Color("8cc061"), Color("f2553d"), Color("f58a2f"), Color("9a70d0")]

const GENRES := ["chantier", "ouvrage", "rangement", "mur_croquis", "lit_ocre", "miroir_ocre", "visite"]
static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"chantier": return Panneau.new(monde, o)
		"ouvrage": return ouvrage(o, monde)
		"rangement": return Rangement.new(monde, o)
		"mur_croquis": return Mur.new(monde, o)
		"lit_ocre": return Lit.new(monde, o)
		"miroir_ocre": return Glace.new(monde, o)
		"visite": return Visite.new(monde, o)
	return null
static func ouvrage(o: Dictionary, monde) -> Node3D:
	if not Jeu.fait("chantier_" + o["quoi"]): return Terrain.new(monde, o)
	match o["quoi"]:
		"balancoire": return Balancoire.new(monde, o)
		"robinets": return Robinets.new(monde, o)
		"tonnelle": return Banc.new(monde, o)
		"manege": return Manege.new(monde, o)
		"kiosque": return Kiosque.new(monde, o)
		"maison": return Enseigne.new(monde, o)
	return null

static func fiche(k: String) -> Dictionary: return TOUS[TOUS.find_custom(func(q): return q["k"] == k)]
static func ouvert(k: String) -> bool: return Jeu.a_couleur(fiche(k)["couleur"]) and Jeu.fait("safran_vu") and not (Jeu.fait("blanc_bourg") and not Jeu.fait("bourg_sauve"))
static func faits() -> int: return TOUS.filter(func(q): return Jeu.fait("chantier_" + q["k"])).size()
static func dit_carnet() -> String:
	var n := faits()
	if n == TOUS.size(): return "Les six chantiers du bourg sont finis. On vient de loin pour les voir."
	var l := TOUS.filter(func(q): return ouvert(q["k"]) and not Jeu.fait("chantier_" + q["k"]))
	if l.is_empty(): return "Les chantiers du bourg : %d sur %d. Une nouvelle couleur donnera des idées à quelqu'un." % [n, TOUS.size()] if n > 0 else ""
	return "Un chantier attend au bourg : %s (%d perles)." % [l[0]["nom"].to_lower(), l[0]["prix"]]

# --------------------------------------------------------------------------- le panneau : un chevalet, un croquis, des planches
class Panneau extends StaticBody3D:
	var monde
	var o: Dictionary
	var f: Dictionary
	var _la := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
		f = Chantiers.fiche(d["quoi"])
	func _ready() -> void:
		add_to_group("chantiers")
		collision_layer = 0
		visible = false
	func _montre() -> void:
		_la = true
		visible = true
		collision_layer = 1
		var bois := Formes.matiere(Color("b9774a")); var clair := Formes.matiere(Color("e0b27a")); var pap := Formes.matiere(Color("fbf1da"), 0.08)
		for x in [-1, 1]: Formes.pose(self, Formes.cylindre(0.045, 0.035, 1.75, 8), bois, Vector3(x * 0.42, 0.84, 0.02), Vector3.ONE, Vector3(-0.10, 0, x * -0.12))
		Formes.pose(self, Formes.cylindre(0.045, 0.035, 1.6, 8), bois, Vector3(0, 0.76, -0.38), Vector3.ONE, Vector3(0.36, 0, 0))
		Formes.pose(self, Formes.boite(Vector3(1.24, 0.07, 0.16)), bois, Vector3(0, 0.62, 0.10))
		var t := Formes.noeud(self, Vector3(0, 1.10, 0.10))
		t.rotation.x = -0.12
		Formes.pose(t, Formes.boite(Vector3(1.26, 0.94, 0.05)), clair)
		Formes.pose(t, Formes.boite(Vector3(1.16, 0.84, 0.02)), pap, Vector3(0, 0, 0.03))
		var img := "res://assets/textures/chantier_%s.webp" % o["quoi"]
		if ResourceLoader.exists(img):
			var q := QuadMesh.new()
			q.size = Vector2(1.10, 0.78)
			Formes.pose(t, q, ObjetsH.feuille(load(img)), Vector3(0, 0, 0.045)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for x in [-0.52, 0.52]: Formes.pose(t, Formes.boule(0.035, 8), Formes.matiere(Color("e2564a")), Vector3(x, 0.37, 0.05))
		Formes.pose(self, Formes.boule(0.085, 12), Formes.matiere(Chantiers.PALIERS[Chantiers.TOUS.find(f)], 0.3), Vector3(0, 1.68, 0.02))
		if o["quoi"] != "maison":                # le tas de planches, et le seau
			for k in 6: Formes.pose(self, Formes.boite(Vector3(1.5, 0.07, 0.20)), clair if k % 2 else bois, Vector3(1.55 + 0.04 * (k % 3), 0.05 + 0.075 * floorf(k / 2.0), -0.14 + 0.26 * (k % 2)), Vector3.ONE, Vector3(0, 0.05 * (k - 2), 0))
			Formes.pose(self, Formes.tour([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.20, 0.32), Vector2(0.17, 0.32), Vector2(0.14, 0.06), Vector2(0, 0.06)], 14), Formes.matiere(Color("7a8aa0")), Vector3(-1.0, 0, 0.1))
		var c := CollisionShape3D.new()
		var k := BoxShape3D.new()
		k.size = Vector3(1.2, 1.6, 0.4)
		c.shape = k
		c.position = Vector3(0, 0.8, -0.05)
		add_child(c)
	func _physics_process(_dt: float) -> void:
		if not _la:
			if Chantiers.ouvert(o["quoi"]) and not Jeu.fait("chantier_" + o["quoi"]): _montre()
			else: return
		var d := to_local(monde.heros.global_position)
		if absf(d.y) > 1.5 or monde.occupe or monde.histoire.scene: return
		if not Jeu.fait("vu_chantier") and d.length() < 11.0 and monde.heros.etat == Heros.E.SOL: _presente(); return
		if absf(d.x) > 1.4 or d.z > 2.4 or d.z < -0.2: return
		monde.ui.invite(self, "lire")
		if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): lit()
	func _presente() -> void:
		Jeu.faire("vu_chantier")
		monde.histoire._debut()
		var p := global_position + Vector3.UP * 1.1
		monde.histoire.plan(p + global_basis.z * 3.6 + global_basis.x * 1.2 + Vector3.UP * 0.6, p)
		await monde.histoire.attend(0.8)
		await monde.histoire.dit([["plume", "Tiens, un chevalet. Avec un dessin de quelque chose... qui n'existe pas."], ["plume", "Et un prix, en perles ! Dis, si on payait, tu crois que ça deviendrait vrai ?"]])
		monde.histoire._fin()
		monde.cam.derriere()
	func lit() -> void:
		var his = monde.histoire
		his._debut()
		var p := global_position + Vector3.UP * 1.1
		his.plan(p + global_basis.z * 2.7 + Vector3.UP * 0.25, p + Vector3.DOWN * 0.18)
		await his.dit(f["mot"].map(func(x): return ["", x]))
		var a := int(Jeu.partie["bocal"])
		if a < f["prix"]:
			await his.dit([["plume", "Il nous manque %d perle%s. On reviendra !" % [f["prix"] - a, "s" if f["prix"] - a > 1 else ""]]])
			his._fin(); return
		var r: int = await monde.ui.choix("", "%s, pour %d perles. (Tu en as %d.)" % [f["nom"], f["prix"], a], ["Donner %d perles" % f["prix"], "Pas maintenant"])
		if r != 0: his._fin(); return
		await construit()
	func construit() -> void:
		var his = monde.histoire
		var h: Heros = monde.heros
		var k: String = f["k"]
		Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) - int(f["prix"])
		Jeu.son("vermillon")
		Jeu.compte_change.emit()
		var site: Node3D = null
		for x in get_tree().get_nodes_in_group("ouvrages"): if x.o["quoi"] == k: site = x
		var c := site.global_position
		var r := float(site.o["r"])
		h.controle = false
		# Ocre se met à l'abri, à côté du panneau
		h.placer(global_position + global_basis.z * 1.5 + Vector3.UP * 0.3, rotation.y + PI)
		var dir := (global_position - c) * Vector3(1, 0, 1)
		dir = dir.normalized() if dir.length() > 0.5 and k != "robinets" else global_basis.z
		if k == "maison": dir = global_basis.z.rotated(Vector3.UP, 0.25)
		var l := maxf(8.0, r * 2.7)
		var haut: float = {"balancoire": 3.6, "kiosque": 3.4, "manege": 3.0}.get(k, 1.6)
		his.vol(his.vue(c + dir * l + Vector3.UP * (haut + 3.4), c + Vector3.UP * haut), his.vue(c + dir.rotated(Vector3.UP, 0.4) * (l * 0.92) + Vector3.UP * (haut + 2.4), c + Vector3.UP * haut), 6.0)
		for i in 9:                              # on tape, on scie, on ne voit rien : c'est le métier
			Jeu.son("pilon", 1.2 + 0.08 * (i % 3), 0.45)
			for j in 3:
				var a := randf() * TAU
				Formes.particules(monde.lieu, c + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, maxf(r, 1.8) * 0.7) + Vector3.UP * randf_range(0.4, haut), [Color("f3e6cf"), Color("e0b27a"), Color("fff8ea")][j], 9, 3.4, 0.26, 0.9)
			await his.attend(0.24)
		Jeu.faire("chantier_" + k)
		visible = false; collision_layer = 0
		var neuf := []
		if f.has("bati"): neuf.append(monde.bati_tardif(f["bati"]))
		var n := Chantiers.ouvrage(site.o, monde)
		n.position = site.position; n.rotation = site.rotation
		site.queue_free()
		monde.lieu.add_child(n)
		neuf.append(n)
		if not Jeu.vite and k != "robinets" and k != "maison":
			for x in neuf:
				var tw := create_tween()
				tw.tween_method(func(q: float): _dresse(x, c, q), 0.02, 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if k == "kiosque": for x in get_tree().get_nodes_in_group("pantins"): if x.qui == "prune": x._au_kiosque()
		Jeu.son("cadeau")
		monde.cam.secoue(0.25)
		Formes.particules(monde.lieu, c + Vector3.UP * haut, Color("ffd84a"), 40, 8.0, 0.14, 1.2)
		monde.ui.banniere(f["nom"], Chantiers.PALIERS[Chantiers.TOUS.find(f)].darkened(0.1), "les chantiers du bourg   %d / %d" % [Chantiers.faits(), Chantiers.TOUS.size()])
		await his.attend(2.6)
		await his.dit(f["fini"])
		monde.ui.nouveau("Au bourg", f["nom"], "", f["quoi"])
		if Chantiers.faits() == Chantiers.TOUS.size(): await _tous()
		his._fin()
		monde.cam.derriere()
		Jeu.sauver()
		queue_free()
	func _dresse(x, c: Vector3, q: float) -> void:             # il pousse du sol (un bâti a son origine au milieu du monde)
		if not is_instance_valid(x): return
		x.scale.y = maxf(0.02, q)
		if x.has_meta("decor"): x.position.y = c.y * (1.0 - q)
	func _tous() -> void:
		var his = monde.histoire
		his.vol(his.vue(Vector3(26, 22, 58), Vector3(0, 2, 20)), his.vue(Vector3(-24, 20, 52), Vector3(0, 2, 10)), 9.0)
		for i in 6:
			Formes.fusee(monde.lieu, Vector3(randf_range(-20, 20), 18, randf_range(0, 40)), Chantiers.PALIERS[i])
			Jeu.son("fusee", 1.0, 0.7)
			await his.attend(0.35)
		await his.dit([["safran", "Six dessins qui n'existaient pas. Et maintenant, on s'assoit dessus, on tourne dedans, on dort dessous."], ["safran", "Garance a peint ce bourg. Mais celui-là, d'en ce moment... c'est toi qui l'as fini."]])
		Habitants.donner({"vie": 1}, monde)

# --------------------------------------------------------------------------- tant que rien n'est construit : quatre piquets et une ficelle
class Terrain extends Node3D:
	var monde
	var o: Dictionary
	var _la := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void: add_to_group("ouvrages")
	func _physics_process(_dt: float) -> void:
		if _la or float(o["r"]) <= 0.0 or not Chantiers.ouvert(o["quoi"]): return
		if ObjetsH.sol(monde, global_position + Vector3(1, 0, 1), 6.0, 14.0) == Vector3.INF: return      # (le sol n'est pas encore là)
		_la = true
		var bois := Formes.matiere(Color("c98a5a")); var fil := Formes.matiere(Color("e2564a"), 0.1, false)
		var r := float(o["r"]) * 0.62
		var n := 6
		var pts: Array[Vector3] = []
		for i in n:
			var p := ObjetsH.sol(monde, to_global(Vector3(cos(TAU * i / n) * r, 0, sin(TAU * i / n) * r)), 6.0, 14.0)
			pts.append(to_local(p) if p != Vector3.INF else Vector3(cos(TAU * i / n) * r, 0, sin(TAU * i / n) * r))
			Formes.pose(self, Formes.cylindre(0.05, 0.035, 0.7, 7), bois, pts[-1] + Vector3.UP * 0.28, Vector3.ONE, Vector3(0.08 * sin(i * 2.1), 0, 0.10 * cos(i * 1.7)))
		for i in n:
			var a := pts[i] + Vector3.UP * 0.52; var b := pts[(i + 1) % n] + Vector3.UP * 0.52
			var m := Formes.pose(self, Formes.cylindre(0.014, 0.014, a.distance_to(b), 5), fil, (a + b) / 2)
			m.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --------------------------------------------------------------------------- 1. la grande balançoire : on prend de l'élan, et on saute dans le lac
class Balancoire extends Node3D:
	const AXE := 7.4
	const L := 6.75                          # la longueur des cordes
	const G := 15.0
	const MAXI := 1.16
	var monde
	var o: Dictionary
	var bras: Node3D
	var a := 0.05
	var w := 0.0
	var dessus := false
	var age := 0.0
	var _vole := false                       # il a sauté : on mesure
	var _dt_vol := 0.0
	var dernier := 0.0
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		add_to_group("balancoire")
		bras = Formes.noeud(self, Vector3(0, AXE, 0))
		var corde := Formes.matiere(Color("e9d6ae")); var bois := Formes.matiere(Color("c4553d"))
		for x in [-0.62, 0.62]:
			Formes.pose(bras, Formes.cylindre(0.035, 0.035, L, 8), corde, Vector3(x, -L / 2, 0))
			for k in 3: Formes.pose(bras, Formes.boule(0.07, 10), Formes.matiere([Color("f2b63c"), Color("4f86c8"), Color("6cb04a")][k]), Vector3(x, -L + 0.5 + 0.16 * k, 0))
		Formes.pose(bras, Formes.boite(Vector3(1.55, 0.10, 0.52)), bois, Vector3(0, -L, 0))
	func planche() -> Vector3: return bras.to_global(Vector3(0, -L + 0.05, 0))
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		if dessus:
			var s := Input.get_axis("arriere", "avant") if not has_meta("barre") else float(get_meta("barre"))
			if s * w > 0.0 or absf(w) < 0.05: w += signf(s) * absf(s) * 2.1 * dt
		w += (-G / L * sin(a) - (0.05 if dessus else 0.35) * w) * dt
		if not dessus and absf(a) < 0.05: w += 0.03 * sin(age * 0.9) * dt
		a += w * dt
		if absf(a) > MAXI: a = signf(a) * MAXI; w = 0.0
		bras.rotation.x = -a                       # (vers +z : le lac)
		if _vole: _mesure(dt)
		if not dessus:
			var d := to_local(h.global_position)
			if absf(d.x) > 1.6 or absf(d.z - sin(a) * L) > 1.7 or d.y > 1.8 or d.y < -1.0 or monde.occupe or monde.histoire.scene: return
			monde.ui.invite(self, "s'asseoir")
			if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monte()
			return
		h.vh = Vector3.ZERO; h.vy = 0.0; h.v = 0.0; h.velocity = Vector3.ZERO
		if h.etat != Heros.E.SOL: h._va(Heros.E.SOL)
		h.global_position = planche() - bras.global_basis.y * 0.42 + bras.global_basis.z * 0.10
		h.cap = global_rotation.y
		h.modele.geste = "assis"
		h.modele.rotation.x = -a * 0.9
		_camera(dt)
		if Input.is_action_just_pressed("saut") and age > 0.3: saute()
		elif Input.is_action_just_pressed("bas") or Input.is_action_just_pressed("parler") and age > 0.5: descend()
	var _cam := Transform3D()
	func _vue() -> Transform3D:
		var o_ := to_global(Vector3(0.6, 5.4, -1.0)); var de := to_global(Vector3(3.2, 6.6, -9.0))      # (la colline est juste derrière : on reste devant elle)
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o_, de, 1))
		if not r.is_empty(): de = r.position + (o_ - de).normalized() * 0.9
		return monde.histoire.vue(de, to_global(Vector3(-0.4, 2.4 + 0.8 * a, 6.0 + 2.0 * sin(a))))
	func _camera(dt: float) -> void:
		_cam = _cam.interpolate_with(_vue(), 1.0 - exp(-5.0 * dt))
		monde.cam.fixe = _cam
	func monte() -> void:
		dessus = true
		age = 0.0
		monde.histoire.scene = true
		monde.heros.controle = false
		_cam = monde.cam.global_transform
		Jeu.son("boing", 0.7, 0.4)
		Jeu.message.emit("Avant, arrière, en rythme : prends de l'élan.  Saut : lâche tout !", 4.0)
	func _lache() -> void:
		dessus = false
		monde.heros.modele.geste = ""
		monde.heros.modele.rotation.x = 0.0
		monde.cam.fixe = null
		monde.histoire.scene = false
		monde.heros.controle = true
	func descend() -> void:
		_lache()
		monde.heros.placer(to_global(Vector3(0, 0.4, 1.4 if a < 0.4 else -1.4)), global_rotation.y)
	func saute() -> void:
		var h: Heros = monde.heros
		_lache()
		var f := global_basis.z
		h.global_position = planche() + Vector3.UP * 0.25
		h.cap = global_rotation.y
		var u := absf(w) * L * signf(w)
		var devant := clampf(u * cos(a) * 1.75, -8.0, 19.0)
		var haut := clampf(6.5 + u * sin(a) * 1.75, 6.0, 17.0)
		h.rang = 0
		h._saute(haut, f * devant, "long", false)
		h.vh = f * devant
		_vole = devant > 3.0
		_dt_vol = 0.0
		Jeu.son("saut2", 0.85); Jeu.son("elan", 0.9)
		monde.cam.derriere()
	func _mesure(dt: float) -> void:
		var h: Heros = monde.heros
		_dt_vol += dt
		if _dt_vol < 0.25 or h.etat == Heros.E.AIR and _dt_vol < 6.0: return
		_vole = false
		var d := Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length()
		dernier = d
		if not Jeu.partie.has("records"): Jeu.partie["records"] = {}
		var r := float(Jeu.partie["records"].get("balancoire", 0.0))
		if d > r + 0.05:
			Jeu.partie["records"]["balancoire"] = d
			Jeu.message.emit("%.1f mètres : nouveau record !" % d, 3.4)
			Jeu.son("ping", 1.2)
		else: Jeu.message.emit("%.1f mètres.  Le record : %.1f" % [d, r], 3.0)
		if d >= 24.0 and not Jeu.fait("grand_vol"):
			Jeu.faire("grand_vol")
			Habitants.donner({"perles": 4}, monde)
			if h.etat in [Heros.E.SOL, Heros.E.NAGE] and not monde.histoire.scene: monde.histoire.dit([["miel", "VINGT-QUATRE MÈTRES ! J'ai compté ! J'ai compté deux fois ! Tiens, c'est le prix du concours. Il n'y avait pas de concours. Maintenant, si."]])
		Jeu.sauver()

# --------------------------------------------------------------------------- 2. la fontaine : un robinet par couleur
class Robinets extends Node3D:
	const PORTEE := 6.4
	const TEINTES := {"jaune": Color("ffc928"), "bleu": Color("3f97e8"), "rouge": Color("ee4a34")}
	var monde
	var o: Dictionary
	var jets := {}
	var _t := 0.0
	var _son := 0.0
	var age := 0.0
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		add_to_group("robinets")
		var cuivre := Formes.matiere(Color("c9803f")); var fonce := Formes.matiere(Color("8a5233"))
		for i in 3:
			var k: String = Jeu.POTS[i]
			var n := Formes.noeud(self)
			n.rotation.y = TAU * i / 3.0 + 0.5
			Formes.pose(n, Formes.cylindre(0.13, 0.10, 0.95, 14), cuivre, Vector3(0, 1.28, 4.02))
			Formes.pose(n, Formes.boule(0.17, 14), cuivre, Vector3(0, 1.80, 4.02))
			Formes.pose(n, Formes.cylindre(0.085, 0.11, 0.62, 12), cuivre, Vector3(0, 1.80, 3.72), Vector3.ONE, Vector3(-PI / 2, 0, 0))
			Formes.pose(n, Formes.cylindre(0.10, 0.12, 0.22, 12), fonce, Vector3(0, 1.70, 3.42))
			Formes.pose(n, Formes.cylindre(0.03, 0.03, 0.26, 8), fonce, Vector3(0, 2.02, 4.02))
			for q in 4: Formes.pose(n, Formes.boule(0.085, 10), Formes.matiere(TEINTES[k]), Vector3(0.15 * cos(PI / 2 * q), 2.16, 4.02 + 0.15 * sin(PI / 2 * q)))
			var j := Formes.noeud(n)
			var m := Formes.matiere(TEINTES[k], 0.35, false)
			Formes.pose(j, Formes.cylindre(0.10, 0.065, 1.10, 12), m, Vector3(0, 1.06, 3.42))
			var d := Formes.pose(j, Formes.cylindre(0.62, 0.62, 0.02, 24), m, Vector3(0, 0.545, 3.32), Vector3(1.0, 1.0, 0.72))
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for q in 3:
				var a := Formes.pose(j, Formes.boule(0.10, 10), m, Vector3(0.16 * (q - 1), 0.60, 3.42 + 0.10 * (q % 2)))
				a.set_meta("bulle", q)
			jets[k] = j
	func coule(k: String) -> bool: return Jeu.pigment(k)
	func _physics_process(dt: float) -> void:
		age += dt
		for k in jets:
			jets[k].visible = coule(k)
			for x in jets[k].get_children(): if x.has_meta("bulle"): x.scale = Vector3.ONE * (0.8 + 0.5 * absf(sin(age * 7.0 + 2.0 * int(x.get_meta("bulle")))))
		_t -= dt; _son -= dt
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if d.y > 4.0 or Vector2(d.x, d.z).length() > PORTEE or _t > 0.0 or monde.histoire.scene: return
		_t = 0.10
		var pris := false
		for k in Jeu.POTS:
			if not coule(k) or float(Jeu.partie["pots"][k]) >= Jeu.pot_plein(): continue
			Jeu.partie["pots"][k] = minf(Jeu.pot_plein(), float(Jeu.partie["pots"][k]) + Jeu.pot_plein() * 0.05)
			Formes.particules(monde.lieu, h.global_position + Vector3.UP * 1.0, TEINTES[k], 2, 2.0, 0.07)
			pris = true
		if pris:
			Jeu.compte_change.emit()
			if _son <= 0.0: _son = 0.5; Jeu.son("goutte", 0.8, 0.6)

# --------------------------------------------------------------------------- 3. le banc d'Olive : on attend le soir, la nuit, le matin
const HEURES := {"": "le matin", "soir": "le soir", "nuit": "la nuit"}
class Lampadaires extends Node3D:                # le soir, les lampadaires et les fenêtres s'allument
	var monde
	var mats: Array[ShaderMaterial] = []
	func _init(m) -> void: monde = m
	func _ready() -> void:
		var t := Corps.new("lanterne")
		add_child(t)
		var b := AABB()
		for q in t.find_children("*", "MeshInstance3D", true, false): b = q.get_aabb() if b.size == Vector3.ZERO else b.merge(q.get_aabb())
		t.queue_free()
		var l: Array = monde.infos["objets"].filter(func(o): return o["genre"] == "decor" and o.get("nom", "") == "lanterne" and (not o.has("si") or monde.vrai(o["si"])))
		for flaque in [false, true]:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/halo.gdshader")
			m.set_shader_parameter("flaque", flaque)
			mats.append(m)
			var q := QuadMesh.new()
			q.size = Vector2.ONE * (7.0 if flaque else 3.4)
			if flaque: q.orientation = PlaneMesh.FACE_Y
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = q
			mm.instance_count = l.size()
			for i in l.size():
				var k := float(l[i].get("taille", 1.0))
				mm.set_instance_transform(i, Transform3D(Basis(), Vector3(l[i]["pos"][0], l[i]["pos"][1], l[i]["pos"][2]) + Vector3.UP * (0.14 if flaque else b.end.y * 0.80 * k)))
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
	func regle(q: float) -> void:
		visible = q > 0.01
		for m in mats: m.set_shader_parameter("force", q)
static func allume(monde, q: float) -> void:                 # q : 0 le jour, 1 la nuit
	if monde.lieu == null: return
	var n: Lampadaires = monde.lieu.get_node_or_null("Lampadaires")
	if n == null and q > 0.0:
		n = Lampadaires.new(monde)
		n.name = "Lampadaires"
		monde.lieu.add_child(n)
	if n: n.regle(q)
	monde.matiere_bati("verre").set_shader_parameter("lueur", lerpf(0.55, 1.5, q))
	for f in monde.facades.values():
		for m in f["mats"]: if float(m.get_shader_parameter("lueur")) > 0.0: m.set_shader_parameter("lueur", lerpf(0.55, 1.5, q))
class Banc extends Node3D:
	const PENSEES := ["Tu crois que l'eau se souvient de ce qu'elle reflète ?", "Quand j'étais une feuille, je ne voyais jamais le soir. J'étais rangée dans un tiroir.", "On est bien. On n'a rien à trouver, là, tout de suite.",
		"J'ai compté les fenêtres allumées. Il y en a une de plus qu'hier.", "Si quelqu'un nous dessinait, là, il ne faudrait presque pas de couleurs.", "Olive dit qu'à son âge, on ne regarde plus le paysage. On le salue."]
	var monde
	var o: Dictionary
	var _n := 0
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void: add_to_group("banc")
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := to_local(h.global_position)
		if absf(d.x) > 1.3 or absf(d.y) > 1.2 or d.z > 1.7 or d.z < -0.7 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "s'asseoir")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): assis()
	func assis() -> void:
		var his = monde.histoire
		var h: Heros = monde.heros
		his._debut()
		h.placer(to_global(Vector3(-0.30, 0.30, 0.02)), global_rotation.y)
		h.etat = Heros.E.FIGE
		h.set_physics_process(false)
		h.global_position = to_global(Vector3(-0.30, 0.02, 0.02))
		h.modele.geste = "assis"
		monde.plume.but = to_global(Vector3(0.62, 1.05, 0.02))
		his.vol(his.vue(to_global(Vector3(-2.6, 1.9, 4.6)), to_global(Vector3(0, 1.0, 0))), his.vue(to_global(Vector3(1.9, 2.3, -4.4)), to_global(Vector3(-0.6, 1.0, 6.0))), 5.0)
		await his.attend(3.0)
		var ici: String = Jeu.partie.get("heure", "")
		if not Jeu.vite: await his.dit([["plume", PENSEES[_n % PENSEES.size()]]])
		_n += 1
		var l := Chantiers.HEURES.keys().filter(func(k): return k != ici)
		var r: int = await monde.ui.choix("", "On reste encore un peu ?", l.map(func(k): return "Attendre " + Chantiers.HEURES[k]) + ["Repartir"])
		h.controle = false
		if r < l.size():
			monde.passe_heure(l[r], 5.0)
			Jeu.son("carillon", 0.8, 0.5)
			await his.attend(6.0)
			if Jeu.partie.get("heure", "") != "" and not Jeu.fait("vu_soir"):
				Jeu.faire("vu_soir")
				await his.dit([["olive", "Voilà. Tu vois, il suffisait de s'asseoir."]])
		Jeu.sauver()
		h.set_physics_process(true)
		h.placer(to_global(Vector3(-0.30, 0.3, 1.3)), global_rotation.y)
		h._va(Heros.E.AIR)
		his._fin()
		monde.cam.derriere()

# --------------------------------------------------------------------------- 4. le petit manège, et son pompon
class Manege extends Node3D:
	var monde
	var o: Dictionary
	var plateau
	var pompon: Node3D
	var age := 0.0
	var _haut := 0.0                         # il remonte quand on l'a eu
	var _attend := 0.0
	const OU := Vector3(3.05, 0, 0)
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		add_to_group("manege_bourg")
		plateau = ObjetsC.Manege.new(monde, {"r": 4.2, "vitesse": 0.50})
		add_child(plateau)
		pompon = Formes.noeud(self)
		var laine := Formes.matiere(Color("f2553d"), 0.12)
		for i in 14:
			var y := 1.0 - 2.0 * (i + 0.5) / 14.0
			var s := sqrt(1.0 - y * y)
			Formes.pose(pompon, Formes.boule(0.12, 8), laine, Vector3(cos(i * 2.4) * s, y, sin(i * 2.4) * s) * 0.17)
		Formes.pose(pompon, Formes.cylindre(0.012, 0.012, 4.0, 5), Formes.matiere(Color("fff3df"), 0.1, false), Vector3(0, 2.1, 0))
		var mat := Formes.matiere(Color("b9774a"))      # la potence : un poteau dehors, un bras au-dessus du plateau
		Formes.pose(self, Formes.cylindre(0.12, 0.09, 6.4, 10), mat, Vector3(5.1, 3.2, 0))
		Formes.pose(self, Formes.boule(0.18, 12), Formes.matiere(Color("f2b63c")), Vector3(5.1, 6.5, 0))
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.16; k.height = 6.4
		c.shape = k
		b.add_child(c)
		b.position = Vector3(5.1, 3.2, 0)
		add_child(b)
		_place()
	func bas() -> float: return 3.35 + 0.32 * sin(age * 1.7)
	func _place() -> void: pompon.position = Vector3(4.62, bas() + 3.4 * _haut, 0)
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		_attend = maxf(0.0, _attend - dt)
		_haut = move_toward(_haut, 1.0 if _attend > 0.0 else 0.0, dt * 1.4)
		_place()
		if _attend > 0.0 or _haut > 0.05: return
		if (h.global_position + Vector3.UP * 1.0).distance_to(pompon.global_position) > 1.15: return
		_attend = 5.0
		var n := int(Jeu.partie.get("pompons", 0)) + 1
		Jeu.partie["pompons"] = n
		Jeu.son("ping", 1.3); Jeu.son("carillon", 1.3, 0.6)
		for q in 4: Formes.particules(monde.lieu, pompon.global_position, [Color("ffcb3d"), Color("4fa3e0"), Color("8cc061"), Color("f2553d")][q], 12, 5.0, 0.09)
		if n == 1:
			Jeu.message.emit("Le pompon ! « Et un tour gratuit pour le petit monsieur ! »", 3.6)
			Habitants.donner({"perles": 4}, monde)
		else: Jeu.message.emit("Le pompon ! %d fois." % n, 2.4)
		Jeu.sauver()

# --------------------------------------------------------------------------- 5. la maison de l'apprenti : l'enseigne, dehors
class Enseigne extends Node3D:
	var monde
	var o: Dictionary
	var e: Node3D
	var age := 0.0
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		var or_ := Formes.matiere(Color("ffcb3d"), 0.25); var fer := Formes.matiere(Color("4a5568"))
		Formes.pose(self, Formes.cylindre(0.035, 0.035, 0.75, 8), fer, Vector3(1.05, 2.45, 0.34), Vector3.ONE, Vector3(PI / 2, 0, 0))
		e = Formes.noeud(self, Vector3(1.05, 2.42, 0.60))
		e.rotation.y = PI / 2
		Formes.pose(e, Formes.cylindre(0.012, 0.012, 0.16, 6), fer, Vector3(0, -0.08, 0))
		Formes.pose(e, Chantiers.etoile(0.32, 0.09), or_, Vector3(0, -0.46, 0))
		# la boîte aux lettres
		Formes.pose(self, Formes.cylindre(0.05, 0.05, 0.95, 8), Formes.matiere(Color("8a5233")), Vector3(1.75, 0.30, 1.5))
		Formes.pose(self, Formes.boite(Vector3(0.42, 0.30, 0.30)), Formes.matiere(Color("e2564a")), Vector3(1.75, 0.90, 1.5))
		Formes.pose(self, Formes.cylindre(0.15, 0.15, 0.42, 16), Formes.matiere(Color("e2564a")), Vector3(1.75, 1.05, 1.5), Vector3.ONE, Vector3(0, 0, PI / 2))
		Formes.pose(self, Formes.boite(Vector3(0.24, 0.03, 0.02)), Formes.matiere(Color("fff3df")), Vector3(1.75, 0.95, 1.66))
	func _process(dt: float) -> void:
		age += dt
		e.rotation.z = 0.10 * sin(age * 1.8)
static func etoile(r: float, ep: float) -> ArrayMesh:          # une étoile à cinq branches, bombée
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := []
	for i in 10: p.append(Vector3(sin(TAU * i / 10.0), cos(TAU * i / 10.0), 0) * (r if i % 2 == 0 else r * 0.50))
	for i in 10:
		var a: Vector3 = p[i]; var b: Vector3 = p[(i + 1) % 10]
		for s in [1.0, -1.0]:
			var c := Vector3(0, 0, ep * s)
			var t := [c, a, b] if s > 0 else [c, b, a]
			var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
			for q in t: st.set_normal(n); st.add_vertex(q)
	return st.commit()

# --------------------------------------------------------------------------- 6. le kiosque : Prune, ses instruments, et l'air qu'on choisit
const AIRS := [["bourg", "L'air du bourg", 118.0], ["jardin", "Le matin au Jardin", 96.0], ["vallee", "La barcarolle du lac", 88.0], ["grandpays", "La grande marche", 112.0], ["collines", "La danse des Collines", 126.0], ["mine", "Le pas des mineurs", 104.0],
	["fete", "La ritournelle de la Fête", 132.0], ["coulisses", "Le rideau se lève", 100.0], ["reve", "La berceuse du Rêve", 76.0], ["livre", "Page après page", 108.0], ["sepia", "La valse de Sépia", 92.0], ["reflet", "Deux fois la même chanson", 84.0],
	["puits", "Ce que chante Outremer", 72.0], ["nuit_etoilee", "Ce qui reste allumé", 112.0], ["iles", "Entre deux nuages", 104.0], ["cuisine", "La polka des casseroles", 138.0], ["biblio", "Chut", 80.0]]
static func airs() -> Array: return AIRS.filter(func(x): return x[0] == "bourg" or Jeu.fait("ici_" + {"biblio": "bibliotheque", "nuit_etoilee": "nuit"}.get(x[0], x[0])))
static func place_prune(monde) -> Array:                       # une fois son kiosque construit, elle n'en descend plus
	if not Jeu.fait("chantier_kiosque"): return []
	for x in monde.infos["objets"]:
		if x["genre"] == "ouvrage" and x["quoi"] == "kiosque":
			var b := Basis(Vector3.UP, deg_to_rad(float(x["angle"])))
			return [Vector3(x["pos"][0], x["pos"][1], x["pos"][2]) + b * Vector3(0, 0.80, -1.5), deg_to_rad(float(x["angle"]))]
	return []
class Kiosque extends Node3D:
	var monde
	var o: Dictionary
	var ins: Array[Node3D] = []
	var age := 0.0
	var _s := 0.0
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		add_to_group("kiosque")
		var or_ := Formes.matiere(Color("ffcb3d"), 0.12); var bois := Formes.matiere(Color("a8683c")); var clair := Formes.matiere(Color("f0c890")); var rouge := Formes.matiere(Color("e2564a")); var peau := Formes.matiere(Color("fff3df"))
		var sol := 0.78
		# la grosse caisse
		var c := Formes.noeud(self, Vector3(-1.75, sol, -0.75))
		c.rotation.y = 0.6
		Formes.pose(c, Formes.cylindre(0.56, 0.56, 0.62, 28), rouge, Vector3(0, 0.62, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for z in [-0.32, 0.32]: Formes.pose(c, Formes.cylindre(0.52, 0.52, 0.02, 28), peau, Vector3(0, 0.62, z), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for z in [-0.30, 0.30]:
			var t := TorusMesh.new()
			t.inner_radius = 0.52; t.outer_radius = 0.61; t.rings = 32; t.ring_segments = 8
			Formes.pose(c, t, or_, Vector3(0, 0.62, z), Vector3.ONE, Vector3(PI / 2, 0, 0))
		# la contrebasse, contre un poteau
		var b := Formes.noeud(self, Vector3(1.75, sol, -1.0))
		b.rotation = Vector3(-0.10, -0.6, 0)
		Formes.pose(b, Formes.boule(0.44, 20), bois, Vector3(0, 0.50, 0), Vector3(1.0, 0.95, 0.42))
		Formes.pose(b, Formes.boule(0.33, 20), bois, Vector3(0, 1.02, 0), Vector3(1.0, 0.95, 0.42))
		Formes.pose(b, Formes.gelule(0.045, 1.15), Formes.matiere(Color("5a3626")), Vector3(0, 1.62, 0.05))
		Formes.pose(b, Formes.boite(Vector3(0.02, 1.7, 0.02)), peau, Vector3(0, 1.10, 0.21))
		Formes.pose(b, Formes.boite(Vector3(0.24, 0.05, 0.06)), clair, Vector3(0, 0.58, 0.20))
		# la trompette, sur son pied
		var t := Formes.noeud(self, Vector3(0.95, sol, 1.05))
		t.rotation.y = -0.5
		Formes.pose(t, Formes.cylindre(0.025, 0.025, 0.9, 8), bois, Vector3(0, 0.45, 0))
		Formes.pose(t, Formes.cylindre(0.20, 0.20, 0.04, 14), bois, Vector3(0, 0.02, 0))
		var q := Formes.noeud(t, Vector3(0, 0.98, 0))
		q.rotation.x = -0.35
		Formes.pose(q, Formes.cylindre(0.035, 0.035, 0.66, 10), or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(q, Formes.tour([Vector2(0.035, 0), Vector2(0.06, 0.12), Vector2(0.12, 0.22), Vector2(0.21, 0.28), Vector2(0.19, 0.28), Vector2(0.03, 0.10)], 18), or_, Vector3(0, 0, 0.30), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for k in 3: Formes.pose(q, Formes.cylindre(0.022, 0.022, 0.13, 8), or_, Vector3(0, 0.08, -0.08 + 0.07 * k))
		# le triangle, pendu au toit
		var g := Formes.noeud(self, Vector3(-0.95, sol + 1.45, 0.95))
		for k in 3: Formes.pose(g, Formes.gelule(0.018, 0.36), Formes.matiere(Color("c8d2de"), 0.2), Vector3(0, 0.10, 0).rotated(Vector3(0, 0, 1), TAU * k / 3.0 + PI), Vector3.ONE, Vector3(0, 0, TAU * k / 3.0 + PI / 2))
		Formes.pose(g, Formes.cylindre(0.006, 0.006, 1.2, 5), peau, Vector3(0, 0.80, 0))
		ins = [c, b, t, g]
		# le pupitre, devant : on y choisit l'air
		var p := Formes.noeud(self, Vector3(0, sol, 1.0))
		Formes.pose(p, Formes.cylindre(0.03, 0.03, 0.95, 8), Formes.matiere(Color("4a5568")), Vector3(0, 0.48, 0))
		Formes.pose(p, Formes.boite(Vector3(0.62, 0.42, 0.03)), Formes.matiere(Color("4a5568")), Vector3(0, 1.05, 0), Vector3.ONE, Vector3(0.5, 0, 0))
		Formes.pose(p, Formes.boite(Vector3(0.52, 0.34, 0.02)), peau, Vector3(0, 1.065, 0.02), Vector3.ONE, Vector3(0.5, 0, 0))
	func tempo() -> float:
		for x in Chantiers.AIRS: if x[0] == Jeu.partie.get("air_bourg", "bourg"): return x[2] / 60.0
		return 1.8
	func _process(dt: float) -> void:
		age += dt
		if monde.heros.global_position.distance_to(global_position) > 45.0: return
		var b := age * tempo()
		for i in ins.size():
			var u := fposmod(b * [0.5, 0.5, 1.0, 1.0][i] + 0.25 * i, 1.0)
			var s := exp(-u * 5.0)
			ins[i].scale = Vector3(1.0 + 0.05 * s, 1.0 - 0.07 * s, 1.0 + 0.05 * s)
			ins[i].rotation.z = 0.05 * sin(b * PI + i) * (2.6 if i == 3 else 1.0)
		_s -= dt
		if _s <= 0.0:                            # une note s'envole du toit, de temps en temps
			_s = randf_range(0.7, 1.4)
			_note()
	func _note() -> void:
		var n := Formes.noeud(self, Vector3(randf_range(-1.6, 1.6), 3.3, 2.6 + randf() * 0.6))
		var m := Formes.matiere(Chantiers.PALIERS[randi() % 6], 0.35)
		Formes.pose(n, Formes.boule(0.12, 10), m, Vector3.ZERO, Vector3(1.2, 0.9, 0.8))
		Formes.pose(n, Formes.gelule(0.022, 0.46), m, Vector3(0.12, 0.22, 0))
		Formes.pose(n, Formes.gelule(0.03, 0.22), m, Vector3(0.20, 0.38, 0), Vector3.ONE, Vector3(0, 0, 0.8))
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "position", n.position + Vector3(randf_range(-1.5, 1.5), 3.4, randf_range(1.0, 2.6)), 2.6)
		tw.tween_property(n, "rotation:z", randf_range(-0.8, 0.8), 2.6)
		tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.8).set_delay(1.8)
		tw.chain().tween_callback(n.queue_free)
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := to_local(h.global_position)
		if absf(d.x) > 1.0 or d.z < 1.05 or d.z > 2.7 or absf(d.y - 0.8) > 1.0 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "changer de musique")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): suivant()
	func suivant() -> void:                      # un air après l'autre : ceux des pays où l'on est allé
		var l := Chantiers.airs()
		var i := l.find_custom(func(x): return x[0] == Jeu.partie.get("air_bourg", "bourg"))
		var x: Array = l[(i + 1) % l.size()]
		Jeu.partie["air_bourg"] = x[0]
		Jeu.son("menu"); Jeu.son("carillon", 1.4, 0.4)
		Jeu.musique(monde.air())
		Jeu.message.emit("« %s »   %d / %d" % [x[1], (i + 1) % l.size() + 1, l.size()], 3.0)
		Jeu.sauver()

# --------------------------------------------------------------------------- dans la maison : ce qu'on a trouvé, à sa place
class Rangement extends Node3D:                  # les pinceaux au mur, les chapeaux sur leurs patères
	var monde
	var o: Dictionary
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		var bois := Formes.matiere(Color("8a5233"))
		if o["quoi"] == "pinceaux":
			var l := Pinceaux.TOUS.keys()
			var pas := 0.62
			Formes.pose(self, Formes.boite(Vector3(pas * l.size() + 0.2, 0.10, 0.12)), bois, Vector3(0, 0.95, 0.06))
			for i in l.size():
				var n := Formes.noeud(self, Vector3((i - (l.size() - 1) / 2.0) * pas, 0.42, 0.18))
				var c := Corps.new(Pinceaux.modele(l[i]))
				n.add_child(c)
				c.scale = Vector3.ONE * (0.92 if l[i] != "fusain" else 0.70)
				if not Pinceaux.a(l[i]): _ombre(c)
		else:
			var l := ["beret", "chat", "copeau", "casquette"]
			Formes.pose(self, Formes.boite(Vector3(3.6, 0.16, 0.10)), bois, Vector3(0, 0, 0.05))
			for i in l.size():
				var x := (i - 1.5) * 0.92
				Formes.pose(self, Formes.cylindre(0.04, 0.055, 0.34, 8), bois, Vector3(x, 0.03, 0.22), Vector3.ONE, Vector3(PI / 2 - 0.35, 0, 0))
				var nom: String = "etal_beret" if l[i] == "beret" else "chapeau_" + l[i]
				var c := Corps.new(nom)
				add_child(c)
				c.scale = Vector3.ONE * 1.05
				var b := AABB()                  # (sculptés pour une tête : on les ramène sur leur patère)
				for q in c.find_children("*", "MeshInstance3D", true, false): b = q.get_aabb() if b.size == Vector3.ZERO else b.merge(q.get_aabb())
				c.position = Vector3(x, 0.06, 0.36) - Vector3(b.get_center().x, b.position.y, b.get_center().z) * 1.05
				if l[i] != "beret" and not Jeu.partie["achats"].has("chapeau:" + l[i]): _ombre(c)
	func _ombre(c: Node3D) -> void:              # pas encore à lui : on n'en voit que la place
		var m := Formes.matiere(Color("cbb79a"), 0.0, false)
		for q in c.find_children("*", "MeshInstance3D", true, false): q.material_override = m; q.scale.z *= 0.25

class Mur extends Node3D:                        # les croquis retrouvés, épinglés
	var monde
	var o: Dictionary
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		var n: int = ObjetsB.CROQUIS.size()
		var col := 6
		for i in n:
			var x := (i % col - (col - 1) / 2.0) * 0.88; var y := -float(i / col) * 0.94
			var a := 0.07 * sin(i * 2.7)
			if ObjetsB.a_croquis(i):
				var q := QuadMesh.new()
				q.size = Vector2(0.74, 0.83)
				Formes.pose(self, Formes.boite(Vector3(0.79, 0.88, 0.015)), Formes.matiere(Color("fffaf0")), Vector3(x, y, 0.01), Vector3.ONE, Vector3(0, 0, a))
				Formes.pose(self, q, ObjetsH.feuille(load("res://assets/croquis/c_%d.png" % i)), Vector3(x, y, 0.022), Vector3.ONE, Vector3(0, 0, a)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				Formes.pose(self, Formes.boule(0.03, 8), Formes.matiere(Chantiers.PALIERS[i % 6]), Vector3(x, y + 0.39, 0.03))
			else: Formes.pose(self, Formes.boule(0.022, 8), Formes.matiere(Color("8d8078")), Vector3(x, y + 0.39, 0.015))

class Lit extends Node3D:                        # une sieste : on se réveille en pleine forme
	var monde
	var o: Dictionary
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := to_local(h.global_position)
		if absf(d.x) > 1.5 or absf(d.z) > 1.9 or absf(d.y) > 1.6 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "faire une sieste")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): dort()
	func dort() -> void:
		var his = monde.histoire
		var h: Heros = monde.heros
		his._debut()
		h.placer(to_global(Vector3(0, 0.62, 0.0)), global_rotation.y)
		h.set_physics_process(false)
		h.modele.geste = "dort"
		his.plan(to_global(Vector3(2.4, 2.6, 2.6)), to_global(Vector3(0, 0.6, 0)))
		await his.attend(1.6)
		await monde.ui.rideau(1.0, 0.8)
		h.remplir(); h.remplir_pots()
		if Jeu.partie.get("heure", "") == "nuit": Jeu.partie["heure"] = ""      # (on a dormi jusqu'au matin)
		await his.attend(0.6)
		h.modele.geste = ""
		h.set_physics_process(true)
		h.placer(to_global(Vector3(1.35, 0.3, 0.4)), global_rotation.y + PI / 2)
		await monde.ui.rideau(0.0, 0.8)
		his._fin()
		monde.cam.derriere()
		Jeu.message.emit("Ocre a bien dormi.", 2.4)
		Jeu.sauver()

class Glace extends Node3D:                      # le miroir : on se change
	var monde
	var o: Dictionary
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := to_local(h.global_position)
		if absf(d.x) > 1.3 or d.z < 0.0 or d.z > 2.0 or absf(d.y) > 1.4 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "se changer")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.ui.menus.affaires()

class Visite extends Node3D:                     # quelqu'un passe dire bonjour, jamais le même
	const QUI := [["miel", "eveil_miel", "J'ai compté tes meubles. Il y en a un de trop. Je crois que c'est moi."], ["safran", "safran_vu", "Je ne fais que passer. Hum. Il y a de la poussière sur ton étagère. Tu veux que... ? Non ? Bon."],
		["mimosa", "recette", "Je t'ai mis une brioche au chaud. Ne regarde pas dans le four. Bon, regarde."], ["indigo", "regate", "Outremer te salue. Enfin, il a fait un gros plouf dans ta direction."], ["lilas", "ombre_lilas", "C'est joli, chez toi. Il manque des rideaux. Je dis ça, je ne dis rien."],
		["pistache", "colline", "Ta fenêtre est orientée plein sud. Une tomate serait très heureuse, là."], ["cerise", "q_cerise", "Rouge devant, jaune derrière ! Ta commode est à l'envers, mais je te pardonne."], ["azur", "q_azur", "J'ai reçu une autre bouteille. Dedans, il y avait la première. On progresse."],
		["olive", "q_olive", "Je me suis assise un peu. À mon âge, on visite surtout les chaises."], ["ambre", "q_ambre", "J'ai vérifié ta lampe. Deux fois. Elle va bien."], ["basile", "q_basile", "Du courrier pour toi ! C'est moi qui l'ai écrit. Ça dit : bonjour."],
		["carmin", "bouquet", "Ta cheminée tire mal. Donne-moi cinq minutes et un très gros marteau."], ["vermeil", "bouquet", "C'est calme, chez toi. J'aime bien. Ne le répète pas."], ["prune", "q_prune", "Ton plancher grince en la bémol. Ne le répare surtout pas."]]
	var monde
	var o: Dictionary
	func _init(m, d: Dictionary) -> void:
		monde = m
		o = d
	func _ready() -> void:
		var l := QUI.filter(func(q): return Jeu.fait(q[1]))
		if l.is_empty(): return
		var n := int(Jeu.partie.get("visites", 0))
		Jeu.partie["visites"] = n + 1
		var q: Array = l[n * 5 % l.size()]
		var p: Node3D = Invite_.new(monde, q)
		p.position = position; p.rotation = rotation
		monde.lieu.add_child.call_deferred(p)
class Invite_ extends Objets.Pantin:
	var phrase := ""
	func _init(m, q: Array) -> void:
		super(m, {"qui": q[0], "genre": "pantin"})
		phrase = q[2]
	func aborde() -> void: monde.histoire.dit([[qui, phrase]])
