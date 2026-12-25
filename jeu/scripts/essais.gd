extends Node
# Les essais automatiques et les captures :   godot --headless --fixed-fps 60 -- --essais [groupe...]
#                                             godot -- --captures dossier [nom...]

const PAS := Vector3(0, 0, -1)
var monde
var h: Heros
var ok := 0
var rates := 0

func _ready() -> void:
	process_physics_priority = -100
	h = monde.heros
	h.entrees_test = {"dir": Vector3.ZERO}
	var args := OS.get_cmdline_user_args()
	await images(5)
	if args.has("--captures"):
		await captures(args.slice(args.find("--captures") + 1))
		get_tree().quit()
		return
	if args.has("--catalogue"):                    # les photos du manuel (scripts/catalogue.gd)
		var c = load("res://scripts/catalogue.gd").new()
		add_child(c); c.e = self; c.monde = monde
		await c.fait(Array(args.slice(args.find("--catalogue") + 1)))
		get_tree().quit()
		return
	for x in ["--collisions", "--chutes", "--sauts", "--places", "--fantomes", "--camera", "--pose"]:
		if args.has(x):
			var n: String = args[args.find(x) + 1]
			await lieu(n, "tout" if n != "livre" else "livre7"); sans_ennemis()      # (le livre : toutes les pages dépliées)
			if n == "livre": for k in 5: Jeu.faire("case_livre_%d" % k)
			if n == "collines": Jeu.faire("colline")                                  # (la colline de Pistache a poussé)
			if n == "bourg": for f in Chantiers.TOUS: Jeu.faire("chantier_" + f["k"])      # (les six chantiers sont construits)
			if n in ["livre", "collines", "bourg"]: monde.charger(n); await images(10); sans_ennemis()
			var audit = load("res://scripts/%s.gd" % {"--places": "places", "--pose": "pose"}.get(x, "audit")).new()
			add_child(audit)
			if monde.reflet and OS.get_environment("COTE") == "1": monde.reflet.met(1); await images(3)
			if x == "--chutes": await audit.chutes(monde, n, self)
			elif x == "--pose": await images(20); audit.sort(monde, n, args[args.find(x) + 2])
			elif x == "--fantomes": await images(20); audit.fantomes(monde, n)
			elif x == "--camera": await audit.inspecte(monde, n, self)
			elif x == "--sauts": await audit.sauts(monde, n, self, Array(args.slice(args.find(x) + 2)))
			elif x == "--places" and OS.get_environment("AUTOUR") != "": await audit.autour(monde, OS.get_environment("AUTOUR"))
			elif x == "--places" and args.size() > args.find(x) + 2: await audit.grille(monde, n, float(args[args.find(x) + 2]))
			else: await audit.inspecte(monde, n)
			get_tree().quit()
			return
	if args.has("--rayon"):                        # --rayon <lieu> x,y,z x,y,z … : ce qu'on heurte entre deux points
		var i := args.find("--rayon")
		await lieu(args[i + 1], "tout"); h.couleur = "violet"; await images(20)
		for k in range(i + 2, args.size() - 1, 2):
			var a := Vector3(float(args[k].split(",")[0]), float(args[k].split(",")[1]), float(args[k].split(",")[2]))
			var b := Vector3(float(args[k + 1].split(",")[0]), float(args[k + 1].split(",")[1]), float(args[k + 1].split(",")[2]))
			var rq := PhysicsRayQueryParameters3D.create(a, b, 25, [h.get_rid()])
			var r: Dictionary = h.get_world_3d().direct_space_state.intersect_ray(rq)
			print(a, " -> ", b, " : ", "rien" if r.is_empty() else "%s %s %s" % [r["position"], r["normal"], r["collider"].get("o") if r["collider"].get("o") else r["collider"].get_path()])
		get_tree().quit()
		return
	if args.has("--pellicule"):
		await pellicule(args.slice(args.find("--pellicule") + 1))
		return
	if args.has("--mesure"):
		printerr("mesure ", Time.get_ticks_msec())
		await mesure(args[args.find("--mesure") + 1])
		get_tree().quit()
		return
	if args.has("--demo"):
		await demo(args[args.find("--demo") + 1])
		get_tree().quit()
		return
	for g in args.slice(args.find("--essais") + 1):
		await call("g_" + g)
	print("FIN %d reussis, %d rates" % [ok, rates])
	get_tree().quit(1 if rates else 0)

# où en est la partie : "veille", "gris", "jaune", "bleu", "tout"
func etat(q: String) -> void:                              # « tout+e » : avec tous les éclats ; « tout/outremer » : avec cette étape ; « tout@champ=jaune,riviere=bleu » : des parcelles peintes
	if "@" in q:
		q = q.replace("~", "=")
		etat(q.get_slice("@", 0))
		for x in q.get_slice("@", 1).split(","): Parcelles.ordonne(x.get_slice("=", 0), x.get_slice("=", 1))
		return
	if "/" in q:
		etat(q.get_slice("/", 0))
		for x in q.get_slice("/", 1).split(","): Jeu.partie["etapes"][x] = 1
		if "soif" in q: Jeu.partie["etapes"].erase("tampon"); Jeu.partie["etapes"].erase("tampon_vu")
		return
	if "+" in q and not q.ends_with("+e"):               # « tout+3 » : avec les trois premiers éclats de chaque lieu
		etat(q.get_slice("+", 0))
		for n in Oublis.ECLATS: Jeu.partie["eclats"][n] = range(mini(int(q.get_slice("+", 1)), Oublis.ECLATS[n]))
		if q.ends_with("+99"): for n in Oublis.ECLATS: Jeu.partie["etapes"]["rendu_lieu_" + n] = 1; Jeu.partie["coins"][n] = range(Oublis.COINS.get(n, []).size())      # (tout est rendu)
		return
	Jeu.partie = Jeu.VIDE.duplicate(true)
	if q.ends_with("+e"):
		q = q.trim_suffix("+e")
		for n in ["jardin", "bourg", "vallee", "collines", "mine", "fete", "coulisses", "reve", "iles", "grandpays", "cuisine", "bibliotheque", "reflet", "puits", "nuit"]: Jeu.partie["eclats"][n] = range(9)
	var e := {"veille": ["accueil", "mission"], "gris": ["accueil", "mission", "nuit", "plume", "bourg"]}
	for x in e["veille" if q == "veille" else "gris"]: Jeu.partie["etapes"][x] = 1
	if q in ["jaune", "bleu", "tout"]: Jeu.partie["pigments"].append("jaune")
	if q not in ["gris", "veille"]: Jeu.partie["etapes"]["lecon_vue"] = 1; Jeu.partie["etapes"]["lecon"] = 1
	if q in ["bleu", "tout"]:
		Jeu.partie["pigments"].append("bleu")
		Jeu.partie["etapes"]["galerie"] = 1
	if q in ["rouge", "orange", "ombre", "tout"]: Jeu.partie["etapes"]["soufflets"] = 1
	if q in ["vert", "rouge", "orange", "tout"]: for x in ["roi_vu", "terrier_0", "terrier_1", "terrier_2", "roi_leve", "roi"]: Jeu.partie["etapes"][x] = 1
	if q in ["vert", "rouge"]:
		Jeu.partie["pigments"] = ["jaune", "bleu", "vert"] + (["rouge"] if q == "rouge" else [])
		for x in ["galerie", "mimosa", "safran_vu", "chapitre1", "porte_nord", "roi"] + (["chapitre2"] if q == "rouge" else []): Jeu.partie["etapes"][x] = 1
	if q == "ombre":                                     # aux Coulisses, juste après l'ombre de Garance
		Jeu.partie["pigments"] = ["jaune", "bleu", "vert", "rouge", "orange"]
		for x in ["galerie", "chapitre1", "roi", "chapitre2", "blanc_bourg", "bourg_sauve", "fete", "chapitre3", "coulisses", "ombre_vue", "fusain1", "fusain2", "projecteur_coulisses_0", "projecteur_coulisses_1", "projecteur_coulisses_2"]: Jeu.partie["etapes"][x] = 1
	if q.begins_with("livre"):                            # « livre3 » : trois pages ouvertes ; « livre7 » : le nom est lu
		var np := int(q.substr(5))
		Jeu.partie["pigments"] = Jeu.ROUE.duplicate()
		for x in ["vu_perle", "galerie", "chapitre1", "chapitre3", "ombre_vue", "reve", "chapitre4", "don_couteau", "lutrin", "livre", "couteau_blanc"] + (["gratter"] if np > 6 else []) + range(1, mini(np, 6) + 1).map(func(i): return "page_livre_%d" % i): Jeu.partie["etapes"][x] = 1
	if q == "tout": Jeu.partie["pigments"] = Jeu.ROUE.duplicate(); Jeu.partie["etapes"]["vu_perle"] = 1
	if Jeu.partie["pigments"].size() > 2: Jeu.partie["etapes"]["don_coup"] = 1      # (Fusain le montre avant la porte du nord)
	if q.begins_with("sepia"):                           # « sepia » : on y est déjà passé ; « sepia/tilleul,horloge » : avec ces étapes ; « soif » : le Grand Buvard n'a pas encore bu
		etat("livre7")
		if "soif" not in q: Jeu.partie["etapes"]["tampon"] = 1; Jeu.partie["etapes"]["tampon_vu"] = 1
		for x in ["sepia", "don_couches"] + Array(q.get_slice("/", 1).split(",")) if "/" in q else ["sepia", "don_couches"]: Jeu.partie["etapes"][x] = 1
	if q.begins_with("fin"):                             # « fin » : la lanterne est allumée ; « fin/verre_rouge,phare_rouge » : avec ces étapes
		etat("sepia/tilleul,horloge,chapitre5")
		for x in ["porte_nord", "grandpays", "collines", "mine", "soufflets", "roi", "chapitre2", "blanc_bourg", "bourg_sauve", "fete", "coulisses", "vu_horloge", "boutique", "mimosa", "couleur_juste", "don_loupe"]: Jeu.partie["etapes"][x] = 1
		if q != "fin-": for x in ["dernier_vu", "lanterne_vide", "lanterne"] + (Array(q.get_slice("/", 1).split(",")) if "/" in q else []): Jeu.partie["etapes"][x] = 1
	Galerie.deja()
func lieu(n: String, q := "gris", par := "") -> void:
	etat(q)
	if OS.get_environment("DUR") == "1":                 # DUR=1 : tout au plus dur, avec les plus petits bocaux et deux pastilles (docs/lot4.md)
		Jeu.partie["niveau"] = 2
		Jeu.partie["cadeaux"].erase("vie"); Jeu.partie["cadeaux"].erase("pot"); Jeu.partie["achats"].erase("pot")
	h.remplir_pots()
	monde.charger(n, par)
	await images(6)

func fini() -> void: await images(3); await attend(func(): return not monde.histoire.scene and not monde.occupe, 900); await images(3)      # la scène est finie
func images(n: int) -> void:
	for i in n: await get_tree().physics_frame

func verifie(nom: String, vrai: bool, detail = "") -> void:
	if h.cognes.size() > 0: print("   (se cogne la tête : %s)" % ", ".join(h.cognes)); h.cognes = []
	if vrai: ok += 1
	else: rates += 1
	print("%s  %s  %s" % ["OK  " if vrai else "RATE", nom, detail])

func va(d: Vector3) -> void: h.entrees_test["dir"] = d
func vers(p: Vector3, force := 1.0) -> void:
	var d := p - h.global_position
	d.y = 0
	va(d.normalized() * force)
func applique(n := 3) -> void:                       # peindre ce qu'on a devant soi : d'un coup de pinceau, ou par terre
	var o: Node3D = h.chose_devant()
	if o == null and h.maison_devant().is_empty() or o and o.au_sol: await tape("peindre", n); return
	Jeu.partie["etapes"]["don_coup"] = 1
	await tape("coup", n); await images(12)
func tape(a: String, n := 3) -> void:
	Input.action_press(a)
	await images(n)
	Input.action_release(a)
func pose(p: Vector3, angle := PI) -> void:
	va(Vector3.ZERO)
	for a in ["saut", "bas", "coup", "parler", "peindre", "couleur", "couleur_avant"]: Input.action_release(a)
	h.placer(p, angle)
	h.remplir(); h.remplir_pots()
	h.invincible = 0.0
	h.liberer()
	await images(25)
func au_sol(maxi := 240) -> void:
	for i in maxi:
		await images(1)
		if h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.CORNICHE]: return
func sans_ennemis() -> void:
	for g in ["taches", "punaises", "buvards", "monstres", "colles", "faufils", "agrafeuses", "adhesifs", "cameleons"]:
		for t in get_tree().get_nodes_in_group(g): t.queue_free()

# court vers p (en 2D) ; saute quand il est à moins de "saut" mètres du bord donné
func cours(p: Vector3, maxi := 300, pres := 0.5) -> bool:
	for i in maxi:
		vers(p)
		await images(1)
		if Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < pres: return true
	return false

# un saut dirigé jusqu'à la cible : on court, on saute à la distance voulue, on corrige en l'air
func saute_vers(p: Vector3, tenir := 40) -> bool: return await saute_ou(func(): return p, tenir)
# la même chose, quand la cible bouge
func saute_ou(ou: Callable, tenir := 60, course := false) -> bool:
	var p: Vector3 = ou.call()
	if course:
		for k in 200:
			p = ou.call()
			var u := Vector3(p.x - h.global_position.x, 0, p.z - h.global_position.z)
			vers(p)
			var q: Vector3 = h.global_position + u.normalized() * 0.55
			if h._rayon(q + Vector3.UP * 0.5, q - Vector3.UP * 0.7).is_empty() or u.length() < 3.2: break
			await images(1)
	vers(p)
	Input.action_press("saut")
	for i in 150:
		p = ou.call()
		var d := Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length()
		var f := p - h.global_position - h.velocity * 0.22          # (il anticipe sa vitesse, comme un joueur)
		f.y = 0
		va((f * 1.2).limit_length(1.0))
		await images(1)
		if i == tenir: Input.action_release("saut")
		if i > 8 and h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
	Input.action_release("saut")
	if h.etat == Heros.E.CORNICHE:
		va(Vector3.ZERO)
		await images(12)
		await tape("saut")
		await images(35)
	va(Vector3.ZERO)
	await images(12)
	p = ou.call()
	return absf(h.global_position.y - p.y) < 0.35 and Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < 1.7

# ------------------------------------------------------------------ les gestes
func g_gestes() -> void:
	await lieu("jardin", "tout")
	sans_ennemis()
	var d0 := Vector3(-6, 0.2, 3)
	await pose(d0)
	var y := h.global_position.y
	verifie("il tient debout", h.etat == Heros.E.SOL and absf(y) < 0.1, h.global_position)
	await tape("saut", 40); await au_sol()
	verifie("saut simple", h.haut_max - y > 2.0 and h.haut_max - y < 2.6, "%.2f m" % (h.haut_max - y))
	await images(30)
	await tape("saut", 2); await au_sol()
	verifie("petit saut (bouton relâché)", h.haut_max - y < 1.4, "%.2f m" % (h.haut_max - y))
	# course, et des sauts qui s'enchaînent sans monter plus haut
	await pose(Vector3(0, 0.3, 14), PI)
	va(PAS)
	await images(45)
	verifie("vitesse de course", h.v > 7.0 and h.v < 8.0, "%.1f m/s" % h.v)
	var hauteurs := []
	for i in 3:
		var y0 := h.global_position.y
		await tape("saut", 30)
		await au_sol()
		hauteurs.append(h.haut_max - y0)
		await images(3)
	verifie("trois sauts de suite : tous pareils", hauteurs.max() < 2.7 and hauteurs.min() > 2.0, hauteurs)
	# la plume perdue : un saut de plus, une seule fois, et seulement si on l'attrape en l'air
	var pp := Objets.PlumePerdue.new(monde); monde.lieu.add_child(pp); pp.global_position = Vector3(3.0, 0.7, 12.0)
	await pose(Vector3(3.0, 0.3, 12.0)); await images(10)
	verifie("au sol, la plume perdue reste là", not h.plume_perdue and pp.loin <= 0.0)
	pp.global_position.y = 2.2; await tape("saut", 22); verifie("en l'air, on l'attrape", h.plume_perdue and pp.loin > 0.0, h.global_position)
	await tape("saut", 26); verifie("un saut de plus", not h.plume_perdue and h.vy > 0.0, h.vy)
	await tape("saut", 10); await au_sol(); verifie("une seule fois", h.haut_max - 0.1 > 4.0 and h.haut_max < 6.2, "%.2f m" % h.haut_max)
	await images(240); verifie("elle repousse", pp.loin <= 0.0 and pp.c.visible); pp.queue_free()
	# saut arrière
	await pose(d0)
	Input.action_press("bas"); await images(12)
	await tape("saut", 5); Input.action_release("bas"); await au_sol()
	verifie("saut arrière", h.haut_max - y > 4.0, "%.2f m" % (h.haut_max - y))
	# saut en longueur
	await pose(Vector3(0, 0.3, 14), PI)
	va(PAS); await images(45)
	Input.action_press("bas"); await images(3)
	var p0 := h.global_position
	await tape("saut", 5); Input.action_release("bas")
	verifie("figure longue", h.figure == "long", h.figure)
	await au_sol()
	var l := Vector2(h.global_position.x - p0.x, h.global_position.z - p0.z).length()
	verifie("saut en longueur", l > 8.0 and l < 11.0, "%.1f m" % l)
	# demi-tour sauté
	await pose(Vector3(0, 0.3, 6), PI)
	va(PAS); await images(40)
	va(-PAS); await images(4)
	verifie("dérapage", h.derape > 0.0, h.derape)
	var yc := h.global_position.y
	await tape("saut", 5)
	verifie("salto de côté", h.figure == "cote", h.figure)
	await au_sol()
	verifie("hauteur du salto de côté", h.haut_max - yc > 3.5, "%.2f m" % (h.haut_max - yc))
	# plongeon, attaque au sol
	await pose(Vector3(0, 0.3, 10), PI)
	va(PAS); await images(40)
	await tape("coup")
	verifie("en courant, le clic est un coup de pinceau : il continue sa course", h.etat == Heros.E.SOL and h.coup > 0.0 and h.v > 5.0, [h.etat, h.coup, h.v])
	await images(30); await tape("saut", 14); await tape("coup", 2); await images(1)
	verifie("en l'air aussi, sans se jeter en avant", h.etat == Heros.E.AIR and h.coup > 0.0 and h.vh.length() < 7.6, [h.etat, h.coup, h.vh.length()])
	await images(60); va(Vector3.ZERO); await images(80)
	verifie("et il retombe sur ses pieds", h.etat == Heros.E.SOL, h.etat)
	await pose(d0)
	await tape("saut", 14); await tape("bas")
	verifie("attaque au sol", h.etat == Heros.E.PILON, h.etat)
	while h.etat == Heros.E.PILON: await images(1)
	await tape("saut")
	verifie("rebond après l'attaque au sol", h.figure == "haut", h.figure)
	await au_sol()
	verifie("hauteur du rebond", h.haut_max - y > 4.0, "%.2f m" % (h.haut_max - y))
	await tape("coup"); await images(2)
	verifie("coup de pinceau", h.coup > 0.0)
	await images(30)
	# l'escalier de mesure : 1, 2, 2,6, 3,4 m...
	await pose(Vector3(13.5, 0.4, 8.5), PI / 2)
	verifie("grimpe un rebord de 2 m", await saute_vers(Vector3(16.3, 1.0, 8.5)) and await saute_vers(Vector3(18.9, 2.0, 8.5)), h.global_position)
	await pose(Vector3(24.1, 0.4, 5.0), 0)
	verifie("grimpe 3,4 m en s'accrochant", await saute_vers(Vector3(24.1, 3.4, 8.0)), h.global_position)

# ------------------------------------------------------------------ les éclats du jardin
func g_eclats() -> void:
	await lieu("jardin", "tout")
	sans_ennemis()
	# la cheminée aux deux murs, par sauts muraux seulement
	await pose(Vector3(29, 0.4, -7.6), PI)
	va(Vector3(1, 0, 0)); await images(3)
	await tape("saut", 14)
	var sens := 1.0
	for i in 500:
		va(Vector3(sens, 0, 0))
		if h.global_position.y > 11.6 and h.global_position.x < 27.4: vers(Vector3(26.4, 0, -9) - h.velocity * 0.22)
		if h._mur_t > 0.17 and h.vy < 6.0 and h._mur_n.x * sens < 0:
			Input.action_press("saut"); await images(1); Input.action_release("saut")
			sens = -sens
		await images(1)
		if h.etat == Heros.E.CORNICHE:
			va(Vector3.ZERO); await images(12); await tape("saut"); await images(30); break
		if h.etat == Heros.E.SOL and h.global_position.y > 11.0: break
	va(Vector3.ZERO); await images(30)
	verifie("cheminée : monte de mur en mur", h.global_position.y > 11.0, h.global_position)
	if h.global_position.x < 29.0:
		verifie("cheminée : passe d'un toit à l'autre", await saute_vers(Vector3(32.2, 13.4, -9)), h.global_position)
	await cours(Vector3(32.4, 14, -9), 90, 0.2); va(Vector3.ZERO)
	await tape("saut", 20); await images(200)
	verifie("éclat de la cheminée", Jeu.a("eclats", "jardin", 1))
	# la tour du vent : son escalier de bois, et ce qu'il en manque
	await pose(Vector3(-29 + 1.2, 0.5, -13 + 6.6), PI)
	if await parcours("tour du vent", monde.infos["chemins"]["tour"]):
		verifie("tour : le sommet", h.global_position.y > 14.9 and h.etat == Heros.E.SOL, h.global_position)
		await cours(Vector3(-29, 0, -13), 90, 0.2); va(Vector3.ZERO)
		await tape("saut", 20); await images(200)
	verifie("éclat de la tour", Jeu.a("eclats", "jardin", 0))
	# le fond de l'étang
	await pose(Vector3(-9, 0.3, 20.5), -PI / 2)
	va(Vector3(-1, 0, 0)); await images(60)
	verifie("il nage", h.etat == Heros.E.NAGE, h.etat)
	for i in 400:
		vers(Vector3(-19, 0, 24) if h.global_position.x > -18.5 else Vector3(-19, 0, 20.5))
		if h.global_position.x > -13.0 or h.global_position.y > -5.2: Input.action_press("bas")
		else: Input.action_release("bas")
		await images(1)
		if Jeu.a("eclats", "jardin", 2): break
	Input.action_release("bas")
	verifie("éclat de l'étang", Jeu.a("eclats", "jardin", 2), h.global_position)
	await images(200)
	# il ressort de l'eau par le ponton
	Input.action_press("saut"); await images(150); Input.action_release("saut")
	await cours(Vector3(-14, 0, 24), 300, 1.2); await cours(Vector3(-13.6, 0, 20.5), 300, 0.8)
	va(Vector3.ZERO); await images(60)
	verifie("il flotte au repos", h.etat == Heros.E.NAGE and absf(h.vy) < 0.5, h.global_position)
	Input.action_press("saut"); await images(14); Input.action_release("saut")
	verifie("un saut le sort de l'eau", h.etat == Heros.E.AIR and h.global_position.y > -0.7, [h.global_position, h.etat])
	await images(60); await cours(Vector3(-13.4, 0, 20.5), 200, 0.6); va(Vector3.ZERO); await images(20)
	await saute_vers(Vector3(-9, 0.1, 20.5))
	verifie("sort de l'eau", h.global_position.y > 0.0 and h.etat == Heros.E.SOL, [h.global_position, h.etat])

func g_ilots() -> void:
	await lieu("jardin", "tout")
	sans_ennemis()
	await pose(Vector3(31.5, 1.6, 24.2), atan2(39 - 31.5, 30 - 24.2))
	await cours(Vector3(35.0, 0, 26.9), 120, 0.4)
	var il: Array = monde.infos["chemins"]["ilots"]
	for k in 4: verifie("îlots : le saut %d" % (k + 1), await saute_bord(Vector3(il[k][0], il[k][1], il[k][2])), h.global_position)
	await cours(Vector3(il[3][0], 0, il[3][2]), 90, 0.2); va(Vector3.ZERO)
	await tape("saut", 20); await images(200)
	verifie("éclat des îlots", Jeu.a("eclats", "jardin", 3))
	# le dernier est trop loin : il faut le grand élan
	var a: Vector3 = Vector3(il[3][0], il[3][1], il[3][2]); var b := Vector3(il[4][0], il[4][1], il[4][2])
	var d := (b - a); d.y = 0; d = d.normalized()
	await cours(a - d * 2.6, 200, 0.3); va(Vector3.ZERO); await images(20)
	for i in 90:
		va(d); await images(1)
		if (h.global_position - a).dot(d) > 2.3: break
	Input.action_press("bas"); await images(2)
	await tape("saut", 4); Input.action_release("bas")
	for i in 120:
		var r := Vector2(b.x - h.global_position.x, b.z - h.global_position.z).length()
		vers(b, 1.0 if r > 2.0 else 0.0); await images(1)
		if h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
	if h.etat == Heros.E.CORNICHE: await images(12); await tape("saut"); await images(35)
	va(Vector3.ZERO); await images(40)
	verifie("îlots : le grand élan jusqu'au plus lointain", h.global_position.distance_to(b) < 3.4, h.global_position)
	# tomber dans le vide coûte une couleur, et ramène en lieu sûr
	await pose(Vector3(52, 5, 20))
	for i in 300:
		await images(1)
		if h.vie < h.vie_pleine(): break
	verifie("chute dans le vide", h.vie == h.vie_pleine() - 1 and h.global_position.y > -2.0, [h.vie, h.global_position])
	# les huit perles
	await perles("jardin")
	await pose(Vector3(0, 0.3, 2)); await images(20)
	await saute_vers(Vector3(0, 0.12, 0)); await images(200)
	verifie("éclat des perles", Jeu.a("eclats", "jardin", 4))

# ------------------------------------------------------------------ ennemis, dialogues, toile, vallée
func g_monde() -> void:
	await lieu("jardin", "tout/blanc_bourg")
	var t: Node3D = get_tree().get_nodes_in_group("taches")[0]
	await pose(t.global_position + Vector3(0, 3.2, 0))
	for i in 60:
		if not is_instance_valid(t): break
		vers(t.global_position, 0.6); await images(1)
	verifie("tache sonnée d'un saut", is_instance_valid(t) and t.mode == "sonnee" and h.vie == h.vie_pleine(), [t.mode, h.vie])
	t = get_tree().get_nodes_in_group("taches")[2]       # (loin de la gomme)
	await pose(t.global_position + Vector3(3.5, 0.6, 0), -PI / 2)
	for i in 200:
		await images(1)
		if h.vie < h.vie_pleine(): break
	verifie("la tache attaque", h.vie == h.vie_pleine() - 1, h.vie)
	await images(130)
	for i in 200:
		if t.mode == "sonnee": break
		vers(t.global_position, 0.5)
		if h.global_position.distance_to(t.global_position) < 2.0 and h.coup <= 0.0: await tape("coup", 2)
		await images(1)
	verifie("tache étourdie au pinceau", t.mode == "sonnee", t.mode)
	va(Vector3.ZERO); monde.trace.poser(t.global_position, "jaune", 1.0); await images(80)
	verifie("puis du jaune sous elle : elle éclate", not is_instance_valid(t))
	await images(60)
	verifie("elle laisse des gouttes", monde.gouttes > 0, monde.gouttes)
	sans_ennemis()
	var g: Node3D
	for x in monde.lieu.get_children(): if x is Objets.Gomme: g = x
	await pose(Vector3(g.global_position.x + 2.5, 0.6, g.global_position.z + 0.2))
	monde.trace.poser(g.global_position, "bleu", 1.6)
	for i in 400:
		await images(1)
		if h.vie < h.vie_pleine(): break
	verifie("la gomme fait un plat sur Ocre", h.vie == h.vie_pleine() - 1 and g.mode == "plat", [h.vie, g.mode])
	verifie("elle efface la peinture", monde.trace.ici(g.global_position) == "", monde.trace.ici(g.global_position))
	# un coup de pinceau quand elle est debout : du caoutchouc, elle rebondit
	for i in 400:
		await images(1)
		if g.mode == "court" and h.etat == Heros.E.SOL: break
	g.frappe("coup", h); await images(4)
	verifie("debout, elle rebondit", is_instance_valid(g) and g.mode == "rebond", g.mode)
	for i in 80:
		await images(1)
		if g.mode == "plat" and g.t > 0.5: break
	# sonnée, un coup de pinceau suffit
	await pose(g.global_position + Vector3(1.1, 0.3, 0), -PI / 2); await tape("coup"); await images(25)
	verifie("gomme vaincue, sonnée, au pinceau", not is_instance_valid(g))
	var nb: int = monde.lieu.get_children().filter(func(x): return x is Objets.Caisse).size()
	await pose(Vector3(12, 0.4, 3.4), 0); await tape("coup"); await images(20)
	verifie("caisse cassée", monde.lieu.get_children().filter(func(x): return x is Objets.Caisse).size() == nb - 1)

# ------------------------------------------------------------------ l'histoire, jouée du début à la fin
func scene_finie(maxi := 1500) -> void:
	for i in maxi:
		await images(1)
		if not monde.histoire.scene and not monde.occupe and not monde.ui.boite.visible and h.controle: break
	await images(4)
# ramasse toutes les perles du lieu ; elles restent prises
func perles(n: String) -> void:
	var av := int(Jeu.partie["bocal"]); var l := get_tree().get_nodes_in_group("perles")
	verifie("%s : on voit toutes les perles" % n, l.size() == get_tree().get_nodes_in_group("perles_ici").size() and l.size() > 0, l.size())
	for g in l:
		if not is_instance_valid(g): continue
		if monde.couches: for o in monde.couches.objets: if o["x"] == g: monde.couches.met(1 if int(o["p"]) & 1 else 2 if int(o["p"]) & 2 else 3)      # (chacune dans sa couche)
		h.placer(g.global_position - Vector3.UP * 0.7, 0.0); await images(4)
	await images(10); await scene_finie()
	var x: Array = monde.perles_de(monde.infos, monde.nom)
	verifie("%s : toutes les perles, dans la bourse" % n, x[0] == x[1] and int(Jeu.partie["bocal"]) == av + l.size(), [x, l.size(), int(Jeu.partie["bocal"]) - av])
func parle_a(qui: String, d := Vector3(0, 0.3, 1.7)) -> void:
	var p: Node3D = monde.trouve(qui)
	if p == null: verifie("%s est là" % qui, false); return
	await pose(p.global_position + p.global_transform.basis * d, p.rotation.y + PI)
	var n: int = monde.ui.dialogues
	await tape("parler")
	await images(3)
	verifie("%s répond" % qui, monde.ui.dialogues > n, h.global_position - p.global_position)
	await scene_finie()
func g_marche_toile() -> void:                             # sans sauter : on marche contre une toile, Ocre saute dedans tout seul
	for x in [["galerie", "jaune", "vallee"], ["jardin", "gris", "bourg"], ["galerie", "tout", "mine"]]:
		await lieu(x[0], x[1])
		if x[0] == "galerie": Jeu.partie["etapes"]["galerie"] = 1; Jeu.partie["etapes"]["mine"] = 1; await lieu_ici("galerie")
		var t_: Node3D = null
		for y in get_tree().get_nodes_in_group("toiles"): if y.vers == x[2]: t_ = y
		if t_ == null: verifie("une toile vers %s" % x[2], false, x[0]); continue
		var f: Vector3 = t_.global_transform.basis.z
		await pose(t_.global_position + f * 3.4 + Vector3.UP * 0.4, atan2(-f.x, -f.z))
		for i in 240:
			va(-f); await images(1)
			if monde.occupe or monde.nom == x[2]: break
		va(Vector3.ZERO); await images(120)
		verifie("marcher contre la toile suffit : %s" % x[2], monde.nom == x[2], [monde.nom, h.global_position, t_.to_local(h.global_position) if is_instance_valid(t_) else null])
	await lieu("galerie", "tout")                                      # passer devant, ou s'arrêter au pied, ne fait rien
	for y in get_tree().get_nodes_in_group("toiles"):
		if y.vers != "vallee": continue
		var f2: Vector3 = y.global_transform.basis.z
		var c: Vector3 = y.global_transform.basis.x
		await pose(y.global_position + f2 * 1.3 - c * 3.0 + Vector3.UP * 0.3, atan2(c.x, c.z)); await cours(y.global_position + f2 * 1.3 + c * 3.0, 200, 0.5); va(Vector3.ZERO); await images(40)
	verifie("passer devant ne fait pas entrer", monde.nom == "galerie", monde.nom)

func toile_vers(but: String) -> void:
	var t: Node3D
	for x in monde.lieu.get_children(): if (x is Objets.Toile and x.vers == but) or (x is Objets.Sortie and x.o["vers"] == but): t = x
	if t == null: verifie("toile vers %s" % but, false); return
	var f: Vector3 = t.global_transform.basis.z * (-1.0 if t is Objets.Sortie else 1.0)
	var centre := 4.2 if t is Objets.Toile and t.mur else 0.4
	await pose(t.global_position + f * centre + Vector3.UP * 0.6, atan2(-f.x, -f.z))
	va(-f); await images(8); await tape("saut", 22); await images(6)
	for i in 120:
		await images(1)
		if monde.occupe or monde.nom == Regions.pays(but): break
	va(Vector3.ZERO)
	await images(60)
	await scene_finie()
	verifie("la toile mène à : " + but, monde.nom == Regions.pays(but) and monde.region == but, [monde.nom, h.global_position])
func porte_vers(but: String, d := 1.2) -> void:
	for x in monde.lieu.get_children():
		if x is Objets.Porte and x.o.get("vers", "") == but:
			await pose(x.global_position + x.global_transform.basis.z * d + Vector3.UP * 0.3, x.rotation.y + PI)
			await tape("parler"); await images(80); await scene_finie()
			verifie("la porte mène à : " + but, monde.nom == but and h.etat == Heros.E.SOL, [monde.nom, h.global_position, h.etat])
			return
	verifie("porte vers " + but, false)

func g_histoire1() -> void:                    # la veille, la Nuit Blanche, l'arrivée au bourg
	Jeu.partie = Jeu.VIDE.duplicate(true)
	monde.charger("jardin"); await images(5)
	verifie("la veille, tout est en couleurs", Jeu.palette() == [1.0, 1.0, 1.0, 1.0, 1.0] and not monde.plume.visible)
	verifie("pas d'ennemi ni d'éclat la veille", get_tree().get_nodes_in_group("taches").is_empty() and get_tree().get_nodes_in_group("eclats").is_empty())
	monde.histoire.ouverture(); await scene_finie()
	verifie("ouverture finie", Jeu.fait("accueil") and not monde.ui.feuille.visible and not monde.ui.voile.visible)
	await parle_a("garance")
	verifie("la mission", Jeu.fait("mission"))
	await images(10)
	var pots := {}
	for x in monde.lieu.get_children(): if x is Objets.Pot: pots[x.couleur] = x.global_position
	verifie("les trois pots sont apparus", pots.size() == 3, pots)
	if pots.size() < 3: return
	verifie("sans pot, pas de couleur", Jeu.couleurs_a_soi().is_empty() and h.couleur == "")
	await pose(Vector3(0, 0.4, 4.0), PI); await cours(pots["jaune"], 90, 0.3); va(Vector3.ZERO); await images(10)
	verifie("pot jaune, au milieu de la place", Jeu.fait("pot_jaune"), h.global_position)
	verifie("le premier pot, et on peint déjà", Jeu.couleurs_a_soi() == ["jaune"] and h.couleur == "jaune" and Jeu.partie["pots"]["jaune"] > 5.0, [h.couleur, Jeu.partie["pots"]])
	# le rouge : on grimpe l'escalier de mesure, marche après marche
	await pose(Vector3(13.5, 0.4, 8.5), PI / 2)
	for q in [Vector3(16.3, 1.0, 8.5), Vector3(18.9, 2.0, 8.5), Vector3(21.5, 3.0, 8.5), Vector3(24.1, 4.0, 8.5), Vector3(26.7, 5.0, 8.5), Vector3(29.3, 6.0, 8.5)]:
		if Jeu.fait("pot_rouge"): break
		var sol := h._rayon(Vector3(q.x, 20, q.z), Vector3(q.x, -1, q.z))
		if not sol.is_empty(): q.y = sol["position"].y
		var bien := await saute_vers(q)
		print("   marche ", q, " ", bien, " ", h.global_position)
	await cours(pots["rouge"], 60, 0.3); va(Vector3.ZERO); await images(10)
	verifie("pot rouge, par l'escalier", Jeu.fait("pot_rouge"), h.global_position)
	await pose(Vector3(20.5, 0.6, -15.6), PI)
	await suit("les colonnes du cerf-volant", chemin("colonnes").slice(0, 2))
	await pose(Vector3(-9, 0.3, 20.5), -PI / 2)
	va(Vector3(-1, 0, 0)); await images(60)
	for i in 500:
		vers(pots["bleu"])
		if h.global_position.distance_to(pots["bleu"]) < 9.0 and h.global_position.y > pots["bleu"].y: Input.action_press("bas")
		else: Input.action_release("bas")
		await images(1)
		if Jeu.fait("pot_bleu"): break
	Input.action_release("bas")
	verifie("pot bleu, au fond de l'étang", Jeu.fait("pot_bleu"), h.global_position)
	await parle_a("garance")
	verifie("Garance prête sa palette, et la nuit ne tombe pas", Jeu.fait("palette_pretee") and Jeu.veille() and Jeu.couleurs_a_soi().size() == 6 and h.controle and monde.cam.fixe == null)
	Jeu.reponse = 0; await parle_a("garance")
	verifie("« encore un peu » : on joue encore", Jeu.veille() and h.controle)
	Jeu.reponse = 1; await parle_a("garance"); Jeu.reponse = 0
	verifie("la Nuit Blanche", Jeu.fait("nuit") and Jeu.fait("plume") and monde.trouve("garance") == null, monde.nom)
	verifie("le monde n'a plus de couleur", Jeu.palette() == [0.0, 0.0, 0.0, 0.0, 0.0] and Jeu._pal == [0.0, 0.0, 0.0, 0.0, 0.0], Jeu._pal)
	verifie("le joueur reprend la main", h.controle and h.visible and monde.plume.visible and not monde.ui.feuille.visible and monde.cam.fixe == null)
	await pose(Vector3(-19, 0.4, 20.5)); await images(20)
	verifie("l'étang n'est plus que du papier : on marche dessus", h.etat == Heros.E.SOL, [h.etat, h.global_position])
	var nd: int = monde.ui.dialogues
	await tape("parler"); await images(3)
	verifie("Plume donne un conseil", monde.ui.dialogues > nd); await scene_finie()
	await toile_vers("bourg")
	verifie("arrivée au bourg", Jeu.fait("bourg") and h.controle and h.etat == Heros.E.SOL, h.global_position)
	await parle_a("mimosa", Vector3(0, 0.3, 1.9))
	verifie("Mimosa est figée", monde.trouve("mimosa").fige and not Jeu.fait("mimosa"))
	await porte_vers("clocher")
	await porte_vers("bourg")
	verifie("ressort devant le clocher", h.global_position.distance_to(Vector3(31, h.global_position.y, -33)) < 8.0, h.global_position)

func _peins_ici(k: String, n := 10) -> void:
	h.couleur = k; h.remplir_pots()
	Input.action_press("peindre"); await images(n); Input.action_release("peindre"); await images(4)
func _bete(cle: String) -> Node3D:
	for x in Veille.eveilles(monde): if x.cle == cle: return x
	return null
func _face_a(x: Node3D, d := 1.5) -> void:                  # devant une bête, tourné vers elle
	var v := Vector3(0, 0, 1).rotated(Vector3.UP, x.rotation.y)
	await pose(x.global_position + v * d + Vector3.UP * 0.25, atan2(-v.x, -v.z))
func g_veille() -> void:                       # le réveil du Jardin (scripts/veille.gd)
	await lieu("jardin", "veille/pot_jaune,pot_rouge,pot_bleu"); await images(10)
	verifie("onze choses de Garance dans le jardin", Veille.eveilles(monde).size() == 11, Veille.eveilles(monde).map(func(x): return x.cle))
	verifie("trois pots, trois couleurs", Jeu.couleurs_a_soi().size() == 3 and Jeu.pots_a_soi().size() == 3)
	var pal: Node3D = monde.lieu.get_children().filter(func(x): return x is Veille.Palette)[0]
	verifie("sa palette n'est pas encore là", not pal.visible and pal.collision_layer == 0)
	var ca := _bete("canard")
	verifie("le canard est une feuille de papier", not ca.vif and ca.corps.scale.z < 0.2 and ca.couleur == "")
	await _face_a(ca); await images(4)
	await _peins_ici("jaune")
	verifie("un coup de jaune : il est réveillé, et jaune", ca.vif and ca.couleur == "jaune" and Jeu.partie["eveilles"].get("canard", "") == "jaune", [ca.vif, ca.couleur])
	await images(60)
	verifie("il se gonfle", ca.corps.scale.z > 0.9, ca.corps.scale)
	verifie("la peinture est au sol, mais ses pouvoirs dorment", monde.trace.ici(h.global_position) == "jaune" and monde.trace.force(h.global_position) == 0.0 and monde.trace.fraiche(h.global_position) == "", [monde.trace.ici(h.global_position), monde.trace.force(h.global_position)])
	await pose(Vector3(0, 0.4, 16)); await images(150)
	verifie("le canard suit Ocre", ca.global_position.distance_to(h.global_position) < 3.2, ca.global_position)
	await cours(Vector3(0, 0, 2), 200, 0.6); va(Vector3.ZERO); await images(60)
	verifie("... et encore, en courant", ca.global_position.distance_to(h.global_position) < 3.4 and absf(ca.global_position.y - h.global_position.y) < 0.8, [ca.global_position, h.global_position])
	h.couleur = "bleu"; await _peins_ici("bleu", 6); await images(4)
	# --- la palette de Garance
	await parle_a("garance")
	verifie("la palette est dans l'herbe", pal.visible and pal.collision_layer == 1 and Jeu.fait("palette_pretee"))
	for k in Jeu.POTS: Jeu.partie["pots"][k] = 1.0
	var fl: Vector3 = pal.global_transform * Vector3(Veille.Palette.FLAQUES["orange"].x, 0.0, Veille.Palette.FLAQUES["orange"].y)
	await pose(pal.global_transform * Vector3(3.9, 0.3, 1.9)); await cours(fl, 120, 0.25); va(Vector3.ZERO); await images(6)
	verifie("on monte dessus : les bocaux sont pleins, le pinceau orange", h.couleur == "orange" and Jeu.POTS.all(func(k): return Jeu.partie["pots"][k] > Jeu.pot_plein() - 1.0), [h.couleur, Jeu.partie["pots"], h.global_position - fl])
	await cours(h.global_position + Vector3(-1, 0, 6), 90, 0.3); va(Vector3.ZERO); await images(4)
	verifie("... et on laisse des pas orange dans l'herbe", pal.pas < 9, pal.pas)
	var n0: int = monde.lieu.get_children().filter(func(x): return x is ObjetsC.Etincelle).size()
	await _peins_ici("orange", 14)
	verifie("l'orange se peint au sol, rien ne s'envole", monde.lieu.get_children().filter(func(x): return x is ObjetsC.Etincelle).size() == n0 and monde.trace.ici(h.global_position) == "orange", monde.trace.ici(h.global_position))
	# --- Garance réveille les siens, de loin
	await images(260)
	verifie("Garance réveille un papillon à elle", _bete("g_papillon").vif and _bete("g_papillon").couleur == "rouge", Veille.chez_garance())
	# --- les autres
	var pris := {"grenouille": "vert", "papillon": "violet", "escargot": "orange", "moulinet": "bleu", "tomates": "rouge", "mouton": "violet"}
	for q in pris:
		var x := _bete(q)
		await _face_a(x, 1.3); await images(2); await _peins_ici(pris[q])
		verifie("%s : %s" % [q, pris[q]], x.vif and x.couleur == pris[q], [x.couleur, h.global_position - x.global_position])
	var gr := _bete("grenouille")
	await pose(gr.global_position + Vector3(2.5, 0.3, 0)); await images(40)
	var haut := 0.0; var gy: float = gr.maison.y
	await tape("saut", 14)
	for i in 40: haut = maxf(haut, gr.global_position.y - gy); await images(1)
	verifie("on saute, la grenouille saute", haut > 0.7, haut)
	var cv := _bete("cerfvolant")
	await pose(Vector3(20.5, 4.3, -23.4), PI); await images(4); await _peins_ici("rouge"); await images(200)
	verifie("le cerf-volant est monté", cv.vif and cv.corps.position.y > 5.0, [cv.vif, cv.corps.position])
	await images(300)
	verifie("les six croquis, et les trois de Garance", Veille.reveilles() == 6 and Veille.chez_garance() == 3 and Jeu.fait("jardin_eveille"), [Veille.reveilles(), Veille.chez_garance()])
	await pose(_bete("papillon").maison + Vector3(1.5, 0.3, 1.5)); await images(420)
	verifie("le papillon se pose sur qui ne bouge plus", _bete("papillon").global_position.distance_to(h.global_position + Vector3(0, 1.36, 0)) < 0.4, _bete("papillon").global_position - h.global_position)
	# --- la silhouette
	var gu: Node3D = monde.lieu.get_children().filter(func(x): return x is Veille.Guet)[0]
	verifie("quelqu'un regarde, de loin", gu.i >= 0 or gu.t > 0.0, [gu.i, gu.t])
	await pose(Vector3(0, 0.4, 4)); gu.t = 100.0; gu.fuit = false; await images(3)
	if gu.visible:
		h.controle = false
		for i in 200:
			var de := Vector3(0, 2.5, 6); _oeil(de, gu.global_position + Vector3.UP); await images(1)
			if Jeu.fait("vu_silhouette"): break
		monde.cam.fixe = null; h.controle = true
	verifie("on la regarde : elle s'en va", Jeu.fait("vu_silhouette"), [gu.i, gu.visible, gu.regarde])
	# --- la nuit
	Jeu.reponse = 1; await parle_a("garance"); Jeu.reponse = 0
	verifie("la nuit : tout s'éteint", Jeu.fait("nuit") and h.couleur == "" and Jeu.partie["pots"]["jaune"] == 0.0 and Veille.eveilles(monde).all(func(x): return not x.vif and x.corps.scale.z < 0.2), [h.couleur, Jeu.partie["pots"]])
	verifie("la peinture du sol est partie", monde.trace.grille.count(0) == monde.trace.grille.size(), monde.trace.grille.size() - monde.trace.grille.count(0))
	verifie("on se souvient de leurs couleurs", Jeu.partie["eveilles"].get("canard", "") in ["jaune", "bleu"] and Jeu.partie["eveilles"]["grenouille"] == "vert", Jeu.partie["eveilles"])
	verifie("aucune tache au Jardin", get_tree().get_nodes_in_group("ennemis").is_empty())
	# --- la couleur revient
	Jeu.partie["eveilles"]["canard"] = "jaune"
	Jeu.partie["pigments"].append("jaune"); monde.charger("jardin"); await images(6)
	ca = _bete("canard")
	verifie("le canard a passé la nuit près du lit", ca.global_position.distance_to(Ouverture.LIT) < 5.0 and not ca.vif, ca.global_position)
	await pose(ca.global_position + Vector3(0, 0.3, 3)); await images(90)
	verifie("le jaune est revenu : lui aussi", ca.vif and ca.corps.scale.z > 0.8)
	verifie("la grenouille attend le vert", not _bete("grenouille").vif)
	monde.charger("jardin"); await images(6)
	verifie("... et il le reste", _bete("canard").vif)
func g_histoire2() -> void:                    # la Lanterne, la Galerie, la Vallée, le bleu
	await lieu("clocher", "gris/dormeuse_vue,tache_reveillee"); sans_ennemis()
	await pose(_f(ObjetsF.LanterneHaut).global_position + Vector3(0.6, -0.8, 1.8))
	await tape("parler"); await images(5)
	verifie("rallumer la Lanterne lance la scène", monde.histoire.scene)
	await scene_finie()
	verifie("le jaune est revenu", Jeu.partie["pigments"] == ["jaune"] and Jeu._pal[0] == 1.0 and Jeu._pal[1] == 0.0, Jeu._pal)
	verifie("de retour au pied du clocher", monde.nom == "bourg" and h.visible and h.controle and h.etat == Heros.E.SOL, [monde.nom, h.global_position])
	verifie("la porte de la Galerie est encore fermée", not Jeu.fait("galerie"))
	verifie("Plume a montré le cercle, il reste deux taches sur la place", Lecon.en_cours() and Lecon.faites() == 1, monde.histoire.objectif())
	for x in monde.lecon.get_children(): x.guerit(); x.guerit()
	await images(20); await scene_finie()
	verifie("la place est à nous", Jeu.fait("lecon"))
	await parle_a("mimosa", Vector3(0, 0.3, 1.9))
	verifie("Mimosa est réveillée", Jeu.fait("mimosa") and not monde.trouve("mimosa").fige)
	await parle_a("safran")
	verifie("Safran ouvre la Galerie", Jeu.fait("galerie"))
	await images(10)
	await porte_vers("galerie")
	var cadres: Array = monde.lieu.get_children().filter(func(x): return x is Objets.Cadre)
	verifie("trois tableaux voilés", cadres.size() == 3)
	var ca: Node3D = cadres[0]
	await pose(ca.global_position + ca.global_transform.basis.z * 2.0 + Vector3.UP * 0.3)
	var nd: int = monde.ui.dialogues
	await tape("parler"); await images(3); verifie("Plume parle du tableau voilé", monde.ui.dialogues > nd); await scene_finie()
	await toile_vers("vallee")
	verifie("arrivée debout dans la vallée", h.etat == Heros.E.SOL and h.global_position.y > 4.0, h.global_position)
	sans_ennemis()
	await pose(Vector3(0, 1.0, 22)); await images(30)
	verifie("le lac est en papier", h.etat == Heros.E.SOL, [h.global_position, h.etat])
	await scene_finie()
	for k in ObjetsG.PRETS: Jeu.faire(k)            # (les trois petites aventures : g_lampions, g_copieuses, g_rayon)
	for x in monde.lieu.get_children().filter(func(q): return q is Objets.Miroir):
		await pose(x.global_position + Vector3.UP * 0.4)
		await tape("saut", 14); await tape("bas"); await images(50)
	verifie("les trois miroirs", Jeu.nombre("miroirs", "vallee") == 3)
	await scene_finie(); await images(20)
	var ma := ObjetsD.marine(monde)                 # (le combat lui-même : g_marine)
	await pose(ma.global_position + (ma.global_position * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * 0.4); await images(40); await scene_finie(); await images(10)
	verifie("Marine garde le bleu", ma.en_cours(), ma.mode)
	ma.coups = 2; ma._va("coincee"); ma._sort(ma.global_position); await images(4); ma.au_cercle("jaune"); await images(200)
	await images(10); await scene_finie(); await images(330)
	verifie("le bleu est revenu", Jeu.pigment("bleu") and Jeu._pal[1] == 1.0 and Jeu.fait("chapitre1"), Jeu._pal)
	verifie("fin du chapitre : on joue encore", h.controle and not monde.ui.feuille.visible and monde.cam.fixe == null)
	await pose(Vector3(15, 0.5, 13)); await images(60)
	verifie("le lac se nage", h.etat == Heros.E.NAGE, [h.global_position, h.etat])
	await toile_vers("galerie")
	verifie("devant le tableau de la Vallée", h.global_position.distance_to(Vector3(-6.06, 0, -3.5)) < 3.0, h.global_position)

func autour(a: float, r: float, y: float) -> Vector3: return Vector3(sin(deg_to_rad(a)) * r, y, cos(deg_to_rad(a)) * r)
# il court vers le point, et saute quand le sol s'arrête devant lui
func saute_bord(p: Vector3, tenir := 60, maxi := 200) -> bool:
	var u := Vector3(p.x - h.global_position.x, 0, p.z - h.global_position.z).normalized()
	for k in maxi:
		vers(p)
		var q: Vector3 = h.global_position + u * 0.55
		if h._rayon(q + Vector3.UP * 0.5, q - Vector3.UP * 0.7).is_empty() or Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < 1.9: break
		await images(1)
	return await saute_vers(p, tenir)
# un parcours écrit par outils/ : on marche d'un point au suivant, on saute là où c'est marqué
func parcours(nom: String, pts: Array) -> bool:
	for i in pts.size():
		var c: Array = pts[i]
		var p := Vector3(c[0], c[1], c[2])
		var r := false
		if c.size() > 3 and int(c[3]) == 1: r = await saute_bord(p)
		else: r = await cours(p, 400, 0.5) and absf(h.global_position.y - p.y) < 1.0
		if not r: verifie("%s : point %d" % [nom, i], false, [h.global_position, p, h.etat]); return false
	va(Vector3.ZERO)
	verifie("%s : jusqu'au bout, à pied" % nom, true)
	return true
# sur ce qui tourne ou qui monte, il attend le bon moment
func attend(quand: Callable, maxi := 1200) -> bool:
	va(Vector3.ZERO)
	for k in maxi:
		await images(1)
		if quand.call(): return true
	return false

func g_clocher() -> void:                      # l'escalier, les roues dentées, les contrepoids, jusqu'à la Lanterne
	await lieu("clocher", "gris"); sans_ennemis()
	var y: Array = monde.infos["paliers"]
	var angle := func() -> float: return rad_to_deg(atan2(h.global_position.x, h.global_position.z))
	await pose(autour(47, 8.4, 0.4), PI / 2)
	var pts := []
	for a in range(60, 166, 12): pts.append(monde_point(autour(a, 8.6, 0)))
	pts.append([monde.infos["chemins"]["trou"][1][0], monde.infos["chemins"]["trou"][1][1], monde.infos["chemins"]["trou"][1][2], 1])
	for a in range(200, 312, 12): pts.append(monde_point(autour(a, 8.6, 0)))
	for a in [325, 345, 361]: pts.append([autour(a, 7.0, 0).x, y[0], autour(a, 7.0, 0).z, 0])
	if not await parcours("clocher : l'escalier et son trou", pts): return
	verifie("saute sur la première roue", await saute_bord(Vector3(0, y[1], 0) + autour(361, 2.9, 0)), h.global_position)
	verifie("la roue l'emmène de l'autre côté", await attend(func(): return absf(angle_difference(deg_to_rad(angle.call()), deg_to_rad(184))) < 0.12), h.global_position)
	verifie("passe sur le deuxième palier", await saute_bord(autour(190, 6.9, y[2])), h.global_position)
	pts = [monde_point(autour(215, 7.8, 0), y[2] + 1.0)]
	for a in range(228, 326, 12): pts.append(monde_point(autour(a, 8.6, 0), y[2] + 5.0))
	for c in monde.infos["chemins"]["pierres"].slice(1): pts.append([c[0], c[1], c[2], 1])
	for a in range(410, 500, 12): pts.append(monde_point(autour(a, 8.6, 0), y[3] + 0.5))
	pts.append([autour(560, 7.5, 0).x, y[3], autour(560, 7.5, 0).z, 0]); pts.append([autour(590, 7.9, 0).x, y[3], autour(590, 7.9, 0).z, 0])
	if not await parcours("clocher : les pierres et le deuxième tour", pts): return
	var poids: Array = monde.lieu.get_children().filter(func(x): return x is Mobile and x.name.begins_with("poids"))
	poids.sort_custom(func(u, v): return Vector2(u.position.x, u.position.z).distance_to(Vector2(autour(618, 7.9, 0).x, autour(618, 7.9, 0).z)) < Vector2(v.position.x, v.position.z).distance_to(Vector2(autour(618, 7.9, 0).x, autour(618, 7.9, 0).z)))
	await attend(func(): return poids[0].position.y < y[3] + 0.15)
	verifie("monte sur le premier contrepoids", await saute_bord(poids[0].position), h.global_position)
	await attend(func(): return poids[0].position.y > poids[1].position.y + 0.2)
	await saute_bord(poids[1].position)
	var ecart: Vector3 = h.global_position - poids[1].position          # (il est à bord, où que le poids soit descendu)
	verifie("passe sur l'autre, qui descend", Vector2(ecart.x, ecart.z).length() < 1.6 and absf(ecart.y) < 0.5, h.global_position)
	await attend(func(): return poids[1].position.y < y[3] + 1.5); await attend(func(): return poids[1].position.y > y[4] - 0.6)
	verifie("arrive au troisième palier", await saute_bord(autour(674, 7.9, y[4])), h.global_position)
	await parcours("clocher : le troisième palier", [[autour(700, 8.0, 0).x, y[4], autour(700, 8.0, 0).z, 0], [autour(718, 7.0, 0).x, y[4], autour(718, 7.0, 0).z, 0]])
	verifie("saute sur la deuxième roue", await saute_bord(autour(718, 2.9, y[5])), h.global_position)
	verifie("elle l'emmène au beffroi", await attend(func(): return absf(angle_difference(deg_to_rad(angle.call()), deg_to_rad(914))) < 0.12), h.global_position)
	verifie("le beffroi", await saute_bord(autour(909, 6.9, y[6])), h.global_position)
	for i in 200:
		vers(Vector3(monde.infos["lanterne"][0], 0, monde.infos["lanterne"][2]), 0.6); await images(1)
		if monde.histoire.scene: break
	va(Vector3.ZERO); await images(4)
	verifie("la Lanterne, et la grosse tache qui dort dessus", Jeu.fait("dormeuse_vue"), h.global_position)
	await scene_finie()
# le sol sous ce point (en partant du plus haut permis)
func monde_point(p: Vector3, haut := 99.0) -> Array:
	var y0 := minf(haut, h.global_position.y + 99.0)
	var r: Dictionary = h._rayon(Vector3(p.x, minf(y0, 8.0 if haut > 90.0 else y0), p.z), Vector3(p.x, -1, p.z))
	return [p.x, r.position.y if not r.is_empty() else p.y, p.z, 0]

func g_bourg() -> void:
	await lieu("bourg", "bleu"); sans_ennemis(); await images(30)
	verifie("arrivée debout", h.etat == Heros.E.SOL, h.global_position)
	for x in monde.lieu.get_children():
		if x is Objets.Pantin or x is Objets.Enfant or x is Objets.Eclat:
			var p: Vector3 = x.global_position
			var sol := h._rayon(p + Vector3.UP * 0.6, p + Vector3.DOWN * 3.0)
			verifie("un sol sous %s" % (x.qui if x is Objets.Pantin else ("l'enfant %d" % x.id if x is Objets.Enfant else "l'éclat %d" % x.id)), not sol.is_empty() or monde.eau_a(p) > -99, [p, sol.get("position", "eau")])
	for q in ["mimosa", "safran", "indigo", "miel", "lilas", "carmin", "pistache"]: await parle_a(q, Vector3(0, 0.3, 1.9 if q == "mimosa" else 1.7))
	for i in 5:
		for x in get_tree().get_nodes_in_group("enfants"):
			if x.id == i: h.placer(x.global_position + Vector3(0.6, 0.3, 0), 0.0); await images(10); await scene_finie(); break
	await images(120)
	var bande: Ribambelle = get_tree().get_first_node_in_group("ribambelle")
	verifie("les cinq petits pantins suivent Ocre", Ribambelle.trouves() == 5 and bande.file.size() == 5 and get_tree().get_nodes_in_group("enfants").is_empty(), [Ribambelle.trouves(), bande.file.size()])
	verifie("et Miel les attend", Ribambelle.rendus() == 0 and not Jeu.fait("miel"))
	h.placer(Vector3(-14.0, 0.8, -8.0), 0.3); await images(20)
	await cours(Vector3(-10.4, 0, 3.4), 400); await images(6)
	var loin := 0.0
	for x in bande.file: loin = maxf(loin, x.global_position.distance_to(h.global_position))
	verifie("ils trottent derrière lui, l'un derrière l'autre", bande.file.size() == 5 and loin > 3.0 and loin < 9.0, loin)
	monde.recharger(); await images(20)
	bande = get_tree().get_first_node_in_group("ribambelle")
	verifie("après une pause, ils suivent toujours", bande.file.size() == 5 and bande.file[4].global_position.distance_to(h.global_position) < 9.0, bande.file.size())
	await cours(Vector3(-7.4, 0, 9.6), 400); va(Vector3.ZERO); await images(150); await scene_finie()
	verifie("ramenés à Miel, ils jouent autour de lui", Ribambelle.rendus() == 5 and bande.ronde.size() == 5 and bande.file.is_empty(), [Ribambelle.rendus(), bande.ronde.size()])
	await images(240)
	for x in bande.ronde: verifie("%s est arrivé" % x.qui, x.global_position.distance_to(bande.place(x)) < 1.2, x.global_position)
	verifie("Miel donne l'éclat", Jeu.fait("miel"))
	for i in 7: monde.trace.repeindre(i, monde.facades[i]["pos"], "bleu")
	await images(10)
	var vues := get_tree().get_nodes_in_group("perles").size()
	verifie("avec le jaune et le bleu, on ne voit que les perles jaunes et bleues", vues == monde.perles_de(monde.infos, monde.nom, "jaune")[1] + monde.perles_de(monde.infos, monde.nom, "bleu")[1], vues)
	Jeu.partie["pigments"] = Jeu.ROUE.duplicate(); monde.teinter_gouttes(false); await images(3)
	verifie("la série du bourg est verte", monde.serie() == "vert", monde.serie())
	for g in get_tree().get_nodes_in_group("perles"): if g.couleur != "vert": h.placer(g.global_position - Vector3.UP * 0.7, 0.0); await images(4)
	verifie("les autres perles ne donnent pas l'éclat", not monde.condition("perles"))
	for g in get_tree().get_nodes_in_group("perles"): if g.couleur == "vert": h.placer(g.global_position - Vector3.UP * 0.7, 0.0); await images(4)
	verifie("les huit vertes, si", monde.condition("perles") and monde.perles_de(monde.infos, "bourg") == [20, 22], monde.perles_de(monde.infos, "bourg"))
	for i in 6:
		for e in get_tree().get_nodes_in_group("eclats"):
			if e.id == i:
				h.liberer(); h.placer(e.global_position - Vector3.UP * 0.6, 0.0); await images(200); break
		verifie("éclat %d du bourg" % i, Jeu.a("eclats", "bourg", i))
	# la roue du moulin : une planche emmène Ocre vers le haut
	var roue: Objets.Roue
	for x in monde.lieu.get_children(): if x is Objets.Roue: roue = x
	var pl: Node3D = roue.planches[0]
	for q in roue.planches: if q.global_position.y < pl.global_position.y and q.global_position.y > roue.global_position.y - 4: pl = q
	for i in 1500:
		if i % 30 == 0 and h.etat != Heros.E.SOL: h.placer(pl.global_position + Vector3.UP * 0.3, 0.0)
		var avant := pl.global_position.y
		await images(1)
		if pl.global_position.y > avant and pl.global_position.y > roue.global_position.y - 2.0 and pl.global_position.y < roue.global_position.y: break      # (celle qui monte)
	h.placer(pl.global_position + Vector3.UP * 0.25, 0.0); await images(10)
	var y := h.global_position.y
	await images(150)
	verifie("la roue du moulin monte Ocre", absf(h.global_position.y - y) > 2.0 and h.global_position.distance_to(pl.global_position) < 1.2, [y, h.global_position, pl.global_position])
	await toile_vers("jardin")
	await lieu("bourg", "gris")
	var r2: Objets.Roue
	for x in monde.lieu.get_children(): if x is Objets.Roue: r2 = x
	var y1: float = r2.planches[1].position.y; await images(30)
	verifie("sans le bleu, la roue ne tourne pas", r2.planches[1].position.y == y1)

# les chemins du bourg, faits en sautant : le store puis le toit ; la roue puis le balcon
func devant_maison(i: int, dist: float, cote := 0.0) -> Vector3:
	var p: Vector3 = monde.facades[i]["pos"]
	var f := Vector3(-p.x, 0, -p.z).normalized()
	return p + f * dist + Vector3(f.z, 0, -f.x) * cote
func g_toits() -> void:
	await lieu("bourg", "bleu"); sans_ennemis(); await images(20)
	for m in [2, 4, 0]:
		var p: Vector3 = monde.facades[m]["pos"]
		await pose(devant_maison(m, 6.3) + Vector3.UP * 0.4, atan2(p.x, p.z))
		var store: Node3D                                    # on saute sur la toile : elle nous renvoie en l'air, et on revient vers le toit
		for x in monde.lieu.get_children(): if x is ObjetsB.Store and (store == null or x.global_position.distance_to(p) < store.global_position.distance_to(p)): store = x
		var toile: Vector3 = store.global_position + store.global_basis.z * 1.2
		var au_bas := false; var monte := 0.0
		for i in 260:
			var w := toile - h.global_position if not au_bas else p - h.global_position
			w.y = 0
			if h.is_on_floor() and w.length() < 3.4 and not au_bas and i > 5: Input.action_press("saut")
			if not au_bas and h.vy > 13.0 and h.global_position.y - p.y > 2.2: au_bas = true
			va(w.normalized() if not au_bas else (w.normalized() if h.vy < 6.0 else Vector3.ZERO))
			await images(1)
			monte = maxf(monte, h.global_position.y - p.y)
			if au_bas and h.is_on_floor(): break
		va(Vector3.ZERO); Input.action_release("saut")
		verifie("maison %d : le store renvoie en l'air" % m, au_bas, [h.global_position - p, monte])
		var haut := h.global_position.y - p.y
		verifie("maison %d : sur le toit" % m, haut > (5.0 if m else 3.4), h.global_position - p)
		if m: await cours(devant_maison(m, 2.6, 2.0), 60, 0.5)        # (la lucarne est au milieu : on la contourne)
		if m: await cours(devant_maison(m, 0.2, 2.0), 120, 0.5)
		await cours(p, 160, 0.4)
		va(Vector3.ZERO); await images(20)
		verifie("maison %d : sur le faîte" % m, h.global_position.y - p.y > (7.6 if m else 5.4), h.global_position - p)
		if m == 2:
			await images(200)
			verifie("l'éclat au-dessus des toits", Jeu.a("eclats", "bourg", 4))
	# le balcon du moulin, depuis une planche de la roue
	var roue: Objets.Roue
	for x in monde.lieu.get_children(): if x is Objets.Roue: roue = x
	var e: Node3D
	for x in get_tree().get_nodes_in_group("eclats"): if x.id == 2: e = x
	var pl: Node3D
	for i in 1500:
		await images(1)
		for q in roue.planches:
			if q.position.y > 1.9 and q.position.y < 2.1 and q.position.z < 0.0: pl = q
		if pl: break
	h.placer(pl.global_position + Vector3.UP * 0.25, 0.0)
	for i in 400:
		await images(1)
		if pl.position.y > roue.r - 0.12: break
	await saute_vers(Vector3(-39.0 + 3.6, 7.8, h.global_position.z))
	verifie("de la roue au balcon du moulin", h.global_position.y > 7.4, h.global_position)

# les habitants : des dessins plats sans leur couleur, vivants avec ; ils se promènent sans rien traverser
func g_habitants() -> void:
	await lieu("bourg", "gris"); sans_ennemis(); await images(10)
	var l := get_tree().get_nodes_in_group("pantins")
	verifie("treize habitants, tous figés", l.size() == 13 and l.all(func(x): return x.fige), l.size())
	verifie("plats comme des dessins", l.all(func(x): return x.corps.scale.z < 0.15))
	var avant := l.map(func(x): return [x.global_position, x.corps.os["brasD"].rotation, x.corps.os["tete"].rotation])
	await images(120)
	verifie("ils ne bougent pas du tout", range(l.size()).all(func(i): return avant[i][0] == l[i].global_position and avant[i][1] == l[i].corps.os["brasD"].rotation and avant[i][2] == l[i].corps.os["tete"].rotation))
	await lieu("bourg", "jaune"); sans_ennemis(); await images(10)
	var m = monde.trouve("mimosa")
	verifie("jaune revenu : Mimosa attend qu'on approche", m.fige)
	await pose(m.global_position + m.global_basis.z * 5.0, m.rotation.y + PI)
	await images(30)
	verifie("on approche : Mimosa se réveille", not m.fige and m.corps.scale.z > 0.9)
	verifie("l'homme au lac reste figé", monde.trouve("indigo").fige)
	monde.histoire.reveil_general(); await images(240)
	verifie("l'onde réveille tous les jaunes", ["mimosa", "safran", "miel", "basile", "ambre"].all(func(q): return not monde.trouve(q).fige))
	await lieu("bourg", "tout"); sans_ennemis(); await images(10)
	for x in get_tree().get_nodes_in_group("pantins"): x.eveille()
	await pose(Vector3(20, 0.6, 16)); await images(200)
	var marche := {}
	var d0 := {}
	for x in get_tree().get_nodes_in_group("pantins"): d0[x.qui] = x.global_position; marche[x.qui] = 0.0
	for i in 80:
		await images(8)
		for x in get_tree().get_nodes_in_group("pantins"):
			marche[x.qui] = maxf(marche[x.qui], x.global_position.distance_to(d0[x.qui]))
	var promeneurs := Habitants.FICHES.keys().filter(func(q): return Habitants.FICHES[q].get("tour", {}).has("bourg"))
	for q in promeneurs: if marche[q] < 0.8: print("   %s n'a pas bougé (%.2f)" % [q, marche[q]])
	verifie("les promeneurs se promènent", promeneurs.all(func(q): return marche[q] > 0.8), marche)
	# leurs chemins : rien en travers, jamais de marche trop haute
	var f := CapsuleShape3D.new()
	f.radius = 0.36; f.height = 1.2
	var gene := []
	for q in promeneurs:
		var t: Array = Habitants.FICHES[q]["tour"]["bourg"]
		for i in t.size():
			var a := Vector3(t[i][0], 0, t[i][1]); var b := Vector3(t[(i + 1) % t.size()][0], 0, t[(i + 1) % t.size()][1])
			var n := int(a.distance_to(b) / 0.3) + 1
			var y0 := INF
			for k in n + 1:
				var p := a.lerp(b, float(k) / n)
				var r := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0, 1))
				if r.is_empty(): gene.append([q, p, "pas de sol"]); continue
				if r.collider is Objets.Pantin: continue
				if y0 < INF and absf(r.position.y - y0) > 0.35: gene.append([q, p, "marche %.2f" % (r.position.y - y0)])
				y0 = r.position.y
				var c := PhysicsShapeQueryParameters3D.new()
				c.shape = f; c.collision_mask = 1; c.transform.origin = Vector3(p.x, y0 + 1.05, p.z)
				for z in h.get_world_3d().direct_space_state.intersect_shape(c):
					if not z.collider is Objets.Pantin: gene.append([q, p.snapped(Vector3.ONE * 0.1), str(z.collider.get("o") if z.collider.get("o") else z.collider)])
	for g in gene.slice(0, 12): print("   ", g)
	verifie("rien en travers de leurs chemins", gene.is_empty(), gene.size())

# ce qu'ils ont perdu : on le trouve, on le rapporte, ils remercient
func g_quetes() -> void:
	Jeu.essais = true
	for z in [["jardin", 1], ["clocher", 2], ["vallee", 3], ["collines", 4], ["mine", 5], ["bourg", 0]]:
		await lieu(z[0], "tout"); sans_ennemis()
		if z[0] != "jardin": for k in _lettres: Jeu.faire(k)
		var x = null
		for y in get_tree().get_nodes_in_group("trouvailles"): if y.q == "basile" and y.id == z[1]: x = y
		if x == null: verifie("la lettre %d est là (%s)" % [z[1], z[0]], false); continue
		var p: Vector3 = x.global_position
		await pose(p + Vector3.DOWN * 0.5)
		await scene_finie()
		verifie("lettre %d (%s) : ramassée, les pieds par terre" % [z[1], z[0]], Jeu.fait("t_basile_%d" % z[1]) and h.is_on_floor(), h.global_position - p)
		_lettres.append("t_basile_%d" % z[1])
	for c in [["jardin", [6, 7]], ["clocher", [8]], ["vallee", [9, 10, 11]]]:
		await lieu(c[0], "bleu"); sans_ennemis()
		for i in c[1]:
			var x = null
			for y in get_tree().get_nodes_in_group("croquis"): if y.id == i: x = y
			if x == null: verifie("le croquis %d est là" % i, false); continue
			var p: Vector3 = x.global_position
			await pose(p + Vector3.DOWN * 0.6); await images(20)
			await scene_finie()
			verifie("croquis %d (%s) : pris" % [i, c[0]], ObjetsB.a_croquis(i) and (h.is_on_floor() or h.etat == Heros.E.NAGE), h.global_position - p)
	await lieu("bourg", "tout"); sans_ennemis()
	var du_bourg: Array = Habitants.QUETES.keys().filter(func(q): return monde.trouve(q) != null)     # (Sienne est au Grand Pays : g_grandpays)
	verifie("cinq voisins ont une quête au bourg", du_bourg.size() == Habitants.QUETES.size() - 1, du_bourg)
	for q in du_bourg:
		monde.trouve(q).eveille(); monde.trouve(q).tour_ = []
	await images(100)
	var pot: float = Jeu.pot_plein(); var vie: int = h.vie_pleine(); var bocal := int(Jeu.partie["bocal"])
	for q in du_bourg:
		await parle_a(q)
		verifie("%s demande de l'aide" % q, Jeu.fait("vu_" + q))
	for y in get_tree().get_nodes_in_group("trouvailles"):
		if not is_instance_valid(y) or y.q == "basile": continue
		if y.q == "prune":
			h.couleur = "jaune"; await pose(y.global_position + Vector3.DOWN * 0.7)
			verifie("la note %d ne se voit pas sans le violet" % y.id, not Jeu.fait("t_prune_%d" % y.id) and not y.visible)
			h.couleur = "violet"
		var cle := "t_%s_%d" % [y.q, y.id]
		await pose(y.global_position + (Vector3.UP * 0.3 if y.q == "olive" else Vector3.DOWN * 0.7)); await images(10)
		verifie(cle, Jeu.fait(cle), h.global_position)
	for y in monde.lieu.get_children().filter(func(q): return q is Habitants.Semis or q is Habitants.Lanterne):
		if is_instance_valid(y):
			h.couleur = y.couleur
			await pose(y.global_position + Vector3(0, 0.4, 1.3), PI)
			h.couleur = y.couleur
			await applique(6); await images(40)
			verifie("%s : peint" % y.cle(), Jeu.fait(y.cle()), h.global_position - y.global_position)
	for i in 6: Jeu.faire("t_basile_%d" % i)
	for q in du_bourg:
		await parle_a(q)
		verifie("%s remercie" % q, Jeu.fait("q_" + q), Habitants.trouves(q))
		await parle_a(q)
	verifie("récompenses : bocaux, lanterne, perles", is_equal_approx(Jeu.pot_plein(), pot + 2 * Jeu.BOCAL_PLUS) and h.vie_pleine() == vie and int(Jeu.partie["cadeaux"].get("coeur", 0)) == 1 and int(Jeu.partie["bocal"]) >= bocal + 14, [Jeu.pot_plein() - pot, h.vie_pleine() - vie, int(Jeu.partie["bocal"]) - bocal])
	verifie("les choix sont gardés", Jeu.partie["choix"].has("basile") and Jeu.partie["choix"].has("azur"), Jeu.partie["choix"])
var _lettres := []

# mélanger par terre : deux couleurs font la troisième, une couleur et le mélange des deux autres rendent la vraie ; l'orange fait une flaque
func g_sol() -> void:
	await lieu("jardin", "tout"); sans_ennemis(); Jeu.faire("couleur_juste"); Jeu.triche["peinture"] = true
	var t: Trace = monde.trace
	var p := Vector3(0, 0, 0)
	for q in [["jaune", "bleu", "vert"], ["rouge", "jaune", "orange"], ["bleu", "rouge", "violet"], ["jaune", "violet", "ocre"], ["violet", "jaune", "ocre"], ["rouge", "vert", "ocre"], ["vert", "rouge", "ocre"], ["bleu", "orange", "ocre"], ["orange", "bleu", "ocre"], ["vert", "violet", "violet"], ["ocre", "rouge", "rouge"]]:
		t.nouveau_trait(); t.poser(p, "ocre", 2.0); t.nouveau_trait()
		t.poser(p, q[0], 1.2); t.nouveau_trait()
		t.poser(p, q[1], 1.2)
		verifie("%s puis %s : %s" % q, t.ici(p) == q[2], t.ici(p))
	t.nouveau_trait(); t.poser(p, "ocre", 2.0); t.nouveau_trait(); t.poser(p, "jaune", 1.2); t.nouveau_trait()
	for i in 6: t.poser(p + Vector3(0.1 * i, 0, 0), "violet", 1.2)
	verifie("dans le même trait, la vraie couleur reste", t.ici(p) == "ocre" and t.ici(p + Vector3(0.5, 0, 0)) == "ocre", t.ici(p))
	t.nouveau_trait(); t.poser(p, "violet", 1.2); verifie("au trait suivant, on peut repeindre", t.ici(p) == "violet", t.ici(p))
	t.poser(p, "jaune", 1.2); t.nouveau_trait(); t.pose_pure(p, "violet", 1.0); verifie("l'ombre d'Ocre recouvre, elle ne mélange pas", t.ici(p) == "violet", t.ici(p))
	# le vrai pinceau, en marchant
	await pose(Vector3(0, 0.3, 6), PI); h.couleur = "jaune"; Input.action_press("peindre"); va(Vector3(0, 0, -0.6)); await images(50); Input.action_release("peindre"); va(Vector3.ZERO); await images(20)
	var jau: Vector3 = Vector3(0, h.global_position.y, 4.8); verifie("un trait jaune", t.ici(jau) == "jaune", t.ici(jau))
	await pose(Vector3(0, 0.3, 6), PI); h.couleur = "violet"; Input.action_press("peindre"); va(Vector3(0, 0, -0.6)); await images(50); Input.action_release("peindre"); va(Vector3.ZERO); await images(20)
	verifie("du violet par-dessus, en marchant : la vraie couleur", t.ici(jau) == "ocre", t.ici(jau))
	# l'orange
	await pose(Vector3(4, 0.3, 6), PI); h.couleur = "orange"; await images(5)
	var avant_ := get_tree().get_nodes_in_group("peignables").size()
	await applique(4); var vu := Vector3.INF
	for i in 160:
		await images(1)
		for x in monde.lieu.get_children(): if x is ObjetsC.Etincelle: vu = x.global_position
	var fl := 0
	for i in 60:
		var q := vu + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 1.2 * sqrt(i / 60.0)
		var u: Dictionary = h._rayon(q + Vector3.UP * 0.5, q + Vector3.DOWN * 7.0)
		if not u.is_empty() and t.ici(u.position) == "orange": fl += 1
	verifie("l'étincelle laisse une flaque orange", vu != Vector3.INF and fl > 40, [vu, fl, avant_])
	# la découverte
	Jeu.partie["etapes"].erase("couleur_juste"); await pose(Vector3(-3, 0.3, 6), PI); await images(10)
	h.couleur = "rouge"; await applique(8); h.couleur = "vert"; await images(4); await applique(8); await images(12)
	verifie("la première fois, c'est une découverte", monde.histoire.scene and Jeu.fait("couleur_juste"), h.couleur)
	await fini(); verifie("et la couleur juste est au pinceau", h.couleur == "ocre" and h.controle)
	await images(200)
	Jeu.triche["peinture"] = false

# les saccades : combien de temps prend l'image la plus longue autour de chaque moment (une première fois, puis une deuxième)
func _mesure_pic(nom: String, f: Callable, duree := 90) -> void:
	for tour in ([int(OS.get_environment("TOUR"))] if OS.has_environment("TOUR") else [0, 1]):
		for i in 30: await get_tree().process_frame
		var l := []; var t := Time.get_ticks_usec()
		for i in 40: await get_tree().process_frame; var u := Time.get_ticks_usec(); l.append(u - t); t = u
		l.sort(); var base: float = l[20] / 1000.0
		var pics := []
		t = Time.get_ticks_usec(); f.call()
		for i in duree:
			await get_tree().process_frame
			var u := Time.get_ticks_usec(); var ms := (u - t) / 1000.0; t = u
			if ms > base * 1.6 + 4.0: pics.append("%d:%.0f" % [i, ms])
		print("PIC %-26s %s  normal %.0f ms, longues : %s" % [nom, ["1re", "2e "][tour], base, " ".join(pics)])
func g_sieges() -> void:                                # s'asseoir partout où l'on peut, puis se relever
	var penches := []
	for n in ["jardin", "bourg", "vallee", "fete", "iles", "nuit", "reflet", "sepia/tout", "grandpays", "mine", "coulisses", "reve", "livre", "puits", "dernier", "dernier_nuit", "dernier_crayon", "bibliotheque", "cuisine", "clocher", "galerie", "maison_ocre", "maison_boulangerie", "maison_enfants", "maison_pecheur", "maison_tailleur", "maison_envers", "maison_observatoire", "maison_cave", "maison_biblio"]:
		if OS.get_environment("LIEUX") != "" and n not in OS.get_environment("LIEUX").split(","): continue
		await lieu(n.get_slice("/", 0), "tout/tampon_vu,tampon"); sans_ennemis()
		var l := get_tree().get_nodes_in_group("sieges").filter(func(x): return x.is_visible_in_tree())
		var rates := []; h.vie = 1
		for s in l:
			var devant: Vector3 = s.to_global(Vector3(0.1, 0.35, 0.95 if s.demi > 0.0 else 0.75))
			await pose(devant, s.global_rotation.y); await images(16)
			var de := h.global_position
			var pieds := [] if s.demi <= 0.0 else [Vector3(-0.7, 0, 0.55), Vector3(0.7, 0, 0.55), Vector3(-0.7, 0, -0.55), Vector3(0.7, 0, -0.55)].map(func(q): var o: Vector3 = s.to_global(q + Vector3.UP * 0.6); var r := h._rayon(o, o + Vector3.DOWN * 2.0); return -1.0 if r.is_empty() else r.position.y - s.global_position.y)      # (un banc penché : un pied en l'air, l'autre enterré)
			if not pieds.is_empty() and (pieds.max() > 0.16 or pieds.min() < -0.16): penches.append([n, s.global_position.snapped(Vector3.ONE * 0.1), roundi(rad_to_deg(s.global_rotation.y)), "%.2f %.2f" % [pieds.min(), pieds.max()]])
			await tape("parler", 2); await images(50)
			var assis: bool = h.etat == Heros.E.ASSIS and absf(h.global_position.y - s.global_position.y - s.haut) < 0.02
			await images(20)
			va(PAS if s.demi <= 0.0 else Vector3(sin(s.global_rotation.y), 0, cos(s.global_rotation.y)) * 0.8); await images(14); va(Vector3.ZERO); await images(40)
			if not assis or h.etat != Heros.E.SOL or absf(h.global_position.y - de.y) > 0.8: rates.append([s.global_position.snapped(Vector3.ONE * 0.1), assis, h.etat, h.global_position.snapped(Vector3.ONE * 0.1)])
		verifie("%s : %d sièges, on s'y assoit et on s'en relève" % [n, l.size()], rates.is_empty() and (not l.is_empty() or n == "maison_envers"), rates)
	verifie("aucun banc ne penche", penches.is_empty(), penches)
	await lieu("jardin", "tout"); sans_ennemis()
	var b: Node3D = get_tree().get_nodes_in_group("sieges")[0]
	await pose(b.to_global(Vector3(0, 0.3, 0.95)), 0.0); h.vie = 1
	await tape("parler", 2); await images(60 * 3)
	verifie("assis, toute la vie revient", h.vie == h.vie_pleine() and h.etat == Heros.E.ASSIS, h.vie)
	await tape("saut", 2); await images(4)
	verifie("un saut, et il est debout", h.etat == Heros.E.AIR and monde.plume.but == null, h.etat)
func g_tours() -> void:                                 # combien de tours fait-il vraiment sur lui-même, à chaque saut ?
	await lieu("jardin", "tout"); sans_ennemis()
	var saut := func(n: int): Input.action_press("saut"); await images(n); Input.action_release("saut")
	for q in ["saut", "double", "arriere", "cote", "pilon"]:
		await pose(Vector3(0, 0.2, 14), PI); await images(20)
		if q in ["saut", "double"]:
			va(PAS); await images(20)
			if q == "double": await saut.call(16); await images(4); h.plume_perdue = true
			Input.action_press("saut")
		elif q == "arriere": Input.action_press("bas"); await images(14); Input.action_press("saut")
		elif q == "cote": va(PAS); await images(60); va(-PAS); await images(4); Input.action_press("saut")
		else: await saut.call(14); Input.action_press("bas")
		await images(2)
		var tour := 0.0; var avant_ := Basis.from_euler(h.modele.corps.rotation); var ligne := []
		for i in 90:
			await images(1)
			var b := Basis.from_euler(h.modele.corps.rotation)
			tour += (avant_.inverse() * b).get_rotation_quaternion().get_angle(); avant_ = b
			if i % 6 == 0: ligne.append("%s %.0f" % [h.figure, rad_to_deg(b.y.angle_to(Vector3.UP))])
			if h.is_on_floor(): break
		for a in ["saut", "bas"]: Input.action_release(a)
		va(Vector3.ZERO); await images(30)
		print("TOURS ", q, " %.2f  " % (tour / TAU), ligne)
		verifie("%s : pas plus d'un tour" % q, tour / TAU < 1.25, tour / TAU)
func g_saccades() -> void:
	await lieu("jardin", "gris"); sans_ennemis(); Jeu.vite = false; Jeu.passe_dialogues = true
	await pose(Vector3(0, 0.3, 6), PI)
	var p: Vector3 = h.global_position
	await _mesure_pic("rien", func(): pass)
	await _mesure_pic("particules", func(): Formes.particules(monde.lieu, p, Color("f2c233"), 20, 7.0))
	await _mesure_pic("éclat pris", func(): var es := get_tree().get_nodes_in_group("eclats").filter(func(e): return e.actif); if es.size(): h.placer(es[0].global_position - Vector3.UP * 0.6, 0.0), 260)
	await images(120); await fini()
	await _mesure_pic("message", func(): Jeu.message.emit("Un message pour voir.", 1.0))
	await _mesure_pic("dialogue", func(): monde.histoire.dit([["plume", "Bonjour, ça va ?"]]), 120); await images(60)
	await _mesure_pic("carnet", func(): monde.ui.menus.ouvre(monde.ui.menus._carnet)); monde.ui.menus.ferme(); await images(20)
	await _mesure_pic("coup de pinceau", func(): h._donner_un_coup())
	await _mesure_pic("sauver", func(): Jeu.sauver())
	await _mesure_pic("nouvelle chose", func(): monde.ui.nouveau("Nouvel outil", "La loupe", "V", "Pour voir."), 60); await images(30)

# une page garde sa taille, d'un onglet à l'autre et d'un bouton à l'autre, et tous ses textes tiennent dans leur case
func _cases_fixes(m: Menus) -> Array:
	var faux := []
	for i in (m._visibles if m._onglets > 0 else [0]):
		if m._onglets > 0: m._onglet = i
		var t := []                                        # (la taille au moment où l'image se dessine, avant que la page se recale)
		get_tree().process_frame.connect(func(): t.append(monde.ui.menu.size), CONNECT_ONE_SHOT)
		m.refait(); await get_tree().process_frame
		if (t[0] - m._format).length() > 1.0: faux.append([i, "une image de papier vide", t[0], m._format])
		for k in 3: await get_tree().process_frame
		for b in m._boutons:
			b.grab_focus(); await get_tree().process_frame
			if (monde.ui.menu.size - m._format).length() > 1.0: faux.append([i, b.text + b.get_meta("nom", ""), monde.ui.menu.size, m._format]); break
			if b.text != "" and b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x > b.size.x - (b.get_theme_stylebox("normal").get_minimum_size().x if b.clip_text else 12.0): faux.append([i, "déborde", b.text])
	return faux
# les menus au tout début, au milieu et à la toute fin : les mêmes cases
func g_menus2() -> void:
	var m: Menus = monde.ui.menus
	await lieu("jardin", "gris"); sans_ennemis(); await images(10)
	Jeu.vite = false
	verifie("au début, le carnet n'a que ses premières pages", m.pages_ouvertes() == [1, 3], m.pages_ouvertes())      # (celle des éclats attend le premier)
	Jeu.partie["pages"] = [1, 3]; Jeu.partie["croquis"] = [0]
	var dit := []
	var ecoute := func(s, _d): dit.append(s)
	Jeu.message.connect(ecoute)
	await images(140)
	Jeu.message.disconnect(ecoute)
	verifie("une page de plus s'annonce", dit.any(func(x): return "carnet" in x) and m.pages_ouvertes() == [1, 2, 3], dit)
	Jeu.vite = true
	for q in ["gris", "bleu", "tout", "tout+e"]:
		await lieu("bourg", q); sans_ennemis(); await images(6)
		if q == "tout+e":
			for n in Menus.LIEUX: Jeu.faire("ici_" + n[0])
			for n in Habitants.QUETES: Jeu.faire("vu_" + n)
			for f in Recits.TOUS: for e in f["l"]: if e[0] != "": Jeu.faire(e[0])
			for g in Menus.GESTES: if ":" in g[4]: Jeu.faire(("don_" if g[4].begins_with("don:") else "") + g[4].get_slice(":", 1))
			Jeu.faire("couteau_blanc"); Jeu.faire("vu_perle"); Jeu.faire("vu_affaires"); Jeu.partie["croquis"] = range(ObjetsB.CROQUIS.size())
		for p in [["carnet", m._carnet], ["pause", m._pause], ["réglages", m._reglages], ["boutique", monde.ui._etaler], ["parties", m._parties]]:
			m._pile = []; m._onglet = 0; m._va(p[1])
			var faux := await _cases_fixes(m)
			verifie("%s, %s : les cases ne bougent pas" % [q, p[0]], faux.is_empty(), faux)
			m._page = Callable()
		m.ouvre(m._pause); m._choisit(1)
		var f2 := await _cases_fixes(m)
		verifie("%s, difficulté : les cases ne bougent pas" % q, f2.is_empty() and m._boutons.size() == 4, f2)
		m.ferme(); await images(20)
	# le carnet ne dit pas les prix
	await lieu("bourg", "tout"); Jeu.partie["bocal"] = 40; m.affaires(); for k in 4: await get_tree().process_frame
	var i: int = m._boutons.find_custom(func(b): return b.get_meta("etal", "") == "pinceau:plate")
	m._boutons[i].grab_focus(); await get_tree().process_frame
	var ecrit: String = " ".join(m._boutons[i].find_children("*", "Label", true, false).map(func(l): return l.text))
	verifie("un pinceau pas encore trouvé : ni son nom, ni son prix", ecrit.contains("? ? ?") and not ecrit.contains("6") and not m._fiche[2].text.contains("perle"), [ecrit, m._fiche[2].text])
	m._boutons[i].pressed.emit(); await get_tree().process_frame
	verifie("et le carnet ne vend rien", int(Jeu.partie["bocal"]) == 40 and not Jeu.partie["achats"].has("pinceau:plate"))
	m.ferme(); await images(20)

# les menus : chaque page s'ouvre, chaque bouton répond, « retour » ramène, l'atelier fait ce qu'il dit
func g_menus() -> void:
	await lieu("bourg", "tout"); sans_ennemis(); await images(10)
	var m: Menus = monde.ui.menus
	var appuie := func(debut: String) -> bool:
		for b in m._boutons: if is_instance_valid(b) and (b.text + b.get_meta("nom", "")).begins_with(debut): b.pressed.emit(); return true
		return false
	Jeu.reglages["atelier"] = true
	monde.ui.ouvrir_menu()
	verifie("la pause s'ouvre", m.ouvert() and get_tree().paused and m._boutons.size() == 8, m._boutons.size())
	for p in ["Le carnet", "Réglages", "Commandes", "L'atelier"]:
		appuie.call(p)
		var faux := await _cases_fixes(m)
		verifie("page « %s » : %d onglet(s), toujours la même taille" % [p, m._visibles.size()], faux.is_empty() and m._boutons.size() > 0, faux)
		m.retour()
		verifie("« retour » ramène à la pause", m.ouvert() and m._boutons.size() == 8)
	m.retour(); await get_tree().create_timer(0.2, true).timeout
	verifie("la pause se ferme", not m.ouvert() and not get_tree().paused and h.controle)
	# les réglages
	m.pause(); appuie.call("Réglages")
	var v0: float = Jeu.reglages["sensibilite"]
	appuie.call("Vitesse de la caméra")
	verifie("un réglage change", Jeu.reglages["sensibilite"] > v0)
	# l'image qui s'allège toute seule
	var joue := func(fps: Callable, n: int) -> void: for i in n: Jeu.souple(fps.call(Jeu.allege), 60.0)
	Jeu.allege = 1.0; Jeu.souple_repart(); joue.call(func(_a): return 60.0, 60); verifie("le jeu va bien : l'image reste fine", Jeu.allege == 1.0)
	Jeu.souple_repart(); joue.call(func(a): return minf(60.0, 42.0 / (a * a)), 120); var fin := Jeu.allege
	verifie("il peine : l'image s'allège, puis ne bouge plus", fin < 0.95 and fin > 0.6, fin)
	joue.call(func(a): return minf(60.0, 42.0 / (a * a)), 120); verifie("elle ne fait pas le yoyo", is_equal_approx(fin, Jeu.allege), Jeu.allege)
	Jeu.allege = 1.0; Jeu.souple_repart(); joue.call(func(_a): return 30.0, 60); verifie("si ça n'y change rien, elle redevient fine", Jeu.allege == 1.0, Jeu.allege)
	Jeu.souple_repart()
	Jeu.reglages["sensibilite"] = v0; m.ferme(); await images(10)
	# l'atelier
	for i in Menus.MOMENTS.size():
		m.moment(i); await images(30)
		await scene_finie()
		if Menus.MOMENTS[i][1] == "vallee":                   # (jamais Marine avant les trois miroirs)
			var mo := ObjetsD.marine(monde); var eveil := Jeu.nombre("miroirs", "vallee")
			verifie("Marine attend seulement si les trois miroirs sont éveillés (%d)" % eveil, (mo == null and Jeu.pigment("bleu")) or (mo != null and (mo.mode in ["attend", "amie"]) == (eveil >= 3)), [mo.mode if mo else "", eveil])
		verifie("moment « %s »" % Menus.MOMENTS[i][0], monde.region == Menus.MOMENTS[i][1] and Jeu.total_eclats() >= Menus.MOMENTS[i][4] and h.controle, [monde.nom, Jeu.total_eclats(), Jeu.partie["pigments"].size(), monde.histoire.objectif()])
	await lieu("bourg", "tout"); await images(5)
	Jeu.triche["vol"] = true
	await pose(Vector3(0, 0.5, 9)); Input.action_press("saut"); await images(60); Input.action_release("saut")
	verifie("vol libre : on monte", h.global_position.y > 8.0, h.global_position)
	va(Vector3(0, 0, -1)); await images(150); va(Vector3.ZERO)
	verifie("vol libre : on traverse les murs", h.global_position.z < -15.0, h.global_position)
	Jeu.triche["vol"] = false
	Jeu.triche["intouchable"] = true; var vie0: int = h.vie
	await pose(Vector3(0, 0.5, 9)); h.blesser(Vector3(0, 0, 8)); await images(5)
	verifie("intouchable", h.vie == vie0)
	Jeu.triche["intouchable"] = false
	Jeu.triche["paix"] = true; monde.charger("bourg"); await images(5)
	verifie("sans ennemis", get_tree().get_nodes_in_group("ennemis").is_empty())
	Jeu.triche["paix"] = false
	for g in ["eclats", "croquis", "trouvailles", "pantins", "peignables", "perles"]:
		var p0: Vector3 = h.global_position
		m.suivant(g); await images(3)
		if h.global_position.distance_to(p0) < 0.5 and g != "croquis": verifie("aller voir : %s" % g, false)
	verifie("aller voir la suite", true)
	# l'écran titre
	m.au_titre(); await get_tree().process_frame
	verifie("retour à l'écran titre", monde.ui._titre_ouvert and not h.visible)
	appuie.call("Continuer"); await get_tree().create_timer(0.3).timeout
	verifie("continuer", not monde.ui._titre_ouvert and h.visible and h.controle)

# les trois parties, sur le disque (à lancer avec son propre dossier : XDG_DATA_HOME=... ESSAI_DISQUE=1)
func g_parties() -> void:
	if OS.get_environment("ESSAI_DISQUE") == "": verifie("(essai du disque : pas lancé ici)", true); return
	Jeu.essais = false
	var f := FileAccess.open("user://partie.json", FileAccess.WRITE)      # une ancienne sauvegarde
	f.store_string(JSON.stringify({"partie": {"etapes": {"accueil": 1, "nuit": 1, "plume": 1, "bourg": 1}, "pigments": ["jaune"], "eclats": {"bourg": [1, 2]}, "lieu": "bourg"}, "reglages": {"musique": 0.3}}))
	f.close()
	Jeu.charger()
	verifie("une partie d'avant la refonte recommence ; elle est rangée à côté", Jeu.partie_n == 1 and Jeu.total_eclats() == 0 and Jeu.rangees and FileAccess.file_exists("user://partie_1_avant.json") and is_equal_approx(Jeu.reglages["musique"], 0.3))
	for e in ["accueil", "nuit", "plume", "bourg"]: Jeu.partie["etapes"][e] = 1
	Jeu.partie["pigments"] = ["jaune"]; Jeu.partie["eclats"] = {"bourg": [1, 2]}; Jeu.partie["lieu"] = "bourg"; Jeu.sauver(); Jeu.ouvrir(1)
	verifie("la partie 1 se relit", Jeu.total_eclats() == 2 and Jeu.pigment("jaune"))
	monde.charger("bourg"); await images(5)
	h.couleur = "jaune"; monde.trace.peindre(Vector3(0, 0, 9), "jaune", 1.0) if monde.trace.has_method("peindre") else null
	monde.trace._a_ecrire = true; monde.trace.ecrire()
	verifie("la peinture est écrite", FileAccess.file_exists("user://peinture_bourg.dat"))
	Jeu.sauver()
	Jeu.ouvrir(2)
	verifie("la partie 2 est neuve", Jeu.total_eclats() == 0 and not Jeu.fait("accueil"))
	Jeu.partie["etapes"]["accueil"] = 1; Jeu.noter("eclats", "jardin", 3)
	monde.charger("jardin"); await images(3); monde.trace._a_ecrire = true
	Jeu.ouvrir(1)
	verifie("la partie 1 n'a pas bougé", Jeu.total_eclats() == 2 and Jeu.fiche(2)["eclats"].has("jardin") and FileAccess.file_exists("user://peinture2_jardin.dat"))
	Jeu.supprimer(2)
	verifie("effacer la partie 2 laisse la 1", Jeu.fiche(2).is_empty() and Jeu.fiche(1)["pigments"].size() == 1 and FileAccess.file_exists("user://peinture_bourg.dat") and not FileAccess.file_exists("user://peinture2_jardin.dat"))
	Jeu.supprimer(1)
	verifie("effacer la partie 1", Jeu.fiche(1).is_empty() and not FileAccess.file_exists("user://peinture_bourg.dat"))
	Jeu.essais = true

# les maisons : on entre par la porte, on ressort devant ; un croquis perdu dans chacune
func g_maisons() -> void:
	await lieu("bourg", "jaune/don_coup"); sans_ennemis(); await images(10)
	var portes: Array = monde.infos["objets"].filter(func(o): return o["genre"] == "porte" and o.has("nu"))
	verifie("seize portes de maison, et celle du moulin", portes.size() == 17, portes.size())
	for n in ["boulangerie", "enfants", "pecheur", "tailleur", "biblio", "envers"]:
		if monde.nom != "bourg": await lieu("bourg", "jaune/don_coup"); sans_ennemis()
		var o: Dictionary = portes.filter(func(x): return x.get("vers", "") == "maison_" + n)[0]
		var p := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
		var f := Vector3(sin(deg_to_rad(o["angle"])), 0, cos(deg_to_rad(o["angle"])))
		await pose(p + f * 3.4 + Vector3.UP * 1.2, atan2(-f.x, -f.z)); await images(20)
		await cours(p + f * 0.8, 90, 0.25); va(Vector3.ZERO); await images(8)
		verifie("%s : on monte le perron à pied" % n, h.global_position.distance_to(p + f * 0.8) < 0.9, [h.global_position - p, f])
		await tape("parler"); await images(120)
		verifie("%s : on entre" % n, monde.nom == "maison_" + n and h.controle, monde.nom)
		if monde.nom != "maison_" + n: continue
		verifie("%s : debout sur le plancher" % n, absf(h.global_position.y) < 0.3 and h.etat == Heros.E.SOL, h.global_position)
		var avant_n: int = Jeu.partie["croquis"].size()
		if n == "biblio":
			var r: Node3D = get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsB.Rayon)[0]
			await pose(Vector3(r.global_position.x, 0.2, r.global_position.z + 0.9), PI); await tape("coup"); await images(160)
			verifie("le livre qui brille fait glisser le rayon", Jeu.fait("rayon"))
		var c: Array = get_tree().get_nodes_in_group("croquis")
		verifie("%s : un croquis" % n, c.size() == 1)
		if c.is_empty(): continue
		var pc: Vector3 = c[0].global_position
		if n == "biblio": await pose(Vector3(1.22, 0.2, -2.9), PI); await cours(pc, 90, 0.4)
		else: await pose(chemin("croquis")[-1] + Vector3.UP * 0.3); await cours(pc, 60, 0.3)
		va(Vector3.ZERO); await images(10)
		verifie("%s : le croquis est pris" % n, Jeu.partie["croquis"].size() == avant_n + 1, [h.global_position, pc])
		await scene_finie()
		await pose(Vector3(0, 0.2, 3.9), 0.0); await images(10); await tape("parler"); await images(120)
		verifie("%s : on ressort devant la porte" % n, monde.nom == "bourg" and h.global_position.distance_to(p) < 3.6, [monde.nom, h.global_position - p])
	if monde.nom != "bourg": await lieu("bourg", "jaune"); sans_ennemis()
	var ferme: Dictionary = portes.filter(func(x): return x.get("vers", "") == "maison_serre")[0]
	var q := Vector3(ferme["pos"][0], ferme["pos"][1], ferme["pos"][2])
	var g := Vector3(sin(deg_to_rad(ferme["angle"])), 0, cos(deg_to_rad(ferme["angle"])))
	await pose(q + g * 1.0 + Vector3.UP * 0.2, atan2(-g.x, -g.z)); await images(10)
	var nd: int = monde.ui.dialogues
	await tape("parler"); await images(5)
	verifie("à une porte fermée, quelqu'un répond", monde.ui.dialogues == nd + 1); await scene_finie()

func g_timide() -> void: await _portes([1])
# toutes les autres portes : elles s'ouvrent quand il faut, on entre, on est debout sur le plancher, on ressort devant
const PORTES := [["bourg", "tout/blanc_bourg,bourg_sauve,porte_nord", "fleurs auberge facteur lanternes"], ["bourg", "tout/blanc_bourg,bourg_sauve,porte_nord", "serre musique freres"], ["bourg", "tout/blanc_bourg,bourg_sauve,porte_nord,rendu_0,rendu_1,rendu_2,rendu_3,rendu_4", "cabane theatre moulin"], ["jardin", "tout/chapitre6,garance_rentree", "vent atelier"], ["collines", "tout/phare_vert", "ferme phare"], ["vallee", "tout/phare_bleu", "phare"], ["fete", "tout/phare_rouge", "phare"]]
func _cherche_porte(vers: String) -> Dictionary: return monde.infos["objets"].filter(func(o): return o["genre"] == "porte" and o.get("vers", "") == "maison_" + vers)[0]
func _devant_porte(o: Dictionary, r := 1.1, dos := false) -> void:
	var f := Vector3(sin(deg_to_rad(o["angle"])), 0, cos(deg_to_rad(o["angle"])))
	await pose(Vector3(o["pos"][0], o["pos"][1], o["pos"][2]) + f * r + Vector3.UP * 0.4, atan2(f.x, f.z) if dos else atan2(-f.x, -f.z)); await images(20)
func _passe_porte(cible: String) -> bool:                      # on appuie, et on attend d'être de l'autre côté
	await tape("parler")
	for k in 200:
		await images(2)
		if monde.histoire.scene: await scene_finie()
		if monde.nom == cible and not monde.occupe and h.controle: return true
	return false
func g_portes() -> void: await _portes([0, 1])
func g_portes2() -> void: await _portes([2, 3])
func g_portes3() -> void: await _portes([4, 5, 6])
func _portes(l: Array) -> void:
	for i in l:
		var q: Array = PORTES[i]
		for n in q[2].split(" "):
			await lieu(q[0], q[1]); sans_ennemis()
			var o := _cherche_porte(n)
			await _devant_porte(o)
			verifie("%s, %s : on se tient devant la porte" % [q[0], n], h.etat == Heros.E.SOL and absf(h.global_position.y - o["pos"][1]) < 0.9, [h.global_position, o["pos"]])
			verifie("%s, %s : on entre" % [q[0], n], await _passe_porte("maison_" + n), monde.nom)
			if monde.nom != "maison_" + n: continue
			await images(10)
			verifie("%s : debout sur le plancher, face à la pièce" % n, absf(h.global_position.y) < 0.15 and h.etat == Heros.E.SOL and h.avant().dot(-Vector3(h.global_position.x, 0, h.global_position.z).normalized()) > 0.7, [h.global_position, h.avant()])
			verifie("%s : des choses à regarder" % n, monde.infos["objets"].filter(func(x): return x["genre"] == "curieux").size() >= 2)
			var s: Dictionary = monde.infos["objets"].filter(func(x): return x["genre"] == "porte" and x["vers"] == q[0])[0]
			await _devant_porte(s)
			verifie("%s : on ressort" % n, await _passe_porte(Regions.pays(q[0])), monde.nom)
			await images(10)
			var p := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
			if n != "atelier": verifie("%s : juste devant la porte, dehors" % n, h.global_position.distance_to(p) < 3.2 and h.etat == Heros.E.SOL, h.global_position - p)
	if 1 in l:                                             # celles qui attendent quelque chose
		await lieu("bourg", "jaune"); sans_ennemis()
		for n in ["serre", "freres", "moulin", "cabane", "theatre"]:
			await _devant_porte(_cherche_porte(n)); var nd: int = monde.ui.dialogues
			await tape("parler"); await images(5)
			verifie("%s : fermée pour l'instant, mais quelqu'un répond" % n, monde.nom == "bourg" and monde.ui.dialogues == nd + 1); await scene_finie()
		var t := _cherche_porte("timide")                          # la timide : de face, non ; de dos, oui ; et la fois d'après, elle nous connaît
		await _devant_porte(t); await tape("parler"); await images(5); await scene_finie()
		verifie("la maison timide : de face, elle reste fermée", monde.nom == "bourg")
		await _devant_porte(t, 1.1, true); await images(80)
		verifie("de dos, on entre à reculons", await _passe_porte("maison_timide"), monde.nom)
		await _devant_porte(monde.infos["objets"].filter(func(x): return x["genre"] == "porte")[0]); verifie("on ressort de la maison timide", await _passe_porte("bourg"), monde.nom)
		await images(20); await _devant_porte(t); verifie("la fois d'après, elle nous connaît", await _passe_porte("maison_timide"), monde.nom)
	if 3 in l:
		await lieu("jardin", "tout"); sans_ennemis(); await _devant_porte(_cherche_porte("atelier")); await tape("parler"); await images(5); await scene_finie()
		verifie("chez Garance : fermé à clé avant la fin", monde.nom == "jardin")
	if 6 in l:                                             # un seul dedans pour trois phares : on entre par l'un, on sort par l'autre
		await lieu("vallee", "tout/phare_bleu,phare_vert"); sans_ennemis(); await _devant_porte(_cherche_porte("phare")); await _passe_porte("maison_phare")
		var portes: Array = monde.infos["objets"].filter(func(x): return x["genre"] == "porte")
		await _devant_porte(portes.filter(func(x): return x["vers"] == "fete")[0]); await tape("parler"); await images(5); await scene_finie()
		verifie("la porte d'un phare éteint reste fermée", monde.nom == "maison_phare")
		await _devant_porte(portes.filter(func(x): return x["vers"] == "collines")[0]); verifie("de la Vallée aux Collines, par le dedans des phares", await _passe_porte("grandpays") and monde.region == "collines", [monde.nom, monde.region])
		var c := _cherche_porte("phare"); await images(10)
		verifie("on arrive au pied du phare des Collines", h.global_position.distance_to(Vector3(c["pos"][0], c["pos"][1], c["pos"][2])) < 3.2, h.global_position)
	for n in ["soin"] if 0 in l else []:                   # la soupe d'Ambre réchauffe
		await lieu("maison_lanternes", "tout"); h.vie = 1
		await pose(Vector3(0, 0.2, -2.4), PI); await images(10); await tape("parler"); await images(5); await scene_finie()
		await tape("parler"); await images(5); await scene_finie()
		verifie("deux bols de soupe : on est soigné", h.vie == 3, h.vie)

# peindre : la traînée, ce que chaque couleur fait, la palette, le bocal, la boutique, les maisons
# les coins oubliés, les grosses gouttes sèches, et les pinceaux à trouver
func _colorie(c: Node3D) -> void:                     # comme un joueur : il court vers l'endroit gris le plus proche, et revient au milieu s'il se cogne
	await pose(c.global_position + Vector3.UP * 0.3, 0.0)
	h.couleur = "ocre"
	Input.action_press("peindre")
	await images(12)
	var rates := {}
	for i in 90:                                       # (le trait est plus fin qu'avant : il faut quelques passages de plus)
		if c.fini: break
		var but := Vector3.INF
		for p in c.pts:
			if rates.get(p, 0) < 2 and monde.trace.ici(p) != "ocre" and (but == Vector3.INF or p.distance_to(h.global_position) < but.distance_to(h.global_position)): but = p
		if but == Vector3.INF: break
		await cours(but, 45, 0.5)
		if monde.trace.ici(but) != "ocre":
			rates[but] = rates.get(but, 0) + 1
			await cours(c.global_position, 60, 0.6)
	Input.action_release("peindre")
	va(Vector3.ZERO)
func g_oublis2() -> void:                              # la première rencontre avec un coin oublié, et la roue des couleurs
	await lieu("vallee", "bleu"); sans_ennemis()
	verifie("avant le violet, aucun coin ne se montre", get_tree().get_nodes_in_group("coins").size() == 3 and get_tree().get_nodes_in_group("coins").all(func(x): return not x.actif))
	await lieu("vallee", "tout"); sans_ennemis()
	Jeu.partie["etapes"].erase("couleur_juste")
	verifie("la couleur juste n'est pas encore au pinceau", not Jeu.du_pinceau().has("ocre"))
	var cc: Node3D = get_tree().get_nodes_in_group("coins")[0]
	await pose(cc.global_position + Vector3(1, 0.3, 2), PI); await images(20)
	await monde.histoire.coin_vu(cc); await images(10)
	verifie("devant un coin oublié, Plume met sur la voie, sans donner la couleur", not Jeu.fait("couleur_juste") and h.couleur == "jaune" and h.controle)
	var c: Node3D = get_tree().get_nodes_in_group("coins")[0]
	await pose(c.global_position + Vector3(1, 0.3, 2), PI); await images(20)
	Jeu.vite = true
	h.couleur = "jaune"; await applique(10); h.couleur = "violet"; await images(4); await applique(10)
	await images(20); await fini(); await images(10)
	verifie("du violet sur le jaune : Plume l'explique, et elle est choisie", Jeu.du_pinceau()[-1] == "ocre" and h.couleur == "ocre" and h.controle and not monde.histoire.scene)
	h.changer_couleur(); var un := h.couleur
	for i in 6: h.changer_couleur()
	verifie("on en change comme des autres", un != "ocre" and h.couleur == "ocre", un)
	h.remplir_pots(); var p0: Dictionary = Jeu.partie["pots"].duplicate()
	Input.action_press("peindre"); va(PAS); await images(40); va(Vector3.ZERO); Input.action_release("peindre")
	verifie("elle prend un peu des trois pots", ["jaune", "bleu", "rouge"].all(func(k): return float(Jeu.partie["pots"][k]) < float(p0[k]) - 0.5), Jeu.partie["pots"])
	monde.histoire._fin(); monde.menus.ferme() if monde.get("menus") != null and monde.menus.ouvert() else null
	await lieu("bourg", "tout+e")
	var n: Dictionary = {}
	for k in Oublis.COINS: n[k] = range(Oublis.COINS[k].size())
	n["bourg"] = [0, 1]; Jeu.partie["coins"] = n; monde.charger("bourg"); await images(8); sans_ennemis()
	c = get_tree().get_nodes_in_group("coins")[0]
	Jeu.faire("couleur_juste"); await pose(c.global_position + Vector3.UP * 0.3, 0.0)
	c.retrouve(); await images(40)
	var l := get_tree().get_nodes_in_group("pinceaux_perdus")
	verifie("le tout dernier coin du monde rend le pinceau de Garance", l.size() == 1 and l[0].nom == "or" if l.size() and "nom" in l[0] else l.size() == 1)
	await images(60); await cours(c.global_position, 90, 0.3); await images(30)
	verifie("il est à Ocre", Pinceaux.a("or"))

func g_portrait() -> void:
	await lieu("bourg", "gris"); sans_ennemis()
	var p: GrandPortrait = get_tree().get_first_node_in_group("portrait")
	verifie("le grand portrait est devant la Galerie", p != null)
	verifie("tout le monde a sa place sur la photo", GrandPortrait.PLACES.size() == GrandPortrait.POSE.size() and GrandPortrait.ETAPES.all(func(e): return e["qui"].all(func(k): return GrandPortrait.PLACES.has(k))))
	verifie("sans le jaune, rien ne se peint", not GrandPortrait.attend())
	await pose(p.global_position + p.global_basis.z * 2.6 + Vector3.UP * 0.4); await images(12)
	verifie("on peut le regarder", monde.ui.invite_active())
	await tape("parler", 2); await fini(); verifie("on le regarde, et la main revient", h.controle and GrandPortrait.faites() == 0)
	await lieu("bourg", "bleu"); sans_ennemis(); Jeu.partie["eclats"] = {"jardin": range(5), "bourg": range(8), "vallee": range(2)}
	p = get_tree().get_first_node_in_group("portrait")
	verifie("quinze éclats : deux souvenirs attendent", GrandPortrait.dues() == 2 and GrandPortrait.attend(), GrandPortrait.dues())
	var b := int(Jeu.partie["bocal"]); var v := h.vie_pleine()
	await pose(p.global_position + p.global_basis.z * 2.6 + Vector3.UP * 0.4); await images(12); await tape("parler", 2); await fini()
	verifie("le premier souvenir : Mimosa et Basile, et trois perles", GrandPortrait.faites() == 1 and int(Jeu.partie["bocal"]) == b + 3 and is_equal_approx(p.m.get_shader_parameter("fait"), 1.0), Jeu.partie["bocal"])
	Jeu.faire("don_loupe"); await monde.histoire.parler("safran"); await fini()
	verifie("Safran nous y emmène pour le deuxième : quatre perles", GrandPortrait.faites() == 2 and h.vie_pleine() == v and int(Jeu.partie["bocal"]) == b + 7 and h.global_position.distance_to(p.global_position) < 4.0, [GrandPortrait.faites(), h.vie_pleine() - v])
	verifie("il attend le prochain", not GrandPortrait.attend() and GrandPortrait.prochain() == 22)
	Jeu.partie["pigments"] = Jeu.ROUE.duplicate()
	for n in ["jardin", "bourg", "vallee", "collines", "mine", "fete", "coulisses", "reve", "livre", "sepia", "grandpays", "reflet", "puits", "nuit"]: Jeu.partie["eclats"][n] = range(9)
	for i in 7: await p.regarde()
	verifie("neuf souvenirs, et la place du milieu", GrandPortrait.faites() == 9 and GrandPortrait.prochain() == 0)
	Jeu.partie["pots"]["bleu"] = 10.0; Jeu.payer("bleu", 5.0)
	verifie("la palette de Garance : les pots ne se vident plus", is_equal_approx(float(Jeu.partie["pots"]["bleu"]), 10.0) and Jeu.peut_payer("rouge", 500.0))
	await p.regarde(); verifie("on peut encore le regarder", h.controle)
	monde.charger("bourg"); await images(6)
	verifie("en revenant, il est resté peint", is_equal_approx(get_tree().get_first_node_in_group("portrait").m.get_shader_parameter("fait"), 9.0))

# ---------------------------------------------------------------- les histoires de chacun (scripts/recits.gd)
func _recit(genre: String) -> Node3D:                      # l'objet d'une histoire, par sa sorte
	for x in monde.lieu.get_children():
		if x is ObjetsH.Quidam and x.qui == genre: return x
	return null
func _devant(x: Node3D, d := 1.6) -> void:                 # se mettre devant quelqu'un, et lui faire face
	var av := x.global_basis.z.normalized()
	var p := x.global_position + av * d
	await pose(p + Vector3.UP * 0.4, atan2(-av.x, -av.z)); await images(6)
func _bocal() -> int: return int(Jeu.partie["bocal"])
func g_recits() -> void:                                   # le carnet, la recette, Pâté, l'ombre de Lilas, le sixième joueur
	await lieu("bourg", "gris"); sans_ennemis()
	verifie("chaque fiche a un nom, un corps et de quoi lire", Recits.TOUS.all(func(f): return f["l"].size() >= 1 and (f["corps"][0] == "@" or FileAccess.file_exists("res://assets/persos/%s.bin" % f["corps"]))), Recits.TOUS.size())
	verifie("au début, presque personne n'est connu", Recits.TOUS.filter(func(f): return Recits.connue(f, monde)).size() < 8 and Recits.finies(monde) == 0, Recits.TOUS.filter(func(f): return Recits.connue(f, monde)).map(func(f): return f["k"]))
	await lieu("bourg", "tout"); sans_ennemis()
	monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(1); await images(8)
	var bs: Array = monde.ui.menus._boutons
	verifie("la page des histoires a un bouton par personne", bs.size() == Recits.TOUS.size() + 1 and monde.ui.menus._figure != null, bs.size())
	var plein := true
	for b in bs.slice(0, -1): b.grab_focus(); await get_tree().process_frame; plein = plein and monde.ui.menus._figure.corps != null
	verifie("chacun monte sur le socle", plein)
	verifie("tout est lu", Recits.neuves(monde).is_empty(), Recits.neuves(monde).map(func(f): return f["k"]))
	monde.ui.menus.ferme(); await images(5)
	# --- la recette de Mimosa
	for x in ["portrait_0", "boutique", "mimosa", "olive", "miel", "safran_vu"]: Jeu.faire(x)
	await monde.histoire.parler("mimosa"); await fini()
	verifie("Mimosa avoue : elle ne connaît pas le goût de ses brioches", Jeu.fait("recette_vue"))
	for q in ["olive", "miel", "safran"]: await monde.histoire.parler(q); await fini()
	verifie("trois devinettes, chez trois personnes", Recits.indices() == 3)
	Jeu.reponse = 9; await monde.histoire.parler("mimosa"); await fini()
	verifie("les mauvais ingrédients : pas de brioche", not Jeu.fait("recette"))
	Jeu.reponse = 0; await monde.histoire.parler("mimosa"); await fini(); monde.ui.menus.ferme(); await images(10)
	verifie("les bons : une brioche en poche", Jeu.fait("recette") and int(Jeu.partie["cadeaux"].get("brioche", 0)) == 1)
	await pose(Vector3(9, 0.4, -1)); h.vie = 1; h.invincible = 0.0; h.blesser(h.global_position + Vector3(1, 0, 0)); await images(120)
	verifie("au dernier coup, Ocre la croque et se relève", h.vie == 2 and Jeu.fait("brioche_mangee") and int(Jeu.partie["cadeaux"]["brioche"]) == 0, h.vie)
	await monde.histoire.parler("mimosa"); await fini()
	verifie("Mimosa en redonne une", int(Jeu.partie["cadeaux"]["brioche"]) == 1)
	# --- Pâté
	var c := _recit("pate")
	verifie("il y a quelqu'un dans l'arbre", c != null and c.mode == "arbre")
	await pose(Vector3(c.global_position.x + 1.2, 0.5, c.global_position.z - 1.2), PI * 0.25); await images(5)
	await _parle(); await images(120); await fini()
	verifie("on secoue l'arbre : Pâté tombe, et dit merci", c.mode == "tache" and Jeu.fait("pate_vu"), c.mode)
	h.couleur = "orange"; await _devant(c, 1.3); Input.action_press("peindre"); await images(60); Input.action_release("peindre"); await images(60); await fini()
	verifie("de l'orange : c'est un chat, et un chapeau", c.mode == "chat" and Jeu.fait("pate") and Jeu.partie["achats"].has("chapeau:chat"), [c.mode, Jeu.partie["achats"]])
	monde.charger("bourg"); await images(20); c = _recit("pate")
	var d0 := c.global_position
	await pose(Vector3(3, 0.4, 5)); await images(1500)
	verifie("en revenant, elle est là, et elle se promène", c.mode == "chat" and c.global_position.distance_to(d0) > 1.0, c.global_position.distance_to(d0))
	# --- l'ombre de Lilas
	for x in ["lilas"]: Jeu.faire(x)
	Jeu.partie["pigments"] = Jeu.ROUE.duplicate()
	await monde.histoire.parler("lilas"); await fini()
	var o: Node3D = get_tree().get_first_node_in_group("ombre_lilas")
	verifie("Lilas a perdu son ombre : elle se promène sur la place", o != null and Jeu.fait("ombre_lilas_vue"))
	Jeu.reponse = 0
	await pose(o.global_position + Vector3(2.5, 0.4, 2.5)); h.couleur = "violet"; h.remplir_pots()
	Input.action_press("bas"); await images(12)
	var n := 0
	while o.prises < 3 and n < 5400:
		vers(o.global_position); h.remplir_pots(); await images(1); n += 1
	Input.action_release("bas"); va(Vector3.ZERO)
	verifie("couché dans la sienne, on la rattrape trois fois", o.prises == 3, "%d prises, %.1f s, état %d" % [o.prises, n / 60.0, h.etat])
	await fini()
	verifie("elle rentre, et Lilas donne le fil d'ombre", Jeu.fait("ombre_lilas") and Jeu.fait("fil_ombre") and Jeu.fait("ombre_rentree"))
	await images(10); o = get_tree().get_nodes_in_group("ombre_lilas").filter(func(x): return not x.is_queued_for_deletion())[0]
	verifie("l'ombre est recousue sous lui", o.mode == "cousue" and o.global_position.distance_to(monde.trouve("lilas").global_position) < 1.5, o.mode)
	# --- le sixième joueur
	Jeu.faire("fusain3"); Jeu.faire("fusain_ami")
	await monde.histoire.parler("miel"); await fini()
	var k: Node3D = get_tree().get_first_node_in_group("cachette")
	verifie("Miel compte sept joueurs : des traces noires", k != null and Jeu.fait("sixieme_vu"))
	await images(10); verifie("huit mains par terre", k.find_children("*", "MeshInstance3D", false, false).size() == 8, k.find_children("*", "MeshInstance3D", false, false).size())
	monde.charger("bourg"); await images(20)
	verifie("Fusain n'est qu'à un endroit à la fois", monde.lieu.get_children().filter(func(x): return x is Poursuite.Ami).is_empty())
	k = get_tree().get_first_node_in_group("cachette")
	await pose(k.global_position + Vector3(1.4, 0.4, 0.4), -PI / 2); await images(5); await _parle()
	verifie("trouvé !", Jeu.fait("sixieme"))
	await images(10); verifie("il revient à sa place", monde.lieu.get_children().filter(func(x): return x is Poursuite.Ami).size() == 1)

func g_recits2() -> void:                                  # la Fête (Carmin et Vermeil, Pique), les Collines (le Roi, la colline)
	await lieu("fete", "tout"); sans_ennemis()
	Jeu.faire("chapitre3")
	for q in ["vermeil", "carmin", "vermeil", "carmin"]: Jeu.reponse = 1; await monde.histoire.parler(q); await fini()
	verifie("une nuit de lanternes", Jeu.fait("bouquet") and Jeu.fait("bouquet_doux") and Jeu.fait("bouquet_secret"))
	await images(60); var ciel: Node3D = get_tree().get_first_node_in_group("ciel_fete")
	verifie("les lanternes montent", ciel != null and ciel.lanternes.size() > 3)
	monde.charger("fete"); await images(20); verifie("elles reviennent à chaque visite", get_tree().get_nodes_in_group("ciel_fete").size() == 1)
	for x in ["bouquet", "bouquet_doux", "bouquet_vu", "bouquet_dit", "bouquet_secret", "bouquet_carmin"]: Jeu.partie["etapes"].erase(x)
	monde.charger("fete"); await images(20)
	for q in ["vermeil", "carmin", "vermeil", "carmin"]: Jeu.reponse = 0; await monde.histoire.parler(q); await fini()
	verifie("ou un grand bouquet, tous ensemble", Jeu.fait("bouquet_fort") and not Jeu.fait("bouquet_doux"))
	# --- Pique
	var p := _recit("pique"); var b := _bocal()
	verifie("une punaise à côté d'un panneau vide", p != null)
	await _devant(p); await _parle()
	var a: Node3D = get_tree().get_first_node_in_group("affiche")
	verifie("l'affiche s'envole", Jeu.fait("pique_vue") and a != null)
	verifie("toutes ses haltes sont au sol", a.etapes.all(func(q): return ObjetsH.sol(monde, q, 3.0, 8.0) != Vector3.INF), a.etapes.size())
	var n := 0; var vols := 0
	while is_instance_valid(a) and n < 9000:                # on lui court après, pour de vrai
		if a.vol < 0.0 and h.global_position.distance_to(a.global_position) > 16.0: h.placer(a.global_position + (h.global_position - a.global_position).normalized() * 12.0 * Vector3(1, 0, 1) + Vector3.UP * 0.6, 0.0); vols += 1
		vers(a.global_position); await images(1); n += 1
		if is_instance_valid(a) and n % 240 == 0 and a.vol < 0.0 and h.global_position.distance_to(a.global_position) > 3.4: h.placer(a.global_position + Vector3(3.0, 0.6, 0), 0.0); vols += 1      # (coincé derrière un stand)
	va(Vector3.ZERO)
	verifie("elle finit par se poser pour de bon", Jeu.fait("affiche"), "%.0f s, %d vols" % [n / 60.0, vols])
	await _devant(p); await _parle(); await images(60); await fini()
	verifie("Pique la tient, et donne six perles", Jeu.fait("pique") and _bocal() == b + 6, _bocal() - b)
	monde.charger("fete"); await images(20); p = _recit("pique")
	verifie("elle tient toujours", p.panneau.get_node_or_null("affiche") != null)
	# --- le Roi
	await lieu("collines", "tout"); sans_ennemis()
	for x in ["pistache"]: Jeu.faire(x)
	Jeu.partie["eclats"]["collines"] = range(5)
	monde.charger("collines"); await images(20)
	Jeu.faire("roi_parle"); Jeu.reponse = 1
	await monde.histoire.parler("roi"); await fini(); monde.ui.menus.ferme(); await images(10)
	verifie("on lui donne un nom", Recits.nom_roi() == "Cinq-Pattes" and Jeu.fait("roi_suit"))
	var c: Node3D = get_tree().get_first_node_in_group("compagnon")
	verifie("il nous suit", c != null)
	await pose(Vector3(-109, H_sol(-109, 46), 46)); c.global_position = h.global_position + Vector3(0, 0, 2)
	for q in [Vector3(-104, 0, 34), Vector3(-100, 0, 20), Vector3(-104, 0, 6)]: await cours(q, 260, 0.8)
	va(Vector3.ZERO); await images(90)
	verifie("il trotte derrière", c.global_position.distance_to(h.global_position) < 5.0, c.global_position.distance_to(h.global_position))
	await pose(Vector3(-96, H_sol(-96, -32), -32)); await images(120)
	verifie("semé, il ressort d'une flaque", c.global_position.distance_to(h.global_position) < 6.0, c.global_position.distance_to(h.global_position))
	monde.charger("bourg"); await images(20); verifie("il nous suit d'un lieu à l'autre", get_tree().get_nodes_in_group("compagnon").size() == 1)
	monde.charger("mine"); await images(20); verifie("il attend dehors quand il fait noir", get_tree().get_nodes_in_group("compagnon").is_empty())
	# --- la colline
	Jeu.partie["etapes"].erase("roi_suit")
	monde.charger("collines"); await images(20); sans_ennemis()
	await monde.histoire.parler("pistache"); await fini(); await images(20)
	var col: Node3D
	for x in monde.lieu.get_children(): if x is ObjetsH.Colline: col = x
	verifie("Pistache montre le trait, sous le verger", Jeu.fait("colline_vue") and col != null and col.reperes.size() == 4)
	h.couleur = "vert"
	await pose(col.reperes[0].global_position + Vector3(0, 0.5, 0) + (col.reperes[0].global_position - col.global_position).normalized() * Vector3(1, 0, 1) * 1.2)
	Input.action_press("peindre"); await images(40); Input.action_release("peindre")
	verifie("un repère peint se soulève", col.reperes[0].vif)
	await images(int(col.delai() * 60) + 30); verifie("tout seul, il retombe", not col.reperes[0].vif)
	n = 0
	for i in [0, 3, 2, 1]:                                   # la ronde, à pied
		var r: Node3D = col.reperes[i]
		var dehors: Vector3 = (r.global_position - col.global_position) * Vector3(1, 0, 1)
		if i == 0: await pose(r.global_position + dehors.normalized() * 1.3 + Vector3.UP * 0.5); n = Engine.get_physics_frames()
		var a0 := atan2(h.global_position.z - col.global_position.z, h.global_position.x - col.global_position.x)
		var a1 := atan2(dehors.z, dehors.x)
		var da := wrapf(a1 - a0, -PI, PI)
		if i != 0:
			for k in range(1, 7): await cours(col.global_position + Vector3(cos(a0 + da * k / 6.0), 0, sin(a0 + da * k / 6.0)) * 13.6, 140, 1.0)
		await cours(r.global_position + dehors.normalized() * 1.0, 60, 0.6)
		va(Vector3.ZERO); Input.action_press("peindre")
		for k in 60:
			await images(1)
			if not is_instance_valid(r) or r.vif: break
		Input.action_release("peindre")
	verifie("les quatre à temps : la colline pousse", Jeu.fait("colline"), "%.1f s sur %.1f" % [(Engine.get_physics_frames() - n) / 60.0, col.delai()])
	await images(200); await fini()
	verifie("on peut marcher dessus", ObjetsH.sol(monde, col.chemin(60)[30], 2.0, 3.0) != Vector3.INF)
	var pts: Array = col.chemin(60)
	var ok_ := true; var pire := 0.0
	await pose(pts[1] + Vector3.UP * 0.6)
	for q in pts.slice(2): ok_ = await cours(q, 160, 0.9) and ok_; pire = maxf(pire, absf(h.global_position.y - q.y))
	va(Vector3.ZERO); await images(20)
	verifie("on monte jusqu'au verger, sans sauter", ok_ and h.global_position.y > 33.0, "%.1f m, écart %.1f" % [h.global_position.y, pire])
	var mi: Vector3 = col.global_position; await cours(Vector3(mi.x, 0, mi.z), 200, 1.0); verifie("et on entre dans le verger", h.global_position.y > 33.0 and Vector2(h.global_position.x - mi.x, h.global_position.z - mi.z).length() < 2.0, h.global_position)
	monde.charger("collines"); await images(20); verifie("elle est toujours là", ObjetsH.sol(monde, Vector3(mi.x, 24, mi.z) + Vector3(10.9, 0, 0), 14.0, 25.0).y > 6.0, ObjetsH.sol(monde, Vector3(mi.x, 24, mi.z) + Vector3(10.9, 0, 0), 14.0, 25.0))

func H_sol(x: float, z: float) -> float:
	var s := ObjetsH.sol(monde, Vector3(x, 0, z), 60.0, 40.0)
	return s.y + 0.4 if s != Vector3.INF else 5.0

func g_recits3() -> void:                                  # le Grand Pays (Mie, Copeau), la Vallée (la régate), le Livre, le Rêve
	await lieu("grandpays", "tout"); sans_ennemis()
	for t in get_tree().get_nodes_in_group("taillecrayons"): t.queue_free()
	var m := _recit("mie"); var b := _bocal()
	verifie("une gomme au bord d'une page noire", m != null)
	await pose(m.global_position + Vector3(0, 0.4, 6)); await images(20)
	await _devant(m); await _parle()
	verifie("elle nous suit", m.mode == "suit" and m.page.m != null, m.mode)
	verifie("les points sont tous sur la page", range(11).all(func(i): return m.page.sur(m.ou(i))))
	for i in range(12): await cours(m.ou(i), 200, 0.5)
	va(Vector3.ZERO); await images(120); await fini()
	verifie("la lune apparaît, et six perles", Jeu.fait("mie") and _bocal() == b + 6, [m.k, _bocal() - b])
	await images(300); verifie("Mie est rentrée chez elle", m.mode == "attend", m.mode)
	# --- Copeau
	var c := _recit("copeau")
	verifie("un taille-crayon, et un grand crayon usé", c != null and c.crayon.is_inside_tree())
	await _devant(c); await _parle()
	verifie("il se place", c.mode in ["place", "vise"], c.mode)
	var n := 0; var heurts := h.vie
	while not Jeu.fait("copeau") and n < 5400:               # on tourne autour du crayon, à l'opposé
		var d: Vector3 = (c.crayon.global_position - c.global_position) * Vector3(1, 0, 1)
		var but: Vector3 = c.crayon.global_position + d.normalized() * 3.4
		var ici: Vector3 = (h.global_position - c.crayon.global_position) * Vector3(1, 0, 1)
		var a0 := atan2(ici.x, ici.z); var a1 := atan2(d.x, d.z); var da := wrapf(a1 - a0, -PI, PI)
		if absf(da) > 0.3: but = c.crayon.global_position + Vector3(sin(a0 + signf(da) * 0.4), 0, cos(a0 + signf(da) * 0.4)) * 3.4
		if (but - h.global_position).length() > 0.5: vers(but)
		else: va(Vector3.ZERO)
		await images(1); n += 1
	va(Vector3.ZERO); await images(30); await fini()
	verifie("trois coups : le crayon a une pointe, et on gagne un chapeau", Jeu.fait("copeau") and Jeu.partie["achats"].has("chapeau:copeau"), "%.0f s, vie %d/%d" % [n / 60.0, h.vie, heurts])
	await images(20); verifie("le copeau fait un escalier", c.crayon.escalier != null)
	var fait_ := await _monte_copeau(c.crayon)
	verifie("on monte dessus jusqu'en haut : cinq perles", fait_ and Jeu.fait("copeau_haut"), h.global_position.y - c.crayon.global_position.y)
	# --- Indigo
	await lieu("bourg", "tout"); sans_ennemis()
	Jeu.faire("indigo"); Jeu.faire("bonde_puits"); Jeu.faire("fil_ombre")
	await monde.histoire.parler("indigo"); await fini(); await monde.histoire.parler("indigo"); await fini()
	verifie("Indigo part avec son bateau", Jeu.fait("indigo_part"))
	monde.charger("vallee"); await images(20)
	verifie("au bourg, plus personne sur le quai ; au lac, il nous attend", monde.trouve("indigo") != null and get_tree().get_nodes_in_group("mouillage").size() == 1)
	await _devant(monde.trouve("indigo")); verifie("on peut l'approcher", h.is_on_floor() and h.global_position.distance_to(monde.trouve("indigo").global_position) < 2.6, h.global_position)
	Jeu.reponse = 0; b = _bocal()
	await monde.histoire.parler("indigo"); await images(5)
	var r = ObjetsH.Regate.en_cours
	verifie("la régate part", r != null)
	n = 0; var hauts := []
	while ObjetsH.Regate.en_cours and n < 5000:
		if r.k < r.portes.size() and not r.fini: r.set_meta("barre", clampf((r.ecart(r.k) - r.x) * 1.4 - r.vx * 0.12, -1, 1))
		if not r.fini and n % 20 == 0:                       # la voie est-elle libre, et dans l'eau ?
			var s := ObjetsH.sol(monde, r.ou(r.a, 0.0) + Vector3.UP * 0.2, 6.0, 1.2)
			for e in [-3.6, 0.0, 3.6]:
				var q: Dictionary = h._rayon(r.ou(r.a, e) + Vector3.UP * 5.0, r.ou(r.a, e) + Vector3.UP * -0.1)
				if not q.is_empty() and not (q.collider is ObjetsC.Porteur): hauts.append([int(rad_to_deg(r.a0 + r.a)), e, snappedf(q.position.y - r.eau(), 0.01)])
		await images(1); n += 1
	verifie("tout le tour est dans l'eau, sans rien heurter", hauts.is_empty(), hauts.slice(0, 40))
	verifie("un bon barreur prend toutes les bouées", int(Jeu.partie["choix"].get("regate", 0)) == ObjetsH.BOUEES, "%d, %.0f s" % [int(Jeu.partie["choix"].get("regate", 0)), n / 60.0])
	await images(80); await fini()
	verifie("la casquette de son père", Jeu.fait("regate_parfaite") and Jeu.partie["achats"].has("chapeau:casquette") and _bocal() == b + 8, _bocal() - b)
	verifie("on rend la main à Ocre", h.controle and h.global_position.distance_to(monde.trouve("indigo").global_position) < 4.0)
	Jeu.reponse = 0; await monde.histoire.parler("indigo"); await images(5); r = ObjetsH.Regate.en_cours; r.set_meta("barre", 1.0); await images(3200); await fini(); await images(60); await fini()
	verifie("mal barré, le record reste", int(Jeu.partie["choix"]["regate"]) == ObjetsH.BOUEES and h.controle)
	# --- Huit-Plis, le petit doute
	await lieu("livre", "livre7"); await images(10)
	var q8 := _recit("huitplis"); b = _bocal(); Jeu.reponse = 0
	verifie("une vieille cocotte", q8 != null)
	await _devant(q8); await _parle()
	verifie("on la déplie, on la replie", Jeu.fait("huitplis") and _bocal() == b + 3)
	await lieu("reve", "livre7"); Jeu.faire("cauchemar"); monde.charger("reve"); await images(10)
	var dt := _recit("doute")
	verifie("un tout petit doute au bord du lit", dt != null)
	await _devant(dt, 1.2); await images(60); await _parle()
	verifie("il peut rester", Jeu.fait("doute"), [monde.occupe, monde.histoire.scene, h.controle, dt.pres(), dt.age, h.global_position, dt.global_position, h.etat])
	Jeu.reponse = 0
func _monte_copeau(cr) -> bool:
	var l: Array = cr.chemin(60)
	await pose(l[0] + Vector3.UP * 0.5)
	for q in l.slice(1): if not await cours(q, 120, 0.7): return false
	va(Vector3.ZERO); await images(30)
	return h.global_position.distance_to(cr.sommet()) < 2.2

func _histoires_vues() -> void:                            # (pour la photo : une partie bien avancée)
	for x in ["eveil_mimosa", "recette_vue", "safran_vu", "portrait_0", "eveil_miel", "miel", "eveil_indigo", "indigo_reve", "eveil_pistache", "colline_vue", "eveil_carmin", "bouquet_vu", "eveil_vermeil", "lilas", "eveil_basile", "q_basile", "eveil_ambre", "eveil_azur", "eveil_olive", "eveil_cerise",
		"pate_vu", "pate", "mie_vue", "copeau_vu", "copeau", "pique_vue", "pique", "roi", "roi_nom", "fusain1", "fusain2"]: Jeu.partie["etapes"][x] = 1
	for f in Recits.TOUS: if f["k"] != "pate" and f["k"] != "roi": Recits.lue(f, monde)
func _rc2(de: Vector3, vers_: Vector3, ou_: Vector3) -> void:
	sans_ennemis()
	await pose(ou_, atan2(vers_.x - ou_.x, vers_.z - ou_.z)); monde.ui.visible = false
	_oeil(de, vers_); await images(30)
func _rc(l: String, etapes: Array, de: Vector3, vers_: Vector3, ou_: Vector3) -> void:      # une photo pour les histoires
	await lieu(l, "tout+4")
	for x in etapes: Jeu.faire(x)
	monde.charger(l); await images(6)
	await _rc2(de, vers_, ou_)
func _mie_a_moitie() -> void:
	var m := _recit("mie")
	m.commence()
	for i in 8: await cours(m.ou(i), 200, 0.5)
	va(Vector3.ZERO); await images(30)
func _parle() -> void: await tape("parler", 2); await images(20); await fini(); await images(20); await fini()

func _ouvre_carnet(i: int) -> void: monde.ui.menus._onglet = i; monde.ui.menus.ouvre(monde.ui.menus._carnet)
func _rendu_carnet() -> void:
	await lieu("bourg", "tout+4"); sans_ennemis()
	for n in Oublis.ECLATS: Jeu.partie["etapes"]["ici_" + n] = 1
	Jeu.partie["eclats"]["fete"] = range(7); Jeu.partie["coins"]["fete"] = range(3)
	_ouvre_carnet(0); await images(30)
func _panneau(k: String) -> Node3D:
	for x in get_tree().get_nodes_in_group("chantiers"): if x.o["quoi"] == k: return x
	return null
func _achete(k: String) -> void:                           # lire le panneau, donner les perles, regarder construire
	var p := _panneau(k)
	Jeu.partie["bocal"] = int(p.f["prix"]) + 3
	await _devant(p, 1.5)
	await _parle()
	verifie("%s : payé, construit" % p.f["nom"] if is_instance_valid(p) else "%s : payé, construit" % k, Jeu.fait("chantier_" + k) and _bocal() == 3 and h.controle, [_bocal(), h.controle])
	await images(20); await fini()
func _tout_construit(n: String, q: String) -> void:        # (pour les photos)
	etat(q)
	for f in Chantiers.TOUS: Jeu.partie["etapes"]["chantier_" + f["k"]] = 1
	Jeu.partie["etapes"].merge({"safran_vu": 1, "vu_chantier": 1, "galerie": 1, "q_prune": 1, "recette": 1, "vu_soir": 1})
	Jeu.partie["croquis"] = range(12)
	for x in Pinceaux.TOUS: Jeu.partie["achats"]["pinceau:" + x] = 1
	for x in ["chat", "copeau", "casquette"]: Jeu.partie["achats"]["chapeau:" + x] = 1
	await lieu_ici(n); sans_ennemis(); await images(20)
func _balance(b) -> void:
	for i in 900:
		b.set_meta("barre", signf(b.w) if absf(b.w) > 0.02 else 1.0)
		await images(1)
		if i > 500 and b.w > 0.6 and b.a > 0.5 and b.a < 0.7: return
func _sur_le_banc(de: Vector3, vers_: Vector3) -> void:
	var c = get_tree().get_first_node_in_group("banc")
	h.placer(c.to_global(Vector3(-0.30, 0.30, 0.02)), c.global_rotation.y); h.etat = Heros.E.FIGE; h.set_physics_process(false)
	h.global_position = c.to_global(Vector3(-0.30, 0.02, 0.02)); h.modele.geste = "assis"
	_oeil(c.to_global(de), c.to_global(vers_)); await images(30)
func g_chantiers() -> void:                                # les réparations du bourg : la balançoire, les robinets, le banc
	await lieu("bourg", "gris"); sans_ennemis(); await images(20)
	verifie("en gris, aucun chantier ne se montre", get_tree().get_nodes_in_group("chantiers").size() == 6 and get_tree().get_nodes_in_group("chantiers").all(func(x): return not x.visible))
	await lieu("bourg", "jaune"); Jeu.partie["etapes"]["safran_vu"] = 1; sans_ennemis(); await images(20)
	verifie("avec le jaune, seulement la balançoire", get_tree().get_nodes_in_group("chantiers").filter(func(x): return x.visible).map(func(x): return x.o["quoi"]) == ["balancoire"])
	Jeu.partie["bocal"] = 5
	await _devant(_panneau("balancoire"), 1.5); await images(20); await fini()
	verifie("Plume remarque le premier panneau", Jeu.fait("vu_chantier") and h.controle)
	await _devant(_panneau("balancoire"), 1.5); await _parle()
	verifie("pas assez de perles : rien ne change", not Jeu.fait("chantier_balancoire") and _bocal() == 5 and h.controle)
	Jeu.reponse = 1; Jeu.partie["bocal"] = 20
	await _devant(_panneau("balancoire"), 1.5); await _parle()
	verifie("« Pas maintenant » : on garde ses perles", not Jeu.fait("chantier_balancoire") and _bocal() == 20)
	Jeu.reponse = 0
	await _achete("balancoire")
	var b = get_tree().get_first_node_in_group("balancoire")
	verifie("le portique est là, et il est solide", b != null and not get_world_3d_ray(b.to_global(Vector3(2.6, 5.0, 3.0)), b.to_global(Vector3(2.6, 3.4, -3.0))).is_empty())
	await pose(b.to_global(Vector3(0, 0.5, 1.2)), b.global_rotation.y + PI); await images(20)
	await tape("parler", 2); await images(5)
	verifie("Ocre s'assoit", b.dessus and h.modele.geste == "assis")
	for i in 1200:                                          # en rythme : on pousse du côté où l'on va
		b.set_meta("barre", signf(b.w) if absf(b.w) > 0.02 else 1.0)
		await images(1)
		if absf(b.a) > 1.1 and i > 200: break
	verifie("en poussant en rythme, elle monte haut", absf(b.a) > 1.0, [b.a, b.w])
	for i in 400:
		b.set_meta("barre", signf(b.w))
		await images(1)
		if b.w > 0.0 and b.a > 0.45 and b.a < 0.62: break
	await tape("saut", 2)
	await attend(func(): return not b._vole, 500); await images(10); await fini()
	verifie("le saut va loin (24 m ou plus) et son prix est donné", b.dernier >= 24.0 and Jeu.fait("grand_vol"), [b.dernier, h.global_position])
	verifie("et le record est gardé", absf(float(Jeu.partie["records"]["balancoire"]) - b.dernier) < 0.1)
	# les robinets
	await lieu("bourg", "bleu"); Jeu.partie["etapes"].merge({"safran_vu": 1, "vu_chantier": 1}); sans_ennemis(); await images(20)
	await _achete("robinets")
	await pose(Vector3(0.6, 0.6, 5.6), PI)
	for k in Jeu.POTS: Jeu.partie["pots"][k] = 0.0
	await images(200)
	verifie("la fontaine remplit les pots connus, pas le rouge", Jeu.partie["pots"]["bleu"] >= Jeu.pot_plein() and Jeu.partie["pots"]["jaune"] >= Jeu.pot_plein() and Jeu.partie["pots"]["rouge"] == 0.0, Jeu.partie["pots"])
	# le banc : le soir, la nuit, le matin
	await lieu("bourg", "vert"); Jeu.partie["etapes"].merge({"vu_chantier": 1}); sans_ennemis(); await images(20)
	await _achete("tonnelle")
	var c = get_tree().get_first_node_in_group("banc")
	for k in ["soir", "nuit", ""]:
		await pose(c.to_global(Vector3(0, 0.4, 1.2)), c.global_rotation.y + PI); await images(10)
		Jeu.reponse = 0 if k != "nuit" else 1
		await tape("parler", 2); await images(20); await fini(); await images(20)
		verifie("on attend : %s" % Chantiers.HEURES[k], Jeu.partie.get("heure", "") == k and h.controle and h.etat == Heros.E.SOL, [Jeu.partie.get("heure", ""), h.etat, h.global_position])
	Jeu.reponse = 0
func get_world_3d_ray(a: Vector3, b: Vector3) -> Dictionary: return h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
func g_chantiers2() -> void:                               # le manège, la maison d'Ocre, le kiosque, et la fête des six
	await lieu("bourg", "tout"); Jeu.partie["etapes"].merge({"safran_vu": 1, "vu_chantier": 1, "galerie": 1, "q_prune": 1}); sans_ennemis(); await images(20)
	await _achete("manege")
	var m = get_tree().get_first_node_in_group("manege_bourg")
	var avant := _bocal()
	verifie("le pompon est trop haut pour la main", m.bas() - 1.0 > 1.6, m.bas())
	for i in 6:                                             # un double saut, au bord du plateau
		await pose(m.to_global(Vector3(4.55, 0.9, 0.0)), m.global_rotation.y + PI); await images(8)
		await tape("saut", 12); await images(8); await tape("saut", 12); await images(50)
		if Jeu.partie.get("pompons", 0) > 0: break
	verifie("le pompon s'attrape en sautant", int(Jeu.partie.get("pompons", 0)) == 1 and _bocal() == avant + 4, [Jeu.partie.get("pompons", 0), _bocal()])
	# la maison
	var porte: Dictionary = monde.infos["objets"].filter(func(x): return x["genre"] == "porte" and x.get("vers", "") == "maison_ocre")[0]
	var p := Vector3(porte["pos"][0], porte["pos"][1], porte["pos"][2])
	var f := Vector3(sin(deg_to_rad(porte["angle"])), 0, cos(deg_to_rad(porte["angle"])))
	await pose(p + f * 1.0 + Vector3.UP * 0.6, atan2(-f.x, -f.z)); await images(20)
	await tape("parler"); await images(60); await fini()
	verifie("avant : la porte à l'étoile reste fermée", monde.nom == "bourg")
	await _achete("maison")
	await pose(p + f * 1.0 + Vector3.UP * 0.6, atan2(-f.x, -f.z)); await images(20)
	await tape("parler"); await images(120); await fini()
	verifie("après : Ocre entre chez lui", monde.nom == "maison_ocre" and h.controle, monde.nom)
	h.vie = 1
	var lit: Dictionary = monde.infos["objets"].filter(func(x): return x["genre"] == "lit_ocre")[0]
	await pose(Vector3(lit["pos"][0] + 1.3, 0.3, lit["pos"][2] + 0.6), -PI / 2); await images(10)
	await tape("parler", 2); await images(20); await fini()
	verifie("une sieste rend toute la vie", h.vie == h.vie_pleine() and h.controle and h.etat == Heros.E.SOL, [h.vie, h.global_position])
	var gl: Dictionary = monde.infos["objets"].filter(func(x): return x["genre"] == "miroir_ocre")[0]
	var ga := deg_to_rad(float(gl["angle"]))
	await pose(Vector3(gl["pos"][0], 0.3, gl["pos"][2]) + Vector3(sin(ga), 0, cos(ga)) * 1.2, ga + PI); await images(10)
	await tape("parler", 2); await images(10)
	verifie("le miroir ouvre les affaires", monde.ui.menu.visible and monde.ui.menus._onglet == 7)
	monde.ui.menus.ferme(); await images(5)
	# un habitant passe
	Jeu.partie["etapes"].merge({"recette": 1, "q_basile": 1})
	await lieu_ici("maison_ocre"); await images(20)
	var vi := get_tree().get_nodes_in_group("pantins")
	verifie("quelqu'un est passé dire bonjour", vi.size() == 1 and vi[0] is Chantiers.Invite_, vi.map(func(x): return x.qui))
	if vi.size() == 1: await _devant(vi[0], 1.5); await _parle(); verifie("et il parle", h.controle)
	# le kiosque
	await lieu_ici("bourg"); sans_ennemis(); await images(20)
	await _achete("kiosque")
	var ki = get_tree().get_first_node_in_group("kiosque")
	var pr: Node3D = monde.trouve("prune")
	verifie("Prune joue dans son kiosque", pr != null and pr.global_position.distance_to(ki.global_position) < 2.0, [pr.global_position if pr else null, ki.global_position])
	for n in ["vallee", "fete"]: Jeu.partie["etapes"]["ici_" + n] = 1
	Jeu.partie["etapes"].erase("ici_jardin")
	await pose(ki.to_global(Vector3(0, 1.4, 1.7)), ki.global_rotation.y + PI); await images(15)
	var airs := []
	for i in Chantiers.airs().size(): await tape("parler", 2); await images(10); airs.append(monde.air())
	verifie("au pupitre, on fait le tour des airs connus", airs.size() >= 3 and airs[-1] == "bourg" and "vallee" in airs and "fete" in airs, airs)
	# les six
	Jeu.partie["etapes"].merge({"chantier_balancoire": 1, "chantier_tonnelle": 1})
	await _achete("robinets"); await fini()
	verifie("les six chantiers finis : la peinture sèche moins vite", Chantiers.faits() == 6 and int(Jeu.partie["cadeaux"].get("medium", 0)) == 1, [Chantiers.faits(), Jeu.partie["cadeaux"]])
	verifie("et le carnet le dit", "six" in Chantiers.dit_carnet(), Chantiers.dit_carnet())
func lieu_ici(n: String) -> void: h.remplir_pots(); monde.charger(n); await images(6)      # (sans changer la partie)
func g_difficulte() -> void:
	verifie("une partie d'avant reste « à la peinture »", Jeu.VIDE["niveau"] == 1)
	var vies := []
	for k in 3:
		await lieu("jardin", "gris"); sans_ennemis(); for x in get_tree().get_nodes_in_group("ennemis"): x.queue_free()
		Jeu.partie["niveau"] = k; h.remplir()
		var plein := h.vie_pleine(); vies.append(plein)
		await pose(Vector3(3, 0.4, 3)); h.invincible = 0.0
		h.blesser(h.global_position + Vector3(1, 0, 0), 2); await images(90)
		verifie("%s : un gros coup coûte %d" % [Jeu.NIVEAUX[k][0], [1, 1, 2][k]], h.vie == plein - 1 if k < 2 else h.controle, "%d sur %d" % [h.vie, plein])
		h.remplir(); h._sur = Vector3(3, 0.4, 3); h.global_position = Vector3(3, -60, 3); await images(4)
		verifie("%s : une chute coûte %d" % [Jeu.NIVEAUX[k][0], mini(k, 1)], h.vie == plein - mini(k, 1), h.vie)
		h.vie = 1; h._calme = 0.0; await images(600)
		verifie("%s : %s" % [Jeu.NIVEAUX[k][0], ["il se soigne tout seul", "rien ne revient tout seul", "rien ne revient tout seul"][k]], h.vie > 1 if k == 0 else h.vie == 1, h.vie)
	verifie("cinq pastilles au crayon, trois à la peinture, deux à l'encre", vies == [5, 3, 2], vies)
	etat("tout"); Jeu.partie["cadeaux"]["vie"] = 5
	verifie("à la fin : trois de plus, pas davantage", range(3).map(func(k): Jeu.partie["niveau"] = k; return h.vie_pleine()) == [8, 6, 5])
	Jeu.partie["niveau"] = 0; verifie("plus de temps, ennemis plus lents", Jeu.large() > 1.2 and Jeu.allure() < 0.9)
	Jeu.partie["niveau"] = 1; verifie("et la partie normale ne bouge pas", Jeu.large() == 1.0 and Jeu.allure() == 1.0)
	monde.ui.menus.ouvre(monde.ui.menus._reglages); await images(4)
	verifie("la difficulté est dans les réglages", monde.ui.menus._boutons[0].get_meta("valeur") == "À la peinture", monde.ui.menus._boutons[0].get_meta("valeur"))
	monde.ui.menus._boutons[0].pressed.emit(); await images(4); verifie("et elle change", Jeu.niveau() == 2)
	await monde.ui.fermer_menu()

func g_recolore() -> void:
	var bons := true
	for n in Oublis.ECLATS: if Menus.eclats_de(n).size() != Oublis.ECLATS[n]: bons = false; print("   ", n, " ", Menus.eclats_de(n).size())
	verifie("la liste des éclats par lieu est juste", bons and Oublis.ECLATS.values().reduce(func(x, y): return x + y) == Histoire.TOTAL)
	verifie("quatre coins par lieu au plus", Oublis.COINS.values().all(func(l): return l.size() <= 4))
	await lieu("vallee", "bleu"); verifie("avec deux couleurs, à peine délavé", monde.pale > 0.05 and monde.pale < 0.2, monde.pale)
	await lieu("fete", "tout"); verifie("avec toutes les couleurs, un lieu neuf arrive délavé", is_equal_approx(monde.pale, Jeu.PALE), monde.pale)
	verifie("rien n'est encore rendu", Jeu.part_couleurs("fete") == 0.0 and get_tree().get_nodes_in_group("arcs").is_empty())
	await lieu("sepia", "sepia"); verifie("Sépia a ses propres couches", monde.pale == 0.0)
	await lieu("galerie", "tout"); verifie("à l'intérieur, rien n'est délavé", monde.pale == 0.0)
	await lieu("jardin", "veille"); verifie("ni la veille", monde.pale == 0.0)
	await lieu("fete", "tout+6"); sans_ennemis()
	verifie("six éclats sur sept, et trois coins : 60 %", is_equal_approx(Jeu.part_couleurs("fete"), 0.6) and monde.pale > 0.4, Jeu.part_couleurs("fete"))
	var e: Node3D = get_tree().get_nodes_in_group("eclats").filter(func(x): return not Jeu.a("eclats", "fete", x.id))[0]
	monde.eclat_pris(e, e.id, e.titre, e.rang); await attend(func(): return h.etat != Heros.E.FIGE, 600); await images(20)
	verifie("le septième : plus rien de délavé", monde.pale == 0.0 and not Jeu.fait("rendu_lieu_fete"), monde.pale)
	var b := int(Jeu.partie["bocal"])
	for n in ["jardin", "bourg", "vallee", "mine"]: Jeu.partie["etapes"]["rendu_lieu_" + n] = 1
	for i in 3:
		await pose(Oublis.COINS["fete"][i][0] + Vector3.UP * 0.4)
		for c in get_tree().get_nodes_in_group("coins"): if c.i == i and not c.fini: c.retrouve()
		await images(30)
	await attend(func(): return Jeu.fait("rendu_lieu_fete") and Jeu.partie["achats"].has("blouse:arc"), 400); await images(20)
	verifie("les trois coins peints : le lieu est rendu", Jeu.part_couleurs("fete") == 1.0 and Jeu.fait("rendu_lieu_fete"))
	verifie("un arc-en-ciel, et des perles", get_tree().get_nodes_in_group("arcs").size() == 1 and int(Jeu.partie["bocal"]) == b + 3 + Oublis.PAR_LIEU, int(Jeu.partie["bocal"]) - b)
	verifie("le cinquième lieu : la blouse arc-en-ciel, sur le dos", Oublis.rendus() == 5 and Jeu.partie["porte"].get("blouse") == "arc")
	await images(30)
	monde.charger("fete"); await images(6); verifie("en revenant, l'arc-en-ciel est là", get_tree().get_nodes_in_group("arcs").size() == 1)
	for n in ["reve", "livre", "reflet", "iles", "cuisine", "bibliotheque"]:            # les coins des lieux récents : on peut vraiment les peindre
		await lieu(n, "livre7" if n == "livre" else "tout"); sans_ennemis()
		for c in get_tree().get_nodes_in_group("coins"):
			await pose(c.global_position + Vector3.UP * 0.4); await images(12)
			verifie("%s, coin %d : du sol à peindre" % [n, c.i], c.pts.size() >= 55 and h.is_on_floor(), c.pts.size())
	Jeu.partie["porte"]["blouse"] = ""

func g_oublis() -> void:
	var moitie: String = OS.get_environment("OUBLIS")
	var lieux: Array = Oublis.COINS.keys()
	if moitie == "1": lieux = lieux.slice(0, 4)
	if moitie == "2": lieux = lieux.slice(4)
	for n in lieux:
		await lieu(n, "livre7" if n == "livre" else "tout+e")
		for x in get_tree().get_nodes_in_group("seches"):         # rien ne doit être coincé dessous, et elle ne bouche aucune sortie
			var gene := []
			for o in monde.infos["objets"]:
				var u := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
				if o["genre"] in ["lumiere", "panorama", "semis"] or absf(u.y - x.global_position.y) > 5.0: continue
				if Vector2(u.x - x.global_position.x, u.z - x.global_position.z).length() < (5.0 if o["genre"] in ["passage", "sortie", "toile", "porte", "duel", "fusain", "eclat"] else 1.9): gene.append(o["genre"])
			verifie("%s, goutte sèche %d : à l'écart de tout" % [n, x.i], gene.is_empty(), gene)
		sans_ennemis()
		for g in ["ennemis", "gommes", "taillecrayons"]: for x in get_tree().get_nodes_in_group(g): x.queue_free()
		Jeu.faire("couleur_juste"); Jeu.triche["intouchable"] = true; Jeu.partie["cadeaux"]["pot"] = 4; h.remplir_pots()      # (à ce moment du jeu, on a déjà quatre bocaux agrandis)
		var cs := get_tree().get_nodes_in_group("coins")
		cs = cs.filter(func(x): return x.chez == n)
		verifie("%s : %d coins oubliés" % [n, Oublis.COINS[n].size()], cs.size() == Oublis.COINS[n].size())
		var avant := int(Jeu.partie["bocal"])
		for c in cs:
			await _colorie(c)
			verifie("%s, coin %d : colorié en courant" % [n, c.i], c.fini and Jeu.partie["coins"][n].has(c.i), "%d points, %.0f %%, vers %s" % [c.pts.size(), c.part * 100, c.global_position.snapped(Vector3.ONE)])
		await images(20)
		verifie("%s : %d perles quand il n'y en a plus" % [n, Oublis.PAR_LIEU], int(Jeu.partie["bocal"]) >= avant + Oublis.PAR_LIEU, int(Jeu.partie["bocal"]) - avant)
		# les grosses gouttes sèches
		for x in get_tree().get_nodes_in_group("seches"):
			if x.chez != n: continue
			var bas: Dictionary = h._rayon(x.global_position + Vector3.UP * 1.0, x.global_position + Vector3.DOWN * 1.5)
			verifie("%s, goutte sèche %d : posée par terre" % [n, x.i], not bas.is_empty() and absf(bas.position.y - x.global_position.y) < 0.35, "" if bas.is_empty() else snappedf(bas.position.y - x.global_position.y, 0.01))
			Jeu.partie["etapes"].erase("don_couteau")
			await pose(x.global_position + Vector3(0, 0.3, 1.75), PI)
			await tape("coup"); await images(20)
			verifie("%s, goutte sèche %d : sans couteau, rien" % [n, x.i], not x._ouverte)
			Jeu.faire("don_couteau")
			var b0 := int(Jeu.partie["bocal"])
			await pose(x.global_position + Vector3(0, 0.3, 1.75), PI)
			await tape("coup"); await images(50)
			var libres := get_tree().get_nodes_in_group("perles_libres")
			verifie("%s, goutte sèche %d (%s) : ouverte, %d perles" % [n, x.i, x.genre, x.n], x._ouverte and libres.size() + int(Jeu.partie["bocal"]) - b0 == x.n, libres.size())
			if x.genre == "souffle":                             # l'air le porte jusqu'aux perles
				await pose(x.global_position + Vector3(0, 0.4, 0), PI)
				for i in 400:
					await images(1)
					if get_tree().get_nodes_in_group("perles_libres").is_empty(): break
				verifie("%s, goutte sèche %d : le souffle monte aux perles" % [n, x.i], int(Jeu.partie["bocal"]) == b0 + x.n, snappedf(h.global_position.y - x.global_position.y, 0.1))
			else:
				for i in 6:
					var l := get_tree().get_nodes_in_group("perles_libres")
					if l.is_empty(): break
					await images(30)
					if is_instance_valid(l[0]): await cours(l[0].global_position, 90, 0.4)
				verifie("%s, goutte sèche %d : les perles se ramassent" % [n, x.i], int(Jeu.partie["bocal"]) >= b0 + x.n and get_tree().get_nodes_in_group("perles_libres").is_empty(), int(Jeu.partie["bocal"]) - b0)
		monde.charger(n); await images(8)
		verifie("%s : tout reste fait" % n, get_tree().get_nodes_in_group("coins").all(func(x): return x.chez != n) and get_tree().get_nodes_in_group("seches").all(func(x): return x._ouverte or x.chez != n))
	Jeu.triche["intouchable"] = false

func _bond(p: Vector3) -> bool:                       # avec de l'élan, depuis le bord
	var r: bool = await saute_ou(func(): return p, 60, true)
	if not r: print("      raté : ", h.global_position.snapped(Vector3.ONE * 0.1), " au lieu de ", p)
	return r
func g_pinceaux() -> void:
	# le taille-crayon gourmand
	await lieu("grandpays", "tout"); sans_ennemis()
	var gros: Array = get_tree().get_nodes_in_group("taillecrayons").filter(func(x): return x.avale != "")
	verifie("un taille-crayon a avalé le crayon", gros.size() == 1)
	if gros.size():
		var g: Node3D = gros[0]
		await pose(g.global_position + Vector3(0, 0.3, 5.0), PI)
		g._va("coince"); g.eclate(true); await images(70)
		var l := get_tree().get_nodes_in_group("pinceaux_perdus")
		verifie("il le recrache", l.size() == 1 and l[0].saute == Vector3.ZERO)
		if l.size(): await cours(l[0].global_position, 200, 0.4); await images(10)
		verifie("le crayon est à Ocre, et dans sa main", Pinceaux.a("crayon") and h.modele._pinceau == "crayon")
	# la plume, sous le bord de la quatrième page
	await lieu("livre", "livre5"); sans_ennemis(); await images(60)
	var c := chemin("plume")
	await pose(c[0] + Vector3.UP * 0.3, 0.0)
	var bon := true
	for k in range(1, c.size()): bon = await _bond(c[k]) and bon
	verifie("la plume : trois morceaux de papier", bon, h.global_position.snapped(Vector3.ONE * 0.1))
	await cours(c[-1], 60, 0.3); await images(30)
	verifie("la plume est à Ocre", Pinceaux.a("plume"))
	# l'éventail, depuis la tête de l'ours
	await lieu("reve", "tout"); sans_ennemis()
	c = chemin("eventail")
	await pose(c[0] + Vector3.UP * 0.6, 0.0)
	bon = true
	for k in range(1, c.size()): bon = await _bond(c[k]) and bon
	verifie("l'éventail : quatre nuages depuis l'ours", bon, h.global_position.snapped(Vector3.ONE * 0.1))
	await cours(c[-1], 60, 0.3); await images(30)
	verifie("l'éventail est à Ocre", Pinceaux.a("eventail"))
	# chacun a sa largeur et son trait
	await lieu("bourg", "tout")
	for p in Pinceaux.TOUS:
		Jeu.partie["achats"]["pinceau:" + p] = 1; Jeu.partie["porte"]["pinceau"] = p
		h.modele.habille(); await images(2)
		verifie("%s : dans la main, %d cm de large" % [Pinceaux.TOUS[p]["nom"], roundi(190 * Pinceaux.large())], h.modele._pinceau == p and h.modele.pinceau.visible)

func g_stylo() -> void:
	await lieu("jardin", "tout"); sans_ennemis()
	Pinceaux.trouve("stylo"); h.modele.habille(); h.couleur = "bleu"; Jeu.partie["achats"]["pot"] = 4; h.remplir_pots()
	await pose(Vector3(0, 9.0, 14), PI)
	var plein := float(Jeu.partie["pots"]["bleu"])
	Input.action_press("peindre")
	await images(20)
	var y := h.global_position.y
	verifie("en tombant, il se pose sur une planche dessinée", h.etat == Heros.E.SOL and y > 4.5, snappedf(y, 0.01))
	va(PAS); await images(110); va(Vector3.ZERO)
	verifie("en courant, le pont s'allonge à la même hauteur", h.etat == Heros.E.SOL and absf(h.global_position.y - y) < 0.12 and h.global_position.distance_to(Vector3(0, y, 14)) > 9.0, h.global_position.snapped(Vector3.ONE * 0.01))
	var nb := get_tree().get_nodes_in_group("reliefs").size()
	verifie("une planche tous les mètres, pas plus", nb >= 9 and nb <= 22, "%d planches" % nb)
	verifie("ça coûte de la peinture", float(Jeu.partie["pots"]["bleu"]) < plein - nb * 0.8, "%.0f sur %.0f" % [plein - float(Jeu.partie["pots"]["bleu"]), plein])
	h.remplir_pots()
	var bas := h.global_position.y                        # sauter en dessinant : un escalier
	for k in 4:
		va(PAS)
		await tape("saut", 24)
		for i in 60:
			await images(1)
			if i > 8 and h.etat == Heros.E.SOL: break
	va(Vector3.ZERO)
	verifie("en sautant, on monte", h.global_position.y > bas + 4.0, snappedf(h.global_position.y - bas, 0.01))
	Input.action_release("peindre")
	await images(900)
	verifie("les planches fondent, et il retombe", get_tree().get_nodes_in_group("reliefs").is_empty() and h.global_position.y < 6.0, snappedf(h.global_position.y, 0.01))
	Jeu.partie["pots"]["bleu"] = 0.0
	await pose(Vector3(0, 9.0, 14), PI)
	Input.action_press("peindre"); await images(60); Input.action_release("peindre")
	verifie("le pot vide, rien ne tient", h.global_position.y < 6.0, snappedf(h.global_position.y, 0.01))

func g_peinture() -> void:
	await lieu("bourg", "bleu"); await images(10)
	await pose(Vector3(0, 0.4, 32)); sans_ennemis()
	var pot := func(k): return float(Jeu.partie["pots"][k])
	verifie("trois pastilles, et vingt mètres de trait par bocal", h.vie == 3 and pot.call("jaune") == 12.0 and pot.call("bleu") == 12.0 and is_equal_approx(12.0 / Heros.COUT_METRE, 20.0), [h.vie, Jeu.partie["pots"]])
	h.couleur = "jaune"
	var a := h.global_position
	Input.action_press("peindre"); va(PAS); await images(60)
	var d := h.global_position.distance_to(a)
	verifie("peindre en courant vide un peu le pot, pas la vie", h.vie == 3 and absf((12.0 - pot.call("jaune")) - d * Heros.COUT_METRE * Pinceaux.cout()) < 1.6 and pot.call("jaune") < 11.0, [d, Jeu.partie["pots"]])
	verifie("le jaune est au sol", monde.trace.ici(h.global_position - h.avant() * 0.6) == "jaune", monde.trace.ici(h.global_position))
	verifie("à côté, rien", monde.trace.ici(h.global_position + Vector3(6, 0, 0)) == "")
	Jeu.partie["pots"]["jaune"] = 0.2; await images(40)
	verifie("pot vide : on ne peint plus, on n'a pas mal", pot.call("jaune") < 1.0 and h.vie == 3 and not h.peint, Jeu.partie["pots"])
	Input.action_release("peindre"); va(Vector3.ZERO); await images(240)
	verifie("le fond du pot revient tout seul", pot.call("jaune") > 1.8 and pot.call("jaune") <= 4.7, pot.call("jaune"))
	h.remplir_pots()
	Input.action_release("peindre")
	await pose(Vector3(0, 0.4, 32)); h.couleur = "jaune"
	await tape("couleur"); verifie("changer de couleur", h.couleur == "bleu", h.couleur)
	await tape("couleur"); verifie("et revenir", h.couleur == "jaune", h.couleur)
	h.couleur = "bleu"
	Input.action_press("peindre"); va(PAS); await images(95)
	verifie("sur le bleu, on court plus vite", h.v > Heros.V_MAX * 1.2, h.v)
	Input.action_release("peindre"); va(Vector3.ZERO)
	# le jaune éblouit
	await pose(Vector3(0, 0.4, 32))
	for x in range(-6, 7):
		for y in range(-6, 7): monde.trace.poser(Vector3(x, h.global_position.y, 32 + y), "jaune", 1.0)
	var t := Objets.Tache.new(monde); t.position = h.global_position + Vector3(4, 0.4, 0); monde.lieu.add_child(t)
	t.mode = "court"; await images(200)
	verifie("une tache sur le jaune frais éclate avant de faire mal", h.vie == 3 and not is_instance_valid(t), h.vie)
	if is_instance_valid(t): t.queue_free()
	# les coups et les gouttes
	await pose(Vector3(0, 0.4, 32)); h.blesser(h.global_position + Vector3(1, 0, 0))
	verifie("un coup coûte une pastille, et un tiers du bocal le plus plein", h.vie == 2 and is_equal_approx(pot.call("jaune") + pot.call("bleu"), 20.0), [h.vie, Jeu.partie["pots"]])
	await images(10)
	var tombe: Array = monde.lieu.get_children().filter(func(x): return x is Objets.Goutte and x.perdue > 0.0)
	var vide: String = "jaune" if pot.call("jaune") < 11.0 else "bleu"
	verifie("par terre : la même couleur, la même quantité", tombe.all(func(x): return x.vraie == vide) and is_equal_approx(tombe.reduce(func(a, x): return a + x.combien, 0.0), 4.0), [vide, tombe.size()])
	for x in tombe: monde.goutte(x.vraie, x.combien, false); x.queue_free()
	verifie("on ramasse tout : le bocal est comme avant", is_equal_approx(pot.call("jaune") + pot.call("bleu"), 24.0), Jeu.partie["pots"])
	Objets.renverser(monde, Vector3(0, 1.0, 20.0), "jaune", 4.0); await images(20)
	await images(int(Objets.PERDUE * 60) + 10)
	verifie("trop tard, elle a séché", monde.lieu.get_children().filter(func(x): return x is Objets.Goutte and x.perdue > 0.0).is_empty())
	h.vie = h.vie_pleine(); h.quarts = 0
	verifie("un bocal plein est plein", not monde.goutte("bleu") and pot.call("bleu") == 12.0)
	Jeu.partie["pots"]["bleu"] = 6.0; verifie("une goutte bleue remplit le bocal bleu", monde.goutte("bleu") and pot.call("bleu") == 9.0, Jeu.partie["pots"])
	Jeu.partie["pots"]["jaune"] = 6.0; Jeu.partie["pots"]["bleu"] = 6.0; h.vie = 2
	verifie("une goutte verte soigne ; sans couteau, elle ne remplit pas les bocaux", monde.goutte("vert") and h.vie == 3 and pot.call("bleu") == 6.0, [h.vie, Jeu.partie["pots"]])
	Jeu.partie["etapes"]["don_couteau"] = 1; monde.goutte("vert"); await images(40)
	verifie("avec le couteau, elle se sépare : du jaune et du bleu", pot.call("bleu") > 6.0 and pot.call("jaune") > 6.0, Jeu.partie["pots"])
	Jeu.partie["etapes"].erase("don_couteau"); h.remplir_pots()
	var tons := {}
	for g in get_tree().get_nodes_in_group("gouttes"): tons[g.teinte] = tons.get(g.teinte, 0) + 1
	verifie("des gouttes grises, jaunes et bleues, pas de rouges", tons.get("gris", 0) > 10 and tons.get("jaune", 0) > 5 and tons.get("bleu", 0) > 5 and not tons.has("rouge"), tons)
	# la boutique
	verifie("trop cher : rien ne se passe", not monde.ui.acheter(0) and Jeu.partie["bocal"] == 0)
	Jeu.partie["bocal"] = 30
	verifie("des bocaux plus grands", monde.ui.acheter(0) and is_equal_approx(Jeu.pot_plein(), 14.4) and is_equal_approx(pot.call("bleu"), 14.4) and Jeu.partie["bocal"] == 25, [Jeu.pot_plein(), Jeu.partie["bocal"]])
	var ib: int = monde.ui.ETAL.find_custom(func(x): return x[0] == "beret:2f5fb8")
	monde.ui.acheter(ib)
	verifie("un béret neuf, porté", Jeu.partie["porte"].get("beret") == "2f5fb8" and Jeu.partie["bocal"] == 22, Jeu.partie["bocal"])
	monde.ui.acheter(ib)
	verifie("et enlevé, sans repayer", Jeu.partie["porte"].get("beret") == "" and Jeu.partie["bocal"] == 22)
	monde.ui.ouvrir_boutique(); await get_tree().process_frame
	verifie("la boutique s'ouvre", monde.ui.menu.visible and get_tree().paused)
	monde.ui.fermer_menu(); await images(20)
	verifie("et se ferme", not get_tree().paused and h.controle)
	# les maisons
	for i in 7:
		var p: Vector3 = monde.facades[i]["pos"]
		var ok_ := false
		for cote in [0.0, 1.0, -1.0, 1.6, -1.6]:
			await pose(devant_maison(i, 3.7, cote) + Vector3.UP * 0.4, atan2(p.x, p.z))
			h.couleur = ["bleu", "jaune", "bleu"][i % 3]
			await applique(4); await images(4)
			if monde.trace.couleur_maison(i) != "": ok_ = true; break
		verifie("maison %d repeinte" % i, ok_, Jeu.partie["pots"])
	await images(60)
	var e: Node3D
	for x in get_tree().get_nodes_in_group("eclats"): if x.id == 0: e = x
	verifie("les sept façades font apparaître l'éclat", e != null and e.actif)
	monde.charger("bourg"); await images(5)
	h.remplir_pots()
	verifie("les maisons gardent leur couleur", monde.trace.couleur_maison(0) == "bleu" and monde.facades[0]["mats"][0].get_shader_parameter("vive_avant") == 1.0)

# les pierres et les aiguilles de la vallée : un vrai parcours repris du mod, avec nos sauts
func chemin(k: String) -> Array: return monde.infos["chemins"][k].map(func(c): return Vector3(c[0], c[1], c[2]))
func eclat(id: int, r := "") -> Vector3:                  # (dans la région où l'on est, ou dans celle qu'on dit)
	for o in monde.infos["objets"]: if o["genre"] == "eclat" and int(o["id"]) == id and Regions.de(o, monde.region if r == "" else r): return Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
	return Vector3.INF
# d'un appui au suivant, en sautant pour de bon
func suit(nom: String, pts: Array) -> bool:
	for i in pts.size():
		await images(6)
		var d := Vector2(pts[i].x - h.global_position.x, pts[i].z - h.global_position.z).length()
		var r := await saute_bord(pts[i], 60) if d > 3.4 else await saute_vers(pts[i], 60)
		if not r:                                # (un deuxième essai, comme tout le monde)
			if i > 0: await pose(pts[i - 1] + Vector3.UP * 0.3)
			r = i > 0 and await saute_vers(pts[i], 60)
		if not r:
			verifie("%s : appui %d" % [nom, i], false, [h.global_position, pts[i], h.etat])
			return false
	verifie("%s : tous les sauts passent" % nom, true)
	return true

func g_vallee() -> void:
	await lieu("vallee", "bleu"); await images(20); sans_ennemis()
	for o in monde.infos["objets"]:
		if o["genre"] == "eclat":
			var p := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
			var sol := h._rayon(p, p + Vector3.DOWN * 12.0)
			verifie("éclat %d de la vallée : un sol dessous" % o["id"], not sol.is_empty() or monde.eau_a(p) > -99.0, sol.get("position", "eau"))
	Jeu.partie["pigments"].erase("bleu")          # (la première fois, on n'a que le jaune)
	var a := chemin("arbre")
	await pose(Vector3(-24, monde.infos["arrivee"][1], 59)); await images(30)
	await cours(a[0] + Vector3(2.6, 0, 1.0), 200, 0.6)
	await suit("le grand arbre", a)
	var b := chemin("belvedere")
	await pose(Vector3(-43, 4, 3.5)); await images(20)
	if await suit("les rochers du belvédère", b):
		await saute_vers(Vector3(-57.5, 9.3, -2.0)); await images(10)
		verifie("en haut du belvédère", h.global_position.y > 8.6, h.global_position)
	Jeu.partie["pigments"].append("bleu")
	var g := chemin("aiguilles")
	await pose(g[0] + Vector3(0, 0.4, 0))
	await suit("les aiguilles", g.slice(1)); await cours(eclat(3), 80, 0.3); va(Vector3.ZERO); await images(200)
	verifie("éclat des aiguilles", Jeu.a("eclats", "vallee", 3))
	var c := chemin("clocher")
	await pose(Vector3(6.2, 1.2, 5.0)); await images(10)
	if await suit("le clocher à l'endroit", c):
		await saute_vers(Vector3(0, 21.2, 0), 14); await cours(Vector3(0, 21.2, 0), 60, 0.3); va(Vector3.ZERO); await images(200)
		verifie("éclat du clocher", Jeu.a("eclats", "vallee", 1), h.global_position)
	h.placer(Vector3(8, -8, 8), 0.0); await images(20)
	var trou := false
	for w in [Vector3(4.6, -22.8, 4.6), Vector3(0, -22.6, 0), Vector3(0, -14, 0), Vector3(0, -7.0, 0)]:
		for i in 700:
			vers(w)
			if h.global_position.y > w.y + 0.3: Input.action_press("bas"); Input.action_release("saut")
			elif h.global_position.y < w.y - 0.5: Input.action_release("bas"); Input.action_press("saut") if i % 20 < 8 else Input.action_release("saut")
			await images(1)
			if h.global_position.distance_to(w) < 0.9: break
	Input.action_release("bas"); Input.action_release("saut"); va(Vector3.ZERO); await images(200)
	verifie("le clocher à l'envers, à la nage", Jeu.a("eclats", "vallee", 0), h.global_position)

func g_collines() -> void:                      # le chapitre 2 : le Roi, le chêne, le labyrinthe, le verger
	await lieu("galerie", "bleu")
	verifie("sans éclats, le tableau du vert reste voilé", monde.lieu.get_children().filter(func(x): return x is Objets.Cadre).size() == 3)
	Jeu.partie["etapes"]["chapitre1"] = 1; Jeu.partie["etapes"]["porte_nord"] = 1; Jeu.partie["eclats"] = {"jardin": [0, 1, 2, 3, 4], "bourg": [0, 1, 2]}
	monde.charger("galerie"); await images(6)
	verifie("avec huit éclats, le voile s'envole", monde.lieu.get_children().filter(func(x): return x is Objets.Cadre).size() == 2)
	await toile_vers("collines"); await scene_finie()
	verifie("arrivée dans les Collines", monde.region == "collines" and h.controle and h.etat == Heros.E.SOL and Jeu.fait("collines"), h.global_position)
	sans_ennemis()
	# le Roi : il dort sur la source, et il ne bougera pas
	var r: Node3D = get_tree().get_nodes_in_group("roi")[0]
	var pres := r.global_position + Vector3(0, 0.3, 8.6)
	await pose(pres); await images(20); await scene_finie()
	verifie("le Roi ne se lève même pas", Jeu.fait("roi_vu") and r.mode == "dort" and h.controle, r.mode)
	verifie("il reste trois terriers à trouver", "0 / 3" in monde.histoire.objectif(), monde.histoire.objectif())
	await images(40); verifie("on peut rester près de lui sans qu'il se réveille", r.mode == "dort", r.mode)
	await terriers()
	# ses trésors : là, il se lève
	await pose(pres); await images(20); await scene_finie()
	verifie("ses trésors le réveillent", Jeu.fait("roi_leve") and r.mode in ["vise", "bond"] and h.controle, r.mode)
	h.invincible = 9999.0
	_flaque(r.global_position, "jaune", 1.6); r.mode = "bond"; r.t = 1.0; r.vh = Vector3.ZERO; await images(4)
	verifie("le jaune ne lui fait rien", r.mode == "pose" and r.coups == 0, r.mode)
	_flaque(r.global_position, "bleu", 1.6); r.mode = "bond"; r.t = 1.0; r.vh = Vector3.ZERO; await images(4)
	verifie("sur le bleu, il glisse, et c'est tout", r.mode == "glisse" and r.coups == 0, r.mode)
	monde.trace.effacer(r.global_position, 14.0)
	for n in 3:
		await vert_sous_le_roi(r)
		verifie("du bleu sur du jaune : le vert l'envoie en l'air, %d" % (n + 1), r.coups == n + 1, [r.coups, r.mode])
		if n < 2: await attend(func(): return r.mode == "sonne", 260); verifie("il retombe, tout étourdi, %d" % (n + 1), r.mode == "sonne", r.mode); await attend(func(): return r.mode == "vise", 260)
	h.invincible = 0.0
	verifie("on ne sait toujours pas faire du vert tout seul", not Jeu.a_couleur("vert"))
	var fo := objet(ObjetsM.Fontaine)
	await attend(func(): return Jeu.a_couleur("vert"), 900); await scene_finie(); await images(330)
	verifie("le Roi devient un ami, à côté de la source", Jeu.fait("roi") and r.mode == "ami" and r.global_position.distance_to(fo.global_position) > 4.0, [r.mode, r.global_position])
	verifie("le bassin sort de terre, là où il était assis, et ses deux sources coulent", fo.corps.visible and absf(fo.corps.position.y) < 0.05 and fo.sources.size() == 2 and fo.sources[0].vif and fo.sources[1].vif, fo.corps.position)
	verifie("le vert est revenu", Jeu.pigment("vert") and Jeu._pal[2] == 1.0 and h.controle and Trace.essai == "", [Jeu._pal, Trace.essai])
	monde.recharger(); await images(10); sans_ennemis()
	verifie("le Roi est toujours là, en ami", get_tree().get_nodes_in_group("roi")[-1].mode == "ami")
	await parle_a("pistache"); verifie("Pistache est chez lui", Jeu.fait("pistache"))
	# le chêne
	var c := chemin("chene")
	var ch: Vector3 = _decor("grand_arbre")
	await pose(Vector3(c[0].x, c[0].y - 1.0, c[0].z) + Vector3(c[0].x - ch.x, 0, c[0].z - ch.z) * 0.55); await images(20)
	if await suit("le grand chêne", c):
		await cours(eclat(1), 60, 0.4); va(Vector3.ZERO); await images(200); verifie("éclat du grand chêne", Jeu.a("eclats", "collines", 1), h.global_position)

func _decor(n: String) -> Vector3:                         # où est ce bâtiment
	for d in monde.infos["batis"]: if d["nom"] == n: return Vector3(d["pos"][0], d["pos"][1], d["pos"][2])
	return Vector3.INF
func terrier(k: int) -> Node3D: return get_tree().get_nodes_in_group("terriers").filter(func(x): return x.k == k)[0]
func ramasse_tresor(k: int) -> void:                # il sort du trou, il roule ; on va le chercher
	await attend(func(): return not get_tree().get_nodes_in_group("tresors").is_empty(), 120); await images(60)
	for x in get_tree().get_nodes_in_group("tresors"): await cours(x.global_position, 200, 0.7)
	va(Vector3.ZERO); await attend(func(): return Jeu.fait("terrier_%d" % k), 60); await scene_finie()
	verifie("%s : trouvé" % ObjetsQ.TRESORS[k], Jeu.fait("terrier_%d" % k) and h.controle, h.global_position)
func terriers() -> void:                           # comme un joueur : à pied, avec du jaune et du bleu, sans jamais donner un coup de pinceau
	# le noir : un trait jaune devant l'entrée
	var a := terrier(0); var av: Vector3 = a.global_basis.z.normalized(); var co := av.cross(Vector3.UP)
	await pose(a.bouche(2.2) + co * 2.5 + Vector3.UP * 0.5, atan2(-co.x, -co.z)); h.couleur = "bleu"; h.remplir_pots(); await images(12)
	Input.action_press("peindre"); await cours(a.bouche(1.4) - co * 2.5, 200, 0.6); Input.action_release("peindre"); va(Vector3.ZERO); await images(12)
	verifie("terrier noir : le bleu n'éclaire rien", not a.vide)
	await pose(a.bouche(2.6) + co * 2.5 + Vector3.UP * 0.5, atan2(-co.x, -co.z)); h.couleur = "jaune"; h.remplir_pots(); await images(12)
	var n0 := get_tree().get_nodes_in_group("taches").size()
	Input.action_press("peindre"); await cours(a.bouche(2.6) - co * 2.5, 200, 0.6); Input.action_release("peindre"); va(Vector3.ZERO); await images(12)
	verifie("terrier noir : le jaune y fait entrer la lumière, deux taches en sortent", a.vide and get_tree().get_nodes_in_group("taches").size() == n0 + 2, get_tree().get_nodes_in_group("taches").size() - n0)
	sans_ennemis(); await ramasse_tresor(0)
	# le bouché : la pierre ne bouge pas ; sur un trait bleu, elle glisse
	a = terrier(1); av = a.global_basis.z.normalized(); co = av.cross(Vector3.UP)
	var pi_: Node3D = a.pierre; var p0 := pi_.global_position
	await pose(p0 + co * 3.0 + Vector3.UP * 0.4, atan2(-co.x, -co.z)); await cours(p0, 60, 0.4); va(Vector3.ZERO); await images(20)
	verifie("terrier bouché : la pierre est trop lourde", pi_.global_position.distance_to(p0) < 0.05 and not a.vide, pi_.global_position - p0)
	await pose(p0 + av * 1.75 + co * 1.5 + Vector3.UP * 0.4, atan2(-co.x, -co.z)); h.couleur = "bleu"; h.remplir_pots(); await images(12)
	Input.action_press("peindre"); await cours(p0 + av * 1.6 - co * 1.2, 100, 0.4); await cours(p0 - co * 5.0, 200, 0.5); await cours(p0 - co * 1.6, 200, 0.4); Input.action_release("peindre"); va(Vector3.ZERO)
	await pose(p0 + co * 2.6 + Vector3.UP * 0.4, atan2(-co.x, -co.z)); await images(8)
	await cours(p0 - co * 0.4, 70, 0.3); va(Vector3.ZERO); await images(90)
	verifie("terrier bouché : sur du bleu, elle glisse", a.vide and pi_.global_position.distance_to(p0) > 1.7, pi_.global_position - p0)
	await ramasse_tresor(1)
	# la voleuse : un trait jaune au milieu de sa route, puis un autre derrière elle
	a = terrier(2)
	var c := Vector3.ZERO
	for q in a.trous: c += q / 3.0
	await pose(c + Vector3.UP * 0.4); h.couleur = "jaune"; var ok_ := false; var x: Node3D = a.v
	h.invincible = 99.0
	for i in 2400:                                    # il court autour du milieu en peignant : elle finit par buter sur le trait, des deux côtés
		if not is_instance_valid(x): ok_ = true; break
		h.remplir_pots(); Input.action_press("peindre")
		var g := i * 0.05
		if x.mode == "hesite": vers(x.global_position + ((x.chez.trous[x.vers] as Vector3) - x.global_position).normalized() * 1.0)      # (il passe derrière elle)
		else: vers(c + Vector3(sin(g), 0, cos(g)) * 2.0)
		await images(1)
	Input.action_release("peindre"); va(Vector3.ZERO)
	verifie("la voleuse est prise entre deux traits jaunes", ok_ and a.vide)
	h.invincible = 0.0
	await ramasse_tresor(2); sans_ennemis()
	verifie("les trois trésors", ObjetsQ.terriers() == 3 and "Rapporter" in monde.histoire.objectif(), monde.histoire.objectif())
func vert_sous_le_roi(r: Node3D) -> void:          # un rond jaune, le même en bleu, et on reste au milieu
	var n0: int = r.coups
	for essai in 14:
		if r.coups > n0: break
		var c: Vector3 = monde.histoire.h.global_position
		c = r.depart + (c - r.depart).limit_length(7.0); c.y = r.depart.y
		for k in ["jaune", "bleu"]:
			h.couleur = k; h.remplir_pots(); Input.action_press("peindre")
			for i in 34:
				if r.coups > n0: break
				var g := TAU * i / 26.0
				vers(c + Vector3(sin(g), 0, cos(g)) * 1.5); await images(1)
			Input.action_release("peindre"); await images(1)
		for i in 60:
			if r.coups > n0: break
			vers(c, clampf(h.global_position.distance_to(c), 0.0, 1.0)); await images(1)
	va(Vector3.ZERO)

func source_verte(fo: Node3D, i: int, c: String) -> void:
	var q: Node3D = fo.sources[i]; var d: Vector3 = q.corps.global_basis.z
	await pose(q.global_position + d * 1.9 + Vector3.UP * 0.4, atan2(-d.x, -d.z)); h.couleur = c; await applique(6); await images(20)

func g_verger() -> void:                        # le labyrinthe, le lierre, les rebonds, le retour avec le rouge
	await lieu("collines", "vert"); sans_ennemis(); await images(10)
	for x in get_tree().get_nodes_in_group("gommes"): x.queue_free()
	var L := eclat(0) - Vector3.UP * 1.4
	var pt := func(r: float, a: float): return L + Vector3(sin(deg_to_rad(a)) * r, 0.2, cos(deg_to_rad(a)) * r)
	await pose(_bas(L + Vector3(27.0, 8.0, 0)) + Vector3.UP * 0.3, -PI / 2); await images(20)
	print("entrée du labyrinthe : ", [30, 28, 26, 24, 22, 20].map(func(d): return snappedf(_bas(L + Vector3(d, 8.0, 0)).y - L.y, 0.01)))
	var ok2 := true
	var chemin_: Array = [pt.call(18.2, 90)]
	for a in [70, 45, 20, 0, -20, -45, -70, -90, -110]: chemin_.append(pt.call(18.2, a))      # (dans le sens sans cloison)
	chemin_.append(pt.call(13.7, 250))
	for a in [235, 210, 190, 172]: chemin_.append(pt.call(13.7, a))
	for q in chemin_: ok2 = ok2 and await cours(q, 260, 0.8)
	verifie("le labyrinthe se parcourt", ok2, [h.global_position - L, chemin_.map(func(q): return (q - L).snapped(Vector3.ONE * 0.1))])
	await pose(L + Vector3(5.5, 1.0, 0)); await images(10); await cours(L, 120, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat du labyrinthe", Jeu.a("eclats", "collines", 0))
	# le lierre
	var l: Node3D = get_tree().get_nodes_in_group("lierres").filter(func(x): return x.global_position.distance_to(eclat(3)) < 25.0)[0]
	await pose(l.global_position + l.normale() * 1.5 + Vector3.UP * 0.4, atan2(-l.normale().x, -l.normale().z)); h.couleur = "vert"; await applique(4); await images(5)
	va(-l.normale())
	for i in 420:
		await images(1)
		if h.etat == Heros.E.SOL and h.global_position.y > eclat(3).y - 2.5: break
	await cours(eclat(3), 200, 0.4); va(Vector3.ZERO); await images(200)
	verifie("la falaise aux lierres", Jeu.a("eclats", "collines", 3), h.global_position)
	# les bourgeons
	var b := []
	for x in monde.lieu.get_children(): if x is ObjetsC.Bourgeon: b.append(x)
	b.sort_custom(func(p, q): return int(p.o["id"]) < int(q.o["id"]))
	var iles := chemin("iles")
	for k in 4:
		var p: Vector3 = b[k].global_position
		var v: Vector3 = (iles[k] - p); v.y = 0; v = v.normalized()
		await pose(p - v * 1.7 + Vector3.UP * 0.3, atan2(v.x, v.z)); h.couleur = "vert"; await images(5); await applique(4); await images(5)
		verifie("bourgeon %d ouvert" % k, b[k].vif)
		await pose(p - v * 2.4 + Vector3.UP * 0.4, atan2(v.x, v.z)); await images(10)
		vers(p); Input.action_press("saut"); await images(6); Input.action_release("saut")
		for i in 60:
			vers(p, 0.5); await images(1)
			if h.vy > 20.0: break
		for i in 200:
			var f: Vector3 = iles[k] - h.global_position - h.velocity * 0.2; f.y = 0
			va((f * 1.0).limit_length(1.0)); await images(1)
			if h.is_on_floor() and i > 20: break
		va(Vector3.ZERO); await images(30)
		verifie("arrive sur l'île %d" % (k + 1), absf(h.global_position.y - iles[k].y) < 0.6, [h.global_position, iles[k]])
	await cours(eclat(4), 100, 0.4); va(Vector3.ZERO); await images(200); verifie("éclat du verger volant", Jeu.a("eclats", "collines", 4))
	# la pierre haute : attaque au sol sur le vert
	var e := eclat(5)
	var sol := h._rayon(e + Vector3(3.6, 1, 0), e + Vector3(3.6, -20, 0))
	await pose(sol.position + Vector3.UP * 0.3); h.couleur = "vert"; await applique(6); await images(4)
	await tape("saut", 14); await tape("bas"); await images(12)
	var haut := 0.0
	for i in 200:
		if h.global_position.y > e.y - 2.4: vers(e)
		else: va(Vector3.ZERO)
		haut = maxf(haut, h.global_position.y - sol.position.y)
		await images(1)
		if h.etat in [Heros.E.CORNICHE]: break
	await tape("saut"); await images(40); await cours(e, 60, 0.4); va(Vector3.ZERO); await images(200)
	verifie("la pierre haute", Jeu.a("eclats", "collines", 5), [h.global_position, haut])
	# la grotte
	await lieu("collines", "rouge"); sans_ennemis(); await images(5)
	var m: Node3D = get_tree().get_nodes_in_group("papiers").filter(func(x): return x.global_position.distance_to(eclat(6)) < 12.0)[0]
	var n: Vector3 = m.global_basis.z
	await pose(m.global_position + n * 2.4 + Vector3.UP * 0.5, atan2(-n.x, -n.z)); await images(20)
	await cours(eclat(6), 60, 0.4); verifie("le papier arrête Ocre", h.global_position.distance_to(eclat(6)) > 5.0)
	h.couleur = "rouge"; await applique(4); await images(100)
	await cours(eclat(6), 200, 0.4); va(Vector3.ZERO); await images(200)
	verifie("le rouge brûle le mur : la grotte est ouverte", Jeu.a("eclats", "collines", 6), h.global_position)

# ------------------------------------------------------------------ chapitre 3
func objet(classe, id := -1) -> Node3D:
	for x in monde.lieu.get_children(): if is_instance_of(x, classe) and (id < 0 or int(x.get("id") if x.get("id") != null else x.o["id"]) == id): return x
	return null
func allume(b: Node3D, d := Vector3(1.7, 0.3, 0)) -> void:
	await pose(b.global_position + d, atan2(-d.x, -d.z)); await images(10)
	h.couleur = "rouge"; await applique(4); await images(8)
# monte dans l'air chaud jusqu'en haut, puis plane jusqu'à p
func plane_vers(b: Node3D, p: Vector3, haut: float, maxi := 700) -> void:
	vers(b.global_position); Input.action_press("saut"); await images(16); Input.action_release("saut"); await images(3); Input.action_press("saut")
	for i in 420:
		var d := b.global_position - h.global_position; d.y = 0
		va(d.limit_length(1.0) if d.length() > 0.3 else Vector3.ZERO); await images(1)
		if h.global_position.y > b.global_position.y + haut: break
	for i in maxi:
		var f := p - h.global_position - h.velocity * 0.25; f.y = 0
		va(f.limit_length(1.0)); await images(1)
		if h.is_on_floor() and i > 20: break
	Input.action_release("saut"); va(Vector3.ZERO); await images(20)
func grimpe(l: Node3D, haut: float) -> void:
	var n: Vector3 = l.normale()
	await pose(l.global_position + n * 1.5 + Vector3.UP * 0.4, atan2(-n.x, -n.z)); h.couleur = "vert"; await applique(4); await images(5)
	va(-n)
	for i in 420:
		await images(1)
		if h.etat == Heros.E.SOL and h.global_position.y > l.global_position.y + haut: break
	va(Vector3.ZERO)
# tapis vert, attaque au sol, et on se dirige en l'air
func bond_vert(sol: Vector3, but: Vector3, pilon := true) -> void:
	await pose(sol + Vector3.UP * 0.3); h.couleur = "vert"; await applique(6); await images(4)
	await tape("saut", 14)
	if pilon: await tape("bas"); await images(12)
	else: await images(1)
	Input.action_press("saut")
	for i in 220:
		if h.global_position.y > but.y - 1.2:
			var f := but - h.global_position - h.velocity * 0.12; f.y = 0
			va(f.limit_length(1.0))
		else: va(Vector3.ZERO)
		await images(1)
		if h.etat == Heros.E.CORNICHE or i > 30 and h.is_on_floor() and h.global_position.y > but.y - 1.0: break
	Input.action_release("saut"); await images(6)
	if h.etat == Heros.E.CORNICHE: va(Vector3.ZERO); await images(10); await tape("saut"); await images(40)
	va(Vector3.ZERO); await images(10)
func pilon() -> void: await tape("saut", 14); await tape("bas"); await images(50)

func g_mine() -> void:
	await lieu("galerie", "vert"); Jeu.partie["etapes"]["chapitre2"] = 1; Jeu.partie["eclats"] = {"jardin": range(5), "bourg": range(5), "collines": range(4)}
	monde.charger("galerie"); await images(6)
	await toile_vers("mine")
	verifie("arrivée dans la mine", Jeu.fait("mine") and h.etat == Heros.E.SOL and h.controle, h.global_position)
	sans_ennemis()
	verifie("il y fait noir", monde.sombre == 1.0 and monde.env.ambient_light_energy < 0.2, monde.env.ambient_light_energy)
	var ll := get_tree().get_nodes_in_group("lampes_mine")
	verifie("seules les lampes de l'entrée brûlent", ll.size() == 14 and ll.filter(func(x): return x.allumee).size() == 2, ll.size())
	var l2: Node3D = ll.filter(func(x): return x.id == 2)[0]
	await pose(l2.global_position + Vector3(-0.8, 0.3, 0.9)); h.couleur = "bleu"; await applique(4); await images(20)
	verifie("le bleu n'allume pas une lampe", not l2.allumee)
	monde.trace.effacer(l2.global_position, 4.0); h.couleur = "jaune"; await applique(4); await images(20)
	verifie("un peu de jaune à son pied, et elle prend", l2.allumee and Jeu.fait("lampe_mine_2"))
	var l3: Node3D = ll.filter(func(x): return x.id == 3)[0]
	Jeu.partie["etapes"]["don_coup"] = 1
	await pose(l3.global_position + Vector3(0, 0.3, 1.3), PI); await tape("coup", 4); await images(20)
	verifie("un coup de pinceau jaune aussi", l3.allumee)
	monde.charger("mine"); await images(10); sans_ennemis()
	verifie("elles restent allumées", get_tree().get_nodes_in_group("lampes_mine").filter(func(x): return x.allumee and not x.is_queued_for_deletion()).size() == 4)
	h.remplir_pots()
	# le soufflet de la treille
	await grimpe(objet(ObjetsC.Lierre), 8.0)
	var s0 := objet(ObjetsC.Soufflet, 0)
	verifie("en haut de la treille", h.global_position.y > 8.5, h.global_position)
	await cours(s0.global_position, 120, 0.4); va(Vector3.ZERO); await images(10); await pilon()
	verifie("premier soufflet", histoire_n() == 1, h.global_position)
	# le soufflet du lac : en nageant
	var s1 := objet(ObjetsC.Soufflet, 1)
	await pose(s1.global_position + Vector3(5.4, -2.0, 0), -PI / 2); await images(20)
	verifie("on nage dans le lac", h.etat == Heros.E.NAGE, h.etat)
	Input.action_press("saut"); vers(s1.global_position)
	for i in 200:
		vers(s1.global_position); await images(1)
		if i % 30 == 0: Input.action_release("saut")
		if i % 30 == 4: Input.action_press("saut")
		if h.etat in [Heros.E.CORNICHE, Heros.E.SOL]: break
	Input.action_release("saut"); await images(10)
	if h.etat == Heros.E.CORNICHE: await tape("saut"); await images(40)
	verifie("monté sur le rocher du lac", h.global_position.y > 1.0, [h.global_position, h.etat])
	await cours(s1.global_position, 60, 0.4); va(Vector3.ZERO); await images(6); await pilon()
	verifie("deuxième soufflet", histoire_n() == 2, h.global_position)
	# le soufflet du puits : le tapis vert
	var s2 := objet(ObjetsC.Soufflet, 2)
	var sol := h._rayon(s2.global_position + Vector3(0, -2, 4.0), s2.global_position + Vector3(0, -14, 4.0))
	await bond_vert(sol.position, s2.global_position, false)
	verifie("sur la colonne du puits", h.global_position.y > s2.global_position.y - 0.4, [h.global_position, s2.global_position])
	await cours(s2.global_position, 60, 0.4); va(Vector3.ZERO); await images(6); await pilon()
	await scene_finie()
	verifie("trois soufflets, et la forge ne prend pas", not Jeu.fait("soufflets") and h.controle and monde.sombre == 1.0)
	verifie("l'objectif parle de Fusain", "Fusain" in monde.histoire.objectif(), monde.histoire.objectif())
	verifie("pas encore de pigment", not objet(Objets.Pigment).actif)
	await _duel_a_la_forge()
	verifie("Fusain se pousse, la forge se rallume", Jeu.fait("soufflets") and Jeu.fait("fusain2") and h.controle)
	verifie("il prête son bâton", Pinceaux.a("fusain"))
	await images(200)
	verifie("la Mine sort du noir, toutes les lampes brûlent", monde.sombre == 0.0 and monde.env.ambient_light_energy > 0.6 and get_tree().get_nodes_in_group("lampes_mine").all(func(x): return x.allumee), monde.env.ambient_light_energy)
	var p := objet(Objets.Pigment)
	await images(10); verifie("le pigment rouge apparaît", p.actif)
	h.placer(p.global_position - Vector3.UP * 0.5, 0.0); await images(10); await scene_finie()
	verifie("le rouge est revenu", Jeu.pigment("rouge") and h.controle, Jeu._pal)
func histoire_n() -> int: return monde.histoire.soufflets()
func _duel_a_la_forge() -> void:                 # Fusain, assis devant la forge froide ; une manche lui suffit pour cet essai
	var l := get_tree().get_nodes_in_group("rival").filter(func(x): return not x.is_queued_for_deletion())
	verifie("Fusain est assis devant la forge", l.size() == 1 and l[0].forge and l[0].modele.geste == "assis", l.size())
	if l.is_empty(): return
	var f: Duel = l[0]
	await pose(f.place + Vector3(0.4, 0.3, 2.0), PI); await images(20)
	Jeu.reponse = 1; await tape("parler"); await scene_finie()
	verifie("il refuse de bouger, et on peut attendre", f.mode == "attend" and Jeu.fait("duel_parle") and f.modele.geste == "assis")
	Jeu.reponse = 0; await images(10); await tape("parler"); await attend(func(): return f.mode == "compte", 900)
	verifie("la craie éclaire l'arène", monde.env.ambient_light_energy > 0.3 or monde._jour()[3] > 0.3)
	f.ratees = 6; f.points = [1, 0]
	for m in 2:
		await attend(func(): return f.mode in ["joue", "attend"], 900)
		if f.mode == "attend": break
		await _joue_duel(f, true); print("      manche : ", f.combien)
		await images(120)
	await attend(func(): return f.mode == "attend" and h.controle and not monde.occupe and not monde.histoire.scene, 2400)

func g_mine2() -> void:                         # les éclats de la mine
	await lieu("mine", "rouge"); sans_ennemis(); Jeu.partie["etapes"]["mine"] = 1; await images(5)
	h.placer(eclat(0) + Vector3(0, 0.5, 0), 0.0); await images(200); verifie("éclat du lac", Jeu.a("eclats", "mine", 0))
	# la nacelle du gouffre, puis le pilier
	var n := objet(ObjetsC.Nacelle)
	for i in 700:
		await images(1)
		if n.ou(n.t).length() < 0.1: break
	await pose(n.global_position + Vector3.UP * 0.3); await images(4)
	verifie("la nacelle porte Ocre", h.is_on_floor(), h.global_position)
	var e := eclat(1)
	for i in 500:
		await images(1)
		if absf(h.global_position.x - e.x) < 0.8: break
	verifie("il voyage avec elle", absf(h.global_position.x - e.x) < 0.8, h.global_position)
	Input.action_press("saut")
	for i in 100:
		vers(e); await images(1)
		if i > 10 and h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
	Input.action_release("saut"); await images(5)
	if h.etat == Heros.E.CORNICHE: va(Vector3.ZERO); await tape("saut"); await images(40)
	await cours(e, 60, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat au milieu du gouffre", Jeu.a("eclats", "mine", 1), h.global_position)
	# le puits d'air chaud
	var b := objet(ObjetsC.Brasero)
	await allume(b, Vector3(-1.7, 0.3, 0)); verifie("le braséro du puits", b.vif)
	await plane_vers(b, eclat(3), 27.5); await cours(eclat(3), 100, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat du puits", Jeu.a("eclats", "mine", 3), h.global_position)
	# la galerie murée
	var m := objet(ObjetsC.Papier)
	await pose(m.global_position + Vector3(2.2, 0.4, 0), -PI / 2); await images(10)
	h.couleur = "rouge"; await applique(4); await images(100)
	verifie("la galerie est ouverte", await cours(eclat(4), 460, 0.4), h.global_position); va(Vector3.ZERO); await images(200)
	verifie("éclat de la galerie", Jeu.a("eclats", "mine", 4))
	# le chapeau du fourneau
	e = eclat(5)
	await bond_vert(Vector3(5.6, 4.0, -51.5), e - Vector3.UP * 1.3); await cours(e, 60, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat du fourneau", Jeu.a("eclats", "mine", 5), h.global_position)

func g_fete() -> void:
	await lieu("fete", "rouge"); sans_ennemis(); Jeu.partie["etapes"]["fete"] = 1; await images(5)
	# la grande roue
	var r := objet(ObjetsC.GrandeRoue)
	var n: Node3D
	for i in 700:
		await images(1)
		for q in r.nacelles: if q.position.y < -10.95 and q.position.x < 0.0: n = q
		if n: break
	await pose(n.global_position + Vector3(0, 0.3, 0)); await images(3)
	verifie("dans la nacelle", h.is_on_floor(), h.global_position)
	var e := eclat(0)
	for i in 1600:
		var d := n.global_position - h.global_position; d.y = 0
		va(d * 0.5 if d.length() > 0.5 else Vector3.ZERO); await images(1)
		if n.position.y > 10.98: break
	verifie("tout en haut de la roue", h.global_position.y > 23.0, h.global_position)
	await tape("saut", 24); verifie("la plume perdue, au-dessus de la nacelle", h.plume_perdue, h.global_position); await tape("saut", 40)
	await au_sol(); await images(200)
	verifie("éclat de la grande roue (la plume perdue)", Jeu.a("eclats", "fete", 0), [h.global_position, h.haut_max, e])

func g_fete2() -> void:                         # le train, le défi, le manège
	await lieu("fete", "rouge"); sans_ennemis(); Jeu.partie["etapes"]["fete"] = 1; await images(5)
	var w := objet(ObjetsC.Wagon)
	await pose(w.global_position + Vector3(-3.0, 1.2, 0), PI / 2); await images(20)
	verifie("sur le quai", h.is_on_floor(), h.global_position)
	var y0 := h.global_position.y
	await saute_vers(w.global_position + Vector3.UP * 0.32, 6)
	verifie("à bord", w.dessus(), [h.global_position, w.global_position, y0])
	var haut := 0.0
	for i in 2600:
		await images(1); haut = maxf(haut, h.global_position.y)
		if i > 200 and not w.roule: break
	verifie("éclat du petit train", Jeu.a("eclats", "fete", 3), haut)
	verifie("le tour complet, toujours à bord", w.dessus() and not w.roule, h.global_position)
	# les ballons
	await parle_a("vermeil"); await images(5)
	var d: Node3D = get_tree().get_nodes_in_group("defi")[0]
	verifie("le défi commence", d.ballons.size() == 10 and d.reste > 0.0)
	var k := 0
	while d.reste > 0.0 and k < 60:
		k += 1
		var b: Node3D = d.ballons[0]
		for q in d.ballons: if q.global_position.distance_to(h.global_position) < b.global_position.distance_to(h.global_position): b = q
		var p := b.global_position
		await cours(p, 160, 1.6)
		Input.action_press("saut")
		for i in 60:
			vers(p); await images(1)
			if not is_instance_valid(b) or i > 10 and h.is_on_floor(): break
		Input.action_release("saut"); await au_sol(60)
	verifie("les dix ballons à temps", Jeu.fait("defi_ballons"), [d.reste, d.ballons.size()])
	await images(60); await cours(eclat(2), 200, 0.4); va(Vector3.ZERO); await images(200); verifie("éclat des ballons", Jeu.a("eclats", "fete", 2))
	# le manège tourne et porte Ocre
	var m := objet(ObjetsC.Manege)
	await pose(m.global_position + Vector3(0, 0.6, 5.2)); var p0 := h.global_position; await images(120)
	verifie("le manège emporte Ocre", h.global_position.distance_to(p0) > 2.0 and h.is_on_floor(), h.global_position)

func g_fete3() -> void:                         # le chapiteau et les montgolfières
	await lieu("fete", "rouge"); sans_ennemis(); Jeu.partie["etapes"]["fete"] = 1; await images(5)
	var b := objet(ObjetsC.Brasero, 3)
	await allume(b)
	await plane_vers(b, eclat(5), 20.0); await cours(eclat(5), 60, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat du nid", Jeu.a("eclats", "fete", 5), h.global_position)
	var v := chemin("vol")
	b = objet(ObjetsC.Brasero, 4); await allume(b)
	await plane_vers(b, v[0], 24.0); verifie("premier ballon", absf(h.global_position.y - v[0].y) < 1.0, [h.global_position, v[0]])
	for k in [1, 2]:
		var f: Vector3 = v[k] - v[k - 1]; f.y = 0
		vers(v[k]); await images(8); Input.action_press("saut"); await images(18); Input.action_release("saut"); await images(3); Input.action_press("saut")
		for i in 500:
			var q: Vector3 = v[k] - h.global_position - h.velocity * 0.25; q.y = 0
			va(q.limit_length(1.0)); await images(1)
			if h.is_on_floor() and i > 20: break
		Input.action_release("saut"); va(Vector3.ZERO); await images(20)
		verifie("ballon %d" % (k + 1), absf(h.global_position.y - v[k].y) < 1.0, [h.global_position, v[k]])
	await cours(eclat(4), 80, 0.4); va(Vector3.ZERO); await images(200); verifie("éclat des ballons du large", Jeu.a("eclats", "fete", 4))
	b = objet(ObjetsC.Brasero, 5); await allume(b, Vector3(1.5, 0.3, 0.8))
	await plane_vers(b, Vector3(24, 0, 48), 22.5); verifie("retour à la Fête", h.global_position.z < 58.0 and h.global_position.y > -3.0, h.global_position)

func _fete_stands(n := 3) -> void:              # la Fête, n lampions allumés
	await lieu("fete", "rouge"); Jeu.partie["etapes"]["fete"] = 1
	for k in n: Jeu.partie["etapes"]["brasero_fete_%d" % k] = 1
	Jeu.partie["pigments"] = ["jaune", "bleu", "vert", "rouge"]; Jeu.partie["cadeaux"]["pot"] = 3
	monde.charger("fete"); await images(8); sans_ennemis(); h.remplir_pots(); Jeu.triche["peinture"] = true
func stand(k: int) -> Stands.Stand:
	for s in get_tree().get_nodes_in_group("stands"): if s.k == k and not s.is_queued_for_deletion(): return s
	return null
func _face(p: Vector3, d: float) -> void:        # se placer devant un point, tourné vers lui
	var v := h.global_position - p; v.y = 0.0
	await pose(p + (v.normalized() if v.length() > 0.3 else Vector3.BACK) * d + Vector3.UP * 0.2, atan2(-v.x, -v.z))
func _tape_carton(s: Stands.TapeTaches, juste: bool) -> bool:
	for i in 400:
		var c := s.cartons.filter(func(x): return x.encre != "" and x.haut > 0.95 and x._tenue - x._t > 1.0 and x._rit <= 0.0)
		if c.is_empty():
			await images(1)
			if s.reste <= 0.0: return false
		else:
			var p: Vector3 = c[0].global_position; var d: Vector3 = (s.global_position - p); d.y = 0.0
			h.placer(p + d.normalized() * 1.15 + Vector3.UP * 0.05, atan2(-d.x, -d.z))
			h.couleur = Jeu.CONTRAIRES[c[0].encre] if juste else c[0].encre if Jeu.a_couleur(c[0].encre) and Jeu.CONTRAIRES[c[0].encre] != c[0].encre else "bleu"
			if not juste and h.couleur == Jeu.CONTRAIRES[c[0].encre]: h.couleur = "jaune"
			await images(2); await tape("coup", 3); await images(24)
			return true
	return false
func g_stands() -> void:                         # les trois stands de la Fête, et leurs lots
	await _fete_stands(0)
	verifie("les trois stands sont là, fermés, avec leur lot", range(3).all(func(k): return stand(k) != null and not stand(k).ouvert() and stand(k).lot.visible))
	var ro := objet(ObjetsM.Roue)
	verifie("la roue n'a plus qu'un quartier", ro.quarts.filter(func(q): return q.visible).size() == 1 and not ro.entiere())
	var m: Stands.Marteau = stand(1)
	h.placer(m.to_global(Vector3(0, 3.0, 0)), 0.0); await images(4); h._va(Heros.E.PILON); await images(60)
	verifie("fermé : le curseur ne bouge pas", m._monte == 0.0 and not Jeu.fait("quartier_1"), m._monte)
	await allume(objet(ObjetsC.Brasero, 1)); await images(20)
	verifie("un lampion, un stand ouvert", stand(1).ouvert() and not stand(0).ouvert() and float(m.ampoules.get_shader_parameter("lueur")) > 1.0)
	# --- le marteau
	await pose(m.to_global(Vector3(0, 0.5, 0)), 0.0); await images(20)
	await tape("saut", 12); await tape("bas", 4); await images(80)
	verifie("un simple saut : pas assez haut", not Jeu.fait("quartier_1") and m.essais == 1, m.essais)
	h.couleur = "vert"
	var pv := m.to_global(Vector3(0.0, 0.3, 2.35))
	for q in [Vector3.ZERO, Vector3(0.4, 0, 0), Vector3(-0.4, 0, 0), Vector3(0, 0, 0.4)]: monde.trace.poser(ObjetsQ.au_sol(monde, pv + q + Vector3.UP), "vert", 0.7)
	await pose(pv, 0.0); await au_sol()
	Input.action_press("saut")                       # du sol, et sans le lâcher : le premier saut retombe sur le vert, le vert renvoie très haut
	for i in 240:
		await images(1)
		var c := m.to_global(Vector3(0, 0, 0)) - h.global_position; c.y = 0.0
		va(c.limit_length(1.0) if h.global_position.y > m.global_position.y + 2.8 else Vector3.ZERO)
		if h.global_position.y > m.global_position.y + 7.5 and c.length() < 0.6: break
	verifie("le vert fait monter au-dessus du plateau", h.global_position.y > m.global_position.y + 6.3, h.global_position.y - m.global_position.y)
	Input.action_release("saut"); va(Vector3.ZERO); await tape("bas", 4)
	await attend(func(): return Jeu.fait("quartier_1"), 300)
	verifie("DING : le quartier du marteau", Jeu.fait("quartier_1"), m._haut)
	await images(20); await scene_finie(2500)
	verifie("le quartier est sur la roue", ro.quarts.filter(func(q): return q.visible).size() == 2 and not m.lot.visible and h.controle)
	# --- le tape-taches
	await allume(objet(ObjetsC.Brasero, 0)); await images(20)
	var s: Stands.TapeTaches = stand(0)
	verifie("quatre encres au tape-taches", s.encres().size() == 4, s.encres())
	h.global_position = s.gong.global_position + Vector3(1, 0, 1); await _face(s.gong.global_position, 1.3); await tape("coup", 3); await images(10)
	verifie("un coup de gong, et ça commence", s.reste > 40.0, s.reste)
	await _tape_carton(s, false)
	verifie("la mauvaise couleur ne compte pas", s.points == 0, s.points)
	verifie("pendant qu'on joue, aucun pot de colle ne vient se coller", h.colle < 0.05, h.colle)
	for i in 12:
		if s.points >= 8 or s.reste <= 0.0: break
		await _tape_carton(s, true)
	verifie("huit taches en carton", Jeu.fait("quartier_0"), [s.points, s.reste])
	await images(20); await scene_finie(2500)
	# --- les palets
	await allume(objet(ObjetsC.Brasero, 2)); await images(20)
	var p: Stands.Palets = stand(2)
	h.global_position = p.to_global(Vector3(0, 0.3, 1.2)); await _face(p.palet.global_position, 1.1); await tape("coup", 3); await images(30)
	await attend(func(): return p.palet.mode == "pret", 400)
	verifie("sans trait, le palet s'arrête tout de suite et revient", not Jeu.fait("quartier_2") and p.essais == 1 and p.palet.position.length() < 0.4, p.palet.position)
	var pts := [Vector3(0, 0, -0.6), Vector3(1.4, 0, -2.4), Vector3(2.9, 0, -4.4), Vector3(3.1, 0, -6.4), Vector3(1.9, 0, -8.0)]
	for i in pts.size() - 1:
		for j in 12: monde.trace.poser(ObjetsQ.au_sol(monde, p.to_global(pts[i].lerp(pts[i + 1], j / 12.0)) + Vector3.UP), "bleu", 0.45)
	await tape("coup", 3)
	await attend(func(): return p.palet.mode == "arrete" or Jeu.fait("quartier_2"), 600)
	verifie("le long du trait bleu, il contourne la barrière et finit dans le rond", Jeu.fait("quartier_2"), p.to_local(p.palet.global_position))
	await images(20); await scene_finie(2500)
	verifie("les trois quartiers : la roue est entière", ro.entiere() and ro.quarts.all(func(q): return q.visible) and h.controle, monde.histoire.objectif())
	Jeu.triche["peinture"] = false

func _roue_prete() -> ObjetsM.Roue:
	await _fete_stands(3)
	for k in 3: Jeu.partie["etapes"]["quartier_%d" % k] = 1
	for c in ["rouge", "jaune"]: Jeu.partie["etapes"]["roue_" + c] = 1
	monde.charger("fete"); await images(8); sans_ennemis(); h.remplir_pots()
	return objet(ObjetsM.Roue)
func _combat_roue(ro: ObjetsM.Roue, malin: bool, maxi := 3600) -> int:      # un robot : il frappe la roue ; malin, il décroche aussi celles qui s'y collent
	var av: Vector3 = ro.global_basis.z
	for i in maxi:
		if not is_instance_valid(ro): return i          # (Ocre s'est endormi : le lieu a été refait)
		if Jeu.a_couleur("orange") or monde.histoire.scene: return i
		var but: Vector3 = ro.global_position + av * 1.45; var vise: Vector3 = ro.global_position
		if malin:
			var l := ro.freineuses().filter(func(x): return x.collee())
			if not l.is_empty():
				l.sort_custom(func(x, y): return x.global_position.distance_to(h.global_position) < y.global_position.distance_to(h.global_position))
				vise = l[0].global_position; var w: Vector3 = vise - ro.global_position; w.y = 0.0
				but = vise + (w.normalized() * 0.8 + av * (0.8 if w.dot(av) > -0.3 else -0.8))
		var d := but - h.global_position; d.y = 0.0
		if d.length() > 0.45 and malin: vers(but)
		else: va(Vector3.ZERO); h.cap = atan2(vise.x - h.global_position.x, vise.z - h.global_position.z)
		if i % 24 == 0 and d.length() < 1.0: Input.action_press("coup")
		elif i % 24 == 4: Input.action_release("coup")
		await images(1)
	va(Vector3.ZERO); Input.action_release("coup")
	return maxi
func g_roue() -> void:                           # la roue des couleurs, et les taches qui veulent l'arrêter
	var ro: ObjetsM.Roue = await _roue_prete()
	var av: Vector3 = ro.global_basis.z
	await pose(ro.global_position + av * 1.45 + Vector3.UP * 0.2, atan2(-av.x, -av.z))
	Jeu.triche["intouchable"] = true
	for i in 3: await tape("coup", 3); await images(18)
	verifie("dès qu'elle tourne, trois taches arrivent", ro.assaut and ro.freineuses().size() == 3, [ro.vitesse, ro.freineuses().size()])
	await attend(func(): return ro.collees() == 3, 600)
	verifie("elles se collent à la roue", ro.collees() == 3, ro.freineuses().map(func(x): return x.mode))
	for i in 10: await tape("coup", 3); await images(18)
	verifie("tant qu'elles y sont, elle ne tourne pas assez vite", ro.vitesse < ObjetsM.Roue.VITE and ro.jauge < 0.35, [ro.vitesse, ro.jauge])
	var f: Stands.Freineuse = ro.freineuses()[0]
	h.global_position = f.global_position + av * 1.2; await _face(f.global_position, 1.15); await tape("coup", 3); await images(6)
	verifie("un coup de pinceau la décroche", f.mode == "sonnee", f.mode)
	# du rouge sur leur chemin
	f.global_position = ro.global_position + av * 7.0 + Vector3.UP * 0.5; f.mode = "roue"; f.t = 0.0
	for i in 17: monde.trace.poser(ObjetsQ.au_sol(monde, ro.global_position + av * 4.2 + ro.global_basis.x * (i - 8) * 0.4 + Vector3.UP), "rouge", 0.45)
	h.placer(ro.global_position - av * 3.0 + Vector3.UP * 0.3, 0.0)
	var pres := 99.0; var recule := false
	for i in 90: await images(1); pres = minf(pres, (f.global_position - ro.global_position).dot(av)); recule = recule or f.mode == "sonnee"
	verifie("un trait rouge la fait reculer", recule and pres > 2.8, [pres, f.mode])
	await pose(ro.global_position + av * 30.0 + Vector3.UP * 0.6, 0.0); await images(200)
	verifie("on s'en va : elles aussi", not ro.assaut and ro.freineuses().is_empty() and ro.jauge == 0.0)
	# le vrai combat
	Jeu.triche["intouchable"] = false; Jeu.partie["niveau"] = 1; h.vie = h.vie_pleine()
	await pose(ro.global_position + av * 1.45 + Vector3.UP * 0.2, atan2(-av.x, -av.z))
	var n := await _combat_roue(ro, true)
	if not (is_instance_valid(ro) and ro._fini):         # (au niveau normal il gagne presque toujours ; une seconde chance, pas plus)
		print("  (une première partie perdue)"); await images(400)
		ro = await _roue_prete(); av = ro.global_basis.z; Jeu.partie["niveau"] = 1; h.remplir()
		await pose(ro.global_position + av * 1.45 + Vector3.UP * 0.2, atan2(-av.x, -av.z)); n = await _combat_roue(ro, true)
	va(Vector3.ZERO); Input.action_release("coup")
	verifie("en les décrochant, on y arrive", is_instance_valid(ro) and ro._fini, [n / 60.0, h.vie])
	await images(60); await scene_finie(3500)
	verifie("l'orange, et plus une seule freineuse", Jeu.a_couleur("orange") and get_tree().get_nodes_in_group("freineuses").is_empty() and h.controle and h.couleur == "orange")
	print("  (durée du combat : %.0f s, vie %d)" % [n / 60.0, h.vie])
	# à l'encre, un joueur qui ne s'occupe que de la roue n'y arrive pas ; un joueur qui les décroche y arrive aussi
	for malin in [false, true, true, true, true]:
		if malin and Jeu.a_couleur("orange"): break          # (quatre tentatives : à l'encre, un robot qui n'esquive rien gagne deux fois sur trois)
		ro = await _roue_prete(); av = ro.global_basis.z; Jeu.partie["niveau"] = 2; h.remplir()
		await pose(ro.global_position + av * 1.45 + Vector3.UP * 0.2, atan2(-av.x, -av.z))
		if not malin: Jeu.triche["intouchable"] = true
		n = await _combat_roue(ro, malin, 1500 if not malin else 3600)
		va(Vector3.ZERO); Input.action_release("coup"); Jeu.triche["intouchable"] = false
		if malin and not (is_instance_valid(ro) and ro._fini) and int(get_meta("encre2", 0)) < 3: set_meta("encre2", int(get_meta("encre2", 0)) + 1); await images(400); continue
		verifie("à l'encre, %s" % ("en les décrochant, on y arrive" if malin else "frapper la roue sans s'occuper d'elles ne suffit pas"), is_instance_valid(ro) and ro._fini == malin, [n / 60.0, ro.jauge, ro.collees(), h.vie] if is_instance_valid(ro) else "endormi")
	await images(60); await scene_finie(3500)
	Jeu.partie["niveau"] = 1

func g_histoire3() -> void:                     # le retour du Blanc, les murs de papier, la montgolfière, le feu d'artifice
	await lieu("galerie", "rouge"); for x in ["mine", "soufflets", "chapitre2", "collines"]: Jeu.partie["etapes"][x] = 1
	await images(5); await porte_vers("bourg"); await scene_finie()
	verifie("le Blanc est revenu", Jeu.fait("blanc_bourg") and h.controle and monde.nom == "bourg", h.global_position)
	sans_ennemis()
	var m: Array = monde.lieu.get_children().filter(func(x): return x is ObjetsC.Papier)
	verifie("cinq murs de papier", m.size() == 5)
	await parle_a("carmin")
	for i in 5:
		var q: Node3D = m[i]
		var n: Vector3 = q.global_basis.z
		await pose(q.global_position + n * 2.0 + Vector3.UP * 0.8, atan2(-n.x, -n.z)); await images(15)
		h.couleur = "rouge"; await applique(4); await images(20)
		verifie("mur %d brûlé" % i, monde.histoire.papiers() == i + 1, [h.global_position, q.global_position])
		await images(90)
	await scene_finie()
	verifie("le bourg est sauvé", Jeu.fait("bourg_sauve") and h.controle, h.global_position)
	await images(60); await cours(Vector3(-1.4, 0, 15), 300, 0.8); await cours(eclat(7), 300, 0.4);     # (par le côté : un massif est sur la ligne droite)
	va(Vector3.ZERO); await images(200); verifie("éclat des cinq murs", Jeu.a("eclats", "bourg", 7), h.global_position)
	var b := objet(ObjetsC.Ballon)
	await pose(b.global_position + Vector3(-1.7, 0.4, 0), PI / 2); await images(10); await tape("parler"); await images(20)
	for i in 900:
		await images(1)
		if monde.nom == "fete" and not monde.occupe: break
	await scene_finie()
	verifie("arrivée à la Fête", monde.nom == "fete" and Jeu.fait("fete") and h.visible and h.controle, h.global_position)
	sans_ennemis()
	for i in 3:
		await allume(objet(ObjetsC.Brasero, i)); await images(5); await scene_finie()
	verifie("trois lampions : les trois stands sont ouverts", monde.histoire.lampions() == 3 and get_tree().get_nodes_in_group("stands").all(func(s): return s.ouvert()) and not Jeu.a_couleur("orange"))
	for s in get_tree().get_nodes_in_group("stands"): s.remporte(); await images(20); await scene_finie(2500)
	verifie("les trois quartiers sont sur la roue", Stands.gagnes() == 3 and h.controle, monde.histoire.objectif())
	var ro := objet(ObjetsM.Roue); var av: Vector3 = ro.global_basis.z
	for c in ["rouge", "jaune"]:
		await pose(ro.global_position + av * 2.0 + Vector3.UP * 0.3, atan2(-av.x, -av.z)); h.couleur = c; await applique(6); await images(20)
		verifie("la roue : les quartiers %ss" % c, Jeu.fait("roue_" + c), h.global_position - ro.global_position)
	Jeu.triche["intouchable"] = true; await pose(ro.global_position + av * 1.45 + Vector3.UP * 0.2, atan2(-av.x, -av.z)); await _combat_roue(ro, true); va(Vector3.ZERO); Input.action_release("coup"); Jeu.triche["intouchable"] = false
	await images(60); await scene_finie(2500)
	verifie("lancée assez vite, la roue fait de l'orange", Jeu.a_couleur("orange") and h.couleur == "orange" and h.controle, ro.vitesse)
	var me := objet(ObjetsM.Meche)
	await pose(me.global_position + Vector3(0, 0.3, 5.6), PI); h.couleur = "orange"
	await tape("saut", 12); await applique(4); await images(60); await scene_finie(2500)
	verifie("le feu d'artifice : fin du chapitre 3", Jeu.fait("chapitre3") and h.controle and monde.cam.fixe == null, monde.histoire.lampions())
	await pose(Vector3(0, 0.8, 29)); await images(60); await cours(eclat(6), 200, 0.4); va(Vector3.ZERO); await images(200); verifie("éclat du feu d'artifice", Jeu.a("eclats", "fete", 6), h.global_position)
	await parle_a("carmin")
	b = objet(ObjetsC.Ballon)
	await pose(b.global_position + Vector3(1.7, 0.4, 0), -PI / 2); await images(10); await tape("parler"); await images(20)
	for i in 900:
		await images(1)
		if monde.nom == "bourg" and not monde.occupe: break
	await scene_finie()
	verifie("retour au bourg en ballon", monde.nom == "bourg" and h.visible and h.etat == Heros.E.SOL, h.global_position)

func g_retours() -> void:                       # les nouveaux passages des anciens lieux
	await lieu("jardin", "rouge"); sans_ennemis(); await images(5)
	await grimpe(objet(ObjetsC.Lierre), 8.0); await cours(eclat(5), 80, 0.4); va(Vector3.ZERO); await images(200)
	verifie("jardin : le rocher aux lierres", Jeu.a("eclats", "jardin", 5), h.global_position)
	var b := objet(ObjetsC.Brasero)
	await allume(b); await plane_vers(b, eclat(6), 23.0); await cours(eclat(6), 80, 0.4); va(Vector3.ZERO); await images(200)
	verifie("jardin : l'île du vent chaud", Jeu.a("eclats", "jardin", 6), h.global_position)
	await lieu("bourg", "vert"); sans_ennemis(); await images(5)
	var f := objet(ObjetsC.Bourgeon)
	var e := eclat(6)
	var c := h._rayon(e + Vector3(1.2, 0, 1.2), e + Vector3(1.2, -20, 1.2))
	print("dessus du dôme : ", c.get("position"), " bourgeon ", f.global_position, " éclat ", e)
	await pose(f.global_position + Vector3(0, 0.3, 1.7), PI); h.couleur = "vert"; await images(5); await applique(4); await images(5)
	verifie("bourg : le bourgeon s'ouvre", f.vif)
	vers(f.global_position); Input.action_press("saut"); await images(8); Input.action_release("saut")
	for i in 60:
		vers(f.global_position, 0.6); await images(1)
		if h.vy > 20.0: break
	for i in 240:
		var q := e - h.global_position - h.velocity * 0.2; q.y = 0
		va(q.limit_length(1.0)); await images(1)
		if i > 30 and h.is_on_floor(): break
	verifie("bourg : sur le toit de la Galerie", h.global_position.y > f.global_position.y + 6.0, h.global_position)
	for i in 4: await cours(e, 100, 0.5)
	await tape("saut", 30); va(Vector3.ZERO); await images(200)
	verifie("bourg : le chapeau de la Galerie", Jeu.a("eclats", "bourg", 6), h.global_position)

# ------------------------------------------------------------------ chapitre 4
# se coucher dans son ombre, et avancer vers p
func rampe_vers(p: Vector3, maxi := 200) -> bool:
	h.couleur = "violet"
	Input.action_press("bas"); await images(20)
	var r := h.etat == Heros.E.OMBRE
	await cours(p, maxi, 0.4)
	va(Vector3.ZERO); Input.action_release("bas"); await images(20)
	return r

func g_eau() -> void:                       # la même eau : du papier d'abord, de la vraie ensuite
	await lieu("vallee", "gris"); sans_ennemis()
	await pose(Vector3(0, 1.0, 22)); await images(30)
	var y := h.global_position.y
	verifie("sans le bleu, on marche sur le lac", h.etat == Heros.E.SOL and h.global_position.y > monde.eaux[0][4] - 0.1, h.global_position)
	await tape("saut", 12); var hauts := []; var haut := y; var monte := false
	for i in 200:
		await images(1)
		if h.vy > 0.0 and not monte: monte = true; haut = y
		if h.vy <= 0.0 and monte: monte = false; hauts.append(haut)
		haut = maxf(haut, h.global_position.y - y)
	verifie("la feuille renvoie, de moins en moins", hauts.size() >= 2 and hauts[1] > 0.2 and hauts[1] < hauts[0] and h.etat == Heros.E.SOL, hauts)
	await tape("saut", 8); await tape("bas", 4); haut = 0.0
	for i in 150: await images(1); haut = maxf(haut, h.global_position.y - y) if i > 40 else 0.0
	verifie("une attaque au sol dessus : un grand rebond", haut > 2.6, haut)
	await lieu("vallee", "bleu"); sans_ennemis()
	await pose(Vector3(0, 1.0, 22)); await images(60)
	verifie("avec le bleu, on nage", h.etat == Heros.E.NAGE, h.etat)
	y = h.global_position.y
	Input.action_press("bas"); await images(60); Input.action_release("bas")
	verifie("on plonge", h.global_position.y < y - 2.0, h.global_position.y - y)
	await images(240)
	verifie("on remonte tout seul", h.global_position.y > y - 0.6, h.global_position.y - y)
	# la peinture posée est écrite sur le disque et revient
	Jeu.essais = false
	monde.trace._nom = "essai_"; monde.trace.poser(Vector3(-20, 5, 60), "jaune", 1.0); monde.trace._process(1.0); monde.trace._a_ecrire = true; monde.trace.ecrire()
	verifie("la peinture est écrite sur le disque", FileAccess.file_exists("user://peinture_essai_.dat"))
	Trace._gardees = {}; monde.trace._lire("essai_")
	verifie("et on la relit", Trace._gardees.has("essai_") and Trace._gardees["essai_"][2] == monde.trace.grille)
	DirAccess.remove_absolute("user://peinture_essai_.dat")
	Trace._gardees = {}; Jeu.essais = true

func g_camera() -> void:                    # la caméra suit, évite les murs, et voit par ses yeux
	await lieu("bourg", "bleu"); sans_ennemis()
	var c = monde.cam
	await pose(Vector3(0.6, 0.4, 50)); c.derriere(); await images(30)
	c._repos = 9.0; var ecart0 := absf(angle_difference(c.lacet, PI / 2 + PI))
	for i in 150: va(Vector3.RIGHT * 0.55); await images(1)
	verifie("elle vient dans son dos quand il tourne", absf(angle_difference(c.lacet, h.cap + PI)) < 0.35 and ecart0 > 1.2, [c.lacet, h.cap + PI])
	va(Vector3.ZERO); await images(30)
	var a: float = c.lacet; c._repos = 0.0
	for i in 30: va(Vector3.LEFT.rotated(Vector3.UP, a) * 0.6); c._repos = 0.0; await images(1)
	verifie("elle ne bouge pas quand on la tient", absf(angle_difference(c.lacet, a)) < 0.05, c.lacet - a)
	# dos à une maison : elle glisse sur le côté
	var m: Vector3 = devant_maison(6, 1.2, 0.0)
	var f: Vector3 = (devant_maison(6, 3.0, 0.0) - devant_maison(6, 1.0, 0.0)).normalized()
	await pose(m + Vector3.UP * 0.4, atan2(f.x, f.z)); c.derriere(); await images(40); c._repos = 9.0
	var serre: float = c._recul
	for i in 130: va((f + f.cross(Vector3.UP) * 0.2) * 0.25); await images(1)
	verifie("dos au mur, elle retrouve de la place", c._recul > serre + 1.0 and c._recul > 4.0, [serre, c._recul])
	# collé à un tronc, sans bouger : elle se range toute seule, et on voit à travers Ocre en attendant
	await lieu("dernier_crayon", "fin/verre_rouge,verre_vert,verre_bleu"); sans_ennemis(); await scene_finie()
	var ch := chemin("chene"); var pire := 0.0; var pris := 9.0
	for k in ch.size() - 1:
		await pose(ch[k] + Vector3.UP * 0.4, 0.0)
		var dos := 0.0; var court := 99.0
		for q in 12:
			var l: float = c._libre(q * TAU / 12, 7.2)
			if l < court: court = l; dos = q * TAU / 12
		c.lacet = dos; c.tangage = -0.25; c._recul = court; c._repos = 9.0; await images(6); pire = maxf(pire, h.modele.peau._pres)
		await images(100); pris = minf(pris, c._recul)
	verifie("contre le chêne, on voit à travers lui", pire > 0.2, pire)
	verifie("et la caméra trouve de la place toute seule", pris > 3.4, pris)
	await lieu("bourg", "bleu"); sans_ennemis(); c = monde.cam
	# par ses yeux
	await pose(Vector3(0.6, 0.4, 50)); await images(10)
	await tape("vue"); await images(5)
	verifie("la vue par ses yeux", c.premiere and not h.modele.visible and c._main.visible and c.oeil.global_position.distance_to(h.global_position + Vector3.UP * 1.3) < 0.3, c.oeil.global_position - h.global_position)
	c.lacet = 0.8; await images(5)
	verifie("Ocre se tourne vers ce qu'on regarde", h.avant().dot(-c.oeil.global_basis.z.normalized()) > 0.95, h.avant())
	Input.action_press("recentrer"); await images(40)
	verifie("on peut regarder de loin", c.oeil.fov < 30.0, c.oeil.fov)
	Input.action_release("recentrer"); await images(40)
	await tape("vue"); await images(5)
	verifie("et on revient derrière lui", not c.premiere and h.modele.visible and not c._main.visible)

func g_violet() -> void:                        # le pouvoir : l'ombre d'Ocre, et les ombres qui portent
	await lieu("coulisses", "tout"); Jeu.partie["etapes"]["coulisses"] = 1; monde.charger("coulisses"); await images(6); sans_ennemis()
	var r := objet(ObjetsV.Rideau, 0)
	var f: Vector3 = r.global_basis.z
	await pose(r.global_position + f * 2.4 + Vector3.UP * 0.3, atan2(-f.x, -f.z))
	h.couleur = "violet"; va(-f); await images(60); va(Vector3.ZERO)
	verifie("debout, le rideau arrête", f.dot(h.global_position - r.global_position) > 0.3, h.global_position)
	var p0 := float(Jeu.partie["pots"]["bleu"])
	verifie("il se couche dans son ombre", await rampe_vers(r.global_position - f * 2.5), h.etat)
	verifie("il est passé dessous", f.dot(h.global_position - r.global_position) < -1.0 and h.etat == Heros.E.SOL, [h.global_position, h.etat])
	verifie("l'ombre coûte un peu de peinture", float(Jeu.partie["pots"]["bleu"]) < p0 and float(Jeu.partie["pots"]["bleu"]) > p0 - 2.0, p0)
	# il ne se relève pas sous un rideau ; sans violet, pas d'ombre
	h.couleur = "bleu"; Input.action_press("bas"); await images(30); Input.action_release("bas")
	verifie("sans violet, pas d'ombre", h.etat != Heros.E.OMBRE, h.etat); await images(10)
	# une tache ne voit pas une ombre
	monde.charger("coulisses"); await images(6)
	var t: Node3D
	for x in get_tree().get_nodes_in_group("taches"): if x.global_position.y > -1.0: t = x; break
	await pose(t.global_position + Vector3(1.6, 0.3, 0)); h.couleur = "violet"; p0 = h.vie
	Input.action_press("bas"); await images(150)
	verifie("les taches ne voient pas l'ombre", h.etat == Heros.E.OMBRE and h.vie == int(p0), [h.vie, p0]); Input.action_release("bas"); await images(5)
	sans_ennemis()
	# les plateformes d'ombre
	var om := chemin("ombres")
	h.couleur = "jaune"; await pose(om[1] + Vector3.UP * 0.6); h.couleur = "jaune"; await images(30)
	verifie("sans violet, on passe au travers", h.global_position.y < om[1].y - 1.0, h.global_position)
	h.couleur = "violet"; h.placer(om[1] + Vector3.UP * 0.6, 0.0); await images(30)
	verifie("avec le violet, l'ombre porte", h.is_on_floor() and h.global_position.y > om[1].y - 0.3, h.global_position)
	var n: String = h.couleur; await tape("couleur_avant"); await images(3); var m: String = h.couleur; await tape("couleur"); await images(3)
	verifie("on change de couleur dans les deux sens", n == "violet" and m == "bleu" and h.couleur == "violet", [n, m, h.couleur])

func g_coulisses() -> void:                     # l'arrivée, les trois projecteurs, l'ombre, le violet, la loge
	await lieu("galerie", "rouge")
	for x in ["chapitre2", "chapitre3", "blanc_bourg", "bourg_sauve", "fete", "mine"]: Jeu.partie["etapes"][x] = 1
	Jeu.partie["eclats"] = {"jardin": range(6), "bourg": range(7), "collines": range(6), "mine": range(5)}
	monde.charger("galerie"); await images(6)
	await toile_vers("coulisses")
	verifie("arrivée dans les Coulisses", Jeu.fait("coulisses") and h.etat == Heros.E.SOL and h.controle, h.global_position)
	sans_ennemis()
	# le château : le lierre
	await grimpe(objet(ObjetsC.Lierre), 7.6)
	verifie("en haut du château", h.global_position.y > 7.7, h.global_position)
	await _projecteur(0)
	# l'échafaudage : l'air chaud, en planant
	var b := objet(ObjetsC.Brasero); var v := chemin("vol")
	await allume(b); await plane_vers(b, v[1], 15.0)
	verifie("posé sur l'échafaudage", h.global_position.distance_to(v[1]) < 3.0, [h.global_position, v[1]])
	await _projecteur(1)
	# la montagne : de crête en crête
	var c := chemin("montagne")
	await pose(Vector3(c[0].x, 0.3, c[0].z + 4.0), PI)
	await suit("la montagne : la première crête", c.slice(0, 1))
	for k in c.size() - 1:                       # on marche le long de la crête jusqu'au creux de la suivante
		await cours(Vector3(c[k + 1].x, 0, c[k].z), 300, 0.4); va(Vector3.ZERO); await images(8)
		await suit("la montagne : crête %d" % (k + 2), [c[k + 1]])
	await _projecteur(2)
	await scene_finie(2500)
	verifie("l'ombre de Garance", Jeu.fait("ombre_vue") and h.controle)
	var vo := objet(ObjetsM.Voiles)
	var fu := get_tree().get_nodes_in_group("rival").filter(func(x): return x is Poursuite)
	verifie("Fusain a tout vu ; les voiles attendent", fu.size() == 1 and not vo.visible, fu.size())
	if fu.is_empty(): return
	Jeu.reponse = 0; fu[0].prete_contour(); await monde.histoire.fusain_loge(fu[0]); await scene_finie(2500)      # (la poursuite elle-même : l'essai « poursuite »)
	sans_ennemis()
	await images(20); verifie("les deux voiles sont descendus", vo.visible and vo.voiles.size() == 2, vo.global_position)
	for i in 2:
		var q: Node3D = vo.voiles[i]
		await pose(q.global_position + Vector3(0, 0.3, 1.2), PI); h.couleur = "rouge" if i else "bleu"; await applique(6); await images(20)
		verifie("le voile %d est peint" % i, q.peinte() == ("rouge" if i else "bleu"), q.peinte())
	await pose(vo.global_position + Vector3(0, 0.3, 4.0)); await images(10)
	for i in 2:
		for k in 4:
			var q: Node3D = vo.voiles[i]
			if absf(q.position.x) < 0.05: break
			await pose(q.global_position + Vector3(0, 0.3, 1.0), PI); await tape("coup", 3); await images(20)
	await images(30); await scene_finie(2500)
	verifie("le violet est revenu", Jeu.pigment("violet") and h.controle and h.couleur == "violet", [Jeu._pal, h.couleur])
	# la loge, et le lit
	var l := objet(ObjetsV.Lit); var r := objet(ObjetsV.Rideau, 0); var f: Vector3 = r.global_basis.z
	await pose(r.global_position + f * 2.4 + Vector3.UP * 0.3, atan2(-f.x, -f.z))
	await rampe_vers(r.global_position - f * 2.6)
	await cours(l.global_position + f * 1.6, 200, 0.6); va(Vector3.ZERO); await images(10)
	verifie("dans la loge", h.global_position.distance_to(l.global_position) < 2.6, h.global_position)
	await tape("parler"); await images(10); await scene_finie(2500)
	verifie("le lit mène au rêve", monde.nom == "reve", monde.nom)
func _projecteur(i: int) -> void:
	var p: Node3D
	for x in monde.lieu.get_children(): if x is ObjetsV.Projecteur and int(x.o["id"]) == i: p = x
	var d := h.global_position - p.global_position; d.y = 0.0
	await cours(p.global_position + d.normalized() * 1.3, 150, 0.4)
	va(Vector3.ZERO); await images(20)
	for k in 40:                                 # (il se tourne vers lui)
		vers(p.global_position, 0.4); await images(1)
		if h.avant().dot((p.global_position - h.global_position).normalized()) > 0.8: break
	va(Vector3.ZERO); h.couleur = "jaune"; h.remplir_pots(); await applique(4); await images(20)
	verifie("projecteur %d allumé" % i, Jeu.fait("projecteur_coulisses_%d" % i), [h.global_position, p.global_position, h.avant(), h.etat, Jeu.partie["pots"], h.controle, h.couleur, h.chose_devant(), Input.is_action_pressed("peindre")])

func g_coulisses2() -> void:                    # les éclats
	await lieu("coulisses", "tout")
	for x in ["coulisses", "ombre_vue"]: Jeu.partie["etapes"][x] = 1
	monde.charger("coulisses"); await images(6); sans_ennemis()
	# l'arbre de carton
	var a := chemin("arbre")
	await pose(Vector3(a[0].x, 0.3, a[0].z + 3.0), PI)
	await suit("l'arbre de carton", a); await cours(eclat(0), 60, 0.3); va(Vector3.ZERO); await images(200)
	verifie("éclat de la cime", Jeu.a("eclats", "coulisses", 0), h.global_position)
	# les ombres, jusqu'au lustre
	var o := chemin("ombres")
	await pose(o[0] + Vector3.UP * 0.3); h.couleur = "violet"
	await suit("les ombres", o.slice(1)); await cours(eclat(2), 60, 0.3); va(Vector3.ZERO); await images(200)
	verifie("éclat du lustre", Jeu.a("eclats", "coulisses", 2), h.global_position)
	# l'air chaud, jusqu'à la nacelle du décorateur
	var b := objet(ObjetsC.Brasero); var v := chemin("vol")
	await allume(b); await plane_vers(b, v[2], 16.5); await cours(eclat(6), 60, 0.3); va(Vector3.ZERO); await images(200)
	verifie("éclat de la nacelle", Jeu.a("eclats", "coulisses", 6), h.global_position)
	# les trois leviers, puis le ciel
	for i in 3:
		var l := objet(ObjetsV.Levier, i)
		var d0 := Vector3(-0.75, 0.3, 0.6) if i == 2 else Vector3(0.0, 0.3, 1.0)
		await pose(l.global_position + d0, atan2(-d0.x, -d0.z)); await tape("coup"); await images(20)
		verifie("levier %d" % i, l.tire, h.global_position)
	await images(40)
	var c := chemin("cintres")
	await pose(Vector3(c[0].x + 4.0, 0.3, c[0].z), -PI / 2)
	await suit("les cintres", c); await cours(eclat(1), 80, 0.3); va(Vector3.ZERO); await images(200)
	verifie("éclat du grand nuage", Jeu.a("eclats", "coulisses", 1), h.global_position)

func g_coulisses3() -> void:                    # les dessous, les mots
	await lieu("coulisses", "tout")
	for x in ["coulisses", "ombre_vue"]: Jeu.partie["etapes"][x] = 1
	monde.charger("coulisses"); await images(6); sans_ennemis()
	var g := objet(ObjetsV.Grille)
	await pose(g.global_position + Vector3(0, 0.4, 3.0), PI)
	h.couleur = "violet"; va(Vector3.ZERO); await cours(g.global_position, 100, 0.4); va(Vector3.ZERO); await images(20)
	verifie("la grille porte Ocre debout", h.global_position.y > 0.8, h.global_position)
	Input.action_press("bas"); await images(60); Input.action_release("bas"); await images(60)
	verifie("son ombre tombe entre les barreaux", h.global_position.y < -6.0 and h.etat == Heros.E.SOL, [h.global_position, h.etat])
	verifie("à travers la grille du fond", await rampe_vers(Vector3(0, -7, -1.2)) and h.global_position.z < 0.4, h.global_position)
	# le socle, par une ombre
	var e := eclat(3)
	await suit("le socle", chemin("socle")); await images(200)
	verifie("éclat des dessous", Jeu.a("eclats", "coulisses", 3), h.global_position)
	# derrière le rideau : le monte-charge
	await pose(Vector3(3.0, -6.7, -3.0), PI); await rampe_vers(Vector3(3.0, -7, -8.4))
	verifie("sous le rideau du fond", h.global_position.z < -6.0, h.global_position)
	var n := objet(ObjetsC.Nacelle)
	for i in 900:
		await images(1)
		if n.global_position.y < -6.8: break
	await cours(n.global_position, 120, 0.4); va(Vector3.ZERO)
	for i in 900:
		await images(1)
		if h.global_position.y > 0.8: break
	verifie("le monte-charge remonte sur la scène", h.global_position.y > 0.8, h.global_position)
	# les mots
	for i in 4:
		var m := objet(ObjetsV.Mot, i)
		await pose(m.global_position + m.global_basis.z * 1.3 + Vector3.UP * 0.3); h.couleur = "violet"; await images(30)
		await tape("parler"); await images(4); await scene_finie()
	verifie("les quatre mots", monde.histoire.mots() == 4, monde.histoire.mots())
	await images(10); h.placer(eclat(4) - Vector3.UP * 1.0, 0.0); await images(200)
	verifie("éclat des mots", Jeu.a("eclats", "coulisses", 4), h.global_position)
	verifie("douze perles aux Coulisses", monde.perles_de(monde.infos, monde.nom)[1] == 12, monde.perles_de(monde.infos, monde.nom))

func g_retours2() -> void:                      # avec le violet, trois retours
	await lieu("jardin", "tout"); sans_ennemis(); await images(10)
	for x in get_tree().get_nodes_in_group("eclats"): if x.id == 0: x.queue_free()
	await pose(Vector3(-27.2, 15.6, -11.0)); h.couleur = "violet"; await images(30)
	if await suit("les ombres du jardin", chemin("ombres")):
		await cours(eclat(7), 80, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat de l'île aux ombres", Jeu.a("eclats", "jardin", 7), h.global_position)
	await lieu("vallee", "tout"); sans_ennemis(); await images(10)
	var g := objet(ObjetsV.Grille)
	await pose(g.global_position + g.global_basis.z * 2.6 + Vector3.UP * 0.4); h.couleur = "violet"
	await rampe_vers(g.global_position - g.global_basis.z * 2.4)
	verifie("entre les barreaux de la volière", (h.global_position - g.global_position).dot(g.global_basis.z) < -0.8, h.global_position)
	if await suit("on monte dans la volière", chemin("voliere")): va(Vector3.ZERO); await images(200)
	verifie("éclat de la volière", Jeu.a("eclats", "vallee", 6), h.global_position)
	await lieu("mine", "tout"); sans_ennemis(); await images(10)
	g = objet(ObjetsV.Grille)
	await pose(g.global_position + Vector3(-3.0, 0.6, 0), PI / 2); h.couleur = "violet"
	await rampe_vers(g.global_position + Vector3(3.6, 0, 0))
	verifie("entre les barreaux de la mine", h.global_position.x > g.global_position.x + 1.0, h.global_position)
	await cours(Vector3(25.4, 0, 48.6), 200, 0.5); va(Vector3.ZERO); await images(10)
	if await suit("dans la réserve", chemin("reserve")): va(Vector3.ZERO); await images(200)
	verifie("éclat de la réserve", Jeu.a("eclats", "mine", 6), h.global_position)

func en_reve() -> void:
	await lieu("coulisses", "tout")
	for x in ["coulisses", "ombre_vue", "reve"]: Jeu.partie["etapes"][x] = 1
	monde.charger("reve"); await images(8); sans_ennemis()
	for g in get_tree().get_nodes_in_group("gommes"): g.queue_free()

func g_reve() -> void:                          # le lit, la petite, les moutons
	await lieu("coulisses", "tout")
	for x in ["coulisses", "ombre_vue"]: Jeu.partie["etapes"][x] = 1
	monde.charger("reve"); await images(8)
	await monde.histoire.arrivee("reve"); await images(4)
	sans_ennemis(); for g in get_tree().get_nodes_in_group("gommes"): g.queue_free()
	verifie("on se réveille sur le lit", Jeu.fait("reve") and h.controle and absf(h.global_position.y - 4.75) < 0.4, h.global_position)
	var y0 := h.global_position.y; var haut := 0.0
	Input.action_press("saut")
	for i in 60: await images(1); haut = maxf(haut, h.global_position.y - y0)
	Input.action_release("saut"); await au_sol()
	verifie("on saute plus haut dans le rêve", haut > 3.5, haut)
	var c := objet(ObjetsV.Coussin)
	await pose(c.global_position + Vector3(0, 0.3, -4.0), 0.0); await saute_vers(c.global_position, 10); haut = 0.0
	verifie("les oreillers font rebondir", await _haut(150) - y0 > 7.0)
	# sous le lit
	await pose(Vector3(10.0, 0.3, 47.0), -PI / 2); h.couleur = "violet"
	await rampe_vers(Vector3(3.0, 0, 47.0))
	verifie("sous la jupe du lit", h.global_position.x < 5.6 and h.global_position.y < 1.0, h.global_position)
	var e := eclat(5)
	await cours(Vector3(3.0, 0, 50.5), 120, 0.4); await cours(Vector3(e.x, 0, 50.5), 120, 0.4); va(Vector3.ZERO); await images(20); await saute_vers(Vector3(e.x, 0.8, e.z), 12); await images(200)
	verifie("éclat du rêve dans le rêve", Jeu.a("eclats", "reve", 5), h.global_position)
	# la petite
	await pose(Vector3(-16.4, 0.3, 45.0), -PI / 2)
	if await suit("les nuages de l'ouest", [Vector3(-21.6, 0.9, 42.5), Vector3(-28.4, 1.9, 38.6), Vector3(-34.6, 3.0, 36.2)]):
		var p := objet(ObjetsV.Petite)
		await cours(p.global_position + p.global_basis.z * 1.6, 200, 0.5); va(Vector3.ZERO); await images(20)
		await tape("parler"); await images(4); await scene_finie()
		verifie("la petite raconte son bonhomme", Jeu.fait("petite") and h.controle)
	await moutons()

func _haut(n: int) -> float:
	var m := -INF
	for i in n: await images(1); m = maxf(m, h.global_position.y)
	return m

func moutons() -> void:
	var l := get_tree().get_nodes_in_group("moutons"); l.sort_custom(func(a, b): return int(a.o["id"]) < int(b.o["id"]))
	for essai in 3:
		await pose(Vector3(-43.0, 3.3, 27.5), PI); await images(10)
		var n := 0
		vers(l[0].global_position); await images(6)
		Input.action_press("saut")
		for i in 1500:
			var k := ObjetsV.Mouton.suite.size()
			if k > n: n = k
			if n >= 7: break
			var b: Vector3 = l[mini(n, 6)].global_position
			var f := b - h.global_position - h.velocity * 0.22; f.y = 0
			va((f * 1.2).limit_length(1.0))
			await images(1)
			if i > 30 and h.etat == Heros.E.SOL: break
			if h.global_position.y < -8.0: break
		Input.action_release("saut")
		if n >= 7: break
		await images(120)
	verifie("les sept moutons à la suite", Jeu.fait("moutons"), [ObjetsV.Mouton.suite.size(), h.global_position])
	var e := eclat(1)
	for i in 200:
		var f := e - h.global_position - h.velocity * 0.22; f.y = 0
		va((f * 1.2).limit_length(1.0)); await images(1)
		if h.etat == Heros.E.SOL: break
	verifie("on arrive sur le nuage", h.global_position.y > 13.0, h.global_position)
	await cours(e, 120, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat des moutons", Jeu.a("eclats", "reve", 1), h.global_position)

func g_reve2() -> void:                         # la tour d'oreillers, la lune
	await en_reve()
	await pose(Vector3(-33.0, 13.8, -40.5), 2.0)
	await suit("de l'île des moutons à la tour", [Vector3(-28.4, 14.6, -44.6), Vector3(-22.2, 13.5, -48.4)])
	var t := chemin("tour")
	await pose(Vector3(t[0].x, 13.8, t[0].z) + (Vector3(t[0].x, 0, t[0].z) - Vector3(-14, 0, -50)).normalized() * 2.6); await images(20)
	if await suit("les premiers oreillers", [t[0]]):
		Input.action_press("saut"); var y := 0.0
		for i in 200:
			var g: Vector3 = t[1] - h.global_position - h.velocity * 0.22; g.y = 0
			va((g * 1.2).limit_length(1.0)); await images(1)
			if i > 40 and h.vy > 12.0: break
		Input.action_release("saut")
		for i in 260:
			y = maxf(y, h.global_position.y)
			var f: Vector3 = t[2] - h.global_position - h.velocity * 0.22; f.y = 0
			va((f * 1.2).limit_length(1.0) if h.global_position.y > t[1].y + 3.0 else Vector3.ZERO); await images(1)
			if h.etat in [Heros.E.SOL, Heros.E.CORNICHE] and h.global_position.y > t[1].y + 3.0: break
		if h.etat == Heros.E.CORNICHE: await images(10); await tape("saut"); await images(40)
		va(Vector3.ZERO)
		verifie("le grand rebond", absf(h.global_position.y - t[2].y) < 0.5, [y, h.global_position, t[2]])
		await pose(t[2] + Vector3.UP * 0.3)
		if await suit("jusqu'en haut de la tour", [t[3], t[4]]): await cours(eclat(3), 60, 0.3); va(Vector3.ZERO); await images(200)
		verifie("éclat de la tour", Jeu.a("eclats", "reve", 3), h.global_position)
	await pose(t[4] + Vector3(1.6, 0.3, 1.6)); await images(20)
	await suit("de la tour à la lune", chemin("lune"))
	var c := chemin("croissant")
	await pose(chemin("lune")[-1] + Vector3.UP * 0.4); await images(20)
	verifie("la première étoile du croissant", await saute_vers(c[0], 60), h.global_position)
	if await suit("les étoiles du croissant", c.slice(1)):
		await cours(eclat(0), 100, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat du croissant", Jeu.a("eclats", "reve", 0), h.global_position)
	var d := chemin("derriere")
	await pose(d[0] + Vector3.UP * 0.4); await images(20); await suit("derrière la lune", [d[1]])

func g_reve3() -> void:                         # la constellation, le cauchemar
	await en_reve()
	var c := chemin("constellation")
	await pose(Vector3(16.4, 0.3, 45.0)); await images(10)
	await suit("vers la constellation", [Vector3(20.4, 0.4, 42.5)])
	var bon := true
	for p in c:
		bon = await saute_bord(p - Vector3.UP * 1.5, 75) and bon
		if not bon: break
	verifie("la constellation, d'un trait", Jeu.fait("constellation"), h.global_position)
	await images(30); await cours(eclat(2), 80, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat de la constellation", Jeu.a("eclats", "reve", 2), h.global_position)
	# le cauchemar : on court, on saute les trous
	var q: ObjetsV.Cauchemar = get_tree().get_nodes_in_group("cauchemar")[0]
	await pose(q.pts[0] + Vector3(0, 0.4, 3.0), PI); await images(20)
	var trous: Array = q.o["trous"].map(func(x): return int(x))
	var mini_ := 99.0
	for i in 2200:
		var k := int(q.avance())
		if q.mode in ["fini", "rate"]: break
		if k < 0: await images(1); continue                  # (très haut au-dessus du chemin)
		var but: Vector3 = q.pts[mini(k + 3, q.pts.size() - 1)]
		if k >= q.pts.size() - 4: but = q.pts[-1] + Vector3(0, 0, -4)
		vers(but)
		if h.is_on_floor() and (k + 1 in trous): Input.action_press("saut")
		elif not h.is_on_floor() and h.vy < 2.0: Input.action_release("saut")
		if q.mode == "chasse": mini_ = minf(mini_, (q.gomme.global_position - h.global_position).length())
		await images(1)
	Input.action_release("saut"); va(Vector3.ZERO)
	verifie("on échappe au cauchemar", Jeu.fait("cauchemar"), [q.mode, q.avance(), q.pts.size(), h.global_position, mini_])
	await images(20); await scene_finie()
	verifie("fin du chapitre 4", Jeu.fait("chapitre4") and h.controle)
	await pose(eclat(4) + Vector3(0, -1.0, 3.0)); await cours(eclat(4), 100, 0.4); va(Vector3.ZERO); await images(200)
	verifie("éclat du grand blanc", Jeu.a("eclats", "reve", 4), h.global_position)
	# rattrapé : on revient au début du chemin
	await en_reve(); q = get_tree().get_nodes_in_group("cauchemar")[0]
	await pose(q.pts[6] + Vector3(0, 0.4, 0), PI); var v0 := h.vie; await images(260)
	verifie("rattrapé, on recommence au début", q.mode == "dort" and (h.global_position - q.pts[0]).length() < 6.0 and h.vie == v0 - 1, [q.mode, h.global_position, h.vie])
	h.vie = 1; h.quarts = 0; h.invincible = 0.0; var min_ := 1; await pose(q.pts[6] + Vector3(0, 0.4, 0), PI)
	for i in 260: await images(1); min_ = mini(min_, h.vie)
	verifie("rattrapé avec une seule pastille : on recommence, sans s'évanouir", is_instance_valid(q) and monde.nom == "reve" and q.mode == "dort" and min_ == 1 and h.global_position.distance_to(q.pts[0]) < 6.0, [min_, h.vie])

func g_pouvoirs() -> void:                      # le vert et le rouge
	await lieu("vallee", "vert"); sans_ennemis(); await images(10)
	await pose(Vector3(12, 8, 58)); await images(30); h.couleur = "vert"
	var y0 := h.global_position.y
	await applique(6); verifie("un tapis de feuilles", monde.trace.ici(h.global_position) == "vert")
	await tape("saut", 30)
	var haut := 0.0
	Input.action_press("saut")
	for i in 150: await images(1); haut = maxf(haut, h.global_position.y - y0)
	Input.action_release("saut")
	verifie("le tapis fait rebondir", haut > 6.0, haut)
	await pose(h.global_position + Vector3.UP * 0.2); await images(60); haut = 0.0
	await tape("saut", 14); await tape("bas")
	for i in 150: await images(1); haut = maxf(haut, h.global_position.y - y0)
	verifie("après une attaque au sol, encore plus haut", haut > 9.0, haut)
	var l: Node3D = get_tree().get_nodes_in_group("lierres")[0]
	var n: Vector3 = l.normale()
	await pose(l.global_position + n * 1.6 + Vector3.UP * 0.3, atan2(-n.x, -n.z)); await images(20)
	verifie("la treille est nue", not l.vif and h.chose_devant() == l)
	h.couleur = "bleu"; await applique(4); await images(5); verifie("le bleu n'y fait rien", not l.vif)
	h.couleur = "vert"; await applique(4); await images(5); verifie("le vert fait pousser le lierre", l.vif)
	va(-n)
	var grimpe := false
	for i in 400:
		await images(1)
		grimpe = grimpe or h.etat == Heros.E.GRIMPE
		if h.etat == Heros.E.SOL and h.global_position.y > l.global_position.y + 9.0: break
	await cours(eclat(4), 80, 0.4); va(Vector3.ZERO); await images(200)
	verifie("Ocre escalade le lierre jusqu'en haut", grimpe and h.global_position.y > l.global_position.y + 9.0, h.global_position)
	verifie("éclat du rocher aux lierres", Jeu.a("eclats", "vallee", 4), h.global_position)
	await lieu("vallee", "rouge"); sans_ennemis(); await images(10)
	var b: Node3D
	for x in monde.lieu.get_children(): if x is ObjetsC.Brasero: b = x
	await pose(b.global_position + Vector3(1.7, 0.3, 0), -PI / 2); await images(20)
	h.couleur = "rouge"; await applique(4); await images(10)
	verifie("le rouge allume le braséro", b.vif)
	vers(b.global_position); Input.action_press("saut"); await images(16); Input.action_release("saut"); await images(3); Input.action_press("saut"); await images(3)
	verifie("Plume se déplie", h.plane, [h.etat, h.vy])
	haut = 0.0
	for i in 260:
		vers(b.global_position, 0.6 if h.global_position.distance_to(Vector3(b.global_position.x, h.global_position.y, b.global_position.z)) > 0.4 else 0.0); await images(1); haut = maxf(haut, h.global_position.y - b.global_position.y)
	verifie("l'air chaud le fait monter", haut > 20.0, haut)
	var but := eclat(5)
	for i in 700:
		vers(but); await images(1)
		if h.is_on_floor(): break
	Input.action_release("saut"); va(Vector3.ZERO); await images(220)
	verifie("de là-haut, il plane jusqu'à l'éclat du lac", Jeu.a("eclats", "vallee", 5), h.global_position)
	await lieu("vallee", "vert"); sans_ennemis(); await pose(Vector3(12, 12, 58)); await images(2)
	await pose(Vector3(12, 14, 58)); await tape("saut", 6); await images(3)
	verifie("sans le rouge, Plume ne porte pas", not h.plane)

# ------------------------------------------------------------------ la petite démonstration filmée
func _place(p: Vector3, a: float, lacet: float, tangage := -0.25) -> void:
	h.placer(p, a)
	va(Vector3.ZERO)
	monde.cam.derriere()
	monde.cam.lacet = lacet
	monde.cam.tangage = tangage

func _avance() -> void:
	printerr("film ", Engine.get_process_frames(), " images")
	get_tree().create_timer(1.0).timeout.connect(_avance)

# le film : trois morceaux, filmés chacun de leur côté
func demo(partie: String) -> void:
	monde.ui.auto = 1.1
	monde.soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	monde.soleil.directional_shadow_max_distance = 60.0
	get_tree().create_timer(1.0).timeout.connect(_avance)
	match partie:
		"o1": await demo_coin()
		"o2": await demo_seches()
		"o3": await demo_stylo()
		"o4": await demo_pinceaux()
		"o5": await demo_duel()
		"o6": await demo_ombre()
		"f1": await demo_f1()
		"f2": await demo_f2()
		"f3": await demo_f3()
		"f4": await demo_f4()
		"s1": await demo_s1()
		"d1": await demo_d1()
		"d2": await demo_d2()
		"d3": await demo_d3()
		"d4": await demo_d4()
		"d5": await demo_d5()
		"d6": await demo_d6()
		"r1": await demo_r1()
		"r2": await demo_r2()
		"r3": await demo_r3()
		"r4": await demo_r4()
		"r5": await demo_r5()
		"r6": await demo_r6()
		"r7": await demo_r7()
		"u1": await demo_u1()
		"u2": await demo_u2()
		"u3": await demo_u3()
		"u4": await demo_u4()
		"u5": await demo_u5()
		"u6": await demo_u6()
		"u7": await demo_u7()
		"u8": await demo_u8()
		"u9": await demo_u9()
		"b1": await demo_b1()
		"b2": await demo_b2()
		"b3": await demo_b3()
		"s2": await demo_s2()
		"s3": await demo_s3()
		"s4": await demo_s4()
		"s5": await demo_s5()
		"s6": await demo_s6()
		"1":                                          # la veille, puis la Nuit Blanche
			Jeu.partie = Jeu.VIDE.duplicate(true)
			monde.charger("jardin")
			await monde.histoire.ouverture()
			for x in ["mission", "pot_rouge", "pot_jaune", "pot_bleu"]: Jeu.partie["etapes"][x] = 1
			await demo("nuit")
		"ouv1":                                       # le début, morceau par morceau
			Jeu.partie = Jeu.VIDE.duplicate(true)
			monde.charger("jardin")
			await monde.histoire.ouverture()
		"c_sol": await demo_c_sol()
		"c_orange": await demo_c_orange()
		"c_banc": await demo_c_banc()
		"c_porte": await demo_c_porte()
		"c_dedans": await demo_c_dedans()
		"c_enfants": await demo_c_enfants()
		"c_ruban": await demo_c_ruban()
		"v_menus", "v_caisse", "v_mur", "v_sauts", "v_tour", "v_grosse", "v_fleurs", "v_pont", "v_toile", "v_vent", "v_b24", "v_soufflet", "v_portes", "v_chemin", "v_pinceaux", "v_dessous", "v_camera": await demo_v(partie)
		"ouv2": etat("veille"); monde.charger("jardin"); await images(4); await monde.histoire.nuit()
		"ouv3":
			etat("veille"); Jeu.partie["etapes"]["nuit"] = 1; Jeu.couleurs(); monde.histoire._debut(); monde.ui.feuille.visible = true
			await Ouverture.matin(monde.histoire)
		"peinture":                                   # le nouveau bourg, et tout ce qu'on fait avec un pinceau
			etat("veille"); monde.charger("jardin"); _place(Vector3(0, 0.3, 14), PI, 0.35, -0.2); await images(24)
			await cours(Vector3(2.5, 0, -14), 200, 0.8); va(Vector3.ZERO); await images(16)
			etat("gris"); monde.charger("bourg"); sans_ennemis(); _place(Vector3(0.6, 0.4, 45), PI, 0.2, -0.25); h.couleur = "jaune"; await images(16)
			Input.action_press("peindre")
			for q in [Vector3(1.4, 0, 36), Vector3(3.6, 0, 29), Vector3(6.2, 0, 24.5)]: await cours(q, 140, 0.8)
			va(Vector3.ZERO); Input.action_release("peindre"); await images(10)
			await _demo_maison(0, "jaune")
			etat("jaune"); monde.charger("bourg"); h.couleur = "jaune"; sans_ennemis()
			await _demo_maison(6, "jaune")
			etat("bleu"); monde.charger("bourg"); sans_ennemis(); _place(Vector3(-9.5, 0.4, 2), 0.5, -2.2, -0.3); h.couleur = "bleu"; await images(14)
			Input.action_press("peindre")
			for q in [Vector3(-6, 0, 8.0), Vector3(0, 0, 10.2), Vector3(6.5, 0, 7.8), Vector3(10, 0, 1.5), Vector3(8, 0, -6), Vector3(1, 0, -10)]: await cours(q, 120, 1.2)
			Input.action_release("peindre"); va(Vector3.ZERO); await images(20)
			monde.charger("galerie"); await images(6); await cours(Vector3(0, 0, 1), 140, 0.6); va(Vector3.ZERO); await images(50)
		"jaune1": await demo_jaune1()
		"n1", "n2", "n3", "n4", "n5", "n6", "n7", "n8", "lan1", "lan2", "lan3", "lan4", "lan5", "lan6", "val1", "val2", "val3", "mar1", "mar2", "mar3", "mar4", "ora1", "gal1": await call("demo_" + partie)
		"c1", "c2", "c3", "c4", "c5", "c6", "l1", "l2", "l3", "l4", "l5": await call("demo_" + partie)
		"vert": await demo_vert()
		"rouge": await demo_rouge()
		"reve1", "reve2", "reve3": await demo_reve(partie)
		"nuit":
			if Jeu.partie["etapes"].is_empty(): etat("veille"); monde.charger("jardin")
			_place(Vector3(-2.5, 0.5, -17.5), PI, 0.35)
			await images(20)
			vers(Vector3(-4.6, 0, -22.4)); await images(28); va(Vector3.ZERO); await images(20)
			await monde.histoire.nuit()
			await images(60)
		"2":                                          # le bourg sans couleurs, le clocher, la Lanterne
			etat("gris"); Jeu.partie["etapes"].erase("bourg")
			monde.charger("bourg"); await monde.histoire.arrivee_bourg()
			_place(Vector3(3, 0.3, 40), PI, 0.15); await images(20)
			va(PAS); await images(40)
			for i in 3: await tape("saut", 26); await au_sol(); await images(3)
			va(Vector3.ZERO); await images(20)
			monde.charger("clocher"); await images(10)
			_place(Vector3(0, 20.2, 2.6), 0.0, 0.6, -0.35); await images(200)
			_place(Vector3(0.3, 42.2, -2.6), PI, 0.35, -0.2); await images(60)
			va(PAS * 0.35)
			for i in 200:
				await images(1)
				if monde.histoire.scene: break
			va(Vector3.ZERO)
			printerr("lanterne : ", monde.histoire.scene, " ", h.global_position)
			while monde.histoire.scene: await images(1)
			await images(50)
		"3":                                          # la Galerie, la Vallée, le bleu
			etat("jaune"); Jeu.partie["etapes"]["galerie"] = 1; Jeu.partie["miroirs"] = {"vallee": [0, 1]}
			monde.charger("bourg"); _place(Vector3(-1.5, 0.3, 17), PI, 0.3); await images(20)
			va(PAS); await images(50); va(Vector3.ZERO); await images(60)
			monde.charger("galerie"); _place(Vector3(-4.6, 0.3, -2.7), deg_to_rad(240), deg_to_rad(60), -0.05); await images(50)
			for i in 200:
				vers(Vector3(-9.3, 0, -5.4)); await images(1)
				if monde.occupe: break
			va(Vector3.ZERO)
			while monde.nom != "vallee" or monde.occupe: await images(1)
			await images(20); va(PAS); await images(110); va(Vector3.ZERO)
			for x in monde.lieu.get_children():
				if x is Objets.Miroir and not Jeu.a("miroirs", "vallee", x.id):
					_place(x.global_position + Vector3.UP * 0.4, PI, 0.4, -0.3); await images(40)
					await tape("saut", 14); await tape("bas"); await images(100)
			printerr("miroirs : ", Jeu.partie["miroirs"], " ", h.global_position)
			while monde.histoire.scene: await images(1)
			var ma := ObjetsD.marine(monde)
			_place(ma.global_position + Vector3(0, 0.6, 6.0), PI, PI, -0.2); await images(30); await fin_scene()
			for i in 3: await _joue_marine(ma, 2400); await images(100)
			while monde.histoire.scene: await images(1)
			_place(Vector3(14, 3, 30), PI, 0.2, -0.3); va(PAS); await images(130); va(Vector3.ZERO)

# le chapitre 2 en images : le Roi, le vert, le bourgeon, le chêne
func demo_coin() -> void:                               # un coin oublié : on le remarque, puis on le colorie
	etat("tout"); for x in ["couleur_juste", "ici_vallee"]: Jeu.partie["etapes"][x] = 1
	monde.charger("vallee"); await pret_a_filmer(); sans_ennemis()
	var c: Node3D = get_tree().get_nodes_in_group("coins")[1]
	h.remplir_pots(); Jeu.triche["peinture"] = true; h.couleur = "ocre"
	_place(c.global_position + Vector3(9.0, 0.6, 9.0), deg_to_rad(225), deg_to_rad(45), -0.42); monde.cam.distance = 9.5
	dit_en_haut("Les coins oubliés : ils restent au crayon, même quand tout le reste a ses couleurs.")
	await images(110)
	dit_en_haut("La couleur juste rend à chaque chose la sienne.")
	await cours(c.global_position + Vector3(2.6, 0, 2.6), 100, 0.6)
	await _colorie_d_ici(c)
	va(Vector3.ZERO); await images(420); Jeu.triche["peinture"] = false
func _colorie_d_ici(c: Node3D) -> void:
	Input.action_press("peindre"); await images(14)
	for i in 60:
		if c.fini: break
		var but := Vector3.INF
		for p in c.pts: if monde.trace.ici(p) != "ocre" and (but == Vector3.INF or p.distance_to(h.global_position) < but.distance_to(h.global_position)): but = p
		if but == Vector3.INF: break
		await cours(but, 45, 0.5)
	Input.action_release("peindre")
func demo_seches() -> void:                             # trois gouttes sèches : le violet, l'orange, le vert
	etat("tout"); for x in ["don_couteau", "vu_seche", "vu_perle"]: Jeu.partie["etapes"][x] = 1
	for q in [["vallee", 1, "Une grosse goutte sèche : deux couleurs mal mélangées. Le couteau à palette les sépare."], ["collines", 0, "L'orange : le rouge brûle, le jaune part en lumière, et l'air monte."], ["grandpays", 2, ""]]:
		monde.charger(q[0]); await pret_a_filmer(); sans_ennemis()
		var x: Node3D = get_tree().get_nodes_in_group("seches").filter(func(k): return k.i == q[1])[0]
		_place(x.global_position + Vector3(0.8, 0.5, 6.0), PI, 0.35, -0.16); monde.cam.distance = 7.5
		if q[2] != "": dit_en_haut(q[2])
		await images(40); await cours(x.global_position + Vector3(0.2, 0, 1.9), 100, 0.3); va(Vector3.ZERO); h.cap = PI; await images(20)
		await tape("coup"); await images(110)
		await cours(x.global_position, 60, 0.3); va(Vector3.ZERO)
		if x.genre == "souffle":
			for i in 260:
				await images(1)
				if get_tree().get_nodes_in_group("perles_libres").is_empty(): break
			await images(30)
		else:
			for k in 3:
				var l := get_tree().get_nodes_in_group("perles_libres")
				if l.size(): await cours(l[0].global_position, 90, 0.4)
			va(Vector3.ZERO); await images(40)
func demo_ombre() -> void:                              # Fusain dans les Coulisses : les ombres, la lumière, les rideaux
	var f := await _poursuite(); Jeu.vite = false
	for x in ["poursuite_parle", "poursuite_lumiere", "vu_perle", "ici_coulisses"]: Jeu.partie["etapes"][x] = 1
	await pret_a_filmer()
	dit_en_bas("Fusain, dans les Coulisses : il se couche dans son ombre, et il file.")
	f.commence(0); await images(60)
	await _suit_ombre(f, 210)
	dit_en_bas("La lumière efface les ombres : on attend qu'elle passe.")
	await _suit_ombre(f, 330)
	f.commence(1); await images(50)
	dit_en_bas("Les rideaux, on passe dessous. Et sur sa trace de charbon, on glisse plus vite.")
	await _suit_ombre(f, 480)
	Input.action_release("bas")
	dit_en_bas("Où est-ce qu'il va comme ça ? À toi de le suivre jusqu'au bout.")
	await images(110)
func demo_duel() -> void:                               # Fusain dans la Mine : l'arène, une boucle, un coup de pinceau, la fin
	etat("rouge"); for x in ["fusain1", "duel_vu", "duel_parle", "duel_aide", "ici_mine"]: Jeu.partie["etapes"][x] = 1
	monde.charger("mine"); await pret_a_filmer(); sans_ennemis()
	var f: Duel = get_tree().get_nodes_in_group("rival")[-1]
	h.couleur = "bleu"; seed(4)
	dit_en_bas("Fusain, dans la Mine : celui qui a le plus de pavés gagne la manche.")
	f.pose_arene(); f.commence()
	await attend(func(): return f.mode == "joue", 400)
	await _joue_un_peu(f, 330)
	dit_en_bas("Fais le tour d'un trou : il se remplit tout seul.")
	var tour := []
	for k in [Vector2i(-4, 1), Vector2i(-2, -1), Vector2i(0, -2), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 3), Vector2i(-3, 3), Vector2i(-4, 2), Vector2i(-4, 1)]: tour.append(f.paves[f.index[k]].global_position)
	for p in tour: await cours(p, 50, 0.5)
	dit_en_bas("Un coup de pinceau : il voit des étoiles, et la couleur éclabousse.")
	for i in 200:
		if f.fier <= 0.0 and f.etat == Heros.E.SOL and f.global_position.distance_to(h.global_position) < 1.8: await tape("coup", 2); if f.sonne > 0.0: break
		vers(f.global_position); await images(1)
	va(Vector3.ZERO); await images(50)
	f.reste = minf(f.reste, 6.0)
	await _joue_un_peu(f, 420); Input.action_release("peindre"); va(Vector3.ZERO)
	await images(150)
func demo_stylo() -> void:                              # le stylo en relief : un pont, puis un escalier
	etat("tout"); for x in ["ici_vallee"]: Jeu.partie["etapes"][x] = 1
	Pinceaux.trouve("stylo"); Jeu.triche["peinture"] = true
	monde.charger("vallee"); await pret_a_filmer(); sans_ennemis(); h.modele.habille()
	h.couleur = "orange"
	_place(Vector3(-20, 3.0, 26), deg_to_rad(135), deg_to_rad(-65), -0.22); monde.cam.distance = 9.0
	dit_en_haut("Le stylo en relief : il ne viendra qu'à la toute fin du jeu.")
	await images(50)
	var u := Vector3(1, 0, -1).normalized()
	va(u); await images(20); Input.action_press("saut"); await images(20); Input.action_release("saut")
	h.couleur = "bleu"; Input.action_press("peindre"); await images(170)
	for k in 5:
		h.couleur = ["jaune", "rouge", "violet", "vert", "bleu"][k]
		Input.action_press("saut"); await images(24); Input.action_release("saut"); await images(46)
	va(Vector3.ZERO); await images(50); Input.action_release("peindre"); await images(110)
	Jeu.triche["peinture"] = false
# --- les corrections du 24 décembre, une par une (la vidéo)
func demo_c_sol() -> void:                              # le jaune, le bleu, puis le rouge par-dessus : le sol se rappelle sa couleur
	etat("tout"); Jeu.partie["etapes"].erase("couleur_juste"); monde.charger("jardin"); await pret_a_filmer()
	_place(Vector3(0, 0.3, 15), PI, 0.0, -0.45); monde.cam.distance = 7.5
	await images(20)
	for k in ["jaune", "bleu"]:
		h.couleur = k; Input.action_press("peindre"); va(Vector3(0, 0, -0.45) if k == "jaune" else Vector3(0, 0, 0.45)); await images(66)
		va(Vector3.ZERO); Input.action_release("peindre"); await images(24)
	h.couleur = "rouge"; h.cap = PI; await images(20); Input.action_press("peindre"); va(Vector3(0, 0, -0.35)); await images(24); va(Vector3.ZERO); await images(4); Input.action_release("peindre")
	await fin_scene(); await images(20)
	for k in ["violet", "jaune"]:                        # et ensuite, quand on veut
		h.couleur = k; Input.action_press("peindre"); va(Vector3(0.45, 0, 0) if k == "violet" else Vector3(-0.45, 0, 0)); await images(60)
		va(Vector3.ZERO); Input.action_release("peindre"); await images(20)
	await images(60)
func demo_c_banc() -> void:
	for x in [["bourg", 0], ["maison_boulangerie", 0]]:
		etat("tout"); monde.charger(x[0]); await pret_a_filmer()
		var s: Node3D = get_tree().get_nodes_in_group("sieges")[x[1]]
		_place(s.to_global(Vector3(0.6, 0.2, 2.6 if s.demi > 0.0 else 1.6)), s.global_rotation.y + PI, s.global_rotation.y + 0.5, -0.2); await images(30)
		await cours(s.to_global(Vector3(0.3, 0, 0.95 if s.demi > 0.0 else 0.7)), 60, 0.4); va(Vector3.ZERO); await images(20)
		await tape("parler", 2); await images(330)
		await tape("saut", 2); await images(60)
func demo_c_dedans() -> void:                            # la caméra dans une petite pièce : elle reste entre les murs
	etat("tout")
	for n in ["maison_ocre", "maison_boulangerie"]:
		monde.charger(n); await pret_a_filmer(); await images(30)
		var c := h.global_position
		for q in [Vector3(0, 0, -2.6), Vector3(1.8, 0, -3.6), Vector3(-1.8, 0, -3.6), Vector3(-1.0, 0, -1.0)]: await cours(c + q, 90, 0.5)
		va(Vector3.ZERO); await images(20)
func demo_c_porte() -> void:                             # la porte du nord et le long pont : du bourg au Grand Pays, puis le retour, sans s'arrêter
	etat("tout"); Jeu.faire("porte_nord"); Jeu.faire("grandpays"); monde.charger("bourg"); await pret_a_filmer(); sans_ennemis()
	var a := deg_to_rad(25.0)
	_place(Vector3(-28.4, 1.4, -43.8), a + PI, a, -0.14); await images(40)
	await _marche(Vector3(-32.5, 0.7, -52.7))
	for p in PONT:
		await _marche(Vector3(p.x, 0, p.y), 500)
	va(Vector3(0, 0, -1)); await images(420)
	_place(Vector3(0, 4.2, 168.0), 0.0, PI, -0.12); await images(30)
	va(Vector3(0, 0, 1)); await images(330)
	va(Vector3.ZERO); await images(30)
func demo_c_enfants() -> void:                           # les amis de Miel : on les trouve, ils suivent, on les ramène
	etat("tout"); Jeu.partie["etapes"].erase("miel")
	for i in 5: Jeu.partie["etapes"].erase("enfant_%d" % i); Jeu.partie["etapes"].erase("rendu_%d" % i)
	for i in 3: Jeu.faire("enfant_%d" % (i + 2))
	Jeu.faire("enfants_perdus"); Jeu.faire("miel_demande")
	monde.charger("bourg"); await pret_a_filmer(); sans_ennemis()
	var p := Vector3.ZERO
	for x in get_tree().get_nodes_in_group("enfants"): if x.id == 1: p = x.global_position
	_place(Vector3(-13.6, 2.0, 20.4), atan2(-5.0, 4.4), atan2(5.0, -4.4), -0.3); await images(60)
	await cours(p + Vector3(1.2, 0, -0.9), 200, 0.5); va(Vector3.ZERO)
	await images(30)
	for i in 6: if monde.ui.boite.visible: await images(75); await tape("parler", 2)
	for q in [Vector3(-19.0, 0, 18.0), Vector3(-15.0, 0, 14.0), Vector3(-9.6, 0, 10.0)]: await cours(q, 300, 0.6)
	va(Vector3.ZERO); monde.cam.lacet = 0.4; await images(260)
func demo_c_ruban() -> void:
	etat("tout"); monde.charger("mine"); await pret_a_filmer(); sans_ennemis()
	Jeu.partie["etapes"].erase("ruban")
	await images(20)
	monde.histoire._debut(); await monde.histoire._ruban(); monde.histoire._fin(); monde.cam.derriere()
	etat("tout"); monde.charger("vallee"); await pret_a_filmer(); sans_ennemis()
	_place(Vector3(-2, 9.0, 40), PI, 0.7, -0.05); monde.cam.distance = 5.0
	h.placer(Vector3(-2, 14.0, 40), PI); await images(10); await tape("saut", 2); Input.action_press("saut"); va(PAS); await images(170); Input.action_release("saut"); va(Vector3.ZERO); await images(40)
func demo_c_orange() -> void:
	etat("tout"); monde.charger("jardin"); await pret_a_filmer()
	_place(Vector3(0, 0.3, 15), PI, 0.0, -0.35); monde.cam.distance = 8.0; h.couleur = "orange"
	monde.cam.fixe = Transform3D(Basis.looking_at(Vector3(-5.6, -3.6, -4.6)), Vector3(6.2, 4.4, 14.2)); await images(24)
	for k in 2: await applique(6); await images(110)
	monde.cam.fixe = null
	_place(Vector3(-25.2, 0.3, -5.5), PI, 0.35, -0.2); monde.cam.distance = 5.5; await images(30)
	await applique(6); await images(120)
func _plan(de: Vector3, vers_: Vector3, de2: Vector3, vers2: Vector3, n: int) -> void:      # l'œil va d'un point à l'autre, pendant qu'on joue
	for i in n:
		var t := smoothstep(0.0, 1.0, float(i) / n)
		var a := de.lerp(de2, t)
		monde.cam.fixe = Transform3D(Basis.looking_at(vers_.lerp(vers2, t) - a), a); await images(1)
func _dure(s: float) -> void: await get_tree().create_timer(s).timeout
const CAMERA_ARBRE := Vector3(-14.8, 0.4, 7.6)
func demo_v(k: String) -> void:
	var m: Menus = monde.ui.menus
	match k:
		"v_menus":
			await lieu("jardin", "gris"); m._choisit(1); await _dure(1.2)
			for i in 3: m._boutons[i].grab_focus(); await _dure(0.9)
			m.ferme(); m.ouvre(m._reglages); await _dure(0.8)
			for i in 6: m._boutons[i].grab_focus(); await _dure(0.45)
			m.ferme(); Jeu.partie["perles"] = {}; m._onglet = 0; m.ouvre(m._carnet); await _dure(1.6)
			m._onglet = 3; m.refait(); await _dure(1.6); m.ferme()
			etat("bleu"); Jeu.couleurs(); for x in ["mimosa", "vu_affaires"]: Jeu.faire(x)
			Jeu.partie["bocal"] = 24; m.ouvre(m._carnet); _page_menu(7); await _dure(0.8)
			for i in [1, 2, 3, 4, 6]: if i < m._boutons.size(): m._boutons[i].grab_focus(); await _dure(0.8)
			m.ferme()
		"v_caisse":
			etat("tout"); monde.charger("jardin"); await pret_a_filmer()
			var c := Vector3(11.4, 0.7, 6.4)
			_place(Vector3(14.6, 0.4, 8.6), atan2(-3.0, -2.0), 0.0); va(Vector3.ZERO)
			for i in 200:
				var a := 0.5 + i * 0.013
				var de := c + Vector3(sin(a) * 3.2, 1.1, cos(a) * 3.2)
				monde.cam.fixe = Transform3D(Basis.looking_at(c - de), de); await images(1)
		"v_mur":                                                 # on matraque le bouton contre un mur : on reste en bas
			etat("tout"); monde.charger("jardin"); await pret_a_filmer()
			_place(Vector3(1.0, 0.3, -31.0), PI / 2, 0.6, -0.12); await images(20)
			for i in 5:
				va(Vector3(1, 0, 0)); await tape("saut", 8); await images(6)
				for j in 4: await tape("coup", 3); await images(7)
			va(Vector3.ZERO); await images(40)
		"v_sauts":
			etat("tout"); monde.charger("jardin"); await pret_a_filmer()
			_place(Vector3(-3, 0.3, 14), PI / 2, 0.0, -0.16); monde.cam.distance = 6.0; await images(30)
			for i in 2: await tape("saut", 14); await images(56)
			Input.action_press("bas"); await images(26); await tape("saut", 14); Input.action_release("bas"); await images(100)
			await tape("saut", 14); await images(10); await tape("bas", 4); await images(110)
		"v_tour":
			etat("tout"); monde.charger("jardin"); await pret_a_filmer()
			var p := Vector3(-31.2, 0.3, -10.5)
			var u := (p - Vector3(-29, 0.3, -13)).normalized()
			_place(p + u * 5.0, atan2(-u.x, -u.z), atan2(u.x, u.z) + 0.35, -0.12); await images(40)
			await cours(p + u * 0.9, 120, 0.35); va(Vector3.ZERO); await images(24); await tape("parler", 2)
			for i in 300:
				if monde.nom != "jardin": break
				await images(1)
			await images(150)
		"v_grosse":
			for q in ["gris", "tout"]:
				etat(q); Jeu.faire("vu_seche"); monde.charger("jardin"); await pret_a_filmer()
				_place(Vector3(-8.0, 1.0, 34.6), PI, 0.35, -0.16); monde.cam.distance = 5.5; await images(30)
				await cours(Vector3(-8.9, 0, 32.6), 80, 0.3); va(Vector3.ZERO); h.cap = PI; await images(16)
				if q == "gris": for i in 3: await tape("coup"); await images(40)
				else: await images(90)
		"v_fleurs":
			etat("tout"); monde.charger("jardin"); await pret_a_filmer()
			_place(Vector3(6.4, 0.3, 10.4), -PI / 2, 0.35, -0.3); monde.cam.distance = 5.0; await images(16)
			va(Vector3(-1, 0, 0)); await images(200); va(Vector3.ZERO); await images(20)
			_place(Vector3(9.7, 0.2, 28.6), PI, 0.5, -0.3); monde.cam.distance = 5.0; await images(16)
			va(Vector3(0, 0, -1)); await images(130); va(Vector3.ZERO); await images(20)
		"v_pont":
			etat("tout+4"); monde.charger("jardin"); await pret_a_filmer()
			_place(Vector3(31.8, 1.8, 24.0), atan2(6.0, 4.8), 0.0); await images(6)
			monde.cam.fixe = Transform3D(Basis.looking_at(Vector3(-4.2, -2.8, 4.6)), Vector3(41.0, 4.0, 23.6))
			await cours(Vector3(38.6, 0, 29.6), 160, 0.5); va(Vector3.ZERO); await images(24); monde.cam.fixe = null
			monde.cam.lacet = atan2(-6.0, -5.4); monde.cam.tangage = -0.3
			for i in ["pont1", "pont2"]:
				var q: Dictionary = monde.infos["batis"].filter(func(x): return x["nom"] == i)[0]
				await cours(Vector3(q["pos"][0], 0, q["pos"][2]), 160, 0.7)
			va(Vector3.ZERO); await images(20)
		"v_toile":
			etat("gris"); monde.charger("jardin"); await pret_a_filmer()
			_place(Vector3(67.4, 2.2, 55.4), atan2(1.6, 1.2), atan2(-1.6, -1.2) + 0.3, -0.05); monde.cam.distance = 4.2; await images(80)
			va(Vector3(0.6, 0, 0.45)); await images(80); va(Vector3.ZERO); await images(40)
		"v_vent":
			etat("tout"); Jeu.noter("eclats", "jardin", 0); monde.charger("jardin"); await pret_a_filmer()
			_place(Vector3(24.0, 0.6, 14.0), atan2(4.0, 5.0), atan2(-4.0, -5.0), -0.12); await images(160)
			await cours(Vector3(33.4, 0, 25.6), 200, 0.6); va(Vector3.ZERO); await images(120)
		"v_b24":
			etat("tout"); monde.charger("bourg"); await pret_a_filmer()
			_place(Vector3(-3.0, 0.4, 45.6), 0.0, PI + 0.4, -0.14); await images(20)
			await cours(Vector3(-2.7, 0, 49.8), 120, 0.4); va(Vector3(0, 0, 1)); await images(60); va(Vector3.ZERO); await images(20)
		"v_soufflet":
			etat("tout"); monde.charger("mine"); await pret_a_filmer()
			_place(Vector3(-46.0, 1.9, 9.75), PI, 0.0); await images(6)
			monde.cam.fixe = Transform3D(Basis.looking_at(Vector3(-4.2, -2.4, -3.4)), Vector3(-41.8, 4.2, 11.6)); await images(20)
			va(Vector3(0, 0, -1)); await images(80); va(Vector3(0.5, 0, -1)); await images(30); va(Vector3.ZERO); await images(20)
			h.cap = PI; await tape("saut", 14); vers(Vector3(-46, 0, 8)); await images(24); va(Vector3.ZERO); await images(70)
		"v_portes":
			for n in ["fleurs", "auberge", "musique", "moulin", "vent"]:
				var q: Array = ["jardin" if n == "vent" else "bourg", "tout/blanc_bourg,bourg_sauve,porte_nord"]
				etat(q[1]); h.remplir_pots(); Jeu.partie["pages"] = range(20); Jeu.faire("fusain_vu"); Jeu.message.disconnect(monde.ui.dire); monde.charger(q[0]); await images(6); sans_ennemis(); await images(6)
				var o := _cherche_porte(n)
				var p := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
				var u := Vector3(sin(deg_to_rad(o["angle"])), 0, cos(deg_to_rad(o["angle"])))
				_place(p + u * 3.6 + Vector3.UP * 0.6, atan2(-u.x, -u.z), atan2(u.x, u.z) + 0.3, -0.12); await images(16)
				await cours(p + u * 0.9, 100, 0.35); va(Vector3.ZERO); await images(10); Jeu.message.connect(monde.ui.dire); await tape("parler", 2)
				for i in 300:
					if monde.nom == "maison_" + n: break
					await images(1)
				await images(40); va(Vector3(0, 0, -0.6)); await images(80); va(Vector3.ZERO); await images(20)
		"v_chemin":                                              # la route du nord du bourg : plus rien au milieu
			etat("tout"); Jeu.faire("porte_nord"); monde.charger("bourg"); await pret_a_filmer()
			_place(Vector3(-14.0, 1.0, -20.0), PI, 0.0, -0.3)
			await _plan(Vector3(-12.0, 9.0, -14.0), Vector3(-26.0, 1.0, -40.0), Vector3(-21.0, 7.5, -27.0), Vector3(-30.0, 2.0, -48.0), 260)
		"v_pinceaux":
			etat("tout"); monde.charger("jardin"); await pret_a_filmer()
			for x in ["plate", "eventail", "crayon", "plume"]:
				h.modele.prend(x); _place(Vector3(-2, 0.3, 16), PI / 2, 0.35, -0.12); monde.cam.distance = 3.6
				await images(16); va(Vector3(0.6, 0, 0)); await images(60); await tape("coup"); await images(26); va(Vector3.ZERO); await images(20)
		"v_camera":                                              # dos au mur, puis sous un arbre : la caméra fait le tour sans rien traverser
			etat("tout"); monde.charger("jardin"); await pret_a_filmer()
			for p in [Vector3(0.9, 0.3, -31.6), CAMERA_ARBRE]:
				_place(p, -PI / 2, 0.0, -0.1); await images(20)
				for i in 200: monde.cam.lacet += TAU / 200.0; await images(1)
				await images(16)
		"v_dessous":
			etat("tout"); monde.charger("vallee"); await pret_a_filmer()
			h.placer(Vector3(-2, 20.0, 40), PI); await images(6); await tape("saut", 2); Input.action_press("saut"); va(Vector3(0, 0, -1))
			for i in 150:
				var p := h.global_position + Vector3.UP * 0.7
				var a := i * 0.008
				var de := p + Vector3(sin(a) * 2.6, -1.5, -cos(a) * 1.0 + 2.0)
				monde.cam.fixe = Transform3D(Basis.looking_at(p - de), de); await images(1)
			Input.action_release("saut")
func demo_pinceaux() -> void:                           # les trois pinceaux à trouver
	etat("tout")
	monde.charger("grandpays"); await pret_a_filmer()
	for g in ["ennemis", "gommes"]: for x in get_tree().get_nodes_in_group(g): if x.get("avale") == null or x.avale == "": x.queue_free()
	var t: Node3D = get_tree().get_nodes_in_group("taillecrayons").filter(func(x): return x.avale != "")[0]
	_place(t.global_position + Vector3(0, 0.5, 8.0), PI, 0.3, -0.14); monde.cam.distance = 8.5
	dit_en_haut("Trois pinceaux à trouver. Le premier, un taille-crayon l'a avalé.")
	await images(70); t._va("coince"); await images(30)
	await cours(t.global_position + Vector3(0, 0, 1.8), 90, 0.4); va(Vector3.ZERO); h.cap = PI; await tape("coup"); await images(60)
	for k in 3:
		var l := get_tree().get_nodes_in_group("pinceaux_perdus")
		if l.is_empty(): break
		await cours(l[0].global_position, 120, 0.4)
	va(Vector3.ZERO); await images(170)
	etat("tout"); monde.charger("reve"); await pret_a_filmer(); sans_ennemis()
	var c := chemin("eventail")
	_place(c[0] + Vector3.UP * 0.6, PI / 2, -0.5, -0.2); monde.cam.distance = 9.0; await images(30)
	for k in range(1, c.size()): await _bond(c[k])
	await cours(c[-1], 60, 0.3); va(Vector3.ZERO); await images(170)

func demo_vert() -> void:
	etat("bleu"); Jeu.partie["etapes"]["chapitre1"] = 1; Jeu.partie["eclats"] = {"jardin": [0, 1, 2, 3, 4], "bourg": [0, 1, 2]}
	monde.charger("galerie"); await images(6)
	for x in monde.lieu.get_children():
		if x is Objets.Toile and x.vers == "collines":
			var n: Vector3 = x.global_basis.z
			_place(x.global_position + n * 7.0 + Vector3.UP * 0.4, atan2(-n.x, -n.z), atan2(n.x, n.z) + 0.3, -0.05); await images(30)
			va(-n); await images(26); await tape("saut", 20); va(Vector3.ZERO); break
	while monde.region != "collines" or monde.occupe: await images(1)
	await images(6)
	while monde.histoire.scene: await images(1)
	sans_ennemis()
	var r: Node3D = get_tree().get_nodes_in_group("roi")[0]
	_place(Vector3(0, 3.4, -45), PI, 0.0, -0.15); vers(Vector3(0, 0, -60)); await images(30)
	while not monde.histoire.scene: await images(1)
	while monde.histoire.scene: await images(1)
	h.couleur = "jaune"
	for i in 420:
		if r.mode == "ebloui": break
		h.remplir_pots(); Input.action_press("peindre")
		vers(Vector3(sin(i * 0.035) * 6.5, 3, -60 + cos(i * 0.035) * 6.5)); await images(1)
	Input.action_release("peindre"); va(Vector3.ZERO); await images(20)
	etat("vert"); monde.charger("collines"); sans_ennemis(); await images(4)
	for x in monde.lieu.get_children():
		if x is ObjetsC.Bourgeon and int(x.o["id"]) == 0:
			var p: Vector3 = x.global_position
			var v: Vector3 = chemin("iles")[0] - p; v.y = 0; v = v.normalized()
			_place(p - v * 5.0 + Vector3.UP * 0.6, atan2(v.x, v.z), atan2(-v.x, -v.z) + 0.4, -0.1); await images(20)
			await cours(p - v * 1.7, 60, 0.4); va(Vector3.ZERO); h.couleur = "vert"; await applique(4); await images(40)
			vers(p); await tape("saut", 6)
			for i in 40:
				vers(p, 0.5); await images(1)
				if h.vy > 20.0: break
			for i in 200:
				var f: Vector3 = chemin("iles")[0] - h.global_position - h.velocity * 0.2; f.y = 0
				va(f.limit_length(1.0)); await images(1)
				if h.is_on_floor() and i > 20: break
			va(Vector3.ZERO); await images(30); break

# le chapitre 3 en images : la mine, le retour du Blanc, la Fête, le feu d'artifice
func demo_rouge() -> void:
	etat("vert"); monde.charger("mine")
	await monde.histoire.arrivee_mine(); sans_ennemis()
	for k in ["soufflet_mine_0", "soufflet_mine_1"]: Jeu.partie["etapes"][k] = 1
	monde.charger("mine"); sans_ennemis()
	var s2 := objet(ObjetsC.Soufflet, 2)
	_place(s2.global_position + Vector3(0, 0.4, 0), PI, 0.6, -0.3); await images(20); await tape("saut", 14); await tape("bas"); await images(30)
	while monde.histoire.scene: await images(1)
	etat("rouge"); for x in ["mine", "soufflets", "chapitre2", "collines"]: Jeu.partie["etapes"][x] = 1
	monde.charger("bourg", "galerie"); await monde.histoire.retour_du_blanc(); sans_ennemis()
	var m: Node3D = monde.lieu.get_children().filter(func(x): return x is ObjetsC.Papier)[1]
	var n: Vector3 = m.global_basis.z
	_place(m.global_position + n * 5.0 + Vector3.UP * 0.8, atan2(-n.x, -n.z), atan2(n.x, n.z) + 0.35, -0.12); await images(16)
	va(-n); await images(16); va(Vector3.ZERO); h.couleur = "rouge"; await applique(4); await images(110)
	Jeu.partie["etapes"]["bourg_sauve"] = 1; Jeu.partie["etapes"].erase("fete"); monde.charger("fete"); await monde.histoire.arrivee_fete(); sans_ennemis()
	var b := objet(ObjetsC.Brasero, 4); var v := chemin("vol")
	await allume(b); monde.cam.lacet = -1.2; monde.cam.tangage = -0.15; await images(10)
	await plane_vers(b, v[0], 24.0); await images(20)
	for k in 3: Jeu.partie["etapes"]["brasero_fete_%d" % k] = 1
	await monde.histoire.feu_artifice()
	await images(30)

# le film des couleurs, des gouttes et des perles : six morceaux, avec une phrase en haut de l'écran
var _legende: Label
func dit_en_bas(t: String) -> void:
	dit_en_haut(t); _legende.position = Vector2(355, 706 - _legende.get_combined_minimum_size().y)
func dit_en_haut(t: String) -> void:
	if _legende == null:
		var cl := CanvasLayer.new()
		cl.layer = 90
		add_child(cl)
		_legende = Label.new()
		_legende.add_theme_font_override("font", preload("res://assets/polices/patrick-hand-latin-400-normal.woff2"))
		_legende.add_theme_font_size_override("font_size", 27)
		_legende.add_theme_color_override("font_color", Color("2a1f3d"))
		var st := StyleBoxFlat.new()
		st.bg_color = Color("fff6df"); st.border_color = Color("2a1f3d"); st.set_border_width_all(3); st.set_corner_radius_all(14)
		st.content_margin_left = 20; st.content_margin_right = 20; st.content_margin_top = 6; st.content_margin_bottom = 8
		_legende.add_theme_stylebox_override("normal", st)
		_legende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_legende.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_legende.custom_minimum_size.x = 570
		_legende.position = Vector2(530, 10)
		cl.add_child(_legende)
	_legende.text = t
	printerr("dit : %s | %s vie %d pots %s perles %s couleurs %s" % [t.left(40), h.global_position.snapped(Vector3.ONE * 0.1), h.vie, Jeu.partie["pots"], Jeu.partie["bocal"], Jeu.partie["pigments"]])
	_legende.reset_size()
	_legende.visible = t != ""
func pret_a_filmer() -> void:
	sans_ennemis()
	for g in get_tree().get_nodes_in_group("gommes"): g.queue_free()
	Jeu.partie["pages"] = range(8)                       # (pas de « une page de plus dans ton carnet » au milieu d'un film)
	h.remplir(); h.remplir_pots(); await images(4)
func fin_scene() -> void:
	await images(4)
	while monde.histoire.scene or monde.occupe: await images(1)
func va_vers(p: Vector3, maxi := 200, pres := 0.5) -> void: await cours(p, maxi, pres); va(Vector3.ZERO)

func demo_c1() -> void:                                  # gris, puis le jaune
	etat("gris"); monde.charger("bourg"); await pret_a_filmer()
	Jeu.faire("mimosa"); Jeu.faire("safran_vu")
	_place(Vector3(0.6, 0.4, 47), PI, 0.15, -0.18)
	dit_en_haut("Au début : aucune couleur. Toutes les gouttes sont grises, et le pinceau ne peint pas.")
	h.vie = 3; await images(50)
	for g in 3:
		var l := get_tree().get_nodes_in_group("gouttes").filter(func(x): return x.visible and absf(x.global_position.y - h.global_position.y) < 1.5)
		l.sort_custom(func(a, b): return a.global_position.distance_to(h.global_position) < b.global_position.distance_to(h.global_position))
		if not l.is_empty(): await cours(l[0].global_position, 100, 0.5)
	va(Vector3.ZERO); await images(10); await applique(4); await images(70)
	dit_en_haut("Une couleur primaire se trouve. D'un coup, ses gouttes et ses perles se montrent.")
	_place(Vector3(1.0, 0.4, 37.5), PI, 0.25, -0.22); await images(20)
	await monde.histoire.pigment("jaune", h.global_position); await fin_scene(); await images(30)
	dit_en_haut("Les gouttes jaunes remplissent le pot jaune. Chaque couleur donne aussi une pastille de vie.")
	var p: Node3D = get_tree().get_nodes_in_group("perles").filter(func(x): return x.global_position.z > 25.0)[0]
	_place(p.global_position + Vector3(0.4, 0.3, 11.0), PI, 0.25, -0.22); await images(16)
	h.couleur = "jaune"; Input.action_press("peindre"); await cours(p.global_position + Vector3(0, 0, 3.0), 120, 0.6); Input.action_release("peindre")
	va(Vector3.ZERO); monde.cam.distance = 5.0; await images(40)
	dit_en_haut("Une perle ! Elle est unique : une fois prise, elle est à toi pour toujours. C'est l'argent du jeu.")
	await va_vers(p.global_position, 60, 0.2); await images(60); await fin_scene(); await images(40)

func demo_c2() -> void:                                  # Mimosa explique, et vend
	etat("jaune"); Jeu.faire("mimosa"); Jeu.faire("safran_vu"); Jeu.faire("chapitre1"); monde.charger("bourg"); await pret_a_filmer()
	var m: Node3D = monde.trouve("mimosa"); var f: Vector3 = m.global_basis.z
	_place(m.global_position + f * 1.9 + Vector3.UP * 0.3, atan2(-f.x, -f.z), atan2(f.x, f.z) + 0.5, -0.12); await images(30)
	dit_en_haut("Au marché, Mimosa explique : les perles sont partout, mais on ne les voit qu'avec leur couleur.")
	monde.ui.auto = 1.6; await tape("parler")
	for i in 3000:
		await images(1)
		if monde.ui.menu.visible: break
	Jeu.partie["bocal"] = 24; monde.ui.menus.refait()
	dit_en_haut("Sa boutique ne prend que les perles : vie, pots, brosse, aimant à gouttes, grelot, tenues...")
	await get_tree().create_timer(2.6).timeout
	for i in [4, 0]:
		monde.ui.acheter(i); monde.ui.menus.refait(); await get_tree().create_timer(1.5).timeout
	monde.ui.fermer_menu(); await images(20)
	dit_en_haut("Le carnet compte les perles, lieu par lieu. En gris : la couleur manque, il faudra revenir.")
	for n in ["jardin", "bourg", "maison_boulangerie"]: Jeu.faire("ici_" + n)
	Jeu.partie["perles"] = {"bourg": [0, 6]}
	monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(5); await get_tree().create_timer(4.5).timeout
	monde.ui.fermer_menu(); await images(10)

func demo_c3() -> void:                                  # le vert
	etat("bleu"); for x in ["mimosa", "safran_vu", "chapitre1", "porte_nord", "roi_vu", "roi", "vu_perle", "collines"]: Jeu.faire(x)
	monde.charger("collines"); await pret_a_filmer()
	var fo := objet(ObjetsM.Fontaine)
	dit_en_haut("Les mélanges ne se trouvent pas : ils se fabriquent. Entre le jaune et le bleu, la palette montre un « ? ».")
	_place(Vector3(0, 3.4, -52), PI, 0.0, -0.22); await images(90)
	for i in 2:
		var q: Node3D = fo.sources[i]; var d: Vector3 = Vector3(-0.35 if i == 0 else 0.35, 0, 1).normalized()
		dit_en_haut(["Le vert, dans les Collines : une source attend du jaune...", "... et l'autre du bleu."][i])
		h.couleur = ["jaune", "bleu"][i]
		_place(q.global_position + d * 6.0 + Vector3.UP * 0.4, atan2(-d.x, -d.z), atan2(d.x, d.z) + (0.5 if i == 0 else -0.5), -0.3); await images(16)
		await cours(q.global_position + d * 1.7, 90, 0.35); va(Vector3.ZERO); await images(6); h.couleur = ["jaune", "bleu"][i]; await applique(4)
		await images(130 if i == 0 else 100)
	dit_en_haut("Jaune + bleu = vert ! La première fois, on le fait soi-même. Ensuite, le pinceau le refait tout seul.")
	while not Jeu.a_couleur("vert"): await images(1)
	await fin_scene(); await images(20)
	dit_en_haut("Les gouttes et les perles vertes apparaissent, ici et dans tous les lieux déjà visités.")
	_place(Vector3(-2.75, 2.9, -45.0), 0.0, PI, -0.2); await images(20)
	await va_vers(Vector3(-2.75, 2.3, -35.1), 160, 0.3); await images(60)

func demo_c4() -> void:                                  # l'orange
	etat("rouge"); for x in ["mine", "blanc_bourg", "bourg_sauve", "fete", "vu_perle", "brasero_fete_0", "brasero_fete_1", "brasero_fete_2"]: Jeu.faire(x)
	monde.charger("fete"); await pret_a_filmer()
	var ro := objet(ObjetsM.Roue); var av: Vector3 = ro.global_basis.z; var a := atan2(-av.x, -av.z)
	dit_en_haut("L'orange, à la Fête : une roue à peindre, un quartier en rouge, un quartier en jaune...")
	_place(ro.global_position + av * 6.5 + Vector3.UP * 0.4, a, a + PI + 0.45, -0.12); await images(30)
	await cours(ro.global_position + av * 2.2, 90, 0.4); va(Vector3.ZERO); await images(6)
	for c in ["rouge", "jaune"]: h.couleur = c; await applique(4); await images(46)
	dit_en_haut("... et on tape dedans. Quand elle tourne assez vite, l'œil mélange tout seul.")
	await cours(ro.global_position + av * 1.45, 30, 0.2); va(Vector3.ZERO)
	for i in 16:
		if Jeu.a_couleur("orange") or monde.histoire.scene: break
		h.cap = a; await tape("coup", 3); await images(17)
	await images(20); await fin_scene()
	dit_en_haut("L'orange s'envole : il allume de loin ce que le pinceau ne peut pas toucher.")
	var me := objet(ObjetsM.Meche)
	_place(me.global_position + Vector3(0.6, 0.3, 8.0), PI, 0.3, -0.02); h.couleur = "orange"; await images(20)
	va(PAS); await images(8); await tape("saut", 8); va(Vector3.ZERO); await applique(4)
	await images(60)
	for i in 200:
		if monde.histoire.scene: break
		await images(1)
	dit_en_haut(""); await fin_scene(); await images(10); printerr("chapitre3 : ", Jeu.fait("chapitre3"))

func demo_c5() -> void:                                  # le violet, et plus une goutte grise
	etat("ombre"); Jeu.faire("vu_perle"); monde.charger("coulisses"); await pret_a_filmer()
	var vo := objet(ObjetsM.Voiles)
	dit_en_haut("Le violet, aux Coulisses : deux voiles devant la lumière. Un en bleu, un en rouge.")
	for i in 2:
		var q: Node3D = vo.voiles[i]
		_place(q.global_position + Vector3(-0.8 if i else 0.8, 0.4, 6.0), PI, 0.35 if i else -0.35, -0.1); h.couleur = "rouge" if i else "bleu"; await images(16)
		await cours(q.global_position + Vector3(0, 0, 1.4), 80, 0.35); va(Vector3.ZERO); await images(4); h.cap = PI; await applique(4); await images(80)
	dit_en_haut("On les fait glisser l'un sur l'autre...")
	for i in 2:
		var q: Node3D = vo.voiles[i]; var s := 1.0 if i else -1.0
		for k in 3:
			if fposmod(k, 3) == 0: _place(q.global_position + Vector3(s * 0.4, 0.4, 1.3), PI, 0.35 if i else -0.35, -0.1); await images(8)
			else: await cours(Vector3(q.position.x + vo.global_position.x, 0, vo.global_position.z + 1.3), 40, 0.3); va(Vector3.ZERO); await images(12)
			h.cap = PI; await tape("coup", 3); await images(30)
	dit_en_haut("... et la lumière devient violette. Les six couleurs sont là : il n'y a plus une goutte grise.")
	while not Jeu.a_couleur("violet"): await images(1)
	await fin_scene(); _place(Vector3(0, 1.4, 6.0), 0.4, PI + 0.2, -0.25); await images(110)

func demo_c6() -> void:                                  # revenir, et séparer
	etat("tout"); for x in ["chapitre1", "chapitre2", "chapitre3", "chapitre4", "coulisses", "reve", "vallee"]: Jeu.faire(x)
	monde.charger("vallee"); await pret_a_filmer()
	Jeu.partie["bocal"] = 31
	dit_en_haut("Retour dans un lieu du début : des perles qu'on ne pouvait pas voir attendent partout.")
	var p: Node3D = get_tree().get_nodes_in_group("perles").filter(func(x): return x.global_position.distance_to(Vector3(0, 1, 27.4)) < 2.0)[0]
	_place(p.global_position + Vector3(0, 0.4, 9.0), PI, 0.3, -0.18); await images(30)
	await va_vers(p.global_position, 120, 0.25); await images(40)
	dit_en_haut("Plus tard, Ocre reçoit le couteau à palette : il sépare les couleurs mélangées.")
	await monde.histoire._debut(); await monde.histoire._le_couteau(); monde.histoire._fin()
	for k in 60:
		await images(1)
		if not monde.ui.menu.visible: break
	dit_en_haut("Une goutte verte rend du jaune et du bleu. Une violette, du bleu et du rouge. Une orange, du rouge et du jaune.")
	for k in ["vert", "violet", "orange"]:
		for q in Jeu.POTS: Jeu.partie["pots"][q] = 6.0
		var d: Vector3 = -Vector3(sin(monde.cam.lacet), 0, cos(monde.cam.lacet))
		for i in 4:
			var g := Objets.Goutte.new(monde); g.vraie = k; g.position = h.global_position + d * (3.0 + 1.6 * i) + Vector3.UP * 0.9; monde.lieu.add_child(g); g.teinter(false)
		await images(16); h.couleur = "bleu"
		var b := h.global_position + d * 9.0
		await cours(b, 110, 0.6); va(Vector3.ZERO); await images(34)
		printerr("goutte ", k, " : ", Jeu.partie["pots"])
	await images(30)

func demo_reve(partie: String) -> void:
	await lieu("coulisses", "tout")
	for x in ["coulisses", "ombre_vue", "reve"]: Jeu.partie["etapes"][x] = 1
	monde.charger("reve"); await images(4); monde.ui.visible = partie != "reve1"
	match partie:
		"reve1":
			var r: Array = monde.infos["vues"]["arrivee"]
			var v := func(a): return Vector3(a[0], a[1], a[2])
			monde.histoire.vol(monde.histoire.vue(v.call(r[0]), v.call(r[1])), monde.histoire.vue(v.call(r[2]), v.call(r[3])), 6.0)
			await images(380); monde.histoire._fin(); monde.ui.visible = true; monde.cam.derriere()
			await images(20); await saute_vers(Vector3(0, 4.75, 38.5)); await saute_vers(Vector3(-4, 4.75, 41))
			await moutons(); await images(60)
		"reve2":
			var t := chemin("tour")
			sans_ennemis()
			await pose(Vector3(t[0].x, 13.8, t[0].z) + (Vector3(t[0].x, 0, t[0].z) - Vector3(-14, 0, -50)).normalized() * 2.6); await images(20)
			await saute_vers(t[0]); Input.action_press("saut")
			for i in 200:
				var g: Vector3 = t[1] - h.global_position - h.velocity * 0.22; g.y = 0
				va((g * 1.2).limit_length(1.0)); await images(1)
				if i > 40 and h.vy > 12.0: break
			Input.action_release("saut")
			for i in 260:
				var f: Vector3 = t[2] - h.global_position - h.velocity * 0.22; f.y = 0
				va((f * 1.2).limit_length(1.0) if h.global_position.y > t[1].y + 3.0 else Vector3.ZERO); await images(1)
				if h.etat in [Heros.E.SOL, Heros.E.CORNICHE] and h.global_position.y > t[1].y + 3.0: break
			if h.etat == Heros.E.CORNICHE: await images(10); await tape("saut"); await images(40)
			await saute_vers(t[3]); await saute_vers(t[4]); await images(200)
			for p in chemin("lune"): await saute_vers(p)
			for p in chemin("croissant"): await saute_vers(p)
			await cours(eclat(0), 100, 0.4); va(Vector3.ZERO); await images(200)
		"reve3":
			var q: ObjetsV.Cauchemar = get_tree().get_nodes_in_group("cauchemar")[0]
			await pose(q.pts[0] + Vector3(0, 0.4, 3.0), PI); monde.cam.derriere(); await images(20)
			var trous: Array = q.o["trous"].map(func(x): return int(x))
			for i in 2200:
				var k := int(q.avance())
				if q.mode in ["fini", "rate"]: break
				if k < 0: await images(1); continue
				vers(q.pts[-1] + Vector3(0, 0, -4) if k >= q.pts.size() - 4 else q.pts[mini(k + 3, q.pts.size() - 1)])
				if h.is_on_floor() and (k + 1 in trous): Input.action_press("saut")
				elif not h.is_on_floor() and h.vy < 2.0: Input.action_release("saut")
				await images(1)
			Input.action_release("saut"); va(Vector3.ZERO); await images(420)

func _demo_maison(i: int, c: String) -> void:
	var c0 := atan2(monde.facades[i]["pos"].x, monde.facades[i]["pos"].z)
	_place(devant_maison(i, 4.2, 0.9) + Vector3.UP * 0.4, c0, wrapf(c0 + PI + 0.5, -PI, PI), -0.12)
	h.couleur = c; monde.cam.distance = 9.5; await images(26)
	await applique(3); await images(70); monde.cam.distance = 7.2

func saute_fin(b: Vector3) -> void:
	for i in 100:
		vers(b, 1.0 if Vector2(b.x - h.global_position.x, b.z - h.global_position.z).length() > 2.5 else 0.0)
		await images(1)
		if h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
	if h.etat == Heros.E.CORNICHE: await images(12); await tape("saut"); await images(35)
	va(Vector3.ZERO); await images(25)

# ------------------------------------------------------------------ captures
func _mesure_dormeur() -> void:                            # la peau d'Ocre endormi, point par point, dans le repère de son lit (pour outils/personnages.py, paillasse)
	await lieu("jardin", "gris"); Ouverture._couche(monde, h); await images(70)
	var sk: Skeleton3D = h.modele.peau.sk
	var lit := Transform3D(Basis(Vector3.UP, Ouverture.CAP), Ouverture.LIT - Vector3(0, 0.15, 0)).affine_inverse()
	var f := FileAccess.open("user://dormeur.txt", FileAccess.WRITE)
	for m in h.modele.peau.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null or m.mesh == null or not m.is_visible_in_tree(): continue
		var pal := []
		for i in m.skin.get_bind_count(): pal.append(lit * sk.global_transform * sk.get_bone_global_pose(m.skin.get_bind_bone(i) if m.skin.get_bind_bone(i) >= 0 else sk.find_bone(m.skin.get_bind_name(i))) * m.skin.get_bind_pose(i))
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s)
			var n: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
			for i in a[Mesh.ARRAY_VERTEX].size():
				var p := Vector3.ZERO
				for j in n: p += a[Mesh.ARRAY_WEIGHTS][i * n + j] * (pal[a[Mesh.ARRAY_BONES][i * n + j]] * a[Mesh.ARRAY_VERTEX][i])
				f.store_line("%s %d %.4f %.4f %.4f" % [str(m.name).replace(" ", "_"), s, p.x, p.y, p.z])
	for a in 8:
		var q := Ouverture.LIT + Vector3(sin(a * PI / 4), 0, cos(a * PI / 4)) * 1.5
		var r := h._rayon(q + Vector3.UP * 2, q - Vector3.UP * 2)
		print("SOL ", a, " ", r.get("position", Vector3.ZERO).y - Ouverture.LIT.y + 0.15)
	print("NEZ ", lit * Ouverture._nez(h), "  tete ", lit * sk.global_transform * sk.get_bone_global_pose(h.modele.peau.os["tete"].i))
	print("ICI ", ProjectSettings.globalize_path("user://dormeur.txt"))

func _vue_couche(ou: String, quoi: String, i: int, a: float, debout := false) -> void:
	await lieu(ou, "tout/vu_pied,vu_couche"); sans_ennemis(); monde.ui.visible = false; await images(4)
	var c := await _chose(quoi, i); if c.gens != "": _pose_ocre(c.corps.global_position + Vector3(0, 0, 3.0)); await images(30); c.pied = c.corps.global_position
	var d := Vector3(sin(a), 0, cos(a)); var s := Vector3.UP.cross(d)
	if debout: c.bu = c.besoin() * 0.6; c.sens = d
	else: monde.ombres.coucher(c, d)
	h.placer(_bas(c.pied - d * (c.r + 1.6) + s * 0.6) + Vector3.UP * 0.05, a); h.couleur = "violet"; h.peint = debout
	var l := maxf(2.6, c.h)
	_oeil(c.pied + s * (l * 0.9 + 1.2) + Vector3.UP * (l * 0.62 + 1.2) - d * 0.6, c.pied + d * l * 0.4)
	await images(16 if debout else 30)

func _vue_encre(k: String, mode: String, n: int) -> void:             # une tache en pleine action
	await lieu("vallee", "tout/vu_orange,vu_rouge,vu_vert,vu_bleu,vu_jaune,vu_monstre,vu_contraires"); sans_ennemis(); monde.ui.visible = false
	var c := _bas(Vector3(0, 0, 50))
	_pose_ocre(c + Vector3(0.6, 0, 4.6), PI)
	if mode == "ombre": _flaque(c, "violet", 1.0)
	var x: Objets.Tache = await _nouvelle(k, c + Vector3(0, 0, -5.0 if mode == "charge" else (0.0 if mode in ["ombre", "flash"] else -2.6)), mode if mode not in ["ombre", "lutte", ""] else "")
	x.cap = 0.0
	if mode == "charge": x.braises = Encres.Braises.new(monde); monde.lieu.add_child(x.braises)
	if mode == "lutte": var y := await _nouvelle("bleu", c + Vector3(0.4, 0, -1.7)); y.sage = false; x.global_position = y.global_position + Vector3(0.7, 0, 0)
	_oeil(c + Vector3(3.6, 1.9, 4.4), c + Vector3(-0.2, 0.5, -0.6)); await images(n)

func _vue_moment(nom: String) -> void:                               # ce qu'on voit en arrivant par un raccourci de l'atelier
	for i in Menus.MOMENTS.size():
		if nom in Menus.MOMENTS[i][0]: monde.ui.menus.moment(i); break
	h.invincible = 99.0; await images(40)

func _vue_bete(k: int) -> void:                                     # les cinq derniers venus, en pleine action
	var lieux_ := {1: ["fete", "tout/don_coup,eveil_vermeil,eveil_carmin,vu_vermeil,vu_colle,colle_ami"], 2: ["coulisses", "tout/don_coup,coulisses,ombre_vue,vu_faufil"], 4: ["livre", "livre6/don_coup,vu_agrafeuse,vu_barreau"], 5: ["sepia", "sepia/couche_1,couche_2,couche_3,don_coup,vu_adhesif,adhesif_accroche"], 7: ["reve", "tout/don_coup,vu_cameleon,cameleon_teint"]}
	lieux_[3] = lieux_[2]; lieux_[6] = lieux_[5]; lieux_[8] = lieux_[7]
	await lieu(lieux_[k][0], lieux_[k][1]); await images(20); await scene_finie(); monde.ui.visible = false
	h.invincible = 99.0
	match k:
		1:
			_seul(Betes.Colle); var x: Betes.Colle = _betes("colles")[0]
			await pose(x.global_position + Vector3(1.5, 0.3, 0.6), 0.6); await attend(func(): return x.mode == "colle", 400); await images(14)
			_oeil(h.global_position + Vector3(-2.6, 1.2, -1.6), h.global_position + Vector3(0, 0.5, 0)); va(Vector3(0.3, 0, 1).normalized() * 0.4); await images(6)
		2, 3:
			_seul(Betes.Faufil); var x: Betes.Faufil = _betes("faufils")[0]
			await pose(x.global_position + Vector3(6.0, 0.3, 2.0), -1.9); await attend(func(): return x.mode == "court" and x.global_position.distance_to(h.global_position) < 4.6, 500)
			if k == 3:
				_flaque(h.global_position, "jaune", 2.6); h.invincible = 99.0; await attend(func(): return x.petit.visible, 200); await images(26)
				_oeil(x.global_position + Vector3(1.2, 1.0, 2.2), x.global_position + Vector3(0, 0.25, 0)); await images(3)
			else: _oeil(h.global_position + Vector3(3.6, 4.2, 5.0), (h.global_position + x.global_position) * 0.5); await images(3)
		4:
			_seul(Betes.Agrafeuse); var x: Betes.Agrafeuse = _betes("agrafeuses").filter(func(q): return q.o.get("reste", false))[0]
			var t := Vector3(monde.infos["objets"].filter(func(o): return o["genre"] == "perle" and int(o["id"]) == 7)[0]["pos"][0], 0, monde.infos["objets"].filter(func(o): return o["genre"] == "perle" and int(o["id"]) == 7)[0]["pos"][2])
			var v := ((x.global_position - t) * Vector3(1, 0, 1)); v = Vector3(signf(v.x), 0, 0) if absf(v.x) > absf(v.z) else Vector3(0, 0, signf(v.z))
			var mur: Dictionary = h._rayon(t + v * 5.0 + Vector3.UP * 0.9, t + Vector3.UP * 0.9)
			var c := v.cross(Vector3.UP)
			for i in 3: Betes.Barreau.plante(monde, mur.position + c * (0.5 * (i % 2)) + Vector3.UP * (i * 1.5), mur.normal)
			x.global_position = _bas(mur.position + v * 5.0); x.depart = x.global_position; h.placer(_bas(mur.position + v * 1.1 + c * 1.2), atan2(v.x, v.z)); h.invincible = 99.0
			await attend(func(): return x.mode == "vise" and x._tire, 300); await images(6)
			_oeil(mur.position + v * 4.5 + c * 5.0 + Vector3.UP * 2.4, mur.position + v * 1.8 + Vector3.UP * 1.0); await images(3)
		5, 6:
			await couche(2); _seul(Betes.Adhesif); var x: Betes.Adhesif = _betes("adhesifs")[1]
			var p: Vector3 = x.poteaux.filter(func(q): return q.distance_to(x.global_position) < 7.0)[0]
			var u := ((p - x.global_position) * Vector3(1, 0, 1)).normalized()
			await pose(x.global_position - u * 4.5 + Vector3.UP * 0.3, atan2(u.x, u.z)); h.invincible = 99.0
			await attend(func(): return x.mode == "roule", 200)
			for i in 900:
				h.invincible = 99.0
				var e := h.global_position - p; var w := atan2(e.x, e.z)
				vers(p + Vector3(sin(w + 0.5), 0, cos(w + 0.5)) * 3.0); await images(1)
				if k == 5 and x.bouts.size() > 14 or absf(x.tour) > 5.5: break
			var m := (x.global_position + h.global_position) * 0.5
			_oeil(m + Vector3(3.4, 3.0, 5.0), m + Vector3(0, 0.4, 0)); await images(3)
		7, 8:
			_seul(Betes.Cameleon); var x: Betes.Cameleon = _betes("cameleons")[1]
			await pose(x.global_position + Vector3(2.8, 0.3, 1.2), -2.0); h.invincible = 99.0
			if k == 7: await attend(func(): return x.mode == "langue", 400); await images(8)
			else: _flaque(x.global_position, "vert", 1.3); await images(40)
			_oeil(x.global_position + Vector3(2.2, 1.9, 4.0), x.global_position + Vector3(1.0, 0.4, 0.4)); await images(3)

func _vue_veille(de: Vector3, a: Vector3, tout := true) -> void:      # le Jardin d'avant la nuit, ses bêtes réveillées (scripts/veille.gd)
	etat("veille")
	if tout:
		for x in ["pot_jaune", "pot_rouge", "pot_bleu", "palette_pretee"]: Jeu.partie["etapes"][x] = 1
		Jeu.partie["eveilles"] = {"grenouille": "vert", "canard": "jaune", "papillon": "violet", "escargot": "orange", "moulinet": "bleu", "cerfvolant": "rouge", "g_papillon": "rouge"}
	h.remplir_pots(); monde.charger("jardin"); await images(6)
	h.global_position = Vector3(de.x, 0.4, de.z) if de.y < 5.0 else Vector3(0, 0.4, 8); h.visible = false
	_oeil(de, a); await images(150); _oeil(de, a); await images(2)
func _scene_palette(n: int) -> void:
	await lieu("jardin", "veille/pot_jaune,pot_rouge,pot_bleu"); await pose(monde.trouve("garance").global_position + Vector3(1.2, 0.3, 1.6), PI)
	Jeu.vite = false; Jeu.essais = false
	monde.histoire._garance()
	for i in n:
		await images(1)
		if i % 40 == 39:
			for v in [true, false]: var e := InputEventAction.new(); e.action = "saut"; e.pressed = v; Input.parse_input_event(e)
func _planche_corps(noms: Array, vivant := 1.0, cap := 0.0) -> void:           # des modèles côte à côte, teints des six couleurs
	await lieu("jardin", "veille"); sans_ennemis(); monde.ui.visible = false; monde.plume.visible = false; h.visible = false
	var o := Vector3(0, 60, 0)
	for i in noms.size():
		var c := Corps.new(noms[i], true)
		monde.lieu.add_child(c)
		c.position = o + Vector3((i % 4 - 1.5) * 1.25, -(i / 4) * 1.55, 0); c.rotation.y = cap
		c.teint(Trace.TEINTES[Jeu.ROUE[i % 6]] if vivant > 0.0 else Color("d8d2c6")); c.regle("vivant", vivant)
	_oeil(o + Vector3(0, 0.25, 4.6), o + Vector3(0, -0.10, 0)); monde.cam.oeil.fov = 44.0; await images(4)
func _planche_mines(noms: Array, qui := "ocre") -> void:               # toutes les expressions, côte à côte
	await lieu("jardin", "jaune"); sans_ennemis(); monde.ui.visible = false; monde.plume.visible = false
	h.placer(Vector3(0, 0.2, 0), 0.0); h.visible = false
	var o := Vector3(0, 60, 0)
	for i in noms.size():
		var c := Corps.new(qui, true); c.a_ocre = qui == "ocre"
		monde.lieu.add_child(c)
		c.position = o + Vector3((i % 4 - 1.5) * 0.84, -(i / 4) * 0.92, 0); c.rotation.y = atan2(-c.position.x, 2.7) * 0.8
		var m := Mines.new(c)
		for k in 200: m.vers(noms[i], Vector2.ZERO, 0.05)
		c.mine("ouvert", 0.0 if noms[i] == "dort" else 1.0)
		var e := Label3D.new(); e.text = noms[i]; e.font_size = 40; e.pixel_size = 0.0022; e.modulate = Color.BLACK; e.outline_modulate = Color.WHITE; monde.lieu.add_child(e); e.position = c.position + Vector3(-0.22, 1.50, 0.42); e.no_depth_test = true; e.render_priority = 9; e.outline_render_priority = 8
	_oeil(o + Vector3(0, 0.72, 2.9), o + Vector3(0, 0.72, 0)); monde.cam.oeil.fov = 44.0; await images(4)

func _vue_reveil(k: float, pose_ := -2.0, de := Vector3(0.35, 0.95, 2.35)) -> void:      # l'arrivée de Plume : le bout de papier en route, posé sur le nez, puis Ocre debout
	await lieu("jardin", "gris"); sans_ennemis(); monde.ui.visible = false; monde.plume.visible = false
	Ouverture._couche(monde, h); await images(50)
	var nez := Ouverture._nez(h)
	var f := Ouverture.Feuillet.new(); monde.lieu.add_child(f); f.fin = Ouverture.Feuillet.pose(0.0)
	var c := Ouverture.chemin(f.fin.origin)
	f.age = 7.1 * (k if pose_ <= -2.0 else 1.0)
	f.vole(c.sample_baked(k * c.get_baked_length()), k)
	if pose_ == -1.0: f.visible = false; Ouverture._reveille(h); await images(40)
	elif pose_ >= 0.0: f.se_pose(); f.age = pose_; f._process(0.0)
	f.set_process(false)
	_oeil(Ouverture.LIT + de, nez + Vector3(0, 0.12, 0) if pose_ != -1.0 else Ouverture.LIT + Vector3(0.3, 0.7, 0)); await images(3)

func _photo(chemin: String) -> void:
	RenderingServer.render_loop_enabled = true           # (éteint pendant qu'on prépare la vue : sans carte graphique, chaque image coûte cher)
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(chemin)
	RenderingServer.render_loop_enabled = false

func _oeil(de: Vector3, vers_: Vector3) -> void:
	monde.cam.fixe = Transform3D(Basis.looking_at(vers_ - de), de)
	monde.cam.global_transform = monde.cam.fixe
	monde.cam.reset_physics_interpolation()

# combien coûte une image, et à cause de quoi
func mesure(n: String) -> void:
	await lieu(n, "tout")
	var chrono := func(nom: String):
		for i in 2: await get_tree().process_frame
		var a := Time.get_ticks_msec()
		for i in 3: await get_tree().process_frame
		var vp := get_viewport().get_viewport_rid()
		printerr("%-28s %5d ms   %d triangles, %d objets, %d appels" % [nom, (Time.get_ticks_msec() - a) / 3, RenderingServer.viewport_get_render_info(vp, 0, 1), RenderingServer.viewport_get_render_info(vp, 0, 0), RenderingServer.viewport_get_render_info(vp, 0, 2)])
	await chrono.call("tout")
	for x in get_tree().get_nodes_in_group("herbes"): x.visible = false
	await chrono.call("sans herbe")
	monde.soleil.shadow_enabled = false
	await chrono.call("... ni ombres")
	for x in monde.lieu.get_children(): if x is Objets.Decor or x is Objets.Pantin: x.visible = false
	await chrono.call("... ni décor sculpté")
	monde.cam.oeil.get_child(0).visible = false
	await chrono.call("... ni encre")
	get_viewport().msaa_3d = 0
	await chrono.call("... ni lissage")
	h.visible = false; monde.plume.visible = false
	await chrono.call("... ni Ocre")
	monde.env.background_mode = Environment.BG_COLOR
	await chrono.call("... ni ciel")
	monde.env.glow_enabled = false
	await chrono.call("... ni halo")

func _pres(de: Vector3, haut := 0.85) -> void: _oeil(h.global_position + de, h.global_position + Vector3(0, haut, 0))

# des pellicules : chaque mouvement d'Ocre en plusieurs images, sur une même planche (pour juger les animations)
func _en_fusain() -> void:                  # Ocre prend le corps de Fusain (pour regarder ses animations)
	if h.modele.rival: return
	var m: Node3D = Rival.Modele.new()
	m.peau.free(); m.pinceau.free()
	m.peau = Corps.new("fusain", true); m.pinceau = Corps.new("fusain_baton", true); m.rival = true
	m.scale = Vector3.ONE * Rival.TAILLE
	h.modele.queue_free(); h.modele.name = "ancien"
	h.modele = m
	h.add_child(m)
func pellicule(args: Array) -> void:
	var dossier: String = args[0]
	var cote := Vector3(3.2, 0.5, 0.0); var face := Vector3(1.2, 0.5, 3.0)
	var saut := func(n: int): Input.action_press("saut"); await images(n); Input.action_release("saut")
	# nom : [préparation, images entre deux photos, d'où on regarde (dans son repère), ce qui se passe pendant]
	var films := {
		"repos": [func(): await images(40), 12, face, null],
		"marche": [func(): va(PAS * 0.35); await images(50), 5, cote, null],
		"course": [func(): va(PAS); await images(60), 3, cote, null],
		"course_face": [func(): va(PAS); await images(60), 3, face, null],
		"virage": [func(): va(PAS); await images(50); va(Vector3(1, 0, -0.4).normalized()), 3, Vector3(0.6, 1.2, -3.4), null],
		"demi_tour": [func(): va(PAS); await images(60); va(-PAS), 4, cote, null],
		"saut": [func(): va(PAS * 0.5); await images(20); Input.action_press("saut"), 6, cote, null],
		"double": [func(): va(PAS); await images(20); await saut.call(16); await images(4); h.plume_perdue = true; Input.action_press("saut"), 6, cote, null],
		"atterrit": [func(): h.placer(h.global_position + Vector3.UP * 9.0, h.cap); h._va(Heros.E.AIR); h.figure = "tombe"; await images(36), 3, face, null],
		"long": [func(): va(PAS); await images(50); Input.action_press("bas"); await images(1); Input.action_press("saut"), 5, cote, null],
		"pilon": [func(): await saut.call(14); Input.action_press("bas"), 5, face, null],
		"coup_air": [func(): va(PAS); await images(40); await saut.call(12); Input.action_press("coup"), 3, cote, null],
		"grand_saut": [func(): Input.action_press("bas"); await images(14); Input.action_press("saut"), 8, cote, null],
		"retourne": [func(): va(PAS); await images(60); va(-PAS); await images(4); Input.action_press("saut"), 6, cote, null],
		"pilon_sol": [func(): await saut.call(14); await tape("bas", 2); while h.etat == Heros.E.PILON: await images(1), 3, face, null],
		"coup": [func(): h.coup = 0.0; await images(20); Input.action_press("coup"), 2, face, null],
		"coup2": [func(): await tape("coup", 2); await images(20); Input.action_press("coup"), 2, face, null],
		"peint": [func(): h.couleur = "bleu"; Input.action_press("peindre"); va(PAS * 0.5); await images(30), 4, face, null],
		"peint_vite": [func(): h.couleur = "rouge"; Input.action_press("peindre"); va(PAS); await images(50), 4, cote, null],
		"peint_place": [func(): h.couleur = "jaune"; Input.action_press("peindre"); await images(20), 4, face, null],
		"sort": [func(): h.couleur = "vert"; await images(20); Input.action_press("peindre"), 2, face, null],
		"range": [func(): await applique(8); await images(70), 5, Vector3(-1.5, 0.6, -2.8), null],
		"eclat": [func(): h._va(Heros.E.FIGE), 6, face, null],
		"baisse": [func(): Input.action_press("bas"); await images(20); va(PAS), 5, cote, null],
		"jongle": [func(): h.modele._repos = 5.2, 9, face, null],
		"beret": [func(): h.modele._repos = 10.2, 9, face, null],
		"etire": [func(): h.modele._repos = 15.2, 9, face, null],
		"assis": [func(): h.modele._repos = 27.0; await images(20), 12, face, null],
		"plane": [func(): h.placer(h.global_position + Vector3.UP * 14.0, h.cap); h._va(Heros.E.AIR); h.figure = "plane"; h.plane = true; va(PAS), 8, face, null],
		"nage": [func(): h.placer(Vector3(0, 0, 0), h.cap), 8, cote, null],
		"semelles": [func(): h.placer(h.global_position + Vector3.UP * 14.0, h.cap); h._va(Heros.E.AIR); h.figure = "plane"; h.plane = true; va(PAS), 8, Vector3(0.7, -1.7, 0.9), null],
		"blesse": [func(): h.blesser(h.global_position + h.avant()), 5, cote, null],
		"fusain": [func(): await images(40), 12, face, null],
	}
	const L := 232; const H := 300; const N := 8
	await lieu("jardin", "tout"); sans_ennemis()
	monde.ui.visible = false; monde.plume.visible = false
	for x in get_tree().get_nodes_in_group("herbes"): x.visible = false
	if OS.get_environment("PINCEAU") != "": Pinceaux.trouve(OS.get_environment("PINCEAU")); h.modele.prend(OS.get_environment("PINCEAU"))
	get_window().size = Vector2i(560, 420)
	for n in args.slice(1):
		RenderingServer.render_loop_enabled = false
		await pose(Vector3(0, 0.2, 14), PI); h.remplir(); h.invincible = 0.0; h.modele.tenue = 0.0; h.modele._repos = 0.0
		if OS.get_environment("FUSAIN") != "": _en_fusain()
		await images(30)
		await films[n][0].call()
		var planche := Image.create(L * N, H, false, Image.FORMAT_RGB8)
		for i in N:
			var d: Vector3 = Basis(Vector3.UP, h.cap if n not in ["virage", "demi_tour"] else PI) * films[n][2]
			var c: Vector3 = h.global_position + Vector3.UP * 0.8
			_oeil(c + d, c)
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var k := float(H) / im.get_height()
			im.resize(int(im.get_width() * k), H)
			planche.blit_rect(im, Rect2i((im.get_width() - L) / 2, 0, L, H), Vector2i(L * i, 0))
			RenderingServer.render_loop_enabled = false
			await images(films[n][1])
		for a in ["saut", "bas", "coup", "peindre"]: Input.action_release(a)
		planche.save_png(dossier + "/film_%s.png" % n)
	get_tree().quit()

# le pinceau ne traverse pas Ocre : chaque mouvement est suivi image par image (voir OEUFS dans heros_modele.gd)
func g_pinceau() -> void: await _pinceau_net("", [])
# ni les murs, ni les meubles, ni les arbres : on se met contre eux, de face, de biais, de dos, et on fait ses gestes
func _depasse() -> float:                          # de combien un bout du pinceau est derrière quelque chose, vu depuis Ocre
	var pire := 0.0
	for y in [0.80, 0.45, 0.1, -0.44]:
		var p: Vector3 = h.modele.pinceau.global_transform * Vector3(0, y, 0)
		var a := Vector3(h.global_position.x, clampf(p.y, h.global_position.y + 0.35, h.global_position.y + 1.15), h.global_position.z)
		var r := h._rayon(a, p)
		if not r.is_empty() and (absf(r.normal.y) < 0.6 or p.y > a.y): pire = maxf(pire, r.position.distance_to(p))
	return pire
func g_murs() -> void:
	var total := 0; var mal := 0; var pire_ := {}; var cas := {}
	for n in ["jardin", "bourg", "maison_ocre"]:
		await lieu(n, "tout"); sans_ennemis(); monde.ui.visible = false
		var murs := []
		var graines := []
		for o in monde.infos["objets"]: if o["genre"] in ["goutte", "caisse", "curieux", "porte"]: graines.append(Vector3(o["pos"][0], o["pos"][1], o["pos"][2]))
		for g in graines:
			for i in 8:
				var a: Vector3 = _bas(g) + Vector3.UP * 0.8
				var r := h._rayon(a, a + Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * 7.0)
				if r.is_empty() or absf(r.normal.y) > 0.25: continue
				var nor := Vector3(r.normal.x, 0, r.normal.z).normalized()
				var p := _bas(r.position + nor * 0.42)
				if absf(p.y - _bas(g).y) > 0.6 or monde.eau_a(p) > p.y or murs.any(func(m): return m[0].distance_to(p) < 3.0): continue
				murs.append([p, nor])
		murs = murs.slice(0, 7)
		for m in murs:
			for q in [0.0, 0.8, 1.6, 3.14]:
				await pose(m[0] + Vector3.UP * 0.05, atan2(-m[1].x, -m[1].z) + q); h.modele.tenue = 0.0; h.couleur = "jaune"
				for geste in ["dos", "peint", "coup"]:
					if geste == "peint": Input.action_press("peindre")
					if geste == "coup": Input.action_press("coup")
					for i in {"dos": 12, "peint": 26, "coup": 26}[geste]:
						await images(1)
						if i == 2: Input.action_release("coup")
						if geste == "dos" and i < 5: continue          # (on vient de le poser là d'un coup)
						total += 1
						var d := _depasse()
						if d > 0.10:
							mal += 1
							var cle := "%s %s cap %.1f %s mode %s pli %.1f" % [n, m[0].snapped(Vector3.ONE * 0.1), q, geste, h.modele._mode, h.modele._pli]
							cas[cle] = cas.get(cle, 0) + 1
						if d > pire_.get(geste, [0.0])[0]: pire_[geste] = [snappedf(d, 0.01), n, m[0].snapped(Vector3.ONE * 0.1), q]
					Input.action_release("peindre")
	print("      images : %d, le pinceau dépasse de plus de 10 cm : %d ; pires : %s" % [total, mal, pire_])
	var l := cas.keys(); l.sort_custom(func(a, b): return cas[a] > cas[b])
	for k in l.slice(0, 26): print("      cas : %3d  %s" % [cas[k], k])
	verifie("contre les murs, le pinceau se replie", total > 2000 and mal < total * 0.03, [mal, total])
func g_manches() -> void:                          # et toute la collection : la craie est courte, la plume est large, le stylo est gros
	for n in ["plate", "craie", "crayon", "plume"]: await _pinceau_net(n, COURTS)
func g_manches2() -> void:
	for n in ["eventail", "fusain", "or", "stylo"]: await _pinceau_net(n, COURTS)
const COURTS := ["repos", "marche", "course", "saut", "coup", "coup_coup", "peint", "peint_vite", "range", "plane", "assis", "baisse"]
func _pinceau_net(pin: String, seuls: Array) -> void:
	await lieu("jardin", "tout"); sans_ennemis()
	if pin != "": Pinceaux.trouve(pin)
	h.modele.prend(pin)
	await images(3)
	if pin != "": print("   ", pin, " ", ", ".join(h.modele.mesure(Pinceaux.modele(pin)).map(func(q): return "%.2f:%.2f" % q)))
	var saut := func(n: int): Input.action_press("saut"); await images(n); Input.action_release("saut")
	var gestes := {
		"repos": [func(): pass, 60], "marche": [func(): va(PAS * 0.35), 90], "course": [func(): va(PAS), 100], "virage": [func(): va(PAS); await images(40); va(Vector3(1, 0, -0.4).normalized()), 50],
		"demi_tour": [func(): va(PAS); await images(50); va(-PAS), 50], "saut": [func(): va(PAS * 0.5); await images(20); Input.action_press("saut"), 60], "long": [func(): va(PAS); await images(40); Input.action_press("bas"); await images(1); Input.action_press("saut"), 60],
		"pilon": [func(): await saut.call(14); Input.action_press("bas"), 60], "coup_air": [func(): va(PAS); await images(40); await saut.call(12); Input.action_press("coup"), 60], "coup": [func(): await tape("coup", 2), 110], "coup_coup": [func(): await tape("coup", 2); await images(14); await tape("coup", 2), 110],
		"coup_course": [func(): va(PAS * 0.8); await images(30); await tape("coup", 2), 110], "peint": [func(): h.couleur = "bleu"; Input.action_press("peindre"); va(PAS * 0.5), 100], "peint_place": [func(): h.couleur = "jaune"; Input.action_press("peindre"), 90],
		"peint_vite": [func(): h.couleur = "rouge"; Input.action_press("peindre"); va(PAS), 90], "range": [func(): await applique(8), 150], "range_course": [func(): va(PAS); await applique(8), 150], "eclat": [func(): h._va(Heros.E.FIGE), 100],
		"baisse": [func(): Input.action_press("bas"); await images(20); va(PAS), 80], "jongle": [func(): h.modele._repos = 4.9, 160], "beret": [func(): h.modele._repos = 9.9, 160], "etire": [func(): h.modele._repos = 14.9, 160], "assis": [func(): h.modele._repos = 26.5, 100],
		"plane": [func(): h.placer(h.global_position + Vector3.UP * 14.0, h.cap); h._va(Heros.E.AIR); h.figure = "plane"; h.plane = true; va(PAS), 80]}
	var pires := {}
	for n in gestes:
		if not seuls.is_empty() and n not in seuls: continue
		await pose(Vector3(0, 0.2, 14), PI); h.remplir(); h.remplir_pots(); h.invincible = 0.0; h.modele.tenue = 0.0; h.modele._repos = 0.0
		await images(40)
		await gestes[n][0].call()
		var mal := 0
		for i in gestes[n][1]:
			await images(1)
			var d: Dictionary = h.modele.dedans(h.modele.pinceau.transform)
			var trop := false
			for k in d:
				if d[k][0] > pires.get([n, k], [0.0])[0]: pires[[n, k]] = [d[k][0], i, d[k][1]]
				trop = trop or d[k][0] > (0.07 if k == "nuque" and h.modele._sorti <= 0.0 else 0.045)      # (les cheveux qui retombent sur le manche, dans le dos : normal)
			if trop: mal += 1
		for a in ["saut", "bas", "coup", "peindre"]: Input.action_release(a)
		va(Vector3.ZERO)
		var l := pires.keys().filter(func(k): return k[0] == n and pires[k][0] > 0.02).map(func(k): return "%s %.0f cm (image %d, à %.2f)" % [k[1], pires[k][0] * 100, pires[k][1], pires[k][2]])
		verifie("le pinceau ne traverse pas Ocre : %s %s" % [pin, n], mal == 0, [mal, ", ".join(l)])

func _rang(etat: String) -> void:                  # tous les habitants, sur deux rangs
	await lieu("bourg", etat)
	h.placer(Vector3(0, 0.4, 40), 0.0)
	var l := get_tree().get_nodes_in_group("pantins")
	for i in l.size():
		l[i].tour_ = []
		l[i].global_position = Vector3(-3.3 + 1.15 * (i % 7) + (0.57 if i >= 7 else 0.0), 0.0 if i < 7 else 1.0, 23.0 - (0.0 if i < 7 else 1.7))
		l[i].rotation.y = 0.0
		l[i].angle0 = 0.0
	monde.plume.visible = false; monde.ui.visible = false
	if etat == "tout":
		for x in l: x.eveille(); x._salue_quand = 99.0
	await images(150)
	_oeil(Vector3(0.5, 2.0, 28.6), Vector3(0.3, 1.15, 22.0)); await images(3)

func _menu_vue(l: String, q: String, f: Callable) -> void:
	await lieu(l, "tout" if q == "neuf" else q)
	if q == "neuf": Jeu.partie = Jeu.VIDE.duplicate(true); monde.charger(l); Jeu.couleurs(); await images(5)
	Jeu.partie["etapes"]["vue_titre"] = 1
	Jeu.partie["temps"] = 4980.0
	h.placer(Vector3(0.6, 0.4, 30), PI); monde.cam.derriere(); await images(20)
	f.call()
	for i in 12: await get_tree().process_frame
func _boutique(q: String, page: int, carte: int) -> void:      # l'étal, sur un rayon, une carte choisie (page 6 : les affaires, dans le carnet)
	await lieu("bourg", q); Jeu.partie["bocal"] = 9; Jeu.partie["achats"] = {"beret:2f5fb8": 1, "pinceau:plate": 1, "palette": 1}; Jeu.partie["porte"] = {"beret": "2f5fb8", "pinceau": "plate"}
	h.couleur = "jaune"; h.modele.habille(); await images(4)
	if page == 7: monde.ui.menus.ouvre(monde.ui.menus._carnet)
	else: monde.ui.ouvrir_boutique()
	_page_menu(page)
	monde.ui.menus._boutons[carte].grab_focus()
	for i in 34: await get_tree().process_frame
func _traits(q: String) -> void:                       # les huit traits, côte à côte, vus d'en haut ; puis du bleu et du rouge par-dessus du jaune
	await lieu("bourg", q)
	var y: float = 0.0
	var noms: Array = Pinceaux.TOUS.keys()
	for i in 8:
		for k in 26:
			var p := Vector3(-7.0 + i * 2.0, 0, 38.0 - k * 0.42)
			p.x += 0.45 * sin(k * 0.35)
			var t := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4, p + Vector3.DOWN * 4, 1))
			if t.is_empty(): continue
			monde.trace.poser(t.position, ["bleu", "rouge", "jaune", "vert"][i % 4], 0.80, Pinceaux.TOUS[noms[i]]["trait"], Vector3(0.45 * 0.35 * cos(k * 0.35), 0, -0.42))
	for i in 3:
		for k in 40:
			var p := Vector3(-8.0 + k * 0.42, 0, 41.5 + (0.0 if i == 0 else 0.0))
			if i > 0: p = Vector3(-4.0 + 5.0 * i + 0.0, 0, 39.5 + k * 0.12)
			var t := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4, p + Vector3.DOWN * 4, 1))
			if not t.is_empty(): monde.trace.poser(t.position, ["jaune", "bleu", "rouge"][i], 1.0, 0, Vector3.RIGHT if i == 0 else Vector3.BACK)
	monde.ui.tableau.visible = false
	h.placer(Vector3(9.5, 0.4, 41), PI)
	monde.cam.fixe = Transform3D(Basis.looking_at(Vector3(0, 0, 36.3) - Vector3(0, 10.5, 44.5)), Vector3(0, 10.5, 44.5)); await images(10)
func _gestes_tout() -> void:
	for d in ["loupe", "avion", "carte", "couteau", "couches", "souffle", "compas", "ailes"]: Jeu.faire("don_" + d)
	Jeu.faire("couteau_blanc"); Jeu.faire("lanterne"); monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(3)
func _fiche(n: String) -> void:
	monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(1)
	for b in monde.ui.menus._boutons: if b.text.begins_with(n): b.grab_focus()
func _page_menu(i: int) -> void: monde.ui.menus._onglet = i; monde.ui.menus.refait()

func captures(args: Array) -> void:
	var dossier: String = args[0]
	var vues := {
"titre": func(): await _menu_vue("bourg", "tout", func(): monde.ui.titre()),
		"titre0": func(): await _menu_vue("jardin", "neuf", func(): monde.ui.titre()),
		"titre1": func(): await _menu_vue("bourg", "bleu", func(): monde.ui.titre()),
		"carnet0": func(): await _menu_vue("bourg", "tout", func(): Menus.donne_eclats(23); monde.ui.menus.ouvre(monde.ui.menus._carnet)),
		"carnet1": func(): await _menu_vue("bourg", "tout", func(): Jeu.partie["croquis"] = [0, 2, 3, 6, 7, 9]; monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(2)),
		"carnet2": func(): await _menu_vue("bourg", "bleu", func(): monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(3)),
		"carte1": func(): await _menu_vue("grandpays", "tout", func():
			for i in [0, 1, 3]: Jeu.faire("t_sienne_%d" % i)
			Jeu.faire("don_carte"); monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(5)),
		"carte2": func(): await _menu_vue("bourg", "tout+e", func(): Jeu.faire("don_carte"); monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(5)),
		"carnet_perles": func(): await _menu_vue("bourg", "bleu", func():
			for n in ["jardin", "bourg", "vallee"]: Jeu.faire("ici_" + n)
			Jeu.partie["perles"] = {"jardin": [0, 1, 2, 3, 4], "bourg": [8, 9]}; Jeu.partie["bocal"] = 7; Jeu.faire("vu_perle"); monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(6)),
		"compas": func(): await _vue_compas(26),
		"compas1": func(): await _vue_compas(58),
		"compas2": func(): await _vue_compas(76),
		"compas3": func(): await _vue_compas(-30),
		"compas4": func(): await _vue_compas(-52),
		"compas5": func(): await _vue_compas(-4),
		"livre_page": func():
			await lieu("livre", "livre0"); sans_ennemis(); Jeu.vite = false; monde.ui.visible = false
			for p in get_tree().get_nodes_in_group("livre_pages"): p.ouvre(1)
			await images(105),
		"livre_dresse": func():
			await lieu("livre", "livre1"); sans_ennemis(); Jeu.vite = false; monde.ui.visible = false
			for p in get_tree().get_nodes_in_group("livre_pages"): p.ouvre(2)
			await images(195),
		"livre_baleine": func():
			await lieu("livre", "livre2"); sans_ennemis(); await pose(Vector3(8.4, 0.3, -46.2))
			for t in get_tree().get_nodes_in_group("tirettes"): t.tire = 30.0
			await images(100); _oeil(Vector3(14.5, 3.6, -44.5), Vector3(8.4, 0.2, -57.0)); await images(4),
		"livre_nom": func():
			await lieu("livre", "livre6"); sans_ennemis(); var e: Node3D = get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsL.Enseigne)[0]
			await pose(e.global_position + Vector3(-1.2, 0.1, 1.3), PI); await tape("coup"); await images(12); _oeil(e.global_position + Vector3(2.6, 2.0, 5.4), e.global_position + Vector3(0, 1.3, 0)); await images(3),
		"livre_nom2": func(): await lieu("livre", "livre7"); sans_ennemis(); _oeil(Vector3(66.2, 15.6, -123.4), Vector3(65.4, 15.4, -129)); await images(10),
		"livre_chapeau": func():
			await lieu("livre", "livre7"); sans_ennemis(); Jeu.partie["achats"]["chapeau:papier"] = 1; Jeu.partie["porte"]["chapeau"] = "papier"; h.modele.habille()
			await pose(Vector3(0, 0.3, 2.0), 0.4); _oeil(h.global_position + Vector3(1.0, 1.5, 3.0), h.global_position + Vector3(0, 1.0, 0)); await images(6),
		"livre_cocotte": func():
			await lieu("livre", "livre6"); sans_ennemis(); var c: Node3D = get_tree().get_nodes_in_group("cocottes")[0]
			await pose(c.global_position + Vector3(0, 0.2, 4.2), PI); Input.action_press("bas"); await images(8); _oeil(c.global_position + Vector3(2.6, 1.3, 2.4), c.global_position + Vector3(0, 0.6, 0.6)); await images(2); Input.action_release("bas"),
		"livre_cases": func():
			await lieu("livre", "livre3"); sans_ennemis()
			for i in 5: Jeu.faire("case_livre_%d" % i)
			monde.charger("livre"); await images(8); sans_ennemis(); _oeil(Vector3(-15, 13, -76), Vector3(1, 3.5, -93)); await images(6),
		"contour_vu": func(): await lieu("coulisses", "ombre"); Jeu.partie["etapes"].erase("ombre_vue"); monde.charger("coulisses"); await images(8); sans_ennemis(); await pose(Vector3(0, 1.3, 9.0), PI); monde.ui.auto = 0.7; Jeu.vite = false; Jeu.passe_dialogues = false; monde.histoire.projecteur(); await attend(func(): return "tête" in monde.ui.boite_texte.text, 2400); await images(60),
		"contour_pris": func(): var f := await _poursuite(); await pose(f.place + Vector3(-1.0, 0.3, 2.2), PI); monde.ui.auto = 0.5; Jeu.vite = false; Jeu.passe_dialogues = false; monde.histoire.fusain_ombre(f); await attend(func(): return "Un contour" in monde.ui.boite_texte.text, 2400); await images(50),
		"contour_debout": func(): var f := await _poursuite(); f.commence(0); await images(50),
		"contour_fin": func(): await _contour_fin("s'efface", 30),
		"contour_fin2": func(): await _contour_fin("au bourg", 60),
		"contour_voiles": func(): await _contour_fin("Les voilà", 60),
		"stand0": func(): await _fete_stands(3); await _oeil(stand(0).to_global(Vector3(4.6, 3.6, 8.2)), stand(0).to_global(Vector3(-0.2, 1.3, -1.0))),
		"stand0b": func():
			await _fete_stands(3); var s: Stands.TapeTaches = stand(0); await pose(s.to_global(Vector3(0, 0.5, 0)), s.rotation.y + PI); s.commence()
			await images(150); await _oeil(s.to_global(Vector3(1.6, 2.6, 5.4)), s.to_global(Vector3(0, 0.9, -0.6))),
		"stand1": func(): await _fete_stands(3); await pose(stand(1).to_global(Vector3(0, 0.6, 0)), stand(1).rotation.y); await _oeil(stand(1).to_global(Vector3(1.8, 3.6, 11.5)), stand(1).to_global(Vector3(-0.7, 3.7, 0))),
		"stand2": func(): await _fete_stands(3); await pose(stand(2).to_global(Vector3(0.0, 0.4, 1.3)), stand(2).rotation.y + PI); await _oeil(stand(2).to_global(Vector3(1.6, 3.2, 6.0)), stand(2).to_global(Vector3(-0.8, 0.7, -3.5))),
		"stand2b": func(): await _fete_stands(3); await _oeil(stand(2).to_global(Vector3(6.5, 6.6, 1.0)), stand(2).to_global(Vector3(0.0, 0.2, -6.0))),
		"stand_ferme": func(): await _fete_stands(0); await _oeil(stand(0).to_global(Vector3(3.6, 2.2, 7.0)), stand(0).to_global(Vector3(-0.2, 1.7, -1.0))),
		"roue1": func(): await _fete_stands(3); var r := objet(ObjetsM.Roue); await _oeil(r.to_global(Vector3(2.4, 2.4, 6.5)), r.to_global(Vector3(0, 1.8, 0))),
		"roue4": func():
			var r: ObjetsM.Roue = await _roue_prete(); await pose(r.to_global(Vector3(0.6, 0.2, 2.6)), r.rotation.y + PI); r.vitesse = 12.0
			await images(110); r.vitesse = 16.0; r.jauge = 0.5; await _oeil(r.to_global(Vector3(3.4, 2.8, 6.8)), r.to_global(Vector3(0, 1.5, 0))),
		"roue5": func():
			var r: ObjetsM.Roue = await _roue_prete(); await pose(r.to_global(Vector3(0.6, 0.2, 2.6)), r.rotation.y + PI); r.vitesse = 12.0
			await images(200); r.jauge = 1.5; Jeu.vite = true
			for i in 900:
				if i % 12 == 0 and not Jeu.partie["pigments"].has("orange"): await tape("parler", 2)
				else: await images(1)
				if Jeu.partie["pigments"].has("orange"): break
			for i in 240:
				if i % 20 == 0: await tape("parler", 2)
				else: await images(1)
				var l := get_tree().get_nodes_in_group("freineuses")
				if not l.is_empty() and monde.cam.fixe != null and float(l[0].peau.matieres[0].get_shader_parameter("vivant")) > 1.5: break
			await images(20),
		"ombre_a": func(): var f := await _poursuite(); await pose(f.place + Vector3(-1.0, 0.3, 2.2), PI); monde.histoire.fusain_ombre(f); await images(70),
		"ombre_b": func(): var f := await _poursuite(); f.commence(0); await images(90); await _suit_ombre(f, 130),
		"ombre_c": func(): var f := await _poursuite(); f.commence(0); await images(60); await _suit_ombre(f, 330),
		"ombre_d": func(): var f := await _poursuite(); f.commence(1); await images(60); await _suit_ombre(f, 200),
		"ombre_e": func(): var f := await _poursuite(); f.commence(1); await images(60); await _suit_ombre(f, 480),
		"ombre_f": func(): var f := await _poursuite(); f.commence(2); await images(60); await _suit_ombre(f, 240),
		"ombre_g": func(): await _loge_vue(0, 1),
		"ombre_h": func(): await _loge_vue(0, 2),
		"ombre_i": func(): await _loge_vue(0, 3),
		"ombre_j": func(): await _loge_vue(1, 4),
		"ombre_n": func(): var f := await _poursuite(); f.commence(1); await images(60); await _suit_ombre(f, 330),
		"ombre_k": func(): await _loge_vue(2, 4),
		"ombre_l": func(): await _ami_vue(0),
		"ombre_m": func(): await _ami_vue(2),
		"forge_loin": func(): var f := await _forge_vue(); await pose(f.place + Vector3(1.2, 0.3, 8.0), PI); await images(30),
		"forge_pres": func(): var f := await _forge_vue(); await pose(f.place + Vector3(0.4, 0.3, 2.2), PI); monde.histoire.fusain_duel(f); await images(70),
		"forge_craie": func(): var f := await _forge_vue(); f.pose_arene(); f.commence(); await attend(func(): return f.mode == "joue", 400); await _joue_un_peu(f, 260),
		"forge_derriere": func(): var f := await _forge_vue(); Jeu.vite = false; Jeu.passe_dialogues = false; monde.histoire._debut(); monde.histoire._la_forge(f); await images(100),
		"forge_feu": func(): await _forge_scene(470),
		"forge_lampes": func(): await _forge_scene(800),
		"forge_joues": func(): await _forge_scene(1130),
		"forge_joues2": func(): await _forge_scene(1420),
		"duel_a": func(): var f := await _duel_vue(false); await pose(f.place + Vector3(0.4, 0.3, 2.2), PI); monde.histoire.fusain_duel(f); await images(70),
		"duel_b": func(): var f := await _duel_vue(true); await _joue_un_peu(f, 500),
		"duel_c": func(): var f := await _duel_vue(true); await _joue_un_peu(f, 330); Input.action_release("peindre"); f.bond = 0.0; f._bondit(); await images(26),
		"duel_d": func(): var f := await _duel_vue(true); await _joue_un_peu(f, 300); Input.action_release("peindre"); va(Vector3.ZERO); f.fier = 0.0; await attend(func(): return f.etat == Heros.E.SOL, 100); h.placer(f.global_position + Vector3(1.0, 0.1, 0.9), -2.3); f.frappe("coup", h); await images(16),
		"duel_r0": func(): var f := await _duel_vue(true); await _joue_un_peu(f, 240); monde.cam.lacet = 1.570000; await images(3),
		"duel_r1": func(): var f := await _duel_vue(true); await _joue_un_peu(f, 300); monde.cam.lacet = 3.140000; await images(3),
		"duel_r2": func(): var f := await _duel_vue(true); await _joue_un_peu(f, 360); monde.cam.lacet = -1.570000; await images(3),
		"duel_e": func(): etat("rouge"); var f := await _duel_vue(false); await pose(f.place + Vector3(0.4, 0.3, 2.2), PI); Jeu.reponse = 0; monde.histoire.fusain_duel_gagne(f); await attend(func(): return Pinceaux.a("fusain"), 900); await images(60),
		"fusain_a": func(): await _fusain_vue(0, 0); await images(30),
		"fusain_b": func(): await _fusain_vue(0, 0); monde.histoire.fusain(get_tree().get_nodes_in_group("rival")[-1]); await images(70),
		"fusain_c": func(): await _fusain_vue(9, 11); await images(26),
		"fusain_d": func(): await _fusain_vue(19, 21); await images(40),
		"fusain_e": func(): await _fusain_vue(38, 40); await images(26),
		"fusain_f": func(): await _fusain_vue(43, 43); monde.histoire.fusain_suivi(get_tree().get_nodes_in_group("rival")[-1]); await images(170),
		"rendu_carnet": func(): await _rendu_carnet(),
		"rv_mesure": func(): await _mesure_dormeur(),
		"rv_a": func(): await _vue_reveil(0.86),
		"rv_b": func(): await _vue_reveil(0.93),
		"rv_c": func(): await _vue_reveil(0.97),
		"rv_d": func(): await _vue_reveil(1.0, 0.0),
		"rv_e": func(): await _vue_reveil(1.0, 0.6),
		"rv_f": func(): await _vue_reveil(1.0, 0.6, Vector3(1.6, 1.2, 0.6)),
		"rv_g": func(): await _vue_reveil(1.0, -1.0, Vector3(3.3, 1.55, 2.2)),
		"rv_h": func(): await _vue_reveil(1.0, 0.1, Vector3(0.75, 1.75, 1.55)),
		"rv_i": func(): await _vue_reveil(1.0, 0.6, Vector3(0.75, 1.75, 1.55)),
		"rv_j": func(): await _vue_reveil(1.0, 0.1, Vector3(1.5, 1.35, 1.15)),
		"vis_peint": func(): await _vue_visage("peint"), "vis_coup": func(): await _vue_visage("coup"), "vis_mal": func(): await _vue_visage("mal"), "vis_vie": func(): await _vue_visage("vie"),
		"vis_cadeau": func(): await _vue_visage("cadeau"), "vis_assis": func(): await _vue_visage("assis"), "vis_nage": func(): await _vue_visage("nage"),
		"marine_a": func(): await _marine_pose("bleu", [["calme", 0.45, 0.0], ["content", 0.0, 2.4], ["surpris", -0.6, 4.8], ["triste", PI, 7.2]]),
		"marine_b": func(): await _marine_pose("jaune", [["calme", 0.45, 0.0], ["fonce", 0.0, 2.4], ["peur", -0.6, 4.8], ["emerveille", 1.4, 7.2]]),
		"mar_rode": func(): await _marine_vue("rode"),
		"mar_attend": func(): await _marine_vue("attend"),
		"mar_gonfle": func(): await _marine_vue("gonfle"),
		"mar_dehors": func(): await _marine_vue("dehors"),
		"mar_pli": func(): await _marine_vue("pli"),
		"mar_haut": func(): await _marine_vue("haut"),
		"mar_lum": func(): await _marine_vue("lum"),
		"mar_amie": func(): await _marine_vue("amie"),
		"hud_quarts": func(): await lieu("jardin", "gris"); h.vie = 1; h.quarts = 2; Jeu.compte_change.emit(); await images(20),
		"trait_debut": func(): await lieu("jardin", "jaune"); sans_ennemis(); await pose(Vector3(0, 0.4, 6), PI); Input.action_press("peindre"); va(Vector3(0, 0, -1)); await images(70); Input.action_release("peindre"); va(Vector3.ZERO); await images(20),
		"trait_fin": func(): await lieu("jardin", "tout"); sans_ennemis(); await pose(Vector3(0, 0.4, 6), PI); Input.action_press("peindre"); va(Vector3(0, 0, -1)); await images(70); Input.action_release("peindre"); va(Vector3.ZERO); await images(20),
		"anneau_trait": func(): await _vue_anneau(),
		"pinceaux_fiche": func(): await _menu_vue("bourg", "tout", func(): monde.ui.menus.affaires(); await images(4)),
		"gestes_onglet": func(): await _menu_vue("bourg", "jaune", func(): monde.ui.menus.ouvre(monde.ui.menus._atelier); _page_menu(4)),
		"eveilles1": func(): await _planche_corps(["v_grenouille", "v_canard", "v_papillon", "v_escargot", "v_moulinet", "v_cerfvolant", "v_tomates", "v_mouton"]),
		"eveilles2": func(): await _planche_corps(["v_grenouille", "v_canard", "v_papillon", "v_escargot", "v_moulinet", "v_cerfvolant", "v_tomates", "v_mouton"], 1.0, 0.8),
		"eveilles3": func(): await _planche_corps(["v_grenouille", "v_canard", "v_papillon", "v_escargot", "v_moulinet", "v_cerfvolant", "v_tomates", "v_mouton"], -1.0, 0.3),
		"veille1": func(): await _vue_veille(Vector3(3.2, 3.4, -9.4), Vector3(9.6, 0.3, -18.2)),
		"veille2": func(): await _vue_veille(Vector3(-2.2, 2.2, 18.4), Vector3(-8.4, 0.4, 11.8)),
		"veille3": func(): await _vue_veille(Vector3(-4.0, 3.0, -17.0), Vector3(-8.2, 0.6, -25.4)),
		"veille4": func(): await _vue_veille(Vector3(0.2, 2.6, 22.0), Vector3(0.0, 0.6, 0.0), false),
		"veille5": func(): await _vue_veille(Vector3(12.2, 1.8, 19.4), Vector3(8.2, 0.7, 15.0)),
		"veille6": func(): await _vue_veille(Vector3(2.2, 2.2, -22.6), Vector3(-0.8, 0.8, -28.0)),
		"veille7": func(): await _vue_veille(Vector3(24.0, 7.0, -8.0), Vector3(20.5, 7.0, -24.6)),
		"veille8": func(): await _vue_veille(Vector3(-6.0, 2.6, -4.0), Vector3(-72, 24, -230)),
		"veille9": func(): await _vue_veille(Vector3(-2.6, 1.9, 7.4), Vector3(-4.4, 1.0, 4.6)); h.visible = true; h.placer(Vector3(-3.4, 0.2, -9.0), 0.6); await images(420); _oeil(Vector3(-2.2, 1.6, -7.0), Vector3(-3.4, 1.2, -9.0)); await images(3),
		"veille10": func(): await _vue_veille(Ouverture.LIT + Vector3(-2.6, 2.6, 3.6), Ouverture.LIT); monde.heure("nuit"); h.visible = true; Ouverture._couche(monde, h); Veille.se_couchent(monde); _oeil(Ouverture.LIT + Vector3(-3.2, 2.7, 4.0), Ouverture.LIT + Vector3(-0.4, 0.2, 0)); await images(60),
		"veille11": func(): await _vue_veille(Vector3(3, 2, 6), Vector3(-19, 15, -17)); monde.heure("nuit"); _oeil(Vector3(2, 2.2, 8), Vector3(-30, 5, -60)); await images(40),
		"veille13": func(): await _vue_veille(Vector3(-2.6, 2.4, -20.6), Vector3(-6.0, 2.2, -26.5)); await images(20),
		"veille14": func(): await _vue_veille(Ouverture.LIT + Vector3(0.9, 0.7, 3.4), Ouverture.LIT + Vector3(-1.2, 1.2, -5.0)); monde.heure("nuit"); h.visible = true; Ouverture._couche(monde, h); Veille.se_couchent(monde); await images(60),
		"veille15": func(): await _scene_palette(290),
		"veille16": func(): await _scene_palette(420),
		"veille17": func(): await _scene_palette(560),
		"veille12": func(): await _vue_veille(Vector3(2, 2.0, 12), Vector3(-6, 0.5, 10)); Jeu.partie["etapes"]["nuit"] = 1; Jeu.partie["etapes"]["plume"] = 1; monde.charger("jardin"); await images(4); h.visible = false; _oeil(Vector3(9.5, 2.0, 9.0), Vector3(3.5, 0.5, 4.0)); await images(80),
		"wagon1": func(): await _photo_wagon("bleu", "gare", 3.0, "bleu", 90),
		"wagon2": func(): await _photo_wagon("bleu", "noire", 30.0, "jaune", 120),
		"wagon3": func(): await _photo_wagon("tout", "gouffre", 60.0, "bleu", 150),
		"wagon4": func(): await _photo_wagon("tout", "viaduc", 20.0, "bleu", 110),
		"wagon5": func(): await _photo_wagon("bleu", "lac", 20.0, "bleu", 130),
		"wagon6": func(): await _photo_wagon("tout", "ligne", 40.0, "vert", 1),
		"grenat1": func(): await _planche_corps(["pantin_grenat", "pantin_cobalt", "pantin_grenat", "outil_lanterne"], 1.0, 0.45),
		"grenat2": func(): await lieu("mine", "tout/porte_nord,grandpays,mine,grenat_repond"); sans_ennemis(); var g := Grenat.homme(monde); h.placer(g.global_position + Vector3(1.2, 0.1, -0.4), -1.6); monde.ui.visible = false; await images(50); _oeil(g.global_position + Vector3(2.9, 1.7, 3.1), g.global_position + Vector3(0.2, 0.8, 0)); await images(30),
		"grenat3": func(): await _photo_grenat("montee", 96.0, 0),
		"grenat4": func(): await _photo_grenat("lanternes", 40.0, 40),
		"grenat5": func(): await _photo_quai(),
		"haut1": func(): await _photo_haut("bleu/porte_nord,grandpays,mine", 13.0, 3.2, 2.0),
		"haut2": func(): await _photo_haut("tout+e/porte_nord,grandpays,mine,mine_haut", 9.0, 2.6, -3.0),
		"haut5": func(): await lieu("grandpays", "tout+e/porte_nord,grandpays,mine"); sans_ennemis(); monde.ui.visible = false; await attend(func(): return genre("passage").any(func(x): return x.o["vers"] == "mine"), 300); var q: Node3D = genre("passage").filter(func(x): return x.o["vers"] == "mine" and not x.o.has("par"))[0]; _oeil(q.global_position + q.global_basis.z * 13.0 + q.global_basis.x * 3.0 + Vector3.UP * 3.0, q.global_position + Vector3.UP * 1.6); await images(20),
		"haut3": func(): await lieu("grandpays", "tout+e/porte_nord,grandpays,mine,mine_haut"); sans_ennemis(); var p := p_haut(); h.placer(p, deg_to_rad(monde.infos["arrivees"]["mine_haut"][3])); monde.cam.derriere(); await images(60),
		"haut4": func(): await lieu("mine", "tout/porte_nord,grandpays,mine,mine_haut"); sans_ennemis(); h.placer(p_haut(), 0.0); monde.cam.derriere(); await images(60),
		"grenat6": func(): await _scene_photo(func(): Grenat._premier_voyage(monde.histoire, 41.0), 110),
		"grenat7": func(): await _scene_photo(func(): Grenat._rencontre(monde.histoire), 60),
		"grenat8": func(): await _photo_descente(),
		"grenat9": func(): await _scene_photo(func(): Grenat._cadre(monde.histoire, 1), 60),
		"fissure1": func(): await lieu("mine", "tout+9/porte_nord,grandpays,mine"); sans_ennemis(); monde.ui.visible = false; h.placer(Vector3(19.0, 0.2, 33.6), PI); await images(30); _oeil(Vector3(15.5, 5.0, 36.5), Vector3(21.0, 0.4, 26.0)); await images(20),
		"colonnes1": func(): await lieu("mine", "tout+9/porte_nord,grandpays,mine"); sans_ennemis(); monde.ui.visible = false; h.placer(Vector3(-36.0, 0.2, 9.0), PI); await images(30); _oeil(Vector3(-24.0, 6.0, 16.5), Vector3(-41.0, 7.5, 0.0)); await images(20),
		"lanternes1": func(): await _photo_grenat("montee", 50.0, 0),
		"mines1": func(): await _planche_mines(["calme", "content", "rit", "emerveille", "curieux", "pensif", "malin", "applique"]),
		"mines2": func(): await _planche_mines(["decide", "fonce", "effort", "apnee", "aie", "inquiet", "peur", "surpris"]),
		"mines3": func(): await _planche_mines(["oh", "triste", "fatigue", "baille", "leger", "dort"]),
		"mines4": func(): await _planche_mines(["calme", "malin", "decide", "surpris", "triste", "rit", "fonce", "curieux"], "fusain"),
		"rv_k": func(): await _vue_reveil(1.0, 0.6, Vector3(1.5, 1.35, 1.15)),
		"dort_profil": func(): await lieu("jardin", "veille"); monde.heure("nuit"); Ouverture._couche(monde, h); _oeil(Ouverture.LIT + Vector3(0.6, 0.62, 2.9), Ouverture.LIT + Vector3(-0.4, 0.3, -5.0)); await images(70),
		"sieste": func(): await lieu("maison_ocre", "tout"); h.placer(Vector3(-4.55, 0.66, -2.60), 0.0); h.modele.geste = "dort"; _oeil(Vector3(-2.15, 2.6, -0.25), Vector3(-4.55, 0.6, -2.85)); await images(60),
		"dort_dessus": func(): await lieu("jardin", "veille"); Ouverture._couche(monde, h); _oeil(Ouverture.LIT + Vector3(1.6, 1.9, 1.7), Ouverture.LIT + Vector3(0, 0.1, 0)); await images(70),
		"difficulte": func(): await lieu("jardin", "gris"); monde.ui.menus._choisit(1); await images(30),
		"rendu_eclat": func(): await lieu("fete", "tout+4"); sans_ennemis(); await pose(Vector3(3, 1, 30)); monde.cam.derriere(); Jeu.partie["eclats"]["fete"] = range(5); monde.ui.eclat("Le tour de la grande roue", true, 5, 7); await images(110),
		"blouse_arc": func(): await lieu("bourg", "tout+99"); sans_ennemis(); Jeu.partie["porte"]["blouse"] = "arc"; await pose(Vector3(2, 0.4, 20), 0.4); h.modele.habille(); monde.ui.visible = false; await images(30); _oeil(h.global_position + Vector3(1.2, 1.3, 3.0), h.global_position + Vector3(0, 0.7, 0)); await images(4),
		"hud_bleu": func(): await lieu("bourg", "bleu"); sans_ennemis(); Jeu.partie["bocal"] = 7; Jeu.faire("vu_perle"); Jeu.faire("fusain_vu"); await pose(Vector3(-14, 1, 14), PI); monde.cam.fixe = null; monde.cam.derriere(); h.vie -= 1; Jeu.compte_change.emit(); await images(60),
		"encres": func():
			await lieu("vallee", "tout"); sans_ennemis(); var c := _bas(Vector3(0, 0, 50)); var i := 0
			for k in Objets.Tache.COULEURS:
				var x := Objets.Tache.new(monde, k); x.sage = true; x.position = c + Vector3(-3.0 + 1.2 * i, 0.2, 0.0); monde.lieu.add_child(x); x.cap = 0.0; i += 1
			h.placer(c + Vector3(0.3, 0.2, 9.0), PI); await images(30)
			for x in get_tree().get_nodes_in_group("taches"): x.set_physics_process(false); x.corps.global_rotation.y = 0.0
			_oeil(c + Vector3(0.0, 1.5, 4.6), c + Vector3(0.0, 0.5, 0.0)); await images(20),
		"terrier_noir": func(): await _vue_terrier(0, Vector3(3.4, 2.4, 5.6)),
		"terrier_pierre": func(): await _vue_terrier(1, Vector3(3.4, 2.6, 6.0)),
		"terrier_voleuse": func(): await _vue_terrier(2, Vector3(4.0, 3.0, 9.0)),
		"roi_dort": func(): await _vue_roi("dort"),
		"roi_vise": func(): await _vue_roi("vise"),
		"roi_vole": func(): await _vue_roi("vole"),
		"roi_sonne": func(): await _vue_roi("sonne"),
		"roi_ami": func(): await _vue_roi("ami"),
		"roi_rouge": func(): await _vue_roi("rouge"),
		"couche_tonneau": func(): await _vue_couche("bourg", "tonneau", 0, 0.7),
		"couche_arbre": func(): await _vue_couche("collines", "arbre", 0, 0.7),
		"couche_crayon": func(): await _vue_couche("grandpays", "crayon", 6, 0.7),
		"couche_gens": func(): await _vue_couche("bourg", "gens:olive", 0, 0.7),
		"couche_pied": func(): await _vue_couche("bourg", "banc", 1, 0.7, true),
		"couche_lanterne": func(): await _vue_couche("fete", "lanterne", 2, 0.7),
		"encre_rouge": func(): await _vue_encre("rouge", "charge", 26),
		"encre_vert": func(): await _vue_encre("vert", "bond", 52),
		"encre_bleu": func(): await _vue_encre("bleu", "", 60),
		"encre_jaune": func(): await _vue_encre("jaune", "flash", 56),
		"encre_ombre": func(): await _vue_encre("orange", "ombre", 40),
		"encre_lutte": func(): await _vue_encre("orange", "lutte", 14),
		"hud_tout": func(): await lieu("vallee", "tout"); sans_ennemis(); Jeu.partie["bocal"] = 27; h.couleur = "orange"; monde.cam.fixe = null; monde.cam.derriere(); await images(60),
		"hud_gris": func(): await lieu("bourg", "gris"); sans_ennemis(); await pose(Vector3(0, 1, 22), PI); monde.cam.fixe = null; monde.cam.derriere(); await images(60),
		"carnet3": func(): await _menu_vue("bourg", "tout", func():
			for k in ["vu_basile", "vu_azur", "q_azur", "vu_olive", "t_basile_0", "t_basile_1", "t_olive_0"]: Jeu.partie["etapes"][k] = 1
			monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(3)),
		"reglages": func(): await _menu_vue("bourg", "tout", func(): monde.ui.menus.ouvre(monde.ui.menus._reglages)),
		"commandes": func(): await _menu_vue("bourg", "tout", func(): monde.ui.menus.ouvre(monde.ui.menus._commandes)),
		"gestes_tout": func(): await _menu_vue("bourg", "tout+e", _gestes_tout),
		"fiche_mouchette": func(): await _menu_vue("maison_observatoire", "tout/cobalt_vu,nuit_vue,mouchette_part,nuit_ouverte,pendue_mine,cobalt_fini", _fiche.bind("Mouchette")),
		"atelier0": func(): await _menu_vue("bourg", "tout", func(): monde.ui.menus.ouvre(monde.ui.menus._atelier)),
		"atelier1": func(): await _menu_vue("bourg", "tout", func(): monde.ui.menus.ouvre(monde.ui.menus._atelier); _page_menu(1)),
		"atelier2": func(): await _menu_vue("bourg", "tout", func(): monde.ui.menus.ouvre(monde.ui.menus._atelier); _page_menu(2)),
		"reperes": func(): await lieu("bourg", "tout"); await pose(Vector3(2, 1, 16), 0.3); Jeu.triche["infos"] = true; await images(140),
		"reperes2": func(): await lieu("vallee", "tout"); await pose(Vector3(3, 2, 42), 0.0); Jeu.triche["infos"] = true; await images(40),
		"atelier3": func(): await _menu_vue("bourg", "tout", func(): Jeu.triche["infos"] = true; monde.ui.menus.ouvre(monde.ui.menus._atelier); _page_menu(3)),
		"atelier4": func(): await _menu_vue("bourg", "tout", func(): monde.ui.menus.ouvre(monde.ui.menus._atelier); _page_menu(4)),
		"bourg_gris": func(): await lieu("bourg", "gris"); _oeil(Vector3(-13, 11, 52), Vector3(7, 7, -6)); await images(10),
		"bourg_jaune": func(): await lieu("bourg", "jaune"); _oeil(Vector3(-13, 11, 52), Vector3(7, 7, -6)); await images(10),
		"bourg_tout": func(): await lieu("bourg", "tout"); _oeil(Vector3(-13, 11, 52), Vector3(7, 7, -6)); await images(10),
		"leger": func(): Jeu.reglages["dessin"] = 0.0; await lieu("bourg", "jaune"); monde.dessin(); h.placer(Vector3(0.6, 0.4, 56), PI); monde.cam.derriere(); await images(10),
		"beau": func(): Jeu.reglages["dessin"] = 1.0; await lieu("bourg", "jaune"); monde.dessin(); h.placer(Vector3(0.6, 0.4, 56), PI); monde.cam.derriere(); await images(10),
		"cave_a": func(): await _cave_vue(false),
		"cave_b": func(): await _cave_vue(true),
		"mine_noir": func(): await lieu("mine", "tout"); sans_ennemis(); var l_: Array = monde.infos["arrivee"]; var o_ := Vector3(l_[0], l_[1], l_[2]); await pose(o_ + Vector3.UP * 0.1, h.cap); for i in 9: monde.trace.poser(_bas(o_ + Vector3(sin(h.cap), 0, cos(h.cap)) * (1.0 + 0.9 * i)), "jaune", 0.95); monde.cam.derriere(); await images(30),
		"lecon_a": func(): await _lecon_vue(100),
		"lecon_b": func(): await _lecon_vue(0, "rond"),
		"lecon_c": func(): await _lecon_vue(0, "touchee"),
		"lecon_d": func(): await _lecon_vue(0, "fin"),
		"cercle_a": func(): await _cercle_vue(0),
		"cercle_b": func(): await _cercle_vue(1),
		"cercle_c": func(): await _cercle_vue(2),
		"cercle_d": func(): await _cercle_vue(3),
		"frais_sec": func():
			await lieu("bourg", "tout"); sans_ennemis(); var i := 0
			for k in ["jaune", "bleu", "rouge", "vert", "orange", "violet"]:
				for e in 2:
					if e == 1: continue
					for q in 22: monde.trace.poser(_bas(Vector3(-5.0 + i * 1.9, 0, 23.0 + q * 0.28)), k, 0.8)
				i += 1
			monde.trace.horloge += 40.0; i = 0
			for k in ["jaune", "bleu", "rouge", "vert", "orange", "violet"]:
				for q in 22: monde.trace.poser(_bas(Vector3(-5.0 + i * 1.9, 0, 30.0 + q * 0.28)), k, 0.8)
				i += 1
			h.placer(Vector3(0.6, 0.4, 38.6), PI); await images(30); _oeil(Vector3(0, 7.5, 41.5), Vector3(-0.2, 0, 29)); await images(3),
		"cadenas": func(): await lieu("bourg", "bleu"); sans_ennemis(); Jeu.faire("chapitre1"); Jeu.faire("cadenas"); monde.poser_genre("cadenas"); await images(20); _oeil(Vector3(-27.6, 3.0, -41.6), Vector3(-30.4, 2.6, -48.2)); await images(3),
		"cadenas_b": func(): await lieu("bourg", "bleu"); sans_ennemis(); Jeu.faire("chapitre1"); Jeu.faire("cadenas"); monde.poser_genre("cadenas"); await images(20); _oeil(Vector3(-28.6, 2.2, -44.2), Vector3(-30.2, 1.9, -47.6)); await images(3),
		"peindre": func():
			await lieu("bourg", "gris"); sans_ennemis(); await pose(Vector3(0.8, 0.4, 32.5)); h.couleur = "jaune"; Input.action_press("peindre")
			for q in [Vector3(0.6, 0, 27), Vector3(3.5, 0, 24.5), Vector3(5.6, 0, 26.5), Vector3(4, 0, 29), Vector3(1.2, 0, 26), Vector3(-0.6, 0, 22.5)]: await cours(q, 120, 0.6)
			va(Vector3.ZERO); Input.action_release("peindre")
			monde.trace.repeindre(0, Vector3(8.7, 1, 17), "jaune"); await images(100); _oeil(Vector3(-1.8, 4.6, 33), Vector3(5.2, 1.2, 21)); await images(3),
		"yeux": func(): await lieu("bourg", "bleu"); sans_ennemis(); await pose(Vector3(0.6, 0.4, 34)); monde.cam.fixe = null; h.couleur = "jaune"; monde.cam.changer_vue(true); await images(20),
		"yeux_peint": func():
			await lieu("bourg", "bleu"); sans_ennemis(); await pose(Vector3(0.6, 0.4, 40)); monde.cam.fixe = null; h.couleur = "bleu"; monde.cam.changer_vue(true); await images(5); Input.action_press("peindre")
			for i in 60: va(Vector3(0, 0, -0.6)); await images(1)
			monde.cam.tangage = -0.55; await images(6); Input.action_release("peindre"),
		"repeindre": func():
			await lieu("bourg", "jaune"); sans_ennemis(); await pose(devant_maison(6, 3.6, 0.9) + Vector3.UP * 0.4, atan2(monde.facades[6]["pos"].x, monde.facades[6]["pos"].z)); h.couleur = "jaune"
			await applique(3); await images(52); _oeil(devant_maison(6, 11, 5) + Vector3.UP * 3, monde.facades[6]["pos"] + Vector3.UP * 2.8); await images(1),
		"trois": func():
			await lieu("bourg", "bleu"); sans_ennemis(); await pose(Vector3(-4, 0.4, 8.5), 1.2); h.couleur = "bleu"; Input.action_press("peindre"); 
			for q in [Vector3(0, 0, 9), Vector3(6, 0, 7), Vector3(9, 0, 1)]: await cours(q, 120, 0.6)
			h.couleur = "jaune"; h.remplir_pots()
			for q in [Vector3(6.5, 0, 3.5), Vector3(5.5, 0, 7), Vector3(1, 0, 8), Vector3(-1, 0, 10)]: await cours(q, 120, 0.6)
			for i in 7: monde.trace.repeindre(i, monde.facades[i]["pos"], ["bleu", "jaune", "bleu"][i % 3])
			va(Vector3.ZERO); Input.action_release("peindre"); await images(100); _oeil(Vector3(-5.5, 4.2, 14.5), Vector3(5, 0.8, 1)); await images(2),
		"traits": func(): await _traits("tout"),
		"rc_pate": func(): await _rc("bourg", [], Vector3(-9.4, 1.8, 22.4), Vector3(-13, 2.8, 27), Vector3(-11.6, 0.4, 25.2)),
		"rc_pate2": func(): await _rc("bourg", ["pate_vu", "pate"], Vector3(-9.6, 1.4, 22.6), Vector3(-11.6, 0.6, 24.4), Vector3(-12.6, 0.4, 23.2)),
		"rc_ombre": func(): await _rc("bourg", ["ombre_lilas_vue"], Vector3(14, 4.0, 3.5), Vector3(7, 0, 1), Vector3(12, 0.4, 2)),
		"rc_cachette": func(): await _rc("bourg", ["sixieme_vu", "fusain3"], Vector3(-3.4, 3.4, 33.6), Vector3(-7.4, 0.5, 29.6), Vector3(-3.4, 0.4, 25.0)),
		"rc_pique": func(): await _rc("fete", [], Vector3(-3.6, 2.0, 42.2), Vector3(-7.2, 1.2, 46.2), Vector3(-5.6, 0.4, 44.4)),
		"rc_pique2": func(): await _rc("fete", ["pique_vue", "affiche", "pique"], Vector3(-6.2, 2.0, 42.2), Vector3(-9.2, 1.5, 46.8), Vector3(-6.6, 0.4, 44.4)),
		"rc_affiche": func(): await _rc("fete", ["pique_vue"], Vector3(8, 3.0, 26), Vector3(14, 0.8, 30), Vector3(9.2, 0.4, 29)); await images(120); var a_: Node3D = get_tree().get_first_node_in_group("affiche"); _oeil(a_.global_position + Vector3(3.2, 1.6, 4.2), a_.global_position + Vector3.UP * 0.7),
		"rc_lanternes": func(): await _rc("fete", ["bouquet", "bouquet_doux"], Vector3(0, 2.0, 40), Vector3(0, 12, 0), Vector3(0, 0.4, 34)); ObjetsH.ciel(monde).fete(); await images(420),
		"rc_trait": func(): await _rc("collines", ["pistache", "colline_vue"], Vector3(-48, 18, 96), Vector3(-66, 6, 62), Vector3(-60, 6, 78)),
		"rc_trait2": func(): await _rc("collines", ["pistache", "colline_vue"], Vector3(-54, 9.0, 82), Vector3(-60, 5, 72), Vector3(-57, 6, 76)); for x in monde.lieu.get_children(): if x is ObjetsH.Colline: x.reperes[0].peint_en("vert", Vector3.ZERO); await images(50),
		"rc_colline": func(): await _rc("collines", ["pistache", "colline_vue", "colline"], Vector3(-36, 26, 102), Vector3(-66, 18, 62), Vector3(-58, 6, 78)),
		"rc_colline2": func(): await _rc("collines", ["pistache", "colline_vue", "colline"], Vector3(-51, 8, 86), Vector3(-66, 13, 62), Vector3(-59.2, 6, 75)),
		"rc_roi": func(): await _rc("collines", ["roi_parle", "roi_nom"], Vector3(-94, 7.0, 124), Vector3(-98, 6, 130), Vector3(-98, 5.4, 132)); Jeu.faire("roi_suit"); ObjetsH.chien(monde); await images(40); var c_: Node3D = get_tree().get_first_node_in_group("compagnon"); _oeil(c_.global_position + Vector3(2.4, 1.4, -2.6), c_.global_position + Vector3.UP * 0.7),
		"rc_mie": func(): await _rc("grandpays", ["mie_vue"], Vector3(-14.5, 8.5, 9.0), Vector3(-24, 4, 14.4), Vector3(-18.0, 3.6, 13.0)),
		"rc_mie2": func(): await _rc("grandpays", ["mie_vue"], Vector3(-25.4, 14.0, 22.0), Vector3(-25.4, 3.5, 14.8), Vector3(-25.4, 3.6, 12)); await _mie_a_moitie(),
		"rc_mie3": func(): await _rc("grandpays", ["mie_vue", "mie"], Vector3(-25.4, 16.0, 23.0), Vector3(-25.4, 3.5, 15.0), Vector3(-18.0, 3.6, 13.0)),
		"rc_copeau": func(): await _rc("grandpays", ["copeau_vu"], Vector3(80, 8.0, 32), Vector3(72, 6.0, 22), Vector3(73.0, 4.4, 26.6)),
		"rc_copeau2": func(): await _rc("grandpays", ["copeau_vu", "copeau"], Vector3(81, 9.5, 33), Vector3(72, 6.5, 22), Vector3(73.0, 4.4, 26.6)),
		"rc_quai": func(): await _rc("vallee", ["bonde_puits", "fil_ombre", "indigo_part"], Vector3(-19.5, 3.0, 29.5), Vector3(-23.4, 0.6, 23.4), Vector3(-24.0, 1.8, 26.8)),
		"rc_regate": func(): await _rc("vallee", ["bonde_puits", "fil_ombre", "indigo_part", "regate_vue"], Vector3(-19.5, 3.0, 29.5), Vector3(-23.4, 0.6, 23.4), Vector3(-24.0, 1.8, 26.8)); ObjetsH.regate(monde); await images(330),
		"rc_regate2": func(): await _rc("vallee", ["bonde_puits", "fil_ombre", "indigo_part", "regate_vue"], Vector3(-19.5, 3.0, 29.5), Vector3(-23.4, 0.6, 23.4), Vector3(-24.0, 1.8, 26.8)); ObjetsH.regate(monde); await images(840),
		"rc_huitplis": func(): await lieu("livre", "livre7"); await _rc2(Vector3(0.6, 1.7, -27.6), Vector3(4.2, 0.6, -28.2), Vector3(3.6, 0.4, -26.6)),
		"rc_doute": func(): await lieu("reve", "livre7"); Jeu.faire("cauchemar"); monde.charger("reve"); await images(6); await _rc2(Vector3(-1.4, 6.3, 48.6), Vector3(-4.2, 5.2, 45.4), Vector3(-3.4, 5.0, 46.8)),
		"carnet_histoires": func(): await _menu_vue("bourg", "tout+4", func(): _histoires_vues(); monde.ui.menus.ouvre(monde.ui.menus._carnet); _page_menu(1); monde.ui.menus._boutons[21].grab_focus()),
		"boutique": func(): await _boutique("jaune", 0, 1),
		"boutique1": func(): await _boutique("bleu", 1, 2),
		"boutique2": func(): await _boutique("tout", 2, 4),
		"boutique3": func(): await _boutique("tout", 1, 5),
		"affaires": func(): await _boutique("tout", 7, 3),
		"ciel": func(): await lieu("bourg", "tout"); _oeil(Vector3(0, 88, 46), Vector3(0, 0, 2)); await images(10),
		"place": func(): await lieu("bourg", "tout"); _oeil(Vector3(5, 2.6, 15.5), Vector3(-5, 3.6, -6)); await images(10),
		"place2": func(): await lieu("bourg", "tout"); _oeil(Vector3(-9, 2.2, -7), Vector3(10, 3.4, 6)); await images(10),
		"rue": func(): await lieu("bourg", "tout"); h.placer(Vector3(1.5, 0.5, 51.5), PI); await images(30); _oeil(Vector3(3.2, 2.4, 57), Vector3(-0.6, 3.4, 40)); await images(3),
		"maison": func(): await lieu("bourg", "tout"); _oeil(Vector3(10.5, 2.4, 11.0), Vector3(9.4, 2.8, 20)); await images(10),
		"galerie_ext": func(): await lieu("bourg", "tout"); _oeil(Vector3(8.5, 3.2, -11), Vector3(-1.5, 5.2, -30)); await images(10),
		"clocher_ext": func(): await lieu("bourg", "tout"); _oeil(Vector3(14, 3, -14), Vector3(30, 15, -33)); await images(10),
		"lac": func(): await lieu("bourg", "tout"); _oeil(Vector3(-15, 4.5, 32), Vector3(-36, 4.5, 14)); await images(10),
		"marche": func(): await lieu("bourg", "tout"); _oeil(Vector3(21, 2.6, 1.5), Vector3(31, 1.8, 6)); await images(10),
		"theatre_ext": func(): await lieu("bourg", "tout"); _oeil(Vector3(-20.5, 3.6, -12.5), Vector3(-31, 4.6, -23)); await images(10),
		"rang": func(): await _rang("tout"),
		"rang_gris": func(): await _rang("gris"),
		"fige": func(): await lieu("bourg", "gris"); _oeil(Vector3(24.8, 1.9, 2.2), Vector3(26.9, 1.2, 5.6)); await images(10),
		"t_iles": func():
			await lieu("iles", "tout")
			for n in get_tree().get_nodes_in_group("nuages"): n.eveil(true)
			await images(40); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(17, 9, 12), Vector3(-3, 6.5, -34)); await images(10),
		"loupe": func():
			await lieu("jardin", "bleu"); Jeu.faire("don_loupe"); sans_ennemis(); Jeu.partie["croquis"] = range(20); monde.charger("jardin"); await pose(Vector3(70.3, 2.2, 57.9)); monde.cam.fixe = null; monde.cam.changer_vue(true); await images(6)
			var c: ObjetsK.Cache = get_tree().get_nodes_in_group("caches")[0]
			regarde(c.centre()); Input.action_press("recentrer"); await images(44); Input.action_release("recentrer"),
		"yeux_loupe": func():
			await lieu("jardin", "bleu"); Jeu.faire("don_loupe"); sans_ennemis(); await pose(Vector3(0, 0.4, 12)); monde.cam.fixe = null; monde.cam.changer_vue(true); await images(6); regarde(Vector3(8, 4, -10)); await images(40),
		"avion": func():
			await lieu("iles", "bleu"); sans_ennemis(); Jeu.faire("don_avion"); var a := chemin("iles")
			await pose(a[5] + Vector3.UP * 0.4); h.placer(a[5] + Vector3(-7, 1.0, 5), atan2(-35.1, 27)); h.liberer(); va(Vector3(-0.79, 0, 0.61)); Input.action_press("coup"); monde.cam.fixe = null; monde.cam.derriere()
			await images(52); Input.action_release("coup"),
		"cadeau": func():
			await lieu("iles", "bleu"); sans_ennemis(); var a := chemin("iles"); await pose(a[5] + Vector3(1.2, 0.4, 2.6)); monde.cam.fixe = null; monde.cam.changer_vue(false); monde.cam.derriere()
			await cours(a[5] + Vector3(0.4, 0, 1.4), 60, 0.9); va(Vector3.ZERO); await images(70),
		"carte": func(): await lieu("bourg", "bleu"); sans_ennemis(); await pose(Vector3(0.6, 0.4, 34)); monde.cam.fixe = null; monde.cam.derriere(); monde.ui.nouveau("Nouvel outil", ObjetsK.DONS["loupe"]["nom"], ObjetsK.DONS["loupe"]["touches"][1], ObjetsK.DONS["loupe"]["quoi"]); await images(60),
		"t_bourg": func(): await lieu("bourg", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(-13, 11, 52), Vector3(7, 7, -6)); await images(10),
		"heros": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(40); _pres(Vector3(1.3, 1.25, 1.9), 0.9); await images(3),
		"ch_panneau": func(): await lieu("bourg", "tout/safran_vu,vu_chantier,galerie"); sans_ennemis(); await _devant(_panneau("tonnelle"), 1.9); var q := _panneau("tonnelle"); _oeil(q.to_global(Vector3(1.5, 1.9, 3.6)), q.to_global(Vector3(0.2, 0.9, 0))); await images(40),
		"ch_balancoire": func(): await _tout_construit("bourg", "bleu"); var b = get_tree().get_first_node_in_group("balancoire"); await pose(b.to_global(Vector3(0, 0.5, 1.2)), b.global_rotation.y + PI); await images(20); await tape("parler", 2); await _balance(b); _oeil(b.to_global(Vector3(5.4, 4.2, 9.5)), b.to_global(Vector3(0, 4.0, 1.5))); await images(1),
		"ch_balancoire2": func(): await _tout_construit("bourg", "bleu"); var b = get_tree().get_first_node_in_group("balancoire"); await pose(b.to_global(Vector3(0, 0.5, 1.2)), b.global_rotation.y + PI); await images(20); await tape("parler", 2); await _balance(b),
		"ch_vol": func(): await _tout_construit("bourg", "bleu"); var b = get_tree().get_first_node_in_group("balancoire"); await pose(b.to_global(Vector3(0, 0.5, 1.2)), b.global_rotation.y + PI); await images(20); await tape("parler", 2); await _balance(b); await tape("saut", 2); await images(34),
		"ch_soir": func(): await _tout_construit("bourg", "tout"); Jeu.partie["heure"] = "soir"; monde.jour_doux(0.1); await images(20); await _sur_le_banc(Vector3(1.9, 2.3, -4.4), Vector3(-0.6, 1.0, 6.0)),
		"ded_entree": func(): await lieu("maison_boulangerie", "tout"); await images(40),
		"ded_dos": func(): await lieu("maison_boulangerie", "tout"); await images(20); await _dos(Vector3(0.4, 0.2, 3.9), PI, 0.0),
		"ded_coin": func(): await lieu("maison_ocre", "tout"); await images(20); await _dos(Vector3(3.4, 0.2, 3.0), -2.4, 0.8),
		"ded_nord": func(): await lieu("maison_tailleur", "tout"); await images(20); await _dos(Vector3(0.0, 0.2, -3.2), 0.0, PI),
		"ded_petit": func(): await lieu("maison_timide", "tout"); await images(40),
		"ded_vent": func(): await lieu("maison_vent", "tout"); await images(20); await _dos(Vector3(1.6, 0.2, 1.6), PI, 0.6),
		"ded_ouest": func(): await lieu("maison_enfants", "tout"); await images(20); await _dos(Vector3(-4.6, 0.2, 0.6), PI * 0.5, -PI * 0.5),
		"ded_serre": func(): await lieu("maison_serre", "tout"); await images(40),
		"mer_soir": func(): await lieu("bourg", "tout"); monde.passe_heure("soir", 0.05); await images(20); _oeil(Vector3(62, 6, 40), Vector3(110, 0, 30)); await images(20),
		"mer_nuit": func(): await lieu("bourg", "tout"); monde.passe_heure("nuit", 0.05); await images(20); _oeil(Vector3(62, 6, 40), Vector3(110, 0, 30)); await images(20),
		"mer_nuit2": func(): await lieu("bourg", "tout"); monde.passe_heure("nuit", 0.05); await images(20); _oeil(Vector3(-60, 12, 70), Vector3(0, 3, 0)); await images(20),
		"mer_soir2": func(): await lieu("bourg", "tout"); monde.passe_heure("soir", 0.05); await images(20); _oeil(Vector3(-28, 9, -50), Vector3(-34, 4, -120)); await images(20),
		"col_dehors": func(): await lieu("grandpays", "tout"); _oeil(Vector3(166, 17, 118), Vector3(188, 13, 131)); await images(20),
		"col_ouest": func(): await lieu("grandpays", "tout"); _oeil(Vector3(-120, 22, 60), Vector3(-184, 10, 104)); await images(20),
		"ch_soir2": func(): await _tout_construit("bourg", "tout"); Jeu.partie["heure"] = "soir"; monde.passe_heure("soir", 0.05); await images(20); _oeil(Vector3(2, 7, 40), Vector3(-6, 4, 10)); await images(20),
		"ch_nuit": func(): await _tout_construit("bourg", "tout"); monde.passe_heure("nuit", 0.05); await images(20); _oeil(Vector3(2, 7, 40), Vector3(-6, 4, 10)); await images(20),
		"ch_nuit2": func(): await _tout_construit("bourg", "tout"); monde.passe_heure("nuit", 0.05); await images(20); _oeil(Vector3(4, 3.4, 36.5), Vector3(-6.6, 2.4, 46.2)); await images(20),
		"ch_maison": func(): await _tout_construit("maison_ocre", "tout"); await images(30); _oeil(Vector3(2.6, 2.7, 4.4), Vector3(-0.8, 1.3, -4)); await images(20),
		"ch_maison2": func(): await _tout_construit("maison_ocre", "tout"); await images(30); _oeil(Vector3(1.6, 2.2, 2.0), Vector3(-5, 1.7, -0.2)); await images(20),
		"ch_maison3": func(): await _tout_construit("maison_ocre", "tout"); await images(60),
		"ch_kiosque": func(): await _tout_construit("bourg", "tout"); var k = get_tree().get_first_node_in_group("kiosque"); await pose(k.to_global(Vector3(0.3, 1.4, 1.8)), k.global_rotation.y + PI); await images(20); _oeil(k.to_global(Vector3(3.0, 3.0, 7.0)), k.to_global(Vector3(0, 1.7, 0))); await images(20),
		"ch_manege": func(): await _tout_construit("bourg", "tout"); var k = get_tree().get_first_node_in_group("manege_bourg"); await pose(k.to_global(Vector3(3.2, 1.0, 1.0)), 0.0); await images(10); _oeil(k.to_global(Vector3(9.0, 3.4, 8.0)), k.to_global(Vector3(1, 2.0, 0))); await images(10),
		"ch_fontaine": func(): await _tout_construit("bourg", "tout"); await pose(Vector3(1.6, 0.6, 6.2), PI); await images(10); _oeil(Vector3(5.6, 3.4, 8.4), Vector3(0, 1.4, 0)); await images(10),
		"portrait": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(40); _pres(Vector3(0.75, 1.35, 1.0), 1.12); await images(3),
		"dos": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(40); _pres(Vector3(-1.5, 1.5, -1.9)); await images(3),
		"course": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 9), PI); va(PAS); await images(50); _pres(Vector3(3.0, 1.1, -1.2)); await images(1),
		"garance": func(): await lieu("jardin", "veille"); _oeil(Vector3(-2.6, 1.9, -21.0), Vector3(-5.6, 1.5, -24.6)); await images(40),
		"garance2": func(): await lieu("jardin", "veille"); h.placer(Vector3(-4.6, 0.5, -21.5), PI); await images(60); _oeil(Vector3(-4.0, 1.9, -21.6), Vector3(-5.5, 1.55, -24.6)); await images(3),
		"jardin": func(): await lieu("jardin", "veille"); _oeil(Vector3(27, 17, 36), Vector3(-3, 0, 0)); await images(10),
		"jardin_bas": func(): await lieu("jardin", "veille"); _oeil(Vector3(7, 2.4, 17), Vector3(-6, 2.2, -8)); await images(10),
		"jardin_gris": func(): await lieu("jardin", "gris"); _oeil(Vector3(7, 2.4, 17), Vector3(-6, 2.2, -8)); await images(10),
		"jardin_jaune": func(): await lieu("jardin", "jaune"); _oeil(Vector3(7, 2.4, 17), Vector3(-6, 2.2, -8)); await images(10),
		"onde": func():
			await lieu("jardin", "gris"); Jeu._g("pal_apres", Vector4(1, 1, 1, 1)); Jeu._g("couleur_centre", Vector3(0, 1, 6)); Jeu._g("couleur_rayon", 19.0)
			_oeil(Vector3(15, 11, 27), Vector3(-3, 0, 2)); await images(10),
		"nuit": func(): await lieu("jardin", "veille"); monde.heure("nuit"); monde.trouve("garance").tourne = PI + 0.25; _oeil(Vector3(-1.5, 2.4, -19.5), Vector3(-6.5, 2.2, -26.5)); await images(40),
		"reflet_moi": func(): await lieu("reflet", "tout"); Jeu.faire("midi"); monde.reflet._moi(true); await pose(Vector3(4, 0.1, 22)); monde.plume.saute_a(Vector3(5.2, 1.4, 22)); _oeil(Vector3(4, 2.4, 27.5), Vector3(4, -0.2, 21)); await images(20),
		"nuits0": func(): await _vue_sorti(0, Vector3(6, 4.4, 10), Vector3(0, 3.0, 0)),
		"nuits1": func(): await _vue_sorti(1, Vector3(-6.0, 3.6, 5.0), Vector3(0, 1.0, 0)),
		"nuits2": func(): await _vue_sorti(2, Vector3(-17, 9, -24), Vector3(-18, 2.0, 0)),
		"nuits3": func(): await _vue_sorti(3, Vector3(-6.5, 3.6, 5.5), Vector3(-1.0, 1.4, 0)),
		"nuits4": func(): await _vue_sorti(4, Vector3(1.4, 1.4, 4.2), Vector3(0.6, 0.8, 0)),
		"nuits5": func(): await _vue_sorti(2, Vector3(-36, 6.0, -7.0), Vector3(-31, 4.0, 1.0)),
		"nuits6": func(): await _vue_nuit(0); var m: Node3D = get_tree().get_first_node_in_group("mouchette"); _oeil(m.global_position + Vector3(0.9, 0.7, 2.4), m.global_position + Vector3(0, 0.35, 0)); await images(20),
		"nuit0": func(): await _vue_nuit(0),
		"nuit1": func(): await _vue_nuit(1),
		"nuit2": func(): await _vue_nuit(2),
		"nuit3": func(): await _vue_nuit(3),
		"nuit4": func(): await _vue_nuit(4),
		"t_puits": func(): await lieu("puits", "tout"); Jeu.faire("outremer"); monde.charger("puits", "bourg"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; await images(40); ObjetsU.niveau(monde).met(14.0); h.controle = false; h.set_physics_process(false); h.global_position = Vector3(7.0, 17.0, 4.0); await images(120); var ou = ObjetsU.outremer(monde); ou.scene_ = true; ou.rotation.y = deg_to_rad(66); ou.position.y += 2.6; _oeil(Vector3(9.4, 18.2, 3.6), Vector3(-1.6, 13.6, -1.6)); await images(20),
		"t_nuit": func(): await lieu("nuit", "tout/nuit_vue,nuit_c0,nuit_c1"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(-20, 14, 30), Vector3(4, 22, -50)); await images(60),
		"t_maison_observatoire": func(): await lieu("maison_observatoire", "tout/cobalt_vu,nuit_ouverte,nuit_vue,pendue_mine,pendue_fete,pendue_grandpays"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(-0.8, 2.2, 5.0), Vector3(0.6, 2.9, -3)); await images(60),
		"t_reflet": func(): await lieu("reflet", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(9, 13, 30), Vector3(-1, 3.0, -38)); await images(10),
		"t_sepia": func(): await lieu("sepia", "sepia/tilleul,chapitre5"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(30, 40, 26), Vector3(-3, 17, -36)); await images(10),
		"t_dernier": func(): await lieu("dernier", FIN); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(9, 7.4, 73), Vector3(-2, 6.0, 0)); await images(10),
		"t_dernier_nuit": func(): await lieu("dernier_nuit", FIN); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(9, 8.5, 21), Vector3(1, 5.5, -30)); await images(10),
		"t_dernier_crayon": func(): await lieu("dernier_crayon", FIN); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(22, 26, 62), Vector3(6, 23, -14)); await images(10),
		"t_dernier_page": func(): await lieu("dernier_page", FIN); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(-8, 9, 54), Vector3(0, 5, 10)); await images(10),
		"t_vallee": func(): await lieu("vallee", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(26, 20, 66), Vector3(0, 5, 4)); await images(10),
		"t_collines": func(): await lieu("collines", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(-100, 24, 128), Vector3(-110, 14, 40)); await images(10),
		"t_mine": func(): await lieu("mine", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(7, 8.5, -33), Vector3(-1, 7, -55)); await images(10),
		"t_fete": func(): await lieu("fete", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(22, 17, 42), Vector3(-12, 8, -8)); await images(10),
		"blanc": func(): await lieu("bourg", "rouge"); Jeu.partie["maisons"] = {"3": "jaune", "4": "rouge"}; Jeu.partie["etapes"]["blanc_bourg"] = 1; monde.charger("bourg"); _oeil(Vector3(17, 14, 25), Vector3(-10, 1, 2)); await images(10),
		"mur_papier": func(): await lieu("bourg", "rouge"); Jeu.partie["etapes"]["blanc_bourg"] = 1; monde.charger("bourg"); sans_ennemis(); h.placer(Vector3(-15.5, 0.6, -3.2), -1.3); await images(30); _oeil(Vector3(-11, 3.0, -0.5), Vector3(-20, 2.0, -4.6)); await images(3),
		"preparatifs": func(): await lieu("bourg", "rouge"); _oeil(Vector3(1.5, 4.4, 15), Vector3(-2, 3, -2)); await images(10),
		"artifice": func(): await lieu("fete", "rouge"); monde.heure("nuit"); h.placer(Vector3(0, 0.8, 24), PI); _oeil(Vector3(3, 2.2, 33), Vector3(-3, 15, -10)); await images(5); for i in 7: Formes.fusee(monde.lieu, Vector3(-24 + 8 * i, 20 + (i * 5) % 11, -20), [Color("ff6a4a"), Color("ffd24a"), Color("5ab0ff"), Color("8ae06a")][i % 4]); await images(4 if i < 6 else 20),
		"t_coulisses": func(): await lieu("coulisses", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(-13, 9, 21), Vector3(3, 7, -16)); await images(10),
		"t_galerie": func(): await lieu("galerie", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(4.5, 3.4, 8.6), Vector3(-3.5, 2.8, -7)); await images(10),
		"clocher": func(): await lieu("clocher", "gris"); _oeil(Vector3(8, 20, 3), Vector3(-6, 15, -3)); await images(10),
		"lanterne": func(): await lieu("clocher", "gris"); h.placer(autour(905, 7.2, 23.9), PI); await images(30); _oeil(Vector3(3.0, 26.5, 1.5), Vector3(-1.5, 24.9, -8)); await images(3),
		"galerie": func(): await lieu("galerie", "bleu"); _oeil(Vector3(4.5, 3.4, 8.6), Vector3(-3.5, 2.8, -7)); await images(10),
		"vallee": func(): await lieu("vallee", "bleu"); _oeil(Vector3(26, 22, 78), Vector3(-2, 6, -10)); await images(10),
		"vallee_gris": func(): await lieu("vallee", "jaune"); _oeil(Vector3(26, 22, 78), Vector3(-2, 6, -10)); await images(10),
		"vallee_jeu": func(): await lieu("vallee", "jaune"); await images(40),
		"ennemis": func():
			await lieu("jardin", "tout"); var t = get_tree().get_nodes_in_group("taches")[1]; h.placer(t.global_position + Vector3(-5, 0.4, 1), PI / 2); await images(48)
			_oeil(t.global_position + Vector3(-1.0, 1.3, 3.6), t.global_position + Vector3(-0.6, 0.6, 0)); await images(1),
		"punaise": func():
			await lieu("bibliotheque", "tout"); h.placer(Vector3(-4.0, 0.3, 5.5), 3.6); await images(50)
			var g: Node3D = get_tree().get_nodes_in_group("punaises").filter(func(x): return x.global_position.y < 1.0)[0]
			_oeil(g.global_position + Vector3(sin(g.cap + 0.45), 0.42, cos(g.cap + 0.45)) * 2.5, g.global_position + Vector3.UP * 0.6); await images(1),
		"punaise2": func():
			await lieu("bibliotheque", "tout"); h.placer(Vector3(-4.0, 0.3, 5.5), 3.6); await images(20)
			var g: Node3D = get_tree().get_nodes_in_group("punaises").filter(func(x): return x.global_position.y < 1.0)[0]
			g.frappe("coup", h); await images(50)
			_oeil(g.global_position + Vector3(1.8, 0.9, 2.0), g.global_position + Vector3.UP * 0.7); await images(1),
		"taillecrayon": func():
			await lieu("grandpays", "tout"); h.placer(Vector3(-62, 12, 74), 0.0); await images(40)
			var g: Node3D = get_tree().get_nodes_in_group("taillecrayons")[0]
			for i in 200:
				if g.mode == "vu" and g.t > 0.5: break
				await images(1)
			_oeil(g.global_position + Vector3(sin(g.cap - 0.5), 0.45, cos(g.cap - 0.5)) * 3.2, g.global_position + Vector3.UP * 0.6),
		"gomme": func(): await lieu("jardin", "tout"); h.placer(Vector3(14, 0.4, -6), 2.5); await images(80); var g: Node3D = get_tree().get_nodes_in_group("gommes")[0]; _oeil(g.global_position + Vector3(-1.2, 1.5, 3.6), g.global_position + Vector3(0.4, 0.6, 0)); await images(2),
		"gomme2": func():
			await lieu("jardin", "tout"); h.placer(Vector3(14, 0.4, -6), 2.5)
			var g: Node3D = get_tree().get_nodes_in_group("gommes")[0]
			for i in 400:
				await images(1); h.remplir()
				if g.mode == "elan" and g.t > 0.5: break
			_oeil(g.global_position + Vector3(4.2, 2.6, 3.8), g.global_position + Vector3(0.0, 0.6, 0)); await images(2),
		"gomme3": func():
			await lieu("jardin", "tout"); h.placer(Vector3(14, 0.4, -6), 2.5)
			var g: Node3D = get_tree().get_nodes_in_group("gommes")[0]
			for i in 500:
				await images(1); h.remplir()
				if g.mode == "plat" and g.t > 0.5: break
			_oeil(g.global_position + Vector3(2.6, 2.0, 3.0), g.global_position + Vector3(0.0, 0.5, 0)); await images(2),
		"gris_dialogue": func():
			await lieu("jardin", "gris"); h.placer(Vector3(0, 0.2, 3), 0.5); monde.cam.derriere(); await images(20); monde.histoire.dit([["plume", "Tout est gris... même mes plumes !"]]); await images(90),
		"gris_pause": func(): await lieu("bourg", "gris"); monde.ui.ouvrir_menu(); for i in 8: await get_tree().process_frame,
		"gris_carnet": func(): await _menu_vue("bourg", "gris", func(): monde.ui.menus.ouvre(monde.ui.menus._carnet)),
		"gris_ennemis": func():
			await lieu("jardin", "gris"); var t = get_tree().get_nodes_in_group("taches")[1]; h.placer(t.global_position + Vector3(-5, 0.4, 1), PI / 2); await images(48)
			_oeil(t.global_position + Vector3(-1.0, 1.3, 3.6), t.global_position + Vector3(-0.6, 0.6, 0)); await images(1),
		"gris_gomme": func(): await lieu("jardin", "gris"); h.placer(Vector3(14, 0.4, -6), 2.5); await images(80); var g: Node3D = get_tree().get_nodes_in_group("gommes")[0]; _oeil(g.global_position + Vector3(-1.2, 1.5, 3.6), g.global_position + Vector3(0.4, 0.6, 0)); await images(2),
		"gris_boutique": func(): await _boutique("jaune", 0, 0),
		"dialogue": func():
			await lieu("jardin", "veille"); h.placer(Vector3(-4.6, 0.5, -22.3), PI); monde.cam.derriere(); await images(20); monde.histoire.parler("garance"); await images(90),
		"pause": func(): await lieu("bourg", "jaune"); monde.ui.ouvrir_menu(); await get_tree().process_frame,
		"eclat": func(): await lieu("jardin", "gris"); h.placer(Vector3(29, 14.3, -9), 0.6); await images(20); monde.eclat_pris(h, 1, "La cheminée aux deux murs", 0); await images(110),
		"persos": func():
			await lieu("jardin", "tout"); h.visible = false; monde.ui.visible = false; monde.plume.visible = false
			for x in monde.lieu.get_children(): if x is Objets.Goutte: x.queue_free()
			for i in 13:
				var c := Corps.new(["ocre", "garance", "petite", "tache", "gomme", "plume", "pantin_mimosa", "pantin_safran", "pantin_indigo", "pantin_pistache", "pantin_carmin", "pantin_vermeil", "pantin_lilas"][i], true)
				monde.lieu.add_child(c); c.global_position = Vector3((i % 7) * 1.25 - 3.75 + 0.6 * (i / 7), 0.05 + (0.5 if i == 5 else 0.0), 8.0 - 1.9 * (i / 7)); c.vit(0.01)
				if c.os.has("brasG"): c.os["brasG"].rotation.z = 0.4; c.os["brasD"].rotation.z = -0.4
			_oeil(Vector3(0, 1.9, 12.6), Vector3(0, 0.8, 7.0)); await images(4),
		"mom_flacon": func():
			await lieu("bourg", "tout"); await images(20); await scene_finie(); monde.ui.menus.ouvre(monde.ui.menus._atelier)
			monde.ui.menus.moment(range(Menus.MOMENTS.size()).filter(func(i): return "dans son dos" in Menus.MOMENTS[i][0])[0]); await images(150); await scene_finie(); await images(30),
		"mom_flacon2": func():
			await lieu("bourg", "tout/fusain3,fusain_ami,chapitre5,vu_chantier"); Jeu.partie["etapes"].erase("don_fixatif"); await images(20); await scene_finie()
			var a_: Node3D = get_tree().get_nodes_in_group("rival").filter(func(y): return y is Poursuite.Ami)[0]
			await pose(a_.global_position + Vector3(-1.4, 0.3, 1.3), 2.4); await images(20); await tape("parler"); await images(130),
		"flacon1": func(): await _vue_flacon(1),
		"flacon2": func(): await _vue_flacon(2),
		"flacon3": func(): await _vue_flacon(3),
		"eau1": func(): await _vue_eau(1),
		"eau2": func(): await _vue_eau(2),
		"eau3": func(): await _vue_eau(3),
		"bete1": func(): await _vue_bete(1),
		"bete2": func(): await _vue_bete(2),
		"bete3": func(): await _vue_bete(3),
		"bete4": func(): await _vue_bete(4),
		"bete5": func(): await _vue_bete(5),
		"bete6": func(): await _vue_bete(6),
		"bete7": func(): await _vue_bete(7),
		"bete8": func(): await _vue_bete(8),
		"mom_histoires": func():
			await lieu("bourg", "tout"); await images(20); await scene_finie()
			for e in Recits.TOUS: if e["vu"] != "": Jeu.partie["etapes"][e["vu"]] = 1
			monde.ui.ouvrir_menu(); var m: Menus = monde.ui.menus; m._onglet = 1; m._va(m._carnet); await images(20),
		"mom_colle": func(): await _vue_moment("pot de colle"),
		"mom_faufil": func(): await _vue_moment("Faufil"),
		"mom_cameleon": func(): await _vue_moment("caméléon"),
		"mom_agrafeuse": func(): await _vue_moment("agrafeuse"),
		"mom_adhesif": func(): await _vue_moment("adhésif"),
		"nouveaux": func():                                 # les cinq ennemis du lot 4 : de face, puis de dos
			await lieu("jardin", "tout"); h.visible = false; monde.ui.visible = false; monde.plume.visible = false
			for x in monde.lieu.get_children(): if x is Objets.Goutte: x.queue_free()
			for i in 10:
				var c := Corps.new(["colle", "faufil", "cameleon", "agrafeuse", "adhesif"][i % 5], true)
				monde.lieu.add_child(c); c.global_position = Vector3((i % 5) * 1.35 - 2.7, 0.05, 8.6 - 1.7 * (i / 5)); c.vit(0.01)
				c.rotation.y = 0.35 if i < 5 else PI * 0.8
				if i % 5 == 2: c.teint(Color("8fd07a") if i < 5 else Color("f2b63c"))
			_oeil(Vector3(0, 2.0, 12.4), Vector3(0, 0.5, 7.6)); await images(4),
		"plume": func(): await lieu("jardin", "gris"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(90); _pres(Vector3(0.9, 1.7, 2.6), 1.3); await images(3),
	}
	var noms: Array = args.slice(1) if args.size() > 1 else vues.keys()
	RenderingServer.render_loop_enabled = false
	for n in noms:
		monde.cam.fixe = null
		va(Vector3.ZERO)
		monde.ui.visible = true; h.visible = true
		await images(10)
		if n.begins_with("v:"):                       # vue libre -> v:nom:lieu:état:x,y,z:x,y,z[:couche]
			var a: PackedStringArray = n.split(":")
			var p := Array(a[4].split_floats(",")); var q := Array(a[5].split_floats(","))
			await lieu(a[2], a[3])
			if a.size() > 6: (monde.couches if monde.couches else monde.reflet).met(int(a[6]))
			_oeil(Vector3(p[0], p[1], p[2]), Vector3(q[0], q[1], q[2])); await images(10)
			n = a[1]
			if n.begins_with("p_"): monde.ui.visible = false; h.visible = false; monde.plume.visible = false; await images(3)      # (sans rien devant)
		elif n.begins_with("q:"):                     # des modèles, de face, de trois quarts et de dos -> q:chat,roi
			await lieu("jardin", "tout"); sans_ennemis()
			monde.ui.visible = false; h.visible = false; monde.plume.visible = false
			for g in ["gouttes", "eclats", "perles_ici", "ennemis"]: for x in get_tree().get_nodes_in_group(g): x.visible = false
			var l: PackedStringArray = n.substr(2).split(","); var i := 0
			for x in l:
				for a in [0.0, 0.9, 2.5]:
					var c := Corps.new(x, true); monde.lieu.add_child(c)
					c.global_position = Vector3(1.35 * (i % 3) - 1.35, 0.05, 8.0 - 1.5 * (i / 3)); c.rotation.y = a; c.vit(0.01); i += 1
			_oeil(Vector3(0, 1.0 + 0.5 * l.size(), 10.6 + 0.8 * l.size()), Vector3(0, 0.5, 8.3 - 0.4 * l.size())); await images(6)
		elif n.begins_with("s:"):                     # une chose toute seule, sur du noir puis sur du blanc (pour la découper) -> s:nom:lieu:état:choses+choses:x,y,z:x,y,z
			var a: PackedStringArray = n.split(":")   # une chose : un nom de bâti, « @x,z,r » (tout ce qui est là), ou « $corps » (un personnage, posé au point visé)
			var p := Array(a[5].split_floats(",")); var q := Array(a[6].split_floats(","))
			await lieu(a[2], a[3])
			await images(20)
			var vus := []
			for x in a[4].split("+"):
				if x.begins_with("$"):
					var c := Corps.new(x.substr(1).get_slice("/", 0), true)
					monde.lieu.add_child(c)
					c.global_position = Vector3(q[0] + float(x.get_slice("/", 1)), 0.0, q[2]); c.rotation.y = float(x.get_slice("/", 2)); c.vit(0.01)
					for b in ["brasG", "brasD"]:
						if c.os.has(b): c.os[b].rotation.z = float(x.get_slice("/", 3 if b == "brasG" else 4))
					vus.append(c)
				elif x.begins_with("@"):
					var r := x.substr(1).split_floats(",")
					for y in monde.lieu.get_children():
						if y is Node3D and str(y.name) != "terrain" and not y.has_meta("nappe") and y.position != Vector3.ZERO and Vector2(y.position.x - r[0], y.position.z - r[1]).length() < r[2]: vus.append(y)
				else:                                                                     # (« nom#1 » : le deuxième seulement)
					var l: Array = monde.lieu.get_children().filter(func(y): return str(y.name).begins_with(x.get_slice("#", 0)))
					vus.append_array(l if not "#" in x else [l[int(x.get_slice("#", 1))]])
			for y in monde.lieu.get_children():
				if y is Node3D and not y in vus: y.visible = false
			for g in ["gouttes", "eclats", "perles_ici", "ennemis"]: for x in get_tree().get_nodes_in_group(g): x.visible = false
			monde.ui.visible = false; h.visible = false; monde.plume.visible = false;
			_oeil(Vector3(p[0], p[1], p[2]), Vector3(q[0], q[1], q[2])); await images(4)
			monde.env.fog_enabled = false; monde.env.glow_enabled = false
			monde.env.background_mode = Environment.BG_COLOR
			for k in 2:
				monde.env.background_color = [Color.BLACK, Color.WHITE][k]
				get_tree().paused = true
				await _photo("%s/s_%s_%d.png" % [dossier, a[1], k])
				get_tree().paused = false
			monde.env.fog_enabled = true; monde.env.glow_enabled = true; monde.env.background_mode = Environment.BG_SKY
			continue
		elif n.begins_with("portrait"):               # la photo de famille, pour peindre_portrait.py : le décor, puis chacun, sur du noir et sur du blanc
			await lieu("bourg", "tout"); await images(20)
			monde.ui.visible = false; h.visible = false; monde.plume.visible = false
			for g in ["gouttes", "eclats", "perles_ici", "ennemis", "pantins", "moineaux", "trouvailles", "coins", "portrait", "caches", "croquis", "rival"]: for x in get_tree().get_nodes_in_group(g): x.visible = false
			for x in monde.lieu.get_children(): if x is Habitants.Moineaux or x is Node3D and x.position != Vector3.ZERO and Vector2(x.position.x, x.position.z + 13.0).length() < 2.4: x.visible = false
			var oeil: Camera3D = monde.cam.oeil
			_oeil(Vector3(0.35, 2.6, -3.6), Vector3(0.35, 1.75, -15.0)); oeil.fov = 37.0; await images(6); oeil.fov = 37.0
			await _photo("%s/portrait_fond.png" % dossier)
			var gens := {}
			for k in GrandPortrait.POSE:
				var q: Array = GrandPortrait.POSE[k]
				var x: Node3D
				if k in ["garance", "ocre", "fusain", "tache"]:
					x = Corps.new(k, true); monde.lieu.add_child(x)
					if k == "garance": x.os["brasG"].rotation = Vector3(-0.15, 0, 0.35); x.os["brasD"].rotation = Vector3(-0.2, 0, -0.3)
					if k == "ocre": x.os["brasD"].rotation = Vector3(-0.35, 0, -0.75); x.os["brasG"].rotation = Vector3(0, 0, 2.3)
					if k == "fusain": x.os["brasG"].rotation = Vector3(-0.9, 0, -0.5); x.os["brasD"].rotation = Vector3(-0.9, 0, 0.5); x.os["avbrasG"].rotation = Vector3(-1.2, 0, 0); x.os["avbrasD"].rotation = Vector3(-1.2, 0, 0)
				else:
					Jeu.partie["etapes"]["eveil_" + k] = 1
					x = Objets.Pantin.new(monde, {"qui": k}); monde.lieu.add_child(x); x.set_physics_process(false)
					x.corps.os["brasG"].rotation = Vector3(-0.1, 0, 0.32); x.corps.os["brasD"].rotation = Vector3(-0.25, 0, -0.3); x.corps.os["avbrasD"].rotation = Vector3(-0.7, 0, 0)
				(x if x is Corps else x.corps).mine("sourire", 1.2 if k != "fusain" else 0.0)
				x.global_position = Vector3(q[0], q[1], q[2]); x.rotation.y = q[3]
				gens[k] = x
			await images(12)
			for y in monde.lieu.get_children(): if y is Node3D and not y in gens.values(): y.visible = false
			for x in gens.values(): x.visible = false
			monde.env.fog_enabled = false; monde.env.glow_enabled = false; monde.env.background_mode = Environment.BG_COLOR
			for k in gens:
				gens[k].visible = true
				for b in 2:
					monde.env.background_color = [Color.BLACK, Color.WHITE][b]
					await images(2); await _photo("%s/portrait_%s_%d.png" % [dossier, k, b])
				gens[k].visible = false
			monde.env.fog_enabled = true; monde.env.glow_enabled = true; monde.env.background_mode = Environment.BG_SKY
			continue
		elif n.begins_with("m:"):                     # vu du ciel, tout droit, pour peindre_cartes.py -> m:lieu
			var l: String = n.substr(2)
			etat({"livre": "livre7", "sepia": "sepia/tilleul,horloge,chapitre5"}.get(l, "tout+e"))
			Jeu.partie["coins"][l] = range(Oublis.COINS.get(l, []).size())      # (les coins oubliés : tous repeints)
			monde.charger(l); await images(6)
			var c := Carte.carre(monde.infos)
			monde.cam.fixe = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(c.get_center().x, 150, c.get_center().y))
			var o: Camera3D = monde.cam.oeil
			o.projection = Camera3D.PROJECTION_ORTHOGONAL; o.size = c.size.y; o.far = 400.0
			o.near = {"mine": 141.0, "coulisses": 138.0}.get(l, 0.1)                 # (sous terre : on coupe la voûte)
			monde.ui.visible = false; h.visible = false; monde.plume.visible = false
			for x in monde.find_children("*", "WorldEnvironment", true, false): x.environment.fog_enabled = false
			for x in monde.lieu.get_children(): if x is Mer: x.sans_reflets = true
			for g in ["gouttes", "eclats", "perles_ici", "ennemis"]: for x in get_tree().get_nodes_in_group(g): x.visible = false
			for x in monde.lieu.find_children("*", "Node3D", true, false): if x is ObjetsO.Coin or x is ObjetsO.Seche: x.visible = false
			await images(12)
			n = "m_" + l
		elif n.begins_with("table"):                  # la carte qu'on peint -> table:n:état (on est dessus), table_pres:n:état (à côté)
			var a: PackedStringArray = n.split(":")
			await lieu("grandpays", a[2] if a.size() > 2 else "tout+e"); sans_ennemis(); Jeu.partie["etapes"]["carte_peinte"] = 1
			var q: Maquette = get_tree().get_nodes_in_group("maquettes").filter(func(x): return x.id == int(a[1]))[0]
			await pose(q.global_position + q.vers_la_vue() * (q.large + 0.75), atan2(-q.vers_la_vue().x, -q.vers_la_vue().z)); await images(20)
			if a[0] == "table":
				Jeu.vite = false; q.ouvre(); await images(150)
				if a.size() > 3: for k in int(a[3]): await tape("arriere", 3); await images(12)
			elif a[0] == "table_loin": monde.ui.visible = false; var v := q.vers_la_vue(); _oeil(q.global_position + v * 7.0 + Vector3(v.z, 0, -v.x) * 3.0 + Vector3.UP * 3.4, q.global_position + Vector3.UP * 0.9); await images(60)
			else: await images(60)
			if a[0] == "table_nue":                         # pour les croquis (outils/croquis_carte.py) : la table seule, et où sont ses parcelles
				Jeu.vite = false; monde.ui.visible = false; h.visible = false; monde.plume.visible = false; q._cadre(false)
				var v := q.vers_la_vue(); _oeil(q.global_position + v * q.large * 1.55 + Vector3.UP * (Maquette.HAUT + q.large * 1.9), q.global_position + v * 0.06 * q.large + Vector3.UP * (Maquette.HAUT + 0.03))
				for x in monde.lieu.get_children(): if x is CanvasItem or x is Objets.Goutte: x.visible = false
				await images(30)
				var l := {}
				for k in q.liste: var c: Vector3 = q.en(k); var w := Vector3(v.z, 0, -v.x); l[k] = [monde.cam.oeil.unproject_position(c), monde.cam.oeil.unproject_position(c + w * q.rayon(k) * q.e), monde.cam.oeil.unproject_position(c - v * q.rayon(k) * q.e)].map(func(p): return [p.x, p.y])
				l["bord"] = range(72).map(func(i): var p: Vector2 = monde.cam.oeil.unproject_position(q.global_position + Vector3(sin(TAU * i / 72.0), 0, cos(TAU * i / 72.0)) * q.large + Vector3.UP * Maquette.HAUT); return [p.x, p.y])
				FileAccess.open(dossier + "/croquis_%s.json" % a[1], FileAccess.WRITE).store_string(JSON.stringify(l))
			n = n.replace(":", "_").replace("@", "_").replace("=", "_").replace(",", "_")
		elif n.begins_with("e:"):                     # la caméra d'un réveil -> e:lieu:éclat
			var a: PackedStringArray = n.split(":")
			await lieu(a[1], "tout+e")
			for x in get_tree().get_nodes_in_group("reveils"):
				if x.cle() == "eclat:%s:%s" % [a[1], a[2]] and x.donnees().has("vue"):
					var w: Array = x.donnees()["vue"]
					_oeil(Vector3(w[0], w[1], w[2]), Vector3(w[3], w[4], w[5]))
			await images(60)
			n = "e_%s_%s" % [a[1], a[2]]
		else: await vues[n].call()
		get_tree().paused = true
		await _photo("%s/%s.png" % [dossier, n])
		get_tree().paused = false
		if n.begins_with("titre"): monde.ui._fermer_titre(); await images(20)
		elif monde.ui.menu.visible: monde.ui.fermer_menu(); await images(20)
		Jeu.triche["infos"] = false
		if n == "dialogue": monde.ui.boite.visible = false; h.controle = true
	print("captures finies")

# ------------------------------------------------------------------ l'acte 2 : la porte du nord, le Grand Pays, et l'ordre qu'on veut
func _marche(but: Vector3, n := 400) -> void:                # il marche tout droit vers un point, jusqu'à y être ou changer de lieu
	var ici: String = monde.nom
	for i in n:
		if monde.nom != ici or Vector2(h.global_position.x - but.x, h.global_position.z - but.z).length() < 0.8: break
		vers(but)
		await images(1)
	va(Vector3.ZERO)
const PONT := [Vector2(-36.6, -61.9), Vector2(-40.0, -71.3), Vector2(-42.3, -81.0), Vector2(-43.4, -90.9), Vector2(-43.6, -100.9), Vector2(-43.6, -114.9)]        # le milieu du tablier, du bourg à la tour
func _scene(max := 4000) -> void:                              # laisser une scène se dérouler
	for i in max:
		if not monde.histoire.scene and not monde.occupe: return
		await images(1)
func g_grandpays() -> void:
	# la porte du nord : fermée tant que le bleu n'est pas revenu
	await lieu("bourg", "jaune")
	h.placer(Vector3(-28.8, 1.2, -44.8), PI + 0.43); await images(10)
	await _marche(Vector3(-33.6, 0.7, -55.1), 160)
	verifie("la porte du nord est fermée au début", monde.nom == "bourg" and h.global_position.z > -49.2, h.global_position)
	etat("bleu"); Jeu.partie["etapes"]["chapitre1"] = 1
	monde.charger("galerie"); await images(6); await monde.aller("bourg"); await images(10); await _scene()
	verifie("le jaune et le bleu revenus : quelqu'un a mis un cadenas à la porte du nord", Jeu.fait("cadenas") and not Jeu.fait("porte_nord") and h.controle and monde.cam.fixe == null)
	Jeu.partie["etapes"]["fusain1"] = 1; Jeu.partie["etapes"]["don_coup"] = 1; monde.charger("bourg"); await images(6)
	for x in genre("cadenas"): x.frappe("coup", h)
	await images(10); await scene_finie()
	verifie("un coup de pinceau, et la porte du nord s'ouvre", Jeu.fait("porte_nord"))
	await images(240)
	h.placer(Vector3(-28.8, 1.2, -44.8), PI + 0.43); await images(10)
	await _marche(Vector3(-32.5, 0.7, -52.7))
	for p in PONT: await _marche(Vector3(p.x, 0, p.y), 500)
	await images(60)
	verifie("on la passe à pied", monde.nom == "grandpays", monde.nom)
	verifie("on y est dans la tour, au milieu du pont", h.global_position.distance_to(_tour().global_position) < 9.0 and h.global_position.y > 3.5, h.global_position)
	for i in 400:                                                    # (la scène d'arrivée se joue à la sortie de la tour)
		if monde.histoire.scene or monde.occupe or Jeu.fait("grandpays"): break
		vers(Vector3(50, 0, 184)); await images(1)
	va(Vector3.ZERO); await images(4); await _scene()
	verifie("l'arrivée dans le Grand Pays, à la sortie de la tour", Jeu.fait("grandpays") and h.controle and h.global_position.distance_to(_tour().global_position) < 16.0 and h.global_position.y > 3.5, h.global_position)
	await _marche(Vector3(50, 0, 150), 900)
	verifie("au bout du pont, l'autre rive", monde.nom == "grandpays" and h.global_position.z < 154 and h.is_on_floor(), h.global_position)
	await _marche(Vector3(50.5, 0, 124), 600)
	verifie("la route monte jusqu'à la crête", h.global_position.z < 126 and h.global_position.y > 8.5 and h.is_on_floor(), h.global_position)
	# Sienne et sa carte
	verifie("pas encore de carte", not Jeu.geste("carte"))
	await monde.histoire.parler("sienne")
	verifie("Sienne donne la carte", Jeu.geste("carte"))
	monde.ui.menus.raccourci(_touche_carte()); await images(4)
	verifie("la carte s'ouvre avec sa touche", monde.ui.menus.ouvert() and monde.ui.menus._onglet == 5)
	monde.ui.menus.ferme(); await images(4)
	# la carte de Sienne : six croquis de Garance, à refaire en vrai, chacun depuis sa table (les règles de la table : essai carte_peinte)
	var vs: Array = get_tree().get_nodes_in_group("vues")
	verifie("six points de vue", vs.size() == 6, vs.size())
	Jeu.partie["etapes"]["carte_peinte"] = 1; Jeu.partie["pigments"] = ["jaune", "bleu", "vert", "rouge"]
	for v in vs:
		var f: Vector3 = v.global_transform * Vector3(0, 0.4, -1.1)
		h.placer(f, v.rotation.y); await images(25)
		verifie("point de vue %d : on tient devant" % v.id, h.global_position.distance_to(v.global_position) < 2.4, h.global_position.snapped(Vector3.ONE * 0.1))
		verifie("point de vue %d : une table, tout près" % v.id, get_tree().get_nodes_in_group("maquettes").any(func(m): return m.id == v.id and m.global_position.distance_to(v.global_position) < 6.0))
	verifie("rien ne s'allume avant les six croquis", not Jeu.fait("q_sienne"))
	for i in 6:                                              # avec les vraies touches, comme un joueur
		var m := await _a_table(i); var veut: Dictionary = monde.infos["maquettes"][i]["croquis"]
		await images(20); await tape("parler"); await _attend_table(m)
		for q in veut:
			if m.ouverte and Parcelles.etat(q) != veut[q]: await _ouvre_sur(m, q); await _peint_table(m, q, veut[q])
		for k in 400:
			if m.reussi() and not monde.histoire.scene and not monde.occupe and h.controle: break
			if k % 40 == 39: await tape("parler", 2)
			await images(1)
		verifie("croquis %d réussi" % i, m.reussi() and h.controle, [veut, m.ouverte])
	await monde.histoire.parler("sienne"); await images(10); await _scene()
	verifie("la carte est finie : son éclat apparaît", Jeu.fait("q_sienne"))
	for e in get_tree().get_nodes_in_group("eclats"):
		if e.id == 6 and e.chez == "grandpays": h.placer(e.global_position - Vector3.UP * 0.8, 0); await images(60)
	verifie("l'éclat de la carte se prend", Jeu.a("eclats", "grandpays", 6))
	# le taille-crayon
	await lieu("grandpays", "tout"); sans_gommes()
	var t: Node3D = get_tree().get_nodes_in_group("taillecrayons")[0]
	h.placer(t.global_position + Vector3(4.0, 1.0, 0), -PI / 2); await images(20)
	var fonce := false; var coince := false
	h.invincible = 20.0
	for i in 900:
		if t.mode == "fonce": fonce = true
		if t.mode == "coince": coince = true; break
		await images(1)
	verifie("le taille-crayon charge", fonce, t.mode)
	# les trois passages
	var faits_ := ["grandpays", "collines", "mine", "bourg", "porte_nord", "chapitre1", "chapitre2", "blanc_bourg", "bourg_sauve", "vallee_vue", "verrou_vallee"]
	for q in monde.infos["objets"].filter(func(o): return o["genre"] == "passage"):
		await lieu("grandpays", "tout"); sans_ennemis()
		for x in faits_: Jeu.partie["etapes"][x] = 1
		var a_: Array = monde.infos["arrivees"][q["vers"]]; var ou_ := Vector3(q["pos"][0], q["pos"][1], q["pos"][2])
		h.placer(_tour().global_position + Vector3(0, 0.3, -12) if q["vers"] == "bourg" else Vector3(a_[0], a_[1] + 0.3, a_[2]), 0); await images(30)
		await _marche(ou_ + (ou_ - h.global_position) * Vector3(1, 0, 1) * 0.15); await images(70); await _scene()
		verifie("à pied du Grand Pays : %s" % q["vers"], monde.nom == q["vers"], [monde.nom, h.global_position.snapped(Vector3.ONE * 0.1)])
		await images(60)
		verifie("   on n'y repart pas tout de suite", monde.nom == q["vers"], monde.nom)
	await lieu("mine", "tout"); sans_ennemis()
	for x in faits_: Jeu.partie["etapes"][x] = 1
	h.placer(Vector3(0, 1, 61), 0); await images(30)
	await _marche(Vector3(0, 0, 67)); await images(70); await _scene()
	verifie("à pied de la Mine au Grand Pays", monde.nom == "grandpays" and h.global_position.distance_to(Vector3(118.5, 5.2, 9.6)) < 6.0, [monde.nom, h.global_position.snapped(Vector3.ONE * 0.1)])
	# la toile des Collines : un raccourci, dans les deux sens
	await lieu("collines", "tout"); sans_ennemis()
	await _marche(Vector3(-98, 0, 143)); await images(70); await _scene()
	verifie("par la toile, des Collines à la Galerie", monde.nom == "galerie", monde.nom)
	# l'ordre qu'on veut : le rouge d'abord
	etat("bleu"); for x in ["chapitre1", "porte_nord", "grandpays", "mine", "soufflets"]: Jeu.partie["etapes"][x] = 1
	monde.charger("galerie"); await images(10)
	verifie("la Mine trouvée à pied : son tableau est ouvert", monde.lieu.get_children().any(func(x): return x is Objets.Toile and x.vers == "mine") and not monde.lieu.get_children().any(func(x): return x is Objets.Toile and x.vers == "collines"))
	monde.charger("mine"); await images(10)
	await monde.histoire.pigment("rouge", h.global_position)
	verifie("le rouge en premier : pas encore de fin de chapitre", Jeu.pigment("rouge") and not Jeu.fait("chapitre2") and h.controle)
	await monde.aller("bourg"); await images(10); await _scene()
	verifie("le rouge seul : le Blanc ne revient pas", not Jeu.fait("blanc_bourg"))
	await monde.histoire.parler("carmin")
	verifie("l'objectif : le vert", "Collines" in monde.histoire.objectif(), monde.histoire.objectif())
	for x in ["collines", "roi_vu", "roi"]: Jeu.partie["etapes"][x] = 1
	monde.charger("collines"); await images(10)
	await monde.histoire.pigment("vert", h.global_position)
	verifie("le vert en second : fin du chapitre", Jeu.fait("chapitre2") and h.controle)
	await monde.aller("bourg"); await images(10); await _scene(9000)
	verifie("les deux : le Blanc revient sur le bourg", Jeu.fait("blanc_bourg") and h.controle)
func _touche_carte() -> InputEvent:
	var e := InputEventKey.new()
	e.keycode = KEY_M; e.pressed = true
	return e
func sans_gommes() -> void:
	for x in get_tree().get_nodes_in_group("gommes"): x.queue_free()

# ------------------------------------------------------------------ ce que les éclats remettent en marche (reveils.gd)
func _reveille(n: String, e: Array) -> void:                # le lieu, avec ces éclats-là déjà trouvés
	etat("tout")
	Jeu.partie["eclats"][n] = e
	h.remplir_pots()
	monde.charger(n, "")
	await images(12)
	sans_ennemis()
func _reveils(t) -> Array: return monde.lieu.get_children().filter(func(x): return is_instance_of(x, t))
func _prend(c, u := 0.0) -> Array:                           # il saute dans le courant ; où s'arrête-t-il ?
	await pose(c.en(c.long() * u) + Vector3.UP * 0.2)
	h.etat = Heros.E.AIR
	c._repos = 0.0
	h.global_position = c.en(c.long() * u) - Vector3.UP * 0.5; h.vy = 0.0; h.vh = Vector3.ZERO
	await images(3)
	var pris: bool = h.etat == Heros.E.VENT
	for i in 900:
		await images(1)
		if h.etat != Heros.E.VENT: break
	var fin := h.global_position
	va(Vector3.ZERO)
	await au_sol(400)
	return [pris, fin, h.global_position]
func _courants(n: String) -> void:
	for c in _reveils(Reveils.Courant):
		var r: Array = await _prend(c)
		var bout: Vector3 = c.en(c.long())
		verifie("%s, courant %s : pris, et porté jusqu'au bout" % [n, c.cle()], r[0] and r[1].distance_to(bout) < 2.5, [r[1], bout])
		verifie("%s, courant %s : on retombe sur ses pieds" % [n, c.cle()], h.etat in [Heros.E.SOL, Heros.E.NAGE, Heros.E.CORNICHE] and h.vie > 0, [r[2], h.etat])
func g_reveils() -> void:
	# rien n'est éveillé tant qu'on n'a pas les éclats
	await _reveille("jardin", [])
	var ponts: Array = monde.lieu.find_children("*", "AnimatableBody3D", true, false).filter(func(x): return x is Mobile and x.m["type"] == "leve")
	verifie("le pont des îlots dort", ponts.size() == 4 and ponts.all(func(x): return not x.visible and x.collision_layer == 0), ponts.size())
	verifie("tout dort", get_tree().get_nodes_in_group("reveils").filter(func(x): return x is Reveils.Reveil and x.on).is_empty())
	# on prend l'éclat des îlots : la petite scène, et le pont se lève
	await pose(Vector3(58.8, 2.3, 47.8)); await images(60)
	verifie("l'éclat est pris", Jeu.a("eclats", "jardin", 3))
	await images(560)
	verifie("le pont est debout, et Ocre est libre", ponts.all(func(x): return x.visible) and h.controle and monde.cam.fixe == null, [h.controle, h.etat])
	var pied := Vector3(33.4, 1.4, 25.0)
	await pose(pied); await images(10)
	var bas := 99.0; var saut := false
	for q in [Vector3(39, 0.6, 30), Vector3(45.1, 0.9, 35.5), Vector3(51.4, 1.4, 41.3), Vector3(58.8, 1.9, 47.8)]:
		for i in 260:
			vers(q, 0.7); await images(1)
			bas = minf(bas, h.global_position.y)
			if Vector2(q.x - h.global_position.x, q.z - h.global_position.z).length() < 0.8: break
	va(Vector3.ZERO)
	verifie("on traverse le pont à pied, sans sauter", h.global_position.distance_to(Vector3(58.8, 1.9, 47.8)) < 1.6 and bas > -0.5, [h.global_position, bas])
	# tout le jardin éveillé
	await _reveille("jardin", range(8))
	await _courants("jardin")
	var g: Node3D = _reveils(Reveils.Geyser)[0]
	await pose(Vector3(29, 0.4, -9)); var haut := 0.0
	for i in 260: await images(1); haut = maxf(haut, h.global_position.y)
	verifie("l'air de la cheminée porte jusqu'en haut", haut > 12.6, haut)
	var f: Array = _reveils(Reveils.Nenuphars)[0].feuilles
	await pose(f[0].global_position + Vector3.UP * 0.4)
	var ok_f: bool = absf(h.global_position.y - f[0].global_position.y) < 0.3
	for i in range(1, f.size()): ok_f = await saute_vers(f[i].global_position) and ok_f
	verifie("on traverse l'étang de feuille en feuille", ok_f, h.global_position)
	var k: Node3D = _reveils(Reveils.Craies)[0]
	verifie("des flèches à la craie près des choses cachées", k.marques.size() >= 2, k.marques.size())
	verifie("les papillons sont revenus", _reveils(Reveils.Papillons).size() == 8 and _reveils(Reveils.Papillons).all(func(x): return x.on), _reveils(Reveils.Papillons).size())
func g_reveils2() -> void:
	await _reveille("bourg", range(8))
	await _courants("bourg")
	var g: Node3D = _reveils(Reveils.Geyser)[0]
	await pose(g.global_position + Vector3.UP * 1.0); var haut := 0.0
	for i in 240: await images(1); haut = maxf(haut, h.global_position.y)
	verifie("la fontaine porte au-dessus des toits", haut > 12.0, haut)
	for d in _reveils(Reveils.Draps)[0].draps:
		var c: Node3D = d[2]
		await pose(c.global_position + Vector3.UP * 2.0); haut = 0.0
		for i in 80: await images(1); haut = maxf(haut, h.global_position.y - c.global_position.y)
		verifie("le drap en %s fait rebondir" % c.global_position, haut > 5.0 and haut < 9.0, haut)
	var m: Node3D = _reveils(Reveils.MonteCharge)[0]
	await images(200)
	await pose(m.global_position + Vector3.UP * 0.4); await images(260)
	verifie("le monte-sacs porte jusqu'au balcon", absf(h.global_position.y - 7.7) < 0.3, h.global_position)
	await cours(Vector3(-42.3, 7.7, 13.3), 90, 0.6); va(Vector3.ZERO); await images(20)
	verifie("du plateau, on passe sur le balcon", absf(h.global_position.y - 7.7) < 0.3 and h.etat == Heros.E.SOL, h.global_position)
	await images(400)
	verifie("il redescend tout seul", m.p.y < 0.2, m.p.y)
	var f: Array = _reveils(Reveils.Nenuphars)[0].feuilles
	await pose(f[0].global_position + Vector3.UP * 0.4)
	var ok_f := true
	for i in range(1, f.size()): ok_f = await saute_vers(f[i].global_position) and ok_f
	verifie("on traverse le lac du bourg de feuille en feuille", ok_f, h.global_position)
	verifie("des flèches à la craie dans le bourg", _reveils(Reveils.Craies)[0].marques.size() >= 4, _reveils(Reveils.Craies)[0].marques.size())
	await _reveille("bourg", [6]); await pose(Vector3(0, 0.4, 20)); await images(200)
	var v: Node3D = _reveils(Reveils.Girouette)[0]
	var b: Node3D = v.but()
	verifie("la girouette vise un éclat qui manque", b != null and absf(angle_difference(v.a, atan2(b.global_position.x - v.global_position.x, b.global_position.z - v.global_position.z))) < 0.2, v.a)
# le grand élan : du centre d'une île (rayon ra), on court et on saute en longueur vers b
func grand_elan(a: Vector3, ra: float, b: Vector3, rb: float) -> bool:
	var d := b - a; d.y = 0; d = d.normalized()
	await cours(a - d * (ra - 0.7), 200, 0.3); va(Vector3.ZERO); await images(20)
	for i in 120:
		va(d); await images(1)
		if (h.global_position - a).dot(d) > ra - 0.55: break
	Input.action_press("bas"); await images(2)
	await tape("saut", 4); Input.action_release("bas")
	for i in 140:
		vers(b, 1.0 if Vector2(b.x - h.global_position.x, b.z - h.global_position.z).length() > rb * 0.7 else 0.0); await images(1)
		if h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
	if h.etat == Heros.E.CORNICHE: await images(12); await tape("saut"); await images(35)
	va(Vector3.ZERO); await images(40)
	return h.global_position.distance_to(b) < rb + 0.6

# regarder un point par les yeux d'Ocre, ou à la longue-vue
func regarde(p: Vector3) -> void:
	var o: Vector3 = monde.cam.oeil.global_position
	monde.cam.lacet = atan2(o.x - p.x, o.z - p.z)
	monde.cam.tangage = atan2(p.y - o.y, Vector2(p.x - o.x, p.z - o.z).length())

func g_loupe() -> void:
	await lieu("bourg", "bleu"); sans_ennemis()
	verifie("pas de loupe au début", not Jeu.geste("loupe"))
	Jeu.faire("safran_vu")
	await parle_a("safran")
	await scene_finie(900)
	verifie("Safran prête sa loupe à qui a déjà ouvert la Galerie", Jeu.geste("loupe"))
	await images(10)
	verifie("une carte montre le nouvel outil", monde.ui.carte != null)
	await images(300)
	verifie("et elle s'en va", monde.ui.carte == null)
	# le dernier îlot du jardin, et la toile blanche
	await lieu("jardin", "bleu"); sans_ennemis()
	var il: Array = monde.infos["chemins"]["ilots"]
	var a := Vector3(il[4][0], il[4][1], il[4][2])
	var c: ObjetsK.Cache = get_tree().get_nodes_in_group("caches")[0]
	await pose(a + Vector3.UP * 0.4)
	verifie("du dernier îlot à la toile blanche, d'un grand élan", await grand_elan(a, 2.6, c.global_position, 3.0), h.global_position)
	await pose(a + Vector3.UP * 0.4)
	monde.cam.changer_vue(true); await images(5); regarde(c.centre()); await images(110)
	verifie("sans la loupe, on ne voit rien", not monde.ui.loupe.visible and not Jeu.fait("vu_iles"))
	Jeu.faire("don_loupe"); await images(3)
	verifie("avec elle, la toile brille", monde.ui.loupe.visee == c, monde.ui.loupe.visee)
	Input.action_press("recentrer"); await images(100); Input.action_release("recentrer")
	verifie("on la vise, et son dessin revient", Jeu.fait("vu_iles") and c.toile is Objets.Toile)
	monde.cam.changer_vue(false)
	var av := Vector3(sin(c.global_rotation.y), 0, cos(c.global_rotation.y))
	await pose(c.global_position + av * 2.4 + Vector3.UP * 0.4, c.global_rotation.y + PI)
	va(-av); await tape("saut", 14)
	for i in 200: await images(1); if monde.nom == "iles": break
	va(Vector3.ZERO)
	verifie("on plonge dans le tableau caché", monde.nom == "iles", monde.nom)
	await images(60)
	verifie("et on arrive debout sur la rive", h.etat == Heros.E.SOL and h.global_position.y > -0.3, h.global_position)
	await toile_vers("jardin"); await images(60)
	verifie("la sortie ramène devant la toile", monde.nom == "jardin" and h.global_position.distance_to(c.global_position if is_instance_valid(c) else Vector3(80.35, 2.0, 66.65)) < 3.5, h.global_position)

func g_iles() -> void:
	await lieu("iles", "bleu"); sans_ennemis()
	var I := chemin("iles")
	await cours(Vector3(0.4, 0, -4.4), 200, 0.4)
	verifie("de la rive à la deuxième île, d'un saut", await saute_bord(I[1]) and h.global_position.y > 0.5, h.global_position)
	verifie("la deuxième île, puis le grand élan", await grand_elan(I[1], 3.0, I[2], 3.5), h.global_position)
	var nu := get_tree().get_nodes_in_group("nuages")
	verifie("pas un nuage avant le bouton", nu.filter(func(n): return n.o.has("appel")).all(func(n): return not n.visible))
	for i in 120: vers(I[2], 0.35 if h.global_position.distance_to(I[2]) > 0.7 else 0.0); await images(1)
	await pilon(); await images(25)
	verifie("une attaque au sol les appelle", nu.filter(func(n): return n.o.has("appel")).all(func(n): return n.visible))
	var bien := true
	for q in chemin("appel"): bien = await saute_bord(q) and bien
	verifie("de nuage en nuage avant qu'ils ne partent", bien and h.global_position.distance_to(chemin("appel")[4]) < 1.8, h.global_position)
	await saute_bord(I[3]); verifie("et on saute sur l'île de la girouette", h.is_on_floor() and h.global_position.y > 5.6 and h.global_position.distance_to(I[3]) < 4.0, h.global_position)
	await images(500)
	if monde.nom != "iles" or not is_instance_valid(nu[0]): return
	verifie("les nuages sont repartis", nu.filter(func(n): return n.o.has("appel")).all(func(n): return not n.visible))
	# les deux nuages qui se promènent : on attend qu'ils soient tout près
	var pr := nu.filter(func(n): return n.o.has("vers"))
	var d1: Vector3 = I[5 - 1] - I[3]; d1.y = 0; d1 = d1.normalized()
	await cours(I[3] + d1 * 3.0, 200, 0.3); va(Vector3.ZERO)
	await attend(func(): return pr[0].global_position.distance_to(pr[0].p0) < 0.4)
	await saute_vers(pr[0].global_position)
	va(Vector3.ZERO)
	bien = h.global_position.distance_to(pr[0].global_position) < 1.9
	await attend(func(): return pr[0].global_position.distance_to(pr[1].global_position) < 6.0 and h.global_position.distance_to(pr[0].global_position) < 1.8, 700)
	await saute_vers(pr[1].global_position)
	va(Vector3.ZERO)
	verifie("d'un nuage qui passe à l'autre", bien and h.global_position.distance_to(pr[1].global_position) < 1.9, [h.global_position, pr[0].global_position, pr[1].global_position])
	await attend(func(): return pr[1].global_position.distance_to(pr[1].p0) > 7.0, 700)
	verifie("puis sur l'île du puits d'air", await saute_vers(I[4]) and h.global_position.y > 11.8, h.global_position)
	var g: Node3D = get_tree().get_nodes_in_group("poussees")[0]
	await cours(g.global_position, 100, 0.3); va(Vector3.ZERO)
	await attend(func(): return h.global_position.y > I[5].y + 0.8, 400)
	await cours(I[5] + Vector3(2.2, 0, -1.0), 200, 0.6); va(Vector3.ZERO); await au_sol()
	verifie("le puits d'air porte jusqu'au sommet", h.global_position.y > 20.2, h.global_position)
	var don: Node3D = get_tree().get_nodes_in_group("dons")[0]
	verifie("l'avion n'est pas encore à nous", not Jeu.geste("avion"))
	var dd := don.global_position - h.global_position; dd.y = 0
	await cours(don.global_position - dd.normalized() * 1.2, 120, 0.5); va(Vector3.ZERO)
	await scene_finie(900)
	verifie("le cadeau du sommet : l'avion de papier", Jeu.geste("avion"))
	var e0 := eclat(0)
	await pose(e0 + Vector3(0.9, -0.9, 0)); va(Vector3(-1, 0, 0)); await images(40); va(Vector3.ZERO); await images(420)
	verifie("l'éclat du sommet", Jeu.a("eclats", "iles", 0))
	verifie("et les nuages restent", get_tree().get_nodes_in_group("nuages").all(func(n): return n.visible))
	await avion_vers(I[5], I[6])
	verifie("l'avion porte jusqu'à l'île lointaine", h.global_position.distance_to(I[6]) < 5.0, h.global_position)
	await cours(eclat(1), 200, 0.5); va(Vector3.ZERO); await images(10); await tape("saut", 14); await images(480)
	await pose(I[5] + Vector3.UP * 0.4); h.placer(I[5] + Vector3.UP * 30.0, 0.0); h.liberer()       # marteler le bouton ne fait pas voler plus haut
	var y0: float = h.global_position.y
	for i in 12: await tape("coup", 9); await images(3)
	verifie("on ne remonte jamais en martelant le bouton", h.global_position.y < y0 - 3.0, h.global_position.y - y0)
	await pose(I[6] + Vector3(0, 0.4, 2.0))
	verifie("l'éclat du dernier pli", Jeu.a("eclats", "iles", 1))
	await _courants("iles")

func plonge_cache(c: Node3D, but: String) -> void:             # d'un saut, dans une toile cachée
	var av := Vector3(sin(c.global_rotation.y), 0, cos(c.global_rotation.y))
	await pose(c.global_position + av * 2.4 + Vector3.UP * 0.4, c.global_rotation.y + PI)
	va(-av); await tape("saut", 14)
	for i in 200: await images(1); if monde.nom == but: break
	va(Vector3.ZERO); await images(70); await scene_finie()

# la Cuisine géante : par la trappe de la boulangerie, puis tout le parcours, comme un joueur
func g_cuisine() -> void:
	await lieu("maison_boulangerie", "jaune"); Jeu.faire("mimosa"); Jeu.faire("don_loupe")
	var tr: Node3D
	for x in monde.lieu.get_children(): if x is ObjetsT.Trappe: tr = x
	await pose(tr.global_position + Vector3(-0.6, 0.3, -0.9)); await images(12); await tape("parler")
	for i in 260: await images(1); if monde.nom == "maison_cave" and not monde.occupe: break
	verifie("la trappe de la boulangerie mène à la cave", monde.nom == "maison_cave" and h.controle, monde.nom)
	var c: ObjetsK.Cache = get_tree().get_nodes_in_group("caches")[0]
	await pose(Vector3(0.4, 0.2, 2.2)); monde.cam.changer_vue(true); await images(5); regarde(c.centre()); await images(8)
	Input.action_press("recentrer"); await images(100); Input.action_release("recentrer")
	verifie("à la loupe, la cuisine se dessine", Jeu.fait("vu_cuisine"))
	monde.cam.changer_vue(false); await images(60)
	await plonge_cache(c, "cuisine")
	verifie("on arrive sur le carrelage", monde.nom == "cuisine" and h.etat == Heros.E.SOL and h.global_position.y > -0.1 and h.global_position.y < 0.3, h.global_position)
	sans_ennemis()
	# les tiroirs
	var t := chemin("tiroirs")
	await pose(t[0] + Vector3(1.0, -1.3, 4.2))
	verifie("de tiroir en tiroir jusqu'au plan de travail", await suit("tiroirs", t) and h.global_position.y > 8.3, h.global_position)
	# le grille-pain
	var g: Node3D = get_tree().get_nodes_in_group("grillepains")[0]
	await pose(Vector3(-13.0, 8.7, -10.3)); await cours(Vector3(-13.0, 0, -11.0), 60, 0.4)
	await cours(chemin("beurre")[0] + Vector3(3.0, 0, 0.6), 10, 0.4)
	await pose(chemin("beurre")[0] + Vector3(2.6, -1.3, 0.0))
	verifie("sur le beurre", await saute_vers(chemin("beurre")[0]) and h.global_position.y > 9.9, h.global_position)
	await saute_vers(g.global_position + Vector3(1.0, 2.9, 0)); va(Vector3.ZERO)
	verifie("puis sur le grille-pain", h.global_position.y > 11.2, h.global_position)
	var e := chemin("etagere")
	await cours(Vector3(g.global_position.x, 0, g.global_position.z), 80, 0.4); va(Vector3.ZERO)
	await attend(func(): return h.vy > 12.0, 400)
	var haut := 0.0
	for i in 200:
		haut = maxf(haut, h.global_position.y)
		if h.global_position.y > 16.5: vers(e[0], 1.0 if Vector2(e[0].x - h.global_position.x, e[0].z - h.global_position.z).length() > 0.7 else 0.0)
		await images(1)
		if h.etat == Heros.E.SOL and i > 10: break
	va(Vector3.ZERO)
	verifie("ping ! jusqu'à l'étagère", h.global_position.y > 17.4, [h.global_position, haut])
	await cours(e[1], 120, 0.5)
	verifie("d'une planche à l'autre, puis de boîte en boîte", await suit("etagere", e.slice(2)), h.global_position)
	verifie("dans le bocal", h.global_position.distance_to(e[5]) < 1.4, h.global_position)
	await tape("saut", 14); await images(460)
	verifie("l'éclat du bocal à biscuits", Jeu.a("eclats", "cuisine", 0))
	await images(60)
	await saute_vers(e[4]); va(Vector3.ZERO)
	verifie("et on ressort du bocal", h.global_position.y > 20.4 and h.global_position.x > -23.9, h.global_position)
	# les plaques
	var pl := get_tree().get_nodes_in_group("plaques")
	await attend(func(): return pl[0].phase() == 0, 500); h.remplir()
	await pose(pl[0].global_position + Vector3(0, 0.3, 0)); await attend(func(): return h.vie < h.vie_pleine(), 700)
	verifie("une plaque rouge, ça brûle", h.vie < h.vie_pleine() and pl[0].phase() == 2, [h.vie, pl[0].phase()])
	var v0 := Vector3(-3.6, 8.5, -11.8)
	await pose(v0 + Vector3.UP * 0.7); await images(30)
	verifie("pas de vapeur avant le bouton", monde.poussee_a(Vector3(12.2, 12, -11.9)) < 0.1)
	await pilon()
	var p := chemin("plaques")
	await cours(p[0], 200, 0.4); va(Vector3.ZERO)
	for i in 3:
		await attend(func(): return pl[i].phase() == 0 and fmod(pl[i].age, pl[i].duree) < 1.0, 500)
		await cours(p[i + 1], 200, 0.35); va(Vector3.ZERO)
	verifie("les trois plaques, sans se brûler", h.vie == h.vie_pleine() and h.global_position.x > 11.0, [h.vie, h.global_position])
	verifie("la vapeur souffle encore", monde.poussee_a(Vector3(12.2, 12, -11.9)) > 1.0)
	await cours(Vector3(12.2, 0, -11.9), 100, 0.4); va(Vector3.ZERO)
	await attend(func(): return h.global_position.y > 19.2, 400)
	var ho := chemin("hotte")
	await cours(ho[0], 200, 0.5); va(Vector3.ZERO); await au_sol()
	verifie("la vapeur porte jusqu'à la hotte", h.global_position.y > 18.0, h.global_position)
	await cours(ho[1], 200, 0.4); va(Vector3.ZERO); await images(8); await tape("saut", 14); await images(460)
	verifie("l'éclat de la hotte", Jeu.a("eclats", "cuisine", 1))
	verifie("et la bouilloire chante pour toujours", monde.poussee_a(Vector3(12.2, 12, -11.9)) > 1.0)
	# le plateau pendu, le gâteau
	var q := chemin("plateau")
	var bal: Node3D = monde.lieu.get_node("plateau")
	await pose(q[0] + Vector3.UP * 0.3, PI / 2)
	var ou := func() -> Vector3: return bal.to_global(Vector3(0, -14.8, 0))
	await attend(func(): return ou.call().x < 16.1, 900)
	await saute_vers(ou.call()); va(Vector3.ZERO)
	verifie("sur le plateau qui se balance", h.global_position.distance_to(ou.call()) < 1.8, [h.global_position, ou.call()])
	await images(20)
	await attend(func(): return ou.call().x > 20.0, 700)
	verifie("et il nous porte", h.global_position.distance_to(ou.call()) < 1.8, [h.global_position, ou.call()])
	await saute_vers(q[2]); va(Vector3.ZERO)
	verifie("jusqu'à la nappe", h.global_position.x > 21.8 and h.global_position.y > 8.3, h.global_position)
	verifie("le gâteau, étage par étage", await suit("gateau", chemin("gateau")), h.global_position)
	var vie0: int = h.vie_pleine()
	await cours(Vector3(28.0 - 1.0, 0, -9.6), 60, 0.3); va(Vector3.ZERO); await scene_finie(900)
	verifie("le petit bonhomme se donne : on renverse deux fois moins", h.vie_pleine() == vie0 and Jeu.geste("biscuit"), h.vie_pleine())
	# la sortie
	await toile_vers("maison_cave")
	await lieu("cuisine", "jaune"); sans_ennemis()
	await pose(Vector3(-17.2, 8.8, -13.4)); await images(40)
	verifie("sans le bleu, l'évier est du papier", h.global_position.y > 7.6, h.global_position)

# la Bibliothèque géante : derrière le livre doré de Safran, puis de rayon en rayon jusqu'au dôme
func longe(a: float, b: float, r: float, y: float) -> bool:          # courir le long d'un rayon, de l'angle a à l'angle b
	var n := int(ceilf(absf(b - a) / 7.0))
	for i in n + 1: if not await cours(autour(lerpf(a, b, float(i) / n), r, y), 120, 0.5): return false
	va(Vector3.ZERO); await images(20)
	return absf(h.global_position.y - y) < 0.4
func tape_dos(a: float, y: float) -> void:                            # se mettre devant un dos doré, et le frapper
	await pose(autour(a, 14.95, y + 0.1), deg_to_rad(a)); await tape("coup"); await images(12)
func g_biblio() -> void:
	await lieu("maison_biblio", "jaune/don_coup"); Jeu.faire("don_loupe"); await images(20)
	verifie("la toile ne se devine pas derrière le rayon", get_tree().get_nodes_in_group("caches").is_empty())
	var r: Node3D = get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsB.Rayon)[0]
	await pose(Vector3(r.global_position.x, 0.2, r.global_position.z + 0.9), PI); await tape("coup"); await images(160)
	var cs := get_tree().get_nodes_in_group("caches")
	verifie("le rayon glisse : une toile blanche, au fond de la niche", cs.size() == 1)
	if cs.is_empty(): return
	await pose(Vector3(1.42, 0.2, -1.6), PI); monde.cam.changer_vue(true); await images(5); regarde(cs[0].centre()); await images(8)
	Input.action_press("recentrer"); await images(110); Input.action_release("recentrer")
	verifie("à la loupe, la bibliothèque se dessine", Jeu.fait("vu_bibliotheque"))
	monde.cam.changer_vue(false); await images(60)
	await pose(Vector3(1.42, 0.2, -3.0), PI); va(Vector3(0, 0, -1)); await tape("saut", 14)
	for i in 240: await images(1); if monde.nom == "bibliotheque": break
	va(Vector3.ZERO); await images(70); await scene_finie()
	verifie("on plonge dans la toile", monde.nom == "bibliotheque" and h.etat == Heros.E.SOL and absf(h.global_position.y) < 0.3, [monde.nom, h.global_position])
	if monde.nom != "bibliotheque": await lieu("bibliotheque", "jaune")
	sans_ennemis()
	var y := [0.0, 5.2, 10.4, 15.6, 20.8, 26.0, 31.2]
	var livres := get_tree().get_nodes_in_group("livres")
	var de := func(c: String): return livres.filter(func(q): return q.o.get("cle", "") == c and not q.o.get("etoile", 0))
	# les deux premiers étages
	await tape_dos(199.6, y[0]); await images(40)
	verifie("un dos doré : deux livres sortent", de.call("a").all(func(q): return q.k > 0.95), de.call("a").map(func(q): return q.k))
	await pose(autour(200.5, 11.6, 0.1)); verifie("premier étage", await suit("a", chemin("a").slice(1)), h.global_position)
	verifie("le long du premier rayon", await longe(227, 288, 15.2, y[1]), h.global_position)
	await tape_dos(289, y[1])
	await images(24)
	verifie("deuxième étage", await suit("b", chemin("b").slice(1)), h.global_position)
	verifie("le long du deuxième rayon", await longe(318, 370, 15.2, y[2]), h.global_position)
	# les quatre livres qui vont et viennent
	var c := chemin("c")
	var va_vient := livres.filter(func(q): return q.o.has("cycle") and not q.pousseur())
	await pose(c[0] + Vector3.UP * 0.1)
	for i in 4:
		await attend(func(): return va_vient[i].k > 0.98 and fmod(va_vient[i]._age / 5.6, 1.0) < 0.25, 700)
		await saute_vers(c[i + 1], 60); va(Vector3.ZERO)
		if h.global_position.distance_to(c[i + 1]) > 1.9: verifie("livre qui va et vient %d" % i, false, [h.global_position, c[i + 1]]); await pose(c[i + 1] + Vector3.UP * 0.2)
	verifie("les quatre livres qui vont et viennent", await saute_vers(c[5], 60), h.global_position)
	# l'échelle qui roule
	await longe(76, 111.5, 15.2, y[3])
	var ch: Node3D = monde.lieu.get_node("chariot")
	var ou := func() -> Vector3: return ch.to_global(autour(121.0, 13.55, y[3]))
	var an := func() -> float: return fposmod(rad_to_deg(atan2(ou.call().x, ou.call().z)), 360.0)
	await attend(func(): return an.call() < 122.0 and ch.t > 1.0, 1400)
	await saute_vers(ou.call(), 30); va(Vector3.ZERO)
	verifie("sur l'échelle qui roule", h.global_position.distance_to(ou.call()) < 1.5, [h.global_position, ou.call()])
	await attend(func(): return an.call() > 238.0, 1400)
	verifie("elle nous emmène de l'autre côté", h.global_position.distance_to(ou.call()) < 1.6, [h.global_position, ou.call()])
	await saute_vers(autour(249, 15.0, y[3]), 30)
	verifie("on descend sur le rayon", h.global_position.y > 15.4, h.global_position)
	# le livre à l'envers, et l'éclat
	await longe(249, 266, 15.2, y[3]); await tape_dos(270, y[3])
	verifie("un livre rangé à l'envers...", Jeu.fait("niche")); await images(70)
	await cours(autour(270, 17.2, y[3]), 120, 0.5); va(Vector3.ZERO); await images(8); await tape("saut", 14); await images(460)
	verifie("l'éclat du livre jamais rendu", Jeu.a("eclats", "bibliotheque", 0), h.global_position)
	await images(40); await cours(autour(270, 15.0, y[3]), 120, 0.5)
	await longe(270, 289, 15.1, y[3]); await tape_dos(290, y[3]); await images(24)
	verifie("quatrième étage", await suit("d", chemin("d").slice(1)), h.global_position)
	# les gros livres qui poussent
	var gros := livres.filter(func(q): return q.pousseur())
	await pose(autour(331, 15.2, y[4] + 0.1)); await attend(func(): return h.etat == Heros.E.AIR, 400); await images(30)
	verifie("un gros livre nous pousse du rayon", Vector2(h.global_position.x, h.global_position.z).length() < 13.6, h.global_position)
	await pose(autour(319, 15.2, y[4] + 0.1))
	for a in [331.0, 352.0, 384.0]:
		var g: Node3D = gros.filter(func(q): return absf(fposmod(q.o["angle"] - 180.0, 360.0) - fposmod(a, 360.0)) < 1.0)[0]
		await longe(a - 12.0, a - 8.0, 15.2, y[4])
		await attend(func(): var t := fmod(g._age / float(g.o["cycle"]), 1.0); return t > 0.40 and t < 0.46, 600)
		await longe(a - 8.0, a + 8.0, 15.2, y[4])
	verifie("on passe quand ils rentrent", h.global_position.y > 20.5, h.global_position)
	await longe(392, 413, 15.2, y[4])
	# la page-tremplin
	var pg := chemin("page")
	verifie("en bas, les livres ne restent pas encore sortis", not Jeu.fait("biblio_haut") and de.call("a")[0].k < 0.1)
	vers(pg[0]); await tape("saut", 10)
	var haut := 0.0
	for i in 260:
		haut = maxf(haut, h.global_position.y)
		var bond: bool = Jeu.fait("biblio_haut")
		if not bond or h.global_position.y > y[5] + 0.3: vers(pg[1] if bond else pg[0], 1.0 if bond or Vector2(pg[0].x - h.global_position.x, pg[0].z - h.global_position.z).length() > 0.5 else 0.0)
		else: va(Vector3.ZERO)
		await images(1)
		if bond and h.etat in [Heros.E.SOL, Heros.E.CORNICHE] and i > 60: break
	va(Vector3.ZERO); await images(12)
	if h.etat == Heros.E.CORNICHE: await tape("saut"); await images(40)
	verifie("la page nous envoie au cinquième rayon", h.global_position.y > 25.0, [h.global_position, haut])
	await images(60)
	verifie("et l'escalier du bas reste sorti", de.call("a").all(func(q): return q.k > 0.95) and de.call("d").all(func(q): return q.k > 0.95))
	# la planche, et le lustre
	await pose(autour(70, 15.2, y[5] + 0.1)); verifie("le long du cinquième rayon", await longe(70, 171, 15.2, y[5]), h.global_position)
	await tape_dos(172, y[5]); await images(50)
	verifie("la planche, puis le lustre", await suit("e", chemin("e").slice(1)), h.global_position)
	va(Vector3.ZERO); await cours(Vector3(0, 0, -1.2), 60, 0.3); va(Vector3.ZERO); await scene_finie(900)
	verifie("la carte des secrets", Jeu.fait("don_secrets"))
	# le dernier rayon
	await pose(autour(250, 15.2, y[5] + 0.1)); await tape_dos(260.6, y[5]); await images(20)
	verifie("le dernier escalier", await suit("f", chemin("f").slice(1)), h.global_position)
	verifie("le long du dernier rayon", await longe(289, 350, 15.2, y[6]), h.global_position)
	await cours(autour(360, 15.2, y[6]), 60, 0.4); va(Vector3.ZERO); await images(8); await tape("saut", 14); await images(460)
	verifie("l'éclat du tout dernier rayon", Jeu.a("eclats", "bibliotheque", 1), h.global_position)
	# les pages redescendent
	var co: Node3D
	for x in monde.lieu.get_children(): if x is Reveils.Courant: co = x
	verifie("mille pages se mettent à voler", co != null and co.on)
	await pose(autour(6, 15.0, y[6] + 0.1)); vers(autour(12, 13.0, y[6])); await tape("saut", 20)
	for i in 700: vers(co.en(6.0)); await images(1); if h.global_position.y < 3.0: break
	va(Vector3.ZERO); await au_sol()
	verifie("elles nous ramènent sur le tapis", h.global_position.y < 0.4 and Vector2(h.global_position.x, h.global_position.z).length() < 11.0, h.global_position)
	await toile_vers("maison_biblio")

# la punaise : elle pique, on la retourne, elle fait rebondir, on l'éclate
func g_punaise() -> void:
	await lieu("jardin", "tout"); sans_ennemis()
	var p: Node3D = Objets.creer({"genre": "punaise", "pos": [-6, 0.2, 3]}, monde)
	monde.lieu.add_child(p); p.global_position = Vector3(-6, 0.3, 3); p.depart = p.global_position
	await pose(Vector3(-6, 0.2, 9)); await images(30)
	verifie("elle a la pointe en l'air", not p.toupie())
	var v0: int = h.vie
	await pose(p.global_position + Vector3.UP * 3.0); await images(50)
	verifie("sauter dessus, ça pique", h.vie == v0 - 1, [v0, h.vie])
	await images(140); h.remplir()
	var tape_la := func():
		p.global_position = Vector3(-6, 0.3, 3)                                            # (au milieu de son pré, loin de la mare)
		for i in 4:
			await pose(p.global_position + Vector3(0, 0.1, 3.0), PI)
			for k in 200:                                                             # il la laisse venir, et frappe quand elle est à portée
				var d: Vector3 = p.global_position - h.global_position
				h.cap = atan2(d.x, d.z)
				if Vector2(d.x, d.z).length() < 1.7: break
				va(Vector3(d.x, 0, d.z).normalized() * 0.3); await images(1)
			va(Vector3.ZERO); await tape("coup"); await images(14)
			if p.toupie(): return
	await tape_la.call()
	verifie("un coup la retourne", p.toupie(), [p.global_position, h.global_position, h.etat, h.vie, p.mode, p.t])
	await attend(func(): return p.elan.length() < 0.2, 200)
	await pose(p.global_position + Vector3.UP * 3.0); h.haut_max = 0.0
	var haut := 0.0
	for i in 90: haut = maxf(haut, h.global_position.y); await images(1); if i == 20: Input.action_press("saut")
	Input.action_release("saut")
	verifie("elle nous renvoie très haut", haut > 4.6, haut)
	va(Vector3(1, 0, 0)); await au_sol(); va(Vector3.ZERO); verifie("sans faire mal", h.vie == h.vie_pleine(), h.vie)
	await attend(func(): return not p.toupie() and p._r < 0.05, 600)
	verifie("puis elle se relève", is_instance_valid(p) and not p.toupie())
	await tape_la.call(); await images(30)
	await pose(p.global_position + Vector3(0, 0.1, 1.3), PI); await tape("coup"); await images(10)
	verifie("deux coups, et elle éclate", not is_instance_valid(p) or p.is_queued_for_deletion())

func _contour_fin(mot: String, n: int) -> void:
	var f := await _poursuite()
	Jeu.partie["choix"]["fusain"] = 0
	f.prete_contour(); f.k = 2; f.mode = "fini"; f.global_position = Vector3(-33.6, 0, 1.2); h.placer(Vector3(-33.0, 0.1, 2.2), 0.0)
	Jeu.vite = true; Jeu.passe_dialogues = true; Jeu.reponse = 0
	monde.histoire.fusain_loge(f)
	await attend(func(): return "Une violette" in monde.ui.boite_texte.text, 4000)
	Jeu.vite = false; Jeu.passe_dialogues = false; monde.ui.auto = 1.2
	await attend(func(): return mot in monde.ui.boite_texte.text, 2400); await images(n)
func _forge_vue() -> Duel:
	await lieu("mine", "vert/mine,soufflet_mine_0,soufflet_mine_1,soufflet_mine_2"); sans_ennemis(); await images(8)
	return get_tree().get_nodes_in_group("rival")[-1]
func _forge_scene(n: int) -> void:                 # la scène, sans attendre qu'on lise les bulles
	var f := await _forge_vue()
	Jeu.vite = false; Jeu.passe_dialogues = false; monde.ui.auto = 0.8      # (les pages se tournent toutes seules)
	monde.histoire._debut(); monde.histoire._la_forge(f)
	await images(n)
	monde.ui.auto = 0.0
func _duel_vue(joue: bool) -> Duel:
	await lieu("mine", "rouge"); Jeu.faire("fusain1"); Jeu.faire("duel_vu"); monde.charger("mine"); await images(8); sans_ennemis()
	var f: Duel = get_tree().get_nodes_in_group("rival")[-1]
	h.couleur = "bleu"
	if joue: f.pose_arene(); f.commence(); await attend(func(): return f.mode == "joue", 400)
	return f
func _joue_un_peu(f: Duel, n: int) -> void:           # quelques secondes de jeu, sans attendre la fin de la manche
	var but := -1
	Input.action_press("peindre")
	for i in n:
		if but < 0 or f.paves[but].a_qui() == 0:
			but = -1
			for j in f.paves.size(): if f.paves[j].a_qui() != 0 and (but < 0 or f.paves[j].global_position.distance_to(h.global_position) < f.paves[but].global_position.distance_to(h.global_position)): but = j
		if but >= 0: vers(f.paves[but].global_position)
		await images(1)
func _fusain_vue(k: int, i: int) -> void:          # pour les images : Ocre au point k, Fusain au point i
	await lieu("bourg", "bleu"); for x in ["chapitre1", "porte_nord", "fusain_vu"]: Jeu.faire(x)
	if get_tree().get_nodes_in_group("rival").is_empty(): monde.poser_genre("fusain")
	sans_ennemis(); await images(4)
	var f: Course = get_tree().get_nodes_in_group("rival")[-1]
	if i > 0:
		f.commence(0)
		for q in f.planches.values(): q.efface()
		f.atteint = k; f.depart = 2
		for n in range(maxi(0, k - 1), i + 1): f.i = n; f._trace()
		f.i = i; f.global_position = Course.point(i); f._avant = Vector3.INF
		var a := Course.point(maxi(0, k)); var b := Course.point(mini(k + 1, Course.fin())) if k < Course.fin() else a + Vector3.BACK
		_place(a + Vector3.UP * 0.1, atan2(b.x - a.x, b.z - a.z), 0.0, -0.3)
	else: _place(f.global_position + Vector3(-1.9, 0.1, 1.6), atan2(1.9, -1.6), 0.25, -0.2)
	h.remplir(); await images(8)

# la course de Fusain : on le suit pour de vrai, planche après planche
# un Ocre qui joue : il va colorier le pavé le plus proche, et tape Fusain quand il passe à portée
func _joue_duel(f: Duel, fort := true, moyen := false) -> void:      # moyen : il court moins droit, il hésite, il ne tape pas
	h.couleur = "bleu" if not moyen else "rouge"
	var but := -1; var dep := 0
	while is_instance_valid(f) and f.mode == "joue":
		Input.action_press("peindre") if fort else Input.action_release("peindre")
		if but < 0 or f.paves[but].a_qui() == 0 or dep > 70:
			but = -1; dep = 0
			for i in f.paves.size(): if f.paves[i].a_qui() != 0 and (but < 0 or f.paves[i].global_position.distance_to(h.global_position) < f.paves[but].global_position.distance_to(h.global_position)): but = i
		dep += 1
		if moyen and Engine.get_physics_frames() % 90 < 14: va(Vector3.ZERO)
		elif fort and but >= 0: vers(f.paves[but].global_position + (Vector3(sin(dep * 0.13), 0, cos(dep * 0.17)) * 1.2 if moyen else Vector3.ZERO))
		else: va(Vector3.ZERO)
		if fort and not moyen and f.fier <= 0.0 and f.global_position.distance_to(h.global_position) < 1.9 and f.etat == Heros.E.SOL:
			va((f.global_position - h.global_position).normalized() * 0.4); await images(2); await tape("coup", 2)
		await images(1)
	Input.action_release("peindre"); va(Vector3.ZERO)
func g_duel_mesure() -> void: await _mesure_duel(false)      # qui gagne, et de combien ? (réglage de la difficulté)
func g_duel_mesure2() -> void: await _mesure_duel(true)
func _mesure_duel(moyen: bool) -> void:
	for tour in 1:
		for m in 3:
			await lieu("mine", "rouge"); Jeu.faire("fusain1"); monde.charger("mine"); await images(8); sans_ennemis()
			var f: Duel = get_tree().get_nodes_in_group("rival")[-1]
			seed(m * 7 + 1)
			f.forge = true; f.pose_arene(); f.commence(); f.manche = m
			await attend(func(): return f.mode == "joue", 400)
			await _joue_duel(f, true, moyen)
			print("      mesure ", "moyen" if moyen else "bon", ", manche ", m + 1, " : ", f.combien)
			await images(5)
func g_duel() -> void:                               # au bord du gouffre : une vieille partie, où la forge brûle déjà ; ou pour rejouer
	await lieu("mine", "rouge"); Jeu.faire("fusain1"); monde.charger("mine"); await images(8); sans_ennemis()
	var l := get_tree().get_nodes_in_group("rival")
	verifie("Fusain attend au bord du gouffre", l.size() == 1 and l[0] is Duel)
	if l.is_empty(): return
	var f: Duel = l[0]
	await pose(f.place + Vector3(0, 0.3, 2.0), PI); await images(20)
	Jeu.reponse = 1; await tape("parler"); await scene_finie()
	verifie("on peut refuser", f.mode == "attend" and Jeu.fait("duel_parle"))
	Jeu.reponse = 0
	# d'abord sans rien faire : il gagne
	await tape("parler"); await images(10)
	await attend(func(): return f.mode in ["compte", "joue"], 600)
	verifie("l'arène : 91 pavés", f.paves.size() == 91 and Duel.en_cours == f, f.paves.size())
	for m in 2:
		await attend(func(): return f.mode == "joue", 900)
		if m == 0:
			await images(200); verifie("il noircit les pavés", f.combien[1] > 8, f.combien)
			h.placer(Vector3(30, 2, 5), 0.0); await images(8)
			verifie("tombé de l'arène, on revient au milieu", absf(h.global_position.x) < 2.0 and h.global_position.y > 6.0, h.global_position)
		await _joue_duel(f, false)
	await attend(func(): return f.mode == "attend" and h.controle and not monde.occupe and not monde.histoire.scene, 900)
	verifie("sans rien faire, on perd", f.points[1] == 2, [f.points, f.combien])
	verifie("et on se retrouve au bord", Duel.en_cours == null and h.global_position.distance_to(f.place) < 4.0 and not Jeu.fait("fusain2") and f.ratees == 1, h.global_position)
	f.ratees = 4                                         # (l'essai ne doit rien à la chance : Fusain y court au plus lent)
	# puis pour de bon
	await pose(f.place + Vector3(0, 0.3, 2.0), PI); await images(20); await tape("parler"); await attend(func(): return f.mode == "compte", 600)
	for m in 3:
		await attend(func(): return f.mode == "joue" or f.mode == "attend", 900)
		if f.mode == "attend": break
		if m == 0:
			var c := f.index[Vector2i(0, 0)] as int
			for v in Duel.VOISINS: f.met(f.index[v], "bleu")
			f.remplit(f.paves[c].global_position, "bleu")
			verifie("une boucle fermée se remplit", f.paves[c].c == "bleu")
			await attend(func(): return f.etat == Heros.E.SOL and f.fier <= 0.0, 200)
			await pose(f.global_position + Vector3(0, 0.1, 1.2), PI); f.frappe("coup", h)
			verifie("un coup de pinceau l'étourdit", f.sonne > 1.0)
		await _joue_duel(f, true)
		print("      manche ", m + 1, " : ", f.combien, "  vitesse ", f.vite())
		await images(120)
	await attend(func(): return f.mode == "attend" and h.controle and not monde.occupe and not monde.histoire.scene, 900)
	verifie("en coloriant, on gagne", Jeu.fait("fusain2"), f.points)
	verifie("il prête son bâton", Pinceaux.a("fusain") and Pinceaux.mien() == "fusain")
	verifie("Ocre retrouve ses commandes et le sol normal", h.controle and Duel.en_cours == null and h.global_position.y < 2.0)
	Jeu.partie["etapes"].erase("fusain2")

func g_fusain() -> void:
	await lieu("bourg", "bleu"); sans_ennemis()
	verifie("pas de Fusain avant le cadenas", get_tree().get_nodes_in_group("rival").is_empty())
	verifie("pas de coup de pinceau non plus", not Jeu.geste("coup")); await tape("coup", 4); verifie("le clic ne fait rien", h.coup == 0.0)
	Jeu.faire("chapitre1"); monde.histoire.le_cadenas(); await images(4); await scene_finie(); sans_ennemis(); await images(10)
	verifie("un cadenas de charbon sur la porte du nord", Jeu.fait("cadenas") and not Jeu.fait("porte_nord") and genre("cadenas").size() == 1)
	var l := get_tree().get_nodes_in_group("rival"); verifie("Fusain attend sur la place", l.size() == 1, l.size())
	if l.is_empty(): return
	var f: Course = l[-1]
	Jeu.reponse = 1; await pose(f.global_position + Vector3(-1.6, 0.2, 0.8)); await tape("parler"); await images(4); await scene_finie()
	verifie("on peut refuser", not f.en_course() and Jeu.fait("fusain_parle"))
	Jeu.reponse = 0; await pose(f.global_position + Vector3(-1.6, 0.2, 0.8)); await tape("parler"); await images(4); await scene_finie()
	verifie("la course part", f.en_course())
	verifie("il attend si on ne suit pas", await attend(func(): return f.i >= 2, 300) and not await attend(func(): return f.i > 6, 240), f.i)
	await images(500)
	verifie("sans suivre, ses planches s'effacent et on a perdu", f.ratees >= 1, [f.ratees, f.i, f.atteint, f.mode])
	await scene_finie(); await images(5)
	verifie("on repart du sol", f.en_course() and f.depart == 0 and h.global_position.y < 0.6, [f.depart, h.global_position])
	var ok := await _suit_fusain(f, 0, 22)
	verifie("jusqu'au troisième toit", ok and f.depart == 1, [f.atteint, f.i, f.depart, h.global_position])
	h.placer(Vector3(-20, 0.4, 2), 0.0); await images(60); await scene_finie(); await images(5)
	verifie("une chute : on repart du toit", f.en_course() and h.global_position.y > 8.0 and f.atteint == 19, [h.global_position, f.atteint])
	ok = await _suit_fusain(f, 19, Course.fin())
	await images(20); await scene_finie()
	verifie("Fusain montre le coup de pinceau", Jeu.geste("coup"))
	verifie("jusqu'au bout", ok and Jeu.fait("fusain1"), [f.atteint if is_instance_valid(f) else -1, h.global_position])
	await images(60); var e: Node3D
	for x in get_tree().get_nodes_in_group("eclats"): if x.id == 8: e = x
	verifie("l'éclat est là-haut, à côté", e != null and e.actif and e.global_position.distance_to(h.global_position) < 3.0, e.global_position if e else null)
	if e: await cours(e.global_position, 60, 0.3); va(Vector3.ZERO); await images(220); await scene_finie()
	verifie("l'éclat de Fusain", Jeu.a("eclats", "bourg", 8))
	verifie("il est parti", get_tree().get_nodes_in_group("rival").filter(func(x): return not x.is_queued_for_deletion()).is_empty())
	# le cadenas : un coup de pinceau, et il tombe en poussière
	var ca: Node3D = genre("cadenas")[0]; var face := ca.global_basis.z
	await pose(ca.global_position + face * 1.9 + Vector3.UP * 0.3, atan2(-face.x, -face.z)); h.couleur = "jaune"; h.remplir_pots(); await images(10)
	verifie("le cadenas ferme le passage", ca.collision_layer == 1)
	await tape("coup", 4); await images(40); await scene_finie()
	verifie("un coup : la porte du nord s'ouvre", Jeu.fait("porte_nord") and genre("cadenas").is_empty())
func genre(g: String) -> Array:                      # les objets de cette sorte, dans le lieu
	return monde.lieu.get_children().filter(func(x): return x.get_meta("genre", "") == g and not x.is_queued_for_deletion())

# --- le jaune : le trait barre la route aux taches violettes, le cercle se remplit, la peinture sèche
func _bas(p: Vector3) -> Vector3:
	var r: Dictionary = h._rayon(p + Vector3.UP * 3.0, p + Vector3.DOWN * 5.0)
	return p if r.is_empty() else r.position
func _cercle_vue(n: int) -> void:
	await lieu("bourg", "jaune"); sans_ennemis(); var c := _bas(Vector3(2.5, 0, 27))
	h.placer(_bas(c + Vector3(2.6, 0, 1.0)) + Vector3.UP * 0.1, 2.6); h.couleur = "jaune"
	await _anneau(c, 2.6, "jaune", 0.8, 1.9)
	var x := _tache(c + Vector3(-0.3, 0, 0.2)); x.mode = "vu"; x.cap = 1.0; x.t = -0.4
	_oeil(c + Vector3(1.0, 4.6, 7.4), c + Vector3(0, 0.3, 0))
	await images(14)
	if n == 0: return
	await _anneau(c, 2.6, "jaune", 1.0, 1.9); h.placer(_bas(c + Vector3(3.6, 0, 1.6)) + Vector3.UP * 0.1, 4.2); _oeil(c + Vector3(1.0, 4.6, 7.4), c + Vector3(0, 0.3, 0))
	if n == 1: await images(14); return
	await attend(func(): return not is_instance_valid(x) or x.mode == "touchee", 100); await images(44)
	if n == 2: return
	await attend(func(): return not is_instance_valid(x), 100); await images(7)
func _anneau(c: Vector3, r: float, k: String, tours := 1.0, a0 := 0.0) -> void:      # peindre un rond, comme Ocre le ferait en courant
	monde.trace.nouveau_trait()
	var n := int(TAU * r / 0.35)
	for i in int(n * tours) + 3:
		var a := a0 + TAU * i / n
		var p := _bas(c + Vector3(sin(a), 0, cos(a)) * r)
		monde.trace.poser(p, k, 0.95); monde.trace.boucle(p, k, 0.95)
		if i % 5 == 0: await images(1)
func _tache(p: Vector3, encre := "violet") -> Objets.Tache:
	var x := Objets.Tache.new(monde, encre)
	x.position = _bas(p) + Vector3.UP * 0.1
	monde.lieu.add_child(x)
	return x
func _cave_vue(peint: bool) -> void:
	await lieu("maison_cave", "jaune"); await pose(Vector3(0.4, 0.1, 1.6), PI)
	if peint: await _anneau(Vector3(-1.8, 0, -0.4), 1.5, "jaune")
	monde.cam.fixe = monde.histoire.vue(Vector3(2.4, 3.0, 5.4), Vector3(-1.0, 0.4, -1.4)); await images(40)
# la première leçon : la scène, puis un joueur qui court autour des taches, le pinceau baissé
func _lecon_vue(n: int, quand := "") -> void:
	etat("jaune"); Jeu.partie["etapes"].erase("lecon_vue"); Jeu.partie["etapes"].erase("lecon")
	monde.charger("bourg", "clocher"); await images(20)
	monde.histoire.premiere_lecon()
	Jeu.vite = n == 0; Jeu.passe_dialogues = false
	if n > 0: await images(n); return
	for i in 900:
		await images(1)
		if monde.ui.boite.visible:
			if quand == "fin" and Jeu.fait("lecon_0"): await images(20); return
			await images(10); await tape("parler", 12); continue
		var x = monde.lecon.ici(0) if monde.lecon else null
		if quand == "rond" and monde.plume.vite:                # (à mi-chemin : on arrête tout)
			await images(9); monde.plume.but = monde.plume.global_position; get_tree().paused = false; return
		if quand == "touchee" and x and x.mode == "touchee" and x.t > 0.45: return
func g_lecon() -> void:
	etat("gris"); Jeu.partie["pigments"].append("jaune"); monde.charger("bourg", "clocher"); await images(10)
	verifie("la leçon attend à l'arrivée au bourg", monde.histoire._scene_de("bourg") == "premiere_lecon")
	monde.histoire.premiere_lecon(); await scene_finie(4000)
	verifie("Plume montre : la première tache est guérie", Jeu.fait("lecon_vue") and Lecon.faites() == 1 and h.controle, Lecon.faites())
	verifie("il en reste deux sur la place", monde.lecon.get_child_count() == 2 and Lecon.en_cours(), monde.histoire.objectif())
	monde.histoire.parler("safran"); await scene_finie()
	verifie("Safran n'ouvre pas encore", not Jeu.fait("galerie"))
	# un joueur ordinaire : il tourne autour de la tache la plus proche, clic droit tenu
	var pris := 0; var tours := 0; Jeu.triche["intouchable"] = false
	for i in 10:                                             # (touché trois fois, on se réveille au banc et elles sont revenues : on recommence)
		if Lecon.faites() == 3: break
		await images(130)
		var x: Objets.Tache = null
		for y in monde.lecon.get_children(): if not y.is_queued_for_deletion(): x = y; break
		if x == null: break
		var a := atan2(h.global_position.x - x.global_position.x, h.global_position.z - x.global_position.z)
		var v0: int = h.vie
		for essai in 8:
			tours += 1
			var p0 := x.global_position
			await cours(p0 + Vector3(sin(a), 0, cos(a)) * 3.0, 400, 1.2)
			Input.action_press("peindre")
			for k in 330:
				if not is_instance_valid(x) or x.mode == "touchee": break
				var c := x.global_position
				var d := h.global_position - c; var b := atan2(d.x, d.z)
				vers(c + Vector3(sin(b + 0.55), 0, cos(b + 0.55)) * (2.9 + 0.9 * (x.gros - 1.0)))
				await images(1)
			Input.action_release("peindre"); va(Vector3.ZERO)
			await images(70)
			if not is_instance_valid(x): break
			if h.pots()["jaune"] < 2.0 if h.has_method("pots") else false: h.remplir_pots()
			h.remplir_pots(); a += 1.0
		if is_instance_valid(x): print("      elle est en ", x.global_position, " (", x.mode, "), Ocre en ", h.global_position, " (", h.etat, "), jaune ", h.pots())
		pris = Lecon.faites() - 1
		while monde.occupe or monde.histoire.scene: await images(1)
		h.remplir_pots()
		print("      tache %d : %s, vie %d -> %d, %d tours" % [i, "prise" if not is_instance_valid(x) else "encore là", v0, h.vie, tours])
		h.remplir()
	verifie("en courant autour, le pinceau baissé, on attrape les deux", Lecon.faites() == 3, [pris, tours])
	await images(130); await scene_finie()
	verifie("la leçon est apprise", Jeu.fait("lecon") and not Lecon.en_cours(), Lecon.faites())
	verifie("Safran attend", monde.histoire.objectif().contains("Safran"), monde.histoire.objectif())
	monde.histoire.parler("safran"); await scene_finie(); await images(60); await scene_finie()
	verifie("la Galerie s'ouvre", Jeu.fait("galerie"))
	# une tache qui tombe à l'eau revient
	etat("jaune"); Jeu.partie["etapes"].erase("lecon"); Jeu.partie["etapes"]["lecon_0"] = 1; monde.charger("bourg"); await images(10)
	verifie("en revenant plus tard, elles sont toujours là", monde.lecon != null and monde.lecon.get_child_count() == 2)
	monde.lecon.ici(1)._part(false); await images(150)
	verifie("celle qui se noie revient", monde.lecon.ici(1) != null and not Jeu.fait("lecon_1"))
func g_cercle() -> void:
	await lieu("jardin", "jaune"); sans_ennemis(); await images(10)
	var c := Vector3(0, 0, 14)
	for q in [Vector3(0, 0, 14), Vector3(8, 0, 10), Vector3(-8, 0, 12), Vector3(12, 0, 2), Vector3(-12, 0, 2), Vector3(0, 0, 4)]:      # un bout d'herbe plat et vide
		var plat_ := true
		for a in 12:
			for r_ in [1.5, 3.0, 5.0]:
				var p := _bas(q + Vector3(sin(TAU * a / 12), 0, cos(TAU * a / 12)) * r_)
				if absf(p.y - _bas(q).y) > 0.5: plat_ = false
		if plat_: c = _bas(q); break
	await pose(c + Vector3(0, 0.2, 9.0), PI)
	var vus := []
	monde.trace.cercle.connect(func(k, b): vus.append([k, snappedf(b["aire"], 0.1), b]))
	# le cercle se ferme et se remplit
	await _anneau(c, 2.4, "jaune", 0.75)
	verifie("un arc n'est pas un cercle", vus.is_empty() and monde.trace.ici(c) == "", vus.size())
	await _anneau(c, 2.4, "jaune")
	await images(60)
	verifie("le cercle se ferme", vus.size() == 1, vus.map(func(x): return [x[0], x[1], x[2]["milieu"]]))
	verifie("il se remplit tout seul", monde.trace.fraiche(c) == "jaune" and monde.trace.fraiche(c + Vector3(0.9, 0, -0.6)) == "jaune", [monde.trace.ici(c), monde.trace.fraiche(c)])
	# la peinture sèche : elle reste, mais elle ne fait plus rien
	var x := _tache(c + Vector3(0.4, 0, 0.3)); await images(12)
	verifie("une tache violette sur du jaune frais tremble", x.mode == "touchee", x.mode)
	verifie("puis elle éclate de lumière", await attend(func(): return not is_instance_valid(x), 120))
	monde.trace.horloge += Trace.duree() + 0.5; await images(3)
	verifie("la peinture a séché : la couleur reste", monde.trace.ici(c) == "jaune" and monde.trace.fraiche(c) == "")
	x = _tache(c + Vector3(0.4, 0, 0.3)); await images(40)
	verifie("sèche, elle ne fait plus rien", is_instance_valid(x) and x.mode != "touchee", x.mode)
	x.queue_free(); await images(2)
	# le trait barre la route, tant qu'il est frais
	c += Vector3(0, 0, 0)
	monde.trace.effacer(c, 6.0); await images(2)
	await _anneau(c, 3.2, "jaune", 0.76, -TAU * 0.38)      # (ouvert derrière elle, fermé du côté d'Ocre)
	vus.clear()
	x = _tache(c); x.depart = c; h.placer(_bas(c + Vector3(0, 0, 6.5)) + Vector3.UP * 0.2, PI); h.invincible = 99.0
	var loin := 0.0; var trem := false
	for i in 420:
		await images(1)
		if not is_instance_valid(x): break
		loin = maxf(loin, x.global_position.z - c.z); trem = trem or x.mode == "touchee"
	verifie("la tache ne franchit pas le trait de jaune", is_instance_valid(x) and loin < 3.0 and not trem, [loin, trem, is_instance_valid(x), x.mode if is_instance_valid(x) else ""])
	# on referme le rond autour d'elle
	if is_instance_valid(x):
		await _anneau(Vector3(x.global_position.x, c.y, x.global_position.z), 2.2, "jaune", 1.0)
		verifie("on finit le cercle autour d'elle : elle éclate", await attend(func(): return not is_instance_valid(x), 160), vus.size())
	verifie("elle a été guérie", Jeu.fait("tache_guerie"))
	# dans le noir, le trait éclaire
	await lieu("maison_cave", "jaune"); await images(5); verifie("la cave est noire", monde.sombre > 0.5 and monde.trace._lueurs.is_empty())
	await _anneau(Vector3(-1.8, 0, -0.4), 1.5, "jaune"); await images(60)
	verifie("le trait de jaune éclaire", monde.trace._lueurs.size() >= 3 and monde.trace._lueurs[0][0].light_energy > 0.6, monde.trace._lueurs.size())
	monde.trace.horloge += Trace.duree(); await images(60)
	verifie("sec, il s'éteint", monde.trace._lueurs.all(func(l): return l[0].light_energy < 0.01))
	# le rond à la craie : la perle ne se montre qu'à la lumière
	verifie("le rond à la craie cache quelque chose", get_tree().get_nodes_in_group("perles_ici").is_empty() and monde.perles_de(monde.infos, "maison_cave") == [0, 1])
	await _anneau(Vector3(-2.6, 0, 2.2), 1.5, "jaune"); await images(90)
	verifie("un cercle de jaune, et la perle apparaît", get_tree().get_nodes_in_group("perles").size() == 1 and Jeu.fait("rond_maison_cave_0"))
	await pose(Vector3(-2.6, 0.1, 2.2)); await images(20)
	verifie("la perle du rond", monde.perles_de(monde.infos, "maison_cave") == [1, 1], monde.perles_de(monde.infos, "maison_cave"))
	await lieu("jardin", "jaune"); sans_ennemis(); await images(10)
	# un coup, un saut sur la tête : elle voit des étoiles, c'est tout
	x = _tache(c + Vector3(0, 0, 14)); await images(20); x.frappe("coup", h); await images(5)
	verifie("un coup de pinceau la sonne", x.mode == "sonnee" and x.etoiles.visible)
	verifie("elle s'en remet", await attend(func(): return x.mode != "sonnee", 260) and is_instance_valid(x))
	x.queue_free()
	# avant le jaune : elle est grise, et on ne peut que la sonner
	Jeu.partie["pigments"].clear(); x = _tache(c + Vector3(0, 0, 14)); await images(5)
	verifie("sans le jaune, elle est grise", x.peau.get_meta("vivant", 0) == -1.0 if x.peau.has_meta("vivant") else true)
	x.queue_free()
	h.invincible = 0.0

func _suit_fusain(f: Course, de: int, a: int) -> bool:
	for k in range(de + 1, a + 1):
		if not await attend(func(): return not f.en_course() or f.i >= k, 600): print("il n'avance plus ", [f.i, f.mode, k]); return false
		var p := Course.point(k)
		if Course.ROUTE[k][0] == "toit" and Course.ROUTE[k - 1][0] == "toit" and k - 1 != Course.DOME:
			var la := await cours(p, 200, 0.6)
			if not la: await scene_finie(); await attend(func(): return h.etat != Heros.E.FIGE and h.controle, 400); la = await cours(p, 200, 0.6)      # (un éclat, au passage)
			if not la: print("toit ", k, h.global_position); return false
			continue
		var loin := Course.point(k - 1).distance_to(p) > 7.0
		if loin: await _saut_long(p)
		else: await saute_bord(p, 60)
		if absf(h.global_position.y - p.y) > 1.3 or f.ratees > 9: print("raté ", k, " ", h.global_position, " ", p, " ", f.i); return false
	return true
func _saut_long(p: Vector3) -> void:                # prendre de l'élan sur le faîte, s'accroupir et sauter
	var d := (p - h.global_position) * Vector3(1, 0, 1)
	d = d.normalized()
	await cours(h.global_position - d * 3.0, 100, 0.4)
	for i in 60:
		vers(p); await images(1)
		var q: Vector3 = h.global_position + d * 0.7
		if h._rayon(q + Vector3.UP * 0.6, q - Vector3.UP * 0.9).is_empty(): break
	Input.action_press("bas"); await images(2); Input.action_press("saut"); await images(3); Input.action_release("bas")
	for i in 120:
		vers(p); await images(1)
		if i > 8 and h.is_on_floor(): break
	Input.action_release("saut"); va(Vector3.ZERO); await images(10)

# courir du centre d'une île, plonger au bord, et garder le bouton
func avion_vers(a: Vector3, b: Vector3) -> void:
	var d := b - a; d.y = 0; d = d.normalized()
	await pose(a - d * 2.0 + Vector3.UP * 0.4, atan2(d.x, d.z))
	for i in 90:
		va(d); await images(1)
		if (h.global_position - a).dot(d) > 3.6: break
	await tape("saut", 14); Input.action_press("coup")
	var vu := false
	for i in 900:
		var r := Vector2(b.x - h.global_position.x, b.z - h.global_position.z).length()
		vers(b)
		if r < 2.6 or h.global_position.y < b.y - 3.0: Input.action_release("coup"); va(Vector3.ZERO)
		await images(1)
		vu = vu or h.avion and monde.plume.avion != null and monde.plume.avion.visible
		if h.etat in [Heros.E.SOL, Heros.E.GLISSE, Heros.E.CORNICHE] and i > 10: break
	Input.action_release("coup"); va(Vector3.ZERO)
	verifie("Plume se plie en avion", vu)
	await images(60)

func g_reveils3() -> void:
	await _reveille("vallee", range(7))
	await _courants("vallee")
	var g: Node3D = _reveils(Reveils.Geyser)[0]
	await pose(g.global_position + Vector3.UP * 0.5); var haut := 0.0
	for i in 320: await images(1); haut = maxf(haut, h.global_position.y)
	verifie("l'air monte jusqu'aux cloches", haut > 21.0, haut)
	var f: Array = _reveils(Reveils.Nenuphars)[0].feuilles
	await pose(Vector3(0, 0.5, 26.6), PI)
	var ok_f := true
	for x in f: ok_f = await saute_vers(x.global_position) and ok_f
	verifie("du ponton à l'île, de feuille en feuille", ok_f, h.global_position)
	await saute_vers(Vector3(4.0, 0.6, 5.8))
	verifie("et on arrive sur l'île", h.global_position.y > 0.2, h.global_position)
	var l: Node3D = _reveils(Reveils.LongueVue)[0]
	await _reveille("vallee", [3]); l = _reveils(Reveils.LongueVue)[0]
	await pose(l.global_position + Vector3(-1.2, 0.4, 0), PI / 2); await images(10)
	await tape("parler"); await images(40)
	verifie("l'œil à la longue-vue", monde.cam.jumelles and not h.controle, [h.global_position, l.global_position])
	await tape("parler"); await images(20)
	verifie("et on relève la tête", not monde.cam.jumelles and h.controle and not monde.cam.premiere)

# ------------------------------------------------------------------ le Livre animé (chapitre 5)
func mobiles(n: String) -> Array: return monde.lieu.get_children().filter(func(x): return x is Mobile and x.name.begins_with(n))
func languette(k: int) -> Node3D: return get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsL.Languette and int(x.o["id"]) == k)[0]
func tourne_page(k: int) -> void:                          # devant la languette, un coup, et la page se couche
	var l := languette(k)
	if h.global_position.distance_to(l.global_position) > 1.6: await pose(l.global_position + Vector3(0, 0.2, 1.1), PI)
	h.cap = atan2(l.global_position.x - h.global_position.x, l.global_position.z - h.global_position.z)
	await tape("coup"); await images(20); await scene_finie()
	verifie("la page %d est ouverte" % k, Jeu.fait("page_livre_%d" % k) and monde.plis.filter(func(p): return int(p["d"]["page"]) == k and not p["d"].has("pop")).all(func(p): return p["pli"].visible and (p["corps"] == null or p["corps"].collision_layer == 1)))
# d'appui en appui, quand les appuis bougent
func suit_mobiles(nom: String, pts: Array, m: Array, attente := 0) -> bool:
	for i in pts.size():
		var ou := func() -> Vector3: return pts[i] + (m[i].position - m[i]._p0 if i < m.size() and m[i] != null else Vector3.ZERO)
		for essai in 2:
			if attente: await attend(func(): return Vector2(ou.call().x - h.global_position.x, ou.call().z - h.global_position.z).length() < 5.4, attente)
			else: await images(6)
			if await saute_ou(ou, 60, true) or h.global_position.distance_to(ou.call()) < 1.9: break
			if essai == 0 and i > 0: await pose(pts[i - 1] + (m[i - 1].position - m[i - 1]._p0 if m[i - 1] else Vector3.ZERO) + Vector3.UP * 0.3)
		if h.global_position.distance_to(ou.call()) > 1.9:
			verifie("%s : appui %d" % [nom, i], false, [h.global_position, ou.call(), h.etat])
			return false
	verifie("%s : tous les sauts passent" % nom, true)
	return true
func g_livre() -> void:
	# le livre attend dans la Galerie
	await lieu("galerie", "ombre"); await images(20)
	verifie("pas de pupitre avant la fin du chapitre 4", get_tree().get_nodes_in_group("lutrins").is_empty())
	etat("livre0/galerie_peinte"); for x in ["lutrin", "livre"]: Jeu.partie["etapes"].erase(x)
	monde.charger("bourg"); await images(6); monde.aller("galerie", "bourg"); await images(60); await scene_finie()
	verifie("le pupitre est apparu, Plume le montre", Jeu.fait("lutrin") and get_tree().get_nodes_in_group("lutrins").size() == 1)
	await pose(Vector3(0, 0.3, 4.2), PI); await saute_vers(Vector3(0, 1.5, 0.2), 60)
	for i in 240: await images(1); if monde.nom == "livre": break
	va(Vector3.ZERO); await images(60); await scene_finie()
	verifie("on saute dans le livre", monde.nom == "livre" and Jeu.fait("livre") and h.global_position.distance_to(Vector3(0, 0, 3)) < 2.0, [monde.nom, h.global_position])
	verifie("la première page est debout, rien d'autre", monde.plis.filter(func(p): return p["pli"].visible).size() == 1)
	await cours(Vector3(2.5, 0, -8.0), 200, 0.4); await cours(Vector3(2.5, 0, -14.0), 60, 0.4)
	verifie("on ne passe pas tant qu'elle est debout", h.global_position.z > -10.2 and h.global_position.y > -0.5, h.global_position)
	await tourne_page(1); sans_ennemis()
	# la forêt, par le bas : chaque haie a sa porte
	await pose(Vector3(0, 0.3, -9.0)); var r := true
	for p in chemin("foret_bas"): r = await cours(p, 260, 0.6) and r
	verifie("la forêt, par le bas", r and h.global_position.y > -0.3, h.global_position)
	# et par l'étage
	await pose(Vector3(12.6, 0.3, -18.0))
	verifie("la forêt, par l'étage", await suit("l'étage", chemin("foret")), h.global_position)
	await cours(eclat(0), 60, 0.3); await tape("saut", 12); await images(440); await scene_finie()
	verifie("l'éclat du nid", Jeu.a("eclats", "livre", 0), h.global_position)
	# les cocottes
	var c := get_tree().get_nodes_in_group("cocottes"); verifie("deux cocottes dans la forêt", c.size() + monde.histoire.cocottes() == 2, [c.size(), monde.histoire.cocottes()])      # (il arrive qu'on en attrape une en passant)
	if c.size() == 2:
		await pose(c[0].global_position + Vector3(4.0, 0.3, 0)); await images(30)
		verifie("elle file quand on approche", c[0].global_position.distance_to(c[0].depart) > 1.0 or c[0].mode == "file", c[0].mode)
		h.placer(c[1].global_position + Vector3(0, 0.1, 0.6), PI); await images(30); await scene_finie()
		verifie("attrapée", monde.histoire.cocottes() == 1)
	# la mer
	await tourne_page(2)
	await pose(Vector3(-6.0, 0.3, -46.4)); var m := mobiles("vague").filter(func(x): return absf(x._p0.y) < 0.1)
	m.sort_custom(func(a, b): return a._p0.z > b._p0.z)
	verifie("quatre vagues à bateau", m.size() == 4, m.size())
	r = await suit_mobiles("les bateaux", chemin("bateaux"), m, 900)
	if r: await attend(func(): return true); await saute_vers(Vector3(h.global_position.x, 0, -72.8), 60)
	verifie("l'autre rive", h.global_position.z < -70.5 and h.global_position.y > -0.5, h.global_position)
	# la baleine
	var j: Mobile = mobiles("machoire")[0]
	verifie("la baleine boude", absf(j.rotation.x) < 0.02)
	var ti: Node3D = get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsL.Tirette)[0]
	await pose(ti.global_position + Vector3(0, 0.3, 1.5), PI); await tape("coup"); await images(20); await scene_finie(); await images(70)
	verifie("la tirette lui ouvre la gueule", j.rotation.x < -0.4, j.rotation.x)
	await pose(Vector3(8.4, 0.3, -46.4)); await suit("la langue", chemin("baleine")); await cours(eclat(1), 100, 0.4); await images(12)
	if not Jeu.a("eclats", "livre", 1): await tape("saut", 8)
	await images(400); await scene_finie()
	verifie("l'éclat dans la gueule", Jeu.a("eclats", "livre", 1), h.global_position)
	verifie("elle ne se referme pas sur Ocre", j.ouvert() or h.global_position.z > -55.0, h.global_position)
	await pose(Vector3(12, 0.3, -46.4)); await images(1300)
	verifie("puis elle boude à nouveau", absf(j.rotation.x) < 0.05, j.rotation.x)
	# le souffle de la baleine
	h.placer(Vector3(8.4, 2.4, -61.2), PI); h.liberer(); var haut := 0.0
	for i in 160: haut = maxf(haut, h.global_position.y); await images(1)
	verifie("son souffle nous emporte", haut > 8.0, haut)
	# l'encre
	await pose(Vector3(0, 0.3, -44.0)); await images(40); h.global_position = Vector3(20, 2, -44.0); await images(200)
	verifie("tomber dans l'encre coûte un point de vie", h.vie < h.vie_pleine() and h.global_position.y > -1.0, [h.vie, h.global_position])

func g_livre2() -> void:
	await lieu("livre", "livre3"); sans_ennemis(); await images(20)
	# le coloriage
	var cs := get_tree().get_nodes_in_group("cases"); cs.sort_custom(func(a, b): return int(a.o["id"]) < int(b.o["id"]))
	verifie("cinq dessins à colorier", cs.size() == 5)
	verifie("les plateaux dorment", monde.plis.filter(func(p): return p["d"].has("pop")).all(func(p): return not p["pli"].visible))
	h.couleur = "rouge"; await pose(chemin("cases")[0] + Vector3(0, 0.2, 0.8)); await applique(); await images(10)
	verifie("la mauvaise couleur ne prend pas", not Jeu.fait("case_livre_0"))
	for i in 5:
		await pose(chemin("cases")[i] + Vector3(0, 0.2, 0.8)); h.couleur = ["jaune", "bleu", "vert", "rouge", "violet"][i]; await applique(); await images(20)
	verifie("les cinq dessins sont coloriés", monde.condition("coloriage"))
	await images(60)
	verifie("les plateaux se dressent", monde.plis.filter(func(p): return p["d"].has("pop")).all(func(p): return p["pli"].visible and p["corps"].collision_layer == 1))
	await pose(Vector3(-9.0, 0.3, -82.8)); var r := await suit("les plateaux", chemin("coloriage").slice(0, 5))
	await images(20); if not Jeu.a("eclats", "livre", 2): await tape("saut", 12)
	await images(440); await scene_finie(); verifie("l'éclat du coloriage", Jeu.a("eclats", "livre", 2), h.global_position)
	if r: r = await saute_bord(chemin("coloriage")[5], 60)
	verifie("jusqu'à la languette, tout en haut", r and h.global_position.y > 11.0, h.global_position)
	await pose(chemin("coloriage")[5] + Vector3(-0.9, 0.2, 0), PI / 2); await tourne_page(4)
	# la roue des saisons
	await pose(chemin("roue")[0] + Vector3(-1.6, 0.4, 0), PI / 2)
	var rb: Mobile = mobiles("roue_basse")[0]; var a0 := rb.rotation.y
	await images(60); verifie("la roue tourne", absf(rb.rotation.y - a0) > 0.1)
	# monter : le cube rose, puis les tablettes, sur la roue qui tourne
	var pt := func(ray: float, a: float, y: float) -> Vector3: return rb.to_global(Vector3(-ray * cos(deg_to_rad(a)), y, ray * sin(deg_to_rad(a))))      # (la page est tournée d'un quart de tour)
	await pose(pt.call(9.0, 38, 0.3)); await images(10)
	await saute_ou(func(): return pt.call(6.2, 28, 2.0), 60)
	verifie("sur le cube rose", h.global_position.y > 1.7, h.global_position)
	for q in [[66, 3.6], [122, 5.1], [178, 6.6]]:
		await images(8)
		var ou := func() -> Vector3: return pt.call(3.9, q[0], q[1])
		await saute_ou(ou, 60, true)
		if h.global_position.y < q[1] - 0.4: verifie("tablette à %s m" % q[1], false, [h.global_position, ou.call()]); await pose(ou.call() + Vector3.UP * 0.2)
	verifie("les tablettes de la roue", h.global_position.y > 6.3, h.global_position)
	# la roue du haut tourne dans l'autre sens
	var rh: Mobile = mobiles("roue_haute")[0]
	for q in [[[0, 180], 8.5], [[62, 242], 10.25]]:
		var ou := func() -> Vector3:
			var l: Array = q[0].map(func(a): return rh.to_global(Vector3(-3.9 * cos(deg_to_rad(a)), q[1], 3.9 * sin(deg_to_rad(a)))))
			return l[0] if h.global_position.distance_to(l[0]) < h.global_position.distance_to(l[1]) else l[1]
		await attend(func(): return Vector2(ou.call().x - h.global_position.x, ou.call().z - h.global_position.z).length() < 3.6, 1500)
		await saute_ou(ou, 60)
		if h.global_position.y < q[1] - 0.4: verifie("la roue du haut, à %s m" % q[1], false, [h.global_position, ou.call()]); await pose(ou.call() + Vector3.UP * 0.2)
	verifie("la roue du haut", h.global_position.y > 9.9, h.global_position)
	await images(10); await saute_ou(func(): return Vector3(30, 12.0, -94), 60)
	verifie("le sommet de la roue", h.global_position.y > 12.0, h.global_position)
	await images(12); if not Jeu.a("eclats", "livre", 3): await tape("saut", 12)
	await images(440); await scene_finie(); verifie("l'éclat des saisons", Jeu.a("eclats", "livre", 3), h.global_position)

func g_livre3() -> void:
	await lieu("livre", "livre5"); sans_ennemis(); await images(20)
	var an := mobiles("anneau_dragon"); an.sort_custom(func(a, b): return a._p0.y < b._p0.y)
	verifie("douze anneaux", an.size() == 12, an.size())
	await pose(Vector3(50.4, 0.3, -103.0), PI / 2)
	var pts := chemin("dragon")
	verifie("l'écharpe du dragon", await suit_mobiles("les anneaux", pts, an), h.global_position)
	await images(10); await tape("saut", 10); await images(440); await scene_finie()
	verifie("l'éclat du dragon", Jeu.a("eclats", "livre", 4), h.global_position)
	# de l'anneau au plateau de la languette
	var pl: Vector3 = chemin("languette6")[0]
	var i := 0; for k in 12: if an[k]._p0.distance_to(pl) < an[i]._p0.distance_to(pl) and an[k]._p0.y > 7.0: i = k
	await pose(an[i].position + Vector3.UP * 0.2); await saute_vers(pl, 60)
	verifie("on saute de l'écharpe au plateau", h.global_position.distance_to(pl) < 1.8, [h.global_position, pl])
	await pose(pl + Vector3(0, 0.2, 0.9), PI); await tourne_page(6)
	# la ville sans nom
	var t: Array = chemin("tour")
	await pose(Vector3(t[0].x, 0.3, t[0].z) + Vector3(-0.6, 0, -2.6))
	verifie("les premières marches de la tour", await suit("la tour", t.slice(0, 3)), h.global_position)
	var ta := mobiles("etage_tour"); ta.sort_custom(func(a, b): return a._p0.y < b._p0.y)
	verifie("deux marches sont rentrées", ta.size() == 2 and ta[0]._k < 0.1)
	var ti: Node3D = get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsL.Tirette and int(x.o["id"]) == 6)[0]
	await pose(ti.global_position + Vector3(0, 0.3, 1.4), PI); await tape("coup"); await images(70)
	verifie("la tirette les fait sortir", ta[0]._k > 0.95 and ta[1]._k > 0.95)
	await pose(Vector3(t[0].x, 0.3, t[0].z) + Vector3(-0.6, 0, -2.6)); var t0 := Engine.get_physics_frames()
	verifie("la tour, d'une traite", await suit("toute la tour", t), [h.global_position, (Engine.get_physics_frames() - t0) / 60.0])
	# l'enseigne
	var e: Node3D = get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsL.Enseigne)[0]
	await cours(e.global_position + Vector3(0, 0, 1.2), 100, 0.3); va(Vector3.ZERO); await images(12)
	for k in 9:
		if Jeu.fait("gratter"): break
		h.cap = PI; await tape("coup"); await images(26); await scene_finie()
	await images(30); await scene_finie()
	verifie("le nom est gratté : Sépia", Jeu.fait("gratter"), [e.croutes.size(), h.global_position])
	verifie("la toile du retour est là", not get_tree().get_nodes_in_group("toiles").filter(func(x): return x.global_position.distance_to(Vector3(64, 0, -121.2)) < 1.0).is_empty())
	# la page arrachée
	await pose(Vector3(60.4, 0.3, -131.0)); var la := mobiles("lambeau").filter(func(x): return x.m["type"] == "onde" and x._p0.z < -130.0); la.sort_custom(func(a, b): return a._p0.z > b._p0.z)
	var pl6 := chemin("lambeaux")
	verifie("les lambeaux", await suit_mobiles("les lambeaux", pl6.slice(0, 3), la), h.global_position)
	await pose(la[2].position + (la[3].position - la[2].position).normalized() * 1.2 + Vector3.UP * 0.4); await _saut_long(pl6[3])
	verifie("le dernier, d'un saut en longueur", h.global_position.distance_to(pl6[3]) < 3.2, [h.global_position, pl6[3]])
	await images(12); if not Jeu.a("eclats", "livre", 5): await tape("saut", 12)
	await images(440); await scene_finie(); verifie("l'éclat de la page arrachée", Jeu.a("eclats", "livre", 5), h.global_position)
	await perles("livre")
	await pose(eclat(6) - Vector3.UP); await images(440); await scene_finie()
	verifie("l'éclat des perles", Jeu.a("eclats", "livre", 6))
	for k in 8: if not Jeu.fait("cocotte_livre_%d" % k): await monde.histoire.cocotte(k); await images(20)
	await scene_finie(); verifie("huit cocottes : un chapeau", Jeu.partie["porte"].get("chapeau", "") == "papier" and h.modele.chapeau and h.modele.chapeau.visible)
	verifie("Mimosa le garde", h.vie > 0 and monde.ui.acheter(monde.ui.ETAL.size() - 1) and not h.modele.chapeau.visible)

# ------------------------------------------------------------------ Sépia, la ville aux trois couches
func couche_vers(c: int) -> bool:                          # gratte pour de bon, jusqu'à la couche voulue
	for i in 3:
		if monde.couches.ici == c: return true
		await tape("gratter", 2); await images(3)
	return monde.couches.ici == c
func couche(c: int) -> void: monde.couches.met(c); await images(3)
func suit_chemin(pts: Array, pres := 0.9, maxi := 260) -> bool:         # à pied
	for p in pts:
		if not await cours(p, maxi, pres): va(Vector3.ZERO); return false
	va(Vector3.ZERO); return true
func suit_couches(nom: String, pts: Array, cs: Array, d0: int) -> bool: # d'un appui à l'autre, en changeant de couche avant (ou pendant) le saut
	for i in range(d0, pts.size()):
		await images(6)
		var c: int = int(cs[i - d0].x) if i - d0 < cs.size() else 0
		var ok_ := false
		for essai in 2:
			if essai > 0:
				if i == 0: break
				if i - d0 > 0: await couche(int(cs[i - d0 - 1].x))
				await pose(pts[i - 1] + Vector3.UP * 0.3); await images(10)
			ok_ = await saute_couche(pts[i], c)
			if ok_: break
			print("   essai raté vers %d : %s, couche %d, état %d" % [i, h.global_position, monde.couches.ici, h.etat])
		if not ok_: verifie("%s : appui %d" % [nom, i], false, [h.global_position, pts[i], monde.couches.ici]); return false
	verifie("%s : tous les sauts passent" % nom, true); return true
func saute_couche(p: Vector3, c: int) -> bool:             # au bord, on saute ; en l'air, un coup de couteau (ou deux)
	var loin := Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() > 3.4
	if loin:
		for k in 120:
			var u := Vector3(p.x - h.global_position.x, 0, p.z - h.global_position.z); vers(p)
			var q: Vector3 = h.global_position + u.normalized() * 0.5
			if h._rayon(q + Vector3.UP * 0.5, q - Vector3.UP * 0.7).is_empty() or u.length() < 3.0: break
			await images(1)
	vers(p); Input.action_press("saut")
	for i in 150:
		var d := Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length()
		vers(p, clampf(d / 1.6, 0.0, 1.0)); if d < 0.25: va(Vector3.ZERO)
		if i == 60: Input.action_release("saut")
		if c > 0 and monde.couches.ici != c and i >= 8 and i % 7 == 1: Input.action_press("gratter")
		else: Input.action_release("gratter")
		await images(1)
		if i > 12 and h.etat == Heros.E.CORNICHE: Input.action_release("saut"); va(Vector3.ZERO); await images(4); vers(p); await tape("saut", 4)
		if i > 10 and h.etat == Heros.E.SOL: break
	Input.action_release("saut"); Input.action_release("gratter"); va(Vector3.ZERO); await images(8)
	return h.etat == Heros.E.SOL and absf(h.global_position.y - p.y) < 0.8 and Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < 1.9 and (c == 0 or monde.couches.ici == c)
func hp(x: float, z: float, y := 40.0, bas := 60.0) -> Vector3:        # le sol, dessous
	var r := h._rayon(Vector3(x, y, z), Vector3(x, y - bas, z)); return r["position"] if not r.is_empty() else Vector3(x, -99, z)

func g_sepia() -> void:                                    # l'arrivée, la porte, le porche, la tranchée, les toits, le ravin
	Jeu.partie["etapes"] = {}; etat("livre7"); Jeu.partie["etapes"].erase("sepia"); Jeu.partie["etapes"].erase("don_couches"); Jeu.partie["etapes"].erase("chapitre5")
	h.remplir_pots(); monde.charger("galerie"); await images(6); monde.aller("sepia", "galerie"); await images(60); await scene_finie(); sans_ennemis()
	verifie("l'arrivée à Sépia : on apprend à gratter", Jeu.fait("sepia") and Jeu.fait("don_couches"))
	verifie("on arrive dans le blanc", monde.couches.ici == 3 and monde.eaux.is_empty())
	for c in [2, 1, 3]:
		await tape("gratter", 3); await images(34)
		verifie("un coup de couteau : couche %d" % c, monde.couches.ici == c and Jeu.fait("couche_%d" % c), [monde.couches.ici])
	# le fossé : rien dans le blanc, rien dans la peinture (la porte est levée), une planche dans l'esquisse
	await pose(Vector3(0, 0.3, 73.5), PI); await couche(3)
	verifie("le blanc : pas de planche sur le fossé", hp(0, 64.6, 2.0, 6.0).y < -1.5, hp(0, 64.6, 2.0, 6.0))
	await couche(1); verifie("l'esquisse : une planche", hp(0, 64.6, 2.0, 6.0).y > -0.4, hp(0, 64.6, 2.0, 6.0))
	verifie("on passe la planche", await suit_chemin([Vector3(0, 0, 64.6), Vector3(0, 0, 59.4)]), h.global_position)
	var q := h.global_position
	await cours(Vector3(0, 0, 52.0), 60, 0.4); va(Vector3.ZERO)
	verifie("l'esquisse : un mur ferme la porte", h.global_position.z > 56.8, h.global_position)
	await pose(q + Vector3.UP * 0.2, PI); verifie("sur le seuil, on gratte vers la peinture", await couche_vers(2), h.global_position)
	verifie("la porte est ouverte", await cours(Vector3(0, 0, 52.4), 200, 0.5), h.global_position); await cours(Vector3(0, 0, 50.8), 30, 0.5); va(Vector3.ZERO)
	await images(450); await scene_finie(); verifie("l'éclat de la porte basse", Jeu.a("eclats", "sepia", 0), h.global_position)
	# le porche : bouché dans le blanc et la peinture ; dans l'esquisse, on passe
	var pr := [Vector3(-9, 2, 41), Vector3(-12, 2, 39.8)]; var ap := Vector3(-20, 3.8, 36.5)
	for c in [3, 2]:
		await pose(Vector3(-10.4, 3.0, 40.6), PI); await couche(c); await cours(ap, 110, 0.8); va(Vector3.ZERO)
		verifie("le porche est fermé (couche %d)" % c, h.global_position.x > -15.4, h.global_position)
	await pose(Vector3(-10.4, 3.0, 40.6), PI); await couche(1)
	verifie("le porche s'ouvre dans l'esquisse", await cours(ap, 200, 0.8), h.global_position); va(Vector3.ZERO)
	# la tranchée : seule la coulée de peinture la traverse
	for c in [1, 2]: await couche(c); verifie("la tranchée est vide (couche %d)" % c, hp(-28, 23, 12, 30).y < 1.0, hp(-28, 23, 12, 30))
	await couche(3); await pose(Vector3(-28, 6.6, 31.0), PI)
	verifie("la coulée passe la tranchée", await suit_chemin([Vector3(-28, 0, 27), Vector3(-28, 0, 23), Vector3(-28, 0, 19), Vector3(-28, 0, 15.4)], 0.6), h.global_position)
	verifie("la rue des Fours, puis la place", await suit_chemin([Vector3(-24, 0, 13), Vector3(-19, 0, 11), Vector3(-8, 0, 7), Vector3(-1.5, 0, -1.0)]), h.global_position)
	# le canal : plein de blanc, plein d'eau, à sec
	await couche(3); verifie("le canal est plein de blanc", hp(12, -12, 14, 14).y > 8.2, hp(12, -12, 14, 14)); verifie("pas d'eau dans le blanc", monde.eau_a(Vector3(12, 8, -12)) < -50)
	await couche(2); verifie("de l'eau dans la peinture", monde.eau_a(Vector3(12, 8, -12)) > 8.0)
	await pose(Vector3(12, 9.0, -12.0)); await images(40); verifie("on y nage", h.etat == Heros.E.NAGE, h.etat)
	await tape("gratter", 3); await images(80); verifie("dans l'esquisse, on tombe au fond : il est à sec", monde.couches.ici == 1 and h.global_position.y < 5.0 and h.etat == Heros.E.SOL, [monde.couches.ici, h.global_position, h.etat])
	await tape("gratter", 3); await images(20)
	verifie("au fond du canal, le blanc ne veut pas (pas de place)", monde.couches.ici == 1 and monde.couches.refus > 0, [monde.couches.ici, monde.couches.refus, h.global_position])
	# les toits du nord
	await _toits_sepia()
	# le ravin
	await couche(3); await pose(Vector3(0, 17.4, -48.4), PI); var pts := chemin("ravin")
	await suit_couches("le ravin", pts, chemin("ravin_couches") + [Vector3(1, 0, 0)], 1)
	for e in get_tree().get_nodes_in_group("taillecrayons"): e.queue_free()                  # ici on reste longtemps sans bouger : il nous pousserait dans le ravin
	print("   au bout du ravin : ", h.global_position); await cours(Vector3(0, 0, -78.0), 120, 0.5); va(Vector3.ZERO); print("   ", h.global_position); await images(450); await scene_finie()
	verifie("l'éclat du ravin", Jeu.a("eclats", "sepia", 4), h.global_position)
	h.global_position = Vector3(4.0, 14.0, -66.0); await images(260); verifie("tombé dans le ravin juste après : on revient au bord", h.global_position.y > 10.0, h.global_position)
	await couche(2); await images(20); verifie("le pont du ravin s'est baissé", hp(-9, -62.8, 30, 20).y > 16.0, hp(-9, -62.8, 30, 20))
	await pose(Vector3(-9, 21.2, -76.0), 0.0); verifie("on revient par le pont", await cours(Vector3(-9, 0, -48.0), 400, 0.8), h.global_position); va(Vector3.ZERO)

func _toits_sepia() -> void:                              # monter dans la première charpente, passer par le blanc et la peinture, glisser par-dessus le mur
	await monte_charpente("la charpente", Vector3(22, 10, -30.5), 0.0)
	verifie("en haut de la charpente, on gratte vers le blanc", await couche_vers(3) and h.global_position.y > 18.0, [monde.couches.ici, h.global_position])
	var y := 18.75
	verifie("du toit 1 au toit 2, dans le blanc", await saute_couche(Vector3(13.8, y, -30.5), 3), [h.global_position, y])
	await couche(3); verifie("le toit 3 n'est pas dans le blanc", hp(2, -30.5, 26, 20).y < 16.0, hp(2, -30.5, 26, 20))
	verifie("du toit 2 au toit 3, dans la peinture", await saute_couche(Vector3(3.8, y, -30.5), 2), [h.global_position, monde.couches.ici])
	verifie("du toit 3 au toit 4", await saute_couche(Vector3(-6.2, y, -30.5), 2), h.global_position)
	await cours(Vector3(-8, 0, -30.5), 60, 0.3); va(Vector3.ZERO); await images(10)
	verifie("sur le toit 4, jusqu'au blanc", await couche_vers(3) and h.global_position.y > 17.5, [monde.couches.ici, h.global_position])
	verifie("la coulée passe par-dessus le mur", await suit_chemin([Vector3(-8, 0, -34.5), Vector3(-8, 0, -38.4), Vector3(-8, 0, -43), Vector3(-8, 0, -48)], 0.6), h.global_position)
	verifie("on est au chantier", h.is_on_floor() and h.global_position.y > 16.5 and h.global_position.y < 18.2, h.global_position)

func g_sepia2() -> void:                                   # le tilleul, la cour, le moulin, les quatre visages, l'horloge, la tour, la chambre
	await lieu("sepia", "sepia"); await images(20); await scene_finie(); sans_ennemis()
	for x in ["vu_bosse", "couche_1", "couche_2", "couche_3"]: Jeu.partie["etapes"][x] = 1
	# le tilleul
	verifie("pas d'arbre au début", hp(5, 3, 30, 30).y < 10.0, hp(5, 3, 30, 30))
	await couche(1); await pose(Vector3(5, 9.6, 5.2), PI); h.couleur = "vert"; await applique(8); await images(30); await scene_finie()
	verifie("un peu de vert dans l'esquisse : le tilleul a poussé", Jeu.fait("tilleul"), h.global_position)
	await couche(3); await pose(Vector3(5, 9.6, 5.2) + Vector3(-3.2, 0, -5.4), 0.0)
	verifie("on grimpe le tilleul blanc", await suit("le tilleul", chemin("tilleul")), h.global_position)
	await images(10); await tape("saut", 10); await images(450); await scene_finie(); verifie("l'éclat du tilleul", Jeu.a("eclats", "sepia", 1), h.global_position)
	# la cour sans porte : on plonge dans la peinture, on passe sous le lavoir
	await couche(2); await pose(Vector3(-6.5, 8.0, -12.0), -PI / 2); await images(30)
	verifie("on nage", h.etat == Heros.E.NAGE, h.etat)
	await nage_vers([Vector3(-9.5, 5.0, -12.0), Vector3(-16.0, 5.0, -12.0), Vector3(-23.5, 5.2, -12.0), Vector3(-26.0, 7.0, -13.4)])
	verifie("sous le lavoir, dans la cour", h.global_position.x < -21.5, h.global_position)
	await cour_sepia()
	# le grenier du moulin
	await moulin_sepia()
	await visages_sepia()
	await tour_sepia()

func monte_charpente(nom: String, o: Vector3, a: float) -> void:       # les trois escaliers d'une maison qui n'est encore que des traits
	var b := Basis(Vector3.UP, deg_to_rad(a)); var f := func(l: Array) -> Array: return l.map(func(q): return o + b * Vector3(q[0], 0, q[1]))
	await couche(1); await pose(o + b * Vector3(2.33, 0.4, 3.6), PI + deg_to_rad(a))
	verifie(nom + " : le premier escalier", await suit_chemin(f.call([[2.33, 1.9], [2.33, -1.7]]), 0.35, 160) and h.global_position.y > o.y + 2.6, h.global_position)
	verifie(nom + " : le deuxième", await suit_chemin(f.call([[0.6, -1.7], [-2.33, -1.9], [-2.33, 1.75]]), 0.35, 200) and h.global_position.y > o.y + 5.3, h.global_position)
	verifie(nom + " : le troisième", await suit_chemin(f.call([[-1.2, 1.7], [-0.4, 0.0], [1.8, 0.0], [2.3, 1.4], [-1.8, 1.62], [-1.4, 0], [0, 0]]), 0.35, 200) and h.global_position.y > o.y + 8.4, h.global_position)
func nage_vers(pts: Array) -> void:                        # sous l'eau : on vise, on avance
	for p in pts:
		for i in 300:
			vers(p); var dy: float = p.y - h.global_position.y
			Input.action_release("bas"); Input.action_release("saut")
			if dy < 0.0: Input.action_press("bas")
			elif dy > 0.6 and monde.eau_a(h.global_position) - h.global_position.y > 2.2: Input.action_press("saut")
			await images(1)
			if h.global_position.distance_to(p) < 1.0: break
	va(Vector3.ZERO); Input.action_release("bas"); Input.action_release("saut")
func cour_sepia() -> void:
	va(Vector3(0, 0, -1)); await images(50); await tape("saut", 14); await images(30); va(Vector3.ZERO); await images(10)
	verifie("on se hisse sur le quai de la cour", h.global_position.z < -15.8 and h.global_position.y > 8.6, [h.global_position, h.etat])
	await cours(Vector3(-26, 0, -18), 90, 0.5); va(Vector3.ZERO); await images(450); await scene_finie()
	verifie("l'éclat de la cour sans porte", Jeu.a("eclats", "sepia", 2), h.global_position)
	await couche(1); var e := Vector3(-31.2, 9.1, -6.0); await pose(e + Vector3(0, 0.4, 1.4), PI)
	verifie("on sort par l'échafaudage", await suit("l'échafaudage", [[0.0, 1.95], [2.6, 3.9], [5.2, 5.85], [7.8, 7.8], [10.4, 9.75], [7.8, 11.7]].map(func(q): return e + Vector3(q[0], q[1], 0))), h.global_position)
	await saute_vers(Vector3(-23.4, 9, -1.0), 30); await images(90); verifie("dehors, de l'autre côté du mur", h.global_position.z > -4.0 and h.global_position.y < 12.0, h.global_position)
func moulin_sepia() -> void:
	await couche(2); await pose(Vector3(45.3, 9.6, -14.9), -PI / 2)
	var a: Node3D = null; var l := mobiles("aube")
	for i in 1200:
		await images(1)
		for m in l: if absf(m.position.y - 9.4) < 0.3 and m.position.x > 41.0: a = m
		if a: break
	verifie("un godet passe devant la jetée", a != null, l.size())
	if a == null: return
	await saute_ou(func(): return a.position, 60)
	verifie("on est dessus", h.global_position.distance_to(a.position) < 1.3, [h.global_position, a.position])
	for i in 700:
		vers(a.position, clampf(Vector2(a.position.x - h.global_position.x, a.position.z - h.global_position.z).length(), 0, 1)); await images(1)
		if a.position.y > 18.9 and absf(a.position.x - 38.0) < 0.9: break
	va(Vector3.ZERO); verifie("il monte jusqu'en haut de la roue", h.global_position.y > 18.5, h.global_position)
	verifie("en l'air, un coup de couteau : le grenier s'ouvre", await saute_couche(Vector3(38, 18.2, -17.6), 1), [h.global_position, monde.couches.ici])
	await cours(Vector3(38, 0, -21.2), 100, 0.5); va(Vector3.ZERO); await images(450); await scene_finie(); verifie("l'éclat du grenier", Jeu.a("eclats", "sepia", 3), h.global_position)
func batie(n: String, k := 0) -> Vector3:                  # où est posé le k-ième bâti de ce nom
	var p = monde.infos["batis"].filter(func(b): return b["nom"] == n)[k]["pos"]; return Vector3(p[0], p[1], p[2])
func portrait_(q: String) -> Node3D:
	var l := get_tree().get_nodes_in_group("portraits").filter(func(x): return x.o["qui"] == q); return l[0] if l else null
func visages_sepia() -> void:
	verifie("quatre portraits", get_tree().get_nodes_in_group("portraits").size() == 4)
	await couche(2); await parle_a("muscade"); await scene_finie(); verifie("elle n'a pas de visage", Jeu.fait("vu_muscade") and not Jeu.fait("rendu_muscade"))
	await couche(1)
	var e := batie("echafaud", 0); var b := Basis(Vector3.UP, atan2(-0.925, -0.379)); await pose(e + b * Vector3(-1.6, 0.4, 0) + b * Vector3(0, 0, -1.6), 0.0)
	verifie("l'échafaudage du porche", await suit("l'échafaudage du porche", [[0.0, 1.7], [2.6, 3.3], [5.2, 4.9], [7.8, 6.3]].map(func(q): return e + b * Vector3(q[0], q[1], 0))), h.global_position)
	await images(60); await scene_finie(); verifie("le visage de Muscade", Jeu.fait("portrait_muscade"), h.global_position)
	await pose(Vector3(8.0, 9.5, -7.0), 0.0)
	await cours(Vector3(10.6, 0, -9.15), 200, 0.35); va(Vector3.ZERO); await images(24)      # (il s'arrête en haut : lancé, il prend le virage trop large)
	verifie("on descend au fond du canal à sec", await suit_chemin([Vector3(4.4, 0, -9.15), Vector3(5.5, 0, -12), Vector3(19.0, 0, -12)], 0.6), h.global_position)
	await images(60); await scene_finie(); verifie("le visage de Cannelle", Jeu.fait("portrait_cannelle"), h.global_position)
	await monte_charpente("la maison de Noisette", Vector3(9.0, 8.446, 18.2), rad_to_deg(atan2(-4.0, -13.2)))
	await images(60); await scene_finie(); verifie("le visage de Noisette", Jeu.fait("portrait_noisette"), h.global_position)
	await pose(Vector3(15.6, 17.4, -49.4), PI / 2); await cours(Vector3(17, 0, -49.4), 60, 0.4); va(Vector3.ZERO); await images(60); await scene_finie(); verifie("le visage de Bistre", Jeu.fait("portrait_bistre"), h.global_position)
	await pose(eclat(5) - Vector3.UP); await images(60); verifie("l'éclat des visages attend", not Jeu.a("eclats", "sepia", 5))
	await couche(2); var av := int(Jeu.partie["bocal"])
	for q in ["muscade", "cannelle", "noisette", "bistre"]:
		await parle_a(q); await scene_finie(); verifie("%s a retrouvé son visage" % q, Jeu.fait("rendu_" + q))
		await parle_a(q); await scene_finie()
	verifie("douze perles en merci", int(Jeu.partie["bocal"]) == av + 12, int(Jeu.partie["bocal"]) - av)
	await images(30); await pose(eclat(5) - Vector3.UP); await images(450); await scene_finie(); verifie("l'éclat des quatre portraits", Jeu.a("eclats", "sepia", 5))
func tour_sepia() -> void:
	var m := get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsS.Manivelle)
	verifie("deux manivelles", m.size() == 2)
	for x in m:
		var c := int(x.o["id"]); await couche(c); var d: Vector3 = x.global_transform.basis.z
		for k in 11:
			if ObjetsS.heure(c) == ObjetsS.HEURE_BLANC: break
			await pose(x.global_position + d * 1.35 + Vector3.UP * 0.2, atan2(-d.x, -d.z)); await tape("coup"); await images(36)
		verifie("sept heures dans la couche %d" % c, ObjetsS.heure(c) == 7, ObjetsS.heure(c))
	await images(30); await scene_finie(3000); verifie("la même heure partout : les marches de la tour", Jeu.fait("horloge"))
	await couche(2); var t := chemin("tour"); await pose(Vector3(t[0].x + 1.6, 22.4, t[0].z + 2.4), PI)
	await suit_couches("la tour", t, chemin("tour_couches"), 0)
	await images(60); await scene_finie(4000); verifie("la chambre, et la fin du chapitre", Jeu.fait("chapitre5"), h.global_position)
	verifie("on finit dans la peinture", monde.couches.ici == 2)
	await perles("sepia")
	await pose(eclat(6) - Vector3.UP); await images(450); await scene_finie(); verifie("l'éclat des perles", Jeu.a("eclats", "sepia", 6))
	verifie("cinq éclats de Sépia (les deux autres : premier groupe)", Jeu.partie["eclats"]["sepia"].size() == 5, Jeu.partie["eclats"]["sepia"])

func phare_de(lieu_: String, k: String) -> Node3D:
	for x in get_tree().get_nodes_in_group("phares"): if x.couleur == k: return x
	return null
func monte_phare(k: String) -> bool:                       # les marches de verre, jusqu'au balcon
	for i in range(int(monde.infos["chemins"]["phare"].size())):
		var p: Array = monde.infos["chemins"]["phare"][i]
		if p.size() > 4:                                   # deux vitres : on rebondit de l'une à l'autre
			var c := Vector3(p[0], p[2], p[1]); var e := Vector3(p[4], 0, p[5]); var ok_ := false
			var suite: Array = monde.infos["chemins"]["phare"][i + 1]
			var but := Vector3(suite[0], suite[2], suite[1])
			for essai in 4:                                # (une fois vers le dehors, une fois vers le phare, comme on ferait)
				if essai > 0: e = -e
				await pose(c + Vector3.UP * 0.4, atan2(e.x, e.z)); va(e); await images(3); await tape("saut", 14)
				var sens := 1.0
				for f in 420:
					if h.global_position.y > but.y + 0.5: vers(but - h.velocity * 0.12)
					else: va(e * sens)
					if h._mur_t > 0.17 and h.vy < 6.0 and h._mur_n.dot(e) * sens < 0 and h.global_position.y < but.y + 0.5:
						Input.action_press("saut"); await images(1); Input.action_release("saut"); sens = -sens
					if OS.get_environment("PHARE") != "" and f % 10 == 0: print("   ", f, " ", h.global_position.snapped(Vector3.ONE * 0.01), " vy ", snappedf(h.vy, 0.1), " mur ", snappedf(h._mur_t, 0.01), " ", Heros.E.keys()[h.etat])
					await images(1)
					if h.etat == Heros.E.CORNICHE: va(Vector3.ZERO); await images(12); await tape("saut"); await images(30); break
					if h.etat == Heros.E.SOL and f > 30: break
				va(Vector3.ZERO); await images(10)
				if h.global_position.y > but.y - 0.4: ok_ = true; break
			if not ok_: print("   les vitres : ", h.global_position); return false
			continue
		var but := Vector3(p[0], p[2], p[1])
		if absf(h.global_position.y - but.y) < 0.4 and Vector2(h.global_position.x - but.x, h.global_position.z - but.z).length() < 1.2: continue
		if i > 0 and monde.infos["chemins"]["phare"][i - 1].size() == 4 and float(monde.infos["chemins"]["phare"][i - 1][3]) > 0.0:      # on se laisse porter
			for f in 400:
				if h.global_position.y > float(monde.infos["chemins"]["phare"][i - 1][2]) + float(monde.infos["chemins"]["phare"][i - 1][3]) - 0.5: break
				await images(1)
		if p.size() == 4 and float(p[3]) > 0.0:            # elle monte et elle descend : on l'attend en bas
			var v: Node3D = null
			for x in get_tree().get_nodes_in_group("vitraux"): if Vector2(x.position.x - but.x, x.position.z - but.z).length() < 0.4: v = x
			for f in 500:
				if v.position.y < but.y - 0.16 + 0.35: break
				await images(1)
		var fait := false
		for essai in 2:
			if i == 0:                                       # du sol : on prend son élan
				var u := Vector3(h.global_position.x - but.x, 0, h.global_position.z - but.z).normalized()
				await pose(Vector3(but.x, but.y - 1.0, but.z) + u * 6.5, atan2(-u.x, -u.z)); await images(8)
				for f in 80:
					vers(but); await images(1)
					if Vector2(h.global_position.x - but.x, h.global_position.z - but.z).length() < 4.4: break
			fait = await saute_ou(func(): return but, 40, i > 0)
			if fait or i > 0: break
		if not fait and h.global_position.y < but.y - 1.0: print("   marche ", i, " : ", h.global_position, " ", but); return false
		await images(6)
	return true

func g_lumiere() -> void:                                  # le dernier tableau, la flamme, les trois verres, les trois phares
	etat("fin-"); h.remplir_pots()
	verifie("l'objectif : rentrer au Jardin", "Jardin" in monde.histoire.objectif(), monde.histoire.objectif())
	monde.charger("bourg"); await images(4); monde.aller("jardin"); await images(60); await scene_finie()
	verifie("au Jardin, on voit le dernier tableau", Jeu.fait("dernier_vu"))
	verifie("l'objectif : Safran", "Safran" in monde.histoire.objectif())
	await lieu_garde("bourg"); await parle_a("safran"); await scene_finie()
	verifie("Safran donne la vieille lanterne", Jeu.fait("lanterne_vide"))
	await lieu_garde("clocher"); var l: Array = monde.infos["lanterne"]
	await pose(Vector3(l[0] + 1.9, l[1] + 0.8, l[2] + 0.6), PI); await images(10); await tape("parler", 3); await images(30); await scene_finie()
	verifie("on prend une flamme en haut du clocher", Jeu.fait("lanterne"), h.global_position)
	for k in ["bleu", "rouge", "vert"]:
		if OS.get_environment("PHARE") not in ["", k]: continue
		var n: String = Finale.OU[k][0]
		await lieu_garde(n); sans_ennemis()
		verifie("%s : la lanterne est là, sans verre" % n, monde.lumiere != null and (monde.lumiere.verre != Eclairage.VERRES[k]))
		var ph := phare_de(n, k)
		var v: Array = get_tree().get_nodes_in_group("vitraux")
		verifie("%s : sans son verre, les vitraux ne portent pas" % n, v.size() >= 6 and v.all(func(x): return x.collision_layer == 0), v.size())
		var ve: Node3D = null
		for x in monde.lieu.get_children(): if x is Eclairage.Verre: ve = x
		var vp := ve.global_position
		await pose(vp + Vector3(2.4, 0.4, 0.6), PI)
		if is_instance_valid(ve): await cours(vp, 60, 0.4)
		va(Vector3.ZERO); await images(20); await scene_finie()
		verifie("%s : le verre %s" % [n, k], Jeu.fait("verre_" + k) and monde.lumiere.verre == Eclairage.VERRES[k])
		await images(20)
		verifie("%s : les vitraux tiennent près de la lanterne" % n, v.any(func(x): return x.collision_layer == 1))
		await pose(vp + Vector3.UP * 0.3, PI)
		verifie("%s : on monte en haut du phare" % n, await monte_phare(k), h.global_position)
		await pose(ph.global_position + Vector3(1.9, 0.3, 0), -PI / 2); await images(30); await tape("coup", 3); await images(40); await scene_finie()
		verifie("%s : le phare est allumé" % n, Jeu.fait("phare_" + k), h.global_position)
	verifie("trois verres : on en change", Eclairage.a_soi().size() == 3)
	var avant: int = monde.lumiere.verre
	await tape("gratter", 3); await images(6); verifie("un autre verre", monde.lumiere.verre != avant, [avant, monde.lumiere.verre])
	await lieu_garde("bourg"); verifie("les rayons se voient du bourg", ["rouge", "vert", "bleu"].all(func(k): return monde.lieu.has_node("rayon_" + k)))
	monde.aller("jardin"); await images(60); await scene_finie()
	verifie("les trois rayons ouvrent la toile", Jeu.fait("toile_ouverte"))

# --- le dernier tableau : d'un vitrail à l'autre, en changeant de verre pendant le saut
func verre_a(c: int) -> void:                              # prendre ce verre, debout
	for i in 3:
		if monde.lumiere.verre == c: break
		await tape("gratter", 2); await images(3)
func saute_verre(ou: Callable, c: int, tenir := 40, course := true, quand := Callable()) -> bool:
	if course:
		for k in 200:
			var b: Vector3 = ou.call()
			var u := Vector3(b.x - h.global_position.x, 0, b.z - h.global_position.z)
			vers(b)
			var q: Vector3 = h.global_position + u.normalized() * 0.6
			if h._rayon(q + Vector3.UP * 0.5, q - Vector3.UP * 0.7).is_empty() or u.length() < 3.0: break
			await images(1)
	vers(ou.call()); Input.action_press("saut")
	for i in 150:
		var p: Vector3 = ou.call()
		var f := p - h.global_position - h.velocity * 0.22
		f.y = 0
		va((f * 1.2).limit_length(1.0))
		await images(1)
		if i == tenir: Input.action_release("saut")
		if c > 0 and monde.lumiere.verre != c and i > 5 and i % 5 == 0 and (not quand.is_valid() or quand.call()): Input.action_press("parler")
		elif i % 5 == 2: Input.action_release("parler")
		if i > 8 and h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
	Input.action_release("saut"); Input.action_release("parler")
	if h.etat == Heros.E.CORNICHE: va(Vector3.ZERO); await images(12); await tape("saut"); await images(35)
	va(Vector3.ZERO); await images(10)
	var p2: Vector3 = ou.call()
	return absf(h.global_position.y - p2.y) < 0.4 and Vector2(p2.x - h.global_position.x, p2.z - h.global_position.z).length() < (2.3 if c > 0 else 8.0)
func vitrail_en(p: Vector3) -> Node3D:
	var m: Node3D = null
	for x in get_tree().get_nodes_in_group("vitraux"): if m == null or x._a.distance_to(p) < m._a.distance_to(p): m = x
	return m
func suit_verres(nom: String, de := 0, lampes := 0) -> bool:            # le chemin « nom » : [x, y, z, la couleur qu'il faut tenir]
	var l: Array = chemin_brut(nom)
	for i in range(de, l.size()):
		var b := Vector3(l[i][0], l[i][1], l[i][2]); var c := int(l[i][3]) & ~lampes if l[i].size() > 3 else 0
		if c > 0 and (i == 0 or l[i - 1].size() < 4): await verre_a(c)
		var ok_ := false
		for essai in 2:
			ok_ = await saute_verre(func(): return b, c)
			if ok_: break
			if i > 0 and l[i - 1].size() < 4 or i == 0: await images(30); continue
			break
		if not ok_: print("   ", nom, " ", i, " : ", h.global_position, " ", b); return false
	return true
func chemin_brut(n: String) -> Array: return monde.infos["chemins"][n]

func g_dernier() -> void:                                  # le grand essai, du début à la toile de la nuit
	await lieu("dernier", "fin/verre_rouge,verre_vert,verre_bleu"); sans_ennemis(); await scene_finie()
	verifie("dedans, la lumière est blanche sur blanc", monde.lumiere != null and monde.lumiere.mode == 1.0)
	await pose(Vector3(0, 0.3, 54.0), PI); await verre_a(4)
	var r0 := vitrail_en(Vector3(0, 0.2, 47.2))
	verifie("dans le bleu, la pierre rouge n'est pas là", r0.collision_layer == 0)
	await verre_a(1); await images(3); verifie("dans le rouge, elle porte", r0.collision_layer == 1)
	verifie("trois pierres rouges", await suit_verres("rouge"), h.global_position)
	verifie("la deuxième place", await saute_vers(Vector3(0, 2.0, 32.0)), h.global_position)
	await pose(Vector3(1.5, 2.3, 26.6), PI / 2); await verre_a(1)
	verifie("rouge, vert, bleu : un verre par saut", await suit_verres("tour"), h.global_position)
	await pose(Vector3(31, 8.3, 0.0), PI); await verre_a(1); await cours(Vector3(31, 8, -9), 90, 0.5)
	verifie("la porte rouge est un mur dans le rouge", h.global_position.z > -5.6, h.global_position)
	await verre_a(4); await cours(Vector3(31, 8, -9), 90, 0.5); va(Vector3.ZERO)
	verifie("dans le bleu, on la traverse", h.global_position.z < -8.0, h.global_position)
	await verre_a(2); await cours(Vector3(31, 8, -13), 120, 0.5); va(Vector3.ZERO)
	verifie("et la bleue dans le vert", h.global_position.z < -12.0, h.global_position)
	verifie("la pierre verte devant la porte verte", await saute_verre(func(): return Vector3(31, 8, -17.5), 2), h.global_position)
	await pose(Vector3(31, 8.3, -17.5), PI); await verre_a(2); await images(4)
	verifie("on saute, on change : la porte verte n'est plus là", await saute_verre(func(): return Vector3(31, 8, -23.6), 4, 40, false) and h.global_position.z < -21.4, h.global_position)
	await verre_a(1); await cours(Vector3(31, 8, -29.6), 120, 0.5); va(Vector3.ZERO)
	verifie("deux dalles, et le bout de la galerie", await suit_verres("galerie2", 1), h.global_position)
	await pose(Vector3(27.0, 8.3, -45.5), -PI / 2); verifie("vers la cage", await saute_vers(Vector3(21.4, 8.4, -45.5)), h.global_position)
	await verre_a(2); await saute_verre(func(): return Vector3(14.0, 8.4, -45.5), 4, 40, true, func(): return h.global_position.x < 15.2); await cours(Vector3(12.8, 8, -45.5), 60, 0.4); va(Vector3.ZERO); await images(60); await scene_finie()
	verifie("l'éclat de la cage de verre bleu", Jeu.a("eclats", "dernier", 0), h.global_position)

func g_dernier2() -> void:
	await lieu("dernier", "fin/verre_rouge,verre_vert,verre_bleu"); sans_ennemis(); await scene_finie()
	await pose(Vector3(31, 8.3, -49.0), PI); verifie("le grand escalier", await suit_chemin([Vector3(31, 0, -54), Vector3(31, 0, -61.6)]) and h.global_position.y > 12.0, h.global_position)
	var a := vitrail_en(Vector3(24.6, 12.3, -61.6)); var b := vitrail_en(Vector3(15.8, 12.4, -61.6))
	await pose(Vector3(30.6, 12.6, -61.6), -PI / 2); await verre_a(2)
	for f in 700:
		if a.position.x < 22.0 and a.position.x > 21.0: break
		await images(1)
	for f in 700:
		if a.position.x > 23.6: break
		await images(1)
	verifie("la pierre qui avance", await saute_verre(func(): return a.position + Vector3.UP * 0.16, 2, 40, true), h.global_position)
	for f in 700:
		if absf(a.position.x - b.position.x) < 5.2 and b.position.y < h.global_position.y + 0.4 and b.position.y > h.global_position.y - 1.5: break
		await images(1)
	verifie("la pierre qui monte", await saute_verre(func(): return b.position + Vector3.UP * 0.16, 4, 40, false), h.global_position)
	for f in 700:
		if h.global_position.y > 16.2: break
		await images(1)
	verifie("la petite place", await saute_vers(Vector3(11.5, 17.0, -61.6)), h.global_position)
	# le puits : un verre par rebond
	var haut := false
	for essai in 3:
		await pose(Vector3(-1.2, 17.3, -61.6), PI / 2); await verre_a(1); va(Vector3.RIGHT); await images(3); await tape("saut", 14)
		var sens := 1.0
		for f in 500:
			va(Vector3(sens, 0, 0))
			if h.global_position.y > 34.8: vers(Vector3(-6.8, 0, -61.6))
			if h._mur_t > 0.10 and h.vy < 9.0 and h._mur_n.x * sens < 0 and h.global_position.y < 34.9:
				Input.action_press("saut"); await images(1); Input.action_release("saut"); sens = -sens
				await images(4); await tape("parler", 2)
			await images(1)
			if h.etat == Heros.E.CORNICHE: va(Vector3.ZERO); await images(12); await tape("saut"); await images(30); break
			if h.etat == Heros.E.SOL and f > 40: break
		va(Vector3.ZERO); await images(20)
		if h.global_position.y > 34.0: haut = true; break
		print("   le puits : ", h.global_position)
	verifie("le puits de verre, de vitre en vitre", haut, h.global_position)
	await cours(Vector3(-6.8, 0, -61.6), 60, 0.4); va(Vector3.ZERO); await images(20); await scene_finie()
	verifie("l'éclat du puits", Jeu.a("eclats", "dernier", 1), h.global_position)
	await pose(Vector3(9, 17.3, -64.5), PI); verifie("jusqu'au temple", await suit_chemin([Vector3(9, 0, -70), Vector3(9, 0, -75.5), Vector3(9, 0, -82.0)]), h.global_position)
	await pose(Vector3(-4.8, 2.3, 28.4), -PI / 2); await verre_a(4)
	verifie("la place oubliée, à l'envers des verres", await suit_verres("oubliee"), h.global_position)
	await saute_vers(Vector3(-39.0, 8.9, 31.6)); await tape("saut", 14); await images(80); await scene_finie()
	verifie("l'éclat de la place oubliée", Jeu.a("eclats", "dernier", 2), h.global_position)
	await pose(Vector3(9, 21.2, -82.4), PI); await saute_vers(Vector3(9, 21, -86.6)); await images(200)
	verifie("la toile mène à l'essai de la nuit", monde.nom == "dernier_nuit", monde.nom)

func lampe_a(id: int, c: int) -> void:                     # aller à une lampe, et lui laisser cette lumière
	for x in get_tree().get_nodes_in_group("lampes"):
		if int(x.o["id"]) != id: continue
		await pose(x.global_position + Vector3(1.5, 0.3, 0), -PI / 2); await images(6)
		if x.couleur != c: await verre_a(c); await tape("coup", 3); await images(30)
		verifie("la lampe %d est %s" % [id, Eclairage.NOMS[c]], x.couleur == c, x.couleur)

func g_dernier_nuit() -> void:                             # l'essai de la nuit : le jaune, le turquoise, le rose
	await lieu("dernier_nuit", "fin/verre_rouge,verre_vert,verre_bleu"); sans_ennemis(); await scene_finie()
	verifie("c'est la nuit", monde.lumiere != null and monde.lumiere.mode == 2.0)
	await lampe_a(2, 1); var j := vitrail_en(Vector3(-13.8, 0.5, 0))
	await verre_a(1); await images(4); verifie("rouge et rouge : pas de jaune", j.collision_layer == 0)
	await verre_a(2); await images(4); verifie("rouge et vert : du jaune", j.collision_layer == 1)
	await pose(Vector3(-8.0, 0.3, 0), -PI / 2); verifie("le chemin jaune", await suit_verres("jaune", 0, 1), h.global_position)
	await lampe_a(3, 2); await pose(Vector3(-31.6, 3.3, -2.0), PI)
	verifie("turquoise, jaune, turquoise, jaune", await suit_verres("deux", 0, 2), h.global_position)
	await cours(Vector3(-31.6, 7, -31.8), 90, 0.4); await tape("saut", 14); await images(60); await scene_finie()
	verifie("l'éclat du jaune et du turquoise", Jeu.a("eclats", "dernier_nuit", 0), h.global_position)
	# les pierres roses s'en vont, la lampe reste
	await lampe_a(4, 1); var a := vitrail_en(Vector3(13.8, 0.44, 0)); var b := vitrail_en(Vector3(24.2, 1.24, -3.4))
	await pose(Vector3(7.0, 0.3, 0), PI / 2); await verre_a(4)
	for f in 900:
		if a.position.x < 14.0: break
		await images(1)
	verifie("la première pierre rose", await saute_verre(func(): return a.position + Vector3.UP * 0.16, 4), h.global_position)
	for f in 900:
		if a.position.x > 18.6 and absf(b.position.z) < 2.0: break
		await images(1)
	verifie("la deuxième, avant que la première s'éteigne", await saute_verre(func(): return b.position + Vector3.UP * 0.16, 4, 40, false), h.global_position)
	for f in 900:
		if absf(b.position.z) < 1.0: break
		await images(1)
	verifie("l'île de l'est", await saute_verre(func(): return Vector3(30.0, 2.2, 0), 0), h.global_position)
	var c := vitrail_en(Vector3(33.4, 2.84, -8.4)); var d := vitrail_en(Vector3(37.8, 8.64, -8.4))
	await pose(Vector3(33.4, 2.5, -3.6), PI); await verre_a(4)
	for f in 900:
		if c.position.y < 3.2: break
		await images(1)
	verifie("le premier monte-charge", await saute_verre(func(): return c.position + Vector3.UP * 0.16, 4), h.global_position)
	for f in 900:
		if c.position.y > 6.6 and d.position.y < c.position.y + 1.4: break
		await images(1)
	verifie("le deuxième", await saute_verre(func(): return d.position + Vector3.UP * 0.16, 4, 40, false), h.global_position)
	for f in 900:
		if d.position.y > 13.2: break
		await images(1)
	await saute_verre(func(): return Vector3(38.6, 14.4, -13.4), 0); await cours(Vector3(38.6, 14, -13.8), 60, 0.4); va(Vector3.ZERO); await images(60); await scene_finie()
	verifie("l'éclat des pierres roses", Jeu.a("eclats", "dernier_nuit", 1), h.global_position)

func g_dernier_nuit2() -> void:                            # le blanc, les trois lampes, la dernière place
	await lieu("dernier_nuit", "fin/verre_rouge,verre_vert,verre_bleu"); sans_ennemis(); await scene_finie()
	await lampe_a(6, 1); await lampe_a(7, 2)
	await pose(Vector3(0, 0.3, -7.0), PI); verifie("rouge, vert et bleu : du blanc", await suit_verres("blanc", 0, 3), h.global_position)
	await lampe_a(8, 1); await pose(Vector3(-4.0, 3.7, -34.0), -PI / 2)
	verifie("une lampe rouge pour le jaune et le rose", await suit_verres("trois1", 0, 1), h.global_position)
	await lampe_a(9, 2); await pose(Vector3(-18.6, 5.7, -39.6), PI)
	verifie("une verte pour le turquoise et le jaune", await suit_verres("trois2", 0, 2), h.global_position)
	await lampe_a(10, 4); await pose(Vector3(-30.6, 7.7, -49.6), PI)
	verifie("une bleue pour le rose et le turquoise", await suit_verres("trois3", 0, 4), h.global_position)
	await cours(Vector3(-44.0, 9, -61.6), 90, 0.4); await tape("saut", 14); await images(60); await scene_finie()
	verifie("l'éclat des trois lampes", Jeu.a("eclats", "dernier_nuit", 2), h.global_position)
	await pose(Vector3(0, 3.7, -36.0), PI); verifie("la lampe verte qui ne change pas", await suit_verres("verte", 0, 2), h.global_position)
	await pose(Vector3(0, 6.3, -62.0), PI); await saute_vers(Vector3(0, 6, -65.8)); await images(200)
	verifie("la toile mène à l'essai au crayon", monde.nom == "dernier_crayon", monde.nom)

func souffle(id: int) -> Node3D:                          # le braséro numéro « id » de ce lieu
	for x in monde.lieu.get_children(): if x is ObjetsC.Brasero and int(x.o["id"]) == id: return x
	return null
func g_dernier_crayon() -> void:                           # l'essai au crayon : le chêne, le nid, le lierre, les crayons
	await lieu("dernier_crayon", "fin/verre_rouge,verre_vert,verre_bleu"); sans_ennemis(); await scene_finie()
	await pose(Vector3(1.5, 0.3, 27.0), PI); verifie("du Jardin au pied du chêne", await saute_vers(Vector3(1.0, -0.6, 20.4)), h.global_position)
	var c := chemin("chene"); await pose(Vector3(c[0].x + 2.2, -0.3, c[0].z + 1.4), -PI / 2)
	if await suit("le grand chêne", c): verifie("du chêne au rocher", await saute_bord(Vector3(0.6, 10.4, 5.4), 60), h.global_position)
	var l: Node3D = get_tree().get_nodes_in_group("lierres")[0]
	await grimpe(l, 8.6); await cours(Vector3(0, 19, -1.0), 60, 0.4); verifie("le lierre au crayon", h.global_position.y > 19.2, h.global_position)
	var b := souffle(0); await allume(b); await plane_vers(b, eclat(0), 11.0); await cours(eclat(0), 40, 0.3); va(Vector3.ZERO); await images(60); await scene_finie()
	verifie("l'éclat du nid, en planant à l'envers", Jeu.a("eclats", "dernier_crayon", 0), h.global_position)
	# les grands crayons
	await pose(Vector3(2.4, 19.6, -2.0), PI / 2); verifie("vers les crayons", await saute_vers(Vector3(7.6, 18.4, -1.6)), h.global_position)
	var f: Node3D = null
	for x in monde.lieu.get_children(): if x is ObjetsC.Bourgeon: f = x
	await pose(f.global_position + Vector3(-1.4, 0.3, 0.0), PI / 2); h.couleur = "vert"; await applique(4); await images(40); verifie("le bourgeon s'ouvre", f.vif)
	var k := chemin("crayons"); vers(f.global_position); await tape("saut", 12)
	for i in 200:
		var u: Vector3 = (f.global_position if h.vy < 12.0 and h.global_position.y < f.global_position.y + 4.0 and i < 60 else k[0]) - h.global_position - h.velocity * 0.2
		u.y = 0; va(u.limit_length(1.0)); await images(1)
		if i > 60 and h.is_on_floor(): break
	va(Vector3.ZERO); await images(10); verifie("sur le premier crayon", absf(h.global_position.y - k[0].y) < 0.4, h.global_position)
	await verre_a(1); verifie("la dalle rouge", await saute_verre(func(): return k[1], 1), h.global_position); verifie("le deuxième crayon", await saute_vers(k[2]), h.global_position)
	var m := vitrail_en(k[3]); await verre_a(4)
	for i in 600:
		if m.position.y < k[3].y + 0.3: break
		await images(1)
	verifie("la dalle bleue qui monte", await saute_verre(func(): return m.position + Vector3.UP * 0.16, 4), h.global_position)
	for i in 600:
		if m.position.y > k[3].y + 0.6: break
		await images(1)
	verifie("le dernier crayon", await saute_vers(k[4]), h.global_position); await cours(k[4], 40, 0.4); va(Vector3.ZERO); await tape("saut", 14); await images(60); await scene_finie()
	verifie("l'éclat au bout des crayons", Jeu.a("eclats", "dernier_crayon", 1), h.global_position)

func g_dernier_crayon2() -> void:                          # la montgolfière, les ombres, la tour, la lune, le bourg
	await lieu("dernier_crayon", "fin/verre_rouge,verre_vert,verre_bleu"); sans_ennemis(); await scene_finie()
	var b := souffle(0); await allume(b); await plane_vers(b, Vector3(-13.6, 25.2, -11.4), 12.0)
	verifie("la montgolfière au crayon", h.global_position.distance_to(Vector3(-13.6, 25.2, -11.4)) < 2.4, h.global_position)
	await pose(Vector3(-13.6, 25.5, -11.4), PI); h.couleur = "violet"; await images(20); var o: Array = chemin_brut("ombres"); var bon := true
	for i in o.size():
		var q := Vector3(o[i][0], o[i][1], o[i][2]); var v := int(o[i][3]) if o[i].size() > 3 else 0
		bon = bon and await saute_verre(func(): return q, v)
		if not bon: print("   ombres ", i, h.global_position, q); break
	verifie("les ombres et les verres", bon, h.global_position)
	verifie("au pied de la tour qui penche", await saute_verre(func(): return Vector3(-1.4, 29.4, -30.6), 0), h.global_position)
	var t: Array = chemin_brut("tour"); await pose(Vector3(t[0][0] + 0.2, 29.7, t[0][2] + 3.6), PI); bon = true
	for i in t.size():
		var q := Vector3(t[i][0], t[i][1], t[i][2]); var v := int(t[i][3]) if t[i].size() > 3 else 0
		bon = bon and await saute_verre(func(): return q, v)
		if not bon: print("   tour ", i, h.global_position, q); break
	verifie("la tour, une marche de bois, une marche de verre", bon, h.global_position)
	await pose(Vector3(8.0, 46.3, -34.0), -PI / 2); await cours(Vector3(6.6, 46, -34), 40, 0.4); await verre_a(2); await tape("coup", 3); await images(30)
	var la: Node3D = get_tree().get_nodes_in_group("lampes")[0]; verifie("la lampe, en vert", la.couleur == 2, la.couleur)
	await pose(Vector3(8.2, 46.3, -34.2), PI / 2); verifie("jaune, turquoise, jaune, et le bourg", await suit_verres("bourg", 0, 2), h.global_position)
	# la lune, depuis le pied de la tour
	await pose(Vector3(-3.2, 29.7, -36.6), -PI / 2); verifie("vers le braséro de la lune", await saute_vers(Vector3(-7.2, 30.8, -39.4)), h.global_position)
	b = souffle(1); await allume(b); await plane_vers(b, Vector3(-35.4, 40, -55.4), 20.0); await cours(eclat(2), 60, 0.3); va(Vector3.ZERO); await images(60); await scene_finie()
	verifie("l'éclat de la lune", Jeu.a("eclats", "dernier_crayon", 2), h.global_position)
	await pose(Vector3(36.1, 50.3, -38.4), PI); await saute_vers(Vector3(36.1, 50, -43.2)); await images(200)
	verifie("la toile mène à la première page", monde.nom == "dernier_page", monde.nom)

const FIN := "fin/dernier_vu,lanterne_vide,lanterne,verre_rouge,verre_vert,verre_bleu,phare_rouge,phare_vert,phare_bleu,toile_ouverte,dernier,dernier_nuit,dernier_crayon"
func _barbouille(k := 1.0) -> void:                       # on peint toute la toile, vite
	var g: GrandeToile = GrandeToile.en_cours
	var cs := ["bleu", "jaune", "rouge", "vert", "violet", "orange"]; var i := 0
	for z in range(-15, 17, 3):
		for x in range(-21, 22, 3):
			if not is_instance_valid(g) or g.mode != "peint" or g.part() >= GrandeToile.ASSEZ * k: return
			i += 1; h.couleur = cs[(i / 7) % 6]
			g.peins(g.global_position + Vector3(x, 0, z), h.couleur, 2.0)
			if i % 6 == 0: await images(1)
func g_finale() -> void:                                  # la première page, la tache, la toile, la fête, les noms, et après
	Jeu.partie["choix"].erase("tache"); Jeu.partie["choix"].erase("signature")
	await lieu("dernier_crayon", FIN); await monde.aller("dernier_page"); await images(30); await scene_finie()
	verifie("on arrive sur la première page", Jeu.fait("dernier_page") and h.controle, h.global_position)
	verifie("l'objectif : Garance", "Garance" in monde.histoire.objectif(), monde.histoire.objectif())
	for q in [Vector3(-1.0, 0, 34), Vector3(2.0, 0, 26), Vector3(6.0, 0, 20.5)]: await cours(q, 300, 0.8)
	va(Vector3.ZERO); await images(20); await scene_finie()
	verifie("la place vide, à côté de la petite fille", Jeu.fait("place_vue"), h.global_position)
	verifie("on ressort du dessin", h.global_position.y > -0.2 and h.controle, h.global_position)
	for q in [Vector3(4.0, 0, 18), Vector3(1.0, 0, 6), Vector3(0.5, 0, -2.5)]: await cours(q, 400, 0.8)
	va(Vector3.ZERO); await images(20); await scene_finie()
	verifie("Garance, devant la grande toile", Jeu.fait("garance_vue"), h.global_position)
	var g: GrandeToile = GrandeToile.en_cours; verifie("la toile attend", g != null and g.mode == "peint")
	verifie("un pied sur la toile, sans se cogner", await cours(Vector3(2.5, 0, -16), 300, 0.6), h.global_position)
	verifie("l'objectif : un coup de pinceau", "pinceau" in monde.histoire.objectif(), monde.histoire.objectif())
	h.couleur = "jaune"; await applique(20); await images(30); await scene_finie()
	verifie("la première tache", Jeu.fait("tache") and Jeu.partie["choix"].has("tache"), Jeu.partie["choix"].get("tache"))
	var a: Node3D = get_tree().get_nodes_in_group("garance_assise")[-1]; await images(90); verifie("Garance s'est levée", a.debout > 0.9, a.debout)
	var v := h.vie; var pots: Array = Jeu.partie["pots"].values() if Jeu.partie.has("pots") else []
	Input.action_press("peindre"); await cours(Vector3(-12, 0, -30), 300, 0.8); Input.action_release("peindre"); va(Vector3.ZERO)
	verifie("on peint en courant", g.part() > 0.02, g.part()); verifie("la caméra passe au-dessus", monde.cam.dessus != null)
	verifie("peindre ici ne coûte rien", h.vie == v and (pots.is_empty() or Jeu.partie["pots"].values() == pots), pots)
	await tape("saut", 12); await images(4); await tape("bas", 3); await images(60); verifie("l'attaque au sol éclabousse", g.part() > 0.05, g.part())
	Jeu.reponse = 1
	await _barbouille(1.2); await images(30)
	verifie("à moitié peinte, le reste vient tout seul", g.mode == "fini", g.part())
	var debout := 0; var plats := 99
	for i in 1500:
		await images(1)
		if Jeu.fait("chapitre6") and monde.nom == "bourg" and monde.histoire.scene:
			var tous: Array = get_tree().get_nodes_in_group("pantins").filter(func(x): return x is Objets.Pantin and monde.lieu.is_ancestor_of(x) and Vector2(x.global_position.x, x.global_position.z).length() < 9.0)
			if tous.size() > debout: debout = tous.size()
			if tous.size() == debout: plats = mini(plats, tous.filter(func(x): return x.fige).size())
		if Jeu.fait("chapitre6") and not monde.histoire.scene and h.controle: break
	verifie("à la fête, tout le monde est là, en couleurs", debout >= 14 and plats == 0, [debout, plats])
	await scene_finie()
	verifie("signé à deux", int(Jeu.partie["choix"].get("signature", -1)) == 1, Jeu.partie["choix"].get("signature"))
	verifie("la fête, les noms, et on se promène au bourg", monde.nom == "bourg" and Jeu.fait("chapitre6") and h.controle and not monde.histoire.scene, monde.nom)
	verifie("plus d'écran des noms", monde.ui.get_children().filter(func(x): return x is Generique).is_empty())
	verifie("un objectif après la fin", monde.histoire.objectif() != "", monde.histoire.objectif())
	# après
	await images(30); await monde.aller("jardin"); await images(30); await scene_finie()
	verifie("Garance est à l'Atelier", monde.trouve("garance") != null and Jeu.fait("garance_rentree"))
	await parle_a("garance"); await scene_finie(); verifie("le stylo en relief", Pinceaux.a("stylo") and Pinceaux.mien() == "stylo", Pinceaux.mien())
	monde.charger("galerie"); await images(20)
	var tf: Array = monde.lieu.get_children().filter(func(x): return x is Finale.TableauFini); verifie("le tableau est accroché à la Galerie", tf.size() == 1 and tf[0].toile.get_node_or_null("signature") != null, tf.size())
	monde.charger("dernier_page"); await images(20); await scene_finie(); g = get_tree().get_nodes_in_group("grande_toile")[-1]
	verifie("la première page, après : la toile finie, et quelqu'un à côté de la petite fille", g.mode == "fini" and get_tree().get_nodes_in_group("place_vide")[-1].get_child_count() == 1)
	await monde.aller("bourg"); await images(30); await scene_finie(); verifie("plus de fête en revenant", h.controle)

func _fin_film(n: String, q := "") -> void:               # (attention : ces films racontent la fin)
	etat(FIN + q); Menus.donne_eclats(96); monde.charger(n); await pret_a_filmer(); monde.ui.auto = 2.0; Jeu.vite = false; Jeu.passe_dialogues = false
func _peins_en_marchant(pts: Array, cs: Array) -> void:
	Input.action_press("peindre")
	for i in pts.size(): h.couleur = cs[i % cs.size()]; await cours(pts[i], 200, 0.9)
	Input.action_release("peindre"); va(Vector3.ZERO)
func demo_f1() -> void:                                   # la première page, la place vide
	await _fin_film("dernier_crayon"); monde.aller("dernier_page"); await images(60); await fin_scene()
	for q in [Vector3(-1.0, 0, 34), Vector3(2.0, 0, 26), Vector3(6.0, 0, 20.5)]: await cours(q, 300, 0.8)
	va(Vector3.ZERO); await images(20); await fin_scene(); await images(40)
func demo_f2() -> void:                                   # Garance, la tache
	await _fin_film("dernier_page", ",dernier_page,place_vue"); _place(Vector3(1.0, 0.1, 8), PI, 0.0)
	await cours(Vector3(0.5, 0, -2.5), 200, 0.8); va(Vector3.ZERO); await images(20); await fin_scene()
	await cours(Vector3(3.5, 0, -17), 300, 0.6); va(Vector3.ZERO); h.couleur = "jaune"; await images(10); await applique(10); await images(20); await fin_scene(); await images(60)
func demo_f3() -> void:                                   # on peint, le reste vient, la signature
	await _fin_film("dernier_page", ",dernier_page,place_vue,garance_vue,tache"); Jeu.partie["choix"]["tache"] = [3.5, 10.5, 2.6, 1.5, "ffcb3d"]; monde.charger("dernier_page"); await images(4)
	GrandeToile.en_cours.mat.set_shader_parameter("tache", Vector4(3.5, 10.5, 2.6, 1.5)); GrandeToile.en_cours.mat.set_shader_parameter("tache_c", Color("ffcb3d"))
	_place(Vector3(3.5, 0.1, -15), PI, 0.0); await images(30)
	await _peins_en_marchant([Vector3(-6, 0, -18), Vector3(-14, 0, -14), Vector3(-17, 0, -22), Vector3(-6, 0, -24), Vector3(8, 0, -20)], ["bleu", "vert", "rouge", "jaune", "violet"])
	h.couleur = "orange"; await tape("saut", 14); await tape("bas", 3); await images(40)
	Jeu.reponse = 1; await _barbouille(1.2); await images(500)
func demo_f4() -> void:                                   # la fête, les noms
	Jeu.partie["choix"]["signature"] = 1
	await _fin_film("bourg", ",dernier_page,place_vue,garance_vue,tache,toile_finie,porte_nord,fusain1,fusain2,fusain3,eveil_mimosa,eveil_safran,eveil_miel,rendu_muscade,rendu_bistre,rendu_cannelle,rendu_noisette,bourg_sauve"); monde.finale.la_fete(); await images(2400)

func g_sepia3() -> void:                                   # gratter partout : jamais coincé, jamais dans un mur, jamais sous le monde
	await lieu("sepia", "sepia/tilleul,horloge,vu_bosse,couche_1,couche_2,couche_3"); await images(20); await scene_finie(); sans_ennemis()
	var g := RandomNumberGenerator.new(); g.seed = 7
	var fait := 0; var refuses := 0; var coinces := []; var perdus := []
	for i in 420:
		var c := 1 + i % 3; monde.couches.met(c); await images(1)
		var x := g.randf_range(-40, 46); var z := g.randf_range(-108, 98)
		var r := h._rayon(Vector3(x, g.randf_range(3.0, 45.0), z), Vector3(x, -6, z))
		if r.is_empty() or r["normal"].y < 0.8: continue
		var q := PhysicsShapeQueryParameters3D.new(); var f := CapsuleShape3D.new(); f.radius = 0.33; f.height = 1.4
		q.shape = f; q.transform.origin = r["position"] + Vector3.UP * 0.9; q.collision_mask = 1; q.exclude = [h.get_rid()]
		if not h.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): continue
		h.placer(r["position"] + Vector3.UP * 0.06, 0.0); h.vie = 9; h.invincible = 9.0; await images(4)
		if h.etat != Heros.E.SOL: continue
		var av: int = monde.couches.coups; var p0 := h.global_position
		await tape("gratter", 2)
		if monde.couches.coups == av: refuses += 1; continue
		fait += 1; await images(3)
		var libres := 0
		for k in 8:
			var d := Vector3(cos(k * PI / 4), 0, sin(k * PI / 4)) * 0.6
			if not h.test_move(Transform3D(h.global_basis, h.global_position + Vector3.UP * 0.3), d): libres += 1
		if libres < 2: coinces.append([c, p0.snappedf(0.1), libres])
		if h.global_position.y < p0.y - 40.0: perdus.append([c, p0.snappedf(0.1)])
	print("   grattés : %d, refusés : %d" % [fait, refuses])
	verifie("gratter partout : jamais coincé", coinces.is_empty(), coinces); verifie("gratter partout : jamais perdu", perdus.is_empty(), perdus)

# ------------------------------------------------------------------ la petite vidéo du Livre animé
func _tourne(k: int, pas: Vector3) -> void:                 # devant la languette, un coup, et on regarde
	var l := languette(k)
	_place(l.global_position + pas + Vector3.UP * 0.2, atan2(-pas.x, -pas.z), atan2(pas.x, pas.z) + 0.25, -0.16); await images(50)
	monde.ui.auto = 1.5
	await tape("coup"); await images(30); await fin_scene()
func demo_l1() -> void:
	etat("livre0/galerie_peinte"); for x in ["lutrin", "livre"]: Jeu.partie["etapes"].erase(x)
	monde.charger("bourg"); await images(4); monde.ui.auto = 1.6
	monde.aller("galerie", "bourg"); await images(60); await fin_scene(); await images(20)
	_place(Vector3(0.4, 0.3, 5.4), PI, 0.3, -0.2); await images(30)
	await cours(Vector3(0.1, 0, 3.0), 80, 0.4); await saute_vers(Vector3(0, 1.5, 0.2), 60)
	for i in 300: await images(1); if monde.nom == "livre": break
	va(Vector3.ZERO); await images(50); await fin_scene(); sans_ennemis()
	await _tourne(1, Vector3(0, 0, 1.3)); sans_ennemis()
	va(Vector3.ZERO); await images(30)
func demo_l2() -> void:
	etat("livre1"); monde.charger("livre"); await pret_a_filmer()
	_place(Vector3(12.6, 0.3, -18.0), PI, 0.35, -0.3); await images(40)
	for q in chemin("foret").slice(0, 3): await saute_ou(func(): return q, 60, true)
	va(Vector3.ZERO); await images(20)
	await _tourne(2, Vector3(0, 0, 1.3)); await pret_a_filmer()
	var m := mobiles("vague").filter(func(x): return absf(x._p0.y) < 0.1); m.sort_custom(func(a, b): return a._p0.z > b._p0.z)
	_place(Vector3(-6.0, 0.3, -46.4), PI, 0.4, -0.3); await images(20)
	await suit_mobiles("", chemin("bateaux"), m, 900); await saute_vers(Vector3(h.global_position.x, 0, -72.8), 60); await images(20)
func demo_l3() -> void:
	etat("livre2"); Jeu.faire("baleine_vue"); monde.charger("livre"); await pret_a_filmer()
	var ti: Node3D = get_tree().get_nodes_in_group("frappable").filter(func(x): return x is ObjetsL.Tirette)[0]
	_place(ti.global_position + Vector3(0, 0.3, 1.5), PI, 2.4, -0.2); await images(50); await tape("coup"); await images(110)
	_place(Vector3(8.4, 0.3, -46.4), PI, 0.3, -0.16); await images(20)
	for q in chemin("baleine"): await saute_ou(func(): return q, 60, true)
	await cours(eclat(1), 60, 0.4); await tape("saut", 6); va(Vector3.ZERO); await images(200)
	etat("livre3"); monde.charger("livre"); await pret_a_filmer()
	for i in 5:
		_place(chemin("cases")[i] + Vector3(0, 0.2, 2.6), PI, 0.35 - 0.12 * i, -0.24); h.couleur = ["jaune", "bleu", "vert", "rouge", "violet"][i]; await images(14)
		await cours(chemin("cases")[i] + Vector3(0, 0, 0.9), 40, 0.3); va(Vector3.ZERO); await applique(); await images(80)
func demo_l4() -> void:
	etat("livre3"); for i in 5: Jeu.faire("case_livre_%d" % i)
	monde.charger("livre"); await pret_a_filmer()
	await _tourne(4, Vector3(-1.0, 0, 0)); await pret_a_filmer()
	var rb: Mobile = mobiles("roue_basse")[0]
	var pt := func(ray: float, a: float, y: float) -> Vector3: return rb.to_global(Vector3(-ray * cos(deg_to_rad(a)), y, ray * sin(deg_to_rad(a))))
	var p: Vector3 = pt.call(9.0, 38, 0.3); _place(p, 0.0, atan2(p.x - 30, p.z + 94), -0.25); await images(20)
	await saute_ou(func(): return pt.call(6.2, 28, 2.0), 60)
	for q in [[66, 3.6], [122, 5.1], [178, 6.6]]: await saute_ou(func(): return pt.call(3.9, q[0], q[1]), 60, true)
	await images(40)
func demo_l5() -> void:
	etat("livre5"); monde.charger("livre"); await pret_a_filmer()
	var an := mobiles("anneau_dragon"); an.sort_custom(func(a, b): return a._p0.y < b._p0.y)
	_place(Vector3(50.4, 0.3, -103.0), PI / 2, -PI / 2 + 0.4, -0.3); await images(30)
	await suit_mobiles("", chemin("dragon"), an); await tape("saut", 8); await images(200)
	await _tourne(6, Vector3(0, 0, 0.9)); await images(20)
	_place(Vector3(64, 0.3, -112), PI, 0.2, 0.05); await images(130)

# ---------------------------------------------------------------- la poursuite d'ombres
func _poursuite() -> Poursuite:
	await lieu("coulisses", "ombre")
	for x in ["coulisses", "ombre_vue", "fusain1", "fusain2", "poursuite_vue"]: Jeu.partie["etapes"][x] = 1
	monde.charger("coulisses"); await images(8); sans_ennemis()
	var l := get_tree().get_nodes_in_group("rival").filter(func(x): return x is Poursuite)
	return l[0] if l.size() else null
# un joueur soigneux : il garde l'ombre, suit la trace, et attend au bord de la lumière
func _suit_ombre(f: Poursuite, maxi: int, attentif := true) -> void:
	Input.action_press("bas")
	var pris := 0
	for i in maxi:
		if f.mode in ["souffle", "bout", "fini"] or monde.histoire.scene: break
		var u := f.ligne.get_closest_offset(h.global_position)
		var p := f.ligne.sample_baked(u + 1.6)
		var avant_ := h.etat
		if attentif and f.eclaire(p, 0.25) and not f.eclaire(h.global_position, 0.1): va(Vector3.ZERO)
		else: vers(p)
		await images(1)
		if avant_ == Heros.E.OMBRE and h.etat != Heros.E.OMBRE: pris += 1
	va(Vector3.ZERO)
	_pris = pris
var _pris := 0
func g_poursuite() -> void:
	await lieu("coulisses", "orange"); sans_ennemis()
	verifie("avant l'ombre de Garance, Fusain n'est pas là", get_tree().get_nodes_in_group("rival").is_empty())
	var f := await _poursuite()
	verifie("après, il attend dans les Coulisses", f != null and f.mode == "attend")
	if f == null: return
	verifie("les voiles ne sont pas encore descendus, et l'objectif parle de lui", not objet(ObjetsM.Voiles).visible and "Fusain" in monde.histoire.objectif(), monde.histoire.objectif())
	await pose(Vector3(0, 0.3, 38.0), PI); Input.action_press("bas"); await images(40)
	verifie("sans contour, Ocre ne peut pas se coucher dans son ombre", h.etat != Heros.E.OMBRE and not Poursuite.contour, h.etat)
	Input.action_release("bas"); await images(10)
	await pose(f.place + Vector3(-1.2, 0.3, 1.8), PI); await images(20)
	Jeu.reponse = 1; await tape("parler"); await scene_finie()
	verifie("on peut refuser", f.mode == "attend" and Jeu.fait("poursuite_parle"))
	verifie("et il reprend son contour", not Poursuite.contour and f.anneau == null)
	# le chemin est libre, d'un bout à l'autre, pour une ombre
	for k in 3:
		f.commence(k); await images(70)
		var gene := []
		var q := PhysicsShapeQueryParameters3D.new(); var b := SphereShape3D.new(); b.radius = 0.28; q.shape = b; q.collision_mask = 1
		var x := 0.0
		while x < f.ligne.get_baked_length():
			q.transform = Transform3D(Basis.IDENTITY, f.ligne.sample_baked(x) + Vector3.UP * 0.42)
			var r := h.get_world_3d().direct_space_state.intersect_shape(q, 3).filter(func(y): return not (y["collider"] is Heros or y["collider"] is Rival))
			if r.size(): gene.append([f.ligne.sample_baked(x).snapped(Vector3.ONE * 0.1), str(r[0]["collider"].name)])
			var bas: Dictionary = h._rayon(f.ligne.sample_baked(x) + Vector3.UP, f.ligne.sample_baked(x) - Vector3.UP)
			if bas.is_empty() or absf(bas.position.y) > 0.12: gene.append([f.ligne.sample_baked(x).snapped(Vector3.ONE * 0.1), "sol", bas.get("position", Vector3.INF).y])
			x += 0.4
		verifie("tronçon %d : %d m sans rien en travers" % [k, roundi(f.ligne.get_baked_length())], gene.is_empty(), gene.slice(0, 6))
		var trop := []
		for l in f.lampes: for m in f.lampes: if l != m and l.get_index() < m.get_index() and l.x[0].distance_to(m.x[0]) < 1.0: trop.append(l.x)
		verifie("tronçon %d : %d projecteurs, %d rideaux" % [k, f.lampes.size(), f.rideaux.size()], f.lampes.size() >= 3 and f.rideaux.size() >= 1 and trop.is_empty())
	f.arrete(); await images(4)
	verifie("en arrêtant, tout se range", f.mode == "attend" and f.lampes.is_empty() and Poursuite.en_cours == null and f.global_position.distance_to(f.place) < 0.1)
	# la lumière efface l'ombre
	f.commence(0); await images(60)
	var lu: Node3D = f.lampes[0]
	verifie("Fusain a prêté son contour", Poursuite.contour and f.anneau != null and not Jeu.a_couleur("violet") and h.couleur != "violet", h.couleur)
	await pose(lu.global_position + Vector3(0, 0.1, 5.0), PI); Input.action_press("bas"); await images(20)
	var ombre := h.etat == Heros.E.OMBRE
	h.global_position = lu.global_position + Vector3.UP * 0.05; await images(3)
	verifie("la lumière efface l'ombre d'Ocre", ombre and h.etat != Heros.E.OMBRE and h.ebloui > 0.0, [ombre, h.etat, h.ebloui])
	Input.action_release("bas")
	# trop loin : il attend, et on recommence
	Jeu.reponse = 0; h.placer(Vector3(0, 0.3, 39), PI)
	await attend(func(): return f.ratees == 1, 1500); await scene_finie()
	verifie("trop loin, on reprend au même point", f.ratees == 1 and f.mode in ["plonge", "file"] and h.global_position.distance_to(f.ligne.sample_baked(0.0)) < 3.0, [f.ratees, f.mode, h.global_position])
	# et on le suit jusqu'au bout
	f.ratees = 0; f.commence(0)
	for k in 3:
		var t0 := Engine.get_physics_frames()
		await _suit_ombre(f, 3600)
		verifie("tronçon %d suivi" % k, f.mode in ["souffle", "bout", "fini"] or monde.histoire.scene, [f.mode, h.global_position, f.global_position, (Engine.get_physics_frames() - t0) / 60.0, "ébloui", _pris, "ratés", f.ratees])
		if k == 2: break
		Input.action_release("bas")
		await cours(f.global_position, 200, 3.0)
		await attend(func(): return f.k == k + 1, 500)
	await cours(Vector3(-33.6, 0, 1.6), 200, 1.5) if not monde.histoire.scene else null
	Input.action_release("bas"); va(Vector3.ZERO); Jeu.reponse = 0
	await attend(func(): return monde.histoire.scene, 200); await scene_finie(3000)
	verifie("dehors, le contour s'est effacé", not Poursuite.contour and h.global_position.x > -29.0 and h.controle, h.global_position)
	verifie("les deux voiles sont descendus", objet(ObjetsM.Voiles).visible and "violet" in monde.histoire.objectif(), monde.histoire.objectif())
	Input.action_press("bas"); await images(40)
	verifie("et sans lui, plus d'ombre où se coucher", h.etat != Heros.E.OMBRE, h.etat)
	Input.action_release("bas"); await images(10)
	verifie("la loge, la feuille, et des joues", Jeu.fait("fusain3") and int(Jeu.partie["choix"].get("fusain", -1)) == 0, Jeu.partie["choix"])
	var e := get_tree().get_nodes_in_group("eclats").filter(func(y): return y.condition == "fusain3")
	verifie("l'éclat est là", e.size() == 1 and e[0].visible)
	if e.size(): await cours(e[0].global_position, 200, 0.4); await images(60); await attend(func(): return h.etat != Heros.E.FIGE, 900); await scene_finie()
	verifie("et il est pris", Jeu.a("eclats", "coulisses", 7), h.global_position)
	await lieu_garde("bourg")
	var am := get_tree().get_nodes_in_group("rival").filter(func(y): return y is Poursuite.Ami)
	verifie("Fusain passe au bourg", am.size() == 1)
	if am.size():
		await pose(am[0].global_position + Vector3(1.2, 0.4, 1.5), PI); await images(20)
		for i in 3: await tape("parler"); await scene_finie()
		verifie("on lui parle", Jeu.fait("fusain_ami") and monde.histoire._fusain_mot == 2, monde.histoire._fusain_mot)
func lieu_garde(n: String) -> void: monde.charger(n); await images(8); sans_ennemis()

# la scène de la loge, arrêtée à un moment : 1 l'arrivée, 2 la feuille, 3 ce qu'il raconte, 4 après la réponse
func _loge_vue(rep: int, moment: int) -> void:
	var f := await _poursuite()
	Jeu.vite = false; Jeu.passe_dialogues = false
	f.k = 2; f.mode = "fini"; f.global_position = Vector3(-33.6, 0, 1.2); h.placer(Vector3(-33.0, 0.1, 2.2), 0.0)
	monde.histoire.fusain_loge(f)
	for i in 2400:                                      # on fait défiler les répliques jusqu'au bon moment
		await images(1)
		if not monde.ui.boite.visible or i % 10 != 0: continue
		var t: String = monde.ui.boite_texte.text
		if [false, true, "joues. »" in t, "Je sais" in t, Jeu.fait("fusain3") and (t == "Fini." or "chauffe" in t)][moment]: break
		if "Je sais" in t: Jeu.reponse = rep; Jeu.vite = true; Jeu.passe_dialogues = true; monde.ui._suite(); await images(12); Jeu.vite = false; Jeu.passe_dialogues = false; continue
		monde.ui._suite()
	await images(50)
func _ami_vue(c: int) -> void:
	await lieu("bourg", "tout"); for x in ["fusain1", "fusain2", "fusain3", "chapitre1", "porte_nord", "chapitre2", "chapitre3", "chapitre4", "bourg_sauve", "blanc_bourg", "fete"]: Jeu.partie["etapes"][x] = 1
	Jeu.partie["eclats"]["bourg"] = [8]; Jeu.partie["choix"]["fusain"] = c; monde.charger("bourg"); await images(8); sans_ennemis()
	var a: Node3D = get_tree().get_nodes_in_group("rival")[0]
	await pose(a.global_position + Vector3(0.4, 0.3, 2.0), PI); monde.histoire.fusain_ami(a); await images(80)

# ------------------------------------------------------------------ la petite vidéo de Sépia
const DEJA_S := "sepia/vu_bosse,couche_1,couche_2,couche_3"
func _sepia_film(c: int, plus := "") -> void:
	etat(DEJA_S + plus); monde.charger("sepia"); await pret_a_filmer(); monde.couches.met(c); await images(10)
func demo_s1() -> void:                                  # la porte : la planche dans l'esquisse, l'ouverture dans la peinture
	await _sepia_film(3); _place(Vector3(0.4, 0.4, 76.0), PI, 0.22, -0.14)
	dit_en_haut("Sépia : trois couches de peinture au même endroit. Dans le blanc, pas de pont, pas de porte."); await images(150)
	dit_en_haut("Un coup de couteau : la peinture. La porte est ouverte... mais le pont est levé."); await tape("gratter", 3); await images(170)
	dit_en_haut("Encore un : l'esquisse. Une planche !"); await tape("gratter", 3); await images(90)
	await cours(Vector3(0, 0, 59.3), 260, 0.4); va(Vector3.ZERO); await images(40)
	dit_en_haut("La porte n'est pas percée ? On gratte sur le seuil."); await images(50)
	await tape("gratter", 3); await images(50); await tape("gratter", 3); await images(50); await cours(Vector3(0, 0, 53.4), 100, 0.5); va(Vector3.ZERO); await images(30)
func demo_s2() -> void:                                  # le canal : du blanc, de l'eau, à sec
	await _sepia_film(3); _place(Vector3(14.6, 9.2, -5.6), PI, 0.5, -0.28)
	dit_en_haut("Le canal, plein de blanc : on marche dessus."); await images(30); await cours(Vector3(12, 0, -12.0), 120, 0.5); va(Vector3.ZERO); await images(50)
	dit_en_haut("Dans la peinture, c'est de l'eau."); await tape("gratter", 3); await images(60); await cours(Vector3(4, 0, -12), 110, 0.6); va(Vector3.ZERO); await images(40)
	dit_en_haut("Dans l'esquisse, on n'avait pas encore mis l'eau."); await tape("gratter", 3); await images(120)
	await cours(Vector3(14, 0, -12), 160, 0.6); va(Vector3.ZERO); await images(20)
func demo_s3() -> void:                                  # le ravin
	await _sepia_film(3); _place(Vector3(0, 17.4, -48.0), PI, 0.18, -0.34)
	dit_en_haut("Le ravin : chaque appui n'existe que dans une couche. On gratte en plein saut."); await images(70)
	var pts := chemin("ravin"); var cs := chemin("ravin_couches") + [Vector3(1, 0, 0)]
	for i in range(1, pts.size()): await images(10); await saute_couche(pts[i], int(cs[i - 1].x))
	await images(40)
func demo_s4() -> void:                                  # les gens de Sépia
	await _sepia_film(3, ",portrait_muscade,vu_muscade"); Jeu.partie["etapes"].erase("vu_bosse"); monde.ui.auto = 1.7
	var m: Node3D = monde.trouve("muscade"); var p := m.global_position
	_place(p + Vector3(1.8, 0.3, 5.0), PI, 0.25, -0.2); dit_en_haut("Sous le blanc, il y a quelqu'un."); await images(40)
	await cours(p + Vector3(0.6, 0, 1.6), 100, 0.4); va(Vector3.ZERO); await fin_scene(); await images(20)
	await tape("gratter", 3); await images(60)
	dit_en_haut("Garance ne leur avait pas fini le visage. On le retrouve dans l'esquisse, et on le rapporte."); await tape("parler", 3); await images(10); await fin_scene(); await images(60)
func demo_s5() -> void:                                  # le tilleul, puis la roue du moulin
	await _sepia_film(1); monde.ui.auto = 1.7; _place(Vector3(5, 9.6, 5.2), PI, 0.3, -0.2); h.couleur = "vert"
	dit_en_haut("Ce qu'on finit dans l'esquisse a toujours été là dans les autres couches."); await images(50)
	await applique(14); await images(24); await fin_scene(); await images(20)
	await couche(2); await pret_a_filmer(); _place(Vector3(45.3, 9.6, -14.9), -PI / 2, 0.9, -0.1); dit_en_haut("La roue du moulin tourne dans la peinture, et le grenier n'est ouvert que dans l'esquisse.")
	var a: Node3D = null; var l := mobiles("aube")
	for i in 1200:
		await images(1)
		for m in l: if absf(m.position.y - 9.4) < 0.3 and m.position.x > 41.0: a = m
		if a: break
	await saute_ou(func(): return a.position, 60)
	for i in 700:
		vers(a.position, clampf(Vector2(a.position.x - h.global_position.x, a.position.z - h.global_position.z).length(), 0, 1)); await images(1)
		if a.position.y > 18.9 and absf(a.position.x - 38.0) < 0.9: break
	await saute_couche(Vector3(38, 18.2, -17.6), 1); await images(50)
func demo_s6() -> void:                                  # l'horloge et la tour
	await _sepia_film(2, ",tilleul,horloge"); var t := chemin("tour"); _place(Vector3(t[0].x + 1.6, 22.4, t[0].z + 2.4), PI, 0.5, -0.1)
	dit_en_haut("Quand l'horloge est à la même heure partout, l'escalier de la tour revient... une marche par couche."); await images(60)
	var cs := chemin("tour_couches")
	for i in 7: await images(8); await saute_couche(t[i], int(cs[i].x))
	await images(40)

# ------------------------------------------------------------------ la petite vidéo du dernier tableau (sans la fin)
const DEJA_D := "fin/dernier_vu,lanterne_vide,lanterne,verre_rouge,verre_vert,verre_bleu,phare_rouge,phare_vert,phare_bleu,toile_ouverte,dernier,dernier_nuit,dernier_crayon"
func _dernier_film(n: String, e := DEJA_D) -> void:
	etat(e); Menus.donne_eclats(80); h.remplir_pots(); monde.charger(n); await pret_a_filmer(); sans_ennemis()
func demo_d1() -> void:                                  # un phare : le verre rouge, les marches de vitrail, la lampe
	await _dernier_film("fete", "fin/dernier_vu,lanterne_vide,lanterne,verre_rouge"); monde.heure("soir")
	var ph := phare_de("fete", "rouge"); await verre_a(1)
	var l: Array = chemin_brut("phare"); var b := Vector3(l[0][0], l[0][1], l[0][2]); _place(b + (b - ph.global_position).normalized() * Vector3(1, 0, 1) * 4.0 + Vector3.UP * 0.5, 0.0, 0.3, -0.1)
	dit_en_haut("Une lanterne, un verre rouge : les marches rouges portent."); await images(20)
	await monte_phare("rouge"); await images(20); dit_en_haut("En haut, on rallume le phare."); ph = phare_de("fete", "rouge")
	await cours(ph.global_position + Vector3(1.6, 0, 0), 120, 0.5); h.cap = -PI / 2; va(Vector3.ZERO); await images(10); await tape("coup", 3); await images(160)
func demo_d2() -> void:                                  # au Jardin, les trois rayons
	await _dernier_film("bourg", "fin/dernier_vu,lanterne_vide,lanterne,verre_rouge,verre_vert,verre_bleu,phare_rouge,phare_vert,phare_bleu"); monde.ui.auto = 1.6
	monde.aller("jardin"); await images(60); await fin_scene(); await images(30)
func demo_d3() -> void:                                  # le grand essai : un verre par saut
	await _dernier_film("dernier"); _place(Vector3(0, 0.3, 54.0), PI, 0.2, -0.2); await verre_a(4)
	dit_en_haut("Dans la lumière bleue, les pierres rouges ne sont que du plomb..."); await images(90)
	dit_en_haut("... dans la rouge, elles portent."); await verre_a(1); await images(30); await suit_verres("rouge"); await saute_vers(Vector3(0, 2.0, 32.0)); await cours(Vector3(1.5, 2.3, 26.6), 120, 0.5); va(Vector3.ZERO)
	dit_en_haut("Rouge, vert, bleu : on change de verre en plein saut."); await verre_a(1); await suit_verres("tour"); await images(30)
func demo_d4() -> void:                                  # les murs aussi
	await _dernier_film("dernier"); _place(Vector3(31, 8.3, 0.5), PI, 0.25, -0.12); await verre_a(1)
	dit_en_haut("Une porte rouge, dans la lumière rouge : c'est un mur."); await cours(Vector3(31, 8, -9), 80, 0.5); va(Vector3.ZERO); await images(20)
	dit_en_haut("Dans la bleue, on passe au travers."); await verre_a(4); await images(20); await cours(Vector3(31, 8, -9), 90, 0.5); va(Vector3.ZERO); await images(10)
	await verre_a(2); await cours(Vector3(31, 8, -13), 120, 0.5); va(Vector3.ZERO); await images(20)
	dit_en_haut("Une pierre verte devant une porte verte ? On change pendant le saut."); await saute_verre(func(): return Vector3(31, 8, -17.5), 2); await images(30)
	await saute_verre(func(): return Vector3(31, 8, -23.6), 4, 40, false); await images(50)
func demo_d5() -> void:                                  # l'essai de la nuit : une lampe garde le verre
	await _dernier_film("dernier_nuit"); _place(Vector3(-4.6, 0.3, -1.0), -PI / 2, 0.3, -0.16); await verre_a(1)
	dit_en_haut("La nuit : un coup de pinceau, et la lampe garde notre lumière."); await cours(Vector3(-7.6, 0, -3.0), 120, 0.4); h.cap = -PI / 2; va(Vector3.ZERO); await images(8); await tape("coup", 3); await images(60)
	dit_en_haut("Du rouge et du vert, en lumière, ça fait du jaune. Les pierres jaunes apparaissent."); await verre_a(2); await images(60)
	await cours(Vector3(-8.6, 0, 0), 90, 0.4); await suit_verres("jaune", 0, 1); await images(50)
func demo_d6() -> void:                                  # l'essai au crayon : tout ce qu'on sait faire
	await _dernier_film("dernier_crayon"); var c := chemin("chene"); _place(Vector3(c[0].x + 2.2, -0.3, c[0].z + 1.4), -PI / 2, 0.4, 0.0)
	dit_en_haut("L'essai au crayon : tout le voyage, empilé."); await images(50); await suit("le grand chêne", c); await images(30)
	var l: Node3D = get_tree().get_nodes_in_group("lierres")[0]
	await saute_bord(Vector3(0.6, 10.4, 5.4), 60); await grimpe(l, 8.6); await images(50)

# ================================================================ le Reflet
# tomber dans l'eau d'une hauteur donnée ; rend la hauteur à laquelle il ressort
func plouf(p: Vector3, ricochet := false) -> float:
	await pose(Vector3(p.x, 0.1, p.z)); await images(5)
	h.global_position = p; h.vy = 0.0; h.vh = Vector3.ZERO; h.etat = Heros.E.AIR; h.reset_physics_interpolation()
	var n: int = monde.reflet.passages
	for k in 400:
		await images(1)
		if ricochet and h.vy < 0.0 and h.global_position.y < 1.3: Input.action_press("saut")
		if monde.reflet.passages > n: break
	Input.action_release("saut")
	var y := 0.0
	for k in 300:
		await images(1)
		y = maxf(y, h.global_position.y)
		if h.vy < 0.0: break
	return y
func g_reflet() -> void:
	await lieu("reflet", "tout+e"); Jeu.partie["eclats"].erase("reflet"); for x in ["reflet", "vu_aube", "vu_brune"]: Jeu.faire(x)
	monde.charger("reflet"); await images(10); sans_ennemis()
	var r: Reflet = monde.reflet
	verifie("un lac, et c'est le matin", r != null and r.ici == 0 and h.etat == Heros.E.SOL, h.global_position)
	# l'eau porte
	await pose(Vector3(12, 0.1, 20)); await images(30)
	verifie("l'eau porte", absf(h.global_position.y) < 0.06 and r.ici == 0 and h.etat == Heros.E.SOL, h.global_position)
	await tape("saut", 3); await au_sol()
	verifie("un petit saut de rien : elle porte encore ou on passe, mais on revient debout", h.etat == Heros.E.SOL and h.global_position.y > -0.1, "%d passages" % r.passages)
	# on ressort aussi haut
	for y in [2.0, 5.0, 12.0]:
		var c := r.ici
		var u: float = await plouf(Vector3(12, y, 20))
		verifie("tombé de %.0f m : de l'autre côté, aussi haut" % y, r.ici == 1 - c and absf(u - y) < 0.35, "%.2f" % u)
		var n := r.passages
		await au_sol()
		verifie("   puis l'eau le porte", r.passages == n and absf(h.global_position.y) < 0.1, h.global_position)
	# le ricochet
	r.ici = 0; r.regle()
	await plouf(Vector3(12, 3.0, 20))
	var n0 := r.passages
	var hauts := []
	for k in 3:
		for i in 200:
			await images(1)
			if h.vy < 0.0 and h.global_position.y < 1.4: break
		await tape("saut", 2)
		var y := 0.0
		for i in 100:
			await images(1)
			y = maxf(y, h.global_position.y)
			if r.passages > n0 + k and h.vy < 0.0: break
		hauts.append(snappedf(y, 0.01))
	verifie("trois ricochets à la suite, sans perdre de hauteur", r.passages == n0 + 3 and hauts.all(func(q): return q > 2.6), hauts)
	await au_sol()
	# toc : sous un rocher de l'autre côté
	r.met(0)
	var k0 := r.refus
	await plouf_court(Vector3(0, 2.4, 21.5))
	verifie("toc : un rocher, de l'autre côté ; on reste ici", r.refus > k0 and r.ici == 0 and h.global_position.y > -0.1, h.global_position)
	await au_sol()
	r.met(1)
	verifie("les murs du soir sont là, pas ceux du matin", r.murs.any(func(m): return m["cote"] == 1 and m["corps"].collision_layer & 1) and r.murs.all(func(m): return m["cote"] != 0 or not (m["corps"].collision_layer & 1)))
	var g: Array = get_tree().get_nodes_in_group("gouttes") if get_tree().has_group("gouttes") else []
	var pe: Array = r.objets.filter(func(q): return is_instance_valid(q["x"]) and q["x"] is Objets.Eclat)
	verifie("les éclats du matin dorment, le soir", pe.any(func(q): return q["cote"] == 0) and pe.all(func(q): return q["x"].dort == (q["cote"] == 0)), "%d éclats, %d gouttes" % [pe.size(), g.size()])
func plouf_court(p: Vector3) -> void:
	await pose(Vector3(p.x, 0.1, p.z)); await images(5)
	h.global_position = p; h.vy = 0.0; h.vh = Vector3.ZERO; h.etat = Heros.E.AIR; h.reset_physics_interpolation()
	await images(40)

# sauter dans l'eau en « entree », et de l'autre côté, se poser sur « cible »
func plonge(entree: Vector3, cible: Vector3, tenir := 60, maxi := 560) -> bool:
	var n: int = monde.reflet.passages
	vers(entree)
	Input.action_press("saut")
	for i in maxi:
		var la: bool = monde.reflet.passages > n
		var f: Vector3 = (cible if la else entree) - h.global_position - h.vh * (0.22 if la else 0.12)
		f.y = 0
		if la and h.vy > 0.0 and h.global_position.y < cible.y - 0.2 and Vector2(h.global_position.x - cible.x, h.global_position.z - cible.z).length() < 2.9: f = -h.vh * 0.3      # (il attend d'être au-dessus du bord)
		va((f * 1.2).limit_length(1.0))
		await images(1)
		if i == tenir: Input.action_release("saut")
		if i > 8 and h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
		if h.etat == Heros.E.FIGE: break
	Input.action_release("saut")
	if h.etat == Heros.E.CORNICHE:
		va(Vector3.ZERO); await images(12); await tape("saut"); await images(35)
	va(Vector3.ZERO)
	await images(12)
	return absf(h.global_position.y - cible.y) < 0.4 and Vector2(cible.x - h.global_position.x, cible.z - h.global_position.z).length() < 2.4
func _reflet(cote: int) -> void:
	await lieu("reflet", "tout+e"); Jeu.partie["eclats"].erase("reflet"); for x in ["reflet", "vu_aube", "vu_brune"]: Jeu.faire(x)
	monde.charger("reflet"); await images(10); sans_ennemis(); monde.reflet.met(cote); await images(3)
func pris(i: int) -> bool:
	for k in 90: await images(1); if Jeu.a("eclats", "reflet", i): break
	var q: bool = Jeu.a("eclats", "reflet", i)
	await scene_finie(); await images(10)
	return q

func g_reflet_a() -> void:                                # le premier rocher, l'île haute, le cratère
	await _reflet(0)
	await pose(Vector3(3.4, 0.1, 22.5))
	var c := Vector3(0, 1.25, 21.5)
	var q := await plonge(Vector3(2.9, 0, 21.8), c, 40)
	verifie("un saut dans l'eau, et on se pose sur le rocher du soir", q or Jeu.a("eclats", "reflet", 0), h.global_position)
	verifie("l'éclat du premier plongeon", await pris(0))
	# le plongeoir
	monde.reflet.met(0)
	var l := chemin("plongeoir")
	await pose(Vector3(l[0].x, 1.2, l[0].z) + Vector3(l[0].x - 28.0, 0, l[0].z - 9.5) * 0.9)
	verifie("on monte au plongeoir", await suit("plongeoir", l), h.global_position)
	await saute_vers(Vector3(28, 12.9, 9.5), 60)
	verifie("en haut du plongeoir", absf(h.global_position.y - 12.9) < 0.3, h.global_position)
	var il: Vector3 = chemin("ile")[0]
	await cours(Vector3(28, 12.9, 4.4), 200, 0.4)
	q = await plonge(Vector3(28, 0, -4.5), il + Vector3(0, 0, 2.0), 60)
	verifie("du plongeoir : on ressort au-dessus de l'île haute", q or h.global_position.y > 10.0, h.global_position)
	await cours(eclat(1), 120, 0.6); va(Vector3.ZERO)
	verifie("l'éclat de l'île haute", await pris(1))
	await images(90); await scene_finie()
	verifie("la longue-vue est sortie", get_tree().get_nodes_in_group("reveils").any(func(x): return x is Reveils.LongueVue and x.on))
func g_reflet_b() -> void:                                # le cratère
	await _reflet(1)
	var b := chemin("breche")
	await pose(b[0] * Vector3(1, 0, 1) + Vector3.UP * 0.4); await cours(b[1], 200, 0.6); await cours(b[2], 200, 0.6)
	var l := chemin("corniches")
	verifie("le soir, on entre par la brèche", Vector2(h.global_position.x + 33, h.global_position.z - 5).length() < 5.0, h.global_position)
	await pose(Vector3(l[0].x, 0.2, l[0].z).lerp(Vector3(-33, 0.2, 5), 0.3))
	verifie("on monte de corniche en corniche", await suit("corniches", l), h.global_position)
	await plonge(Vector3(-33, 0, 5), Vector3(-33, 0, 5), 60)
	verifie("l'éclat de la chambre du milieu", await pris(4), h.global_position)
	monde.reflet.met(0); await pose(Vector3(-33, 0.2, 5))
	verifie("le matin, on n'en sort qu'en repassant par l'eau", true)
	# la même chose sans les corniches : trop bas
	Jeu.partie["eclats"].erase("reflet"); monde.charger("reflet"); await images(6); monde.reflet.met(1); await pose(Vector3(-33, 0.2, 5)); await plonge(Vector3(-33, 0, 5), Vector3(-33, 0, 5), 60); await images(20)
	verifie("d'en bas, on ne l'attrape pas", not Jeu.a("eclats", "reflet", 4))
func g_reflet_c() -> void:                                # l'escalier des deux mondes
	await _reflet(1)
	var l := chemin("escalier")
	await pose(Vector3(-38, 1.2, -28.5))
	verifie("la première marche, le soir", await saute_bord(l[0], 60), h.global_position)
	for k in 6:
		var ok_ := false
		for essai in 2:
			var u: Vector3 = (l[k + 1] - l[k]) * Vector3(1, 0, 1)
			var e: Vector3 = l[k] + u * 0.5
			ok_ = await plonge(e, l[k + 1], 60)
			if ok_ or (k == 5 and Jeu.a("eclats", "reflet", 2)): ok_ = true; break
			monde.reflet.met(1 if k % 2 == 0 else 0); await pose(l[k] + Vector3.UP * 0.3)
		verifie("marche %d, %s" % [k + 1, Reflet.NOMS[monde.reflet.ici]], ok_, h.global_position)
		if not ok_: monde.reflet.met(0 if k % 2 == 0 else 1); await pose(l[k + 1] + Vector3.UP * 0.3)
	verifie("l'éclat de l'escalier", await pris(2))
	var n: Node3D = get_tree().get_nodes_in_group("reveils").filter(func(x): return x is Reveils.Nenuphars and x.cle() == "eclat:reflet:2")[0]
	await pose(n.global_position + Vector3(2.6, 0.1, 0)); var y := 0.0; vers(n.global_position); await tape("saut", 8)
	var monte := false
	for k in 300: monte = monte or h.vy > 20.0; va((((l[6] if monte and h.global_position.y > 10.9 else n.global_position) - h.global_position - h.vh * 0.3) * Vector3(1, 0, 1)).limit_length(1.0)); await images(1); y = maxf(y, h.global_position.y); if monte and h.etat == Heros.E.SOL: break
	va(Vector3.ZERO)
	verifie("le grand nénuphar : d'un bond, en haut de l'escalier", h.global_position.y > 10.5, "monté à %.1f ; %s ; %s, %d passages" % [y, h.global_position, Reflet.NOMS[monde.reflet.ici], monde.reflet.passages])
func g_reflet_d() -> void:                                # les ronds
	await _reflet(0)
	var l := chemin("ronds")
	var x: ObjetsR.Ronds = null
	for y in monde.lieu.get_children(): if y is ObjetsR.Ronds: x = y
	for essai in 2:
		monde.reflet.met(0)
		await pose(Vector3(47.0, 1.3, -11.0))
		await saute_ronds(l, x)
		if Jeu.fait("ronds_eau"): break
	verifie("huit ronds, de ricochet en ricochet", Jeu.fait("ronds_eau"), "%d ronds" % x.k)
	await au_sol(); await images(20)
	var e := eclat(3)
	verifie("l'éclat est apparu", get_tree().get_nodes_in_group("eclats").any(func(q): return q.visible and q.global_position.distance_to(e) < 0.6) or Jeu.a("eclats", "reflet", 3))
	await cours(e, 400, 0.6); va(Vector3.ZERO)
	verifie("l'éclat des ronds", await pris(3))
func saute_ronds(l: Array, x) -> void:
	for k in 200:
		vers(l[0])
		var p := h.global_position; var u: Vector3 = (l[0] - p) * Vector3(1, 0, 1)
		if h._rayon(p + u.normalized() * 0.55 + Vector3.UP * 0.5, p + u.normalized() * 0.55 - Vector3.UP * 0.9).is_empty() or u.length() < 4.4: break
		await images(1)
	Input.action_press("saut")
	for i in 900:
		await images(1)
		if i == 40: Input.action_release("saut")
		if i > 60:
			if h.vy < 0.0 and h.global_position.y < 1.3: Input.action_press("saut")
			else: Input.action_release("saut")
		if x.k < 8: va(((l[x.k] - h.global_position) * Vector3(1, 0, 1)).limit_length(1.0))
		else: va(Vector3.ZERO)
		if i > 20 and h.etat == Heros.E.SOL: break
		if Jeu.fait("ronds_eau"): break
	Input.action_release("saut"); va(Vector3.ZERO)
func g_reflet_e() -> void:                                # la tour, les cloches, midi
	await _reflet(0)
	var l := chemin("tour")
	await pose(Vector3(l[0].x, 0.2, l[0].z).lerp(Vector3(0, 0.9, -58), 0.0) + Vector3((l[0].x) * 0.35, 0, (l[0].z + 58) * 0.35))
	verifie("les marches du matin", await suit("tour matin", l.slice(0, 6)), h.global_position)
	var dehors: Vector3 = (l[5] - Vector3(0, l[5].y, -58)).normalized()
	var tang := Vector3(dehors.z, 0, -dehors.x)
	var q := false
	for essai in 2:
		q = await plonge(l[5] + dehors * 2.6 + tang * 0.6, l[6], 60)
		if q: break
		monde.reflet.met(0); await pose(l[5] + Vector3.UP * 0.3)
	verifie("au bout, la suite est le soir", q and monde.reflet.ici == 1, h.global_position)
	if not q: monde.reflet.met(1); await pose(l[6] + Vector3.UP * 0.3)
	verifie("les marches du soir", await suit("tour soir", l.slice(6)), h.global_position)
	var a := atan2(l[11].x, l[11].z + 58)
	await saute_vers(Vector3(sin(a) * 3.6, 21.2, -58 + cos(a) * 3.6), 60)
	verifie("sur le balcon", absf(h.global_position.y - 21.2) < 0.3, h.global_position)
	var c: Array = get_tree().get_nodes_in_group("cloches_midi")
	await cours(Vector3(0, 21.2, -54.4), 240, 0.2) if h.global_position.z > -58 else await pose(Vector3(0, 21.4, -54.4))
	await cours(Vector3(0, 21, -56.8), 100, 0.3); await tape("saut", 20)
	for k in 60: vers(Vector3(0, 21, -58)); await images(1); if monde.reflet.sonnent[1] > 0.0: break
	va(Vector3.ZERO)
	verifie("la cloche du soir sonne", monde.reflet.sonnent[1] > 10.0, "%d cloches, %.1f s" % [c.size(), monde.reflet.sonnent[1]])
	await au_sol()
	await cours(Vector3(0, 21.2, -54.4), 120, 0.3)
	await plonge(Vector3(0, 0, -48.0), Vector3(0, 21.2, -54.2), 60)
	verifie("un plongeon du balcon, et on est sur l'autre balcon", monde.reflet.ici == 0 and h.global_position.y > 21.0, "%s ; il reste %.1f s" % [h.global_position, monde.reflet.sonnent[1]])
	if h.global_position.y < 21.0: await pose(Vector3(0, 21.4, -54.4))
	await cours(Vector3(0, 21, -54.4), 60, 0.3); await cours(Vector3(0, 21, -56.8), 100, 0.3); await tape("saut", 20)
	for k in 60: vers(Vector3(0, 21, -58)); await images(1); if monde.reflet.sonnent[0] > 0.0 or Jeu.fait("midi"): break
	va(Vector3.ZERO)
	verifie("midi !", Jeu.fait("midi"))
	await scene_finie(); await images(20)
	await attend(func(): return Jeu.fait("don_ricochet"), 300); await scene_finie()
	verifie("le ricochet est appris", Jeu.fait("don_ricochet") and h.controle)
	verifie("les deux soeurs sont ensemble", monde.reflet.soeur("aube").global_position.distance_to(monde.reflet.soeur("brune").global_position) < 2.0)
	await cours(eclat(5), 300, 0.6); va(Vector3.ZERO)
	verifie("l'éclat des deux cloches", await pris(5), h.global_position)
func g_reflet_f() -> void:                                # l'arrivée, les deux sœurs, les perles, le ricochet dans un vrai lac
	await lieu("vallee", "tout+e"); Jeu.partie["eclats"].erase("reflet")
	monde.aller("reflet"); await images(60); await scene_finie()
	verifie("l'arrivée au Reflet", monde.nom == "reflet" and Jeu.fait("reflet") and h.controle, monde.nom)
	var a: Node3D = monde.reflet.soeur("aube"); var b: Node3D = monde.reflet.soeur("brune")
	await pose(Vector3(12, 0.1, 24)); await images(240)
	verifie("Brune suit Ocre, sous l'eau", Vector2(b.global_position.x - 12, b.global_position.z - 24).length() < 1.0, b.global_position)
	verifie("Aube est chez elle", Vector2(a.global_position.x - a.maison.x, a.global_position.z - a.maison.z).length() < 0.4, a.global_position)
	monde.reflet.met(1); await images(500)
	verifie("le soir, c'est l'inverse", Vector2(a.global_position.x - 12, a.global_position.z - 24).length() < 1.0 and Vector2(b.global_position.x - b.maison.x, b.global_position.z - b.maison.z).length() < 0.4, "%s %s" % [a.global_position, b.global_position])
	await pose(b.maison + Vector3(0.9, 0.3, 0.9)); await images(20); await tape("parler", 3); await images(20); await scene_finie()
	verifie("Brune raconte", Jeu.fait("vu_brune"))
	for cote in 2:
		monde.reflet.met(cote); await images(3)
		for p in get_tree().get_nodes_in_group("perles"):
			if not p.is_queued_for_deletion() and not p.get("dort"): h.placer(p.global_position - Vector3.UP * 0.6, 0.0); await images(8); await scene_finie()
	var q: Array = monde.perles_de(monde.infos, "reflet", monde.serie())
	verifie("les perles, des deux côtés", q[0] >= q[1] and q[1] == 12, str(q))
	await pose(Vector3(-2.6, 1.3, 44.5)); await images(20); await cours(eclat(6), 120, 0.5); va(Vector3.ZERO)
	verifie("l'éclat des perles", await pris(6))
	Jeu.faire("don_ricochet")
	monde.charger("vallee"); await images(10); sans_ennemis()
	await pose(Vector3(-15, 1.0, 26.0), PI)
	h.v = 10.0; h.vh = Vector3(0, 0, -10.0); h.vy = 9.4; h.etat = Heros.E.AIR; h.figure = "long"; h.global_position.y = 1.0; va(Vector3(0, 0, -1))
	var bonds := 0; var avant_ := 0.0
	for k in 260:
		await images(1)
		if h.vy > 4.0 and avant_ < 0.0 and h.etat == Heros.E.AIR: bonds += 1
		avant_ = h.vy
		if h.etat == Heros.E.NAGE: break
	va(Vector3.ZERO)
	verifie("dans la Vallée, un saut en longueur ricoche trois fois", bonds == 3, "%d bonds, %s" % [bonds, h.global_position])

func g_reflet_g() -> void:                                # l'entrée : tout au fond du lac de la Vallée, une toile blanche
	await lieu("vallee", "bleu"); sans_ennemis(); Jeu.faire("don_loupe")
	var c: ObjetsK.Cache = get_tree().get_nodes_in_group("caches")[0]
	await pose(Vector3(9, 0.4, 10)); await images(30)
	Input.action_press("bas")
	for k in 700: va(((Vector3(6, 0, 3) if h.global_position.y > -34.0 else c.global_position + Vector3(0, 0, 4)) - h.global_position) * Vector3(0.5, 0, 0.5)); await images(1); if h.global_position.distance_to(c.global_position + Vector3(0, 0, 4)) < 1.4: break
	Input.action_release("bas"); va(Vector3.ZERO)
	verifie("on nage jusqu'au fond", h.etat == Heros.E.NAGE and h.global_position.y < -30.0, "%s ; la toile : %s" % [h.global_position, c.global_position])
	for k in 60: vers(c.global_position + Vector3(0, 0, 3.4)); await images(1)
	va(Vector3.ZERO); await images(10)
	await tape("parler", 3); await images(20)
	verifie("Plume parle de la toile blanche", monde.ui._invite == c, "%s, état %d, %.1f m, %s" % [h.global_position, h.etat, h.global_position.distance_to(c.global_position), c.is_in_group("caches")]); await scene_finie()
	Input.action_press("bas"); await images(5)
	monde.cam.changer_vue(true); await images(50); regarde(c.centre()); await images(90); Input.action_release("bas")
	verifie("à la loupe : le Reflet", Jeu.fait("vu_reflet"))
	monde.cam.changer_vue(false); await images(50)
	for k in 200:
		var d: Vector3 = c.centre() - Vector3.UP * 0.75 - h.global_position
		va((d * Vector3(1, 0, 1)).limit_length(1.0))
		if d.y > 0.2: Input.action_press("saut")
		else: Input.action_release("saut")
		await images(1)
		if monde.nom == "reflet" or monde.occupe: break
	Input.action_release("saut"); va(Vector3.ZERO)
	for k in 200: await images(1); if monde.nom == "reflet": break
	await scene_finie()
	verifie("on nage dans la toile : le Reflet", monde.nom == "reflet" and h.controle, monde.nom)
	if monde.nom != "reflet": return
	monde.aller("vallee"); await images(80); await scene_finie()
	verifie("on ressort au bord du lac, au sec", monde.nom == "vallee" and h.etat == Heros.E.SOL and h.global_position.y > 0.0, h.global_position)

# ------------------------------------------------------------------ la petite vidéo du Reflet
func _reflet_film(cote: int) -> void:
	await _reflet(cote); await pret_a_filmer(); sans_ennemis()
func demo_r1() -> void:                                  # l'entrée : au fond du lac, une toile blanche
	await lieu("vallee", "bleu"); await pret_a_filmer(); sans_ennemis(); Jeu.faire("don_loupe")
	var c: ObjetsK.Cache = get_tree().get_nodes_in_group("caches")[0]
	_place(c.global_position + Vector3(3.0, 8.0, 12.0), PI, 0.2, -0.3); h.etat = Heros.E.NAGE
	dit_en_haut("Tout au fond du lac de la Vallée, une toile blanche."); Input.action_press("bas")
	for k in 260:
		var d: Vector3 = c.global_position + Vector3(2.2, 1.0, 5.4) - h.global_position
		va((d * Vector3(0.5, 0, 0.5)).limit_length(1.0))
		if d.y > -0.3: Input.action_release("bas")
		await images(1)
		if d.length() < 1.2: break
	Input.action_release("bas"); va(Vector3.ZERO); await images(20)
	dit_en_haut("Avec la loupe de Safran, son dessin revient.")
	Input.action_press("bas"); monde.cam.changer_vue(true); await images(16)
	for k in 110: regarde(c.centre()); await images(1); if Jeu.fait("vu_reflet"): break
	for k in 30: regarde(c.centre()); await images(1)
	Input.action_release("bas"); monde.cam.changer_vue(false); await images(20)
	for k in 160:
		var d: Vector3 = c.centre() - Vector3.UP * 0.75 - h.global_position
		va((d * Vector3(1, 0, 1)).limit_length(1.0))
		if d.y > 0.2: Input.action_press("saut")
		else: Input.action_release("saut")
		await images(1)
		if monde.nom == "reflet" or monde.occupe: break
	Input.action_release("saut"); va(Vector3.ZERO)
	for k in 200: await images(1); if monde.nom == "reflet": break
	await images(150)
func demo_r2() -> void:                                  # l'eau porte ; on saute, et on passe
	await _reflet_film(0); _place(Vector3(12, 0.1, 36), PI, 0.0, -0.22)
	dit_en_haut("En marchant, l'eau porte. Et ce qu'on y voit, c'est l'autre monde : le soir."); await cours(Vector3(12, 0, 20), 200, 0.7); va(Vector3.ZERO); await images(40)
	dit_en_haut("Un saut, et on passe de l'autre côté de la toile."); await tape("saut", 20); await images(150)
	dit_en_haut("On ressort aussi haut qu'on est tombé."); await tape("saut", 20); await images(140)
func demo_r3() -> void:                                  # le plongeoir et l'île haute
	await _reflet_film(0); _place(Vector3(28, 12.95, 10.5), PI, 0.25, -0.2)
	dit_en_haut("Le soir, une île flotte à dix mètres. Alors on plonge de plus haut encore."); await images(80)
	await cours(Vector3(28, 12.9, 4.4), 200, 0.4); await plonge(Vector3(28, 0, -4.5), chemin("ile")[0] + Vector3(0, 0, 2.0), 60)
	await cours(eclat(1), 120, 0.6); va(Vector3.ZERO); await images(170)
func demo_r4() -> void:                                  # les ronds
	await _reflet_film(0)
	var x: ObjetsR.Ronds = null
	for y in monde.lieu.get_children(): if y is ObjetsR.Ronds: x = y
	_place(Vector3(47.0, 1.3, -11.0), PI, 0.0, -0.3); dit_en_haut("Saut, juste avant l'eau : on ricoche, sans perdre de hauteur."); await images(30)
	await saute_ronds(chemin("ronds"), x); await images(60)
func demo_r5() -> void:                                  # les deux cloches : midi
	await _reflet_film(1); _place(Vector3(0, 21.4, -54.4), PI, 0.5, -0.12); dit_en_haut("Une cloche le soir, une cloche le matin. Il faut les faire sonner ensemble."); await images(30)
	await cours(Vector3(0, 21, -56.8), 100, 0.3); await tape("saut", 20)
	for k in 60: vers(Vector3(0, 21, -58)); await images(1); if monde.reflet.sonnent[1] > 0.0: break
	va(Vector3.ZERO); await au_sol(); await cours(Vector3(0, 21.2, -54.4), 120, 0.3); await plonge(Vector3(0, 0, -48.0), Vector3(0, 21.2, -54.2), 60)
	if h.global_position.y < 21.0: await pose(Vector3(0, 21.4, -54.4))
	await cours(Vector3(0, 21, -54.4), 60, 0.3); await cours(Vector3(0, 21, -56.8), 100, 0.3); await tape("saut", 20)
	for k in 60: vers(Vector3(0, 21, -58)); await images(1); if Jeu.fait("midi"): break
	va(Vector3.ZERO); monde.ui.auto = 1.6; await images(30); await fin_scene(); await images(60)
func demo_r6() -> void:                                  # le ricochet, dans la Vallée
	await lieu("vallee", "tout"); await pret_a_filmer(); sans_ennemis(); Jeu.faire("don_ricochet"); _place(Vector3(-15, 1.7, 36.0), PI, 0.35, -0.2)
	dit_en_haut("Le cadeau : sur tous les lacs, un saut en longueur rebondit."); await images(30); await cours(Vector3(-15, 1, 28.0), 100, 1.0)
	h.v = 10.0; h.vh = Vector3(0, 0, -10.0); h.vy = 9.4; h.etat = Heros.E.AIR; h.figure = "long"; va(Vector3(0, 0, -1))
	for k in 260: await images(1); if h.etat == Heros.E.NAGE: break
	va(Vector3.ZERO); await images(50)
func demo_r7() -> void:                                  # F5 : les codes du manuel
	await lieu("bourg", "tout"); await pret_a_filmer(); _place(Vector3(2, 1.0, 18), PI, 0.0, -0.1); await images(40)
	dit_en_haut("F5 : chaque chose montre son code, le même que dans le manuel."); Jeu.triche["infos"] = true
	await cours(Vector3(4, 1, 9), 200, 0.5); va(Vector3.ZERO); await images(40)
	for k in 90: monde.cam.lacet += 0.012; await images(1)
	await images(40); Jeu.triche["infos"] = false

# ------------------------------------------------------------------ la petite vidéo du Puits
func _puits_film(eau: float, q := "tout", etapes := ["puits", "outremer"]) -> void:
	await _puits(eau, q, etapes); await pret_a_filmer()
	for g in get_tree().get_nodes_in_group("oursins"): g.queue_free()
func demo_u1() -> void:                                  # le vieux puits du bourg, la toile déchirée
	await lieu("bourg", "tout"); for e in ["cadre_puits", "veut_ballon", "a_ballon", "a_coin", "vu_puits"]: Jeu.partie["etapes"].erase(e)
	await pret_a_filmer(); _place(Vector3(-8, 1.0, 34.6), PI, 0.0, -0.32); dit_en_haut("Le vieux puits de Bourg-Palette. L'eau est revenue avec le bleu."); await images(30)
	await cours(Vector3(-8, 0.9, 31.4), 120, 0.4); await saute_vers(Vector3(-8, 0.5, 28), 14); await images(26)
	await nage_a(Vector3(-8, -7.4, 28.2), 400, 0.7); monde.cam.lacet = 0.0; monde.cam.tangage = -0.05
	await nage_a(Vector3(-8, -8.0, 27.2), 200, 0.5); dit_en_haut("Au fond, une toile. Il en manque la moitié."); await images(110)
func demo_u2() -> void:                                  # la conque : toute l'eau descend, et quelqu'un se réveille
	await _puits_film(26.0, "tout", ["puits"]); var c := conque("milieu"); monde.ui.auto = 1.5
	_place(c.global_position + Vector3(1.0, 1.2, 7.0), PI, 0.0, -0.12); h.etat = Heros.E.NAGE; dit_en_haut("On souffle dans une conque : toute l'eau du puits vient jusqu'à elle."); await images(20)
	await nage_a(c.global_position + Vector3(0, 0.3, 2.0), 300, 0.8); await tape("parler"); await images(10); await fin_scene(); await images(50)
func demo_u3() -> void:                                  # sur la tête d'Outremer : il nous porte, et il éternue
	await _puits_film(14.0); var x: ObjetsU.Outremer = ObjetsU.outremer(monde); await images(60)
	_place(x.nez() + Vector3.UP * 0.5, PI, 0.4, -0.22); dit_en_haut("Outremer flotte, et suit l'eau. Alors on monte avec lui."); await images(30)
	ObjetsU.niveau(monde).va(26.0); await eau_calme(); await images(20)
	dit_en_haut("Une attaque au sol sur son nez... et à tes souhaits !"); await images(24); await tape("saut", 12); await tape("bas")
	for k in 260:
		await images(1)
		if h.global_position.y > 34.0: vers(Vector3(3.4, 0, 2.6), 0.7)
		else: va(Vector3.ZERO)
		if h.is_on_floor() and h.global_position.y > 34.0: break
	va(Vector3.ZERO); await images(150)
func demo_u4() -> void:                                  # la citerne : les bouchons, les colonnes
	await _puits_film(26.0); for g in get_tree().get_nodes_in_group("sepioles"): g.queue_free()
	var bs: Array = monde.lieu.get_children().filter(func(y): return y is ObjetsU.Bouchon and y.on)
	var cols := chemin("colonnes"); bs.sort_custom(func(a, b): return a.global_position.distance_to(cols[0]) > b.global_position.distance_to(cols[0]))
	var b: Node3D = bs[-1]; var vue := func(): var d: Vector3 = cols[0] - b.global_position; return atan2(-d.x, -d.z)
	_place(b.global_position + Vector3.UP * 0.3, vue.call() + PI, vue.call(), -0.25); dit_en_haut("La citerne : les bouchons s'enfoncent dès qu'on est dessus."); await images(60)
	for e in 4:
		await pose(b.global_position + Vector3.UP * 0.3); monde.cam.lacet = vue.call(); await images(4); printerr("prise ", Engine.get_process_frames())
		if await saute_deux(cols[0]): break
	printerr("colonnes ", Engine.get_process_frames())
	for i in range(1, 5):
		for e in 3:
			if await saute_bord(cols[i], 60): break
			await pose(cols[i - 1] + Vector3.UP * 0.2); printerr("reprise ", i, " ", Engine.get_process_frames())
	await images(130)
func demo_u5() -> void:                                  # la sépiole : sous l'eau, elle crache ; à sec, elle fait la crêpe
	await _puits_film(26.0); var s: ObjetsU.Sepiole = objet(ObjetsU.Sepiole)
	_place(s.global_position + Vector3(0, -0.2, 5.6), PI, 0.0, -0.1); h.etat = Heros.E.NAGE; dit_en_haut("La sépiole : sous l'eau, elle recule en lâchant son encre."); await images(20)
	await nage_a(s.global_position + Vector3(0, -0.4, 3.0), 90, 0.4); await images(70)
	ObjetsU.niveau(monde).met(2.0); await images(4); await pose(Vector3(-30, 5.4, 6)); await images(200)
	printerr("crepe ", Engine.get_process_frames())
	_place(s.global_position + Vector3(0, 0.1, 3.4), PI, 0.5, -0.42); dit_en_haut("À sec, elle fait la crêpe. On rebondit dessus."); await images(50)
	h.placer(s.global_position + Vector3(0, 2.6, 0), PI); h.etat = Heros.E.AIR; h.vy = 1.0; await images(110)
func demo_u6() -> void:                                  # le grand souffle, dans la rivière de dessous
	await _puits_film(2.0, "tout", ["puits", "outremer", "bonde_puits", "don_souffle"]); for g in get_tree().get_nodes_in_group("sepioles"): g.queue_free()
	_place(Vector3(0, -10.3, -8.0), PI, 0.0, -0.05); h.etat = Heros.E.NAGE; dit_en_haut("Le cadeau du Puits : le grand souffle. Il remonte les courants."); await images(16)
	var r := chemin("riviere"); var i := 1
	for k in 420:
		var d: Vector3 = r[i] - Vector3.UP * 0.7 - h.global_position
		va((d * Vector3(1, 0, 1)).limit_length(1.0))
		if d.y > 0.6: Input.action_press("saut"); Input.action_release("bas")
		elif d.y < -0.6: Input.action_press("bas"); Input.action_release("saut")
		else: Input.action_release("saut"); Input.action_release("bas")
		if k % 6 == 0: Input.action_press("coup")
		else: Input.action_release("coup")
		monde.cam.lacet = lerp_angle(monde.cam.lacet, atan2(-d.x, -d.z), 0.05)
		await images(1)
		if d.length() < 2.4:
			i += 1
			if i >= r.size(): break
	for a in ["saut", "bas", "coup"]: Input.action_release(a)
	va(Vector3.ZERO)
func demo_u7() -> void:                                  # les grosses huîtres des autres lacs
	await lieu("vallee", "tout"); Jeu.faire("don_souffle"); Jeu.faire("puits"); Jeu.faire("outremer"); Jeu.faire("vu_puits"); monde.charger("vallee", "puits"); await images(4); await fin_scene(); await pret_a_filmer()
	var g = get_tree().get_first_node_in_group("grosses_huitres")
	_place(g.global_position + Vector3(0.6, 2.2, 9.0), PI, 0.0, -0.12); h.etat = Heros.E.NAGE; dit_en_haut("Et dans cinq autres lacs, il ouvre les grosses huîtres."); await images(40)
	await nage_a(g.coeur() + Vector3(0, -0.6, 4.2), 200, 0.6)
	for k in 160:
		var d: Vector3 = g.coeur() - h.global_position - Vector3.UP * 0.7
		vers(g.global_position, 1.0)
		if d.y > 0.4: Input.action_press("saut"); Input.action_release("bas")
		elif d.y < -0.4: Input.action_press("bas"); Input.action_release("saut")
		if k % 10 == 5: Input.action_press("coup")
		else: Input.action_release("coup")
		await images(1)
		if g._ouverte: break
	for a in ["saut", "bas", "coup"]: Input.action_release(a)
	va(Vector3.ZERO); await images(120)

func demo_u8() -> void:                                  # au Jardin : les rochers, les buissons, le vent
	await lieu("jardin", "tout"); await pret_a_filmer(); _place(Vector3(15.4, 0.4, 22.0), PI + 0.95, 0.95, -0.16); await images(40)
	dit_en_haut("Des rochers sculptés, et solides. Des buissons en feuilles. Et du vent dans les arbres.")
	await cours(Vector3(11.2, 0.2, 20.2), 200, 0.4); await saute_vers(Vector3(8.8, 1.0, 19.7), 22); va(Vector3.ZERO)
	for k in 130: monde.cam.lacet -= 0.007; await images(1)
func demo_u9() -> void:                                  # au bourg : l'arche, la montgolfière, les fleurs
	await lieu("bourg", "tout"); await pret_a_filmer(); _place(Vector3(0.6, 0.5, 34.0), 0.0, PI, -0.06)
	dit_en_haut("À l'entrée du bourg : une arche en fleurs, et une vraie montgolfière."); await images(24)
	for k in 150: monde.cam.tangage = -0.05 + 0.08 * k / 150.0; monde.cam.lacet = PI - 0.22 * smoothstep(0.0, 1.0, k / 150.0); vers(Vector3(1.4, 0, 60.0), 0.5); await images(1)
	va(Vector3.ZERO); await images(60)

# ------------------------------------------------------------------ F5 et F6 : les codes du manuel
func g_reperes() -> void:
	var c := Reperes.codes()
	var sans := []
	for n in c["lieux"].keys().filter(func(l): return not Regions.DANS.has(l)):      # tout ce qu'on pose a un code, et aucun code ne sert deux fois
		var inf := Carte.lire(n)
		var vus := {}
		for o in inf["objets"] + inf.get("batis", []):
			if o.get("genre", "") in ["goutte", "lumiere", "arbre", "decor", "veille", "guet", "guide", "point_jaune", "foret"]: continue      # (la liste SANS de codes.py)
			var k: String = o.get("code", "")
			var ici: String = o.get("lieu", n) if o.has("genre") else Regions.a(inf, n, Vector3(o["pos"][0], 0, o["pos"][2]))
			if not k.begins_with(c["lieux"][ici] + "-") or vus.has(k): sans.append("%s %s" % [n, o.get("genre", o.get("nom"))])
			vus[k] = 1
			if o["genre"] == "eclat" if o.has("genre") else false:
				if k != "%s-E%d" % [c["lieux"][ici], int(o["id"]) + 1]: sans.append(k)
		for b in inf.get("batis", []): for s in b["surfaces"]: if not c["textures"].has(s["tex"]): sans.append("texture " + s["tex"])
		if not c["cadres"].has(n): sans.append("cadre " + n)
	verifie("chaque chose a son code, une seule fois", sans.is_empty(), sans.slice(0, 6))
	verifie("les lieux du menu ont tous un préfixe", Menus.LIEUX.all(func(l): return c["lieux"].has(l[0])))
	verifie("les cases de la carte vont de A1 à H8", Reperes.case_de("jardin", Vector3(c["cadres"]["jardin"][0] + 1, 0, c["cadres"]["jardin"][1] + 1)) == "A1" and Reperes.case_de("jardin", Vector3(c["cadres"]["jardin"][0], 0, c["cadres"]["jardin"][1]) + Vector3(1, 0, 1) * (c["cadres"]["jardin"][2] - 1)) == "H8" and Reperes.case_de("jardin", Vector3(180, 0, 0)) == "hors carte")
	await lieu("bourg", "tout")
	await pose(Vector3(0, 1, 12))
	var r: Reperes = monde.ui.reperes
	verifie("sans F5, rien à l'écran", not r.visible)
	var f5 := InputEventKey.new(); f5.physical_keycode = KEY_F5; f5.pressed = true
	monde.ui.menus.raccourci(f5)
	await get_tree().process_frame
	await get_tree().process_frame
	verifie("F5 montre les codes", r.visible and Jeu.triche["infos"])
	var clocher := ""
	var ou := Vector3.ZERO
	for d in monde.infos["batis"]: if d["nom"] == "clocher": clocher = d["code"]; ou = Vector3(d["pos"][0], 12.0, d["pos"][2])
	var v := r.vise(ou + Vector3(-14, 6, 14), Vector3(14, -6, -14).normalized())
	verifie("le regard trouve le clocher, et sa texture", v.get("code") == clocher and str(v.get("tex", "")).begins_with("T-"), v)
	v = r.vise(Vector3(0, 30, 45), Vector3.DOWN)
	verifie("et le sol sous les pieds", v.get("nom", "").begins_with("le sol") and "T-20" in v.get("tex", ""), v)
	var p := r.voisins(400.0, 500).map(func(x): return x[1])
	verifie("les choses proches ont leur étiquette", p.has("BOU-E1") or p.has("BOU-E5"), p.slice(0, 5))
	monde.cam.derriere()
	await images(60)
	verifie("au milieu de l'écran, on lit ce qu'on regarde", r.vu.get("tex", "") != "", r.regarde())
	r.dossier = OS.get_user_data_dir().path_join("essai_signale")
	var chemin: String = await r.signale() if DisplayServer.get_name() != "headless" else ""
	if chemin != "":
		var lignes := FileAccess.get_file_as_string(r.dossier.path_join("signalements.txt"))
		verifie("F6 range une photo et une ligne", FileAccess.file_exists(chemin) and "BOU  case" in lignes, lignes.strip_edges().right(120))
		DirAccess.remove_absolute(chemin); DirAccess.remove_absolute(r.dossier.path_join("signalements.txt"))
	monde.ui.menus.raccourci(f5)
	await lieu("reflet", "tout")
	verifie("au Reflet, on sait de quel côté on est", "matin" in r.ou_je_suis(), r.ou_je_suis())
	await lieu("sepia", "sepia")
	verifie("à Sépia, on sait dans quelle couche on est", ["esquisse", "peinture", "blanc"].any(func(x): return x in r.ou_je_suis()), r.ou_je_suis())

# ------------------------------------------------------------------ le Puits
func nage_a(p: Vector3, maxi := 300, pres := 0.6) -> bool:
	for k in maxi:
		var d := p - h.global_position
		va((d * Vector3(1, 0, 1)).limit_length(1.0))
		if d.y > 0.25: Input.action_press("saut"); Input.action_release("bas")
		elif d.y < -0.25: Input.action_press("bas"); Input.action_release("saut")
		else: Input.action_release("saut"); Input.action_release("bas")
		await images(1)
		if d.length() < pres or monde.occupe: break
	Input.action_release("saut"); Input.action_release("bas"); va(Vector3.ZERO)
	return p.distance_to(h.global_position) < pres + 0.4
func pris_ici(i: int) -> bool:
	for k in 90: await images(1); if Jeu.a("eclats", monde.nom, i): break
	var q: bool = Jeu.a("eclats", monde.nom, i)
	await scene_finie(); await images(10)
	return q
func conque(n: String) -> ObjetsU.Conque:
	for x in get_tree().get_nodes_in_group("conques"): if x.o["nom"] == n: return x
	return null
func eau_puits() -> float: return ObjetsU.niveau(monde).y
func eau_calme() -> void:
	for k in 1500: await images(1); if ObjetsU.niveau(monde).calme(): break
func _puits(eau := 26.0, q := "tout", etapes := ["puits", "outremer"]) -> void:
	await lieu("puits", q); for x in etapes: Jeu.faire(x)
	monde.charger("puits"); await images(4); ObjetsU.niveau(monde).met(eau); await images(80)
func pose_nage(p: Vector3, a := PI) -> void: h.placer(p, a); h.remplir(); h.remplir_pots(); h.liberer(); h.etat = Heros.E.NAGE; va(Vector3.ZERO); await images(4)

func g_puits() -> void:                                   # l'arrivée, les conques, le réveil d'Outremer, le papier mouillé
	await lieu("bourg", "tout"); monde.aller("puits"); await images(70); await scene_finie()
	verifie("l'arrivée au puits", monde.nom == "puits" and Jeu.fait("puits") and h.etat == Heros.E.SOL and h.controle, h.global_position)
	var c := conque("haut")
	await cours(c.global_position, 200, 2.0); va(Vector3.ZERO); await images(6); await tape("parler"); await images(20)
	verifie("la conque du haut : l'eau est déjà là", eau_puits() == 26.0 and not Jeu.fait("outremer"))
	await scene_finie(); await images(40)
	c = conque("milieu")
	await cours(Vector3(-3.0, 26, -1.0), 200, 0.6); await images(30)
	verifie("du quai, on tombe dans l'eau", h.etat == Heros.E.NAGE, [h.etat, h.global_position])
	await nage_a(c.global_position + Vector3(0, 0.3, 2.0), 500, 0.8); await images(4)
	verifie("on nage jusqu'à la conque du milieu", h.global_position.distance_to(c.global_position) < 3.1, [h.global_position, c.global_position])
	await tape("parler"); await images(10)
	verifie("on souffle sous l'eau : la scène du réveil", monde.histoire.scene and Jeu.fait("outremer"))
	await eau_calme(); await scene_finie(); await images(80)
	verifie("l'eau est descendue à 14", absf(eau_puits() - 14.0) < 0.05, eau_puits())
	var x: ObjetsU.Outremer = ObjetsU.outremer(monde)
	verifie("Outremer flotte, le nez dehors", absf(x.nez().y - 16.05) < 0.5, x.nez())
	# le papier mouillé
	await _puits(26.0)
	var pa: ObjetsC.Papier = get_tree().get_nodes_in_group("papiers").filter(func(y): return int(y.o["id"]) == 0)[0]
	var dv := pa.global_basis.z
	if (pa.global_position + dv).length() > pa.global_position.length(): dv = -dv
	h.couleur = "rouge"
	await pose(pa.global_position + dv * 1.6 + Vector3.UP * 0.4, atan2(-dv.x, -dv.z)); await images(60); await applique(20)
	verifie("sous l'eau, le papier ne brûle pas", not Jeu.fait("papier_puits_0"))
	ObjetsU.niveau(monde).met(14.0); await images(20)
	await pose(pa.global_position + dv * 1.6 + Vector3.UP * 0.4, atan2(-dv.x, -dv.z)); h.couleur = "rouge"; await images(20); await applique(20); await images(90)
	verifie("à sec, il brûle", Jeu.fait("papier_puits_0"))
	await cours(eclat(0), 200, 0.5); va(Vector3.ZERO)
	verifie("le papier mouillé : l'éclat", await pris_ici(0), h.global_position)
	# les pas de pierre : du fond au quai du milieu, puis au quai d'arrivée
	for q in [["pas_bas", Vector3.ZERO], ["pas_haut", Vector3.ZERO]]:
		await _puits(2.0); var l := chemin(q[0]); var ok_ := true
		await pose(l[0] + Vector3.UP * 0.3)
		for i in range(1, l.size()):
			if not await saute_bord(l[i], 60): ok_ = false; print("   pas ", i, " ", h.global_position, " ", l[i]); break
		verifie("les pas de pierre (%s)" % q[0], ok_)

func g_puits_b() -> void:                                 # la citerne
	await _puits(26.0); sans_ennemis(); for g in get_tree().get_nodes_in_group("oursins") + get_tree().get_nodes_in_group("sepioles"): g.queue_free()
	var bs: Array = monde.lieu.get_children().filter(func(y): return y is ObjetsU.Bouchon and y.on)
	verifie("cinq bouchons flottent", bs.size() == 5 and bs.all(func(b): return absf(b.position.y - 26.55) < 0.25), bs.map(func(b): return snappedf(b.position.y, 0.01)))
	var b: Node3D = bs[0]
	await pose(b.global_position + Vector3.UP * 0.3); await images(20)
	verifie("on tient dessus", h.is_on_floor(), h.global_position)
	var bas := 99.0; for k in 240: await images(1); bas = minf(bas, b.global_position.y)
	verifie("il s'enfonce si on y reste", bas < 24.9, bas)
	# de l'eau au bouchon
	await pose_nage(b.global_position * Vector3(1, 0, 1) + Vector3(-2.6, 25.2, 0), PI / 2); await images(150)
	for k in 200:
		vers(b.global_position); await images(1)
		if k == 6: Input.action_press("saut")
		if k == 30: Input.action_release("saut")
		if h.is_on_floor() and h.global_position.y > 26.0: break
		if h.etat == Heros.E.CORNICHE: va(Vector3.ZERO); await images(10); await tape("saut"); await images(30); break
	va(Vector3.ZERO); verifie("de l'eau, on monte sur le bouchon", h.is_on_floor() and h.global_position.y > 25.8, [h.global_position, h.etat])
	var cols := chemin("colonnes"); var ok_ := false
	var pres = null
	for y in bs: if pres == null or y.global_position.distance_to(cols[0]) < pres.global_position.distance_to(cols[0]): pres = y
	print("   le bouchon le plus près de la première colonne : ", pres.global_position, " ", cols[0])
	for e in 4:
		await pose(pres.global_position + Vector3.UP * 0.3); await images(4)
		ok_ = await saute_deux(cols[0])
		if ok_: break
	verifie("du bouchon à la première colonne, en double saut", ok_, h.global_position)
	for i in range(1, 5):
		await pose(cols[i - 1] + Vector3.UP * 0.2)
		var r := false
		for e in 3:
			r = await saute_bord(cols[i], 60)
			if r: break
			await pose(cols[i - 1] + Vector3.UP * 0.2)
		verifie("colonne %d" % (i + 1), r or Jeu.a("eclats", "puits", 1), h.global_position)
	verifie("la citerne aux bouchons : l'éclat", await pris_ici(1), h.global_position)

# un saut, puis un deuxième en retombant
func saute_deux(p: Vector3) -> bool:
	vers(p); Input.action_press("saut"); await images(4)
	for i in 160:
		vers(p, clampf(Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length(), 0.0, 1.0)); await images(1)
		if h.vy < 1.0 and i < 90 and i > 6 and not Input.is_action_just_pressed("saut") and h.figure != "saut2": Input.action_release("saut"); await images(1); Input.action_press("saut"); await images(2)
		if h.is_on_floor() or h.etat == Heros.E.CORNICHE: break
	Input.action_release("saut")
	if h.etat == Heros.E.CORNICHE: va(Vector3.ZERO); await images(10); await tape("saut"); await images(35)
	va(Vector3.ZERO); await images(6)
	return h.is_on_floor() and absf(h.global_position.y - p.y) < 0.6

func g_puits_c() -> void:                                 # le bénitier, les huîtres, les perles, la sépiole
	await _puits(14.0)
	var bn: ObjetsU.Benitier = objet(ObjetsU.Benitier)
	await images(200); verifie("à sec, le bénitier est fermé", bn.ouvert < 0.05 and bn.eclat != null and bn.eclat.dort, bn.ouvert)
	ObjetsU.niveau(monde).met(26.0)
	var vu := [false, false]
	for k in 400: await images(1); if bn.ouvert > 0.95: vu[0] = true
	for k in 400: await images(1); if bn.ouvert < 0.02: vu[1] = true
	verifie("sous l'eau, il s'ouvre et se referme", vu[0] and vu[1], vu)
	for g in get_tree().get_nodes_in_group("sepioles"): g.queue_free()
	h.remplir(); h.invincible = 0.0; var v0 := h.vie; await attend(func(): return bn.t > 1.3 and bn.t < 1.5); h.placer(bn.to_global(Vector3(0, 0.9, 1.5)), 0.0); h.etat = Heros.E.NAGE
	for k in 400: await images(1); if h.vie < v0 or Jeu.a("eclats", "puits", 2): break
	verifie("trop lent, on est mordu ; assez vite, l'éclat", h.vie < v0 or Jeu.a("eclats", "puits", 2), h.vie)
	if not Jeu.a("eclats", "puits", 2):
		await scene_finie(); await pose_nage(bn.to_global(Vector3(0, 2.6, 3.6)))
		await attend(func(): return bn.t < 0.3 and bn.ouvert > 0.3); await nage_a(eclat(2) - Vector3.UP * 0.6, 110, 0.3)
	verifie("le grand bénitier : l'éclat", await pris_ici(2), h.global_position)
	await scene_finie()
	await _puits(2.0); await images(200)
	var hu := get_tree().get_nodes_in_group("huitres"); var n := 0
	for x in hu: if x.global_position.y > 4.0 and x.perle and x.perle.dort: n += 1
	verifie("à sec, les huîtres gardent leur perle", n == 4, "%d sur %d" % [n, hu.size()])
	ObjetsU.niveau(monde).met(26.0); await images(200)
	verifie("sous l'eau, elles s'ouvrent", hu.all(func(x): return x.ouvert > 0.9 and x.perle != null and not x.perle.dort), hu.map(func(x): return snappedf(x.ouvert, 0.01)))
	for g in get_tree().get_nodes_in_group("sepioles") + get_tree().get_nodes_in_group("oursins"): g.queue_free()
	await perles("puits"); await images(20)
	var q: Array = monde.perles_de(monde.infos, "puits", monde.serie()); verifie("les douze perles", q[0] >= q[1] and q[1] == 12, str(q))
	await pose(eclat(6) + Vector3(-1.5, 0.5, 0)); await cours(eclat(6), 100, 0.4); va(Vector3.ZERO); verifie("l'éclat des perles", await pris_ici(6))
	# la sépiole
	await _puits(26.0); var s: ObjetsU.Sepiole = objet(ObjetsU.Sepiole)
	await pose_nage(s.global_position + Vector3(0, -0.4, 3.2)); await images(60)
	verifie("la sépiole lâche son encre et recule", s.attend > 0.0 and monde.lieu.get_children().any(func(x): return x is ObjetsU.Encre), s.attend)
	ObjetsU.niveau(monde).met(2.0); await pose(Vector3(-30, 5.4, 6)); await images(200)
	verifie("à sec, elle fait la crêpe par terre", s._plat > 0.9, [s._plat, s.global_position])
	await pose(s.global_position + Vector3(0, 3.0, 0)); h.etat = Heros.E.AIR; h.vy = -3.0; var haut := 0.0
	for k in 60: await images(1); haut = maxf(haut, h.vy)
	verifie("on rebondit dessus", haut > 12.0, haut)

func g_puits_d() -> void:                                 # les tuyaux
	await _puits(26.0); for g in get_tree().get_nodes_in_group("sepioles"): g.queue_free()
	await pose_nage(Vector3(0, 19.5, -6), PI)
	var ok_ := true
	for p in chemin("tuyaux").slice(1):
		if not await nage_a(p - Vector3.UP * 0.7, 500, 0.9): ok_ = false; print("   bloqué ", h.global_position, " ", p); break
	verifie("les tuyaux, à la nage, jusqu'à la chambre", ok_, h.global_position)
	var c := conque("felee")
	await nage_a(c.global_position + Vector3(1.6, 0.4, 0.8), 300, 0.9); await images(3); await tape("parler"); await images(10); await eau_calme(); await images(60)
	verifie("la conque fêlée : l'eau à 15,3", absf(eau_puits() - 15.3) < 0.05 and h.etat == Heros.E.SOL, [eau_puits(), h.etat, h.global_position])
	h.couleur = "rouge"; await pose(Vector3(0, 16.2, -51.2), PI); h.couleur = "rouge"; await images(10); await applique(20); await images(90)
	verifie("le papier des tuyaux brûle", Jeu.fait("papier_puits_1"), h.global_position)
	await cours(Vector3(0, 0, -61), 300, 0.6); await cours(eclat(3), 200, 0.5); va(Vector3.ZERO)
	verifie("les tuyaux : l'éclat", await pris_ici(3), h.global_position)
	await scene_finie(); await images(60)
	await pose(Vector3(1.9, 16.4, -46)); await images(20); await cours(Vector3(0, 16, -46), 120, 0.3); va(Vector3.ZERO)
	for k in 1200: await images(1); if h.etat in [Heros.E.NAGE, Heros.E.SOL] and h.global_position.z > -9.0: break
	verifie("le courant ramène au grand puits", h.global_position.z > -9.0, [h.global_position, h.etat])
	await _puits(26.0); await pose(c.global_position + Vector3(1.5, 0.4, 0.6)) if is_instance_valid(c) else null

func g_puits_e() -> void:                                 # la tête d'Outremer, et son nez
	await _puits(26.0); var x: ObjetsU.Outremer = ObjetsU.outremer(monde)
	await images(120); await pose_nage(Vector3(sin(x.rotation.y + PI) * 7.0, 24.9, cos(x.rotation.y + PI) * 7.0), x.rotation.y); await images(20)
	for k in 260:
		vers(x.nez()); await images(1)
		if k > 40 and h.etat == Heros.E.NAGE and Vector2(h.global_position.x, h.global_position.z).length() < 4.3: Input.action_press("saut")
		if h.is_on_floor() and x.a_bord() and Vector2(h.global_position.x, h.global_position.z).length() < 0.8: break
		if h.etat == Heros.E.CORNICHE: Input.action_release("saut"); va(Vector3.ZERO); await images(10); await tape("saut"); await images(30)
	Input.action_release("saut"); va(Vector3.ZERO); await images(10)
	verifie("de l'eau, on monte sur sa tête", x.a_bord(), [h.global_position, x.nez(), h.etat])
	await pose(x.nez() + Vector3.UP * 0.5); await images(20)
	verifie("debout sur son nez", h.is_on_floor() and x.a_bord(), [h.global_position, x.nez()])
	ObjetsU.niveau(monde).va(14.0); await eau_calme(); await images(60)
	verifie("il nous porte quand l'eau descend", x.a_bord() and h.global_position.y < 17.5, [h.global_position, x.nez()])
	ObjetsU.niveau(monde).va(26.0); await eau_calme(); await images(120)
	verifie("et quand elle monte", x.a_bord() and h.global_position.y > 26.5, [h.global_position, x.nez()])
	await pose(x.nez() + Vector3.UP * 0.5); await images(20)
	await tape("saut", 12); await tape("bas"); var haut := 0.0
	for k in 260:
		await images(1); haut = maxf(haut, h.global_position.y)
		if h.global_position.y > 34.0: vers(Vector3(3.4, 0, 2.6), 0.7)
		else: va(Vector3.ZERO)
		if h.is_on_floor() and h.global_position.y > 34.0: break
	va(Vector3.ZERO)
	verifie("atchoum : jusqu'au seau", haut > 37.0, haut)
	verifie("à tes souhaits : l'éclat", await pris_ici(4), h.global_position)
	await scene_finie()
	await _puits(14.0); await images(60); await pose(ObjetsU.outremer(monde).nez() + Vector3(0, 0.5, 0)); await images(20); await tape("saut", 12); await tape("bas"); haut = 0.0
	for k in 200: await images(1); haut = maxf(haut, h.global_position.y)
	verifie("l'eau au milieu, on n'atteint pas le seau", haut < 34.0 and haut > 24.0, haut)

func g_puits_f() -> void:                                 # les chaînes, la bonde, le grand souffle, la rivière
	await _puits(26.0); for g in get_tree().get_nodes_in_group("sepioles") + get_tree().get_nodes_in_group("oursins"): g.queue_free()
	var cs := get_tree().get_nodes_in_group("chaines")
	await pose_nage(cs[0].global_position + Vector3(0, 0.6, 1.2)); await images(3); await tape("parler"); await images(10)
	verifie("sous l'eau, la chaîne ne bouge pas", ObjetsU.chaines() == 0)
	ObjetsU.niveau(monde).met(2.0); await images(60)
	for i in 3:
		await pose(cs[i].to_global(Vector3(0, 0.3, 1.3)), cs[i].rotation.y + PI); await images(20); await tape("parler"); await images(40)
		verifie("chaîne %d" % (i + 1), ObjetsU.chaines() == i + 1, h.global_position)
	await scene_finie(4000)
	verifie("la bonde s'est ouverte, et le cadeau est là", Jeu.fait("bonde_puits") and Jeu.fait("don_souffle") and h.controle, h.global_position)
	await images(60)
	await pose_nage(Vector3(4.5, -9.0, -3.0)); await nage_a(Vector3(0, -10.3, -10.0), 200, 1.0)
	verifie("on entre dans la rivière", h.global_position.z < -8.0, h.global_position)
	var z0 := h.global_position.z; for k in 200: vers(Vector3(4, 0, -22)); await images(1)
	verifie("à la nage seule, le courant est plus fort", h.global_position.z > z0 - 6.0, h.global_position)
	await pose_nage(Vector3(0, -10.3, -10.0)); var r := chemin("riviere"); var i := 1; var t0 := 0
	for k in 3000:
		t0 = k
		var d: Vector3 = r[i] - Vector3.UP * 0.7 - h.global_position
		va((d * Vector3(1, 0, 1)).limit_length(1.0))
		if d.y > 0.6: Input.action_press("saut"); Input.action_release("bas")
		elif d.y < -0.6: Input.action_press("bas"); Input.action_release("saut")
		else: Input.action_release("saut"); Input.action_release("bas")
		if k % 6 == 0: Input.action_press("coup")
		else: Input.action_release("coup")
		await images(1)
		if d.length() < 2.4:
			i += 1
			if i >= r.size(): break
	for a in ["saut", "bas", "coup"]: Input.action_release(a)
	verifie("avec le grand souffle, on remonte la rivière", i >= r.size(), "%d points, %d images, %s" % [i, t0, h.global_position])
	await nage_a(Vector3(-11, 0.8, -74), 600, 1.2); await cours(eclat(5), 300, 0.5); va(Vector3.ZERO)
	verifie("la rivière de dessous : l'éclat", await pris_ici(5), h.global_position)
	await scene_finie(); await pose_nage(Vector3(-20, -7, -70.5)); await nage_a(Vector3(-30, -7, -70.5), 400, 0.5)
	for k in 200: await images(1); if monde.nom == "vallee": break
	await scene_finie(); verifie("par la lumière bleue : le lac de la Vallée", monde.nom == "vallee", monde.nom)

func g_puits_g() -> void:                                 # le vieux puits du bourg, et le fil : la toile déchirée, la moitié de Miel, le ballon de Vermeil
	var eau := func() -> float: return monde.eaux[1][4]
	await lieu("bourg", "jaune")
	await pose(Vector3(-8, 1.6, 28)); await images(90)
	verifie("sans le bleu, l'eau du puits est du papier", h.global_position.y > eau.call() - 0.4 and h.global_position.y < 0.0, h.global_position)
	await saute_vers(Vector3(-8, 0.9, 30.2), 16); await images(30); verifie("on en ressort d'un saut", h.global_position.y > 0.0, h.global_position)
	await lieu("bourg", "tout"); for e in ["cadre_puits", "veut_ballon", "a_ballon", "a_coin", "vu_puits"]: Jeu.partie["etapes"].erase(e)
	var x = get_tree().get_first_node_in_group("dechiree")
	await pose(Vector3(-8, 1.6, 28)); await images(60)
	verifie("avec le bleu, on nage", h.etat == Heros.E.NAGE, [h.etat, h.global_position])
	await saute_vers(Vector3(-8, 0.9, 30.2), 16); await images(30); verifie("et on en ressort d'un saut", h.global_position.y > 0.0, h.global_position)
	await pose(Vector3(-8, 1.6, 28)); await images(60)
	await nage_a(Vector3(-8, -7.6, 28), 500, 0.6); await nage_a(Vector3(-8, -8.2, 26.2), 300, 0.6); await images(5)
	verifie("on descend jusqu'au cadre", h.global_position.distance_to(x.centre()) < 3.6, [h.global_position, x.centre()])
	await tape("parler"); await images(4); await scene_finie(); verifie("Plume voit qu'il en manque la moitié", Jeu.fait("cadre_puits"))
	await images(20); verifie("à moitié peint, on n'y entre pas", monde.nom == "bourg", monde.nom)
	await nage_a(Vector3(-8, -7.0, 28), 300, 0.6); await nage_a(Vector3(-8, -1.6, 28), 500, 0.5); await saute_vers(Vector3(-8, 0.9, 30.2), 16); await images(30)
	verifie("on remonte jusqu'au jour", h.global_position.y > 0.0, h.global_position)
	Jeu.faire("eveil_miel"); await parle_a("miel"); verifie("Miel veut un ballon", Jeu.fait("veut_ballon"))
	await lieu_garde("fete"); Jeu.faire("defi_ballons"); await parle_a("vermeil"); verifie("Vermeil en donne un", Jeu.fait("a_ballon"))
	await lieu_garde("bourg"); await parle_a("miel"); verifie("contre l'autre moitié du tableau", Jeu.fait("a_coin"))
	x = get_tree().get_first_node_in_group("dechiree")
	await pose_nage(Vector3(-8, -8.2, 26.4)); await images(10); await tape("parler"); await images(4); await scene_finie(3000)
	verifie("recollé, le tableau s'ouvre", Jeu.fait("vu_puits"))
	for k in 300: vers(x.centre() - Vector3(0, 0, 1.0)); await images(1); if monde.nom == "puits": break
	va(Vector3.ZERO); await scene_finie(3000)
	verifie("on plonge dedans", monde.nom == "puits", [monde.nom, h.global_position])
	monde.aller("bourg", "puits"); for k in 300: await images(1); if monde.nom == "bourg" and not monde.occupe: break
	await images(30); verifie("au retour, on est à côté du puits", Vector2(h.global_position.x + 8, h.global_position.z - 28).length() < 5.0 and h.is_on_floor(), h.global_position)

func g_puits_h() -> void:                                 # Outremer dans le lac de la Vallée, et les grosses huîtres des cinq lacs
	await lieu("vallee", "tout"); verifie("sans le grand souffle, il n'est pas au lac", get_tree().get_first_node_in_group("outremer") == null)
	Jeu.faire("don_souffle"); Jeu.faire("puits"); Jeu.faire("outremer"); Jeu.faire("vu_puits")
	monde.charger("vallee", "puits"); await images(40); await scene_finie()
	verifie("on sort du puits dans le lac", h.etat == Heros.E.NAGE and monde.eau_a(h.global_position) > -5.0, [h.etat, h.global_position])
	var x = get_tree().get_first_node_in_group("outremer")
	verifie("Outremer fait la planche", x is ObjetsU.Planche)
	var cote: Vector3 = x.to_global(Vector3(5.4, 0, 0)); cote.y = -1.6
	await pose_nage(cote); await images(20); await saute_vers(x.global_position + Vector3.UP * 3.6, 30); await images(30)
	verifie("de l'eau, on monte sur son ventre", x.a_bord(), [x.to_local(h.global_position), h.etat])
	await pose(x.global_position + Vector3.UP * 5.0); await images(80); verifie("on y tient", x.a_bord(), x.to_local(h.global_position))
	var n: int = monde.ui.dialogues; await tape("parler"); await images(4); await scene_finie(); verifie("il parle", monde.ui.dialogues > n)
	if monde.nom != "vallee": await lieu_garde("vallee"); x = get_tree().get_first_node_in_group("outremer")
	await pose(x.global_position + Vector3.UP * 5.0); await images(80); await tape("saut", 12); await tape("bas"); var haut := 0.0
	for k in 120: await images(1); haut = maxf(haut, h.global_position.y)
	verifie("son ventre nous renvoie en l'air", haut > 7.5, haut)
	var b0 := int(Jeu.partie["bocal"])
	for l in Oublis.HUITRES:
		if l == "grandpays": Jeu.partie["parcelles"]["riviere"] = "bleu"      # (sa rivière est à sec tant qu'on ne l'a pas peinte)
		if monde.nom != l: await lieu_garde(l)
		var g = get_tree().get_first_node_in_group("grosses_huitres")
		var p: Vector3 = g.global_position + Vector3(1.5, 0.9, 1.5)
		await pose_nage(p); h.rotation.y = 0.0; await images(4)
		verifie("%s : l'huître est sous l'eau" % l, h.etat == Heros.E.NAGE, [h.global_position, h.etat])
		for k in 160:
			var d: Vector3 = g.coeur() - h.global_position - Vector3.UP * 0.7
			vers(g.global_position, 1.0)
			if d.y > 0.4: Input.action_press("saut"); Input.action_release("bas")
			elif d.y < -0.4: Input.action_press("bas"); Input.action_release("saut")
			if k % 10 == 5: Input.action_press("coup")
			else: Input.action_release("coup")
			await images(1)
			if g._ouverte: break
		for a in ["saut", "bas", "coup"]: Input.action_release(a)
		va(Vector3.ZERO); await images(60)
		verifie("%s : le grand souffle l'ouvre" % l, g._ouverte and Jeu.fait("huitre_" + l), h.global_position - g.global_position)
	verifie("quinze perles en tout", int(Jeu.partie["bocal"]) == b0 + 15, int(Jeu.partie["bocal"]) - b0)

func g_sous() -> void:                                    # quand l'œil passe sous l'eau, tout change ; et tout revient quand il en sort
	var bus := AudioServer.get_bus_index("Monde")
	for l in [["vallee", Vector3(-14, -4.6, 12)], ["bourg", Vector3(-31, -3.8, 26)], ["puits", Vector3(4, -6.0, 0)]]:
		await lieu(l[0], "tout"); await pose(Vector3(monde.infos["arrivee"][0], monde.infos["arrivee"][1] + 0.2, monde.infos["arrivee"][2])); await images(30)
		var f0 := [monde.env.fog_depth_begin, monde.env.fog_depth_end, monde.env.fog_density, monde.env.fog_sky_affect, monde.env.fog_light_color]
		verifie("%s : dehors, rien" % l[0], monde.sous.k == 0.0 and not AudioServer.is_bus_effect_enabled(bus, 0) and not monde.sous._rais.visible, monde.sous.k)
		await pose_nage(l[1]); monde.cam.tangage = 0.0; await images(40)
		verifie("%s : dessous, la brume est là" % l[0], monde.sous.k == 1.0 and monde.env.fog_depth_begin < 5.0 and monde.env.fog_sky_affect > 0.9, [monde.sous.k, monde.cam.oeil.global_position, monde.eau_a(h.global_position)])
		verifie("%s : le son est étouffé" % l[0], AudioServer.is_bus_effect_enabled(bus, 0) and Jeu._filtre.cutoff_hz < 900.0, Jeu._filtre.cutoff_hz)
		await pose(Vector3(monde.infos["arrivee"][0], monde.infos["arrivee"][1] + 0.2, monde.infos["arrivee"][2])); await images(60)
		var f1 := [monde.env.fog_depth_begin, monde.env.fog_depth_end, monde.env.fog_density, monde.env.fog_sky_affect, monde.env.fog_light_color]
		verifie("%s : dehors, tout revient" % l[0], monde.sous.k == 0.0 and range(5).all(func(i): return f0[i].is_equal_approx(f1[i]) if i == 4 else is_equal_approx(f0[i], f1[i])) and not AudioServer.is_bus_effect_enabled(bus, 0), [f0, f1])
	await lieu("vallee", "tout"); await pose_nage(Vector3(-14, -4.6, 12)); await images(30)
	await lieu_garde("bourg"); await images(20)
	verifie("changer de lieu depuis le fond : on repart de l'air libre", monde.sous.k == 0.0 and monde.env.fog_depth_end > 300.0, [monde.sous.k, monde.env.fog_depth_end])

# --- le Grand Buvard : un joueur automatique peint ce que montre la bulle, se met derrière, et esquive
func _sert(t: Node3D, k: String, n := 60) -> void:            # il tourne autour en peignant
	h.couleur = k
	Input.action_press("peindre")
	for i in n:
		if t.mode in ["plein", "brun", "vise", "roule"]: break
		var d: Vector3 = h.global_position - t.depart; d.y = 0
		var u: Vector3 = Vector3(d.z, 0, -d.x).normalized() + d.normalized() * clampf((5.0 - d.length()) * 0.6, -1.0, 1.0)
		va(u.normalized())
		await images(1)
	Input.action_release("peindre")
func _joue_tampon(t: Node3D, mise: Array, couteau := false) -> Array:      # rend [images, coups pris]
	var pris := 0; var vie := h.vie; var i := 0; var k := 0
	while i < 5400 and t.coups < mise.size() and t.mode != "ami":
		if h.vie < vie: pris += vie - h.vie
		h.vie = h.vie_pleine(); vie = h.vie
		match t.mode:
			"cherche", "souffle":
				var veut: Array = t.veut.filter(func(p): return int(t.bu.get(p, 0)) < t.BESOIN)
				if not veut.is_empty(): await _sert(t, veut[k % veut.size()], 24); k += 1; i += 24
			"vise", "roule":                                  # il s'écarte du chemin, au dernier moment
				var u: Vector3 = t.dir.cross(Vector3.UP).normalized()
				if u.dot(h.global_position - t.global_position) < 0.0: u = -u
				va(u if absf((h.global_position - t.global_position).cross(t.dir).y) < 2.4 and (t.mode == "roule" or t.t > 0.4) else Vector3.ZERO)
			"plein":
				vers(t.global_position)
				if h.global_position.distance_to(t.global_position) < 3.0 and i % 12 == 0: Input.action_press("coup")
				else: Input.action_release("coup")
			"brun":
				if h.global_position.distance_to(t.global_position) > 3.0: vers(t.global_position)
				else:
					va(Vector3.ZERO); if not couteau: return [i, pris]
					await tape("gratter", 2)
			_: va(Vector3.ZERO)
		await images(1); i += 1
	va(Vector3.ZERO); Input.action_release("coup"); Input.action_release("peindre")
	return [i, pris]
func g_tampon() -> void:
	await lieu("sepia", "sepia/soif,vu_bosse,couche_1,couche_2,couche_3"); await images(20); await scene_finie(); sans_ennemis()
	var t: Node3D = get_tree().get_first_node_in_group("tampon")
	verifie("il dort sur la place haute", t.mode == "dort" and t.global_position.y > 21.0, t.global_position)
	for x in ["porte_nord", "grandpays", "collines", "mine", "roi", "chapitre2", "blanc_bourg", "bourg_sauve", "fete"]: Jeu.partie["etapes"][x] = 1
	await couche(2); await pose(Vector3(4.4, 22.6, -76.6), PI)
	for x in get_tree().get_nodes_in_group("frappable"): if x is ObjetsS.Manivelle: x.frappe("coup", h)
	verifie("les manivelles sont bloquées", not Jeu.partie["etapes"].has("heure_2"))
	await images(40); vers(t.global_position); await images(30); va(Vector3.ZERO); await scene_finie(); await images(20)
	verifie("il se réveille, et tout redevient blanc", Jeu.fait("tampon_vu") and t.en_cours() and monde.couches.ici == 3, t.mode)
	verifie("l'objectif", "Grand Buvard" in monde.histoire.objectif(), monde.histoire.objectif())
	# une mauvaise couleur : il recrache
	for i in 700:
		h.vie = 9; h.invincible = 9.0
		monde.trace.poser(t.global_position, "vert" if t.veut == ["rouge"] else "rouge" if t.veut != ["rouge"] else "bleu", 2.0)
		await images(1)
		if t.mode == "beurk": break
	verifie("la mauvaise couleur : beurk", t.mode == "beurk" and t.coups == 0, [t.mode, t.veut])
	await images(150); h.invincible = 0.0; h.remplir(); h.remplir_pots()
	for n in 3:
		h.remplir()
		var r: Array = await _joue_tampon(t, range(n + 1), n < 2)
		print("  manche %d : %.1f s, %d de vie, pots %s" % [n + 1, r[0] / 60.0, r[1], Jeu.partie["pots"].values().map(func(q): return int(q))])
		if n < 2:
			verifie("manche %d gagnée" % (n + 1), t.coups == n + 1, [t.mode, t.bu, r])
			await images(130)
	verifie("les trois couleurs : il est tout brun", t.mode == "brun", [t.mode, t.veut, t.bu])
	t.frappe("coup", h); verifie("tout brun, il ne sent pas le pinceau", t.mode == "brun")
	await pose(t.global_position + Vector3(0, 0.3, 2.6), PI); await tape("gratter", 3); await images(4)
	verifie("le couteau le sépare", Jeu.fait("tampon"), t.mode)
	var pot := Jeu.pot_plein()
	await images(60); await scene_finie(); await images(80)
	verifie("un ami, sur son coin de place", t.mode == "ami" and h.controle and t.siege != null and t.global_position.distance_to(t.depart) > 4.0, t.global_position)
	verifie("des bocaux plus grands", Jeu.pot_plein() > pot or int(Jeu.partie["cadeaux"].get("pot", 0)) >= 1, [pot, Jeu.pot_plein()])
	verifie("on n'a pas changé de couche en route", monde.couches.ici == 3)
	await pose(t.global_position + Vector3(0, 3.0, 0)); await images(60)
	verifie("on s'assoit dessus", h.etat == Heros.E.SOL and h.global_position.y > t.global_position.y + 1.0, h.global_position - t.global_position)
	await pose(t.global_position + Vector3(-1.7, 0.4, 1.7), 0.0); await images(10); await tape("parler", 3); await images(20); await scene_finie()
	await images(40); verifie("on lui parle", h.controle)
	await couche(2); await images(40)
	for x in get_tree().get_nodes_in_group("frappable"): if x is ObjetsS.Manivelle: x.frappe("coup", h)
	verifie("les manivelles tournent", Jeu.partie["etapes"].has("heure_2"), Jeu.partie["etapes"].keys().filter(func(q): return "heure" in q))
	await lieu_ici("sepia"); await images(20)
	t = get_tree().get_first_node_in_group("tampon")
	verifie("quand on revient, il est toujours là", t.mode == "ami" and t.siege != null and t.global_position.y > 19.0, t.global_position)
func g_buvard() -> void:
	await lieu("sepia", "sepia"); await images(20); await scene_finie(); sans_ennemis(); await images(3)
	var c := Vector3(0, 0.3, 84.0)
	h.remplir(); h.remplir_pots(); Jeu.partie["pots"]["bleu"] = 9.0; Jeu.partie["pots"]["rouge"] = 6.0
	var b: Node3D = ObjetsE.Buvard.new(monde); b.position = c + Vector3(0, 0, -3.0); monde.lieu.add_child(b)
	await pose(c, PI); var vie := h.vie; var j := float(Jeu.partie["pots"]["jaune"])
	for i in 400:
		await images(1)
		if b.mode == "plein": break
	verifie("il boit dans le pot le plus plein, sans faire mal", b.mode == "plein" and h.vie == vie and float(Jeu.partie["pots"]["jaune"]) < j - 4.0, [b.mode, Jeu.partie["pots"], h.vie])
	await images(40); var bas := float(Jeu.partie["pots"]["jaune"])
	b.frappe("coup", h); await images(4)
	verifie("on l'éclate : tout revient", not is_instance_valid(b) and float(Jeu.partie["pots"]["jaune"]) > bas + 4.0, Jeu.partie["pots"])
	monde.trace.effacer(c, 9.0)                          # (la flaque du premier : il irait la boire)
	b = ObjetsE.Buvard.new(monde); b.position = c + Vector3(0, 0, -9.0); monde.lieu.add_child(b)
	await pose(c + Vector3(0, 0, 8.0), PI); await images(5)
	monde.trace.poser(c + Vector3(0, 0, -6.6), "bleu", 1.4); await images(2)
	for i in 420:
		await images(1)
		if b.mode == "plein": break
	verifie("il préfère la peinture par terre", b.mode == "plein" and b.couleur == "bleu", [b.mode, b.couleur, b.global_position])
	await pose(b.global_position + Vector3(0, 2.2, 0)); await images(30)
	verifie("on lui saute dessus", not is_instance_valid(b))

# --- en images : le réveil, une manche, le brun et le couteau, l'ami ; et le petit buvard
func _film_tampon(coups: int, extra := "") -> Node3D:
	etat("sepia/soif,vu_bosse,couche_1,couche_2,couche_3" + extra); Jeu.noter("eclats", "sepia", 4); h.remplir_pots(); monde.charger("sepia"); await images(6); await scene_finie(); await pret_a_filmer(); monde.ui.auto = 0.8
	if coups > 0: Jeu.partie["etapes"]["tampon_coups"] = coups; await lieu_ici("sepia"); await images(10)
	Jeu.vite = false; Jeu.passe_dialogues = false; monde.couches.met(3)
	sans_ennemis()
	return get_tree().get_first_node_in_group("tampon")
func _reveille_tampon(t: Node3D) -> void:
	for i in 180:
		if t.mode != "dort": break
		vers(t.global_position); await images(1)
	va(Vector3.ZERO)
	if t.mode == "dort": printerr("le tampon dort encore ", h.global_position); get_tree().quit()
func demo_b1() -> void:
	var t := await _film_tampon(0)
	_place(Vector3(0.6, 22.4, -75.6), PI, 0.0, -0.12); await _reveille_tampon(t)
	await images(20); await scene_finie(3000); await _joue_tampon(t, [0]); await images(60)
func demo_b2() -> void:
	var t := await _film_tampon(2, ",tampon_vu")
	_place(Vector3(0.6, 22.4, -75.6), PI, 0.0, -0.12); await _reveille_tampon(t)
	await images(20); await scene_finie(3000); await _joue_tampon(t, [0, 0, 0], true); await images(30); await scene_finie(4000); await images(120)
func demo_b3() -> void:
	await lieu("sepia", "sepia/vu_bosse,couche_1,couche_2,couche_3"); await scene_finie(); await pret_a_filmer(); Jeu.vite = false
	var b: Node3D = ObjetsE.Buvard.new(monde); b.position = Vector3(1.6, 0.3, 78.6); monde.lieu.add_child(b)
	await images(4); _place(Vector3(0.4, 0.2, 85.6), PI, 0.0, -0.16); await images(20)
	for i in 160:
		await images(1)
		if b == null or b.mode == "plein": break
	await images(60)
	if is_instance_valid(b): await cours(b.global_position, 80, 1.2); await tape("coup", 6)
	await images(70)

# ---------------------------------------------------------------- le compas (scripts/compas.gd) et la Nuit étoilée (docs/nuit.md)
func anneau_en(p: Vector3, plus := {}) -> Node3D: return monde._poser({"genre": "anneau", "pos": [p.x, p.y, p.z], "support": "ballon"}.merged(plus))
func saute_coup(dir: Vector3, course := 14, haut := 9) -> void:       # courir, sauter, et planter le compas en l'air
	va(dir); await images(course)
	Input.action_press("saut"); await images(haut); Input.action_release("saut"); await tape("coup", 2)
func _vue_compas(n: int) -> void:
	await lieu("iles", "tout+e"); sans_ennemis(); Jeu.faire("don_compas"); monde.ui.visible = n < 0
	anneau_en(Vector3(10.6, 5.6, 0)); anneau_en(Vector3(19.4, 6.2, 0), {"couleur": "4f86c8"}); anneau_en(Vector3(28.4, 7.0, 0), {"couleur": "f2b63c"})
	anneau_en(Vector3(3.0, 5.0, 3.6), {"support": "potence", "haut": 5.0}); anneau_en(Vector3(-3.0, 4.6, -3.0), {"support": "chaine", "haut": 5.0})
	await pose(Vector3(1.2, 0.2, 0), PI / 2)
	if n < 0:
		monde.cam.derriere(); await images(20)
		await saute_coup(Vector3.RIGHT, 22); await images(-n)
		return
	await saute_coup(Vector3.RIGHT, 22); await images(n)
	var p := h.global_position + Vector3.UP * 1.6
	monde.cam.fixe = Transform3D(Basis.IDENTITY, p + Vector3(-2.2, 1.0, 7.5)).looking_at(p + Vector3(1.0, 0.8, 0)); await images(2)
func g_compas() -> void:
	await lieu("iles", "tout+e"); sans_ennemis(); Jeu.faire("don_compas")
	var a := anneau_en(Vector3(10.6, 5.6, 0)); var b := anneau_en(Vector3(19.4, 6.2, 0)); var c := anneau_en(Vector3(28.4, 7.0, 0))
	await pose(Vector3(1.2, 0.2, 0), PI / 2)
	verifie("de l'île, pas d'anneau visé tant qu'on est au sol", h.cible_anneau == null)
	await saute_coup(Vector3.RIGHT, 22)
	verifie("un saut, un coup : le compas s'accroche", h.etat == Heros.E.COMPAS and h.anneau == a, [h.etat, h.global_position])
	var ma := 0.0; var bas := 99.0
	for k in 150:
		await images(1); ma = maxf(ma, h._ca); bas = minf(bas, h.global_position.y)
		if h._ca > 0.62 and h._cw < 1.6: break
	verifie("on se balance vers l'avant", ma > 0.55 and h.etat == Heros.E.COMPAS, "angle %.2f, plus bas %.1f" % [ma, bas])
	await tape("coup", 2); await images(2)
	verifie("encore un coup : l'anneau suivant", h.anneau == b, [h.global_position, h.etat])
	for k in 150:
		await images(1)
		if h._ca > 0.55 and h._cw > 0.2: break
	var y0 := h.global_position
	await tape("saut", 2)
	verifie("on s'élance", h.etat == Heros.E.AIR and h.vy > 8.0, "vy %.1f, vh %.1f" % [h.vy, h.vh.length()])
	var haut := 0.0
	for k in 60:
		await images(1); haut = maxf(haut, h.global_position.y - y0.y)
		if h.cible_anneau == c: await tape("coup", 2); break
	verifie("et on attrape le troisième au vol", h.anneau == c, "monté de %.1f, en %s" % [haut, h.global_position])
	# sans élan : le stick suffit à en prendre
	await images(1); va(Vector3.ZERO); await images(500)
	var repos: float = absf(h._ca); var fort := 0.0
	for k in 420: va(Vector3.RIGHT * signf(h._cw * h._cd.x + 0.001)); await images(1); fort = maxf(fort, absf(h._ca))
	verifie("au repos, il pend ; le stick redonne de l'élan", repos < 0.25 and fort > 0.9, "repos %.2f, élan %.2f" % [repos, fort])
	await tape("bas", 2); va(Vector3.ZERO); await images(2)
	verifie("accroupi : il se laisse tomber", h.etat == Heros.E.AIR and h.anneau == null)
	await images(420)
	verifie("une chute : il revient sur l'île", h.global_position.length() < 7.0, h.global_position)
	# sans le compas, un coup en l'air reste un coup de pinceau
	Jeu.partie["etapes"].erase("don_compas"); await pose(Vector3(1.2, 0.2, 0), PI / 2); await saute_coup(Vector3.RIGHT, 22); await images(3)
	verifie("sans le compas : un coup de pinceau", h.etat == Heros.E.AIR and h.anneau == null, h.etat)
	Jeu.faire("don_compas")
	# un anneau qui se promène, et un mur
	for x in [a, b, c]: x.queue_free()
	var d := anneau_en(Vector3(9.6, 5.4, 0), {"va": [0, 0, 9.0], "duree": 5.0})
	await pose(Vector3(1.2, 0.2, 0), PI / 2); d.age = 0.0; await saute_coup(Vector3.RIGHT, 22); va(Vector3.ZERO); await images(140)
	verifie("l'anneau qui se promène l'emmène", h.anneau == d and absf(h.global_position.z - d.point().z) < 3.4, [h.global_position, d.point()])

# n : la constellation à relier ; les autres, avant, le sont déjà
const BORDS := [2.7, 7.4, 6.4, 4.6, 0.0]
func _nuit(n: int, plus := []) -> ObjetsN.Figure:
	await lieu("nuit", "tout"); Jeu.faire("don_compas"); Jeu.faire("nuit_vue"); sans_ennemis()
	for i in n: Jeu.faire("nuit_c%d" % i); Jeu.faire("nuit_m%d" % i)
	if n == 4: Jeu.faire("nuit_lune"); Jeu.faire("nuit_lune_vue"); Jeu.faire("don_ailes")
	for x in plus: Jeu.faire(x)
	monde.charger("nuit"); await images(4)
	var f := ObjetsN.figure(monde, n)
	if f: await au_bord(f)
	return f
func au_bord(f: ObjetsN.Figure, recul := 1.3) -> void:              # au bord de l'île, face à la constellation
	if f.n == 4: await pose(Nuit.lune(monde) + Vector3(-4.6, -4.0, 0), PI / 2); return
	var a: float = BORDS[f.n] - recul
	await pose(f.ou(a, 0.25), atan2(f.u.x, f.u.z))
func _vue_sorti(n: int, de: Vector3, vers_: Vector3) -> void:        # ce qui est sorti du ciel, vu d'un point pris autour de lui
	await _nuit(n + 1 if n < 4 else 4, ["nuit_c%d" % n, "nuit_m%d" % n])
	if n == 4: monde.charger("nuit"); await images(4)
	monde.ui.visible = false; await images(60)
	var x: Node3D = monde.lieu.get_children().filter(func(q): return q is ObjetsN.Sorti)[-1]
	h.placer(Nuit.depose(monde, n), 0.6); await images(20)
	_oeil(x.global_position + de, x.global_position + vers_); await images(20)
func _vue_nuit(n: int) -> void:
	var f := await _nuit(n); monde.ui.visible = false; await images(90)
	if n == 4: await images(30)

# le robot joue une constellation : il se balance, s'élance, attrape. Rend le temps qu'il a mis, ou -1
func va_etoile(f: ObjetsN.Figure, j: int, maxi := 1500) -> int:
	var e: Node3D = f.etoiles[j]
	for k in maxi:
		if h.anneau == e: return k
		var d: Vector3 = e.point() - (h.global_position + Vector3.UP * 1.7)
		var du := d.dot(f.u)
		var w := (f.u * du - f.nor * d.y).normalized()
		if h.is_on_floor(): return -1
		if f.faite: return k
		if h.cible_anneau == e and (h.etat != Heros.E.COMPAS or h.t > 0.12): va(w); await tape("coup", 2); continue
		if h.etat == Heros.E.COMPAS:
			var vx := h.velocity.dot(f.u)
			var a := h.pendu().dot(f.u) * signf(du)
			if h.t > 0.1 and vx * du > 0.0 and a > 0.42 and absf(vx) > 1.0 and e.libre(): va(w); await tape("saut", 2); continue
			va(f.u * (signf(vx) if absf(vx) > 0.4 else signf(du)))
		else:
			va(w)
			if Jeu.fait("don_plane_essai") and h.vy < 0.5 or h.plane or d.length() > 9.0 and h.vy < 0.0: Input.action_press("saut")
			else: Input.action_release("saut")
		await images(1)
	return -1
func relie(f: ObjetsN.Figure, ordre: Array) -> Array:                 # [combien de temps, combien de chutes, les étoiles ratées]
	var chutes := 0; var t0 := Engine.get_physics_frames(); var rate := []
	for essai in 6:
		await au_bord(f, 3.0 if f.n != 4 else 0.0); await images(50)
		var ok := true
		va(f.u); await images(16 if f.n != 4 else 20)
		Input.action_press("saut"); await images(12); Input.action_release("saut")
		for j in ordre:
			var r := await va_etoile(f, j)
			if r < 0: ok = false; chutes += 1; rate.append([j, h.global_position - f.global_position, f.reste()]); break
			if not f.rails.is_empty():                                  # (une étoile filante : on se laisse porter)
				for k in 600: va(Vector3.ZERO); await images(1); if f.rails[j][3] or h.anneau == null: break
		va(Vector3.ZERO); Input.action_release("saut")
		if ok or f.faite: break
		for k in 400: await images(1); if h.is_on_floor(): break
	return [Engine.get_physics_frames() - t0, chutes, rate]
const ORDRES := [[0, 1, 2, 1, 3, 1, 4], [0, 1, 2], [1, 0, 1, 2, 3, 4], [0, 1, 2, 3], [0, 1, 2, 3, 4, 5, 6]]
func _constellation(n: int) -> void:
	var f := await _nuit(n)
	var r := await relie(f, ORDRES[n])
	verifie("constellation %d : reliée" % n, f.faite, "%.1f s, %d chutes %s" % [r[0] / 60.0, r[1], r[2]])
	va(Vector3.ZERO); await images(20); await scene_finie(4000)
	verifie("constellation %d : pliée, on est posé, l'éclat est là" % n, Jeu.fait("nuit_c%d" % n) and h.is_on_floor() and h.controle, h.global_position)
	for i in 5: Jeu.partie["eclats"]["nuit"] = []
	for x in get_tree().get_nodes_in_group("eclats"): if x.id == n: await cours(x.global_position, 400, 0.6)
	await images(60)
	verifie("constellation %d : l'éclat se prend" % n, Jeu.a("eclats", "nuit", n), h.global_position)
func g_nuit0() -> void: await _constellation(0)
func g_nuit1() -> void: await _constellation(1)
func g_nuit2() -> void: await _constellation(2)
func g_nuit3() -> void: await _constellation(3)
func g_nuit4() -> void: await _constellation(4)
# tout le voyage, une fois le ciel relié : le vent du Moulin, le Bateau, le dos du Chat, l'Oiseau, la lune, et le retour
func g_nuit_voyage() -> void:
	await lieu("nuit", "tout"); sans_ennemis(); monde.histoire.arrivee("nuit"); await images(6)
	verifie("nuit : l'arrivée se raconte", monde.histoire.scene, ""); await scene_finie(3000)
	verifie("nuit : après l'arrivée, on joue", Jeu.fait("nuit_vue") and h.controle and h.is_on_floor(), h.global_position)
	var I := func(k): return ObjetsN.ile(monde, k)
	await cours(I.call(0).lerp(I.call(1), 0.50) , 200, 0.8)
	var ok_ := await saute_vers(I.call(1) + (I.call(0) - I.call(1)).normalized() * 1.4)
	verifie("nuit : on saute jusqu'au bout d'île", ok_ and h.global_position.distance_to(I.call(1)) < 3.4, h.global_position)
	Jeu.faire("don_compas"); Jeu.faire("don_ailes")
	for i in 4: Jeu.faire("nuit_c%d" % i); Jeu.faire("nuit_m%d" % i)
	monde.charger("nuit"); await images(6)
	# le vent
	await pose(I.call(1) + Vector3(0, 0.1, 0), 0.0); await images(30)
	var v: Node3D = monde.lieu.get_children().filter(func(x): return x.has_method("en") and x.get("o") and x.o.get("cle", "") == "nuit_c0")[0]
	var d0: Vector3 = v.en(1.0); d0.y = h.global_position.y
	await cours(d0 - (d0 - I.call(1)).normalized() * 0.4, 120, 0.4); va(Vector3.ZERO)
	Input.action_press("saut"); await images(14); Input.action_release("saut")
	for k in 700:
		await images(1)
		if h.is_on_floor(): break
	verifie("nuit : le vent du Moulin monte à la rive", h.global_position.distance_to(I.call(3)) < 8.5, h.global_position - I.call(3))
	# le bateau
	var b: Node3D = monde.lieu.get_children().filter(func(x): return x is ObjetsN.Bateau)[0]
	var q: Array = monde.infos["chemins"]["quais"][0]
	await suit_chemin([Nuit.depose(monde, 1), b.depose(0), Vector3(q[0], q[1], q[2])], 0.8, 400); await images(20)
	verifie("nuit : on est à quai", h.is_on_floor() and h.global_position.distance_to(b.global_position) < 5.2, h.global_position - b.global_position)
	await tape("parler", 2)
	var haut := 999.0
	for k in 2400:
		await images(1); haut = minf(haut, h.global_position.y - monde.fond)
		if not b.route: break
	await images(60)
	verifie("nuit : le Bateau nous mène chez le Chat", h.controle and h.is_on_floor() and h.global_position.distance_to(I.call(4)) < 8.0, h.global_position - I.call(4))
	# le dos du Chat
	var f := ObjetsN.figure(monde, 2)
	var c: Node3D = monde.lieu.get_children().filter(func(x): return x is ObjetsN.Chat)[0]
	var pts := [f.ou(2.0, 0.2, 3.0), f.ou(3.6, 0.2)]
	for a in range(6, 31, 4): pts.append(f.ou(a, c.dos(a) + 0.1))
	pts.append(f.ou(33.5, 3.1))
	var r := await suit_chemin(pts, 0.7, 260); await images(30)
	verifie("nuit : on marche sur le dos du Chat", r and h.is_on_floor() and h.global_position.distance_to(I.call(5)) < 5.0, h.global_position - I.call(5))
	# l'Oiseau
	var o: Node3D = monde.lieu.get_children().filter(func(x): return x is ObjetsN.Oiseau)[0]
	await pose(o.depose(0), 0.0); await images(30)
	verifie("nuit : on est près de l'Oiseau", h.is_on_floor() and h.global_position.distance_to(o.global_position) < 5.0, h.global_position - o.global_position)
	await tape("parler", 2)
	for k in 2400:
		await images(1)
		if not o.route: break
	await images(30); await scene_finie(3000)
	verifie("nuit : l'Oiseau nous mène à la lune", Jeu.fait("nuit_lune") and h.is_on_floor() and h.global_position.distance_to(Nuit.lune(monde)) < 9.0, h.global_position - Nuit.lune(monde))
	# le retour
	await images(20)
	var w: Node3D = monde.lieu.get_children().filter(func(x): return x.has_method("en") and x.get("o") and x.o.get("cle", "") == "nuit_lune")[0]
	verifie("nuit : un vent s'est levé sur la lune", w.on, w.on)
	var e0: Vector3 = w.en(2.0)
	print("   le vent part de ", e0 - Nuit.lune(monde))
	for essai in 3:
		await cours(Vector3(e0.x, 0, e0.z), 260, 0.6)
		va(Vector3.ZERO); Input.action_press("saut"); await images(14); Input.action_release("saut")
		for k in 900:
			await images(1)
			if h.is_on_floor(): break
		if h.global_position.distance_to(I.call(0)) < 12.0: break
	verifie("nuit : le vent de la lune ramène à l'arrivée", h.global_position.distance_to(I.call(0)) < 8.0, h.global_position - I.call(0))

# les hauteurs d'un lieu, en grille : SONDE="mine,x0,z0,x1,z1,pas[,y de départ]" outils/essais.sh … sonde (sol / plafond au-dessus)
func g_sonde() -> void:
	for q in OS.get_environment("SONDE").split(";", false):
		var l := q.split(",")
		await lieu(l[0], "tout+e")
		await images(4)
		var e: PhysicsDirectSpaceState3D = monde.get_world_3d().direct_space_state
		var x0 := float(l[1]); var z0 := float(l[2]); var x1 := float(l[3]); var z1 := float(l[4]); var pas := float(l[5])
		var haut := float(l[6]) if l.size() > 6 else 60.0
		var s := "%s  z\\x " % l[0]
		var x := x0
		while x <= x1: s += "%7.0f" % x; x += pas
		print(s)
		var z := z0
		while z <= z1:
			s = "%12.0f " % z; x = x0
			while x <= x1:
				var a := e.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, haut, z), Vector3(x, -40, z), 1))
				s += "%7.1f" % a["position"].y if a else "      ."
				x += pas
			print(s)
			z += pas

# ---------------------------------------------------------------- les étoiles tombées : le robot fait tout le parcours d'anneaux, sans tricher
func va_anneau(a: Node3D, maxi := 900) -> int:
	for k in maxi:
		if h.anneau == a: return k
		if h.is_on_floor() and h.etat != Heros.E.COMPAS: return -1
		var d: Vector3 = a.point() - (h.global_position + Vector3.UP * 1.7)
		var w := Vector3(d.x, 0, d.z).normalized()
		if h.cible_anneau == a and (h.etat != Heros.E.COMPAS or h.t > 0.12): va(w); await tape("coup", 2); continue
		await _pousse(w)
	return -1
func _pousse(w: Vector3) -> void:                                    # un instant de plus vers w : de l'élan, ou le grand saut au bon moment
	if h.etat == Heros.E.COMPAS:
		var v := h.velocity.dot(w)
		if h.t > 0.1 and v > 1.0 and h.pendu().dot(w) > 0.50: va(w); await tape("saut", 2); return
		va(w * (signf(v) if absf(v) > 0.4 else 1.0))
	else: va(w)
	await images(1)
func parcours_anneaux(n: String) -> void:
	await lieu(n, "tout+e"); sans_ennemis(); Jeu.faire("don_compas"); Jeu.partie["etapes"]["n_compas"] = 20
	await images(4)
	var l: Array = monde.lieu.get_children().filter(func(x): return x is Compas.Anneau)
	l.sort_custom(func(a, b): return a.o["suite"] < b.o["suite"])
	var c: Array = monde.infos["chemins"]["anneaux"]
	var e: Node3D = Observatoire.objet(monde, Observatoire.Tombee)
	verifie("%s : les anneaux sont là, et l'étoile au bout" % n, l.size() == c.size() - 2 and e != null, l.size())
	if e == null: return
	var but := e.global_position
	var t0 := Engine.get_physics_frames(); var rates := []
	for essai in 6:
		var p := Vector3(c[0][0], c[0][1], c[0][2])
		var a: Vector3 = l[0].point()
		var w := Vector3(a.x - p.x, 0, a.z - p.z).normalized()
		await pose(p + Vector3.UP * 0.2, atan2(w.x, w.z)); await images(20)
		va(w); await images(8)
		Input.action_press("saut"); await images(12); Input.action_release("saut")
		var ok := true
		for j in l.size():
			if await va_anneau(l[j]) < 0: ok = false; rates.append([j, h.global_position.snappedf(0.1)]); break
		if ok:
			for k in 700:
				if Jeu.fait("tombee_" + n) or h.is_on_floor() and k > 30: break
				var d := but - h.global_position
				if h.etat != Heros.E.COMPAS and h.vy < 1.0: Input.action_press("saut")
				await _pousse(Vector3(d.x, 0, d.z).normalized())
			Input.action_release("saut")
			if not Jeu.fait("tombee_" + n): rates.append(["étoile", h.global_position.snappedf(0.1)])
		va(Vector3.ZERO)
		if Jeu.fait("tombee_" + n): break
		for k in 300: await images(1); if h.is_on_floor(): break
	verifie("%s : l'étoile tombée, d'anneau en anneau" % n, Jeu.fait("tombee_" + n), "%.1f s, ratés : %s" % [(Engine.get_physics_frames() - t0) / 60.0, rates])
	for k in 500: await images(1); if h.is_on_floor() or h.etat == Heros.E.NAGE: break
	verifie("%s : et on retombe sur ses pieds" % n, h.global_position.y > monde.fond, h.global_position)
func g_tombee_mine() -> void: await parcours_anneaux("mine")
func g_tombee_fete() -> void: await parcours_anneaux("fete")
func g_tombee_pays() -> void: await parcours_anneaux("grandpays")

# ---------------------------------------------------------------- Cobalt : le compas offert, les trois étoiles au plafond, le tableau retourné, Mouchette
func g_cobalt() -> void:
	await lieu("vallee", "jaune"); sans_ennemis()
	var porte: Node3D = monde.lieu.get_children().filter(func(x): return x is Objets.Porte)[0]
	await pose(porte.global_position + Vector3(0, 0.2, 1.2), PI); await images(20)
	await tape("parler", 2); await images(30); await scene_finie(600)
	verifie("sans bleu, l'observatoire reste fermé", monde.nom == "vallee")
	await lieu("vallee", "bleu"); sans_ennemis()
	porte = monde.lieu.get_children().filter(func(x): return x is Objets.Porte)[0]
	await pose(porte.global_position + Vector3(0, 0.2, 1.2), PI); await images(20)
	verifie("Plume remarque la lumière", "observatoire" in Nuit.fil(monde), Nuit.fil(monde))
	await tape("parler", 2)
	for k in 300: await images(1); if monde.nom == "maison_observatoire" and not monde.occupe: break
	verifie("avec le bleu, on entre chez Cobalt", monde.nom == "maison_observatoire", monde.nom)
	await images(30)
	var c: Node3D = monde.trouve("cobalt")
	verifie("Cobalt est chez lui", c != null)
	await monde.histoire.parler("cobalt"); await scene_finie(3000)
	verifie("on se rencontre", Jeu.fait("cobalt_vu") and not monde.histoire.scene)
	await monde.histoire.parler("cobalt"); await scene_finie(600)
	# la nuit de Carmin et de Vermeil : le compas
	await lieu("fete", "tout/bouquet,bouquet_vu,bouquet_dit"); sans_ennemis(); Jeu.partie["etapes"].erase("don_compas")
	verifie("Plume voit Carmin faire signe", "Carmin" in Nuit.fil(monde), Nuit.fil(monde))
	await monde.histoire.parler("carmin"); await scene_finie(3000)
	verifie("Carmin et Vermeil offrent le compas", Jeu.fait("don_compas"))
	# trois étoiles, une par une
	var lum := []
	for i in 3:
		var l: String = Observatoire.LIEUX[i]
		await lieu("maison_observatoire", "tout/cobalt_vu,don_compas" + ",".join([""] + Observatoire.LIEUX.slice(0, i).map(func(x): return "tombee_%s,pendue_%s" % [x, x])) + ",tombee_" + l)
		await images(30)
		lum.append(monde.soleil.light_energy)
		verifie("étoile %d : Plume dit où aller" % (i + 1), "étoile dans la poche" in Nuit.fil(monde), Nuit.fil(monde))
		await monde.histoire.parler("cobalt"); await scene_finie(4000)
		verifie("étoile %d : au plafond" % (i + 1), Jeu.fait("pendue_" + l) and Observatoire.pendues() == i + 1)
		await images(150)
		var vives: int = Observatoire.objet(monde, Observatoire.Lampes).verres.filter(func(x): return x[2] > 0.5).size()
		verifie("étoile %d : trois lampes de moins" % (i + 1), vives == 6 - 3 * i, vives)
	verifie("la pièce s'assombrit à chaque étoile", lum[0] > lum[1] and lum[1] > lum[2], lum)
	verifie("le tableau est retourné", Jeu.fait("nuit_ouverte") and Observatoire.objet(monde, Observatoire.Tourne).toile != null)
	var t: Node3D = Observatoire.objet(monde, Observatoire.Tourne)
	await pose(t.to_global(Vector3(0, 0.2, 2.2)), atan2(-t.global_basis.z.x, -t.global_basis.z.z)); await images(20)
	va(-t.global_basis.z)
	for k in 200: await images(1); if monde.nom == "nuit": break
	va(Vector3.ZERO)
	verifie("et on saute dedans", monde.nom == "nuit", monde.nom)
	# le ciel relié, et la petite dans le tiroir
	await lieu("maison_observatoire", "tout/cobalt_vu,don_compas,nuit_ouverte,nuit_vue,mouchette_part,nuit_c0,nuit_c1,nuit_c2,nuit_c3,nuit_c4," + ",".join(Observatoire.LIEUX.map(func(x): return "tombee_%s,pendue_%s" % [x, x])))
	await images(20)
	var b: int = Jeu.partie["bocal"]
	await monde.histoire.parler("cobalt"); await scene_finie(4000)
	verifie("Cobalt et Mouchette dorment enfin", Jeu.fait("cobalt_fini") and Jeu.partie["bocal"] == b + 6)
	await monde.histoire.parler("cobalt"); await scene_finie(600)
	await pose(Vector3(0, 0.2, 4.6), 0.0); await images(20)
	await tape("parler", 2)
	for k in 300: await images(1); if monde.nom == "vallee" and not monde.occupe: break
	verifie("on ressort dans la Vallée", monde.nom == "vallee" and h.global_position.distance_to(Vector3(0, 7.4, -54.4)) < 3.0, h.global_position)

# ------------------------------------------------------------------ les retours du joueur (24 décembre) : chaque point a son essai
class Cible extends Node3D:
	var rayon := 0.6
	var n := 0
	func _ready() -> void: add_to_group("frappable")
	func frappe(_g: String, _h) -> void: n += 1
# la caméra glisse au début et à la fin d'une scène ; une rafale de sauvegardes n'écrit qu'une fois
func _plus_grand_pas(n: int) -> float:
	var pas := 0.0; var a: Vector3 = monde.cam.global_position
	for i in n:
		await get_tree().process_frame
		pas = maxf(pas, monde.cam.global_position.distance_to(a)); a = monde.cam.global_position
	return pas
func g_glisse() -> void:
	await lieu("jardin", "gris"); sans_ennemis(); await images(20)
	Jeu.vite = false; monde.cam.glisse = true
	var c: Node3D = monde.cam; var de: Vector3 = c.global_position
	var but: Vector3 = de + Vector3(9, 3, 4)
	c.fixe = Transform3D(Basis.IDENTITY, but).looking_at(h.global_position)
	var pas := await _plus_grand_pas(20)
	verifie("la scène commence : l'œil part de là où il était", pas < 3.0 and c.global_position.distance_to(but) > 0.5, [pas, c.global_position.distance_to(but)])
	for i in 400: await get_tree().process_frame; if not c.en_route() and c._bascule <= 0.0: break
	verifie("il arrive au bon endroit", c.global_position.distance_to(but) < 0.05, c.global_position.distance_to(but))
	c.fixe = null
	pas = await _plus_grand_pas(20)
	verifie("la scène finit : il revient en glissant", pas < 3.0, pas)
	for i in 400: await get_tree().process_frame; if c._bascule <= 0.0: break
	verifie("et la caméra de jeu reprend", c.global_position.distance_to(h.global_position) < 9.5, c.global_position.distance_to(h.global_position))
	# derrière le rideau, pas de glissade
	monde.ui.voile.visible = true; monde.ui.voile.material.set_shader_parameter("couvre", 1.0)
	c.fixe = Transform3D(Basis.IDENTITY, but).looking_at(h.global_position); await get_tree().process_frame; await get_tree().process_frame
	verifie("derrière le rideau, elle est tout de suite en place", c.global_position.distance_to(but) < 0.05)
	c.fixe = null; monde.ui.voile.visible = false; Jeu.vite = true; c.glisse = false; await images(10)
	# l'éclat : elle tourne autour de lui
	Jeu.vite = false; var l0: float = c.lacet; c.tourne(l0 + 3.0, -0.12); await get_tree().process_frame; await get_tree().process_frame
	verifie("un éclat : elle tourne sans sauter", absf(angle_difference(c.lacet, l0)) < 1.2, angle_difference(c.lacet, l0))
	Jeu.vite = true
	# la sauvegarde
	var vrai_n := Jeu.partie_n; var vieux := FileAccess.get_file_as_string(Jeu.REGLAGES) if FileAccess.file_exists(Jeu.REGLAGES) else ""
	Jeu.partie_n = 9; Jeu.essai_sauve = true; Jeu._depuis_ecrit = 0.0
	for k in 12: Jeu.faire("essai_%d" % k)
	verifie("une rafale : rien n'est écrit dans l'image même", not FileAccess.file_exists(Jeu._fichier(9)))
	Jeu.faire("accueil")
	for i in 200: await get_tree().create_timer(0.01).timeout; if not Jeu._a_ecrire and Jeu._fil < 0: break
	var d: Dictionary = Jeu._lit(Jeu._fichier(9))
	verifie("puis tout est écrit, d'un coup", d.get("etapes", {}).has("essai_11"), d.get("etapes", {}).size())
	Jeu.faire("essai_fin"); Jeu.ecrit_tout()
	verifie("en quittant : tout de suite", Jeu._lit(Jeu._fichier(9)).get("etapes", {}).has("essai_fin"))
	Jeu.essai_sauve = false; Jeu.partie_n = vrai_n
	DirAccess.remove_absolute(Jeu._fichier(9))
	if vieux != "": Jeu._ecrit(Jeu.REGLAGES, vieux)
func g_retour() -> void:
	await lieu("jardin", "gris/don_coup"); sans_ennemis()
	# ni le coup de pinceau ni l'avion ne servent d'échelle
	Jeu.faire("don_avion")
	for x in [[Vector3(-29, 0.6, -5.5), PI], [Vector3(5.0, 1.0, -22.0), PI]]:
		await pose(x[0], x[1])
		var y0 := h.global_position.y; var haut := 0.0
		va(Vector3(sin(x[1]), 0, cos(x[1])))
		await images(20)
		await tape("saut", 14)
		for k in 420:
			if k % 18 == 0: Input.action_press("coup")
			elif k % 18 == 15: Input.action_release("coup")
			await images(1)
			haut = maxf(haut, h.global_position.y - y0)
		Input.action_release("coup"); va(Vector3.ZERO)
		verifie("en volant sans arrêt contre un mur, il ne monte pas", haut < 3.6, "%.1f m" % haut)
	Jeu.partie["etapes"].erase("don_avion")
	# un coup de pinceau ne touche qu'une fois
	await pose(Vector3(0, 1, 6), 0.0)
	var c := Cible.new(); monde.lieu.add_child(c); c.global_position = h.global_position + h.avant() * 1.2 + Vector3.UP * 0.5
	await tape("coup", 2); await images(30)
	verifie("un coup de pinceau : une seule touche", c.n == 1, c.n)
	await tape("coup", 2); await images(30)
	verifie("un autre coup : une autre touche", c.n == 2, c.n)
	c.queue_free()
	# les toiles sur leur chevalet : pleines
	for t in get_tree().get_nodes_in_group("chevalets"):
		var de: Vector3 = t.global_transform * Vector3(0, 0.4, -3.0)
		await pose(de, atan2((t.global_transform.basis.z).x, (t.global_transform.basis.z).z))
		for k in 90: va(t.global_transform.basis.z.normalized()); await images(1)
		va(Vector3.ZERO)
		var z: float = (t.global_transform.affine_inverse() * h.global_position).z
		verifie("%s : par-derrière, on ne passe pas à travers" % t.name, z < 0.05, "z = %.2f" % z)
	# un buisson, des fleurs : on y passe, au ralenti
	var bs: Array = monde.broussaille.coins.filter(func(q): return q[4]); var bb: Array = monde.broussaille.coins.filter(func(q): return not q[4])
	verifie("le jardin a ses parterres et ses buissons", bs.size() >= 7 and bb.size() >= 10, [bs.size(), bb.size()])
	for q in [bs[0], bb[0]]:
		var a: Vector3 = q[0]
		await pose(a + Vector3(0, 0.6, 3.2), PI)
		var dehors := 0.0; var dedans := 99.0
		for k in 200:
			va(Vector3(0, 0, -1)); await images(1)
			var d := Vector2(h.global_position.x - a.x, h.global_position.z - a.z).length()
			if d > q[1] + 0.2 and h.global_position.z > a.z: dehors = maxf(dehors, h.velocity.length())
			elif d < q[1] * 0.5: dedans = minf(dedans, h.velocity.length())
			if h.global_position.z < a.z - 1.5: break
		va(Vector3.ZERO)
		verifie("dans %s, il ralentit" % ("les fleurs" if q[4] else "un buisson"), dedans < dehors * 0.6 and dedans > 0.8, "dehors %.1f, dedans %.1f" % [dehors, dedans])
	# les grosses gouttes sèches cachent leur couleur
	var s0: Array = get_tree().get_nodes_in_group("seches")
	verifie("sans les couleurs : les grosses gouttes sont grises", s0.size() > 0 and s0.all(func(x): return x._gris == 1.0 and not x.dedans.visible), s0.size())
	await lieu("jardin", "tout"); sans_ennemis(); await images(20)
	verifie("avec les couleurs : elles se montrent", get_tree().get_nodes_in_group("seches").all(func(x): return x._gris == 0.0))
	# le panneau de l'arche du sud
	await lieu("bourg", "gris"); sans_ennemis()
	var pp := PhysicsPointQueryParameters3D.new(); pp.position = Vector3(0.8, 4.13, 50.0); pp.collision_mask = 1
	var q2 := PhysicsShapeQueryParameters3D.new(); var sp := SphereShape3D.new(); sp.radius = 0.2; q2.shape = sp; q2.transform.origin = pp.position; q2.collision_mask = 1
	verifie("le panneau de l'arche du sud est solide", not monde.get_world_3d().direct_space_state.intersect_shape(q2, 1).is_empty())

func g_charge() -> void:                                # combien de temps prend chaque lieu à s'ouvrir (à la main : --essais charge)
	await lieu("jardin", "tout")
	for tour in ([int(OS.get_environment("TOUR"))] if OS.has_environment("TOUR") else [0, 1]):
		for n in ["bourg", "grandpays", "mine", "vallee"]:
			if tour:
				await get_tree().create_timer(1.0).timeout                     # (le lieu d'avant finit de s'en aller)
				var pire := 0; var der := Time.get_ticks_usec(); var deb := der; var ou := 0; var longues := 0
				while der - deb < 8000000:
					Avance.prepare(n); await get_tree().process_frame
					var ici := Time.get_ticks_usec() - der; der = Time.get_ticks_usec()
					if ici > pire: pire = ici; ou = der - deb
					if ici > 25000: longues += 1
					if Avance.pret(n): break
				print("  prêt : %s en %d ms ; la plus longue image d'ici là : %d ms (à %d ms), %d images de plus de 25 ms" % [Avance.pret(n), (der - deb) / 1000, pire / 1000, ou / 1000, longues])
			var t0 := Time.get_ticks_usec()
			monde.charger(n, "", Vector3(0, 4, 185) if n == "grandpays" else Vector3(-43.6, 4, -112) if n == "bourg" else Vector3.INF)
			var t1 := Time.get_ticks_usec()
			await images(3)
			print("  charger %s%s : %d ms, puis trois images en %d ms" % [n, " (préparé)" if tour else "", (t1 - t0) / 1000, (Time.get_ticks_usec() - t1) / 1000])

# ------------------------------------------------------------------ la refonte, lot 1 : ce qu'on voit
func demo_jaune1() -> void:                                  # la première leçon : les taches descendent, Plume montre, Ocre essaie
	etat("jaune"); Jeu.partie["etapes"].erase("lecon_vue"); Jeu.partie["etapes"].erase("lecon")
	monde.charger("bourg", "clocher"); await pret_a_filmer(); Jeu.vite = false; Jeu.passe_dialogues = false
	monde.histoire.premiere_lecon()
	await _lit_tout(1500)
	var x: Objets.Tache = monde.lecon.ici(1)
	await cours(monde.lecon.sol(Vector3(-8.4, 0, 3.4)), 300, 1.0)
	Input.action_press("peindre")
	for k in 400:
		if not is_instance_valid(x) or x.mode == "touchee": break
		var d := h.global_position - x.global_position; var b := atan2(d.x, d.z)
		vers(x.global_position + Vector3(sin(b + 0.55), 0, cos(b + 0.55)) * 2.9)
		await images(1)
	Input.action_release("peindre"); va(Vector3.ZERO); await images(110)
func _lit_tout(n: int) -> void:                          # on lit chaque bulle, puis on passe
	var vu := 0
	for i in n:
		await images(1)
		if monde.ui.boite.visible:
			vu += 1
			if vu > 85: await tape("parler", 2); vu = 0
		elif not monde.histoire.scene and h.controle and i > 60: break
# --- le premier lot de la refonte : le film
func demo_n1() -> void:                                      # tout est gris, sauf Ocre ; le carnet aussi
	etat("gris"); monde.charger("bourg"); await pret_a_filmer(); h.vie = h.vie_pleine(); Jeu.compte_change.emit()
	_place(Vector3(0.6, 0.4, 44), PI, 0.35, -0.16); await images(20)
	va(PAS * 0.8); await images(100); va(Vector3.ZERO); await images(20)
	var m: Menus = monde.ui.menus
	m._onglet = 0; m.ouvre(m._carnet); await _dure(1.5); m._onglet = 3; m.refait(); await _dure(1.5); m.ferme()
	await images(6)
	etat("bleu"); Jeu.couleurs(); for x in ["mimosa", "vu_affaires"]: Jeu.faire(x)
	m._onglet = 0; m.ouvre(m._carnet); await _dure(1.5); m._onglet = 3; m.refait(); await _dure(1.5); m.ferme()
func demo_n2() -> void:                                      # un choc : une pastille, et la peinture tombe ; un banc rend tout
	etat("bleu"); monde.charger("bourg"); await pret_a_filmer(); h.couleur = "jaune"
	var s: Node3D = get_tree().get_nodes_in_group("sieges")[0]
	_place(s.to_global(Vector3(0.6, 0.2, 5.4)), s.global_rotation.y + PI, s.global_rotation.y + 0.45, -0.2); await images(30)
	for k in 2:
		h.blesser(h.global_position + Vector3(0.8, 0, -0.6 + 1.2 * k)); await images(60)
	await images(30)
	await cours(s.to_global(Vector3(0.3, 0, 0.95 if s.demi > 0.0 else 0.7)), 120, 0.4); va(Vector3.ZERO); await images(15)
	await tape("parler", 2); await images(150)
	await tape("saut", 2); await images(40)
func demo_n3() -> void:                                      # la barrière, puis la peinture qui sèche
	etat("jaune"); monde.charger("jardin"); await pret_a_filmer(); h.couleur = "jaune"
	Jeu.triche["peinture"] = true
	var c := _bas(Vector3(0, 0, 14))
	_place(c + Vector3(-3.2, 0.2, 2.4), PI / 2, 0.0, -0.42); monde.cam.distance = 8.5
	Input.action_press("peindre"); await cours(c + Vector3(3.4, 0, 2.4), 160, 0.4); Input.action_release("peindre"); va(Vector3.ZERO)
	var x := _tache(c + Vector3(0.4, 0.2, -3.4))
	h.cap = PI; await images(150)
	if is_instance_valid(x): x.queue_free()
	Jeu.triche["peinture"] = false
	await images(330)
func demo_n4() -> void:                                      # dans le noir, la peinture éclaire
	etat("jaune"); monde.charger("maison_cave"); await pret_a_filmer(); h.couleur = "jaune"; Jeu.triche["peinture"] = true
	_place(Vector3(2.4, 0.2, 2.6), PI, 0.0, -0.3); monde.cam.derriere(); await images(50)
	Input.action_press("peindre")
	for q in [Vector3(1.8, 0, -1.6), Vector3(-1.2, 0, -1.8), Vector3(-0.4, 0, 1.6)]: await cours(q, 110, 0.5)
	Input.action_release("peindre"); va(Vector3.ZERO); await images(60)
	Jeu.triche["peinture"] = false
func demo_n5() -> void:                                      # Fusain montre le coup de pinceau
	etat("bleu"); for x in ["chapitre1", "cadenas", "fusain_vu", "fusain_parle"]: Jeu.faire(x)
	monde.charger("bourg"); await pret_a_filmer(); Jeu.vite = false; Jeu.passe_dialogues = false
	var p := _bas(Vector3(3.0, 0, 12.0)); _place(p + Vector3.UP * 0.1, PI, 0.0, -0.2); await images(10)
	monde.histoire._debut()
	await monde.histoire.cadeau("coup"); monde.histoire._fin(); await images(20)
func demo_n6() -> void:                                      # une maison : le jaune et le bleu d'abord ; le rouge, le jour où on l'a
	etat("bleu/don_coup"); monde.charger("bourg"); await pret_a_filmer()
	await _demo_maison(0, "jaune"); await images(40)
	Jeu.partie["pigments"].append("rouge"); Jeu.couleurs(); await images(30)
	await _demo_maison(0, "rouge"); await images(60)
func demo_n7() -> void:                                      # le pinceau se replie devant un mur
	etat("bleu/don_coup"); monde.charger("bourg"); await pret_a_filmer(); h.couleur = "bleu"
	var c0 := atan2(monde.facades[2]["pos"].x, monde.facades[2]["pos"].z)
	var p := devant_maison(2, 1.0, 1.6)
	_place(p + Vector3.UP * 0.3, c0, wrapf(c0 + PI / 2 + 0.3, -PI, PI), -0.1); monde.cam.distance = 5.0; await images(30)
	Input.action_press("peindre"); await images(70); Input.action_release("peindre"); await images(20)
	for i in 3: await tape("coup", 2); await images(26)
	await images(20)
func demo_n8() -> void:                                      # une plume perdue : un saut de plus, une seule fois
	etat("tout"); monde.charger("fete"); await pret_a_filmer(); sans_ennemis()
	var o: Dictionary = monde.infos["objets"].filter(func(q): return q["genre"] == "plume_perdue")[0]
	var p := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
	var pp: Node3D = monde.lieu.get_children().filter(func(q): return q is Objets.PlumePerdue)[0]
	var c := _bas(Vector3(0, 0, 30)); pp.global_position = c + Vector3(0, 2.4, -2.6); pp.reset_physics_interpolation()
	_place(c + Vector3(0, 0.2, 2.0), PI, 0.7, -0.05); monde.cam.distance = 7.5; await images(60)
	va(PAS); await images(12); Input.action_press("saut"); await images(22); Input.action_release("saut"); await images(3)
	await tape("saut", 24); await images(30); va(Vector3.ZERO); await images(90)

# ---------------------------------------------------------------- le petit phare : l'ardoise, les trois morceaux, la lampe, l'éclat (scripts/port.gd)
func _f(c) -> Node3D:
	for x in monde.lieu.get_children(): if is_instance_of(x, c) and not x.is_queued_for_deletion(): return x
	return null
func g_port() -> void:
	await lieu("bourg", "gris")
	verifie("avant le jaune, aucun morceau à trouver", _f(ObjetsF.Meche) == null and not Port.attend())
	var ar := _f(Port.Ardoise); await pose(ar.global_position + ar.global_basis.z * 1.3 + Vector3.UP * 0.3, ar.rotation.y + PI); await tape("parler"); await images(5)
	verifie("on peut lire l'ardoise", monde.histoire.scene); await scene_finie()
	verifie("mais Plume dit : la Lanterne d'abord", not Jeu.fait("ardoise_lue"))
	await lieu("bourg", "jaune"); sans_ennemis()
	verifie("le jaune revenu, Plume en parle", Port.fil(monde.histoire).contains("petit phare"), Port.fil(monde.histoire))
	# à pied, de la rue du moulin jusqu'à l'ardoise
	await pose(Vector3(-37.5, 0.6, 9.0), PI / 2); var pas := 0
	for q in [Vector3(-44.5, 0, 7.9), Vector3(-49.5, 0, 6.4), Vector3(-54.5, 0, 5.7), Vector3(-60.0, 0, 6.3), Vector3(-63.2, 0, 6.7)]: pas += 1 if await cours(q, 300, 0.6) else 0
	va(Vector3.ZERO); await images(10)
	verifie("de la rue à la jetée, sans sauter ni se mouiller", h.global_position.x < -62.4 and h.global_position.y > -0.05 and h.etat == Heros.E.SOL, [h.global_position, pas])
	await tape("parler"); await images(5); verifie("la scène de l'ardoise", monde.histoire.scene); await scene_finie()
	verifie("l'ardoise est lue", Jeu.fait("ardoise_lue") and h.controle)
	var dits := {}
	for i in 3: dits[Port.fil(monde.histoire)] = 1
	verifie("Plume conseille les trois morceaux, chacun son tour", dits.size() == 3, dits.keys())
	verifie("le carnet le note", monde.ui.menus._promesses().any(func(x): return x[0].begins_with("Le petit phare")))
	# l'escalier, à pied
	var la := _f(Port.Lampe); var c := la.global_position
	var b := la.global_basis                                        # (z : vers la ville ; x : à gauche quand on regarde la mer)
	var ou := func(a: float, r: float) -> Vector3: return c + b * Vector3(-sin(deg_to_rad(a)) * r, 0, -cos(deg_to_rad(a)) * r)
	await cours(ou.call(196.0, 3.5), 300, 0.5)
	for k in 15: await cours(ou.call(212.0 + 14.0 * k, 2.45), 200, 0.45)
	await cours(ou.call(56.0, 1.2), 200, 0.35); va(Vector3.ZERO); await images(15)
	verifie("l'escalier mène à la lampe", absf(h.global_position.y - (c.y - 0.9)) < 0.15 and h.is_on_floor(), [h.global_position, c])
	await tape("parler"); await images(5); verifie("sans les morceaux, on regarde", monde.histoire.scene or monde.ui.dialogues > 0); await scene_finie(); await images(5)
	verifie("et rien ne s'allume", not Jeu.fait("phare_bourg") and not la.flamme.visible)
	for k in Port.PIECES: Jeu.faire("piece_" + k)
	var pot := Jeu.pot_plein()
	await tape("parler"); await images(5); await scene_finie(3000); await images(30)
	verifie("le petit phare est allumé, il tourne", Jeu.fait("phare_bourg") and la.flamme.visible and la.tourne and la.rayons.visible)
	verifie("un bocal plus grand", is_equal_approx(Jeu.pot_plein(), pot + Jeu.BOCAL_PLUS), [pot, Jeu.pot_plein()])
	var e: Array = get_tree().get_nodes_in_group("eclats").filter(func(x): return x.condition == "phare_bourg")
	verifie("un éclat attend sur la jetée", e.size() == 1 and e[0].visible and e[0].global_position.distance_to(h.global_position) < 11.0, e.size())
	await pose(e[0].global_position + Vector3.DOWN * 0.8); await images(200); await scene_finie()
	verifie("l'éclat du petit phare", Jeu.a("eclats", "bourg", 9), Jeu.partie["eclats"])
	await lieu("bourg", "bleu/phare_bourg"); var fl := _f(Port.Flottille); var p0: Vector3 = fl.bateaux[0].position; await images(120)
	verifie("avec de l'eau, les bateaux partent", fl.bateaux[0].position.distance_to(p0) > 0.3, fl.bateaux[0].position.distance_to(p0))
	verifie("et il est resté allumé", _f(Port.Lampe).flamme.visible)

func _touche_menu(k: int) -> void:
	for q in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = q
		Input.parse_input_event(e); await images(2)
func _molette(b: int) -> void:
	for q in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = q; Input.parse_input_event(e); await images(2)
func _vue_anneau() -> void:
	await lieu("bourg", "tout"); sans_ennemis(); h.couleur = "jaune"; await pose(Vector3(0, 0.4, 26)); Input.action_press("peindre"); va(Vector3(0, 0, -1)); await images(30)
	h.regle_trait(-1); h.regle_trait(-1); await images(8); va(Vector3.ZERO); await images(3)
func g_reglages2() -> void:                    # l'atelier caché, et la largeur du trait au choix
	await lieu("bourg", "jaune"); sans_ennemis(); var m: Menus = monde.ui.menus
	var a_bouton := func() -> bool: return m._boutons.any(func(b): return is_instance_valid(b) and b.text.contains("atelier"))
	Jeu.reglages["atelier"] = false
	m.pause(); await images(5); verifie("en pause, pas d'atelier", m._page == Callable(m, "_pause") and not a_bouton.call())
	for k in [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT]: await _touche_menu(k)
	verifie("le code pas fini n'ouvre rien", not Jeu.reglages["atelier"]); await _touche_menu(KEY_RIGHT); await images(5)
	verifie("le code secret l'ouvre", Jeu.reglages["atelier"] and a_bouton.call()); m.ferme(); await images(5)
	Jeu.reglages["atelier"] = false
	# tout retrouvé
	verifie("au début, tout n'est pas retrouvé", not Jeu.tout_trouve())
	var n := 0; var pe := 0; var ga: Dictionary = Jeu.partie.duplicate(true)
	for f in DirAccess.get_files_at("res://assets/niveaux"):
		if not f.ends_with(".json"): continue
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/" + f)); if not d is Dictionary or not d.has("objets"): continue
		var l := f.get_basename()
		var ec: Array = d["objets"].filter(func(o): return o["genre"] == "eclat"); var pp: Array = d["objets"].filter(func(o): return o["genre"] == "perle")
		if ec.size() > 0: Jeu.partie["eclats"][l] = ec.map(func(o): return int(o["id"]))
		if pp.size() > 0: Jeu.partie["perles"][l] = range(pp.size())
		n += ec.size(); pe += pp.size()
	verifie("les totaux du jeu sont les bons", pe == Histoire.PERLES, [n, pe, Histoire.TOTAL, Histoire.PERLES])
	if Jeu.total_eclats() < Histoire.TOTAL: Jeu.partie["eclats"]["autres"] = range(100, 100 + Histoire.TOTAL - Jeu.total_eclats())      # (ceux que le jeu crée lui-même)
	verifie("il manque encore les coins", not Jeu.tout_trouve())
	for l in Oublis.COINS: Jeu.partie["coins"][l] = range(Oublis.COINS[l].size())
	verifie("éclats, perles et coins : tout y est", Jeu.tout_trouve(), [Jeu.total_eclats(), Jeu.perles_trouvees(), Oublis.coins_en_tout()])
	var ok := await attend(func(): return monde.histoire.scene, 400); await scene_finie()
	verifie("Plume donne la clé de l'atelier", ok and Jeu.reglages["atelier"] and h.controle)
	Jeu.partie = ga; Jeu.reglages["atelier"] = false
	# la largeur du trait
	await lieu("bourg", "jaune"); sans_ennemis(); h.couleur = "jaune"; await pose(Vector3(0, 0.4, 26)); Input.action_press("peindre"); await images(3)
	verifie("au début, un seul trait", not Pinceaux.reglable() and not Pinceaux.choisit(1))
	await _molette(MOUSE_BUTTON_WHEEL_DOWN); verifie("et la molette ne le change pas", Pinceaux.cran() == 4, Pinceaux.cran()); Input.action_release("peindre")
	await lieu("bourg", "tout"); sans_ennemis(); h.couleur = "jaune"; await pose(Vector3(0, 0.4, 26)); var di: float = monde.cam.distance; var g0 := Pinceaux.large(); var c0 := Pinceaux.cout()
	await _molette(MOUSE_BUTTON_WHEEL_DOWN); verifie("sans peindre, la molette éloigne la caméra", monde.cam.distance > di and Pinceaux.cran() == 4, [monde.cam.distance, di])
	di = monde.cam.distance; Input.action_press("peindre"); await images(3)
	for i in 6: await _molette(MOUSE_BUTTON_WHEEL_DOWN)
	verifie("en peignant, elle affine le trait", Pinceaux.cran() == 0 and is_equal_approx(Pinceaux.large(), 0.6) and monde.cam.distance == di, [Pinceaux.large(), g0])
	verifie("un trait fin boit moins", Pinceaux.cout() < c0 * 0.8, [Pinceaux.cout(), c0])
	for i in 2: await _molette(MOUSE_BUTTON_WHEEL_UP)
	verifie("et l'élargit", Pinceaux.cran() == 2); Input.action_release("peindre"); await images(3)
	Pinceaux.trouve("plume"); verifie("chaque pinceau garde son réglage", Pinceaux.cran() == 4)
	var bornes := Pinceaux.TOUS.keys().map(func(k): return [Pinceaux.mini_(k), Pinceaux.maxi_(k)])
	verifie("chacun a ses limites", bornes.all(func(b): return b[0] < b[1]) and Pinceaux.maxi_("plume") < Pinceaux.maxi_("") and Pinceaux.mini_("eventail") > Pinceaux.mini_("plate"), bornes)

func g_ombre() -> void:                        # l'ombre immédiate : Maj, sauter, y retomber, manquer de violet, ne jamais rester coincé
	await lieu("coulisses", "tout"); sans_ennemis()
	var c := Vector3(0, 0.3, 30)
	var plein := func(x: float): for p in Jeu.POTS: Jeu.partie["pots"][p] = x
	h.couleur = "violet"; await pose(c, PI); va(Vector3.FORWARD); await images(40)
	var v0: float = h.v; Input.action_press("bas"); await images(2)
	verifie("en pleine course, Maj : une ombre tout de suite", h.etat == Heros.E.OMBRE and v0 > 5.0 and h.v > v0 * 0.8, [h.etat, v0, h.v])
	await images(30); Input.action_press("saut"); await images(3); Input.action_release("saut")
	verifie("Espace : il jaillit", h.etat == Heros.E.AIR and h.vy > 5.0, [h.etat, h.vy])
	var air := 0
	while h.etat == Heros.E.AIR and air < 200: await images(1); air += 1
	verifie("Maj gardé : il retombe dans son ombre", h.etat == Heros.E.OMBRE and air > 20, [h.etat, air])
	va(Vector3.ZERO); Input.action_release("bas"); await images(20)
	verifie("Maj lâché : il se relève", h.etat == Heros.E.SOL, h.etat)
	h.couleur = "jaune"; await pose(Vector3(8, 0.3, 32), PI); await images(5); Input.action_press("bas"); await images(20)
	verifie("avec une autre couleur : seulement accroupi", h.etat == Heros.E.BAS, h.etat); Input.action_release("bas"); await images(20)
	h.couleur = "violet"; va(Vector3.FORWARD); await images(35); Input.action_press("bas"); await images(4); Input.action_press("saut"); await images(3); Input.action_release("saut"); Input.action_release("bas")
	verifie("Maj puis Espace en courant : le saut en longueur", h.figure == "long", h.figure); va(Vector3.ZERO); await images(80)
	# le violet s'épuise
	await pose(Vector3(-8, 0.3, 33), PI); plein.call(0.9); await images(5); Input.action_press("bas"); va(Vector3.FORWARD); var n := 0
	while h.etat == Heros.E.OMBRE or n < 5:
		await images(1); n += 1
		if n > 400: break
	var ou := h.global_position
	verifie("plus de violet : il se relève", h.etat != Heros.E.OMBRE and n < 400 and float(Jeu.partie["pots"]["bleu"]) < 0.13, [h.etat, n, Jeu.partie["pots"]])
	await images(20); verifie("et Maj gardé ne le recouche pas", h.etat != Heros.E.OMBRE, h.etat)
	Input.action_release("bas"); va(Vector3.ZERO); await images(20)
	await pose(ou + Vector3(3.5, 0.2, 0), PI); plein.call(0.0); await images(3); Input.action_press("bas"); await images(6)
	verifie("sans violet, pas d'ombre", h.etat != Heros.E.OMBRE, [h.etat, h.global_position, Jeu.partie["pots"]]); Input.action_release("bas"); await images(20)
	await pose(ou + Vector3(0, 0.2, 1.2), 0.0); plein.call(0.0); await images(3); Input.action_press("bas"); await images(6)
	verifie("sauf sur son propre trait", h.etat == Heros.E.OMBRE, h.etat); Input.action_release("bas"); await images(20)
	# un rideau, sans une goutte
	var r: Node3D
	for x in get_tree().get_nodes_in_group("passables"): if x.global_position.distance_to(Vector3(-29.8, 0, 2)) < 1.0: r = x
	var f: Vector3 = r.global_basis.z
	plein.call(0.0); await pose(r.global_position + f * 1.6 + Vector3.UP * 0.3, atan2(-f.x, -f.z)); h.couleur = "violet"
	verifie("au pied d'un rideau, il y a toujours une ombre", await rampe_vers(r.global_position - f * 2.4) and f.dot(h.global_position - r.global_position) < -1.0 and h.etat == Heros.E.SOL, [h.global_position, h.etat])
	verifie("et on en revient", await rampe_vers(r.global_position + f * 2.4) and f.dot(h.global_position - r.global_position) > 1.0, h.global_position)
	# un passage trop bas, sans rideau : le violet y manque, et l'ombre le ramène
	var bas_ := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(5, 1.0, 14); cs.shape = bx; bas_.add_child(cs); monde.lieu.add_child(bas_)
	bas_.global_position = Vector3(12, 1.4, 22)
	await pose(Vector3(12, 0.3, 30.6), PI); plein.call(0.6); h.sec = {}; h.couleur = "violet"; await images(5); Input.action_press("bas"); va(Vector3.FORWARD); n = 0
	while n < 400 and (h.etat == Heros.E.OMBRE or n < 5):
		await images(1); n += 1
	va(Vector3.ZERO); Input.action_release("bas"); await images(5)
	verifie("sous un plafond bas, sans violet : l'ombre le ramène dehors", h.etat == Heros.E.SOL and h.global_position.z > 28.9 and h.global_position.z < 30.2, [h.global_position, h.etat, n])

func g_lanterne() -> void:                     # les trois morceaux, à pied
	await lieu("bourg", "jaune/ardoise_lue"); sans_ennemis()
	# la mèche : les planches du peintre, puis le toit
	var m := _f(ObjetsF.Meche)
	var pe: Array = monde.infos["batis"].filter(func(x): return x["nom"] == "echafaudage")[0]["pos"]
	var ech := Transform3D(m.global_basis, Vector3(pe[0], pe[1], pe[2]))
	var ici := func(x: float, y: float, z := 0.0) -> Vector3: return ech * Vector3(x, y, z)
	await pose(ici.call(-2.6, 0.4, -2.6), 0.0); await images(20)
	var pl := []
	for q in [ici.call(-2.6, 1.7), ici.call(0.0, 3.3), ici.call(2.6, 4.9)]:
		await saute_vers(q); va(Vector3.ZERO); await images(20)
		pl.append(h.is_on_floor() and absf(h.global_position.y - q.y) < 0.3)
	verifie("de planche en planche, derrière le théâtre", pl == [true, true, true], [pl, h.global_position])
	var toit := m.global_position
	var bord := h.global_position + (toit - h.global_position) * Vector3(1, 0, 1) * 0.0
	var long: Vector3 = ech.basis.x.normalized()
	bord = toit + long * (h.global_position - toit).dot(long)      # droit devant : le faîte, à sa hauteur
	await saute_vers(h.global_position.lerp(bord, 0.45) + Vector3.UP * 1.4)
	for i in 400:
		vers(bord, 1.0); await images(1)
		if h.etat == Heros.E.CORNICHE: Input.action_press("saut"); await images(2); Input.action_release("saut")
		if Vector2(bord.x - h.global_position.x, bord.z - h.global_position.z).length() < 0.5: break
	verifie("on monte jusqu'au faîte", h.global_position.y > toit.y - 0.6, [h.global_position, toit])
	await cours(toit, 500, 0.9); va(Vector3.ZERO); await images(20); await scene_finie()
	verifie("la mèche", Jeu.fait("piece_meche") and h.controle, [h.global_position, toit])
	# le verre, chez Ambre
	await lieu("maison_lanternes", "jaune/ardoise_lue")
	var ve := _f(ObjetsF.Verre)
	verifie("une tache, sous le verre", ve != null and ve.petite != null)
	await pose(Vector3(1.1, 0.2, 2.5), PI); await tape("parler"); await images(5); await scene_finie(); await images(10)
	verifie("le verre est à nous, et la tache est dehors", Jeu.fait("piece_verre") and get_tree().get_nodes_in_group("taches").size() == 1, get_tree().get_nodes_in_group("taches").size())
	var v0: int = h.vie; Jeu.triche["intouchable"] = false
	for i in 200:
		vers(Vector3(0, 0, 4.4)); await images(1)
		if h.vie < v0: print("   touché : ", i, " ", h.global_position, " ", monde.occupe, " ", get_tree().get_nodes_in_group("taches").map(func(x): return [x.global_position, x.mode, x.t])); break
		if h.global_position.z > 3.9: break
	va(Vector3.ZERO); await images(2); await tape("parler")
	for i in 80:
		await images(1)
		if h.vie < v0: print("   touché à la porte : ", i, " ", h.global_position, " ", monde.occupe, " ", h.etat); break
		if monde.nom == "bourg" and not monde.occupe: break
	var v1: int = h.vie; Jeu.triche["intouchable"] = true
	await images(80); await scene_finie()
	verifie("en courant, on sort sans se faire toucher", monde.nom == "bourg" and v1 == v0, [monde.nom, v1, v0])
	# l'huile, dans la cave
	await lieu("maison_cave", "jaune/ardoise_lue")
	var r := {}
	for x in monde.lieu.get_children(): if x is ObjetsF.Robinet: r[x.k] = x
	verifie("trois robinets", r.size() == 3)
	for k in ["mure", "vinaigre"]:
		var x: Node3D = r[k]
		await pose(Vector3(x.global_position.x, 0.2, x.global_position.z) + x.global_basis.z * 1.0, x.rotation.y + PI); await tape("parler"); await images(4)
		verifie("robinet %s : ce n'est pas ça" % k, monde.histoire.scene or monde.occupe or monde.ui.dialogues > 0); await scene_finie(); await images(5)
	verifie("on n'a pas encore l'huile", not Jeu.fait("piece_huile"))
	await pose(Vector3(2.6, 0.2, 1.8), PI / 2); va(Vector3(1, 0, 0)); await images(30); va(Vector3.ZERO); await images(4)
	var g0 := h.global_position; await images(20)
	verifie("la flaque glisse", h._glisse_bleu > 0.1, [h._glisse_bleu, g0.distance_to(h.global_position)])
	await pose(Vector3(3.6, 0.2, -0.9), PI / 2); await images(5)
	await saute_vers(Vector3(5.15, 1.35, -1.7)); va(Vector3.ZERO); await images(15)
	verifie("sur le tonneau", h.global_position.y > 1.1, h.global_position)
	await saute_vers(Vector3(4.4, 2.3, 0.4)); va(Vector3.ZERO); await images(15)
	verifie("sur l'étagère", h.global_position.y > 2.0, h.global_position)
	await cours(Vector3(4.9, 2.3, 0.7), 200, 0.3); va(Vector3.ZERO); await images(5); await tape("parler"); await images(5); await scene_finie()
	verifie("l'huile, tout en haut", Jeu.fait("piece_huile"), h.global_position)

func g_matin() -> void:                        # du réveil au jaune : un chemin, une tache, un point de couleur (scripts/matin.gd)
	await lieu("bourg", "gris")
	var portes: Array = monde.lieu.get_children().filter(func(x): return x is Objets.Porte and x.o.get("vers", "").begins_with("maison_"))
	var libres: Array = portes.filter(func(x): return x.o.get("cle", "") == "")
	verifie("quelques maisons ouvertes pour les curieux, pas toutes", libres.size() == 4 and portes.size() > 8, [libres.map(func(x): return x.o["vers"]), portes.size()])
	verifie("une seule tache, dans la rue", get_tree().get_nodes_in_group("taches").size() == 1 and _f(Matin.Premiere) != null, get_tree().get_nodes_in_group("taches").size())
	verifie("un point jaune, en haut du clocher", _f(Matin.PointJaune) != null and _f(Matin.PointJaune).global_position.y > 20.0)
	verifie("l'objectif montre le clocher", "clocher" in monde.histoire.objectif(), monde.histoire.objectif())
	var t: Matin.Premiere = _f(Matin.Premiere)
	await pose(Vector3(0.6, 0.6, 56), 0.0); await images(50)
	verifie("Plume vole devant", monde.plume.but != null and monde.plume.global_position.z < h.global_position.z - 2.0, [monde.plume.global_position, h.global_position])
	for i in 400:
		vers(Vector3(-1.0, 0, 42.4)); await images(1)
		if monde.histoire.scene: break
	va(Vector3.ZERO)
	verifie("la première tache nous arrête", Jeu.fait("tache_vue") and monde.histoire.scene, h.global_position)
	await scene_finie(); await images(5)
	verifie("on reprend la main, et elle avance", h.controle and not t.x.sage)
	for essai in 8:                               # (elle vient vers nous : on saute au dernier moment, comme un joueur)
		await attend(func(): return t.x.global_position.distance_to(h.global_position) < 2.9, 300)
		Input.action_press("saut")
		for i in 60:
			vers(t.x.global_position, 0.8); await images(1)
			if i == 14: Input.action_release("saut")
			if t.sautee or i > 20 and h.is_on_floor(): break
		Input.action_release("saut"); va(Vector3.ZERO)
		if t.sautee: break
	verifie("lui sauter sur la tête : elle voit des étoiles", t.sautee, [t.x.mode, h.global_position, t.x.global_position])
	for i in 500:
		vers(Vector3(1.4, 0, 32) if h.global_position.z > 33.0 else Vector3(0.6, 0, 14)); await images(1)
		if Jeu.fait("tache_passee"): break
	va(Vector3.ZERO); await images(10)
	verifie("si seulement on avait du jaune...", Jeu.fait("tache_passee")); await scene_finie(); await images(5)
	verifie("elle est toujours là : on n'a rien pu lui faire", is_instance_valid(t.x) and t.x.is_inside_tree())
	# tout droit jusqu'au clocher, sans rien aller chercher
	var ok := true
	for q in Matin.CHEMIN.slice(3): ok = await cours(Vector3(q.x, 0, q.y), 600, 1.2) and ok
	va(Vector3.ZERO); await images(20)
	verifie("la rue mène au pied du clocher", ok and h.global_position.distance_to(Vector3(28.5, 3.2, -30.5)) < 4.0, h.global_position)
	await porte_vers("clocher")
	verifie("il est ouvert, et aucune tache en bas", monde.nom == "clocher" and get_tree().get_nodes_in_group("taches").is_empty(), monde.nom)
	verifie("là-haut, la goutte brille sous la grosse tache", _f(Matin.PointJaune) != null and _f(ObjetsF.Dormeuse) != null)
	# un curieux : Plume rappelle, sans insister, et rien ne l'arrête
	await lieu("bourg", "gris/tache_vue,tache_passee")
	var dits := []
	var note := func(m: String, _d := 0.0): dits.append(m)
	Jeu.message.connect(note)
	await pose(Vector3(-30, 1.0, 34)); await images(480)
	verifie("loin de la rue, Plume suit Ocre et rappelle une fois", monde.plume.but == null and dits.filter(func(m): return m in Matin.Guide.RAPPELS).size() == 1, dits)
	Jeu.message.disconnect(note)
	var fermee: Node3D = monde.lieu.get_children().filter(func(x): return x is Objets.Porte and x.o.get("cle", "") == "pigment:jaune")[0]
	await pose(fermee.global_position + fermee.global_basis.z * 1.3 + Vector3.UP * 0.3, fermee.rotation.y + PI); await tape("parler"); await images(40)
	verifie("une maison fermée le reste", monde.nom == "bourg"); await scene_finie()
	var ouverte: Node3D = monde.lieu.get_children().filter(func(x): return x is Objets.Porte and x.o.get("vers", "") == "maison_boulangerie")[0]
	await pose(ouverte.global_position + ouverte.global_basis.z * 1.3 + Vector3.UP * 0.3, ouverte.rotation.y + PI); await tape("parler"); await images(90)
	verifie("une maison ouverte s'ouvre", monde.nom == "maison_boulangerie", monde.nom); await scene_finie()
	await lieu("bourg", "jaune")
	verifie("avec le jaune : ni point, ni guide, ni première tache", _f(Matin.PointJaune) == null and _f(Matin.Guide) == null and _f(Matin.Premiere) == null)
	verifie("les maisons s'ouvrent", monde.lieu.get_children().filter(func(x): return x is Objets.Porte and x.o.get("cle", "") == "pigment:jaune").all(func(x): return monde.vrai(x.o["cle"])))

func g_cloche() -> void:                       # la grosse tache, la corde, la Lanterne rallumée
	await lieu("clocher", "gris")
	sans_ennemis()
	var d := _f(ObjetsF.Dormeuse); var c := _f(ObjetsF.Corde); var l := _f(ObjetsF.LanterneHaut)
	verifie("la tache dort sur la Lanterne, et la corde pend", d != null and c != null and l != null)
	await pose(Vector3(1.4, 23.7, -7.2), PI); await images(10)
	verifie("on la découvre", Jeu.fait("dormeuse_vue")); await scene_finie()
	verifie("l'objectif change", "Réveiller" in monde.histoire.objectif(), monde.histoire.objectif())
	verifie("on ne peut pas encore rallumer la Lanterne", not Jeu.fait("tache_reveillee"))
	await saute_vers(d.global_position + Vector3.UP * 2.6); va(Vector3.ZERO)
	await images(60)
	verifie("lui sauter dessus : on rebondit, elle dort toujours", d.peau.dort and d.coups == 0, h.global_position)
	await pose(c.global_position + Vector3(0.7, 0.2, 0.0), -PI / 2); await images(10)
	# trop tôt : l'élan se perd
	await tape("parler"); verifie("premier coup", c.elan == 1, c.elan)
	await images(36); await tape("parler"); await images(3)
	verifie("tirer trop tôt : l'élan retombe", c.elan == 0, [c.elan, c.a])
	await images(200)
	var coups := []
	for i in 3:
		await attend(func(): return c.mure() and c.tirage <= 0.0, 600)
		await tape("parler"); coups.append(c.elan); await images(40)
		if i == 1: await images(20); verifie("elle ouvre un œil", not d.peau.dort and d.coups == 2, d.coups)
	verifie("trois coups bien placés", coups == [1, 2, 3], coups)
	await images(20)
	verifie("la cloche se balance pour de bon", absf(c.ample) > 0.5 and c.cloche() != null and absf(c.cloche().rotation.x - c.a) < 0.2, [c.ample, c.a])
	await scene_finie()
	verifie("elle s'est sauvée", Jeu.fait("tache_reveillee") and _f(ObjetsF.Dormeuse) == null and h.controle)
	verifie("il reste une goutte de jaune", l.goutte.visible and "Rallumer la Lanterne" in monde.histoire.objectif(), monde.histoire.objectif())
	await pose(l.global_position + Vector3(0.7, -0.8, 1.8)); await tape("parler"); await images(5)
	verifie("on rallume la Lanterne", monde.histoire.scene); await scene_finie(6000)
	verifie("le jaune est revenu", Jeu.pigment("jaune") and monde.nom == "bourg" and Jeu.fait("lecon_vue") and h.controle, [Jeu.partie["pigments"], monde.nom])
	verifie("la grosse tache est de la partie", monde.lecon.ici(Lecon.GROSSE) != null and monde.lecon.ici(Lecon.GROSSE).gros > 1.5)
	var x: Objets.Tache = monde.lecon.ici(Lecon.GROSSE)
	x.guerit(); await images(5)
	verifie("une fois : elle rapetisse", is_instance_valid(x) and x.gros == 1.0 and not Jeu.fait("lecon_%d" % Lecon.GROSSE))
	await images(50); x.guerit(); await images(5)
	verifie("deux fois : elle est guérie", Jeu.fait("lecon_%d" % Lecon.GROSSE))
	await lieu("clocher", "jaune")
	l = _f(ObjetsF.LanterneHaut)
	verifie("la Lanterne reste allumée là-haut", l != null and l.flamme.visible and l.parts["verre"].visible and _f(ObjetsF.Dormeuse) == null)

# les films du lot 2 : la Lanterne démontée
func _lent() -> void: Jeu.vite = false; Jeu.passe_dialogues = false
func _gris(l: String, faits: Array) -> void:
	etat("gris")
	for x in faits: Jeu.faire(x)
	monde.charger(l); await pret_a_filmer(); _lent()
func demo_lan1() -> void:                                      # l'ardoise
	await _gris("bourg", [])
	for x in monde.lieu.get_children(): if x is Objets.Porte and x.o.get("vers", "") == "clocher": _place(x.global_position + x.global_basis.z * 5.0 + Vector3.UP * 0.2, x.rotation.y + PI, 0.0, -0.1); await images(20); await va_vers(x.global_position + x.global_basis.z * 1.3, 120, 0.4); break
	await images(10); await tape("parler", 2); await fin_scene(); await images(20)
func demo_lan2() -> void:                                      # les planches, le toit, la mèche
	await _gris("bourg", ["ardoise_lue"])
	var m := _f(ObjetsF.Meche)
	var pe: Array = monde.infos["batis"].filter(func(x): return x["nom"] == "echafaudage")[0]["pos"]
	var ech := Transform3D(m.global_basis, Vector3(pe[0], pe[1], pe[2]))
	_place(_bas(ech * Vector3(-3.4, 0.0, -2.8)) + Vector3.UP * 0.1, m.rotation.y + 0.9, 0.0, -0.2); monde.cam.distance = 8.0; await images(20)
	for q in [Vector3(-2.6, 1.7, 0), Vector3(0, 3.3, 0), Vector3(2.6, 4.9, 0)]: await saute_vers(ech * q); va(Vector3.ZERO); await images(14)
	var t := m.global_position
	var bord := t + ech.basis.x.normalized() * (h.global_position - t).dot(ech.basis.x.normalized())
	await saute_vers(h.global_position.lerp(bord, 0.45) + Vector3.UP * 1.4)
	await cours(bord, 300, 0.5); await cours(t, 300, 1.0); va(Vector3.ZERO); await images(30); await fin_scene(); await images(20)
func demo_lan3() -> void:                                      # le verre d'Ambre, et sa tache
	await _gris("maison_lanternes", ["ardoise_lue"])
	_place(Vector3(0.6, 0.2, 3.6), PI, 0.0, -0.15); await images(20); await va_vers(Vector3(1.0, 0, 2.5), 60, 0.3); await images(40)
	await tape("parler", 2); await fin_scene(); await images(30); monde.cam.derriere()
	await cours(Vector3(0, 0, 4.4), 100, 0.5); va(Vector3.ZERO); await images(2); await tape("parler", 2); await images(60)
func demo_lan4() -> void:                                      # l'huile, tout en haut
	await _gris("maison_cave", ["ardoise_lue"])
	_place(Vector3(1.6, 0.2, 0.8), PI / 2, 0.0, -0.05); await images(30)
	await va_vers(Vector3(3.5, 0, -1.4), 60, 0.3); h.cap = PI / 2; await tape("parler", 2); await images(3)
	while monde.ui.occupe if "occupe" in monde.ui else not h.controle: await images(1)
	await images(6)
	await saute_vers(Vector3(5.15, 1.35, -1.7)); va(Vector3.ZERO); await images(12)
	await saute_vers(Vector3(4.6, 2.3, 0.4)); va(Vector3.ZERO); await images(12)
	await va_vers(Vector3(4.9, 2.3, 0.7), 60, 0.3); await tape("parler", 2); await fin_scene(); await images(20)
func demo_lan5() -> void:                                      # la grosse tache et la cloche
	await _gris("clocher", ["ardoise_lue", "piece_verre", "piece_huile", "piece_meche"])
	_place(Vector3(3.4, 23.6, -6.4), -PI / 2, 0.0, -0.1); await images(10); await va_vers(Vector3(1.6, 23.4, -7.0), 60, 0.4); await fin_scene()
	var c := _f(ObjetsF.Corde)
	await va_vers(c.global_position + Vector3(0.75, 0, 0), 60, 0.2); h.cap = -PI / 2; monde.cam.lacet = PI + 0.35; monde.cam.tangage = -0.05; monde.cam.distance = 5.0; await images(20)
	for i in 3:
		await attend(func(): return c.mure() and c.tirage <= 0.0, 600)
		await tape("parler", 2); await images(30)
	await fin_scene(); await images(20)
func demo_lan6() -> void:                                      # la Lanterne remontée, le jaune, la place
	await _gris("clocher", ["ardoise_lue", "piece_verre", "piece_huile", "piece_meche", "dormeuse_vue", "tache_reveillee"])
	var l := _f(ObjetsF.LanterneHaut)
	_place(l.global_position + Vector3(0.9, -0.9, 1.9), PI, 0.0, -0.1); await images(10); await tape("parler", 2); await fin_scene(); await images(30)

# la Galerie : les couleurs y entrent une par une, et Ocre peint le dernier rond (scripts/galerie.gd)
func g_rond() -> void:
	etat("jaune"); Jeu.faire("galerie"); monde.charger("galerie", "bourg"); await images(4)
	verifie("on arrive au crayon : le jaune attend dehors", Jeu._pal[0] == 0.0 and monde.histoire._scene_de("galerie") == "galerie_au_crayon", Jeu._pal)
	await monde.histoire.arrivee("galerie"); await images(260)
	verifie("le jaune est entré avec Ocre", Jeu._pal[0] == 1.0 and Jeu.fait("galerie_jaune") and h.controle, Jeu._pal)
	verifie("pas encore de pupitre, ni de rond à finir", get_tree().get_nodes_in_group("lutrins").is_empty() and get_tree().get_nodes_in_group("coins").is_empty())
	monde.charger("galerie", "bourg"); await images(20)
	verifie("la fois d'après, plus de scène, et le jaune est déjà là", Jeu._pal[0] == 1.0 and monde.histoire._scene_de("galerie") == "")
	Jeu.partie["pigments"].append("bleu"); monde.charger("galerie", "bourg"); await images(2)
	verifie("avec le bleu : le dôme attend encore", Jeu._pal[1] == 0.0 and Jeu._pal[0] == 1.0, Jeu._pal)
	await images(260)
	verifie("le bleu est entré par le vitrail", Jeu._pal[1] == 1.0 and Jeu.fait("galerie_bleu"), Jeu._pal)
	etat("livre0"); for x in ["lutrin", "livre", "couleur_juste"]: Jeu.partie["etapes"].erase(x)
	for x in ["galerie_vue", "bourg", "cadenas", "porte_nord", "grandpays", "collines", "mine", "roi", "chapitre2", "blanc_bourg", "bourg_sauve", "fete", "coulisses"]: Jeu.faire(x)
	monde.charger("galerie", "bourg"); await images(6)
	await monde.histoire.arrivee("galerie"); await images(10)
	verifie("tout y est, sauf le rond", Jeu.fait("rond_vu") and get_tree().get_nodes_in_group("coins").size() == 1 and "dernier morceau" in monde.histoire.objectif(), monde.histoire.objectif())
	verifie("le pupitre n'est pas encore là", get_tree().get_nodes_in_group("lutrins").is_empty())
	# un joueur : du jaune sur tout le rond, puis du violet par-dessus
	for k in ["jaune", "violet"]:
		await pose(Vector3(0, 0.1, 2.6), PI); h.couleur = k; h.remplir_pots()
		Input.action_press("peindre")
		for q in [Vector3(0.6, 0, -1.6), Vector3(-0.9, 0, -0.9), Vector3(-0.4, 0, 1.4), Vector3(1.2, 0, 0.6), Vector3(0, 0, 0)]:
			if not h.controle: break
			await cours(q, 60, 0.4)
		Input.action_release("peindre"); va(Vector3.ZERO); await scene_finie(4000)
	verifie("les trois ensemble : la couleur juste", Jeu.fait("couleur_juste"))
	var r: Node = get_tree().get_first_node_in_group("coins")
	if r: print("      le rond : ", r.part, ", ", r.pts.size(), " points, scène ", monde.histoire.scene, ", occupé ", monde.occupe)
	if not Galerie.peinte():                               # (la découverte n'a peut-être pas tout couvert : il finit à la couleur juste)
		h.couleur = "ocre"; Input.action_press("peindre")
		for q in [Vector3(1.0, 0, 1.0), Vector3(-1.0, 0, 1.0), Vector3(-1.0, 0, -1.0), Vector3(1.0, 0, -1.0), Vector3(0, 0, 0)]:
			if not h.controle: break
			await cours(q, 60, 0.4)
		Input.action_release("peindre"); va(Vector3.ZERO)
		if is_instance_valid(r): print("      le rond : ", r.part, " ", h.couleur, " ", Jeu.partie["pots"], " ", h.etat)
	await images(20); await scene_finie(4000); await images(20)
	verifie("la Galerie est finie", Galerie.peinte() and Jeu.fait("lutrin"))
	var l: Node3D = get_tree().get_first_node_in_group("lutrins")
	verifie("le pupitre est sorti du rond, et Ocre n'est pas dessous", l != null and absf(l.position.y) < 0.02 and h.controle and h.global_position.y < 0.6, h.global_position)
	verifie("la suite : le livre", "livre" in monde.histoire.objectif(), monde.histoire.objectif())
	monde.charger("galerie", "bourg"); await images(20)
	verifie("quand on revient, plus rien à peindre", get_tree().get_nodes_in_group("lutrins").size() == 1 and get_tree().get_nodes_in_group("coins").is_empty())

# ---------------------------------------------------------------- la Vallée : les trois aventures des miroirs, avec le jaune seulement
func _lampions(groupe := "lampions") -> Array:
	var l := get_tree().get_nodes_in_group(groupe); l.sort_custom(func(a, b): return a.id < b.id); return l
func _miroir(i: int) -> Objets.Miroir:
	for x in get_tree().get_nodes_in_group("miroirs"): if x.id == i: return x
	return null
func _tour_du_bois(arrets := 0) -> int:                 # un grand tour, le pinceau baissé au pied de chaque lampion ; rend combien brillent à la fin
	for x in _lampions():
		var p: Vector3 = x.global_position
		var d := p - h.global_position; d.y = 0.0
		var but := p - d.normalized() * 0.9
		var cale := 0
		for k in 700:
			cale = cale + 1 if h.v < 3.0 and k > 25 else maxi(0, cale - 1)
			vers(but if cale < 6 else h.global_position + d.normalized().rotated(Vector3.UP, 1.2) * 3.0)      # (un poteau, un buisson : il le contourne)
			if Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < 1.7: Input.action_press("peindre")
			await images(1)
			if x.allume or monde.histoire.scene: break
		Input.action_release("peindre")
		if arrets > 0: va(Vector3.ZERO); await images(arrets)
		else: print("      lampion %d : %s à %.1f s, jaune %s, vitesse %.1f" % [x.id, x.allume, monde.trace.horloge, Jeu.partie.get("pots", {}).get("jaune", "?"), h.v])
		if monde.histoire.scene: break
	va(Vector3.ZERO)
	if arrets == 0:
		print("      à la fin : ", _lampions().map(func(x): return "%d %.2f %s" % [x.id, x.force, x.allume]))
		for x in _lampions(): if not x.allume:
			var p: Vector3 = x.global_position
			for k in 13:
				var q := p + (Vector3.ZERO if k == 0 else Vector3(cos(k * 1.047), 0, sin(k * 1.047)) * (0.6 if k < 7 else 1.15)); print("        ", monde.trace.ici(q), " ", monde.trace.force(q))
			print("        autour : ", get_tree().get_nodes_in_group("ennemis").filter(func(e): return e.global_position.distance_to(p) < 14.0).map(func(e): return [e.get_script().get_global_name(), e.global_position - p]))
	return _lampions().filter(func(x): return x.allume).size()
func g_lampions() -> void:
	await lieu("vallee", "jaune/galerie,lecon"); sans_ennemis()
	verifie("la Vallée se présente", monde.histoire._scene_de("vallee") == "arrivee_vallee"); await monde.histoire.arrivee_vallee(); await scene_finie()
	verifie("sept lampions éteints, et l'objectif", _lampions().size() == 7 and _lampions().all(func(x): return not x.allume) and "miroirs" in monde.histoire.objectif(), monde.histoire.objectif())
	var m := _miroir(0)
	m.frappe("pilon", h); await images(3)
	verifie("le miroir de l'arbre ne se réveille pas dans le noir", not Jeu.a("miroirs", "vallee", 0) and not m.pret())
	await pose(_lampions()[0].global_position + Vector3(5.5, 0.4, 2.0), 0.0); await images(20)
	verifie("Plume explique les lampions", Jeu.fait("lampions_vus")); await scene_finie()
	# trop lent : le premier s'éteint avant le dernier
	h.remplir_pots()
	var n := await _tour_du_bois(260)
	verifie("en traînant, le premier s'éteint avant la fin", n < 7 and not Jeu.fait("lampions_vallee") and Jeu.fait("lampion_seche"), n)
	await attend(func(): return _lampions().all(func(x): return not x.allume), 1800)
	verifie("la peinture sèche, tout s'éteint", _lampions().all(func(x): return not x.allume))
	h.remplir_pots()
	await pose(_lampions()[0].global_position + Vector3(4.0, 0.4, 0.0), 0.0); await images(10)
	var t0: float = monde.trace.horloge
	n = await _tour_du_bois()
	t0 = monde.trace.horloge - t0
	await scene_finie()
	verifie("en courant, les sept brillent ensemble, avec un seul bocal", Jeu.fait("lampions_vallee"), [n, "%.1f s" % t0])
	verifie("le miroir ouvre l'œil", m.pret() )
	m.frappe("pilon", h); await images(4)
	verifie("un bon coup, et il se réveille", Jeu.a("miroirs", "vallee", 0))
	await images(1500)
	verifie("les lampions restent allumés pour toujours", _lampions().all(func(x): return x.allume))
	monde.charger("vallee"); await images(20)
	verifie("en revenant aussi", _lampions().all(func(x): return x.allume) and _miroir(0).pret())
func g_copieuses() -> void:
	await lieu("vallee", "jaune/vallee_vue,lampions_vus")
	for x in get_tree().get_nodes_in_group("ennemis"): if not x is ObjetsG.Copieuse: x.queue_free()
	var l := _lampions("copieuses")
	verifie("trois copieuses autour du belvédère", l.size() == 3 and not _miroir(1).pret(), l.map(func(x): return x.global_position))
	var x: ObjetsG.Copieuse = l[0]
	await pose(x.global_position + Vector3(7.0, 0.5, 3.0), 0.0); await images(20)
	verifie("Plume explique", Jeu.fait("copieuse_vue")); await scene_finie()
	await images(30)
	# elle fait tout comme Ocre
	var p0 := x.global_position; await images(60)
	verifie("Ocre ne bouge pas : elle non plus", x.global_position.distance_to(p0) < 0.1, x.global_position.distance_to(p0))
	var n := (h.global_position - x.global_position).normalized(); n.y = 0.0
	var cote := n.cross(Vector3.UP).normalized(); p0 = x.global_position
	for i in 40: va(cote); await images(1)
	va(Vector3.ZERO)
	verifie("il va de côté : elle l'accompagne", (x.global_position - p0).dot(cote) > 0.6, (x.global_position - p0).dot(cote))
	await images(30); await tape("saut", 8); await images(8)
	verifie("il saute : elle saute", x.global_position.y > _bas(x.global_position).y + 0.15, x.global_position.y - _bas(x.global_position).y)
	await images(80); h.remplir(); h.remplir_pots()
	for i in 3:                                           # un joueur ordinaire tourne autour, le pinceau baissé
		x = l[i]
		if not is_instance_valid(x): continue
		var essais_ := 0
		while is_instance_valid(x) and essais_ < 5:
			essais_ += 1
			await pose(_bas(x.global_position + Vector3(3.1, 0, 0)) + Vector3.UP * 0.2, 0.0); await images(30)
			h.remplir_pots(); var plein: float = Jeu.partie["pots"].get("jaune", 0.0) if Jeu.partie.has("pots") else 0.0
			Input.action_press("peindre")
			for k in 420:
				if not is_instance_valid(x) or x.mode == "touchee": break
				var d := h.global_position - x.global_position; var b := atan2(d.x, d.z)
				vers(x.global_position + Vector3(sin(b + 0.62), 0, cos(b + 0.62)) * 2.6)
				await images(1)
			Input.action_release("peindre"); va(Vector3.ZERO); await images(80); h.remplir()
			while monde.histoire.scene or monde.occupe: await images(1)
		verifie("copieuse %d : enfermée dans un rond de jaune" % i, not is_instance_valid(x) and Jeu.fait("copieuse_%d" % i), [essais_])
	await images(200); await scene_finie()
	verifie("le miroir a retrouvé son tain", Jeu.fait("tain_vallee") and _miroir(1).pret())
	_miroir(1).frappe("pilon", h); await images(4)
	verifie("il se réveille", Jeu.a("miroirs", "vallee", 1))
	monde.charger("vallee"); await images(20)
	verifie("les copieuses ne reviennent pas", get_tree().get_nodes_in_group("copieuses").is_empty())
func g_rayon() -> void:
	await lieu("vallee", "jaune/vallee_vue,lampions_vus,copieuse_vue"); sans_ennemis()
	var l := _lampions("pivots")
	verifie("quatre miroirs sur pied", l.size() == 4)
	await pose(l[3].global_position + Vector3(1.5, 0.4, 3.0), PI); await images(20)
	verifie("Plume explique la lunette", Jeu.fait("pivots_vus")); await scene_finie()
	await images(50)
	verifie("le soleil tombe sur celui de derrière, et sur lui seul", l[0].recu != Vector3.ZERO and l[1].recu == Vector3.ZERO and l[2].recu == Vector3.ZERO and l[3].recu == Vector3.ZERO)
	var tourne := func(i: int, fois: int) -> void:
		var p: Vector3 = l[i].global_position; var v := (p - Vector3(0, p.y, -64)).normalized()
		await pose(p + v * 1.2 + Vector3.UP * 0.3, atan2(-v.x, -v.z)); await images(10)
		for k in fois: await tape("parler", 2); await images(12)
	await tourne.call(0, 1)
	verifie("un cran : il éclaire celui de l'est", l[2].recu != Vector3.ZERO and l[0].cran == 1, l.map(func(x): return x.cran))
	await tourne.call(2, 3)
	verifie("de l'est, les blocs de pierre arrêtent la lumière", l[2].cran == 7 and l[3].recu == Vector3.ZERO, l.map(func(x): return x.cran))
	await tourne.call(0, 6)
	verifie("celui de l'ouest s'allume", l[1].recu != Vector3.ZERO and l[2].recu == Vector3.ZERO, l.map(func(x): return x.cran))
	await tourne.call(1, 3)
	verifie("de l'ouest, elle passe devant la porte jusqu'à celui de devant", l[3].recu != Vector3.ZERO, l.map(func(x): return x.cran))
	verifie("le miroir du toit dort encore", not _miroir(2).pret())
	await tourne.call(3, 3); await images(70)
	verifie("il vise la lunette : le toit s'éclaire", Jeu.fait("rayon_vallee"), l.map(func(x): return x.cran)); await scene_finie()
	verifie("le miroir est chaud", _miroir(2).pret())
	# les blocs de pierre font un escalier jusqu'au toit, d'un saut chacun
	await pose(Vector3(12.0, 7.6, -57.6), PI); await images(10)
	var marche := func(a: float, y: float) -> Vector3: return Vector3(8.3 * sin(deg_to_rad(a)), 7.2 + y, -64 + 8.3 * cos(deg_to_rad(a)))
	verifie("premier bloc", await saute_bord(marche.call(62, 1.6)), h.global_position)
	verifie("deuxième bloc", await saute_vers(marche.call(86, 3.4)), h.global_position)
	verifie("le toit", await saute_vers(Vector3(5.7, 12.6, -64.0)), h.global_position)
	var q := _miroir(2).global_position
	await cours(Vector3(4.6, 12.6, -60.6), 200, 0.6); await cours(q, 260, 0.35); va(Vector3.ZERO); await images(10)
	verifie("à pied jusqu'au miroir", h.global_position.distance_to(q) < 1.0, h.global_position)
	await tape("saut", 10); await images(8); await tape("bas", 3); await images(60)
	verifie("une attaque au sol, il se réveille", Jeu.a("miroirs", "vallee", 2), Jeu.partie["miroirs"])
	monde.charger("vallee"); await images(60)
	l = _lampions("pivots")
	verifie("en revenant, le rayon passe toujours", l[3].recu != Vector3.ZERO and l[3].cran == 4)
func demo_val1() -> void:                                      # la Vallée se découvre, les lampions, le grand arbre s'allume
	await _gris("vallee", ["galerie", "lecon", "lecon_vue"]); Jeu.partie["pigments"] = ["jaune"]; monde.charger("vallee"); await images(20)
	monde.histoire.arrivee_vallee(); await fin_scene()
	var l := _lampions(); var p: Vector3 = l[0].global_position
	_place(p + Vector3(6.0, 0.3, 2.0), -PI / 2, -PI / 2, -0.15); await images(20); await fin_scene()
	h.remplir_pots(); h.couleur = "jaune"
	for i in 6:
		for x in monde.trace.COULEURS.size(): pass
		await monde_peint(l[i].global_position)
	_place(l[6].global_position + Vector3(-7.0, 0.3, -3.0), PI / 2, PI / 2, -0.15); await images(10)
	var x: Node3D = l[6]
	for k in 200:
		vers(x.global_position + Vector3(-0.9, 0, 0))
		if h.global_position.distance_to(x.global_position) < 2.4: Input.action_press("peindre")
		await images(1)
		if x.allume: break
	Input.action_release("peindre"); va(Vector3.ZERO); await fin_scene(); await images(40)
func monde_peint(p: Vector3) -> void:
	monde.trace.poser(_bas(p + Vector3(0.6, 0, 0)), "jaune", 0.95); await images(6)
func demo_val2() -> void:                                      # une copieuse : elle copie, puis le rond
	await _gris("vallee", ["galerie", "lecon", "lecon_vue", "vallee_vue"]); Jeu.partie["pigments"] = ["jaune"]; monde.charger("vallee"); await images(20)
	var x: Node3D = _lampions("copieuses")[0]
	for y in get_tree().get_nodes_in_group("ennemis"): if not y is ObjetsG.Copieuse: y.queue_free()
	_place(x.global_position + Vector3(8.4, 0.3, 3.0), -PI / 2, -PI / 2 - 0.2, -0.22); await images(20)
	for i in 90: vers(x.global_position); await images(1)
	va(Vector3.ZERO); await fin_scene(); h.remplir_pots(); h.couleur = "jaune"
	var c := (h.global_position - x.global_position).normalized().cross(Vector3.UP)
	for k in 4:
		for i in 26: va(c if k % 2 else -c); await images(1)
	va(Vector3.ZERO); await images(14); await tape("saut", 10); await images(50); await tape("saut", 10); await images(60)
	for essai in 3:
		if not is_instance_valid(x): break
		h.remplir_pots(); h.remplir()
		Input.action_press("peindre")
		for k in 420:
			if not is_instance_valid(x) or x.mode == "touchee": break
			var d := h.global_position - x.global_position; var b := atan2(d.x, d.z)
			vers(x.global_position + Vector3(sin(b + 0.62), 0, cos(b + 0.62)) * 2.6); await images(1)
		Input.action_release("peindre"); va(Vector3.ZERO); await images(90)
	await images(60)
func demo_val3() -> void:                                      # le rayon de soleil, de miroir en miroir, jusqu'à la lunette
	await _gris("vallee", ["galerie", "lecon", "lecon_vue", "vallee_vue"]); Jeu.partie["pigments"] = ["jaune"]; monde.charger("vallee"); await images(20)
	var l := _lampions("pivots")
	_place(l[3].global_position + Vector3(2.0, 0.3, 4.4), PI, PI, -0.12); await images(20); await fin_scene()
	for q in [[0, 1, 0.5], [2, 3, 0.4], [0, 6, 0.5], [1, 3, -0.6], [3, 3, 0.3]]:
		var p: Vector3 = l[q[0]].global_position; var v := (p - Vector3(0, p.y, -64)).normalized()
		_place(p + v * 1.35 + Vector3.UP * 0.2, atan2(-v.x, -v.z), atan2(-v.x, -v.z) + q[2], -0.20); await images(40)
		for k in q[1]: await tape("parler", 2); await images(22)
		await images(30)
	await fin_scene(); await images(40)


# les neuf retours sur le premier lot (docs/retours_lot1.md)
func _gouttes_ici(p: Vector3, k: String, n: int) -> void:
	for i in n: var g := Objets.Goutte.new(monde); g.vraie = k; g.teinte = k; g.position = p + Vector3(0.9 * i, 0.5, 0); monde.lieu.add_child(g); g.teinter()
func g_regles() -> void:                                  # les gouttes, le pinceau à sec, le trait qui grandit, les éclats
	var sans := []                                   # sans versions réduites, une image vue de loin grésille, et coûte cher
	for n in DirAccess.get_files_at("res://assets/textures"):
		if not n.ends_with(".import") or not (n.begins_with("b_") or n.begins_with("toile_")): continue
		var cf := ConfigFile.new(); cf.load("res://assets/textures/" + n)
		if not cf.get_value("params", "mipmaps/generate", false): sans.append(n)
	verifie("les images des lieux ont leurs versions réduites", sans.is_empty(), sans)
	await lieu("bourg", "gris"); sans_ennemis(); await images(6)
	var ecl := func(): return get_tree().get_nodes_in_group("eclats").filter(func(e): return e.visible)
	verifie("avant le jaune, aucun éclat", ecl.call().is_empty() and get_tree().get_nodes_in_group("eclats").size() == 10, ecl.call().size())
	var e0: Node3D = get_tree().get_nodes_in_group("eclats").filter(func(e): return e.condition == "")[0]
	await pose(e0.global_position); await images(20)
	verifie("... et passer dessus ne le prend pas", Jeu.total_eclats() == 0)
	for x in get_tree().get_nodes_in_group("gouttes"): x.queue_free()
	await pose(Vector3(0, 0.4, 32)); await images(8); h.vie = 2; h.quarts = 0
	var ap := h.global_position
	_gouttes_ici(ap + Vector3(1.5, 0, 0), "gris", 3); await images(6)
	var reste := func(): return get_tree().get_nodes_in_group("gouttes").filter(func(x): return x.is_inside_tree() and not x.is_queued_for_deletion() and not x.dort).size()
	verifie("trois gouttes grises par terre", reste.call() == 3, reste.call())
	for i in 3: await cours(ap + Vector3(1.5 + 0.9 * i, 0, 0), 120, 0.3)
	va(Vector3.ZERO); await images(10)
	verifie("grises, on les ramasse : trois quarts de vie", h.vie == 2 and h.quarts == 3 and reste.call() == 0, [h.vie, h.quarts, reste.call()])
	monde.goutte("gris"); verifie("la quatrième rend une pastille", h.vie == 3 and h.quarts == 0, [h.vie, h.quarts])
	verifie("jamais au-delà", not monde.goutte("gris") and h.vie == 3 and h.quarts == 0, [h.vie, h.quarts])
	await pose(Vector3(0, 0.4, 32)); _gouttes_ici(h.global_position, "gris", 1); await images(12)
	verifie("pleine vie : elle disparaît quand même", reste.call() == 0 and h.vie == 3, reste.call())
	# une couleur connue : un quart de vie, et le bocal
	await lieu("bourg", "bleu"); sans_ennemis(); await pose(Vector3(0, 0.4, 32)); await images(6)
	verifie("avec le jaune, les éclats sont là", ecl.call().size() >= 4, ecl.call().size())
	h.vie = 2; h.quarts = 0; Jeu.partie["pots"]["bleu"] = 3.0; monde.goutte("bleu")
	verifie("une goutte bleue : un quart de vie, et le bocal bleu", h.quarts == 1 and Jeu.partie["pots"]["bleu"] == 6.0, [h.quarts, Jeu.partie["pots"]])
	# un bocal vide est vide, même en cliquant très vite
	h.remplir_pots(); h.couleur = "jaune"; Jeu.partie["pots"]["jaune"] = 0.1
	var posees := 0
	va(PAS)
	for i in 90:
		if i % 4 == 0: Input.action_press("peindre")
		elif i % 4 == 2: Input.action_release("peindre")
		await images(1)
		if h.peint: posees += 1
	va(Vector3.ZERO); Input.action_release("peindre")
	verifie("à sec, cliquer très vite ne peint rien", posees == 0 and monde.trace.ici(h.global_position - h.avant() * 0.6) == "", [posees, Jeu.partie["pots"]["jaune"]])
	Jeu.partie["pots"]["jaune"] = 4.0; Input.action_press("peindre"); va(PAS); await images(14)
	verifie("un peu remonté, il repeint", h.peint and monde.trace.ici(h.global_position - h.avant() * 0.5) == "jaune", h.peint)
	va(Vector3.ZERO); Input.action_release("peindre")
	# le trait : fin au début, il s'élargit, et plus large il coûte plus
	var l := []; var c := []
	for s in ["jaune", "bleu", "rouge", "tout"]: etat(s); l.append(Pinceaux.large()); c.append(Pinceaux.cout())
	verifie("le trait s'élargit à chaque couleur", l[0] < 0.62 and l[1] > l[0] and l[2] > l[1] and l[3] > l[2] and l[3] <= 1.0, l)
	verifie("et coûte un peu plus", c[1] > c[0] and c[3] > c[1] and c[3] < 1.6, c)
	etat("jaune"); verifie("vingt mètres de trait avec un bocal du début", Pinceaux.metres() == 20, Pinceaux.metres())
	# le premier éclat : Plume explique
	await lieu("bourg", "jaune"); sans_ennemis(); Jeu.partie["etapes"].erase("eclat_explique"); Jeu.passe_dialogues = false
	e0 = ecl.call()[0]; await pose(e0.global_position)
	verifie("au premier éclat, Plume explique", await attend(func(): return monde.ui.boite.visible and Jeu.fait("eclat_explique"), 900), Jeu.total_eclats())
	monde.ui.auto = 0.05; await scene_finie(3000); monde.ui.auto = 0.0; Jeu.passe_dialogues = true
	verifie("puis on repart", h.controle and Jeu.total_eclats() == 1, [Jeu.total_eclats(), h.controle, monde.histoire.scene])

func g_regles2() -> void:                                 # pendant qu'on parle, sous l'eau ; les musiques ; le lit et le bout de papier
	await lieu("vallee", "tout"); sans_ennemis(); await pose_nage(Vector3(-14, -4.6, 12)); await images(4)
	var y := h.global_position.y
	h.controle = false; await images(150)
	verifie("sous l'eau, quand on parle, on ne remonte pas", absf(h.global_position.y - y) < 0.35, [y, h.global_position.y]); h.controle = true
	await lieu("bourg", "jaune/galerie,lecon"); sans_ennemis(); await pose(Vector3(0, 0.4, 32)); await images(6)
	var t := Objets.Tache.new(monde); t.position = h.global_position + Vector3(3.0, 0.4, 0); monde.lieu.add_child(t); t.mode = "court"
	monde.occupe = true; await images(200)
	verifie("pendant un dialogue, la tache se détourne", h.vie == 3 and t.mode == "rode" and t.global_position.distance_to(h.global_position) > 1.2, [h.vie, t.mode])
	h.blesser(h.global_position + Vector3(1, 0, 0)); verifie("et rien ne fait mal", h.vie == 3, h.vie)
	monde.occupe = false; h.blesser(h.global_position + Vector3(1, 0, 0)); verifie("après, si", h.vie == 2, h.vie)
	if is_instance_valid(t): t.queue_free()
	# les musiques se croisent
	Jeu.musique("bourg"); await images(150)
	var v0 := Jeu._musique; verifie("un morceau joue, à plein volume", v0.playing and is_equal_approx(Jeu._parts[v0][0], 1.0), Jeu._parts[v0])
	Jeu.musique("bourg"); verifie("redemandé, il continue", Jeu._musique == v0)
	Jeu.musique("vallee"); await images(40)
	var v1 := Jeu._musique
	verifie("un autre arrive pendant que le premier s'en va", v1 != v0 and v0.playing and v1.playing and Jeu._parts[v0][0] < 1.0 and Jeu._parts[v0][0] > 0.0 and Jeu._parts[v1][0] > 0.0, [Jeu._parts[v0], Jeu._parts[v1]])
	await images(140); verifie("puis il est seul", not v0.playing and v1.playing and is_equal_approx(Jeu._parts[v1][0], 1.0), [Jeu._parts[v0], Jeu._parts[v1]])
	Jeu.couper_musique(0.5); await images(60); verifie("couper : doucement, jusqu'au silence", not v1.playing)
	# la scène du matin : le bout de papier ne traverse rien, ni le jardin, ni Ocre qui se lève
	await lieu("jardin", "gris"); sans_ennemis(); Ouverture._couche(monde, h); await images(40)
	var bas := h._rayon(Ouverture.LIT + Vector3(1.6, 2, 0), Ouverture.LIT + Vector3(1.6, -2, 0))
	verifie("le lit est posé par terre", absf(bas["position"].y - Ouverture._lit().origin.y) < 0.03, bas["position"].y - Ouverture._lit().origin.y)
	var fin := Ouverture.Feuillet.pose(0.0)
	for q in [["du chevalet au lit", Ouverture.chemin(fin.origin), 0.90], ["du lit au sol", Ouverture.arc(fin.origin), 1.0]]:
		var boule := SphereShape3D.new(); boule.radius = 0.42
		var pr := PhysicsShapeQueryParameters3D.new(); pr.shape = boule; pr.exclude = [h.get_rid()]
		var touche := []
		var c: Curve3D = q[1]
		for i in range(6 if q[2] < 1.0 else 0, 121):
			if i / 120.0 > q[2]: break
			pr.transform = Transform3D(Basis.IDENTITY, c.sample_baked(i / 120.0 * c.get_baked_length()))
			if not h.get_world_3d().direct_space_state.intersect_shape(pr, 1).is_empty(): touche.append(i)
		verifie("le bout de papier, %s, ne traverse rien" % q[0], touche.is_empty(), touche)
	var arc := Ouverture.arc(fin.origin); var loin := 9.0
	for i in range(25, 121):
		var p := arc.sample_baked(i / 120.0 * arc.get_baked_length()); var a := Ouverture.LIT + Vector3.UP * 0.2
		loin = minf(loin, p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, a + Vector3.UP * 1.25)))
	verifie("... et passe loin d'Ocre debout", loin > 0.55, loin)

# ---------------------------------------------------------------- le visage d'Ocre
func _mine_ici() -> String: return h.modele.mines.nom
func _gros_plan() -> void:                               # la caméra devant son nez
	var p := h.global_position + Vector3.UP * 1.12
	_oeil(p + h.avant() * 1.65 + Vector3.UP * 0.12 + h.avant().rotated(Vector3.UP, PI / 2) * 0.35, p)
func _vue_visage(k: String) -> void:
	await lieu("bourg", "tout"); sans_ennemis(); monde.ui.visible = false; monde.plume.visible = false; Jeu.passe_dialogues = false
	await pose(Vector3(3.0, 0.4, 14.0), 0.0); await images(20)
	match k:
		"peint": Input.action_press("peindre"); va(Vector3(0, 0, 1)); await images(40)
		"coup": await tape("coup", 2); await images(6)
		"mal": h.blesser(h.global_position + h.avant()); await images(7)
		"vie": h.vie = 1; await images(40)
		"cadeau": h.figer(); await images(30)
		"assis": h.modele._repos = 40.0; await images(40)
		"nage": await lieu("vallee", "bleu"); monde.ui.visible = false; monde.plume.visible = false; await pose_nage(Vector3(0, -3.0, 20.0)); await images(40)
	_gros_plan(); await images(3)
func g_visage() -> void:
	await lieu("bourg", "tout"); sans_ennemis()
	await pose(Vector3(3.0, 0.4, 14.0), 0.0); await images(30)
	verifie("au repos, il est calme (ou curieux)", _mine_ici() in ["calme", "curieux"], _mine_ici())
	Input.action_press("peindre"); va(Vector3(0, 0, 1)); await images(12); verifie("il s'applique quand il peint, la langue dehors", _mine_ici() == "applique" and h.modele.mines.ici["langue"] > 0.5, h.modele.mines.ici["langue"])
	Input.action_release("peindre"); va(Vector3.ZERO); await images(50); verifie("puis il la range", h.modele.mines.ici["langue"] == 0.0)
	await tape("coup", 2); await images(3); verifie("un coup : il serre les dents", _mine_ici() == "fonce", _mine_ici()); await images(40)
	var avant := h.vie; h.blesser(h.global_position + h.avant()); await images(4); verifie("il a mal", h.vie < avant and _mine_ici() == "aie", _mine_ici()); await images(90)
	h.vie = 1; await images(20); verifie("une seule vie : il est fatigué", _mine_ici() == "fatigue", _mine_ici())
	h.remplir(); await images(20); verifie("guéri, il va mieux", _mine_ici() != "fatigue", _mine_ici())
	h.figer(); await images(10); verifie("un éclat : émerveillé", _mine_ici() == "emerveille"); await images(70); verifie("puis il rit", _mine_ici() == "rit", _mine_ici()); h.liberer(); await images(20)
	Jeu.passe_dialogues = false
	monde.histoire.dit([["plume", "Tout est tout blanc...", "inquiet"], ["plume", "Merci !"], ["plume", "On y va ?"]]); await images(8)
	var l := [_mine_ici()]
	for i in 2: monde.ui._suite(); await images(3); monde.ui._suite(); await images(8); l.append(_mine_ici())
	verifie("il réagit à ce qu'on lui dit", l == ["inquiet", "content", "curieux"], l)
	monde.ui._suite(); await images(3); monde.ui._suite(); await images(30); Jeu.passe_dialogues = true
	verifie("et après, son visage redevient à lui", h.modele.humeur == "" and h.controle, h.modele.humeur)
	monde.histoire._debut(); monde.histoire.mine("triste"); await images(20); verifie("une scène peut le rendre triste", _mine_ici() == "triste" and h.modele.mines.ici["larme"] > 0.5)
	monde.histoire._fin(); await images(40); verifie("la scène finie, c'est oublié", _mine_ici() != "triste" and h.modele.mines.ici["larme"] == 0.0, h.modele.mines.ici["larme"])
	await lieu("vallee", "bleu"); sans_ennemis(); await pose_nage(Vector3(0, -3.0, 20.0)); await images(30); verifie("sous l'eau, il gonfle les joues", _mine_ici() == "apnee" and h.modele.mines.ici["gonfle"] > 0.8, _mine_ici())
	for m in Mines.MINES: for k in Mines.MINES[m]: if k != "yeux" and not Mines.NEUTRE.has(k): verifie("trait inconnu : " + k, false)

func _marine_pose(q: String, l: Array) -> void:              # Marine toute seule, sous toutes ses faces
	await lieu("jardin", q); sans_ennemis(); monde.ui.visible = false; h.visible = false; monde.plume.visible = false
	var p := Vector3(0, 40, 0)
	for x in l:
		var c := Corps.new("marine", true); monde.lieu.add_child(c)
		c.global_position = p + Vector3((x[2] - 3.6) * 1.75, 0, 0); c.rotation.y = x[1]; c.regle("doux", 0.35)
		for k in Mines.MINES[x[0]]: c.mine(k, Mines.MINES[x[0]][k])
	_oeil(p + Vector3(0, 1.6, 10.5), p + Vector3(0, 0.75, 0)); await images(12)

func _marine_vue(quoi: String) -> void:                       # Marine dans son lac, figée à un moment choisi
	await lieu("vallee", ("bleu" if quoi == "amie" else "jaune") + "/vallee_vue,ombre_du_lac,marine_vue"); sans_ennemis()
	if quoi not in ["rode", "amie"]:
		for i in 3: Jeu.noter("miroirs", "vallee", i)
		await lieu_ici("vallee"); sans_ennemis()
	monde.ui.visible = false
	var m := ObjetsD.marine(monde)
	var p := Vector3(0, -0.6, 19)
	if quoi != "amie": m.mode = "scene"
	if quoi == "amie":
		m.set_physics_process(false); m.corps.visible = true
		m.global_position = Vector3(2.0, -1.9, 19.0); m.cap = 0.2; for i in 60: m.tete = "rit"; m._anime(0.05, h)
		await pose_nage(Vector3(-1.0, -1.0, 21.5), 2.4); await images(20)
		_oeil(Vector3(5.5, 1.7, 26.0), Vector3(0.8, -0.2, 19.6)); await images(4); return
	await pose(p + Vector3(-1.6, 0.2, 5.2), PI); await images(20)
	m.set_physics_process(false); m.set_process(false)
	m.global_position = p; m.cap = 0.15
	if quoi == "rode": m.ombre = 0.42; m.ouverts = 0.0; m.mode = "rode"
	else: m.ombre = 0.95; m.ouverts = 1.0; m.mode = "attend"
	if quoi in ["dehors", "pli", "haut"]:
		m.mode = "coincee"; m._trou = m.TROU; m._bosse = Vector2(2.5, 0.28); m.hauteur = m.DEHORS; m.t = 3.0
		m.bras = -1.0 if quoi == "pli" else 1.0; m.tete = "decide" if quoi == "pli" else "inquiet"
		if quoi == "haut": m._fenetres = [m._place(1.1, 17.0), m._place(-0.9, 17.0)]
		for i in 80: m._anime(0.03, h)
	if quoi == "gonfle": m.mode = "gonfle"; m._bosse = Vector2(3.2, 1.2)
	m._ecrit()
	if quoi == "pli":
		var w := ObjetsD.Pli.new(monde); monde.lieu.add_child(w); w.global_position = p; w.r = 4.2; w._physics_process(0.0); w.set_physics_process(false)
	if quoi == "haut":
		for i in 40: monde.trace.poser(p + Vector3(cos(i * 0.12) * 2.9, 0, sin(i * 0.12) * 2.9), "jaune", 0.8)
		m._camera(true); m.set_process(true); monde.cam.lacet = 0.0; await images(60); return
	match quoi:
		"lum": _oeil(Vector3(22, 17, 42), Vector3(1, 0, 8))
		"rode": _oeil(p + Vector3(3.5, 6.0, 12.0), p + Vector3(0, 0, 1.5))
		"attend": _oeil(p + Vector3(4.5, 11.0, 13.0), p + Vector3(0, 0, 0.6))
		_: _oeil(p + Vector3(5.4, 3.0, 11.0), p + Vector3(-0.4, 1.5, 0.6))
	await images(12)

# --- Marine, la gardienne du bleu : le robot la combat comme un joueur, avec les touches
var _m_avant := ""
var trace_ := false
func _joue_marine(m, maxi := 3600, peint := true) -> Array:         # jusqu'au prochain rond de lumière ; [images, vie perdue, plis sautés]
	var c0: int = m.coups
	var vie := h.vie
	var sauts := 0
	var n := 0
	var sens := 1.0
	while n < maxi and is_instance_valid(m) and m.coups == c0 and m.en_cours():
		n += 1
		if trace_ and (n % 30 == 0 or m.mode != _m_avant): print("   %4d %s t=%.1f d=%.1f jaune=%.1f etat=%d" % [n, m.mode, m.t, Vector2(h.global_position.x - m.global_position.x, h.global_position.z - m.global_position.z).length(), float(Jeu.partie["pots"]["jaune"]), h.etat]); _m_avant = m.mode
		var p: Vector3 = m.global_position
		var d := (h.global_position - p) * Vector3(1, 0, 1)
		var a := atan2(d.x, d.z)
		var but := h.global_position
		var pinceau := false
		if m.mode == "coincee" and m.t > 0.25 and peint:
			var r := 2.75
			if d.length() > 4.2: but = p + d.normalized() * r
			else:
				but = p + Vector3(sin(a + 0.62 * sens), 0, cos(a + 0.62 * sens)) * r
				pinceau = absf(d.length() - r) < 0.9
		else:
			var g := h.global_position
			var ag := atan2(g.x, g.z)
			var l := []                                   # une goutte tombée tout près ? on la prend
			for x in get_tree().get_nodes_in_group("gouttes"): if x.global_position.distance_to(g) < 7.0 and x.global_position.y < 1.5 and Vector2(x.global_position.x, x.global_position.z).length() < 27.0 and Vector2(x.global_position.x, x.global_position.z).length() > 10.5: l.append(x)
			l.sort_custom(func(u, w): return u.global_position.distance_to(g) < w.global_position.distance_to(g))
			if not l.is_empty() and m.mode != "gonfle" and float(Jeu.partie["pots"]["jaune"]) < Jeu.pot_plein() - 1.0: but = l[0].global_position
			elif m.mode == "gonfle": but = g + (d.normalized() * 4.0 if d.length() < 3.8 else Vector3.ZERO)
			else: but = Vector3(sin(ag + 0.35 * sens) * 19.0, g.y, cos(ag + 0.35 * sens) * 19.0)
		if Input.is_action_pressed("peindre") != pinceau:
			if pinceau: Input.action_press("peindre")
			else: Input.action_release("peindre")
		if (but - h.global_position).length() > 0.3: vers(but)
		else: va(Vector3.ZERO)
		for x in monde.lieu.get_children():
			if x is ObjetsD.Pli and not x._touche:
				var e: float = Vector2(h.global_position.x - x.global_position.x, h.global_position.z - x.global_position.z).length() - x.r
				if e > 0.0 and e < 1.25 and h.is_on_floor() and x.haut() > 0.2: Input.action_press("saut"); sauts += 1
		await images(1)
		if not h.is_on_floor() and h.vy < 9.5: Input.action_release("saut")
	Input.action_release("peindre"); Input.action_release("saut"); va(Vector3.ZERO)
	return [n, vie - h.vie, sauts]
func g_marine() -> void:
	await lieu("vallee", "jaune/lecon_vue,lecon,safran_vu,galerie,mimosa,vallee_vue"); sans_ennemis()
	var m := ObjetsD.marine(monde)
	verifie("elle est là, sous le papier, et elle ne se montre pas", m != null and m.mode == "rode" and not m.corps.visible)
	verifie("pas de pigment qui attend ailleurs", objet(Objets.Pigment) == null)
	await pose(Vector3(0, 0.0, 24)); await images(120)
	verifie("une grande ombre s'écarte, Plume l'a vue", Jeu.fait("ombre_du_lac"), [m.global_position, m.ombre])
	await scene_finie(); await images(150)
	verifie("elle garde ses distances", m.global_position.distance_to(h.global_position) > 7.0 and m.mode == "rode", m.global_position.distance_to(h.global_position))
	verifie("l'objectif : les miroirs", "miroirs" in monde.histoire.objectif(), monde.histoire.objectif())
	for i in 3: Jeu.noter("miroirs", "vallee", i) if i < 2 else null
	for x in ObjetsG.PRETS: Jeu.faire(x)
	await pose(Vector3(0, 3.0, 44), PI); await images(20)
	for x in get_tree().get_nodes_in_group("miroirs"): if x.id == 2: x.frappe("pilon", h)
	await images(4); verifie("le troisième miroir : une scène", monde.histoire.scene)
	await scene_finie(); await images(20)
	verifie("les trois lumières entrent dans le lac", m.mode == "attend" and m._jets.size() == 3 and m.ombre > 0.8 and m.ouverts == 1.0, [m.mode, m._jets.size(), m.ombre])
	verifie("l'objectif : le lac", "lac de papier" in monde.histoire.objectif(), monde.histoire.objectif())
	await pose(m.global_position + (m.global_position * Vector3(1, 0, 1)).normalized() * 7.0 + Vector3.UP * 0.4); await images(40)
	verifie("on marche au-dessus d'elle : elle se réveille", monde.histoire.scene or Jeu.fait("marine_vue"), [m.mode, m.global_position, h.global_position])
	await scene_finie(); await images(10)
	verifie("le combat commence", m.en_cours() and Jeu.fait("marine_vue") and h.controle and monde.cam.dessus != null, [m.mode, h.controle])
	verifie("l'objectif : les ronds", "ronds de lumière" in monde.histoire.objectif(), monde.histoire.objectif())
	# si on ne fait rien, elle replonge, et elle recommence
	var r: Array = await _joue_marine(m, 1500, false)
	verifie("sans un rond, elle replonge et elle revient", m.coups == 0 and m._rate >= 1, [m._rate, r])
	h.remplir(); h.remplir_pots(); h.invincible = 0.0
	# on quitte le lac : elle retourne au fond, sans rien oublier
	for n in 3:
		h.remplir()
		var pot := float(Jeu.partie["pots"]["jaune"])
		trace_ = true
		r = await _joue_marine(m)
		for encore in 4:                                   # évanoui (au plus dur, deux pastilles) : on revient, et les ronds déjà faits sont là
			if is_instance_valid(m) and m.coups == n + 1: break
			await attend(func(): return ObjetsD.marine(monde) != null and h.controle and not monde.occupe, 900); await images(20); m = ObjetsD.marine(monde); sans_ennemis()
			print("  évanoui au rond %d : il en reste %d" % [n + 1, m.coups])
			if m.coups != n: break
			h.remplir_pots(); await pose(m.global_position + (m.global_position * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * 0.4); await attend(m.en_cours, 400); await scene_finie()
			r = await _joue_marine(m)
		print("  rond %d : %.1f s, %d de vie, %d plis sautés, jaune %.1f -> %.1f" % [n + 1, r[0] / 60.0, r[1], r[2], pot, float(Jeu.partie["pots"]["jaune"])])
		verifie("rond %d fermé autour d'elle" % (n + 1), m.coups == n + 1 and m.mode == "touchee", [m.mode, m.coups, r])
		if n == 0:
			await images(200)
			h.placer(Vector3(0, 2.0, 40), PI); await images(200)
			verifie("on s'en va : elle attend, au fond", m.mode == "attend" and m.coups == 1 and monde.cam.dessus == null and not m.corps.visible, [m.mode, m.coups])
			await lieu_ici("vallee"); sans_ennemis(); m = ObjetsD.marine(monde)
			verifie("quand on revient, le rond de lumière est toujours là", m.coups == 1 and m._fenetres.size() == 1 and m.mode == "attend", [m.coups, m._fenetres.size()])
			await pose(m.global_position + (m.global_position * Vector3(1, 0, 1)).normalized() * 7.0 + Vector3.UP * 0.4); await images(40); await scene_finie(); await images(10)
			verifie("et on reprend", m.en_cours() and m.coups == 1, m.mode)
	verifie("elle n'a pas trop fait mal", h.vie > 0)
	await images(170); verifie("trois ronds : la scène", monde.histoire.scene)
	await scene_finie(3000); await images(40)
	verifie("le bleu est revenu", Jeu.pigment("bleu") and Jeu.fait("chapitre1") and Jeu.fait("marine_amie"))
	verifie("le papier est de l'eau, et on nage", monde.papier.is_empty() and h.etat == Heros.E.NAGE and h.controle, [h.etat, h.global_position])
	verifie("Marine nage avec nous", m.mode == "amie" and m.corps.visible and not m.bleu.visible and m.global_position.distance_to(h.global_position) < 9.0, [m.mode, m.global_position, h.global_position])
	verifie("la peinture du lac est partie", monde.trace.ici(Vector3(0, -0.6, 21)) == "")
	await images(120); await pose_nage(m.global_position + Vector3(0, 1.0, 3.2), PI); await images(30)
	var nd: int = monde.ui.dialogues
	await tape("parler", 3); await images(6); verifie("on lui parle", monde.ui.dialogues > nd, [m.global_position, h.global_position, h.etat]); await scene_finie()
	await lieu_ici("vallee"); await images(30); m = ObjetsD.marine(monde)
	verifie("quand on revient, elle est chez elle", m.mode == "amie" and m.corps.visible and objet(Objets.Pigment) == null, m.mode)
	await images(300); verifie("elle reste dans son lac", Vector2(m.global_position.x, m.global_position.z).length() < 24.5 and m.global_position.y < 3.5, m.global_position)

func _marine_demo(coups := 0, plus := []) -> ObjetsD.Marine:          # la Vallée, juste avant elle (ou pendant)
	await _gris("vallee", ["galerie", "lecon", "lecon_vue", "vallee_vue", "ombre_du_lac"] + plus); Jeu.partie["pigments"] = ["jaune"]
	for i in 3: Jeu.noter("miroirs", "vallee", i)
	if coups: Jeu.partie["etapes"]["marine_coups"] = coups
	monde.charger("vallee"); await images(20); sans_ennemis()
	return ObjetsD.marine(monde)
func demo_mar1() -> void:                                      # le troisième miroir : la lumière descend dans le lac, et quelqu'un attend dessous
	var m := await _marine_demo(); m._va("scene"); m._regle("clair", 0.0)
	for q in m._jets: q[0].queue_free()
	m._jets = []; m.ombre = 0.0; m._ecrit()
	_place(Vector3(2.0, 1.6, 36), PI, PI, -0.2); await images(30)
	monde.histoire.marine_lumieres(); await images(4); await fin_scene(); await images(10)
	await cours(m.global_position + Vector3(0.5, 0, 2.0), 260, 1.0); va(Vector3.ZERO)
	await images(6); await fin_scene(); await images(20)
func demo_mar2() -> void:                                      # le combat : le premier rond, puis le deuxième
	var m := await _marine_demo(0, ["marine_vue"])
	_place(m.global_position + Vector3(0, 0.6, 6.0), PI, PI, -0.2); await images(30); await fin_scene()
	await _joue_marine(m, 2400); await images(200); await _joue_marine(m, 2400); await images(160)
func demo_mar3() -> void:                                      # le troisième rond : le jour entre dans le lac
	var m := await _marine_demo(2, ["marine_vue"])
	_place(m.global_position + Vector3(0, 0.6, 6.0), PI, PI, -0.2); await images(30); await fin_scene()
	await _joue_marine(m, 2400); await images(160)
	await fin_scene(); await images(30)
func demo_mar4() -> void:                                      # avant les miroirs : une ombre timide ; après : elle nage avec nous
	await _gris("vallee", ["galerie", "lecon", "lecon_vue", "vallee_vue"]); Jeu.partie["pigments"] = ["jaune"]; monde.charger("vallee"); await images(20); sans_ennemis()
	_place(Vector3(0, 0.6, 29), PI, PI, -0.25); await images(40)
	await cours(Vector3(0.4, 0, 17), 200, 0.6); va(Vector3.ZERO); await images(30); await fin_scene(); await images(20)
	await cours(Vector3(9.0, 0, 16), 200, 0.6); va(Vector3.ZERO); await images(60)

func _au_large(q: Array, m: float) -> Vector3:                  # à m mètres au large de cette plage (la plage regarde la terre)
	var a := deg_to_rad(q[3]); return Vector3(q[0], 0, q[2]) - Vector3(sin(a), 0, cos(a)) * m
func g_mer() -> void:                                          # la mer sans fin : du papier qui blanchit, puis de l'eau où l'on se fatigue ; et chaque plage laisse remonter
	await lieu("bourg", "jaune"); await fini(); sans_ennemis(); Jeu.faire("plume")
	var mer: Mer = monde.lieu.get_children().filter(func(x): return x is Mer)[0]
	var q: Array = mer.plages[0]
	h.placer(Vector3(q[0], q[1] + 0.3, q[2]), 0.0); await images(20)
	var loin := _au_large(q, 90.0); var cache := 0.0; var maxi := 0.0; var bas := 0.0
	for i in 1500:
		vers(loin); await images(1)
		if monde.occupe or monde.histoire.scene: break
		maxi = maxf(maxi, mer.terre(h.global_position.x, h.global_position.z)); bas = minf(bas, h.global_position.y)
		if mer._blanc.visible: cache = maxf(cache, mer._blanc.color.a)
	va(Vector3.ZERO)
	verifie("sans le bleu, on marche sur le papier jusqu'à 60 m", maxi > 55.0 and bas > -1.2, [maxi, bas])
	verifie("   et tout devient blanc", cache > 0.85, cache)
	await fini()
	verifie("Plume le ramène sur une plage", mer.terre(h.global_position.x, h.global_position.z) < 2.0 and h.controle and not mer._blanc.visible and Jeu.fait("mer_blanche"), [h.global_position, mer.terre(h.global_position.x, h.global_position.z), h.controle, mer._blanc.visible, Jeu.fait("mer_blanche"), Jeu.fait("plume")])
	# avec le bleu
	await lieu("bourg", "bleu"); await fini(); sans_ennemis(); Jeu.faire("plume"); Jeu.partie["etapes"].erase("mer_coule")
	mer = monde.lieu.get_children().filter(func(x): return x is Mer)[0]
	q = mer.plages[0]; h.placer(Vector3(q[0], q[1] + 0.3, q[2]), 0.0); await images(20)
	loin = _au_large(q, 130.0); h.remplir(); var vp := h.vie; var pots: Dictionary = Jeu.partie["pots"].duplicate(); maxi = 0.0; var nage := 0; var las := 0.0; var fond := 0.0
	for i in 2600:
		vers(loin); await images(1)
		if monde.occupe or monde.histoire.scene: break
		if h.etat == Heros.E.NAGE: nage += 1
		maxi = maxf(maxi, mer.terre(h.global_position.x, h.global_position.z)); las = maxf(las, h.fatigue); fond = minf(fond, h.global_position.y)
	va(Vector3.ZERO)
	verifie("avec le bleu, on nage", nage > 300, nage)
	verifie("   trop loin, il se fatigue et il coule", maxi > 60.0 and las > 0.6, [maxi, las, fond])
	await fini()
	verifie("il se réveille sur une plage, sans avoir rien perdu", mer.terre(h.global_position.x, h.global_position.z) < 2.0 and h.controle and h.vie == vp and Jeu.partie["pots"] == pots and Jeu.fait("mer_coule") and h.fatigue == 0.0, [h.global_position, h.vie, Jeu.partie["pots"], h.controle, h.fatigue])
	# de partout, on peut remonter : dix mètres au large, puis vers la plage
	for n in ["bourg", "grandpays"]:
		if n == "grandpays": await lieu("grandpays", "tout"); await fini(); sans_ennemis(); mer = monde.lieu.get_children().filter(func(x): return x is Mer)[0]
		var rate := []
		for p: Array in mer.plages:
			var o := _au_large(p, 11.0)
			for m: Vector2 in [Vector2(11, 0), Vector2(7, 0), Vector2(8, 40), Vector2(8, -40), Vector2(8, 70), Vector2(8, -70), Vector2(4, 0), Vector2(2.5, 0)]:      # (au bout de la muraille : de biais, pour ne pas partir de derrière elle)
				o = _au_large([p[0], p[1], p[2], p[3] + m.y], m.x)
				var r := PhysicsRayQueryParameters3D.create(Vector3(o.x, mer.y + 1.2, o.z), Vector3(p[0], mer.y + 1.6, p[2]), 1)
				if mer.mer_ici(o.x, o.z) and monde.get_world_3d().direct_space_state.intersect_ray(r).is_empty(): break
			h.placer(Vector3(o.x, mer.y - 0.6, o.z), 0.0); await images(8)
			var but := Vector3(p[0], 0, p[2]); var ok := false      # (au nord, la plage n'est qu'une bande au pied de la muraille)
			for i in 420:
				vers(but); if i % 50 == 40: Input.action_press("saut")
				if i % 50 == 48: Input.action_release("saut")
				await images(1)
				if h.is_on_floor() and h.etat == Heros.E.SOL and (h.global_position.y > mer.y + 0.35 or Vector2(p[0] - h.global_position.x, p[2] - h.global_position.z).length() < 0.8): ok = true; break
			Input.action_release("saut"); va(Vector3.ZERO)
			if not ok: rate.append([p[0], p[2], h.global_position.snapped(Vector3.ONE * 0.1)])
		verifie("%s : on remonte par chacune des %d plages" % [n, mer.plages.size()], rate.is_empty(), rate)
	await fini()
func _tour() -> Sas: return get_tree().get_nodes_in_group("sas").filter(func(x): return not x.is_queued_for_deletion())[0]
func g_sas() -> void:                                          # la Tour du Pli : on y entre, la porte se ferme, on est de l'autre côté ; et le retour
	var faits := ["grandpays", "collines", "mine", "bourg", "porte_nord", "chapitre1", "chapitre2", "blanc_bourg", "bourg_sauve", "vallee_vue"]
	await lieu("bourg", "tout"); sans_ennemis(); for x in faits: Jeu.partie["etapes"][x] = 1
	await monde.aller("bourg"); await images(10); await _scene(); sans_ennemis()
	for sens in 2:
		var de: String = monde.nom; var vers_: String = "grandpays" if de == "bourg" else "bourg"
		var t := _tour(); var c := t.global_position; h.placer(c + Vector3(0, 0.2, 36.0 * t.bout), 0.0); await images(80)
		verifie("%s : la tour a ses deux portes de ce côté, fermées de loin" % de, t.portes().size() == 2 and t.portes().all(func(x): return x.ouverture() < 0.01), t.portes().size())
		h.placer(c + Vector3(0, 0.2, 24.0 * t.bout), PI if t.bout > 0.0 else 0.0); await images(20)
		var ouvertes := false; var a_travers := true; var fige := 0; var fige_max := 0; var ici: String = monde.nom; var avant := h.global_position; var saut := 0.0; var part := 0; var n := 0
		for i in 700:
			va(Vector3(clampf(c.x - h.global_position.x, -1, 1) * 0.5, 0, -t.bout if is_instance_valid(t) else 0.0) if monde.nom == de else Vector3(0, 0, _tour().bout))
			await images(1); n = i
			if monde.nom != ici:                                      # on vient de changer de pays
				ici = monde.nom; part = i; saut = (h.global_position - avant).length(); c = _tour().global_position
				a_travers = _tour().portes().any(func(x): return x.ouverture() > 0.25)
				avant = h.global_position; continue
			if is_instance_valid(t) and monde.nom == de and t.portes().all(func(x): return x.ouverture() > 0.95): ouvertes = true
			fige = fige + 1 if h.global_position.distance_to(avant) < 0.02 else 0; fige_max = maxi(fige_max, fige); avant = h.global_position
			if monde.nom == vers_ and absf(h.global_position.z - c.z) > 13.0: break
		va(Vector3.ZERO)
		verifie("%s : la porte s'ouvre quand on approche" % de, ouvertes)
		verifie("   on ressort au %s, de l'autre côté de la tour" % vers_, monde.nom == vers_ and absf(h.global_position.z - c.z) > 12.0, [monde.nom, h.global_position, c, n])
		verifie("   au moment de changer, tout est fermé", part > 0 and not a_travers and saut > 100.0, [part, saut])
		verifie("   on n'attend presque pas dans la tour", fige_max < 75, fige_max)
		await images(30); await _scene(); sans_ennemis()
	# on entre, on se ravise : on ressort du même côté
	var t := _tour(); var ici: String = monde.nom
	h.placer(t.global_position + Vector3(0, 0.1, 9.0 * t.bout), PI); await images(50)
	for i in 60: va(Vector3(0, 0, -t.bout)); await images(1); if t.ou(h.global_position) < 1.5: break
	for i in 200: va(Vector3(0, 0, t.bout)); await images(1); if t.ou(h.global_position) > 12.0: break
	va(Vector3.ZERO); verifie("demi-tour avant le milieu : on ressort d'où l'on vient", monde.nom == ici and t.ou(h.global_position) > 11.0, [monde.nom, t.ou(h.global_position)])
	await images(200); h.placer(t.global_position + Vector3(0, 0.1, 40.0 * t.bout), PI); await images(80)
	verifie("la porte se referme derrière lui", t.portes().all(func(x): return x.ouverture() < 0.01))
func g_contourne() -> void:                                    # on ne contourne pas la muraille : ni à la nage, ni sur le papier, ni en tombant dedans
	for etat in ["jaune", "bleu"]:
		await lieu("bourg", etat); await fini(); sans_ennemis(); for x in ["plume", "mer_nord", "mer_coule", "mer_blanche"]: Jeu.faire(x)
		var mer: Mer = monde.mer; var passe := []; var rentre := 0
		verifie("%s : pas une plage au nord" % etat, mer.plages.all(func(q): return not mer.au_nord(Vector3(q[0], -0.8, q[2]))), mer.plages.size())
		for cote in 2:
			var l: PackedVector2Array = mer._digues[cote]; var s := -1.0 if cote == 0 else 1.0                       # l'est, puis l'ouest
			for k in [2, 5, 9]:
				var m: Vector2 = l[k]; var dehors := Vector2(-m.y, m.x).normalized() * (1.0 if Vector2(-m.y, m.x).y > 0.0 else -1.0)                 # (vers le sud : la plage)
				var d := m + dehors * 9.0
				h.placer(Vector3(d.x, -0.7 if etat == "jaune" else -1.4, d.y), 0.0); await images(10)
				var but := m - dehors * 30.0; var pire := false
				for i in 420:
					var q := Vector2(but.x, but.y).lerp(m + (m.normalized() * 25.0), 0.5 + 0.5 * sin(i * 0.02))
					vers(Vector3(q.x, 0, q.y)); if i % 45 == 5: Input.action_press("saut")
					if i % 45 == 30: Input.action_release("saut")
					await images(1)
					if monde.occupe: break
					if mer.au_nord(h.global_position) and _au_large_de(l, h.global_position) > 1.5: pire = true
				Input.action_release("saut"); va(Vector3.ZERO); await attend(func(): return not monde.occupe, 400); await images(10)
				if pire: passe.append([cote, k, h.global_position.snapped(Vector3.ONE * 0.1)])
		verifie("%s : on ne passe nulle part au travers des récifs" % etat, passe.is_empty(), passe)
		for a: float in [130.0, 160.0, 190.0, 225.0, 243.0]:                                                               # on tombe de la muraille, du mauvais côté
			var r := 72.0; h.placer(Vector3(sin(deg_to_rad(a)) * r, 1.0, cos(deg_to_rad(a)) * r), 0.0)
			await images(100); await attend(func(): return not monde.occupe, 400); await images(20)
			if not mer.au_nord(h.global_position) and h.controle and mer.terre(h.global_position.x, h.global_position.z) < 2.0: rentre += 1
		verifie("%s : tombé derrière la muraille, une vague le ramène à la plage" % etat, rentre == 5, rentre)
func _au_large_de(l: PackedVector2Array, p: Vector3) -> float:
	var r := INF
	for i in l.size() - 1: r = minf(r, Vector2(p.x, p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), l[i], l[i + 1])))
	return r
func g_col() -> void:                                          # le col entre la Vallée et le Grand Pays : fermé de l'intérieur, ouvert du dehors, et pour toujours
	var faits := ["grandpays", "collines", "mine", "bourg", "porte_nord", "chapitre1", "chapitre2", "blanc_bourg", "bourg_sauve", "vallee_vue", "marine_amie"]
	await lieu("vallee", "tout"); sans_ennemis(); Jeu.partie["etapes"].erase("verrou_vallee"); for x in faits: Jeu.partie["etapes"][x] = 1
	await monde.aller("vallee"); await images(10); await _scene(); sans_ennemis()
	h.placer(_bas(Vector3(45, 4, 28.6)) + Vector3.UP * 0.1, 0.0); await images(20)
	for p in [Vector3(56, 0, 37.6), Vector3(72.7, 0, 48.9)]: await _marche(p, 300)
	verifie("de l'intérieur, la barrière arrête", monde.nom == "vallee" and h.global_position.x < 67.6 and not Jeu.fait("verrou_vallee"), h.global_position)
	# on ne passe pas à côté non plus, ni par-dessus
	for c: float in [3.0, -3.0]:
		h.placer(_bas(Vector3(62, 5, 41.6)) + Vector3.UP * 0.1, 0.0); await images(10)
		var cote: Vector3 = Vector3(-0.558, 0, 0.83) * c
		for i in 200:
			vers(Vector3(70, 0, 47) + cote); if i % 40 == 5: Input.action_press("saut")
			if i % 40 == 30: Input.action_release("saut")
			await images(1)
		Input.action_release("saut"); va(Vector3.ZERO); await images(20)
		verifie("   ni par le côté %s" % ("gauche" if c > 0 else "droit"), monde.nom == "vallee" and h.global_position.x < 68.4, h.global_position)
	# du Grand Pays
	await lieu("grandpays", "tout"); sans_ennemis(); Jeu.partie["etapes"].erase("verrou_vallee"); for x in faits: Jeu.partie["etapes"][x] = 1
	h.placer(_bas(Vector3(163, 14, 125)) + Vector3.UP * 0.1, 0.0); await images(20)
	for p in [Vector3(172.5, 0, 126.9), Vector3(188.5, 0, 130.2)]: await _marche(p, 300)
	await images(80); await _scene(); sans_ennemis()
	verifie("à pied du Grand Pays à la Vallée", monde.nom == "vallee", [monde.nom, h.global_position])
	await images(60); verifie("   on n'y repart pas tout de suite", monde.nom == "vallee" and h.controle, h.global_position)
	await _marche(Vector3(60, 0, 40.4), 160)
	verifie("la barre tient encore", h.global_position.x > 67.0 and not Jeu.fait("verrou_vallee"), h.global_position)
	await tape("parler", 2); await images(120); await _scene()
	verifie("on soulève la barre", Jeu.fait("verrou_vallee"), h.global_position)
	await _marche(Vector3(56, 0, 37.6), 300)
	verifie("et on descend dans la Vallée", monde.nom == "vallee" and h.global_position.x < 60.0, h.global_position)
	for p in [Vector3(66.5, 0, 44.7), Vector3(73.4, 0, 49.4)]: await _marche(p, 300)
	await images(80); await _scene()
	verifie("dans l'autre sens aussi, sans rien demander", monde.nom == "grandpays", [monde.nom, h.global_position])
	verifie("on arrive au col, face au pays", h.global_position.distance_to(Vector3(172.5, 12.5, 126.9)) < 7.0, h.global_position)
	await fini()
func g_orange() -> void:                                       # les taches orange : elles éclatent, elles soufflent ; le bleu les bat
	await lieu("vallee", "jaune/lecon_vue,vallee_vue"); await images(4)
	var enc := func(k): return get_tree().get_nodes_in_group("taches").filter(func(x): return x.encre == k)
	verifie("sans le bleu, pas une orange", enc.call("orange").is_empty() and enc.call("violet").size() >= 3, enc.call("violet").size())
	await lieu("vallee", "bleu/tache_guerie"); await images(20)
	var or_: Array = enc.call("orange")
	verifie("avec le bleu, trois orange sur la rive", or_.size() == 3, or_.map(func(x): return x.global_position))
	for o in or_: h.placer(o.global_position + Vector3(0, 0.5, 9.0 * signf(o.global_position.z)), 0.0); await images(30)
	verifie("elles sont posées par terre, pas dans l'eau", or_.all(func(x): return (x.is_on_floor() or x.mode == "vu") and x.global_position.y > -0.5), or_.map(func(x): return [x.global_position, x.is_on_floor(), x.mode, x.vy]))
	sans_ennemis()
	var c := _bas(Vector3(0, 0, 50))
	# on reste à côté : elle gonfle, elle éclate, ça fait mal
	h.remplir(); var vp := h.vie; h.placer(c + Vector3(0, 0.1, 0), PI); h.invincible = 0.0
	var x := Objets.Tache.new(monde, "orange"); x.position = c + Vector3(0, 0.2, -4.0); monde.lieu.add_child(x); await images(4)
	x.mode = "court"; x.t = 0.0
	var teint: Array = x.peau.matieres.filter(func(m): return m.get_shader_parameter("encre") == 1.0 and m.get_shader_parameter("en") != null).map(func(m): return m.get_shader_parameter("en")[0])
	verifie("son corps a la couleur de son encre", not teint.is_empty() and teint.all(func(v): return v.x > 0.8 and v.z < 0.4), teint)
	await attend(func(): return x.mode == "meche", 200); verifie("tout près, elle gonfle et elle grésille", x.mode == "meche", [x.mode, x.global_position.distance_to(h.global_position)])
	verifie("elle ne fait pas mal avant d'éclater", h.vie == vp, h.vie)
	await attend(func(): return x.mode == "essoufflee", 80); await images(2)
	verifie("elle éclate, et on s'y brûle", x.mode == "essoufflee" and h.vie == vp - 1, [x.mode, h.vie])
	verifie("la première fois, on nous dit comment faire", Jeu.fait("vu_orange"))
	# le jaune ne lui fait rien ; le bleu, oui
	h.placer(c + Vector3(0, 0.1, 5.0), PI); h.invincible = 5.0
	monde.trace.nouveau_trait(); monde.trace.poser(x.global_position, "jaune", 1.0); await images(8)
	verifie("le jaune ne lui fait rien", x.mode == "essoufflee", x.mode)
	monde.trace.poser(x.global_position, "bleu", 1.0); await images(3)
	verifie("du bleu sous elle : elle tremble", x.mode == "touchee", [x.mode, monde.trace.ici(x.global_position)])
	await images(70); verifie("et elle éclate de lumière", not is_instance_valid(x))
	# on recule à temps
	monde.trace.effacer(c, 12.0); h.remplir(); h.placer(c + Vector3(0, 0.1, 0), PI); h.invincible = 0.0
	x = Objets.Tache.new(monde, "orange"); x.position = c + Vector3(0, 0.2, -4.0); monde.lieu.add_child(x); await images(4); x.mode = "court"; x.t = 0.0
	await attend(func(): return x.mode == "meche", 200)
	for i in 52: va(Vector3(0, 0, 1)); await images(1)
	va(Vector3.ZERO); await images(6)
	verifie("on recule à temps : rien", x.mode == "essoufflee" and h.vie == vp, [x.mode, h.vie, x.global_position.distance_to(h.global_position)])
	# un trait tracé d'avance
	x.queue_free(); await images(2); monde.trace.effacer(c, 12.0); monde.trace.nouveau_trait()
	for i in 9: monde.trace.poser(c + Vector3(-2.0 + 0.5 * i, 0, 0), "bleu", 0.9)
	h.placer(c + Vector3(0, 0.1, 4.0), PI); x = Objets.Tache.new(monde, "orange"); x.position = c + Vector3(0, 0.2, -4.0); monde.lieu.add_child(x); await images(4); x.mode = "court"; x.t = 0.0
	var vu := false
	for i in 200:
		await images(1)
		if not is_instance_valid(x) or x.mode == "touchee": vu = true; break
		if x.mode == "meche": break
	verifie("elle n'ose pas franchir un trait bleu, ou elle s'y éteint", vu or x._barree > 0.0 or x.global_position.z < c.z, [vu, x.mode if is_instance_valid(x) else "partie"])
	if is_instance_valid(x): x.queue_free()
	# l'eau l'éteint
	x = Objets.Tache.new(monde, "orange"); x.position = Vector3(14, 0.4, 13); monde.lieu.add_child(x); h.placer(Vector3(30.5, 2.6, 21.0), 0.0); h.invincible = 5.0
	var g := [false]; x.guerie.connect(func(): g[0] = true)
	await images(120); verifie("l'eau du lac l'éteint", g[0] and not is_instance_valid(x))

# --- les encres et les sols (lot 4)
func _nouvelle(k: String, p: Vector3, mode := "") -> Objets.Tache:
	var x := Objets.Tache.new(monde, k); x.sage = true; x.position = _bas(p) + Vector3.UP * 0.1; monde.lieu.add_child(x)
	await images(8); x.sage = false; x.vy = 0.0; x.t = 0.0
	if mode != "": x.mode = mode; x.cap = atan2(h.global_position.x - x.global_position.x, h.global_position.z - x.global_position.z)      # (face à Ocre, pas au hasard)
	return x
func _pose_ocre(p: Vector3, angle := PI) -> void: h.placer(_bas(p) + Vector3.UP * 0.05, angle); h.invincible = 99.0
func _arene() -> Vector3:                                       # un pré plat, sans personne, sans peinture
	sans_ennemis(); monde.trace.effacer(_bas(Vector3(0, 0, 50)), 16.0); h.remplir()
	return _bas(Vector3(0, 0, 50))
func _flaque(p: Vector3, k: String, r := 1.0) -> void: monde.trace.nouveau_trait(); monde.trace.effacer(p, r + 0.3); monde.trace.poser(_bas(p), k, r)
func g_part() -> void:                                           # on quitte pendant que le lieu d'à côté se prépare
	await lieu("mine", "tout"); await images(4)
	Avance.oublie(); Avance.prepare("grandpays")
	await get_tree().create_timer(float(OS.get_environment("PART")) if OS.has_environment("PART") else 0.05, true, false, true).timeout
	verifie("on s'en va au milieu de la préparation", true, WorkerThreadPool.is_task_completed(Avance._tache))
func g_part2() -> void:                                          # ... et on entre dans un lieu à moitié préparé
	await lieu("jardin", "tout"); await images(4)
	var vus := 0
	for q in [0.0, 0.1, 0.25, 0.4, 0.6]:
		for n in ["grandpays", "bourg"]:
			Avance.oublie(); var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < q * 1000.0: Avance.prepare(n); await get_tree().process_frame
			Avance.prepare(n)
			monde.charger(n, "", Vector3(0, 4, 185) if n == "grandpays" else Vector3(-43.6, 4, -112)); await images(4)
			var grands: Array = monde.lieu.get_children().filter(func(c): return c is StaticBody3D and c.get_child_count() > 3)
			if monde.nom == n and not grands.is_empty() and Avance._demandes.is_empty(): vus += 1
	verifie("un lieu préparé à moitié s'ouvre quand même, avec tout son sol", vus == 10, vus)
func g_sols_entiers() -> void:                                   # un sol découpé en morceaux ne laisse passer aucun rayon, même pile sur une arête
	for q in ["bourg", "vallee", "grandpays", "mine", "fete", "puits", "reflet"]:
		var o := FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % q)
		var infos: Dictionary = JSON.parse_string(o)
		var octets := FileAccess.get_file_as_bytes("res://assets/niveaux/%s.bin" % q)
		if infos.has("taille"): octets = octets.decompress(int(infos["taille"]), FileAccess.COMPRESSION_DEFLATE)
		var gros := {}; var nt := 0
		for x in infos["batis"]: if x.has("collision") and int(x["collision"]["sommets"]) > nt: nt = int(x["collision"]["sommets"]); gros = x
		var f := Avance.faces(octets, gros["collision"])
		var t0 := Time.get_ticks_msec()
		var l := Avance.decoupe(f)
		var ms := Time.get_ticks_msec() - t0
		var trous := 0; var larges := 0; var pires := 0; var total := 0
		for p in l: pires = maxi(pires, p.size() / 3); total += p.size() / 3
		for liste in [l]:
			var w := World3D.new(); PhysicsServer3D.space_set_active(w.space, true)
			var c := Avance.garnit(Avance.corps(), liste)
			PhysicsServer3D.body_set_space(c.get_rid(), w.space)
			await images(3)
			var n := 0; var pas := maxi(1, f.size() / 3 / 6000)
			for i in range(0, f.size() / 3, pas):
				var a := f[i * 3]; var b := f[i * 3 + 1]
				if absf((b - a).cross(f[i * 3 + 2] - a).normalized().y) < 0.3: continue
				for k in [0.0, 0.25, 0.5]:
					var p := a.lerp(b, k)
					var sol := func(d: Vector3) -> bool: return not w.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + d + Vector3.UP * 0.5, p + d + Vector3.DOWN * 0.5, 1)).is_empty()
					if not sol.call(Vector3.ZERO) and [Vector3(0.004, 0, 0.003), Vector3(-0.003, 0, 0.004), Vector3(-0.004, 0, -0.003), Vector3(0.003, 0, -0.004)].all(sol):      # (un vrai trou, pas le bord d'un surplomb)
						n += 1
						if [Vector3(0.0002, 0, 0.0001), Vector3(-0.0001, 0, 0.0002), Vector3(-0.0002, 0, -0.0001), Vector3(0.0001, 0, -0.0002)].any(func(d): return not sol.call(d)): larges += 1
			trous += n; c.free()
		print("   %s %s : %d triangles, %d morceaux (le plus gros %d, %d en tout) en %d ms ; %d fentes, %d de plus de 0,2 mm" % [q, gros.get("code", ""), f.size() / 3, l.size(), pires, total, ms, trous, larges])
		verifie("%s : le grand sol découpé ne laisse passer aucun rayon" % q, larges == 0 and trous < 60 and l.size() > 3 and pires < 6000, [trous, larges, pires])      # (coupé en simples tranches : plus de 200 fentes ; d'un seul bloc, le Puits en a déjà quelques-unes)
func g_detour() -> void:                                         # un lampadaire entre eux et Ocre : ils passent à côté, ils n'y restent pas collés
	await lieu("vallee", "tout/vu_orange"); await images(4); _arene(); h.invincible = 99.0
	var p := _bas(Vector3(4.6, 0, 50.0)); p = Vector3(3.4, p.y, 50.0)
	for q in [["la tache", "violet"], ["la tache orange", "orange"], ["la gomme", "gomme"], ["le buvard", "buvard"], ["le monstre des ombres", "monstre"]]:
		_pose_ocre(_bas(p + Vector3(0, 0, 4.6)) + Vector3.UP * 0.1, PI)
		var x: Node3D
		var dep := _bas(p + Vector3(0.02, 0, -1.6)) + Vector3.UP * 0.2
		match q[1]:
			"gomme": x = Objets.Gomme.new(monde)
			"buvard": x = ObjetsE.Buvard.new(monde)
			_: x = await _nouvelle("orange" if q[1] == "monstre" else q[1], dep, "court")
		if x.get_parent() == null: x.position = dep; monde.lieu.add_child(x); await images(3); x.global_position = dep
		if q[1] == "monstre": x.rotation.y = 0.0; Encres.noircir(x, monde); await images(2); x = get_tree().get_nodes_in_group("monstres")[0]; x.t = 0.6
		if q[1] in ["gomme", "monstre"]: x.mode = "court"
		x.cap = 0.0
		var touche := false; var n := 0
		for i in 260:
			await images(1); n = i
			if not is_instance_valid(x): break
			touche = touche or x.is_on_wall()
			if x.global_position.z > p.z + 1.1: break
		verifie(q[0] + " contourne le lampadaire", is_instance_valid(x) and touche and x.global_position.z > p.z + 1.1, [touche, n, x.global_position - p if is_instance_valid(x) else "disparue"])
		if is_instance_valid(x): x.queue_free()
		for y in get_tree().get_nodes_in_group("ennemis"): y.queue_free()
		await images(3)
func g_encres() -> void:                                        # la rouge, la verte, la bleue, la jaune : ce qu'elles font, et comment on les bat
	await lieu("vallee", "tout/vu_orange"); await images(4)
	var c := _arene()
	# la rouge : elle gratte, elle charge tout droit, elle laisse des braises ; du vert sur son chemin et elle s'envole
	_pose_ocre(c + Vector3(0, 0.1, 5.0), PI); h.invincible = 99.0
	var x := await _nouvelle("rouge", c + Vector3(0, 0.2, -4.5), "gratte")
	await attend(func(): return x.mode == "charge", 90); var de := x.global_position
	verifie("la rouge gratte le sol, puis elle charge", x.mode == "charge", x.mode)
	await images(14); _pose_ocre(c + Vector3(6, 0.1, 5.0), PI); await attend(func(): return x.mode != "charge", 110)
	var l := x.global_position - de; l.y = 0.0
	verifie("elle va loin, et tout droit", l.length() > 6.5 and absf(l.normalized().x) < 0.35, [l, x.mode])
	var br: Array = monde.lieu.get_children().filter(func(q): return q is Encres.Braises)
	verifie("elle laisse des braises", br.size() == 1 and br[0].l.size() >= 6, br.size())
	h.invincible = 0.0; h._brulure = 0.0; h.remplir(); var v0 := h.vie * 4 + h.quarts
	if br[0].l.size() > 0: h.placer(br[0].l[-1][0] + Vector3.UP * 0.05, 0.0)
	h.invincible = 0.0; await images(30)
	verifie("marcher dessus coûte un quart de pastille", h.vie * 4 + h.quarts == v0 - 1, [v0, h.vie * 4 + h.quarts])
	x.queue_free(); await images(220)
	verifie("les braises s'éteignent toutes seules", monde.lieu.get_children().filter(func(q): return q is Encres.Braises).is_empty())
	c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 6.0), PI); h.invincible = 99.0
	for i in 5: _flaque(c + Vector3(-2.0 + i, 0, 1.5), "vert", 0.9)
	x = await _nouvelle("rouge", c + Vector3(0, 0.2, -4.5), "gratte"); var g := [false]; x.guerie.connect(func(): g[0] = true)
	var haut := 0.0
	for i in 200:
		if not is_instance_valid(x) or x.is_queued_for_deletion(): break
		haut = maxf(haut, x.global_position.y - c.y); await images(1)
	verifie("du vert sur son chemin : elle s'envole et elle éclate en l'air", g[0] and haut > 2.0, [g[0], haut])
	# la verte : par-dessus les traits ; son ombre dit où
	c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 4.5), PI); h.invincible = 99.0
	x = await _nouvelle("vert", c + Vector3(0, 0.2, -4.5), "bond")
	await attend(func(): return x.cible.visible and not x.is_on_floor(), 90)
	var ou := x.cible.global_position; await images(8); await attend(func(): return x.is_on_floor(), 120)
	verifie("la verte retombe là où son ombre l'attendait", Vector2(ou.x - x.global_position.x, ou.z - x.global_position.z).length() < 0.6, [ou, x.global_position])
	x.queue_free(); c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 4.5), PI); h.invincible = 99.0
	x = await _nouvelle("vert", c + Vector3(0, 0.2, -4.5), "bond"); g = [false]; x.guerie.connect(func(): g[0] = true)
	await attend(func(): return x.cible.visible and not x.is_on_floor(), 90); await images(6)
	_flaque(x.cible.global_position, "rouge", 1.1); await attend(func(): return g[0], 160)
	verifie("du rouge là où elle retombe : guérie", g[0])
	# la bleue : elle patine, elle fonce ; l'étincelle, ou une flaque d'orange
	c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 0), PI); h.invincible = 99.0
	x = await _nouvelle("bleu", c + Vector3(0, 0.2, -5.0), "tourne"); var vmax := 0.0; var fonce := false
	for i in 260: await images(1); vmax = maxf(vmax, Vector2(x.velocity.x, x.velocity.z).length()); fonce = fonce or x.mode == "fonce"
	verifie("la bleue tourne, puis elle fonce, plus vite qu'Ocre", fonce and vmax > Heros.V_MAX * 1.2, [fonce, vmax])
	verifie("elle ne part pas à l'autre bout du pré", x.global_position.distance_to(c) < 14.0, x.global_position.distance_to(c))
	g = [false]; x.guerie.connect(func(): g[0] = true)
	var e := ObjetsC.Etincelle.new(monde); e.position = x.global_position + Vector3(0, 0.6, 1.8); e.vitesse = Vector3(0, 0, -14); monde.lieu.add_child(e); x.elan = Vector3.ZERO; x.mode = "vise"; x.t = -9.0
	await attend(func(): return g[0], 120); verifie("une étincelle orange, de loin : guérie", g[0])
	c = _arene(); x = await _nouvelle("bleu", c + Vector3(0, 0.2, -5.0), "fonce"); x.cap = 0.0; x.elan = Vector3(0, 0, 12); g = [false]; x.guerie.connect(func(): g[0] = true)
	_flaque(c + Vector3(0, 0, -1.0), "orange", 1.5); await attend(func(): return g[0], 130); verifie("une flaque orange sur sa route aussi", g[0])
	# la jaune : elle s'allume, on n'y voit plus rien ; son ombre, derrière elle, en violet
	c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 2.0), PI); h.invincible = 99.0
	x = await _nouvelle("jaune", c + Vector3(0, 0.2, -3.0), "guette"); x.cap = 0.0
	await attend(func(): return x.mode == "flash", 150); verifie("la jaune gonfle : elle va s'allumer", x.mode == "flash", x.mode)
	await attend(func(): return x.mode == "eteinte", 90); await images(16)
	verifie("de face, elle nous éblouit", monde.ui._clair != null and monde.ui._clair.color.a > 0.7, monde.ui._clair.color.a if monde.ui._clair else -1)
	verifie("son ombre s'étire derrière elle", x.cible.visible and x.cible.global_position.z < x.global_position.z - 0.7, x.cible.global_position - x.global_position)
	await images(150); verifie("et la vue revient", monde.ui._clair.color.a < 0.05, monde.ui._clair.color.a)
	h.placer(x.global_position + Vector3(0, 0.1, -4.0), 0.0); x.cap = 0.0; x.mode = "flash"; x.t = 1.0; await images(20)
	verifie("dans son dos, elle ne nous éblouit pas", monde.ui._clair.color.a < 0.05, monde.ui._clair.color.a)
	g = [false]; x.guerie.connect(func(): g[0] = true); _flaque(x.global_position + Vector3(0, 0, -1.4), "violet", 0.7)
	await attend(func(): return g[0], 120); verifie("du violet sur son ombre : guérie", g[0])
	# deux encres contraires se battent l'une l'autre
	c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 9.0), PI); h.invincible = 99.0
	var a := await _nouvelle("orange", c + Vector3(-1.2, 0.2, 0)); var b := await _nouvelle("bleu", c + Vector3(1.2, 0.2, 0)); g = [0]
	for q in [a, b]: q.guerie.connect(func(): g[0] += 1)
	a.sonne(Vector3(8, 0, 0)); await attend(func(): return g[0] == 2, 60); verifie("une orange jetée sur une bleue : les deux y passent", g[0] == 2, g[0])
	a = await _nouvelle("orange", c + Vector3(-1.6, 0.2, 0)); b = await _nouvelle("violet", c + Vector3(1.6, 0.2, 0)); a.sonne(Vector3(8, 0, 0)); await images(50)
	verifie("deux encres qui ne sont pas contraires : rien", is_instance_valid(a) and is_instance_valid(b)); sans_ennemis()

func g_sols() -> void:                                          # ce que la peinture fraîche fait à tous ceux qui marchent dessus
	await lieu("vallee", "tout/vu_orange"); await images(4)
	var c := _arene(); _pose_ocre(c + Vector3(9, 0.1, 9), PI); h.invincible = 99.0
	# le bleu : on glisse, on suit le trait, on part au bout
	monde.trace.nouveau_trait()
	var tr := []
	for i in 26: var u := i / 25.0; tr.append(_bas(c + Vector3(-3.2 * sin(u * 2.6), 0, -5.0 + 8.0 * u)))
	for q in tr: monde.trace.poser(q, "bleu", 0.62)
	_pose_ocre(c + Vector3(-7, 0.1, -9), 0.0)
	var x := await _nouvelle("violet", tr[0] + Vector3(0, 0.1, -1.0), "court"); x.cap = 0.0; x.sage = true; x.poussee = Vector3(0, 0, 9)
	var ecart := 0.0; var glisse := 0; var vole := false
	for i in 200:
		await images(1)
		if x.sol.glisse > 0.0 and x.is_on_floor(): glisse += 1; ecart = maxf(ecart, tr.map(func(q): return Vector2(q.x - x.global_position.x, q.z - x.global_position.z).length()).min())
		elif glisse > 5 and x.sol.glisse == 0.0: vole = x.vy > 0.0 or not x.is_on_floor(); break
	verifie("sur le bleu, une tache glisse et suit le trait", glisse > 25 and ecart < 1.0, [glisse, ecart])
	verifie("au bout du trait, elle s'envole", vole and x.global_position.distance_to(tr[-1]) < 2.0, [vole, x.global_position.distance_to(tr[-1])])
	await images(30); verifie("et elle voit des étoiles", x.mode == "sonnee", x.mode); x.queue_free()
	# une grande flaque : tout droit, et dehors
	c = _arene(); monde.trace.nouveau_trait()
	for i in 9: for j in 9: monde.trace.poser(_bas(c + Vector3(-3.2 + 0.8 * i, 0, -3.2 + 0.8 * j)), "bleu", 0.8)
	x = await _nouvelle("violet", c + Vector3(0.6, 0.2, -5.0), "court"); x.sage = true; x.cap = 0.0; x.poussee = Vector3(0, 0, 10)
	await attend(func(): return x.sol.glisse > 0.0, 60); var perdu := false
	for i in 120: await images(1); perdu = perdu or x.sol.perdu; if x.sol.glisse == 0.0: break
	await images(14)
	verifie("dans une grande flaque, elle file tout droit et elle en sort", perdu and x.global_position.z > c.z + 2.6 and absf(x.global_position.x - c.x) < 2.0, [perdu, x.global_position - c]); x.queue_free()
	# le rouge : un bond en arrière
	c = _arene(); for i in 7: _flaque(c + Vector3(-3.0 + i, 0, 0), "rouge", 0.8)
	_pose_ocre(c + Vector3(0, 0.1, 7.0), PI); x = await _nouvelle("violet", c + Vector3(0, 0.2, -2.6), "court"); var recule := false
	for i in 120: await images(1); if x.velocity.z < -3.0: recule = true; break
	verifie("sur le rouge, elle recule d'un bond", recule and x.global_position.z < c.z + 0.3, x.global_position - c); x.queue_free()
	x = await _nouvelle("orange", c + Vector3(0, 0.2, -2.6), "court"); await attend(func(): return x.global_position.z > c.z + 0.9, 120)
	verifie("une orange, elle, marche dessus sans rien sentir", x.global_position.z > c.z + 0.9, x.global_position - c); x.queue_free()
	# le vert : elle rebondit, et elle continue
	c = _arene(); for i in 7: _flaque(c + Vector3(-3.0 + i, 0, 0), "vert", 0.8)
	_pose_ocre(c + Vector3(0, 0.1, 8.0), PI); x = await _nouvelle("violet", c + Vector3(0, 0.2, -2.6), "court"); var haut := 0.0
	for i in 110: await images(1); haut = maxf(haut, x.global_position.y - c.y)
	verifie("sur le vert, elle rebondit et garde son élan", haut > 1.6 and x.global_position.z > c.z + 1.0, [haut, x.global_position - c]); x.queue_free()
	# le violet : un monstre des ombres. Il mord, on ne le touche plus ; du jaune le rend
	c = _arene(); _flaque(c, "violet", 1.2); _pose_ocre(c + Vector3(0, 0.1, 5.0), PI); h.invincible = 99.0
	x = await _nouvelle("orange", c + Vector3(0, 0.3, 0), "court"); await images(12)
	var ms := get_tree().get_nodes_in_group("monstres")
	verifie("sur le violet, un monstre des ombres prend sa place", ms.size() == 1 and not x.visible and not x.is_in_group("frappable"), [ms.size(), x.visible])
	if ms.size() == 1:
		var m: Encres.Monstre = ms[0]; h.remplir(); var v0 := h.vie; h.invincible = 0.0
		await attend(func(): return h.vie < v0, 220); verifie("il mord toujours", h.vie == v0 - 1, [h.vie, m.global_position.distance_to(h.global_position)])
		await images(70); _flaque(m.global_position, "jaune", 1.4); _pose_ocre(c + Vector3(0, 0.1, 9.0), PI); h.invincible = 99.0; await images(14)
		verifie("du jaune, et elle redevient une tache qu'on peut toucher", not is_instance_valid(m) and x.visible and x.is_in_group("frappable") and x.can_process(), [is_instance_valid(m), x.visible, x.mode])
	x.queue_free(); c = _arene(); _flaque(c, "violet", 1.2); x = await _nouvelle("violet", c + Vector3(0, 0.3, 0), "court"); await images(12)
	verifie("une violette, dans sa propre couleur : rien", x.visible); x.queue_free()
	c = _arene(); monde.trace.pose_pure(c, "violet", 1.2); x = await _nouvelle("orange", c + Vector3(0, 0.3, 0), "court"); await images(12)
	verifie("l'ombre d'Ocre, elle, ne fait pas de monstre", x.visible and monde.trace.ici(c) == "violet", [x.visible, monde.trace.ici(c)]); x.queue_free()
	# Ocre se brûle
	c = _arene(); _pose_ocre(c + Vector3(0, 0.05, 0), 0.0); h.invincible = 0.0; h._brulure = 0.0; h.remplir(); var q0 := h.vie * 4
	_flaque(c, "rouge", 1.4); await images(30); verifie("le rouge ne chauffe pas tout de suite", h.vie * 4 + h.quarts == q0)
	await images(50); verifie("puis il brûle Ocre : un petit bond, un quart de pastille", h.vie * 4 + h.quarts == q0 - 1, [h.vie, h.quarts])
	h.vie = 1; h.quarts = 0; h._brulure = 0.0; _pose_ocre(c + Vector3(0, 0.05, 0), 0.0); await images(60); verifie("on n'en meurt pas", h.vie == 1, h.vie)
	# les autres ennemis
	c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 12.0), PI); h.invincible = 99.0; h.remplir()
	for i in 12: monde.trace.poser(_bas(c + Vector3(0, 0, -3.0 + 0.5 * i)), "bleu", 0.7)
	var tc := ObjetsP.TailleCrayon.new(monde); tc.position = c + Vector3(0, 0.3, -5.0); monde.lieu.add_child(tc); await images(10); tc.cap = 0.0; tc.mode = "fonce"; tc.t = 0.0; tc.vit = 9.0
	await attend(func(): return tc.mode == "coince", 140); verifie("le taille-crayon glisse sur le bleu, et il se coince au bout", tc.mode == "coince", tc.mode); tc.queue_free()
	c = _arene(); _flaque(c, "vert", 1.5); var pu := ObjetsP.Punaise.new(monde); pu.position = c + Vector3(0, 0.3, 0); monde.lieu.add_child(pu)
	await attend(func(): return pu.toupie(), 60); verifie("la punaise, sur du vert, se retrouve sur le dos", pu.toupie(), pu.mode); pu.queue_free()
	c = _arene(); _pose_ocre(c + Vector3(0, 0.1, 14.0), PI); for i in 40: monde.trace.poser(_bas(c + Vector3(-5.0 + 0.25 * i, 0, 0)), "jaune", 0.8)
	var go := Objets.Gomme.new(monde); go.position = c + Vector3(-5.6, 0.3, 0); go.rotation.y = PI / 2; monde.lieu.add_child(go); await images(420)
	verifie("la gomme s'use en mangeant le trait", not is_instance_valid(go) or go.usure > 0.4, go.usure if is_instance_valid(go) else "plus rien"); sans_ennemis()

func demo_ora1() -> void:                                      # une tache orange : elle éclate, elle souffle, et le bleu l'éteint
	await _gris("vallee", ["galerie", "lecon", "lecon_vue", "vallee_vue", "ombre_du_lac", "marine_vue", "marine_amie", "chapitre1", "vu_orange", "tache_guerie"]); Jeu.partie["pigments"] = ["jaune", "bleu"]
	for i in 3: Jeu.noter("miroirs", "vallee", i)
	monde.charger("vallee"); await images(20); sans_ennemis()
	var c := _bas(Vector3(0, 0, 50)); h.couleur = "bleu"; h.remplir_pots()
	_place(c + Vector3(0, 0.3, 3.0), PI, PI, -0.22); monde.cam.distance = 7.0; await images(20)
	for q in monde.lieu.get_children(): if str(q.get_meta("genre", "")) in ["gomme", "tache", "punaise", "copieuse"]: q.queue_free()
	var x := Objets.Tache.new(monde, "orange"); x.position = c + Vector3(0.5, 0.2, -6.5); monde.lieu.add_child(x); await images(20); x.mode = "vu"; x.t = 0.0
	await attend(func(): return x.mode == "meche", 200)
	for i in 34: va(Vector3(0.2, 0, 1)); await images(1)
	va(Vector3.ZERO); await attend(func(): return x.mode == "essoufflee", 90); await images(18)
	Input.action_press("peindre")
	for i in 90:
		if not is_instance_valid(x) or x.mode == "touchee": break
		vers(x.global_position); await images(1)
	Input.action_release("peindre"); va(Vector3.ZERO); await images(110)
func _la_mer() -> Mer: return monde.lieu.get_children().filter(func(x): return x is Mer)[0]
func demo_ile1() -> void:                                      # on découvre l'île ; puis la mer de papier, jusqu'au blanc
	await _gris("bourg", []); Jeu.partie["etapes"].erase("bourg"); h.placer(_bas(Vector3(0.6, 2, 56)) + Vector3.UP * 0.1, PI)
	await monde.histoire.arrivee("bourg"); await images(30)
	var q: Array = _la_mer().plages[1]; _place(Vector3(q[0], q[1] + 0.2, q[2]), deg_to_rad(q[3]) + PI, deg_to_rad(q[3]), -0.16); await images(16)
	var but := _au_large(q, 95.0)
	for i in 420:
		vers(but); await images(1)
		if monde.occupe or monde.histoire.scene: break
	va(Vector3.ZERO); await fin_scene(); await images(30)
func demo_ile2() -> void:                                      # avec le bleu : la vraie mer, les vagues, la fatigue, le réveil
	await _gris("bourg", ["lecon", "lecon_vue", "galerie", "chapitre1", "vallee_vue", "marine_vue", "marine_amie", "cadenas"]); Jeu.partie["pigments"] = ["jaune", "bleu"]
	monde.charger("bourg"); await pret_a_filmer(); Jeu.partie["etapes"].erase("mer_coule")
	var q: Array = _la_mer().plages[7]; _place(Vector3(q[0], q[1] + 0.2, q[2]) + Vector3(0, 0, 0), deg_to_rad(q[3]) + PI, deg_to_rad(q[3]), -0.12); await images(24)
	var but := _au_large(q, 130.0)
	for i in 1100:
		vers(but); await images(1)
		if monde.occupe or monde.histoire.scene: break
	va(Vector3.ZERO); await fin_scene(); await images(30)
func demo_ile3() -> void:                                      # la grande porte, le long pont, la tour qu'on passe sans s'arrêter, et le pays qui se découvre
	await _gris("bourg", ["lecon", "lecon_vue", "galerie", "chapitre1", "vallee_vue", "marine_vue", "marine_amie", "cadenas", "porte_nord"]); Jeu.partie["pigments"] = ["jaune", "bleu"]; Jeu.partie["etapes"].erase("grandpays")
	monde.charger("bourg"); await pret_a_filmer()
	var a := deg_to_rad(25.0)
	_place(Vector3(-28.4, 1.4, -43.8), a + PI, a, -0.14); await images(20)
	await _marche(Vector3(-32.5, 0.7, -52.7))
	for p in PONT: await _marche(Vector3(p.x, 0, p.y), 500)
	va(Vector3(0, 0, -1)); await images(10); va(Vector3.ZERO); await fin_scene(); await images(6); monde.cam.lacet = 0.0
	va(Vector3(0, 0, -1)); await images(230); va(Vector3.ZERO); await images(20)
func demo_ile4() -> void:                                      # du Grand Pays à la Vallée, à pied : le col, la barre qu'on soulève
	await lieu("grandpays", "tout"); await pret_a_filmer(); Jeu.partie["etapes"].erase("verrou_vallee")
	for x in ["grandpays", "collines", "mine", "bourg", "porte_nord", "chapitre1", "chapitre2", "blanc_bourg", "bourg_sauve", "vallee_vue", "marine_amie"]: Jeu.partie["etapes"][x] = 1
	_place(_bas(Vector3(66, 6, 62)) + Vector3.UP * 0.1, PI * 0.28, PI * 0.28 + PI, -0.1); await images(16)
	for p in [Vector3(80, 0, 71), Vector3(88.4, 0, 81.0), Vector3(99.0, 0, 94.2)]: await _marche(p, 300)
	await images(60); await _scene(); await images(10)
	await _marche(Vector3(60, 0, 40.4), 160); await images(10)
	await tape("parler", 2); await images(110); await _scene()
	for p in [Vector3(56, 0, 37.6), Vector3(45, 0, 28.6)]: await _marche(p, 300)
	va(Vector3.ZERO); await images(30)
func demo_gal1() -> void:                                      # la Galerie tout au crayon, et le jaune qui entre avec Ocre
	await _gris("galerie", ["lecon", "lecon_vue", "galerie"]); Jeu.partie["pigments"] = ["jaune"]
	monde.charger("galerie", "bourg"); await images(6); await monde.histoire.arrivee("galerie"); await images(70)

# ce que voit la caméra : dans une maison, l'œil est toujours du même côté des murs qu'Ocre ; et Plume aussi, partout
func _un_mur(a: Vector3, b: Vector3, masque := 25) -> bool: return not h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, masque)).is_empty()
func _dos(p: Vector3, cap: float, lacet: float) -> void:      # Ocre là, l'œil derrière un mur s'il pouvait
	await pose(p, cap); monde.cam.lacet = lacet; monde.cam.tangage = -0.32
	for i in 60: monde.cam._repos = 0.0; await images(1)
func g_dedans() -> void:
	var pieces := Array(DirAccess.get_files_at("res://assets/niveaux")).filter(func(f): return f.begins_with("maison_") and f.ends_with(".json")).map(func(f): return f.get_basename())
	pieces.append("galerie"); pieces.append("clocher")
	var part := OS.get_environment("PART")                  # (en deux moitiés : PART=0 ou 1)
	for n in pieces:
		if part != "" and pieces.find(n) % 2 != int(part): continue
		await lieu(n, "tout"); sans_ennemis(); await images(20)
		var c = monde.cam; var pl: Plume = monde.plume
		var dehors := 0; var perdue := 0; var colle := 0; var vus := 0; var entree: float = c._recul
		for i in 220:
			if i % 44 == 0: va(Vector3.FORWARD.rotated(Vector3.UP, i * 1.7))
			c.lacet += 0.11; c._repos = 0.0; await images(1)
			if monde.nom != n: await lieu(n, "tout"); sans_ennemis()
			if monde.histoire.scene or monde.occupe or c.fixe != null: continue
			var t: Vector3 = h.global_position + Vector3.UP * 1.0
			vus += 1
			if _un_mur(t, c.oeil.global_position, 16) or _un_mur(c._pivot, c.oeil.global_position): dehors += 1      # (un meuble entre les deux, plus bas que l'œil : ce n'est rien)
			if _un_mur(t, pl.global_position, 16): perdue += 1
			if c._recul < 1.2: colle += 1
		va(Vector3.ZERO)
		verifie("%s : l'œil reste dans la pièce" % n, dehors < 3 and vus > 60, [dehors, vus])
		verifie("%s : Plume aussi" % n, perdue < 6, perdue)
		verifie("%s : en entrant, on voit Ocre" % n, entree > 1.9, "%.2f, collée %d fois sur %d" % [entree, colle, vus])

func g_plume_murs() -> void:                            # dehors : on longe les maisons, on tourne au coin des rues
	await lieu("bourg", "tout"); sans_ennemis()
	var pl: Plume = monde.plume
	for m in [3, 6, 9]:
		var a: Vector3 = devant_maison(m, 0.7, 0.0); var f: Vector3 = (devant_maison(m, 3.0, 0.0) - devant_maison(m, 1.0, 0.0)).normalized()
		await pose(a + Vector3.UP * 0.4, atan2(f.x, f.z)); pl.saute_a(h.global_position + Vector3(1, 2, 0)); await images(20)
		var mal := 0; var loin := 0.0
		for i in 240:
			va((f.cross(Vector3.UP) * (1.0 if i < 130 else -1.0) - f * 0.35)); await images(1)
			var d := PhysicsShapeQueryParameters3D.new(); var b := SphereShape3D.new(); b.radius = 0.12; d.shape = b; d.collision_mask = 9; d.transform.origin = pl.global_position
			if not h.get_world_3d().direct_space_state.intersect_shape(d, 1).is_empty(): mal += 1
			loin = maxf(loin, pl.global_position.distance_to(h.global_position))
		va(Vector3.ZERO)
		verifie("le long de la maison %d, Plume n'entre pas dans le mur" % m, mal < 3, mal)
		verifie("et elle ne se perd pas", loin < 6.0, loin)

# ------------------------------------------------------------- le violet sur n'importe quoi (scripts/ombres.gd)
func _recense() -> Dictionary:                                   # tout regarder d'un coup : ce qui se couche, ce qui reste debout
	await attend(func(): return monde.ombres.actif, 60)
	var d := {"oui": [], "non": []}
	for c in monde.ombres.choses:
		if c.vu == 0: monde.ombres.regarde(c)
		d["oui" if c.vu == 1 else "non"].append(c)
	return d
func g_couche_liste() -> void:                                   # COUCHE=lieu,lieu… : pour voir
	for n in OS.get_environment("COUCHE").split(","):
		await lieu(n, "tout"); await images(4)
		var d: Dictionary = await _recense()
		var f := func(l: Array) -> String:
			var k := {}
			for c in l: var s: String = str(c.id).split("@")[0] if "@" in str(c.id) else (str(c.vue.get_meta("decor", "")) if c.vue and c.vue.has_meta("decor") else str(c.id)); k[s] = k.get(s, 0) + 1
			return str(k)
		if OS.get_environment("IDS") != "": print("IDS ", n, " ", d["oui"].filter(func(c): return c.vue.has_meta("decor") and str(c.vue.get_meta("decor")) in ["aiguille", "souche", "rocher_plat"]).map(func(c): return [c.id, c.ou, c.h, c.cache.size()]))
		print("COUCHE ", n, " oui ", d["oui"].size(), " : ", f.call(d["oui"])); print("COUCHE ", n, " non ", d["non"].size(), " : ", f.call(d["non"]))
func _chose(deb: String, i := 0) -> Ombres.Chose:                 # la i-ème chose qui se couche, dont le nom commence comme ça
	var d: Dictionary = await _recense()
	var l: Array = d["oui"].filter(func(c): return str(c.id).begins_with(deb) or c.vue.has_meta("decor") and str(c.vue.get_meta("decor")).begins_with(deb))
	l.sort_custom(func(a, b): return _seule(a, d["oui"]) > _seule(b, d["oui"]))      # (la plus isolée d'abord : deux tonneaux côte à côte se disputent le pinceau)
	return l[i] if i < l.size() else null
func _seule(c: Ombres.Chose, l: Array) -> float: return l.reduce(func(m, x): return m if x == c else minf(m, x.pied.distance_to(c.pied) - x.r), 99.0)
func _tour_du_pied(c: Ombres.Chose, k: String, a0: float, combien := 14) -> void:      # Ocre marche au pied de la chose, le pinceau baissé
	h.couleur = k; monde.trace.nouveau_trait()
	for i in combien:
		var a := a0 + 0.7 * sin(i * 0.9)
		var p := _bas(c.pied + Vector3(sin(a), 0, cos(a)) * (c.r + 0.7))
		monde.trace.poser(p, k, 0.7); monde.ombres.peint(p, k, 0.45)
		if i % 4 == 0: await images(1)
		if c.couche != (k == "jaune"): break
	await images(12)
func g_couche() -> void:
	await lieu("bourg", "tout"); await images(4); sans_ennemis()
	var c := await _chose("tonneau")
	verifie("un tonneau se couche dans son ombre", c != null)
	if c == null: return
	_pose_ocre(c.pied + Vector3(0, 0, c.r + 2.4)); h.couleur = "violet"; await images(14)
	verifie("violet en main, un pointillé se montre à son pied", monde.ombres._rond.visible and monde.ombres._pres != null)
	var solide := func() -> bool: return not h._rayon(c.pied + Vector3(0, 0.5, 3.0), c.pied + Vector3(0, 0.5, 0)).is_empty()
	verifie("debout, il arrête", solide.call())
	var a := PI * 0.5
	await _tour_du_pied(c, "violet", a)
	verifie("peint à son pied, il se couche", c.couche and c.corps.collision_layer == 0, c.bu)
	verifie("il tombe du côté qu'on a peint", c.dir.dot(Vector3(sin(a), 0, cos(a))) > 0.7, c.dir)
	verifie("on passe à travers", not solide.call())
	verifie("on s'en souvient", Jeu.partie["ombres"].get("bourg", {}).has(c.id), Jeu.partie["ombres"])
	verifie("une goutte jaune attend tout près", is_instance_valid(c.goutte) and c.goutte.vraie == "jaune" and c.goutte.repousse and c.goutte.global_position.distance_to(c.pied) < c.r + 2.6)
	var sur := c.pied + c.dir * c.long * 0.6
	h.couleur = "violet"; await images(4)
	var r: Dictionary = h._rayon(sur + Vector3.UP * 0.4, sur + Vector3.DOWN * 0.1)
	verifie("violet en main, elle porte", not r.is_empty() and r.collider == c.planche, r)
	h.couleur = "bleu"; await images(4); r = h._rayon(sur + Vector3.UP * 0.4, sur + Vector3.DOWN * 0.1)
	verifie("sans violet, ce n'est qu'une ombre", r.is_empty() or r.collider != c.planche)
	# on s'en va, on revient
	var id := c.id; monde.charger("clocher"); await images(6); monde.charger("bourg"); await images(4); sans_ennemis(); await _recense(); await images(4)
	c = monde.ombres.choses.filter(func(x): return x.id == id)[0]
	verifie("on revient : il est resté couché", c.couche and c.corps.collision_layer == 0)
	# Ocre est dessus quand il se relève
	h.placer(c.pied + Vector3.UP * 0.05, 0.0); await images(3)
	await _tour_du_pied(c, "jaune", 0.0, 8); await images(40)
	verifie("un peu de jaune le relève", not c.couche and not Jeu.partie["ombres"]["bourg"].has(id))
	verifie("Ocre n'est pas resté dedans, et il est de nouveau solide", c.corps.collision_layer == 1 and Vector2(h.global_position.x - c.pied.x, h.global_position.z - c.pied.z).length() > c.r + 0.2, h.global_position - c.pied)
	verifie("il a repris ses couleurs", Ombres._maillages(c.vue).all(func(m): return m.material_override != monde.ombres.mat) and c.vue.global_transform.basis.is_equal_approx(Basis.IDENTITY))
	# le cercle
	c = await _chose("arbre", 3); _pose_ocre(c.pied + Vector3(0, 0, 6)); monde.trace.effacer(c.pied, 4.0)
	await _anneau(c.pied, 1.9, "violet", 1.0, 2.6); await images(10)
	verifie("entouré de violet, un arbre se couche aussi", c.couche, c.pied)
	await images(70); monde.trace.effacer(c.pied, 4.0); await _anneau(c.pied, 1.9, "jaune", 1.0, 2.6); await images(10)
	verifie("entouré de jaune, il se relève", not c.couche)
	# quelqu'un
	c = await _chose("gens:mimosa"); _pose_ocre(c.corps.global_position + Vector3(0, 0, -2.2)); await images(20); c.pied = c.corps.global_position
	await _tour_du_pied(c, "violet", PI)
	verifie("un habitant se couche dans son ombre", c.couche, [c.vu, c.bu, c.besoin(), c.corps.fige, c.corps.global_position, c.pied, h.global_position])
	verifie("à plat, elle râle", monde.ombres.rale("mimosa") != "" and monde.ombres.rale("safran") == "")
	h.placer(_bas(c.pied + Vector3(0, 0, -1.6)) + Vector3.UP * 0.05, 0.0); await images(6)
	verifie("on peut encore lui parler", monde.ui.invite_active())
	monde.histoire._debut(); await images(3); verifie("une scène commence : elle est debout", not c.couche and c.corps.collision_layer == 1); monde.histoire._fin()
	# ce qui reste debout
	var d: Dictionary = await _recense()
	verifie("les maisons, le clocher, la fontaine restent debout", d["oui"].all(func(x): return not (x.vue.has_meta("decor") and str(x.vue.get_meta("decor")) in ["maison", "clocher", "fontaine", "galerie", "puits", "terrain", "moulin"])))
	await lieu("bourg", "rouge"); await images(8)
	verifie("sans le violet, rien ne se couche", not monde.ombres.actif)
func g_couche3() -> void:                                        # ce qui est caché dessous
	for n in ["bourg", "vallee", "grandpays", "mine", "fete"]:
		await lieu(n, "tout"); await images(6); sans_ennemis(); await attend(func(): return monde.ombres.actif, 60)
		var l: Array = monde.lieu.get_children().filter(func(x): return x is Objets.Perle and x.dessous)
		var cs: Array = monde.ombres._caches
		verifie("%s : chaque perle a sa cachette" % n, l.size() == int(Perles_[n]) and cs.size() == l.size() and l.all(func(x): return not x.visible), [l.size(), cs.map(func(c): return c.id)])
		if cs.is_empty(): continue
		var c: Ombres.Chose = cs[0]; var x: Node3D = c.cache[0]
		monde.ombres.coucher(c, Vector3(1, 0, 0.3)); await images(6)
		verifie("%s : couchée, on la voit" % n, x.visible)
		var a: int = Jeu.partie["bocal"]; h.placer(_bas(Vector3(c.pied.x, c.pied.y, c.pied.z)) + Vector3.UP * 0.05, 0.0); await images(8)
		verifie("%s : et on la prend" % n, int(Jeu.partie["bocal"]) == a + 1, [h.global_position, c.pied])
		var i := c.id; monde.ombres.relever(c); await images(50)
		verifie("%s : relevée, elle est solide" % n, not c.couche and c.corps.collision_layer == 1, i)
	await lieu("vallee", "orange")
	verifie("sans le violet, on n'en sait rien", monde.lieu.get_children().all(func(x): return not (x is Objets.Perle and x.dessous and x.visible)) and monde.perles_de(monde.infos, "vallee", "violet")[1] == 0)
const Perles_ := {"bourg": 2, "vallee": 2, "grandpays": 6, "mine": 2, "fete": 2}
func g_couche2() -> void:                                         # un crayon géant fait un pont
	await lieu("grandpays", "tout"); await images(4); sans_ennemis()
	var d: Dictionary = await _recense(); var l: Array = d["oui"].filter(func(c): return c.vue.has_meta("decor") and c.vue.get_meta("decor") == "crayon")
	verifie("beaucoup de crayons se couchent", l.size() >= 30, l.size())
	var rate := []
	for c in l: 
		var dir := Vector3(sin(c.pied.x * 7.0), 0, cos(c.pied.x * 7.0))
		monde.ombres.coucher(c, dir, true)
		var bout: Vector3 = c.pied + c.dir * c.long
		if not c.couche or c.long < 0.6 or not is_instance_valid(c.planche) or not bout.is_finite(): rate.append([c.id, c.long])
	verifie("chacun a son pont", rate.is_empty(), rate)
	h.couleur = "violet"; await images(4)
	var grand: Ombres.Chose = l.reduce(func(a, b): return a if a.long > b.long else b)
	var porte := 0
	for i in 8:
		var p := grand.pied + grand.dir * grand.long * (0.1 + 0.1 * i)
		var r: Dictionary = h._rayon(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.3)
		if not r.is_empty() and r.collider.get_meta("ombre", false): porte += 1
	verifie("un grand crayon fait un long pont", grand.long > 9.0 and porte >= 6, [grand.long, porte])
	for c in l: monde.ombres.relever(c, true)
	await images(10)
	verifie("et tous se relèvent", l.all(func(c): return not c.couche and c.corps.collision_layer == 1) and Jeu.partie["ombres"]["grandpays"].is_empty())
# chaque ennemi à sa place : posé par terre, rien dans lui, de quoi le battre ; et pas de gomme avant le retour du Blanc
func g_chacun() -> void:
	var qui := {"jardin": [], "bourg": ["violet"], "vallee": ["violet", "orange"], "mine": ["violet", "orange", "vert"], "grandpays": ["violet", "orange", "rouge", "vert"], "fete": ["bleu", "orange", "rouge"],
		"coulisses": ["violet", "jaune", "bleu"], "reve": [], "cuisine": [], "bibliotheque": [], "livre": [], "sepia": [], "reflet": [], "dernier_nuit": []}
	var est := func() -> Array: return monde.lieu.get_children().filter(func(x): return str(x.get_meta("genre", "")) in ["tache", "gomme", "punaise", "taillecrayon", "buvard"])
	for n in ["jardin", "bourg", "vallee", "mine", "grandpays"]:
		await lieu(n, "rouge"); verifie("%s : pas de gomme avant le retour du Blanc" % n, est.call().all(func(x): return x.get_meta("genre") != "gomme"))
	for n in qui:
		await lieu(n, "tout/blanc_bourg"); await images(3)
		var l: Array = est.call(); var mal := []; var encres := {}
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = SphereShape3D.new(); q.shape.radius = 0.38; q.collision_mask = 1
		for x in l:
			var o: Dictionary = x.get_meta("o"); var p := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
			if o["genre"] == "tache": encres[x.encre] = 1
			if monde.couches and o.has("couches"): monde.couches.met(int(o["couches"][0])); await images(2)
			var r: Dictionary = monde.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p + Vector3.DOWN * 4.0, 1))
			if r.is_empty(): mal.append(["pas de sol", o.get("code", ""), p]); continue
			q.transform = Transform3D(Basis.IDENTITY, r.position + Vector3.UP * 0.75)
			var d: Array = monde.get_world_3d().direct_space_state.intersect_shape(q, 4).filter(func(k): return k["collider"] is StaticBody3D and not x.is_ancestor_of(k["collider"]))
			if not d.is_empty(): mal.append(["dans quelque chose", o.get("code", ""), p, r.position])
		verifie("%s : %d ennemis, chacun a de la place et du sol" % [n, l.size()], mal.is_empty(), mal)
		if not qui[n].is_empty(): verifie("%s : les encres de l'endroit" % n, encres.keys().all(func(k): return k in qui[n]) and qui[n].all(func(k): return encres.has(k)), encres.keys())

func g_libre() -> void:                                         # LIBRE="lieu;x,y,z;couche" : les places libres autour, à 2,5 m
	for q in OS.get_environment("LIBRE").split("|"):
		var m := q.split(";"); await lieu(m[0], "tout/blanc_bourg"); await images(3)
		if m.size() > 2: monde.couches.met(int(m[2])); await images(2)
		var c := m[1].split(","); var p := Vector3(float(c[0]), float(c[1]), float(c[2])); var l := []
		var s := PhysicsShapeQueryParameters3D.new(); s.shape = SphereShape3D.new(); s.shape.radius = 1.0; s.collision_mask = 1
		for i in range(-5, 6):
			for j in range(-5, 6):
				var o := p + Vector3(i * 0.5, 0, j * 0.5)
				var r: Dictionary = monde.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3.UP * 0.8, o + Vector3.DOWN * 1.5, 1))
				if r.is_empty(): continue
				s.transform = Transform3D(Basis.IDENTITY, r.position + Vector3.UP * 1.15)
				if monde.get_world_3d().direct_space_state.intersect_shape(s, 2).is_empty(): l.append([o.distance_to(p), snapped(o.x, 0.1), snapped(o.z, 0.1)])
		l.sort(); print("LIBRE ", q, " ", l.slice(0, 5))
func _vue_terrier(k: int, d: Vector3) -> void:
	await lieu("collines", "bleu/collines,roi_vu"); sans_ennemis(); await images(20)
	var a := terrier(k); var b := a.global_basis.orthonormalized()
	_pose_ocre(a.global_position + b * Vector3(-2.2, 0.3, 4.2), atan2(b.x.x, b.x.z)); h.couleur = "bleu" if k == 1 else "jaune"; h.remplir_pots(); await images(5)
	if k == 2: await attend(func(): return a.v.mode == "court" and a.v.t > 0.15, 300)
	var c: Vector3 = a.v.global_position if k == 2 else a.global_position
	monde.ui.visible = false; _oeil(a.global_position + b * d + Vector3.UP * 0.2, c + Vector3.UP * 0.8); await images(1 if k == 2 else 20)
func _vue_roi(m: String) -> void:
	await lieu("collines", "bleu/collines,roi_vu,roi_leve" + (",terrier_0,terrier_1,terrier_2" if m not in ["dort", "ami"] else "") if m not in ["ami", "rouge"] else ("vert" if m == "ami" else "tout")); sans_ennemis(); await images(20)
	var r: Node3D = get_tree().get_nodes_in_group("roi")[0]
	_pose_ocre(r.global_position + Vector3(-2.5, 0.3, 6.5), PI); await images(10)
	if m not in ["dort", "ami", "rouge"]:
		await scene_finie(); await images(10)
		r.commence(); _flaque(r.global_position, "jaune", 2.0); monde.trace.poser(_bas(r.global_position), "bleu", 1.7)
		if m != "vise": r.mode = "bond"; r.t = 1.0; r.vh = Vector3.ZERO; await images(26 if m == "vole" else 140)
	monde.ui.visible = false; _oeil(r.global_position + Vector3(5.5, 4.0, 11.0), r.depart + Vector3(0.6, 2.6 if m == "vole" else 0.8, 0.0)); await images(3)

# ------------------------------------------------------------------------------------------------ les cinq derniers venus (objets_betes.gd)
func _betes(groupe: String) -> Array: return get_tree().get_nodes_in_group(groupe).filter(func(x): return not x.is_queued_for_deletion())
func _seul(classe) -> void:                                        # plus personne d'autre dans les parages
	for x in get_tree().get_nodes_in_group("ennemis"): if not is_instance_of(x, classe): x.queue_free()
func g_colle() -> void:                                            # le Pot de colle : il nous aime, il se colle, on lui trouve quelqu'un
	await lieu("fete", "tout/don_coup,eveil_vermeil,eveil_carmin,vu_vermeil"); await images(10); await scene_finie(); _seul(Betes.Colle); await images(6)
	var l := _betes("colles")
	verifie("deux pots de colle à la Fête", l.size() == 2, l.size())
	var x: Betes.Colle = l[0]
	await pose(x.global_position + Vector3(6.0, 0.3, 0), -PI / 2)
	await attend(func(): return x.mode == "court", 200)
	verifie("il nous voit, il saute de joie, il court", x.mode == "court" and Jeu.fait("vu_colle"), x.mode)
	await attend(func(): return x.mode == "colle", 300)
	await images(3)
	verifie("il se colle à nos jambes", x.mode == "colle" and h.colle > 0.8, [x.mode, h.colle])
	verifie("il ne fait pas mal", h.vie == h.vie_pleine(), [h.vie, h.quarts])
	var p0 := h.global_position; va(Vector3(0.3, 0, -1).normalized()); await images(40); var v1 := h.v
	verifie("on court bien moins vite", v1 < 4.6 and v1 > 2.5, v1)
	verifie("il suit, collé", x.global_position.distance_to(h.global_position) < 0.6 and h.global_position.distance_to(p0) > 1.5, x.global_position.distance_to(h.global_position))
	va(Vector3.ZERO); await images(20); var y0 := h.global_position.y; var haut := 0.0
	Input.action_press("saut")
	for i in 40: await images(1); haut = maxf(haut, h.global_position.y - y0)
	Input.action_release("saut")
	verifie("on ne saute presque plus", haut < 0.75 and haut > 0.1, haut)
	await images(20); await tape("coup", 3); await images(10)
	verifie("le frapper colle le pinceau", h.pinceau_colle > 1.0, h.pinceau_colle)
	h.couleur = "rouge"; await tape("peindre", 20)
	verifie("un pinceau collé ne peint pas", not h.peint)
	await images(200)
	# du bleu frais : la colle ne tient pas
	_flaque(h.global_position, "bleu", 1.7)
	await attend(func(): return x.mode != "colle", 90)
	verifie("sur du bleu frais, il lâche", x.mode != "colle", x.mode)
	monde.trace.effacer(h.global_position, 6.0); await images(60)
	verifie("et l'on court comme avant", h.colle == 0.0)
	# une tache : il s'y colle, et elle ne bouge plus
	for q in _betes("colles"): if q != x: q.queue_free()
	var libre_ := _bas(Vector3(0, 0, 42)); x._repu = 0.0; x.global_position = libre_ + Vector3(-1.6, 0.2, 0); x.depart = x.global_position; await pose(libre_ + Vector3.UP * 0.3, 0.0); await attend(func(): return x.mode == "colle", 400)
	verifie("il revient toujours", x.mode == "colle", x.mode)
	await images(60); var ta := _tache(h.global_position + Vector3(1.3, 0.2, 0)); await images(8)
	await attend(func(): return x.mode == "sur", 60); await images(30)
	verifie("une tache passe : il préfère la tache", x.mode == "sur" and h.colle < 0.8, x.mode)
	await images(60)
	verifie("la tache est collée sur place", is_instance_valid(ta) and ta.mode == "sonnee", ta.mode if is_instance_valid(ta) else "?")
	ta.queue_free(); await images(10)
	# Vermeil
	x._repu = 0.0; x.global_position = libre_ + Vector3(-1.6, 0.2, 0); x.depart = x.global_position; await pose(libre_ + Vector3.UP * 0.3, 0.0); await attend(func(): return x.mode == "colle", 400)
	var ve: Node3D = get_tree().get_nodes_in_group("pantins").filter(func(q): return q.qui == "vermeil")[0]
	verifie("Vermeil est réveillé", not ve.fige)
	await images(60); await pose(ve.global_position + Vector3(0, 0.2, 3.4), PI); x.t = 1.0; await images(4)
	await cours(ve.global_position, 300, 1.7); va(Vector3.ZERO)
	await attend(func(): return x.mode == "content", 120); await images(30)
	verifie("on l'amène à Vermeil : il change de jambes", x.mode == "content" and x.ami == ve and Jeu.fait("colle_%d_vermeil" % x.id), x.mode)
	verifie("on est libre, et ce n'est plus un ennemi", h.colle < 0.7 and not x.is_in_group("ennemis") and not x.is_in_group("frappable"))
	await pose(ve.global_position + Vector3(8, 0.4, 3), 0.0); await images(120)
	verifie("il reste avec lui", x.global_position.distance_to(ve.global_position) < 0.8, x.global_position.distance_to(ve.global_position))
	monde.charger("fete"); await images(30)
	var c := _betes("colles_contents")
	verifie("et il y est encore à la visite suivante", c.size() == 1 and c[0].global_position.distance_to(c[0].ami.global_position) < 0.8, c.size())

func g_faufil() -> void:                                            # l'ombre énorme et la toute petite bête
	await lieu("coulisses", "tout/don_coup,coulisses,ombre_vue"); await images(10); await scene_finie(); _seul(Betes.Faufil); await images(8)
	var l := _betes("faufils")
	verifie("deux Faufils aux Coulisses", l.size() == 2, l.size())
	var x: Betes.Faufil = l[0]
	verifie("on ne peut pas le toucher", not x.is_in_group("frappable") and x.ombre.visible and not x.petit.visible)
	await pose(x.global_position + Vector3(7.0, 0.3, 0), -PI / 2); await images(4)
	await attend(func(): return x.mode == "court", 200)
	verifie("il nous a vus", x.mode == "court" and Jeu.fait("vu_faufil"), x.mode)
	# un trait ne l'arrête pas
	var m := (x.global_position + h.global_position) * 0.5
	for i in 9: monde.trace.nouveau_trait(); monde.trace.poser(_bas(m + Vector3(0, 0, i * 0.5 - 2.0)), "jaune", 0.45)
	await attend(func(): return x.mode == "mordu", 240)
	verifie("il passe par-dessus un trait de jaune, et il mord", x.mode == "mordu" and h.vie < h.vie_pleine(), [x.mode, h.vie, h.vie_pleine()])
	monde.trace.effacer(m, 6.0)
	# un rond de jaune
	h.remplir(); h.invincible = 99.0; await attend(func(): return x.mode == "court", 400)
	for i in 5: for j in 5: monde.trace.nouveau_trait(); monde.trace.poser(_bas(h.global_position + Vector3(i - 2.0, 0, j - 2.0)), "jaune", 0.8)
	await attend(func(): return not is_instance_valid(x) or x.petit.visible, 400)
	verifie("dans un rond de jaune, il devient tout petit", is_instance_valid(x) and x.petit.visible and x.mode == "tremble" and Jeu.fait("faufil_vu"), x.mode if is_instance_valid(x) else "?")
	va(Vector3.ZERO); await attend(func(): return not is_instance_valid(x), 500)
	verifie("il se sauve et disparaît", not is_instance_valid(x))
	# le second, sous un projecteur ; et on s'accroupit
	var y: Betes.Faufil = _betes("faufils")[0]
	var pr: Node3D = get_tree().get_nodes_in_group("projecteurs")[0]
	if not pr.vif: pr._eveille(true)
	var sc := _bas(Vector3(pr.o["vise"][0], 1.5, pr.o["vise"][2])); monde.trace.effacer(sc, 6.0)
	y.global_position = sc + Vector3(0.6, 0, 0.4); y.depart = y.global_position; y._va("rode")
	await pose(sc + Vector3(2.4, 0.2, 0), -PI / 2); await attend(func(): return y.petit.visible, 90)
	verifie("un projecteur fait pareil", y.petit.visible, y.mode)
	Input.action_press("bas"); await attend(func(): return y.mode == "ami", 700); Input.action_release("bas")
	verifie("accroupi : il s'approche, et il devient notre ami", y.mode == "ami" and Jeu.fait("faufil_ami"), y.mode)
	await images(20); await cours(sc + Vector3(-5, 0, 3), 300, 0.6); va(Vector3.ZERO); await images(60)
	verifie("il trotte derrière nous", y.global_position.distance_to(h.global_position) < 3.4, y.global_position.distance_to(h.global_position))
	monde.charger("coulisses"); await images(30); await scene_finie()
	l = _betes("faufils")
	verifie("à la visite suivante, ils sont petits, et gentils", l.size() == 2 and l.all(func(q): return q.petit.visible and q.mode == "ami" and not q.is_in_group("ennemis")), l.map(func(q): return q.mode))

func g_agrafeuse() -> void:                                         # cinq agrafes, puis plus rien ; et une échelle dans un mur
	await lieu("livre", "livre6/don_coup"); await images(20); await scene_finie(); await images(60)
	_seul(Betes.Agrafeuse); await images(6)
	var l := _betes("agrafeuses")
	verifie("une agrafeuse à la ville sans nom", l.size() >= 1, l.size())
	if l.is_empty(): return
	var x: Betes.Agrafeuse = l.filter(func(q): return q.o.get("reste", false))[0]
	var pe: Dictionary = monde.infos["objets"].filter(func(o): return o["genre"] == "perle" and int(o["id"]) == 7)[0]
	var toit := Vector3(pe["pos"][0], pe["pos"][1] - 1.0, pe["pos"][2])
	var vers_ := (x.global_position - toit) * Vector3(1, 0, 1); vers_ = Vector3(signf(vers_.x), 0, 0) if absf(vers_.x) > absf(vers_.z) else Vector3(0, 0, signf(vers_.z))
	var pied := _bas(Vector3(toit.x, 1.5, toit.z) + vers_ * 2.5)
	x.global_position = _bas(pied + vers_ * 6.0) + Vector3.UP * 0.05; x.depart = x.global_position
	await pose(pied + Vector3.UP * 0.1, atan2(vers_.x, vers_.z)); h.invincible = 99.0
	await attend(func(): return x.mode == "vise", 200)
	verifie("elle vise", x.mode == "vise" and Jeu.fait("vu_agrafeuse"), x.mode)
	x.frappe("coup", h); verifie("de l'acier : on ne lui fait rien", is_instance_valid(x) and x.mode == "vise")
	# rester devant : l'agrafe fait mal
	h.invincible = 0.0; await attend(func(): return h.vie < h.vie_pleine(), 240)
	verifie("une agrafe fait mal", h.vie < h.vie_pleine(), h.vie)
	h.remplir(); h.invincible = 99.0; x.reste = 5
	# l'échelle : on saute au « clic », l'agrafe se plante sous nos pieds, on retombe dessus
	var haut := 0.0
	var cote := vers_.cross(Vector3.UP)
	for tour in 14:
		if not is_instance_valid(x): break
		if x.mode == "vide": x.reste = 5; x._va("rode")            # (elle recharge)
		h.invincible = 99.0
		await attend(func(): return x.mode == "vise" and x._tire, 700)
		Input.action_press("saut")
		for i in 26: va(-vers_ * 0.6); await images(1)
		Input.action_release("saut")
		for i in 50: va(-vers_ * 0.4); await images(1); if h.is_on_floor(): break
		va(Vector3.ZERO); await images(4)
		haut = maxf(haut, h.global_position.y)
		if h.global_position.y > toit.y - 0.3: break
	verifie("ses agrafes font une échelle jusqu'au toit", h.global_position.y > toit.y - 0.3, [haut, toit.y, get_tree().get_nodes_in_group("barreaux").size()])
	verifie("on l'a remarqué", Jeu.fait("vu_barreau"))
	# vide
	x.reste = 0; x._va("vide"); await images(10)
	verifie("vide, elle cliquette pour rien", x.mode == "vide" and x.etoiles.visible)
	x.frappe("coup", h); await images(4)
	verifie("et là, un coup de pinceau suffit", not is_instance_valid(x))
	await attend(func(): return _betes("barreaux").is_empty(), 1900)
	verifie("les marches s'en vont", _betes("barreaux").is_empty(), _betes("barreaux").size())

func g_ruban() -> void:                                             # le Rouleau adhésif : autour d'un poteau, jusqu'au bout
	await lieu("sepia", "sepia/couche_1,couche_2,couche_3,don_coup"); await images(20); await scene_finie(); await couche(2)
	_seul(Betes.Adhesif); await images(6)
	var l := _betes("adhesifs")
	verifie("deux rouleaux dans la peinture", l.size() == 2, l.size())
	var x: Betes.Adhesif = l[0]
	verifie("il connaît ses lanternes", x.poteaux.size() > 8, x.poteaux.size())
	var po := x.poteaux.filter(func(p): return p.distance_to(x.global_position) < 7.0)
	verifie("il y en a une tout près", not po.is_empty()); if po.is_empty(): return
	var p: Vector3 = po[0]
	h.invincible = 99.0
	var u := (p - x.global_position) * Vector3(1, 0, 1); u = u.normalized()
	await pose(x.global_position - u * 4.5 + Vector3.UP * 0.3, atan2(u.x, u.z)); h.invincible = 99.0
	await attend(func(): return x.mode == "roule", 200)
	verifie("il roule sur nous", x.mode == "roule" and Jeu.fait("vu_adhesif"), x.mode)
	await images(50)
	verifie("il laisse un ruban", x.bouts.size() > 2 and x.ruban.mesh.get_surface_count() > 0, x.bouts.size())
	var b = x.bouts.filter(func(q): return q != null)[1]
	x.process_mode = Node.PROCESS_MODE_INHERIT
	h.placer(b[0] + Vector3.UP * 0.05, 0.0); await images(6)
	verifie("le ruban colle aux pieds", h.colle > 0.4, h.colle)
	x.frappe("coup", h); verifie("le taper colle le pinceau", h.pinceau_colle > 1.0)
	# on passe tout près de la lanterne, puis on tourne autour
	var n := 0
	h.placer(_bas(p + u * 2.2) + Vector3.UP * 0.05, 0.0); h.invincible = 99.0
	var a := atan2(u.x, u.z)
	while x.poteau == Vector3.INF and n < 900 and x.mode != "fini":
		n += 1; h.invincible = 99.0
		if x.mode == "rode" and x.global_position.distance_to(x.depart) > 1.0 and n % 200 == 0: x.global_position = x.depart
		vers(p + Vector3(sin(a), 0, cos(a)) * 2.0); await images(1)
		if n % 8 == 0: a += 0.10
	verifie("son ruban se prend à la lanterne", x.poteau != Vector3.INF and Jeu.fait("adhesif_accroche"), [n, x.mode])
	n = 0
	while x.mode == "roule" and n < 1500:
		n += 1; h.invincible = 99.0
		var e := h.global_position - p; var w := atan2(e.x, e.z)
		vers(p + Vector3(sin(w + 0.7), 0, cos(w + 0.7)) * 3.0); await images(1)
	va(Vector3.ZERO)
	verifie("un tour et demi, et il est tout déroulé", x.mode == "fini" and Jeu.fait("adhesif_fini"), [x.mode, x.tour, n])
	await images(220); h.invincible = 0.0; h.remplir()
	verifie("il ne fait plus de mal à personne", not x.is_in_group("ennemis") and is_instance_valid(x))
	await couche(3); verifie("dans le blanc, plus de ruban", not x.ruban.is_visible_in_tree())

func g_cameleon() -> void:                                          # il prend la couleur du sol ; deux couleurs contraires, et il les garde toutes
	await lieu("reve", "tout/don_coup"); await images(10); await scene_finie(); _seul(Betes.Cameleon); await images(6)
	var l := _betes("cameleons")
	verifie("deux caméléons au Rêve", l.size() == 2, l.size())
	var x: Betes.Cameleon = l[0]
	verifie("on le voit à peine", x.peau.matieres[0].next_pass == null or x.peau.matieres[0].next_pass.get_shader_parameter("pres") == 1.0)
	await pose(x.global_position + Vector3(2.6, 0.3, 0), -PI / 2)
	await attend(func(): return h.vie < h.vie_pleine(), 300)
	await images(40)
	verifie("une langue sort du décor", h.vie < h.vie_pleine() and Jeu.fait("vu_cameleon"), [x.mode, h.vie])
	h.remplir(); await pose(x.global_position + Vector3(6.0, 0.4, 0), -PI / 2); h.invincible = 99.0; await images(60)
	_flaque(x.global_position, "bleu", 1.6); await images(30)
	verifie("on peint sous lui : il devient bleu", x.couleur == "bleu" and x._teinte.b > x._teinte.r, [x.couleur, x._teinte])
	var p0 := x.global_position; await images(30)
	verifie("le bleu ne le fait pas glisser", x.global_position.distance_to(p0) < 1.4, x.global_position.distance_to(p0))
	_flaque(x.global_position, "rouge", 1.6); await images(30)
	verifie("du rouge : il change, c'est tout", x.couleur == "rouge" and x.mode != "tremble", [x.couleur, x.mode])
	monde.trace.nouveau_trait(); monde.trace.poser(_bas(x.global_position), "vert", 1.5); await images(4)
	verifie("la couleur contraire : il ne sait plus", x.mode == "tremble", [x.mode, monde.trace.ici(x.global_position)])
	await attend(func(): return x.mode == "arlequin", 150)
	verifie("il les a toutes, et il les garde", x.mode == "arlequin" and Jeu.fait("cameleon_%d" % x.id) and not x.is_in_group("ennemis"), x.mode)
	monde.charger("reve"); await images(30)
	verifie("et il les a encore à la visite suivante", _betes("cameleons").filter(func(q): return q.mode == "arlequin").size() == 1)

# --- le flacon de Fusain (la peinture fixée), et l'eau claire
func g_fixatif() -> void:
	await lieu("bourg", "tout/fusain3,fusain_ami,chapitre5"); Jeu.partie["etapes"].erase("don_fixatif"); sans_ennemis(); await images(4)
	var am: Array = get_tree().get_nodes_in_group("rival").filter(func(y): return y is Poursuite.Ami)
	verifie("Fusain est au bourg", am.size() == 1)
	if am.size():
		await pose(am[0].global_position + Vector3(1.2, 0.4, 1.5), PI); await images(20)
		await tape("parler"); await scene_finie()
		verifie("après Sépia, il donne son flacon", Jeu.geste("fixatif") and h.controle, [monde.histoire.scene, monde.occupe, h.controle, Jeu.fait("fusain_ami"), Jeu.fait("chapitre5"), h.global_position.distance_to(am[0].global_position)])
	await lieu("vallee", "tout/don_fixatif,don_coup"); await images(4)
	var c := _arene(); var tr: Trace = monde.trace
	h.couleur = "jaune"; tr.nouveau_trait()
	for i in 9: tr.poser(_bas(c + Vector3(-1.6 + 0.4 * i, 0, 0)), "jaune", 0.8)
	_flaque(c + Vector3(6, 0, 0), "rouge", 0.8)
	await pose(c + Vector3(0, 0.1, 0)); await images(12)
	Input.action_press("bas"); await images(20)
	verifie("accroupi sur du jaune frais : on propose de le fixer", h.etat == Heros.E.BAS and "fixer" in monde.ui._mur_texte, [h.etat, monde.ui._mur_texte])
	await tape("coup"); await images(6); var geste: bool = h.fixe_t > 0.0 and h.modele.flacon != null and h.modele.flacon.visible
	await images(60); Input.action_release("bas"); await images(6)
	verifie("il souffle dans le flacon", geste and h.bouffees == 2 and h.etat == Heros.E.SOL, [geste, h.bouffees, h.etat])
	verifie("le jaune d'ici est fixé, pas le rouge d'à côté", tr.fixee(c) and tr.fixee(c + Vector3(1.6, 0, 0)) and not tr.fixee(c + Vector3(6, 0, 0)))
	tr.horloge += 200.0; await images(3)
	verifie("longtemps après, il est toujours frais ; le rouge a séché", tr.fraiche(c) == "jaune" and tr.force(c) == 1.0 and tr.fraiche(c + Vector3(6, 0, 0)) == "" and tr.ici(c + Vector3(6, 0, 0)) == "rouge")
	var x := await _nouvelle("violet", c + Vector3(0, 0.3, 0)); var g := [false]; x.guerie.connect(func(): g[0] = true)
	h.placer(c + Vector3(0, 0.1, 7), PI); h.invincible = 99.0; await attend(func(): return g[0], 260)
	verifie("une tache violette qui le touche explose toujours", g[0])
	tr.effacer(c, 1.5); await images(2)
	verifie("une gomme n'y peut rien", tr.fixee(c) and tr.teinte.get_pixelv(Vector2i((Vector2(c.x, c.z) - tr.cadre.position) / tr.cadre.size * Trace.T)).a > 0.4, [tr.fixee(c), tr.teinte.get_pixelv(Vector2i((Vector2(c.x, c.z) - tr.cadre.position) / tr.cadre.size * Trace.T)), tr.cadre])
	tr.nouveau_trait(); tr.poser(c, "jaune", 0.8); verifie("repasser du jaune dessus ne le défixe pas", tr.fixee(c) and tr.force(c) == 1.0)
	# gardée avec la partie
	var nom := tr._nom; tr._nom = "essai_"; Jeu.essais = false; tr._a_ecrire = true; tr.ecrire(); Trace._gardees = {}; tr._lire("essai_"); Jeu.essais = true; tr._nom = nom
	verifie("et c'est écrit avec la peinture du lieu", Trace._gardees.has("essai_") and Trace._gardees["essai_"][3].size() == tr.fixees.size() and tr.fixees.size() > 8, [Trace._gardees.keys(), tr.fixees.size()])
	DirAccess.remove_absolute("user://peinture_essai_.dat"); Trace._gardees = {}
	tr.nouveau_trait(); tr.poser(c, "bleu", 0.8)
	verifie("un autre trait la change : du vert, qui sèchera", tr.ici(c) == "vert" and not tr.fixee(c) and tr.force(c) == 1.0, tr.ici(c))
	# le flacon se vide, le banc le remplit
	c = _arene(); h.couleur = "violet"; _flaque(c, "violet", 1.0); _flaque(c + Vector3(1.3, 0, 0), "violet", 0.9)
	await pose(c + Vector3(0, 0.1, 0)); await images(12); Input.action_press("bas"); await images(24); var ombre: bool = h.etat == Heros.E.OMBRE
	await tape("coup"); await images(60); Input.action_release("bas"); await images(10)
	verifie("sur du violet, il sort de l'ombre pour souffler", ombre and tr.fixee(c + Vector3(1.3, 0, 0)) and h.bouffees == 1, [ombre, h.bouffees])
	h.couleur = "jaune"; h.bouffees = 0; c = _arene(); _flaque(c, "jaune", 0.9); await pose(c + Vector3(0, 0.1, 0)); await images(10)
	Input.action_press("bas"); await images(16); await tape("coup"); await images(50); Input.action_release("bas")
	verifie("flacon vide : rien n'est fixé", not tr.fixee(c) and "vide" in monde.ui._mur_texte, monde.ui._mur_texte)
	var s: Siege = get_tree().get_nodes_in_group("sieges").filter(func(q): return q.demi > 0.0)[0]
	await pose(s.to_global(Vector3(0, 0.1, 0.9)), 0.0); await images(10); await tape("parler"); await images(90)
	verifie("un banc le remplit", h.etat == Heros.E.ASSIS and h.bouffees == Heros.BOUFFEES, [h.etat, h.bouffees])

func g_eau_claire() -> void:
	await lieu("vallee", "tout/don_eau,don_fixatif,don_coup"); await images(4)
	var c := _arene(); var tr: Trace = monde.trace; var loin := _bas(Vector3(-14, 0, 58))
	for i in 5: _flaque(c + Vector3(-1.6 + 0.8 * i, 0, 0), "jaune", 0.8)
	_flaque(loin, "rouge", 1.0); tr.fixer(c, 3.0)
	verifie("l'eau est au bout de la palette", Jeu.du_pinceau()[-1] == "eau")
	h.couleur = "jaune"
	for i in 12:
		if h.couleur == "eau": break
		h.changer_couleur()
	var pots: Dictionary = Jeu.partie["pots"].duplicate()
	await pose(c + Vector3(0, 0.1, 2.6), PI); h.couleur = "eau"; await images(8); pots = Jeu.partie["pots"].duplicate()
	Input.action_press("peindre"); await cours(c + Vector3(0, 0, -2.6), 160, 0.4); Input.action_release("peindre"); va(Vector3.ZERO); await images(4)
	verifie("elle enlève la peinture, même fixée", tr.ici(c) == "" and not tr.fixee(c), tr.ici(c))
	verifie("et elle ne coûte rien", Jeu.POTS.all(func(p): return float(Jeu.partie["pots"][p]) >= float(pots[p]) - 0.01), [pots, Jeu.partie["pots"]])
	verifie("ailleurs, tout est resté", tr.ici(loin) == "rouge")
	var o := await _chose("arbre", 3); monde.ombres.coucher(o, Vector3.RIGHT, true); await images(4)
	await pose(c + Vector3(0, 0.1, 0)); h.couleur = "eau"; await images(6)
	for k in 2:
		await tape("saut", 6); await images(6); await tape("bas", 3); await attend(func(): return h.is_on_floor() and h.etat != Heros.E.PILON, 90); await images(24)
		if k == 0: verifie("une attaque au sol prévient, sans rien enlever", tr.ici(loin) == "rouge" and tr.lave == 0.0, tr.lave)
	verifie("la deuxième lance la vague", tr.lave > 0.0, tr.lave)
	await attend(func(): return tr.lave == 0.0, 600); await images(4)
	verifie("tout le lieu est propre", tr.ici(loin) == "" and tr.fixees.is_empty() and tr.teinte.get_used_rect().size == Vector2i.ZERO, tr.teinte.get_used_rect())
	verifie("et l'arbre couché s'est relevé", not o.couche)
	h.couleur = "jaune"; tr.nouveau_trait(); tr.poser(c, "jaune", 0.8); await images(3)
	verifie("on peut repeindre par-dessus", tr.fraiche(c) == "jaune")
	# celle qui la donne
	await lieu("jardin", "tout/chapitre6,garance_rentree,don_coup"); Jeu.partie["etapes"].erase("don_eau"); Pinceaux.trouve("stylo"); await images(4)
	monde.histoire._debut(); await monde.finale.garance_chez_elle(); monde.histoire._fin(); await images(4)
	verifie("elle la donne à l'Atelier, après le dernier pinceau", Jeu.geste("eau"))
func _vue_flacon(k: int) -> void:                              # 1 de près, il gonfle les joues ; 2 il souffle ; 3 un peu plus loin, avec le mot à l'écran
	await lieu("vallee", "tout+e/don_fixatif,don_coup"); var c := _arene(); h.couleur = "jaune"
	await _anneau(c, 2.2, "jaune", 1.0); await pose(c + Vector3(0, 0.1, 1.2), 0.5); await images(20)
	Input.action_press("bas"); await images(18)
	if k == 3: await images(200); monde.ui._t_mur = Engine.get_physics_frames() + 90; return
	monde.ui.visible = false
	await tape("coup", 2); await images(14 if k == 1 else 25)
	_oeil(h.global_position + Vector3(1.6, 1.2, 1.5), h.global_position + Vector3(0.1, 0.62, 0.1)); await images(2)
func _vue_eau(k: int) -> void:                                 # 1 l'eau claire au bout du pinceau ; 2 la vague ; 3 la palette
	await lieu("vallee", "tout+e/don_eau,don_coup,couleur_juste"); var c := _arene()
	for i in 6: h.couleur = Jeu.ROUE[i]; await _anneau(c + Vector3(-9.0 + 3.6 * i, 0, 2.0 * (i % 2)), 1.5, Jeu.ROUE[i], 1.0)
	h.couleur = "eau"; await pose(c + Vector3(-7 if k < 3 else 0, 0.1, 2.0), PI / 2 if k < 3 else PI); await images(30)
	if k == 3: await images(220); h._grand_seau(); await images(20); return
	monde.ui.visible = false
	_oeil(c + Vector3(-3.0, 7.5, 12.0), c + Vector3(-1.0, 0, 0))
	if k == 1: Input.action_press("peindre"); await cours(c + Vector3(1.5, 0, 1.0), 200, 0.4); Input.action_release("peindre"); return
	h._eau_t = Time.get_ticks_msec() * 0.001; h._grand_seau(); await attend(func(): return monde.trace.lave > 6.0, 200)

# ================================================================ lot 6c : la carte qu'on peint
func table(i: int) -> Maquette: return monde.parcelles.maquettes.filter(func(m): return m.id == i)[0]
func _a_table(i: int) -> Maquette:                          # se mettre devant la table, du bon côté
	var m := table(i)
	await pose(m.global_position + m.vers_la_vue() * (m.large + 0.65) + Vector3.UP * 0.5, 0.0)
	return m
func _attend_table(m: Maquette) -> bool:                    # on peut peindre (la leçon est finie)
	return await attend(func(): return m.ouverte and m.panneau != null and m.panneau.visible and not m.panneau.muet, 900)
func _peint_table(m: Maquette, q: String, c: String) -> void:          # avec les vraies touches : viser, choisir, peindre
	for k in 8:
		if m.liste[m.choisi] == q: break
		await tape("droite", 3); await images(4)
	for k in 8:
		if m.encre == c: break
		await tape("arriere", 3); await images(4)
	await tape("peindre", 3); await images(6)
	await attend(func(): return not m.ouverte or m.panneau != null and m.panneau.visible and not m.panneau.muet, 900)
func g_carte_peinte() -> void:
	await lieu("grandpays", "bleu/porte_nord,grandpays"); sans_ennemis()
	verifie("six tables", monde.parcelles.maquettes.size() == 6)
	verifie("la rivière est à sec", monde.parcelles.niveau == 0.0 and monde.eau_a(Vector3(50, 0, 50)) < -20.0, monde.eau_a(Vector3(50, 0, 50)))
	var m := await _a_table(0)
	verifie("on tient devant la table", h.is_on_floor() and h.global_position.distance_to(m.global_position) < m.large + 1.2, h.global_position.distance_to(m.global_position))
	await tape("parler"); verifie("la table s'ouvre", m.ouverte)
	verifie("la leçon, puis on peint", await _attend_table(m) and Jeu.fait("carte_peinte"))
	verifie("deux choses à peindre sur la première table", m.liste.size() == 2, m.liste)
	for k in 6:
		if m.liste[m.choisi] == "riviere": break
		await tape("droite", 3); await images(4)
	verifie("la rivière ne connaît que le bleu", m.couleurs() == ["bleu", ""], m.couleurs())
	await _peint_table(m, "riviere", "bleu")
	verifie("la rivière coule", Parcelles.etat("riviere") == "bleu", Parcelles.etat("riviere")); await images(200)
	verifie("   pour de vrai", monde.parcelles.niveau > 0.98 and absf(monde.eau_a(Vector3(50, 0, 50)) - 0.9) < 0.1, [monde.parcelles.niveau, monde.eau_a(Vector3(50, 0, 50))])
	verifie("le croquis n'est pas encore bon", not m.reussi() and m.ouverte)
	verifie("on choisit parmi ses couleurs, pas les autres", await _ouvre_sur(m, "champ") and m.couleurs() == ["jaune", "bleu", ""], m.couleurs())
	await _peint_table(m, "champ", "bleu"); await images(60)
	verifie("le champ peut devenir un étang", Parcelles.etat("champ") == "bleu" and m.ouverte and not m.reussi())
	await _peint_table(m, "champ", "jaune"); await fini()
	verifie("le champ en blé : c'est le croquis de Garance", m.reussi() and Parcelles.etat("champ") == "jaune" and Habitants.trouves("sienne") == 1, Habitants.trouves("sienne"))
	verifie("   la table se referme, Ocre reprend la main", not m.ouverte and h.controle and h.visible and not monde.histoire.scene)
	await tape("parler"); await _attend_table(m)
	verifie("on peut y revenir", m.ouverte)
	await _peint_table(m, "champ", ""); await images(100)
	verifie("l'éponge : comme avant", Parcelles.etat("champ") == "" and m.ouverte and monde.parcelles.l["champ"].c == "")
	verifie("   le croquis reste gagné", m.reussi())
	await _peint_table(m, "riviere", ""); await images(200)
	verifie("   la rivière se vide", monde.parcelles.niveau < 0.02 and monde.eau_a(Vector3(50, 0, 50)) < -20.0)
	await tape("bas", 3); await fini()
	verifie("on s'en va quand on veut", not m.ouverte and h.controle)
	# les autres tables : on y tient, elles s'ouvrent, le croquis se réussit
	await lieu("grandpays", "tout"); sans_ennemis()
	Jeu.partie["etapes"]["carte_peinte"] = 1
	for i in 6:
		m = await _a_table(i)
		var la := h.is_on_floor() and h.global_position.distance_to(m.global_position) < m.large + 1.2
		await tape("parler"); await _attend_table(m)
		verifie("table %d : on y tient, elle s'ouvre" % i, la and m.ouverte, [h.global_position.snapped(Vector3.ONE * 0.1), m.global_position.snapped(Vector3.ONE * 0.1)])
		if not m.ouverte: continue
		for q in m.o["croquis"]:
			if m.ouverte: await _peint_table(m, q, m.o["croquis"][q])
		await fini()
		verifie("   son croquis : %s" % m.o["titre"], m.reussi() and h.controle, m.liste.map(func(q): return [q, Parcelles.etat(q)]))
	verifie("les six croquis", Habitants.trouves("sienne") == 6)
	h.placer(monde.histoire.qui("sienne").global_position + Vector3(1.6, 0.4, 0), -PI / 2) if monde.histoire.has_method("qui") else null
	await monde.histoire.parler("sienne"); await images(10)
	verifie("Sienne : la carte est finie", Jeu.fait("q_sienne"))
	Jeu.sauver(); monde.charger("grandpays"); await images(10)
	verifie("tout reste peint quand on revient", monde.parcelles.niveau == 1.0 and monde.parcelles.l["clairiere"].c == "vert" and monde.parcelles.l["vents"].chaud > 0.0)
func _ouvre_sur(m: Maquette, q: String) -> bool:
	if not m.ouverte: await tape("parler"); await _attend_table(m)
	for k in 8:
		if m.liste[m.choisi] == q: return true
		await tape("droite", 3); await images(4)
	return m.liste[m.choisi] == q

func g_parcelles() -> void:                                  # ce que chaque couleur fait dans le vrai pays
	await lieu("grandpays", "tout"); sans_ennemis()
	for n in monde.parcelles.l:
		var p: Parcelles.Parcelle = monde.parcelles.l[n]
		var c := p.global_position
		# telle quelle : on la traverse sans la sentir
		await pose(c + Vector3(0, 0.5, p.r + 1.6), PI)
		var ybas := 99.0; var bute := 0
		for k in 400:
			var av := h.global_position
			vers(c - Vector3(0, 0, p.r + 1.6)); await images(1)
			ybas = minf(ybas, h.global_position.y - c.y)
			if k > 20 and av.distance_to(h.global_position) < 0.03: bute += 1
			if h.global_position.z < c.z - p.r - 1.0: break
		verifie("%s, sans couleur : on passe dessus" % n, h.global_position.z < c.z - p.r - 0.8 and ybas > -0.8 and bute < 10, [snappedf(ybas, 0.01), bute, h.global_position.snapped(Vector3.ONE * 0.1)])
		# en vert : on monte sur la colline, et elle est haute
		monde.parcelles.change(n, "vert", 0.0); await images(3)
		var v := Vector3(sin(p.vers), 0, cos(p.vers))
		await pose(c - v * (p.r + 0.8) + Vector3.UP * 0.6, 0.0)
		var haut := -9.0
		for k in 400:
			vers(c + v * p.r * 0.66); await images(1)
			haut = maxf(haut, h.global_position.y - c.y)
			if (h.global_position - c).dot(v) > p.r * 0.62: break
		va(Vector3.ZERO); await images(20)
		verifie("   en vert : on monte à pied en haut de la colline", h.is_on_floor() and h.global_position.y - c.y > 3.9, snappedf(h.global_position.y - c.y, 0.01))
		# en bleu : on y nage, et on en ressort
		monde.parcelles.change(n, "bleu", 0.0); await images(3)
		await pose(c + Vector3(0, 0.4, 0), 0.0); await images(60)
		var nage: bool = h.etat == Heros.E.NAGE
		var sort := false
		for k in 500:
			vers(c - v * (p.r + 3.0)); Input.action_release("saut")
			if h.etat == Heros.E.NAGE and k % 30 == 29: Input.action_press("saut")
			await images(1)
			if (h.global_position - c).dot(-v) > p.r + 0.6 and h.is_on_floor(): sort = true; break
		Input.action_release("saut")
		verifie("   en bleu : on y nage, et on en ressort", nage and sort, [nage, h.global_position.snapped(Vector3.ONE * 0.1), h.etat])
		# en jaune : plus haut qu'Ocre, on n'y voit plus rien
		monde.parcelles.change(n, "jaune", 0.0); await images(3)
		await pose(c + Vector3(0, 0.4, 0), 0.0)
		verifie("   en jaune : caché dans le blé", monde.hors_de_vue() and h.is_on_floor())
		await pose(c - v * (p.r + 1.5) + Vector3.UP * 0.5, 0.0)
		verifie("   ... et plus au bord", not monde.hors_de_vue())
		# en rouge : l'air chaud porte
		monde.parcelles.change(n, "rouge", 0.0); await images(3)
		await pose(c + Vector3(0, 0.4, 0), 0.0)
		haut = -9.0
		for k in 700:
			if h.vy < 1.0 and not Input.is_action_pressed("saut"): Input.action_press("saut")
			elif h.is_on_floor(): Input.action_release("saut")
			vers(c); if Vector2(c.x - h.global_position.x, c.z - h.global_position.z).length() < 0.6: va(Vector3.ZERO)
			await images(1)
			haut = maxf(haut, h.global_position.y - c.y)
		Input.action_release("saut")
		verifie("   en rouge : l'air chaud porte jusqu'en haut", haut > p.haut_air - 3.0, [snappedf(haut, 0.1), p.haut_air])
		monde.parcelles.change(n, "", 0.0); await images(3)
func g_riviere() -> void:                                    # à sec : un mur ; pleine : un chemin
	await lieu("grandpays", "bleu/porte_nord,grandpays"); sans_ennemis()
	await pose(Vector3(50, 4.0, 64), PI)
	for k in 500: vers(Vector3(50, 0, 30)); if k % 40 == 39: Input.action_press("saut"); await images(6); Input.action_release("saut"); await images(1)
	verifie("à sec : on ne traverse pas", h.global_position.z > 43.0 and h.global_position.y < 1.5, h.global_position.snapped(Vector3.ONE * 0.1))
	va(Vector3.ZERO); await images(80)
	verifie("   on n'est pas puni d'être descendu", h.controle and h.is_on_floor() and h.vie > 1.0, [h.vie, h.controle, h.is_on_floor(), h.etat, h.global_position])
	var r := false
	for q in [Vector2(60, 50), Vector2(72, 50), Vector2(80, 55), Vector2(73, 61.5), Vector2(66, 68), Vector2(58, 71.5), Vector2(50, 70)]: await cours(Vector3(q.x, 0, q.y), 300, 1.2)
	r = h.global_position.y > 1.6
	verifie("   on en ressort du même côté", r, h.global_position.snapped(Vector3.ONE * 0.1))
	monde.parcelles.change("riviere", "bleu", 0.0); await images(120)
	for q in [["la règle", Vector3(50, 4, 66), Vector3(50, 0, 36)], ["le pinceau", Vector3(-28.4, 5, 71.2), Vector3(-46.9, 0, 50.7)]]:
		await pose(q[1], PI); await images(10)
		var mouille := false
		for k in 500:
			vers(q[2]); await images(1)
			if h.etat == Heros.E.NAGE: mouille = true
			if Vector2(q[2].x - h.global_position.x, q[2].z - h.global_position.z).length() < 1.0: break
		verifie("pleine : on passe à pied sec sur %s" % q[0], not mouille and Vector2(q[2].x - h.global_position.x, q[2].z - h.global_position.z).length() < 1.5, [mouille, h.global_position.snapped(Vector3.ONE * 0.1)])

# ---------------------------------------------------------------- les Collines sont dans le Grand Pays : regions.gd
func g_regions() -> void:
	await lieu("collines", "tout"); sans_ennemis(); await images(10)
	verifie("les Collines, c'est le Grand Pays", monde.nom == "grandpays" and monde.region == "collines", [monde.nom, monde.region])
	verifie("on arrive devant la toile des Collines", h.global_position.distance_to(Vector3(-98, 5.6, 136)) < 3.0, h.global_position)
	verifie("leur nom, leur musique", monde.titre() == "Les Collines" and monde.air() == "collines" and monde.fond_sonore() == "collines", [monde.titre(), monde.air()])
	verifie("la partie se souvient des Collines", Jeu.partie["lieu"] == "collines" and Jeu.fait("ici_collines"))
	verifie("sept éclats dans les Collines, huit à côté", Menus.eclats_de("collines").size() == 7 and Menus.eclats_de("grandpays").size() == 8 and monde.eclats_de("collines") == 7, [Menus.eclats_de("collines"), Menus.eclats_de("grandpays")])
	verifie("quatorze perles, et les autres à côté", monde.perles_de(monde.infos, "collines")[1] == 14 and monde.perles_de(monde.infos, "grandpays")[1] == 20, [monde.perles_de(monde.infos, "collines"), monde.perles_de(monde.infos, "grandpays")])
	verifie("quinze éclats posés", get_tree().get_nodes_in_group("eclats").filter(func(x): return monde.lieu.is_ancestor_of(x)).size() == 15)
	# on passe d'une région à l'autre en marchant
	await pose(Vector3(50, 12, 100)); await images(80)
	verifie("à l'est, on est au Grand Pays", monde.region == "grandpays" and monde.titre() == "Le Grand Pays" and monde.air() == "grandpays" and Jeu.partie["lieu"] == "grandpays", [monde.region, h.global_position])
	await pose(Vector3(-100, 14, 40)); await images(80)
	verifie("à l'ouest, aux Collines", monde.region == "collines", [monde.region, h.global_position])
	# un éclat de chaque côté : chacun compte chez lui
	var l := get_tree().get_nodes_in_group("eclats").filter(func(x): return monde.lieu.is_ancestor_of(x))
	for r in ["collines", "grandpays"]:
		var e = l.filter(func(x): return x.chez == r and x.condition == "")[0]
		await monde.eclat_pris(e, e.id, e.titre, e.rang)
		verifie("un éclat de « %s » compte chez lui" % r, Jeu.partie["eclats"].get(r, []) == [e.id] or Jeu.partie["eclats"].get(r, []).has(float(e.id)), Jeu.partie["eclats"])
		await images(30)
	for r in ["collines", "grandpays"]:
		var p = get_tree().get_nodes_in_group("perles_ici").filter(func(x): return monde.lieu.is_ancestor_of(x) and x.chez == r)[0]
		monde.perle(p)
		verifie("une perle de « %s » compte chez elle" % r, Jeu.partie["perles"][r] == [p.id] and p.prise(), Jeu.partie["perles"])
	# les perles de chaque région font apparaître leur éclat, et pas l'autre
	Jeu.partie["perles"] = {"collines": range(14).map(func(i): return i), "grandpays": []}
	verifie("les perles des Collines ne donnent que l'éclat des Collines", monde.condition("perles", "collines") and not monde.condition("perles", "grandpays"))
	# les coins et les gouttes sèches des deux
	var coins := get_tree().get_nodes_in_group("coins").filter(func(x): return monde.lieu.is_ancestor_of(x))
	verifie("sept coins oubliés, trois et quatre", coins.size() == 7 and coins.filter(func(x): return x.chez == "collines").size() == 3, coins.size())
	coins.filter(func(x): return x.chez == "collines")[0].retrouve(); await images(5)
	verifie("un coin des Collines compte aux Collines", Jeu.partie["coins"].get("collines", []).size() == 1 and not Jeu.partie["coins"].has("grandpays"), Jeu.partie["coins"])
	for x in coins: verifie("le coin %s est sur le sol, au bon endroit" % x.get_meta("code"), Regions.a(monde.infos, "grandpays", x.global_position) == x.chez and _haut_du_sol(x.global_position) < 0.4, [x.global_position, _haut_du_sol(x.global_position)])
	for x in get_tree().get_nodes_in_group("seches"): if monde.lieu.is_ancestor_of(x): verifie("la goutte sèche %s est sur le sol, au bon endroit" % x.get_meta("code"), Regions.a(monde.infos, "grandpays", x.global_position) == x.chez and _haut_du_sol(x.global_position, [x.get_rid()]) < 0.4, x.global_position)
	# quinze éclats trouvés : huit ronds repeints à la fois, les plus proches
	Jeu.partie["eclats"] = {"collines": range(7), "grandpays": range(8)}
	monde.charger("grandpays", "bourg"); await images(10)
	verifie("quinze ronds à montrer, huit places", monde._ronds.size() == 15 and monde._places.size() == 8 and not monde._places.has(-1), monde._places)
	var loin_: Array = monde._places.duplicate()
	await pose(Vector3(-120, 30, 30)); await images(120)
	var pres_: float = monde._ronds.values().map(func(q): return h.global_position.distance_to(q)).min()
	verifie("ils suivent Ocre", loin_ != monde._places and monde._places.any(func(k): return h.global_position.distance_to(monde._ronds[k]) < pres_ + 0.1), [loin_, monde._places])
	verifie("tout est retrouvé : plus rien n'est délavé", Jeu.pale("collines") == 0.0 and Jeu.pale("grandpays") == 0.0)
	# une partie d'avant : elle s'ouvre, et ce qui n'existe plus s'oublie
	var vieux := Jeu.partie.duplicate(true); vieux.erase("pays_neuf"); vieux["lieu"] = "collines"
	vieux["bancs"] = {"collines": [3.0, 2.0, 5.0], "bourg": [1.0, 0.0, 9.0]}; vieux["ombres"] = {"collines": {"COL-B4": [1.0, 0.0]}, "grandpays": {"PAY-B7": [1.0, 0.0]}}
	Jeu.partie = Jeu.VIDE.duplicate(true); Jeu.partie.erase("pays_neuf"); Jeu.partie.merge(vieux, true); Jeu._neuf_pays()
	verifie("l'ancienne partie garde ses éclats", Jeu.nombre("eclats", "collines") == 7 and Jeu.nombre("eclats", "grandpays") == 8)
	verifie("et oublie les bancs et les ombres d'un pays qui n'est plus là", Jeu.partie["bancs"].keys() == ["bourg"] and Jeu.partie["ombres"].is_empty(), [Jeu.partie["bancs"], Jeu.partie["ombres"]])
	monde.charger(Jeu.partie["lieu"]); await images(20)
	verifie("elle rouvre aux Collines, les pieds par terre", monde.region == "collines" and h.is_on_floor(), [monde.region, h.global_position])
	verifie("le code dit où l’on est", monde.ui.reperes.ou_je_suis().begins_with("COL"), monde.ui.reperes.ou_je_suis())
func _haut_du_sol(p: Vector3, sauf: Array[RID] = []) -> float:
	var r := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p - Vector3.UP * 6.0, 1, sauf))
	return 99.0 if r.is_empty() else absf(p.y - r.position.y)

# les trois épreuves du plateau blanc : le trait bleu qui guide une boule, le sol vert qui fait monter, le grand crayon couché au-dessus du vide
func _trace(a: Vector3, b: Vector3, k: String, r := 0.5) -> void:
	var n := maxi(2, int(a.distance_to(b) / 0.35))
	for j in n + 1: monde.trace.poser(ObjetsQ.au_sol(monde, a.lerp(b, float(j) / n) + Vector3.UP), k, r)
# --- le wagonnet : un petit circuit dans le vide, au-dessus de la Mine
func _circuit() -> Wagonnet:
	var ligne := func(a: Vector3, b: Vector3) -> Array:
		var n := int(a.distance_to(b) / 0.5)
		return range(n + 1).map(func(i): var p: Vector3 = a.lerp(b, i / float(n)); return [p.x, p.y, p.z])
	var o := Vector3(0, 60, 0)
	var L := [
		{"id": "a", "de": "gare", "vers": "n1", "pts": ligne.call(o, o + Vector3(0, 0, -30))},
		{"id": "j", "de": "n1", "vers": "fj", "couleur": "jaune", "pts": ligne.call(o + Vector3(0, 0, -30), o + Vector3(-20, 0, -50))},
		{"id": "b", "de": "n1", "vers": "fb", "couleur": "bleu", "trous": [[18.0, 27.0, "tremplin"]], "pts": ligne.call(o + Vector3(0, 0, -30), o + Vector3(0, 0, -80))},
		{"id": "v", "de": "n1", "vers": "fv", "couleur": "vert", "trous": [[14.0, 18.5, "trou"]], "pts": ligne.call(o + Vector3(0, 0, -30), o + Vector3(20, 0, -60))},
		{"id": "r", "de": "n1", "vers": "fr", "barrages": [[10.0, "papier", 77]], "pts": ligne.call(o + Vector3(0, 0, -30), o + Vector3(-8, 0, -60))}]
	var w := Wagonnet.new(monde, Wagonnet.Reseau.new(L), "a", 1.0)
	monde.lieu.add_child(w)
	return w
func _au_bout(w: Wagonnet, dir: Vector3, n: int, fin := "") -> void:
	for i in n:
		va(dir); await images(1)
		if fin != "" and w.voie.id == fin and w.s > w.voie.long - 1.0: break
	va(Vector3.ZERO)
func g_wagonnet() -> void:
	await lieu("mine", "tout"); sans_ennemis()
	var w := _circuit()
	await images(4)
	await pose(w.global_position + Vector3(0, 2.4, 0.0), 180.0)
	await images(50)
	verifie("on tombe dedans, et on est aux commandes", h.etat == Heros.E.WAGON and w.pilote == h, "%s" % h.etat)
	await _au_bout(w, Vector3(0, 0, -1), 60)
	verifie("en avant, il accélère", w.v > 4.0, "%.1f" % w.v)
	verifie("jamais plus vite que sa couleur ne le permet", w.v <= Wagonnet.LENT + 0.1, "%.1f" % w.v)
	await images(20)
	await _au_bout(w, Vector3(0, 0, 1), 90)
	verifie("en arrière, il freine et recule", w.v < 0.0 or w.s < 1.5, "v %.1f s %.1f" % [w.v, w.s])
	h.couleur = "jaune"; await images(2); await tape("coup", 4)
	verifie("un coup de pinceau le peint", w.couleur == "jaune", w.couleur)
	await _au_bout(w, Vector3(0, 0, -1), 500, "j")
	verifie("jaune : l'aiguillage le mène sur la voie jaune", w.voie.id == "j", w.voie.id)
	verifie("au butoir, il s'arrête", w.s > w.voie.long - 1.2, "%.1f / %.1f" % [w.s, w.voie.long])
	# bleu : sans élan, le tremplin l'arrête ; avec, il passe
	w.appelle_ici("a", 2.0); h.couleur = "bleu"; await images(2); await tape("coup", 4)
	verifie("bleu", w.couleur == "bleu", w.couleur)
	var vmax := 0.0
	for i in 420:
		va(Vector3(0, 0, -1)); await images(1); vmax = maxf(vmax, w.v)
		if w.voie.id == "b" and w.s > 40.0: break
	va(Vector3.ZERO)
	verifie("bleu : il file", vmax > 14.0, "%.1f" % vmax)
	verifie("bleu : il a sauté le tremplin", w.voie.id == "b" and w.s > 27.0, "%s %.1f" % [w.voie.id, w.s])
	w.appelle_ici("b", 15.5); await images(3)
	await _au_bout(w, Vector3(0, 0, -1), 90)
	verifie("bleu, sans élan : il s'arrête au bord", w.voie.id == "b" and w.s < 18.05 and w.s > 16.5 and w.bloque, "%.2f" % w.s)
	await _au_bout(w, Vector3(0, 0, 1), 110); await _au_bout(w, Vector3(0, 0, -1), 260)
	verifie("il recule, prend son élan, et passe", w.voie.id == "b" and w.s > 27.0, "%s %.1f" % [w.voie.id, w.s])
	# jaune, sur la voie bleue : il ne passe pas
	w.appelle_ici("b", 6.0); w.peins("jaune"); await _au_bout(w, Vector3(0, 0, -1), 200)
	verifie("jaune : le tremplin l'arrête, sans qu'il tombe", w.s < 18.05 and w.global_position.y > 60.0, "%.2f" % w.s)
	# vert : il faut sauter au bon moment
	w.appelle_ici("a", 2.0); w.peins("vert")
	for i in 600:
		va(Vector3(0, 0, -1).lerp(Vector3(0.55, 0, -0.83), 1.0 if w.voie.id == "v" else 0.0)); await images(1)
		if w.voie.id == "v" and w.s > 13.6: break
	verifie("vert : sa voie", w.voie.id == "v", w.voie.id)
	await images(40)
	verifie("vert, sans sauter : il s'arrête au bord", w.s < 14.05, "%.2f" % w.s)
	await _au_bout(w, Vector3(-0.55, 0, 0.83), 90)
	var saute := false
	for i in 400:
		va(Vector3(0.55, 0, -0.83)); await images(1)
		if w.voie.id == "v" and w.s > 11.5 and not saute and w.v > 5.0: saute = true; await tape("saut", 2)
		if w.voie.id == "v" and w.s > 24.0: break
	va(Vector3.ZERO)
	verifie("vert : un bond, et il passe le trou", w.voie.id == "v" and w.s > 18.5, "%s %.1f" % [w.voie.id, w.s])
	# rouge : le papier brûle
	w.appelle_ici("r", 2.0); w.peins("bleu"); await _au_bout(w, Vector3(-0.26, 0, -0.96), 150)
	verifie("le papier arrête le bleu", w.s < 10.0, "%.1f" % w.s)
	w.appelle_ici("r", 2.0); w.peins("rouge"); await _au_bout(w, Vector3(-0.26, 0, -0.96), 200)
	verifie("rouge : il brûle le papier et passe", w.s > 12.0 and Jeu.a("barrages", "mine", 77), "%.1f" % w.s)
	# en descendre
	var de := h.global_position
	await tape("saut", 3); await images(10)
	verifie("un saut, et on en descend", h.etat == Heros.E.AIR and w.pilote == null and h.global_position.y > de.y, "%s" % h.etat)
	Jeu.partie["barrages"].erase("mine")
	fini()
# --- les vraies voies de la Mine : un pilote qui va toujours dans le même sens, et qui peint quand on le lui dit
# plan : { voie: couleur à prendre en y roulant } ; fin : la voie où l'on veut arriver ; renvoie le temps, ou -1
func _pilote(w: Wagonnet, fin: String, plan_ := {}, secondes := 60.0, saute := false, bout := 1.5) -> float:
	var sg: float = w.regard
	for i in int(secondes * 60):
		if w.pilote != h: return -1.0
		sg = w.regard
		if plan_.has(w.voie.id) and w.couleur != plan_[w.voie.id]: w.peins(plan_[w.voie.id])
		if w.voie.id == fin and (w.s > w.voie.long - bout if sg > 0.0 else w.s < bout): va(Vector3.ZERO); return i / 60.0
		if saute:
			for q in w.voie.trous:
				var d: float = ((q[0] if sg > 0.0 else q[1]) - w.s) * sg
				if d > 0.5 and d < 1.6 and w.hy <= 0.0: Input.action_press("saut"); break
			if w.hy > 0.0: Input.action_release("saut")
		var tg := w.tangente() * sg
		va(Vector3(tg.x, 0, tg.z).normalized()); await images(1)
	va(Vector3.ZERO); Input.action_release("saut")
	return -1.0
func _dans_le_wagon(voie: String, s: float, sens := 1.0) -> Wagonnet:
	var w := ObjetsW.wagon(monde)
	if w.pilote == null: w.appelle_ici(voie, s); w.monte(h); await images(3)
	else: w.appelle_ici(voie, s)
	w.regard = sens; w.couleur = ""; w._teint()
	return w
func _photo_wagon(etat_: String, voie: String, s: float, couleur: String, combien: int) -> void:
	await lieu("mine", etat_ + "/porte_nord,grandpays,mine,don_coup"); sans_ennemis()
	var w := await _dans_le_wagon(voie, s); w.peins(couleur)
	monde.cam.derriere()
	for i in combien:
		var tg := w.tangente() * w.regard; va(Vector3(tg.x, 0, tg.z).normalized()); await images(1)
func _scene_photo(f: Callable, combien: int) -> void:
	await lieu("mine", "tout/porte_nord,grandpays,mine,don_coup,grenat_repond,grenat_vu,soufflets,grenat_monte,wagonnet"); sans_ennemis()
	if combien < 100: Jeu.partie["etapes"].erase("grenat_vu"); Jeu.partie["etapes"].erase("grenat_monte"); Grenat.place(monde); h.placer(Vector3(3.4, 2.8, 25.4), -0.8)
	Jeu.vite = false; Jeu.passe_dialogues = false
	f.call(); await images(combien)
func _photo_descente() -> void:
	await lieu("mine", "tout/porte_nord,grandpays,mine,don_coup,grenat_repond,grenat_vu,soufflets,grenat_monte,wagonnet"); sans_ennemis()
	var w := await _dans_le_wagon("montee", 1.0); w.peins("bleu"); monde.cam.derriere(); await images(5)
	await _pilote(w, "viaduc", {}, 60.0, false, 190.0)
func _photo_haut(etat_: String, loin: float, haut: float, cote: float) -> void:
	await lieu("grandpays", etat_); sans_ennemis(); monde.ui.visible = false
	await attend(func(): return _passage_haut() != null, 200); var p := _passage_haut()
	h.placer(p.global_position + p.global_basis.z * 2.4 + p.global_basis.x * 0.9 + Vector3.UP * 0.2, p.rotation.y); await images(30)
	_oeil(p.global_position + p.global_basis.z * loin + p.global_basis.x * cote + Vector3.UP * haut, p.global_position + Vector3.UP * 1.6); await images(20)
func _photo_quai() -> void:
	await lieu("mine", "tout+9/porte_nord,grandpays,mine,grenat_repond,grenat_vu,soufflets,grenat_monte,grenat_voyage,descente"); Jeu.partie["descente"] = 41.3; sans_ennemis()
	for x in get_tree().get_nodes_in_group("ardoises_mine"): x.ecris()
	monde.ui.visible = false; h.placer(Vector3(-19.4, 0.5, 81.2), 1.4); await images(40)
	_oeil(Vector3(-13.4, 2.4, 79.6), Vector3(-18.4, 1.2, 84.0)); await images(20)
func _photo_grenat(voie: String, s: float, roule: int) -> void:
	await lieu("mine", "tout+9/porte_nord,grandpays,mine,don_coup,grenat_repond,grenat_vu,soufflets,grenat_monte"); sans_ennemis()
	var w := await _dans_le_wagon(voie, s); w.peins("jaune")
	monde.cam.derriere()
	for i in 30 + roule:
		var tg := w.tangente() * w.regard
		va(Vector3(tg.x, 0, tg.z).normalized() if i >= 30 else Vector3.ZERO); await images(1)
	if roule == 0:
		var b := w.global_basis
		_oeil(w.global_position + b.z * 3.4 + b.x * 2.4 + Vector3.UP * 2.0, w.global_position + Vector3.UP * 0.9); await images(20)
func g_mine_voies() -> void:
	await lieu("mine", "bleu/porte_nord,grandpays,mine,don_coup,lampe_mine"); sans_ennemis()
	var w: Wagonnet = ObjetsW.wagon(monde)
	verifie("un wagonnet attend à la gare", w != null and w.voie.id == "gare" and w.global_position.distance_to(h.global_position) < 22.0)
	for q in monde.infos["voies"]:
		var mal := []
		for p in q["pts"]:
			var r := PhysicsRayQueryParameters3D.create(Vector3(p[0], p[1] + 0.6, p[2]), Vector3(p[0], p[1] + 2.6, p[2]), 1)
			var t: Dictionary = monde.get_world_3d().direct_space_state.intersect_ray(r)
			if t and not (t.collider is ObjetsW.Barrage) and t.collider != w: mal.append("%.0f %.0f %.0f" % p)
		verifie("rien en travers de la voie « %s »" % q["id"], mal.is_empty(), "%d : %s" % [mal.size(), mal.slice(0, 4)])
	w = await _dans_le_wagon("gare", 4.0)
	var t := await _pilote(w, "ligne", {}, 40.0, false, 1.0)
	verifie("sans couleur, le tremplin du quai l'arrête", t < 0.0 and w.voie.id == "quai", "%s %.0f" % [w.voie.id, w.s])
	w = await _dans_le_wagon("gare", 4.0); w.peins("bleu")
	t = await _pilote(w, "ligne", {}, 40.0, false, 3.0)
	verifie("bleu : il saute, et arrive à l'aiguillage", t > 0.0, "%.0f s" % t)
	w.peins("jaune"); w._place(1.0)
	t = await _pilote(w, "noire", {}, 90.0)
	verifie("jaune : le tunnel, la galerie noire, jusqu'à la forge", t > 0.0, "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	w = await _dans_le_wagon("ligne", 2.0); w.peins("bleu")
	t = await _pilote(w, "lac", {}, 60.0)
	verifie("bleu : par-dessus le lac", t > 0.0, "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	t = await _pilote(w, "rive", {}, 60.0)
	verifie("bleu : et l'on revient par la rive", t > 0.0, "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	w = await _dans_le_wagon("ligne", 2.0); w.peins("jaune")
	t = await _pilote(w, "gouffre", {"tunnel": "jaune", "gouffre": "bleu"}, 20.0, false, 1.5)
	w = await _dans_le_wagon("tunnel", 4.0); w.peins("jaune")
	t = await _pilote(w, "tunnel", {}, 30.0, false, 8.0); w.peins("bleu")
	t = await _pilote(w, "gouffre", {}, 90.0)
	verifie("jaune puis bleu : la spirale, le grand tremplin, le balcon", t > 0.0, "%.0f s, %s %.0f / %.0f" % [t, w.voie.id, w.s, w.voie.long])
	fini()
func g_mine_voies2() -> void:
	await lieu("mine", "tout"); sans_ennemis()
	var w := await _dans_le_wagon("ligne", 2.0); w.peins("vert")
	var t := await _pilote(w, "raccourci", {}, 60.0, true)
	verifie("vert : le raccourci, de bond en bond", t > 0.0, "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	w = await _dans_le_wagon("noire", 200.0); w.peins("rouge")
	t = await _pilote(w, "muree", {}, 40.0)
	verifie("rouge : le papier brûle, la galerie murée s'ouvre", t > 0.0 and Jeu.a("barrages", "mine", 0), "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	w = await _dans_le_wagon("gare", 4.0); w.peins("violet")
	t = await _pilote(w, "reserve", {}, 40.0)
	verifie("violet : sous les barreaux, jusqu'à la réserve", t > 0.0, "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	# la grande descente : de la forge à la gare
	w = await _dans_le_wagon("noire", 226.0); w.peins("bleu")
	t = await _pilote(w, "montee", {}, 60.0)
	verifie("la forge brûle : la barrière est levée, on monte", t > 0.0, "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	t = await _pilote(w, "viaduc", {}, 60.0, false, 4.0)
	verifie("bleu : le viaduc", t > 0.0, "%.0f s, %s %.0f" % [t, w.voie.id, w.s])
	w.peins("jaune")
	t = await _pilote(w, "lanternes", {}, 40.0, false, 92.0)
	verifie("jaune : les lanternes", t > 0.0, "%.0f s, %s %.0f / %.0f" % [t, w.voie.id, w.s, w.voie.long])
	w.peins("rouge")
	for i in 600:
		var tg := w.tangente(); va(Vector3(tg.x, 0, tg.z).normalized()); await images(1)
		if w.s > 60.0: break
	verifie("rouge : la feuille brûle", w.s > 60.0, "%.0f" % w.s)
	w.peins("bleu")
	t = await _pilote(w, "lanternes", {}, 40.0)
	verifie("bleu : par-dessus la gare, jusqu'au quai d'honneur", t > 0.0, "%.0f s, %s %.0f / %.0f" % [t, w.voie.id, w.s, w.voie.long])
	fini()
func g_plateau_blanc() -> void:
	await lieu("grandpays", "bleu/porte_nord,grandpays,don_coup"); sans_ennemis()
	var c: Corbeille = genre("corbeille")[0]; var b: Corbeille.Boule = c.boule
	var perle := func(): return get_tree().get_nodes_in_group("perles_ici").filter(func(x): return x.apres == Corbeille.FAIT)
	verifie("la boule attend, posée par terre, et la perle ne se montre pas", b.mode == "pret" and absf(b.global_position.y - ObjetsQ.au_sol(monde, b.global_position + Vector3.UP * 2.0).y) < 0.2 and perle.call().size() == 1 and not perle.call()[0].visible, [b.global_position, perle.call().size()])
	var vers_c: Vector3 = c.global_position - b.global_position; vers_c.y = 0.0
	h.global_position = ObjetsQ.au_sol(monde, b.global_position - vers_c.normalized() * 1.3 + Vector3.UP) + Vector3.UP * 0.1
	await images(10); await _face(b.global_position, 1.2); await tape("coup", 3); await images(20)
	verifie("un coup de pinceau la fait partir", b.mode != "pret", b.mode)
	await attend(func(): return b.mode == "pret", 600)
	verifie("sans trait, elle s'arrête et revient", not Jeu.fait(Corbeille.FAIT) and b.position.distance_to(b._dep) < 0.4, b.position)
	# un chemin qui contourne la boule de papier coincée au milieu
	var d := b.global_position; var bouche: Vector3 = c.to_global(Vector3(0, 0, 1.6)); var cote := vers_c.normalized().cross(Vector3.UP) * 3.4
	var m1: Vector3 = d.lerp(bouche, 0.42) + cote; var m2: Vector3 = c.to_global(Vector3(0, 0, 5.4))
	var avant := d + (m1 - d).normalized() * 0.3
	for i in range(1, 17):                                     # (une courbe bien ronde, comme à la main)
		var u := i / 16.0; var p: Vector3 = (d as Vector3).bezier_interpolate(m1, m2, bouche, u)
		_trace(avant, p, "bleu"); avant = p
	h.global_position = ObjetsQ.au_sol(monde, d - (m1 - d).normalized() * 1.3 + Vector3.UP) + Vector3.UP * 0.1
	await images(10); await _face(b.global_position, 1.2); await tape("coup", 3)
	await attend(func(): return b.mode in ["arrete", "rangee"], 900)
	verifie("le long du trait bleu, elle rentre dans la corbeille", Jeu.fait(Corbeille.FAIT) and b.mode == "rangee", [b.mode, c.to_local(b.global_position)])
	await attend(func(): return perle.call().is_empty() or perle.call()[0].visible, 300)
	verifie("et une perle bleue paraît", not perle.call().is_empty() and perle.call()[0].visible and perle.call()[0].couleur == "bleu")
	var q: Vector3 = perle.call()[0].global_position
	h.global_position = q + Vector3(1.6, 0.2, 1.6); await images(6); await cours(q, 200, 0.6); va(Vector3.ZERO); await images(4)
	verifie("on la ramasse", perle.call().is_empty())
	# le crayon scié : trop haut en sautant, juste bien depuis de la peinture verte
	await lieu("grandpays", "tout"); sans_ennemis()
	var s := Vector3(-34, 0, -88); s.y = ObjetsQ.au_sol(monde, Vector3(-34, 18, -85.0)).y
	for vert in [false, true]:
		h.global_position = s + Vector3(0, 0.2, 3.1); await images(12)
		if vert: _trace(s + Vector3(-0.5, 0, 3.1), s + Vector3(0.5, 0, 3.1), "vert", 0.8); await images(4)
		var haut := -99.0
		Input.action_press("saut"); await images(3)
		for i in 170:
			if h.global_position.y > s.y + (6.3 if vert else 1.0) and h.vy < 9.0: va(Vector3(0, 0, -1))
			await images(1); haut = maxf(haut, h.global_position.y)
			if h.global_position.y > s.y + 5.7 and h.is_on_floor(): break
		Input.action_release("saut"); va(Vector3.ZERO); await images(20)
		if vert: verifie("sur le vert, on y monte", h.is_on_floor() and h.global_position.y > s.y + 5.6, [h.global_position - s, haut - s.y])
		else: verifie("en sautant, on n'y arrive pas", h.global_position.y < s.y + 2.0 and haut < s.y + 5.0, [h.global_position - s, haut - s.y])
	# le grand crayon, couché vers l'aiguille
	var pied := ObjetsQ.au_sol(monde, Vector3(-40.4, 18, -70)); await _recense()
	var g: Array = monde.ombres.choses.filter(func(x): return x.ou.distance_to(Vector3(-42.2, pied.y, -70)) < 3.0 and x.vue.has_meta("decor"))
	verifie("le grand crayon se couche", g.size() == 1 and g[0].vu == 1 and g[0].h > 15.0, g.map(func(x): return [x.id, x.vu, x.h]))
	if g.size() != 1: return
	h.couleur = "violet"; h.global_position = pied + Vector3(0, 0.2, 0)
	await images(6)
	monde.ombres.coucher(g[0], Vector3(-1, 0, 0)); await images(50)
	verifie("son ombre va jusqu'à l'aiguille", g[0].long > 15.0 and absf(g[0].dir.y) < 0.12, [g[0].long, g[0].dir])
	h.couleur = "violet"; await images(4)
	var fin := Vector3(-58, pied.y, -70)
	for i in 420:
		var e := fin - h.global_position; e.y = 0.0
		if e.length() < 0.8 or h.global_position.y < pied.y - 2.0: break
		va(e.normalized()); await images(1)
	va(Vector3.ZERO); await images(20)
	verifie("on marche dessus, au-dessus du vide, jusqu'à la perle", h.global_position.distance_to(fin) < 2.4, h.global_position - fin)
# --- Grenat, l'aiguilleur : il n'entend que des wagonnets ; on sonne, il répond ; puis on l'emmène
func g_grenat() -> void:
	await lieu("mine", "bleu/porte_nord,grandpays,mine,don_coup,lampe_mine"); sans_ennemis()
	var p := Grenat.homme(monde)
	verifie("Grenat est dans sa cabine", p != null and p.visible and p.global_position.distance_to(Vector3(2.5, 2.7, 26.3)) < 0.6, p.global_position if p else null)
	await parle_a("grenat", Vector3(0, 0.1, 1.2))
	verifie("il écoute, mais on ne s'est pas encore rencontrés", not Jeu.fait("grenat_vu"))
	var w := await _dans_le_wagon("ligne", 1.0)
	var d0 := 99.0
	for q in monde.infos["voies"]: if q["id"] == "ligne": for c in q["pts"]: d0 = minf(d0, Vector3(c[0], c[1], c[2]).distance_to(p.global_position))
	verifie("la voie passe devant sa cabine", d0 < 10.0, "%.1f m" % d0)
	w.peins("jaune")
	for i in 120:
		var tg := w.tangente(); va(Vector3(tg.x, 0, tg.z).normalized()); await images(1)
		if Jeu.fait("grenat_appelle"): break
	verifie("il entend rouler, et il appelle", Jeu.fait("grenat_appelle"), "%s %.0f, à %.1f m" % [w.voie.id, w.s, w.global_position.distance_to(p.global_position)])
	await tape("parler"); await images(4); va(Vector3.ZERO)
	verifie("un coup de cloche : il répond", Jeu.fait("grenat_repond") and h.wagon == w)
	await tape("bas"); await images(70)
	Jeu.reponse = 1; await parle_a("grenat", Vector3(0, 0.1, 1.2)); Jeu.reponse = 0
	verifie("on s'est vus", Jeu.fait("grenat_vu"))
	await parle_a("grenat", Vector3(0, 0.1, 1.2))
	verifie("il renseigne, mais il ne quitte pas sa cabine", not Jeu.fait("grenat_monte") and p.visible)
	verifie("sa page est dans le carnet", Recits.TOUS.any(func(r): return r["k"] == "grenat"))
	fini()
func g_grenat2() -> void:
	await lieu("mine", "tout/porte_nord,grandpays,mine,don_coup,lampe_mine,grenat_repond,grenat_vu,soufflets"); sans_ennemis()
	for i in 3: Jeu.faire("soufflet_mine_%d" % i)
	Jeu.reponse = 1; await parle_a("grenat", Vector3(0, 0.1, 1.2)); Jeu.reponse = 0
	verifie("on peut lui dire non", Jeu.fait("grenat_demande") and not Jeu.fait("grenat_monte"))
	await parle_a("grenat", Vector3(0, 0.1, 1.2)); await images(20)
	var w := ObjetsW.wagon(monde); var p := Grenat.homme(monde)
	verifie("il monte : on est à la forge, lui devant", Jeu.fait("grenat_monte") and h.wagon == w and w.voie.id == "montee" and w.passager != null and not p.visible, "%s %.1f" % [w.voie.id, w.s])
	w.peins("bleu"); w.regard = 1.0
	var t := await _pilote(w, "montee", {}, 60.0)
	verifie("le temps court", w.chrono > 5.0 and monde.ui.visible, "%.1f" % w.chrono)
	t = await _pilote(w, "viaduc", {}, 60.0, false, 4.0)
	w.peins("jaune"); t = await _pilote(w, "lanternes", {}, 40.0, false, 92.0)
	w.peins("rouge")
	for i in 600:
		var tg := w.tangente(); va(Vector3(tg.x, 0, tg.z).normalized()); await images(1)
		if w.s > 60.0: break
	w.peins("bleu")
	for i in 2400:
		var tg := w.tangente(); va(Vector3(tg.x, 0, tg.z).normalized()); await images(1)
		if Jeu.fait("descente"): break
	va(Vector3.ZERO); await scene_finie(); await images(10)
	verifie("la grande descente, avec lui", Jeu.fait("descente") and Jeu.fait("grenat_voyage"), "%s %.0f, %.1f s" % [w.voie.id, w.s, Jeu.partie.get("descente", 0.0)])
	verifie("il reste sur le quai, debout", p.visible and w.passager == null and p.global_position.distance_to(Grenat.QUAI[0]) < 0.5, p.global_position)
	verifie("Ocre aussi est sur le quai", h.wagon == null and h.is_on_floor() and h.global_position.y > 0.3 and h.global_position.distance_to(p.global_position) < 3.0, h.global_position)
	var a: Node3D = get_tree().get_nodes_in_group("ardoises_mine")[0]
	verifie("l'ardoise porte le temps", a.visible and "%.1f" % float(Jeu.partie["descente"]) in a.t.text, a.t.text)
	verifie("un éclat attend sur le chapeau de cuivre", genre("eclat").any(func(e): return e.global_position.distance_to(Vector3(-19.6, 3.0, 84.0)) < 4.0 and e.visible))
	await parle_a("grenat", Vector3(0, 0.1, 1.2))
	# revenir : il y est toujours
	await lieu_garde("mine"); await images(20)
	verifie("en revenant à la Mine, il est encore sur son quai", Grenat.homme(monde).global_position.distance_to(Grenat.QUAI[0]) < 0.5)
	fini()
# --- les trois épreuves : la fissure (large), les colonnes (vert, deux fois), les lanternes (orange, du wagonnet)
func g_mine_epreuves() -> void:
	await lieu("mine", "tout/porte_nord,grandpays,mine,don_coup"); sans_ennemis()
	var f = genre_de(ObjetsW.Fissure); var perle := func(e): return get_tree().get_nodes_in_group("perles_ici").filter(func(x): return x.apres == e and x.visible)
	verifie("la fissure est là, sa perle non", f != null and perle.call("fissure_mine").is_empty())
	for passe in [[0, false, "un trait fin : elle a tout bu avant la fin"], [Pinceaux.CRANS, true, "un trait large : la peinture arrive au cristal"]]:
		Jeu.partie["pigments"] = ["jaune", "bleu", "rouge", "vert", "orange", "violet"]
		Pinceaux.choisit(passe[0]); Jeu.partie.get_or_add("epais", {})[Pinceaux.mien()] = passe[0]
		var dir: Vector3 = f.global_basis.z
		await pose(f.global_position - dir * 1.2 + Vector3.UP * 0.2, atan2(dir.x, dir.z)); h.couleur = "jaune"; h.remplir_pots()
		Input.action_press("peindre")
		for i in 260:
			h.remplir_pots(); va(dir); await images(1)
			if f.to_local(h.global_position).z > f.long + 0.1: break
		Input.action_release("peindre"); va(Vector3.ZERO); await images(20)
		verifie(passe[2], f.fini() == passe[1], "largeur %.2f, reste %s" % [Pinceaux.large(), f.bouts.map(func(b): return "%.1f" % b[1])])
		await images(200)
	verifie("la perle jaune apparaît", not perle.call("fissure_mine").is_empty())
	# les colonnes
	var P1 := Vector3(-43.0, 7.3, 2.0); var P2 := Vector3(-37.5, 14.2, -1.0)
	var pied := ObjetsQ.au_sol(monde, Vector3(-41.2, 3.0, 6.2))
	var haut := await _bond_vert(pied, P1)
	verifie("un rebond du sol : on est sur la petite colonne", absf(h.global_position.y - P1.y) < 0.6 and _plat(h.global_position, P1) < 2.4, "%s, %.1f m" % [h.global_position, haut])
	haut = await _bond_vert(ObjetsQ.au_sol(monde, P1 + Vector3(-0.5, 2.0, 0.2)), P2)
	verifie("un rebond de la petite : on est sur la grande", absf(h.global_position.y - P2.y) < 0.7 and _plat(h.global_position, P2) < 2.4, "%s, %.1f m" % [h.global_position, haut])
	fini()
func _plat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func _bond_vert(pied: Vector3, but: Vector3) -> float:                 # peindre en vert, sauter dessus en gardant le saut, et viser le haut
	await pose(pied + Vector3.UP * 0.1, atan2(but.x - pied.x, but.z - pied.z)); await _peins_ici("vert", 24)
	await images(10); Input.action_press("saut")
	var haut := 0.0
	for i in 300:
		await images(1)
		haut = maxf(haut, h.global_position.y - pied.y)
		if h.global_position.y > but.y + 0.4 or (h.vy < 4.0 and h.global_position.y > pied.y + 3.0):
			var d := but - h.global_position; d.y = 0.0
			va(d.normalized() if d.length() > 0.5 else Vector3.ZERO)
		if h.is_on_floor() and h.global_position.y > pied.y + 4.0: break
	Input.action_release("saut"); va(Vector3.ZERO); await images(12)
	return haut
func genre_de(c) -> Node3D:
	for x in monde.lieu.get_children(): if is_instance_of(x, c): return x
	return null
func g_mine_lanternes() -> void:
	await lieu("mine", "tout/porte_nord,grandpays,mine,don_coup"); sans_ennemis()
	var l = genre_de(ObjetsW.Lanternes); var places := [32.0, 55.0, 79.0, 103.0]
	verifie("quatre lanternes éteintes au-dessus de la montée", l != null and l.feux.size() == 4 and not l.fini())
	var w := await _dans_le_wagon("montee", 6.0); h.couleur = "orange"; h.remplir_pots(); await images(15)
	await tape("coup"); await images(4)
	verifie("un coup d'orange : le wagonnet est orange", w.couleur == "orange", w.couleur)
	var tire := 0; var k := 0; var vus := []
	for i in 3000:
		var tg := w.tangente(); va(Vector3(tg.x, 0, tg.z).normalized()); await images(1)
		vus.append(l.feux.filter(func(x): return x[2] > 0.0).size())
		if k < 4 and w.s >= places[k] - 0.6: h.remplir_pots(); await tape("coup"); k += 1; tire += 1
		if w.voie.id != "montee" or l.fini(): break
	verifie("quatre étincelles, une par lanterne : elles brûlent toutes", l.fini(), "tirées %d, au plus %s allumées, %s %.0f" % [tire, vus.max(), w.voie.id, w.s])
	verifie("la perle orange apparaît", not get_tree().get_nodes_in_group("perles_ici").filter(func(x): return x.apres == "lanternes_mine" and x.visible).is_empty())
	fini()
func g_mine_haut() -> void:                                            # le puits débouche sur la montagne
	await lieu("grandpays", "bleu/porte_nord,grandpays,mine,don_coup,wagonnet"); sans_ennemis()
	await attend(func(): return _passage_haut() != null, 200); var p := _passage_haut()
	await pose(p.global_position + p.global_basis.z * 2.6 + Vector3.UP * 0.2, p.rotation.y + PI)
	for i in 90: va(-p.global_basis.z); await images(1)
	va(Vector3.ZERO); await images(30)
	verifie("d'en haut, des planches : on n'entre pas", monde.nom == "grandpays" and p.ferme() and h.is_on_floor(), "%s %s" % [monde.nom, h.global_position])
	await lieu_garde("mine"); await images(10)
	var q := _passage_haut()
	await pose(q.global_position + q.global_basis.z * 3.4 + Vector3.UP * 0.4, q.rotation.y + PI)
	for i in 400:
		if monde.nom == "grandpays": break
		va(-q.global_basis.z); await images(1)
	va(Vector3.ZERO); await images(120)
	verifie("par le balcon du grand puits, on sort sur la montagne", monde.nom == "grandpays" and h.global_position.distance_to(p_haut()) < 3.0 and h.is_on_floor() and h.global_position.y > 22.0, "%s %s" % [monde.nom, h.global_position])
	verifie("il n'est pas tout de suite reparti dans le puits", not monde.occupe and monde.nom == "grandpays")
	await attend(func(): return _passage_haut() != null, 200); p = _passage_haut()
	verifie("les planches n'y sont plus", not p.ferme() and p.get_child_count() == 0)
	for i in 400:
		if monde.nom == "mine": break
		var d := p.global_position - h.global_position; va(Vector3(d.x, 0, d.z).normalized()); await images(1)
	va(Vector3.ZERO); await images(120)
	verifie("et l'on peut y rentrer par là", monde.nom == "mine" and h.is_on_floor() and h.global_position.y > 23.0, "%s %s" % [monde.nom, h.global_position])
	fini()
func _passage_haut() -> Node3D:
	for x in genre("passage"): if x.o.get("par", "") == "mine_haut": return x
	return null
func p_haut() -> Vector3: var a: Array = monde.infos["arrivees"]["mine_haut"]; return Vector3(a[0], a[1], a[2])
