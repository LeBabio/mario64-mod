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
func etat(q: String) -> void:
	Jeu.partie = Jeu.VIDE.duplicate(true)
	var e := {"veille": ["accueil", "mission"], "gris": ["accueil", "mission", "nuit", "plume", "bourg"]}
	for x in e["veille" if q == "veille" else "gris"]: Jeu.partie["etapes"][x] = 1
	if q in ["jaune", "bleu", "tout"]: Jeu.partie["pigments"].append("jaune")
	if q in ["bleu", "tout"]:
		Jeu.partie["pigments"].append("bleu")
		Jeu.partie["etapes"]["galerie"] = 1
	if q == "tout": Jeu.partie["pigments"] = Jeu.PIGMENTS.duplicate()
func lieu(n: String, q := "gris", par := "") -> void:
	etat(q)
	monde.charger(n, par)
	await images(6)

func images(n: int) -> void:
	for i in n: await get_tree().physics_frame

func verifie(nom: String, vrai: bool, detail = "") -> void:
	if vrai: ok += 1
	else: rates += 1
	print("%s  %s  %s" % ["OK  " if vrai else "RATE", nom, detail])

func va(d: Vector3) -> void: h.entrees_test["dir"] = d
func vers(p: Vector3, force := 1.0) -> void:
	var d := p - h.global_position
	d.y = 0
	va(d.normalized() * force)
func tape(a: String, n := 3) -> void:
	Input.action_press(a)
	await images(n)
	Input.action_release(a)
func pose(p: Vector3, angle := PI) -> void:
	va(Vector3.ZERO)
	for a in ["saut", "bas", "coup", "parler"]: Input.action_release(a)
	h.placer(p, angle)
	h.vie = 6
	h.invincible = 0.0
	h.liberer()
	await images(25)
func au_sol(maxi := 240) -> void:
	for i in maxi:
		await images(1)
		if h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.CORNICHE]: return
func sans_ennemis() -> void:
	for g in ["taches"]:
		for t in get_tree().get_nodes_in_group(g): t.queue_free()

# court vers p (en 2D) ; saute quand il est à moins de "saut" mètres du bord donné
func cours(p: Vector3, maxi := 300, pres := 0.5) -> bool:
	for i in maxi:
		vers(p)
		await images(1)
		if Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < pres: return true
	return false

# un saut dirigé jusqu'à la cible : on court, on saute à la distance voulue, on corrige en l'air
func saute_vers(p: Vector3, tenir := 40) -> bool:
	vers(p)
	Input.action_press("saut")
	for i in 150:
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
	return absf(h.global_position.y - p.y) < 0.35 and Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < 1.7

# ------------------------------------------------------------------ les gestes
func g_gestes() -> void:
	await lieu("jardin", "tout")
	sans_ennemis()
	var d0 := Vector3(-6, 0.2, 3)
	await pose(d0)
	var y := h.global_position.y
	verifie("il tient debout", h.etat == Heros.E.SOL and absf(y - 0.12) < 0.1, h.global_position)
	await tape("saut", 40); await au_sol()
	verifie("saut simple", h.haut_max - y > 2.3 and h.haut_max - y < 3.0, "%.2f m" % (h.haut_max - y))
	await images(30)
	await tape("saut", 2); await au_sol()
	verifie("petit saut (bouton relâché)", h.haut_max - y < 1.7, "%.2f m" % (h.haut_max - y))
	# course puis triple saut, sur la place et l'allée du sud
	await pose(Vector3(0, 0.3, 14), PI)
	va(PAS)
	await images(45)
	verifie("vitesse de course", h.v > 9.0 and h.v < 10.5, "%.1f m/s" % h.v)
	var hauteurs := []
	for i in 3:
		var y0 := h.global_position.y
		await tape("saut", 30)
		await au_sol()
		hauteurs.append(h.haut_max - y0)
		await images(3)
	verifie("double saut", hauteurs[1] > 3.2 and hauteurs[1] < 4.4, "%.2f m" % hauteurs[1])
	verifie("triple saut", hauteurs[2] > 5.5 and hauteurs[2] < 7.0, "%.2f m" % hauteurs[2])
	# saut arrière
	await pose(d0)
	Input.action_press("bas"); await images(12)
	await tape("saut", 5); Input.action_release("bas"); await au_sol()
	verifie("saut arrière", h.haut_max - y > 4.8, "%.2f m" % (h.haut_max - y))
	# saut en longueur
	await pose(Vector3(0, 0.3, 14), PI)
	va(PAS); await images(45)
	Input.action_press("bas"); await images(3)
	var p0 := h.global_position
	await tape("saut", 5); Input.action_release("bas")
	verifie("figure longue", h.figure == "long", h.figure)
	await au_sol()
	var l := Vector2(h.global_position.x - p0.x, h.global_position.z - p0.z).length()
	verifie("saut en longueur", l > 9.5 and l < 13.0, "%.1f m" % l)
	# demi-tour sauté
	await pose(Vector3(0, 0.3, 6), PI)
	va(PAS); await images(40)
	va(-PAS); await images(4)
	verifie("dérapage", h.derape > 0.0, h.derape)
	var yc := h.global_position.y
	await tape("saut", 5)
	verifie("salto de côté", h.figure == "cote", h.figure)
	await au_sol()
	verifie("hauteur du salto de côté", h.haut_max - yc > 4.4, "%.2f m" % (h.haut_max - yc))
	# plongeon, attaque au sol
	await pose(Vector3(0, 0.3, 10), PI)
	va(PAS); await images(40)
	await tape("coup")
	verifie("plongeon", h.etat == Heros.E.PLONGEON, h.etat)
	await images(60); va(Vector3.ZERO); await images(80)
	verifie("se relève du plongeon", h.etat == Heros.E.SOL, h.etat)
	await pose(d0)
	await tape("saut", 14); await tape("bas")
	verifie("attaque au sol", h.etat == Heros.E.PILON, h.etat)
	while h.etat == Heros.E.PILON: await images(1)
	await tape("saut")
	verifie("rebond après l'attaque au sol", h.figure == "haut", h.figure)
	await au_sol()
	verifie("hauteur du rebond", h.haut_max - y > 5.0, "%.2f m" % (h.haut_max - y))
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
		verifie("cheminée : passe d'un toit à l'autre", await saute_vers(Vector3(32.2, 14.2, -9)), h.global_position)
	await cours(Vector3(32.4, 14, -9), 90, 0.2); va(Vector3.ZERO)
	await tape("saut", 20); await images(200)
	verifie("éclat de la cheminée", Jeu.a("eclats", "jardin", 1))
	# la tour, de palier en palier
	var haut := [1.2, 3.3, 5.6, 7.9, 10.2, 12.4]
	var a0 := deg_to_rad(80)
	await pose(Vector3(-29 + 9.0 * cos(a0), 0.6, -13 + 9.0 * sin(a0)), 0)
	var tous := true
	for k in 6:
		var a := deg_to_rad(80 - 58 * k)
		var r := await saute_vers(Vector3(-29 + 5.2 * cos(a), haut[k], -13 + 5.2 * sin(a)))
		if not r:
			tous = false
			print("   palier ", k, " ", h.global_position)
			break
	verifie("tour : les six paliers", tous, h.global_position)
	if tous:
		await saute_vers(Vector3(-29, 15.0, -13))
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
	await images(10)
	verifie("sort de l'eau", await saute_vers(Vector3(-9, 0.1, 20.5)) and h.etat == Heros.E.SOL, [h.global_position, h.etat])

func g_ilots() -> void:
	await lieu("jardin", "tout")
	sans_ennemis()
	var il := [Vector3(39, 0.6, 30), Vector3(49, 0.9, 39), Vector3(58.5, 1.2, 48), Vector3(69, 1.6, 56)]
	await pose(Vector3(31.5, 1.6, 24.2), atan2(39 - 31.5, 30 - 24.2))
	await cours(Vector3(35.6, 0, 27.4), 120, 0.4)
	verifie("îlots : le premier d'un saut", await saute_vers(il[0]), h.global_position)
	for k in 3:
		var a: Vector3 = il[k]; var b: Vector3 = il[k + 1]
		var d := (b - a); d.y = 0; d = d.normalized()
		var dep := a - d * 1.9
		for i in 90:
			var f := dep - h.global_position - h.velocity * 0.2; f.y = 0
			va(f.limit_length(0.5)); await images(1)
		va(Vector3.ZERO); await images(20)
		for i in 60:
			va(d); await images(1)
			if (h.global_position - a).dot(d) > 1.1: break
		Input.action_press("bas"); await images(2)
		await tape("saut", 4); Input.action_release("bas")
		for i in 100:
			var r := Vector2(b.x - h.global_position.x, b.z - h.global_position.z).length()
			vers(b, 1.0 if r > 2.5 else 0.0)
			await images(1)
			if h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
		if h.etat == Heros.E.CORNICHE: await images(12); await tape("saut"); await images(35)
		va(Vector3.ZERO); await images(50)
		verifie("îlots : saut en longueur %d" % (k + 1), h.global_position.distance_to(b) < 3.8, h.global_position)
	await cours(Vector3(69, 0, 56), 90, 0.2); va(Vector3.ZERO)
	await tape("saut", 20); await images(200)
	verifie("éclat des îlots", Jeu.a("eclats", "jardin", 3))
	# tomber dans le vide coûte une couleur, et ramène en lieu sûr
	await pose(Vector3(52, 5, 20))
	for i in 300:
		await images(1)
		if h.vie < 6: break
	verifie("chute dans le vide", h.vie == 5 and h.global_position.y > -2.0, [h.vie, h.global_position])
	# les huit gouttes vermillon
	for g in monde.lieu.get_children():
		if is_instance_valid(g) and g is Objets.Goutte and g.rare:
			h.placer(g.global_position - Vector3.UP * 0.7, 0.0); await images(4)
	verifie("huit gouttes vermillon", monde.vermillons == 8, monde.vermillons)
	await pose(Vector3(0, 0.3, 2)); await images(20)
	await saute_vers(Vector3(0, 0.12, 0)); await images(200)
	verifie("éclat des gouttes vermillon", Jeu.a("eclats", "jardin", 4))

# ------------------------------------------------------------------ ennemis, dialogues, toile, vallée
func g_monde() -> void:
	await lieu("jardin", "tout")
	var t: Node3D = get_tree().get_nodes_in_group("taches")[0]
	await pose(t.global_position + Vector3(0, 3.2, 0))
	for i in 60:
		if not is_instance_valid(t): break
		vers(t.global_position, 0.6); await images(1)
	verifie("tache écrasée d'un saut", not is_instance_valid(t) and h.vie == 6, h.vie)
	t = get_tree().get_nodes_in_group("taches")[1]
	await pose(t.global_position + Vector3(3.5, 0.6, 0), -PI / 2)
	for i in 200:
		await images(1)
		if h.vie < 6: break
	verifie("la tache attaque", h.vie == 5, h.vie)
	await images(130)
	for i in 200:
		if not is_instance_valid(t): break
		vers(t.global_position, 0.5)
		if h.global_position.distance_to(t.global_position) < 2.0 and h.coup <= 0.0: await tape("coup", 2)
		await images(1)
	verifie("tache éclatée au pinceau", not is_instance_valid(t))
	await images(60)
	verifie("elle laisse des gouttes", monde.gouttes > 0, monde.gouttes)
	sans_ennemis()
	var g: Node3D
	for x in monde.lieu.get_children(): if x is Objets.Gomme: g = x
	await pose(Vector3(g.global_position.x + 1.0, 0.6, g.global_position.z + 0.2))
	for i in 120:
		await images(1)
		if h.vie < 6: break
	verifie("la gomme écrase", h.vie == 4, h.vie)
	# posée au sol, on lui saute sur le dos puis attaque au sol
	await pose(Vector3(g.global_position.x + 3.2, 0.6, g.global_position.z))
	for i in 600:
		await images(1)
		if g.mode == "guette": break
	for i in 60:
		vers(g.global_position); await images(1)
		if g.mode == "tremble": break
	va(Vector3(1, 0, 0)); await images(17); va(Vector3.ZERO)
	for i in 100:
		await images(1)
		if g.mode == "pose": break
	await saute_vers(Vector3(g.global_position.x, g.bas_y + 1.7, g.global_position.z))
	await tape("saut", 14); await tape("bas"); await images(60)
	verifie("gomme vaincue par l'attaque au sol", not is_instance_valid(g), h.global_position)
	var nb: int = monde.lieu.get_children().filter(func(x): return x is Objets.Caisse).size()
	await pose(Vector3(12, 0.4, 3.4), 0); await tape("coup"); await images(20)
	verifie("caisse cassée", monde.lieu.get_children().filter(func(x): return x is Objets.Caisse).size() == nb - 1)

# ------------------------------------------------------------------ l'histoire, jouée du début à la fin
func scene_finie(maxi := 1500) -> void:
	for i in maxi:
		await images(1)
		if not monde.histoire.scene and not monde.occupe and not monde.ui.boite.visible and h.controle: break
	await images(4)
func parle_a(qui: String, d := Vector3(0, 0.3, 1.7)) -> void:
	var p: Node3D = monde.trouve(qui)
	if p == null: verifie("%s est là" % qui, false); return
	await pose(p.global_position + p.global_transform.basis * d, p.rotation.y + PI)
	var n: int = monde.ui.dialogues
	await tape("parler")
	await images(3)
	verifie("%s répond" % qui, monde.ui.dialogues > n, h.global_position - p.global_position)
	await scene_finie()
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
		if monde.occupe or monde.nom == but: break
	va(Vector3.ZERO)
	await images(60)
	await scene_finie()
	verifie("la toile mène à : " + but, monde.nom == but, [monde.nom, h.global_position])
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
	print("   pot jaune : ", pots["jaune"])
	for i in 12:                                # le jaune : ce qui l'entoure
		var a := TAU * i / 12
		for r in [2.5, 4.5]:
			var q: Vector3 = pots["jaune"] + Vector3(cos(a) * r, 8, sin(a) * r)
			var sol := h._rayon(q, q + Vector3.DOWN * 20)
			if r == 2.5 or i % 3 == 0: printraw(" %.1f" % sol["position"].y if not sol.is_empty() else " -")
	print("")
	await pose(Vector3(20.5, 0.6, -15.6), PI)
	verifie("première marche du pot jaune", await saute_vers(Vector3(20.5, 2.8, -20)), [h.global_position, h.etat])
	await images(20)
	await saute_vers(pots["jaune"]); await cours(pots["jaune"], 60, 0.3); va(Vector3.ZERO); await images(10)
	verifie("pot jaune", Jeu.fait("pot_jaune"))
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
	verifie("ressort devant le clocher", h.global_position.distance_to(Vector3(22, 0, -31.2)) < 3.0, h.global_position)

func g_histoire2() -> void:                    # la Lanterne, la Galerie, la Vallée, le bleu
	await lieu("clocher", "gris"); sans_ennemis()
	for x in monde.lieu.get_children(): if x is Objets.Pigment: h.placer(x.global_position - Vector3.UP * 0.6, 0.0)
	await images(10)
	verifie("le pigment jaune lance sa scène", monde.histoire.scene)
	await scene_finie()
	verifie("le jaune est revenu", Jeu.partie["pigments"] == ["jaune"] and Jeu._pal[0] == 1.0 and Jeu._pal[1] == 0.0, Jeu._pal)
	verifie("de retour au pied du clocher", monde.nom == "bourg" and h.visible and h.controle and h.etat == Heros.E.SOL, [monde.nom, h.global_position])
	verifie("la porte de la Galerie est encore fermée", not Jeu.fait("galerie"))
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
	await pose(Vector3(20, 1.0, 20)); await images(30)
	verifie("le lac est en papier", h.etat == Heros.E.SOL, [h.global_position, h.etat])
	for x in monde.lieu.get_children().filter(func(q): return q is Objets.Miroir):
		await pose(x.global_position + Vector3.UP * 0.4)
		await tape("saut", 14); await tape("bas"); await images(50)
	verifie("les trois miroirs", Jeu.nombre("miroirs", "vallee") == 3)
	for x in monde.lieu.get_children():
		if x is Objets.Pigment:
			verifie("le pigment bleu apparaît", x.actif, x.global_position)
			var sol := h._rayon(x.global_position, x.global_position + Vector3.DOWN * 5.0)
			verifie("un sol sous le pigment", not sol.is_empty())
			h.placer(x.global_position - Vector3.UP * 0.6, 0.0)
	await images(10); await scene_finie(); await images(330)
	verifie("le bleu est revenu", Jeu.pigment("bleu") and Jeu._pal[1] == 1.0 and Jeu.fait("chapitre1"), Jeu._pal)
	verifie("fin du chapitre : on joue encore", h.controle and not monde.ui.feuille.visible and monde.cam.fixe == null)
	await pose(Vector3(20, 0.5, 20)); await images(60)
	verifie("le lac se nage", h.etat == Heros.E.NAGE, [h.global_position, h.etat])
	await toile_vers("galerie")
	verifie("devant le tableau de la Vallée", h.global_position.distance_to(Vector3(-13.8, 0, -7)) < 3.0, h.global_position)

func g_clocher() -> void:                      # la montée, corniche après corniche, puis les engrenages
	await lieu("clocher", "gris"); sans_ennemis()
	var pts := []
	for c in monde.infos["chemin"]: pts.append(Vector3(c[0], c[1], c[2]))
	await pose(Vector3(0, 0.3, 2)); await cours(Vector3(pts[0].x * 0.55, 0, pts[0].z * 0.75), 100, 0.4); va(Vector3.ZERO); await images(10)
	var y0 := 0.0
	for i in pts.size():
		var p: Vector3 = pts[i]
		if p.y - y0 > 2.5:                     # le grand engrenage remplace une corniche
			var e: Node3D
			for x in monde.lieu.get_children(): if x is Objets.Engrenage and absf(x.position.y - y0 - 2.0) < 1.0: e = x
			var bord := Vector3(h.global_position.x, 0, h.global_position.z).normalized() * 2.2
			var r := await saute_vers(Vector3(bord.x, e.position.y + 0.22, bord.z))
			verifie("saute sur l'engrenage à %.0f m" % e.position.y, r, h.global_position)
			var a0 := atan2(h.global_position.x, h.global_position.z)
			await images(60)
			verifie("l'engrenage emmène Ocre", absf(angle_difference(atan2(h.global_position.x, h.global_position.z), a0)) > 0.3 and h.etat == Heros.E.SOL, h.global_position)
			for k in 900:                      # il attend d'être en face
				await images(1)
				if absf(angle_difference(atan2(h.global_position.x, h.global_position.z), atan2(p.x, p.z))) < 0.25: break
		var b := await saute_vers(p)
		if not b: b = h.etat == Heros.E.SOL and h.global_position.y > p.y - 0.3
		if not b:
			verifie("corniche %d (%.0f m)" % [i, p.y], false, [p, h.global_position, h.etat]); return
		y0 = p.y
	verifie("toutes les corniches", true, h.global_position)
	var poutre := Vector3(0, 42, 0)
	for q in [Vector3(0, 42, 6.6), Vector3(0, 42, -6.6), Vector3(6.6, 42, 0), Vector3(-6.6, 42, 0)]:
		if q.distance_to(h.global_position) < poutre.distance_to(h.global_position) or poutre.x == 0 and poutre.z == 0: poutre = q
	print("   départ ", h.global_position, " poutre ", poutre)
	verifie("sur la poutre du beffroi", await saute_vers(poutre), [h.global_position, h.etat])
	for q in [Vector3(poutre.x * 0.25, 0, poutre.z * 0.25), Vector3(1.4, 0, -1.4), Vector3(0, 0, -3.0), Vector3(0, 0, -5.4)]:
		for i in 240:
			var f: Vector3 = q - h.global_position - h.velocity * 0.15; f.y = 0
			va(f.limit_length(0.5)); await images(1)
			if f.length() < 0.35 or monde.histoire.scene: break
	va(Vector3.ZERO); await images(4)
	verifie("la Lanterne", monde.histoire.scene or Jeu.pigment("jaune"), h.global_position)
	await scene_finie()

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
	verifie("les cinq petits pantins", monde.histoire.enfants() == 5 and get_tree().get_nodes_in_group("enfants").is_empty(), monde.histoire.enfants())
	await parle_a("miel")
	verifie("Miel donne l'éclat", Jeu.fait("miel"))
	await images(10)
	for g in monde.lieu.get_children():
		if is_instance_valid(g) and g is Objets.Goutte and g.rare: h.placer(g.global_position - Vector3.UP * 0.7, 0.0); await images(4)
	verifie("huit gouttes vermillon", monde.vermillons == 8, monde.vermillons)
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
		await images(1)
		if pl.global_position.y > roue.global_position.y - 2.0 and pl.global_position.y < roue.global_position.y: break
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

# les pierres et les aiguilles de la vallée : un vrai parcours repris du mod, avec nos sauts
func g_vallee() -> void:
	await lieu("vallee", "bleu"); await images(20); sans_ennemis()
	var pts := []
	for o in monde.infos["objets"]:
		if o["genre"] == "eclat": pts.append([int(o["id"]), Vector3(o["pos"][0], o["pos"][1], o["pos"][2])])
	for p in pts:
		var sol := h._rayon(p[1], p[1] + Vector3.DOWN * 6.0)
		verifie("éclat %d de la vallée : un sol dessous" % p[0], not sol.is_empty() or monde.eau_a(p[1]) > -99.0, sol.get("position", "eau"))
	for id in [0, 1, 4]:
		for p in pts:
			if p[0] == id:
				h.placer(p[1] - Vector3.UP * 0.6, 0.0); await images(190)
		verifie("éclat %d pris" % id, Jeu.a("eclats", "vallee", id))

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
		"1":                                          # la veille, puis la Nuit Blanche
			Jeu.partie = Jeu.VIDE.duplicate(true)
			monde.charger("jardin")
			await monde.histoire.ouverture()
			for x in ["mission", "pot_rouge", "pot_jaune", "pot_bleu"]: Jeu.partie["etapes"][x] = 1
			await demo("nuit")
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
			monde.charger("galerie"); _place(Vector3(-6.0, 0.3, -7), -PI / 2, PI / 2, -0.05); await images(50)
			va(Vector3(-1, 0, 0)); await images(50); await tape("saut", 20); va(Vector3.ZERO)
			while monde.nom != "vallee" or monde.occupe: await images(1)
			await images(20); va(PAS); await images(110); va(Vector3.ZERO)
			for x in monde.lieu.get_children():
				if x is Objets.Miroir and not Jeu.a("miroirs", "vallee", x.id):
					_place(x.global_position + Vector3.UP * 0.4, PI, 0.4, -0.3); await images(40)
					await tape("saut", 14); await tape("bas"); await images(100)
			printerr("miroirs : ", Jeu.partie["miroirs"], " ", h.global_position)
			var pg: Node3D
			for x in monde.lieu.get_children(): if x is Objets.Pigment: pg = x
			_place(pg.global_position + Vector3(0, -0.8, 6.0), PI, 0.3, -0.15); await images(40)
			va(PAS * 0.6); await images(10)
			for i in 90:
				vers(pg.global_position, 0.6) if is_instance_valid(pg) else va(Vector3.ZERO)
				await images(1)
				if monde.histoire.scene: break
			va(Vector3.ZERO)
			printerr("bleu : ", monde.histoire.scene, " ", h.global_position, " ", pg.global_position if is_instance_valid(pg) else "pris")
			while monde.histoire.scene: await images(1)
			_place(Vector3(14, 3, 30), PI, 0.2, -0.3); va(PAS); await images(130); va(Vector3.ZERO)

func saute_fin(b: Vector3) -> void:
	for i in 100:
		vers(b, 1.0 if Vector2(b.x - h.global_position.x, b.z - h.global_position.z).length() > 2.5 else 0.0)
		await images(1)
		if h.etat in [Heros.E.SOL, Heros.E.CORNICHE]: break
	if h.etat == Heros.E.CORNICHE: await images(12); await tape("saut"); await images(35)
	va(Vector3.ZERO); await images(25)

# ------------------------------------------------------------------ captures
func _photo(chemin: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(chemin)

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

func captures(args: Array) -> void:
	var dossier: String = args[0]
	var vues := {
		"titre": func(): await lieu("bourg", "gris"); monde.ui.titre(); _oeil(Vector3(-6, 13, 48), Vector3(8, 14, -10)); await images(20),
		"heros": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(40); _pres(Vector3(1.3, 1.25, 1.9), 0.9); await images(3),
		"portrait": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(40); _pres(Vector3(0.75, 1.35, 1.0), 1.12); await images(3),
		"dos": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(40); _pres(Vector3(-1.5, 1.5, -1.9)); await images(3),
		"course": func(): await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 9), PI); va(PAS); await images(50); _pres(Vector3(3.0, 1.1, -1.2)); await images(1),
		"triple": func():
			await lieu("jardin", "tout"); h.placer(Vector3(0, 0.2, 9), PI); va(PAS); await images(30)
			for i in 3: await tape("saut", 22); await au_sol() if i < 2 else await images(2); await images(2 if i < 2 else 20)
			_pres(Vector3(3.4, 0.4, 0.5)); await images(1),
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
		"bourg_gris": func(): await lieu("bourg", "gris"); _oeil(Vector3(-6, 13, 48), Vector3(8, 14, -10)); await images(10),
		"bourg_jaune": func(): await lieu("bourg", "jaune"); _oeil(Vector3(-6, 13, 48), Vector3(8, 14, -10)); await images(10),
		"bourg_bleu": func(): await lieu("bourg", "bleu"); _oeil(Vector3(-6, 13, 48), Vector3(8, 14, -10)); await images(10),
		"bourg_tout": func(): await lieu("bourg", "tout"); _oeil(Vector3(-20, 16, 56), Vector3(4, 6, 0)); await images(10),
		"place": func(): await lieu("bourg", "jaune"); h.placer(Vector3(-3, 0.2, 9), PI); await images(40); _oeil(Vector3(-1.0, 2.2, 11.5), Vector3(-4.0, 1.6, 3)); await images(3),
		"rue": func(): await lieu("bourg", "bleu"); _oeil(Vector3(2, 2.6, 60), Vector3(-1, 5, 25)); await images(10),
		"t_bourg": func(): await lieu("bourg", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(-6, 15, 50), Vector3(8, 15, -10)); await images(10),
		"t_galerie": func(): await lieu("galerie", "tout"); monde.ui.visible = false; h.visible = false; monde.plume.visible = false; _oeil(Vector3(7, 5, 18), Vector3(-5, 5, -6)); await images(10),
		"port": func(): await lieu("bourg", "bleu"); _oeil(Vector3(62, 9, -30), Vector3(42, 5, -66)); await images(10),
		"port_gris": func(): await lieu("bourg", "jaune"); _oeil(Vector3(62, 9, -30), Vector3(42, 5, -66)); await images(10),
		"fige": func(): await lieu("bourg", "gris"); _oeil(Vector3(13.4, 1.7, 24), Vector3(16, 1.1, 22)); await images(10),
		"clocher": func(): await lieu("clocher", "gris"); _oeil(Vector3(5.5, 21, 6), Vector3(-2, 19, -3)); await images(10),
		"lanterne": func(): await lieu("clocher", "gris"); h.placer(Vector3(0, 42.3, 5), PI); await images(30); _oeil(Vector3(3.5, 45, 6), Vector3(0, 43, -5)); await images(3),
		"galerie": func(): await lieu("galerie", "bleu"); _oeil(Vector3(6, 6, 17), Vector3(-5, 5, -6)); await images(10),
		"vallee": func(): await lieu("vallee", "bleu"); _oeil(Vector3(26, 22, 78), Vector3(-2, 6, -10)); await images(10),
		"vallee_gris": func(): await lieu("vallee", "jaune"); _oeil(Vector3(26, 22, 78), Vector3(-2, 6, -10)); await images(10),
		"vallee_jeu": func(): await lieu("vallee", "jaune"); await images(40),
		"ennemis": func():
			await lieu("jardin", "tout"); var t = get_tree().get_nodes_in_group("taches")[1]; h.placer(t.global_position + Vector3(-5, 0.4, 1), PI / 2); await images(48)
			_oeil(t.global_position + Vector3(-1.0, 1.3, 3.6), t.global_position + Vector3(-0.6, 0.6, 0)); await images(1),
		"gomme": func(): await lieu("jardin", "tout"); h.placer(Vector3(14, 0.4, -6), 2.5); await images(30); _oeil(Vector3(13.5, 2.2, -4.0), Vector3(16.5, 3.4, -9)); await images(2),
		"dialogue": func():
			await lieu("jardin", "veille"); h.placer(Vector3(-4.6, 0.5, -22.3), PI); monde.cam.derriere(); await images(20); monde.histoire.parler("garance"); await images(90),
		"pause": func(): await lieu("bourg", "jaune"); monde.ui.ouvrir_menu(); await get_tree().process_frame,
		"eclat": func(): await lieu("jardin", "gris"); h.placer(Vector3(29, 14.3, -9), 0.6); await images(20); monde.eclat_pris(h, 1, "La cheminée aux deux murs", 0); await images(110),
		"plume": func(): await lieu("jardin", "gris"); h.placer(Vector3(0, 0.2, 3), 0.5); await images(90); _pres(Vector3(0.9, 1.7, 2.6), 1.3); await images(3),
	}
	var noms: Array = args.slice(1) if args.size() > 1 else vues.keys()
	for n in noms:
		monde.cam.fixe = null
		va(Vector3.ZERO)
		monde.ui.visible = true; h.visible = true
		await images(10)
		await vues[n].call()
		get_tree().paused = true
		await _photo("%s/%s.png" % [dossier, n])
		get_tree().paused = false
		if n == "titre": monde.ui._fermer_titre(); await images(20)
		if n == "pause": monde.ui.fermer_menu()
		if n == "dialogue": monde.ui.boite.visible = false; h.controle = true
	print("captures finies")
