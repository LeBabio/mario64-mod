class_name Histoire
extends Node
# L'histoire : qui dit quoi, à quel moment, et les scènes. (docs/histoire.md raconte le tout.)

const NOMS := {"garance": "Garance", "plume": "Plume", "mimosa": "Mimosa, boulangère", "safran": "Safran, gardien de la Galerie", "indigo": "Indigo, pêcheur",
	"pistache": "Pistache, jardinier", "carmin": "Carmin, forgeronne", "lilas": "Lilas, tailleur", "miel": "Miel", "enfant": "Un petit pantin", "roi": "Le Roi des taches", "vermeil": "Vermeil, forain", "": ""}
const TOTAL := 41                   # les éclats de tout le jeu
# la couleur de chacun : sans elle, il reste un dessin immobile
const COULEUR := {"mimosa": "jaune", "safran": "jaune", "miel": "jaune", "indigo": "bleu", "pistache": "vert", "carmin": "rouge", "vermeil": "rouge", "lilas": "violet"}
const MANQUE := {"jaune": "le jaune", "bleu": "le bleu", "vert": "le vert", "rouge": "le rouge", "violet": "le violet"}
const TEINTES := {"jaune": Color("f4b81f"), "bleu": Color("2f7fd0"), "vert": Color("5fa53c"), "rouge": Color("e2492f"), "violet": Color("8a63d2")}

var monde
var h: Heros
var scene := false                 # une scène est en cours : le joueur regarde

func _ready() -> void:
	h = monde.heros

func dit(pages: Array) -> void: await monde.ui.dialogue(pages)

# ------------------------------------------------------------------ parler à quelqu'un
func parler(qui: String) -> void:
	Jeu.son("parle")
	if COULEUR.has(qui) and not Jeu.pigment(COULEUR[qui]):
		var n: String = NOMS[qui].split(",")[0]
		var p := {"mimosa": "Mimosa ! La boulangère ! Elle a encore son plateau à la main...", "safran": "C'est Safran, le gardien de la Galerie. Il a la clé à la ceinture, le pauvre.",
			"indigo": "Indigo pêchait. Son fil s'est arrêté en l'air.", "pistache": "Pistache parlait à ses fleurs. Elles non plus ne répondent pas.",
			"carmin": "Même Carmin ! Elle qui n'a jamais tenu en place...", "lilas": "Lilas comptait ses points. Il s'est arrêté à douze.", "miel": "Le petit Miel... Il jouait à cache-cache avec ses amis."}
		await dit([["plume", p.get(qui, "Il ne bouge plus...")], ["plume", "%s n'est plus qu'un croquis. Il lui manque %s." % [n, MANQUE[COULEUR[qui]]]]])
		return
	match qui:
		"garance": await _garance()
		"safran":
			if not Jeu.fait("galerie"):
				await dit([["safran", "Oh ! La lumière ! J'étais en train de fermer la Galerie, et puis... tout blanc."], ["safran", "Maître Garance est venue, cette nuit-là. Elle regardait ses tableaux un par un. Elle avait l'air triste."],
					["safran", "Tu veux entrer ? Bien sûr, petit. Chaque tableau est un pays. On saute dedans, c'est tout !"], ["plume", "Il a tourné la clé ! La Galerie est ouverte !"]])
				Jeu.faire("galerie")
				Jeu.son("porte")
				monde.recharger()
			elif not Jeu.pigment("bleu"): await dit([["safran", "La Vallée du Miroir, c'est le premier cadre à gauche. Son lac était le plus bleu du monde."], ["safran", "Si le bleu s'est caché quelque part, c'est là-bas."]])
			elif not Jeu.pigment("vert"): await dit([["safran", "J'entends la fontaine d'ici ! Tu l'as fait, petit."], ["safran", "Les autres cadres sont encore voilés, mais les voiles s'usent. Chaque éclat que tu rapportes tire un peu dessus. À huit, le tableau d'à côté s'ouvrira."]])
			elif not Jeu.pigment("rouge"): await dit([["safran", "Le tableau du fond sent la fumée, tu ne trouves pas ? Avec quatorze éclats, son voile ne tiendra plus."], ["safran", "Repasse dans les tableaux que tu connais déjà. Avec du vert, on n'y marche plus de la même façon."]])
			elif Jeu.fait("blanc_bourg") and not Jeu.fait("bourg_sauve"): await dit([["safran", "J'ai fermé les volets de la Galerie. Il ne prendra pas les tableaux. Va, petit, brûle-moi ce papier !"]])
			else: await dit([["safran", "Il ne reste qu'un voile, le violet. Celui-là ne s'use pas. On dirait qu'on le tient, de l'autre côté."]])
		"mimosa":
			if not Jeu.fait("mimosa"):
				Jeu.faire("mimosa")
				await dit([["mimosa", "Mes brioches ! Elles sont dorées ! ...Attends. Elles étaient au four depuis combien de temps ?"], ["mimosa", "Tiens, Ocre, prends des forces. Et regarde bien en l'air : ça brille, au-dessus de la maison au store vert."]])
				h.remplir()
				Objets.jeter_gouttes(monde, h.global_position + Vector3.UP * 1.6, 5)
			else:
				await dit([["mimosa", "Tout ce que ta palette ne peut plus porter va dans ton bocal. Et ce qu'il y a dans ton bocal, moi, ça m'intéresse !" if not Jeu.fait("boutique") else "Alors, qu'est-ce qui te ferait plaisir ?"]])
				Jeu.faire("boutique")
				if not Jeu.vite: monde.ui.ouvrir_boutique()
		"miel": await _miel()
		"roi": await _roi()
		"pistache": await _pistache()
		"carmin": await _carmin()
		"vermeil": await _vermeil()
		"indigo":
			await dit([["indigo", "Ça mord ! Ah non... c'est juste que l'eau est revenue. C'est encore mieux."], ["indigo", "Tu sais nager ? Tout au fond du lac, là où c'est le plus sombre, j'ai vu quelque chose briller. Mon fil est trop court."], ["indigo", "Et le moulin tourne ! Ses planches montent jusqu'au balcon du meunier."]])
		_: await dit([["plume", "..."]])

func _garance() -> void:
	var n := pots()
	if not Jeu.fait("mission"):
		await dit([["garance", "Ah, Ocre ! Tu tombes bien. Regarde : demain, je termine le dernier tableau."], ["garance", "Le plus beau de tous. Celui qui montrera le monde entier, d'un seul coup d'oeil."],
			["garance", "Mais j'ai laissé traîner mes pots de couleur, comme d'habitude. Tu veux bien me les rapporter ?"],
			["garance", "Le rouge est en haut de l'escalier de pierre. Le jaune est sur une colonne de pierre, au nord-est. Et le bleu... je crois que je l'ai laissé tomber dans l'étang."]])
		Jeu.faire("mission")
		monde.poser_genre("pot")
		Jeu.message.emit("Trois pots de couleur à trouver", 3.0)
	elif n < 3: await dit([["garance", ["Pas encore de pot ? Prends ton temps. Un bon peintre se promène beaucoup.", "Un sur trois ! Cours, accroupis-toi, saute : on va plus loin comme ça.", "Plus qu'un ! Celui de l'étang est au fond : il faut plonger."][n]]])
	else: await nuit()

func pots() -> int:
	var n := 0
	for k in ["rouge", "jaune", "bleu"]: if Jeu.fait("pot_" + k): n += 1
	return n

func pot(k: String) -> void:
	Jeu.faire("pot_" + k)
	Jeu.son("vermillon", 0.9 + 0.1 * pots())
	Jeu.message.emit(["", "Le pot de %s !   1 / 3" % k, "Le pot de %s !   2 / 3" % k, "Le pot de %s !   Rapporte-les à Garance" % k][pots()], 3.0)

# les façades de la place : une par une, elles retrouvent une couleur
func facades() -> int: return range(7).filter(func(i): return Jeu.partie["maisons"].has(str(i))).size()
func maison_repeinte() -> void:
	var n := facades()
	if monde.nom == "bourg" and not Jeu.a("eclats", "bourg", 0): Jeu.message.emit("Maisons de la place repeintes : %d / 7" % n, 2.5)

func enfants() -> int:
	var n := 0
	for i in 5: if Jeu.fait("enfant_%d" % i): n += 1
	return n
func enfant(i: int) -> void:
	Jeu.faire("enfant_%d" % i)
	Jeu.son("vermillon", 1.0 + 0.08 * enfants())
	Jeu.message.emit("Trouvé !   %d / 5" % enfants(), 2.0)
	if enfants() == 5: await dit([["enfant", "Ouf, c'est toi ! On croyait que c'était la nuit pour toujours. On retourne voir Miel !"]])
func _miel() -> void:
	var n := enfants()
	if n < 5: await dit([["miel", "Quatre-vingt-dix-huit, quatre-vingt-dix-neuf, cent ! J'arrive !"], ["miel", "...Ils se cachent trop bien. Ou alors ils ont peur. Tu m'aides ? Ils sont cinq."],
		["miel", ("J'en ai compté %d de revenus. " % n if n else "") + "Il y en a un qui aime les hauteurs, un qui adore le lac, et un qui se met toujours derrière la Galerie."]])
	else:
		await dit([["miel", "Ils sont tous là ! Tiens, on avait trouvé ça en jouant. Ça brille, mais toi, tu en as plus besoin que nous."]])
		Jeu.faire("miel")

# l'objectif en cours, pour le menu pause
func objectif() -> String:
	if not Jeu.fait("mission"): return "Aller voir Garance, devant son chevalet"
	if not Jeu.fait("nuit"): return "Rapporter les trois pots de couleur à Garance (%d / 3)" % pots()
	if not Jeu.fait("bourg"): return "Sauter dans la toile du bourg"
	if not Jeu.pigment("jaune"): return "Rallumer la Lanterne, tout en haut du clocher"
	if not Jeu.fait("galerie"): return "Parler à Safran, devant la Galerie"
	if not Jeu.pigment("bleu"): return "Retrouver le bleu dans la Vallée du Miroir (miroirs : %d / 3)" % Jeu.nombre("miroirs", "vallee")
	if not Jeu.pigment("vert"):
		if Jeu.total_eclats() < 8: return "Trouver des éclats pour dévoiler le tableau du vert (%d / 8)" % Jeu.total_eclats()
		if not Jeu.fait("collines"): return "Sauter dans le tableau du vert, à la Galerie"
		return "Trouver qui a pris le vert, au nord des Collines" if not Jeu.fait("roi") else "Ramasser le pigment vert, dans la clairière du Roi"
	if not Jeu.pigment("rouge"):
		if Jeu.total_eclats() < 14: return "Trouver des éclats pour dévoiler le tableau du rouge (%d / 14)" % Jeu.total_eclats()
		if not Jeu.fait("mine"): return "Sauter dans le tableau du rouge, à la Galerie"
		return "Remettre en marche les soufflets de la forge (%d / 3)" % soufflets() if not Jeu.fait("soufflets") else "Ramasser le pigment rouge, devant la forge"
	if not Jeu.fait("blanc_bourg"): return "Rentrer à Bourg-Palette"
	if not Jeu.fait("bourg_sauve"): return "Brûler les murs de papier du bourg (%d / 5)" % papiers()
	if not Jeu.fait("fete"): return "Prendre la montgolfière, à l'entrée du bourg"
	if not Jeu.fait("chapitre3"): return "Allumer les trois lampions de la Fête (%d / 3)" % lampions()
	return "Chapitre 3 terminé. Éclats retrouvés : %d / %d" % [Jeu.total_eclats(), TOTAL]

# ce que Plume conseille quand on l'appelle sans avoir personne devant soi
func conseil() -> void:
	if not Jeu.fait("plume"):
		if not Jeu.fait("mission"): Jeu.message.emit("Garance t'attend devant son chevalet, au nord", 3.0)
		else: Jeu.message.emit("Pots de couleur : %d / 3" % pots(), 2.0)
		return
	var s := ""
	if monde.nom == "jardin" and not Jeu.fait("bourg"): s = "Le chevalet ! La toile du bourg est encore bonne. Cours et saute dedans, tête la première !"
	elif not Jeu.pigment("jaune"):
		s = "La Lanterne est tout en haut du clocher, au nord-est de la place. On entre par la porte du bas."
		if monde.nom == "clocher": s = "Monte de corniche en corniche. Quand il n'y en a plus, prends le grand engrenage : il tourne, il t'emmènera de l'autre côté."
	elif not Jeu.fait("galerie"): s = "Safran, le gardien, est devant la Galerie. C'est la grande maison au dôme bleu, au nord de la place. Va lui parler !"
	elif not Jeu.pigment("bleu"):
		s = "La Vallée du Miroir : c'est un tableau de la Galerie. Le bleu y est, je le sens dans mes plis."
		if monde.nom == "vallee":
			s = ["Il faut réveiller trois miroirs. Une attaque au sol sur chacun : saute, puis accroupis-toi en l'air. Il y en a un dans le grand arbre du bois.",
				"Encore deux miroirs ! Regarde du côté du belvédère, à l'ouest.", "Un dernier miroir ! L'observatoire en a un sur son toit.", "Le pigment est là ! Je le vois briller devant l'observatoire !"][mini(3, Jeu.nombre("miroirs", "vallee"))]
	elif not Jeu.pigment("vert"): s = _conseil_vert()
	else: s = _conseil_rouge()
	await dit([["plume", s]])

# ------------------------------------------------------------------ les scènes
func _debut() -> void:
	scene = true
	h.controle = false
	monde.ui.cinema(true)
func _fin() -> void:
	if _vol: _vol.kill()
	monde.cam.fixe = null
	monde.plume.but = null
	h.modele.geste = ""
	monde.ui.cinema(false)
	scene = false
	h.controle = true
func attend(s: float) -> void: await get_tree().create_timer(0.05 if Jeu.vite else s).timeout
func vue(de: Vector3, vers: Vector3) -> Transform3D: return Transform3D(Basis.looking_at(vers - de), de)
var _vol: Tween
func plan(de: Vector3, vers: Vector3) -> void:
	if _vol: _vol.kill()
	monde.cam.fixe = vue(de, vers)
func vol(a: Transform3D, b: Transform3D, d: float) -> void:
	if _vol: _vol.kill()
	monde.cam.fixe = a
	_vol = create_tween()
	_vol.tween_method(func(k: float): monde.cam.fixe = a.interpolate_with(b, k), 0.0, 1.0, 0.05 if Jeu.vite else d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func ouverture() -> void:
	_debut()
	Jeu.musique("jardin")
	await monde.ui.cartes(["Il y a longtemps, Maître Garance a peint une toile si grande qu'on pouvait marcher dedans.",
		"Elle y a peint un bourg, un lac, des collines, et des pantins de bois pour y vivre.", "Et pour ne pas être seule, elle avait un apprenti : toi, Ocre."])
	vol(vue(Vector3(34, 20, 34), Vector3(0, 2, 0)), vue(Vector3(9, 5, -8), Vector3(-4, 2, -24)), 7.0)
	await monde.ui.rideau(0.0, 1.0)
	Jeu.message.emit("Le Jardin de l'Atelier", 3.5)
	await attend(6.4)
	var g: Node3D = monde.trouve("garance")
	if g:
		var p := g.global_position
		vol(vue(p + Vector3(3.4, 1.9, 4.6), p + Vector3(-0.7, 1.3, 0)), vue(p + Vector3(1.9, 1.6, 3.4), p + Vector3(-0.3, 1.3, 0)), 5.0)
	await attend(1.2)
	await dit([["garance", "Un peu plus de blanc, là... Non. Oh, c'est raté. On recommence."], ["garance", "Ocre ? Tu es réveillé ? Viens donc me voir !"]])
	Jeu.faire("accueil")
	_fin()
	monde.cam.derriere()

func nuit() -> void:
	_debut()
	await dit([["garance", "Rouge, jaune, bleu... Avec ces trois-là, on peut tout faire. Merci, Ocre."], ["garance", "Il ne manque plus rien. Alors pourquoi est-ce que je n'arrive pas à finir ?"], ["garance", "File te coucher. Demain, tu verras le plus beau tableau du monde. Je te le promets."]])
	await monde.ui.rideau(1.0, 0.9)
	Jeu.musique("nuit")
	monde.heure("nuit")
	var g: Node3D = monde.trouve("garance")
	var c := Vector3(-6.5, 2.2, -26.5)
	h.placer(Vector3(3.0, 0.3, 3.0), 0.6)
	h.modele.geste = "dort"
	if g: g.tourne = PI + 0.25
	plan(Vector3(-1.5, 2.4, -19.5), c)
	await monde.ui.rideau(0.0, 1.2)
	vol(monde.cam.fixe, vue(Vector3(-3.6, 2.1, -22.4), c), 9.0)
	await attend(1.0)
	await dit([["garance", "Trop sombre. J'efface."], ["garance", "Trop clair. J'efface."], ["garance", "...J'efface. J'efface. J'efface..."]])
	# le Blanc déborde
	Jeu.couper_musique(0.6)
	Jeu.son("vent")
	monde.cam.secoue(0.6)
	await attend(0.8)
	if g: g.surprise()
	vol(vue(Vector3(-3.6, 2.1, -22.4), c), vue(Vector3(16, 12, 14), Vector3(-4, 1, -14)), 3.2)
	await attend(1.0)
	Jeu.partie["etapes"]["nuit"] = 1
	Jeu.onde(c, [0.0, 0.0, 0.0, 0.0, 0.0], 5.0)
	monde.jour_doux(4.0)
	Jeu.son("eclat", 0.5)
	await attend(4.6)
	await monde.ui.blanc(1.0, 1.4)
	Jeu.sauver()
	monde.charger("jardin")
	h.placer(Vector3(3.0, 0.3, 3.0), 0.6)
	h.modele.geste = "dort"
	await monde.ui.cartes(["Au matin, il n'y avait plus une seule couleur."])
	Jeu.musique("gris")
	plan(Vector3(5.4, 2.0, 6.4), Vector3(3.0, 0.4, 3.0))
	vol(monde.cam.fixe, vue(Vector3(6.6, 3.4, 9.5), Vector3(1.0, 1.2, 0)), 7.0)
	await monde.ui.blanc(0.0, 2.0)
	await attend(1.2)
	h.modele.geste = "surpris"
	await attend(1.8)
	Jeu.faire("plume")
	monde.plume.visible = true
	monde.plume.saute_a(Vector3(-5, 9, -18))
	monde.plume.but = Vector3(4.4, 1.75, 4.4)
	await attend(1.8)
	h.modele.geste = ""
	plan(Vector3(5.8, 1.9, 1.7), Vector3(3.6, 1.3, 3.6))
	await dit([["plume", "Aïe ! Oh ! Tu bouges ! Tu as des couleurs ! Ne bouge pas. Enfin, si, bouge, c'est bien."], ["plume", "Moi, c'est Plume. Je suis un coin du dernier tableau. Quand tout s'est effacé, je me suis déchiré, et je me suis plié en oiseau. C'est ce qui m'est venu."],
		["plume", "Garance n'est plus là. Le Blanc a coulé de sa toile et il a tout recouvert : le jardin, le bourg, tout."], ["plume", "Mais les couleurs ne sont pas mortes. Elles se sont cassées en éclats et cachées un peu partout. Toi, tu as encore ton pinceau..."],
		["plume", "Sur le chevalet, il reste la toile du bourg. Saute dedans ! C'est comme ça qu'on voyage, ici."]])
	_fin()
	monde.cam.derriere()
	Jeu.message.emit("%s sans personne devant toi : demander à Plume" % Jeu.touche("parler"), 4.0)

# la première visite d'un lieu
func a_une_arrivee(n: String) -> bool: return Jeu.fait("nuit") and (n in ["bourg", "collines", "mine", "fete"] and not Jeu.fait(n) or n == "bourg" and Jeu.pigment("rouge") and not Jeu.fait("blanc_bourg"))
func arrivee(n: String) -> void: await call("retour_du_blanc" if Jeu.fait(n) else "arrivee_" + n)

func arrivee_bourg() -> void:
	_debut()
	Jeu.faire("bourg")
	vol(vue(Vector3(1.5, 4.0, 63), Vector3(0, 4.5, 30)), vue(Vector3(-13, 11, 52), Vector3(9, 9, -6)), 8.0)
	monde.plume.saute_a(Vector3(3, 6, 56))
	monde.plume.but = Vector3(-10.4, 10.7, 47.2)
	await attend(1.6)
	await dit([["plume", "Bourg-Palette... D'habitude, on entend le marché depuis la porte."], ["plume", "Regarde, là-bas, le clocher ! La Lanterne, tout en haut, c'est la première couleur que Garance a posée : le jaune."],
		["plume", "Si on la rallume, il y aura de la lumière. Et avec de la lumière, on y verra plus clair ! Enfin, tu m'as compris."],
		["plume", "Et ton pinceau, il lui reste de l'ocre ! Garde « %s » appuyé en marchant, et tu peindras le chemin. Devant une maison, tu la repeindras tout entière !" % Jeu.touche("peindre")],
		["plume", "Mais fais attention : la peinture de ta palette, c'est aussi ce qui te tient debout. Les gouttes la remplissent."]])
	_fin()
	monde.cam.derriere()

# un pigment retrouvé : la couleur revient dans le monde entier
func pigment(k: String, p: Vector3) -> void:
	_debut()
	Jeu.couper_musique(0.3)
	h.figer()
	h.remplir()
	monde.cam.lacet = h.cap
	monde.cam.tangage = -0.1
	Jeu.son("pigment")
	monde.ui.banniere("Le pigment %s" % k, TEINTES[k])
	Jeu.partie["pigments"].append(k)
	Jeu.sauver()
	Jeu.onde(p)
	for i in 3: Formes.particules(monde.lieu, p, TEINTES[k], 30, 6.0 + 2.0 * i)
	await attend(3.6)
	h.liberer()
	await call("_apres_" + k)
	h.couleur = k
	await dit([["plume", {"jaune": "Et il y a du jaune sur ta palette ! C'est de la lumière : les taches n'y voient plus rien, dessus. Essaie d'en peindre un cercle autour de toi !",
		"bleu": "Et tu as du bleu sur ta palette ! Ça glisse comme de l'eau : peins devant toi en courant, et tu iras bien plus vite.",
		"vert": "Et du vert sur ta palette ! Ça pousse : peins un tapis de feuilles, saute dessus, et il te renvoie en l'air. Une attaque au sol, et c'est encore plus haut. Et sur une treille nue... du lierre !",
		"rouge": "Et du rouge sur ta palette ! Ça brûle le papier et ça allume les braséros. Au-dessus, l'air chaud monte : saute, garde le saut appuyé, et je t'emmène !"}.get(k, "Une nouvelle couleur sur ta palette !")]])
	_fin()
	monde.cam.derriere()
	Jeu.musique(monde.air())

func _apres_jaune() -> void:
	await monde.ui.rideau(1.0, 0.8)
	Jeu.partie["pigments"].erase("jaune")           # (on montre le bourg juste avant)
	monde.charger("bourg", "clocher")
	Jeu.partie["pigments"].append("jaune")
	monde.plume.visible = false
	h.visible = false
	vol(vue(Vector3(-26, 26, 56), Vector3(8, 8, -10)), vue(Vector3(-13, 12, 44), Vector3(9, 7, -8)), 9.0)
	await monde.ui.rideau(0.0, 0.8)
	await attend(0.6)
	Jeu.son("eclat")
	var l: Array = monde.infos["clocher"]
	Jeu.onde(Vector3(l[0], l[1], l[2]), Jeu.palette(), 5.5)
	monde.jour_doux(4.0)
	await attend(6.5)
	await monde.ui.rideau(1.0, 0.7)
	monde.charger("bourg", "clocher")
	h.visible = true
	h.controle = false
	monde.plume.visible = true
	monde.plume.saute_a(h.global_position + Vector3(2, 3, 2))
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	Jeu.musique("bourg")
	await monde.ui.rideau(0.0, 0.7)
	await dit([["plume", "Tu entends ? Les volets ! Les gens ! Tous ceux qui ont du jaune se réveillent !"], ["plume", "Le gardien de la Galerie doit être debout, lui aussi. Les tableaux de Garance sont chez lui. Allons lui parler !"]])

func _apres_bleu() -> void:
	var c := Vector3(0, 0, 0)
	vol(vue(Vector3(30, 26, 82), c + Vector3(0, 4, 10)), vue(Vector3(20, 9, 52), c + Vector3(0, 5, 0)), 7.0)
	h.controle = false
	await attend(1.0)
	monde.eaux_vraies()
	Jeu.son("plouf", 0.6)
	await attend(5.0)
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	await dit([["plume", "De l'eau ! De la vraie ! Et le ciel, tu as vu le ciel ?"], ["plume", "Le lac n'est plus du papier : on peut plonger. Le clocher à l'envers doit être ouvert, maintenant."],
		["plume", "Et au bourg, la fontaine, le moulin... Tout ce qui est bleu a dû se remettre en route."]])
	Jeu.faire("chapitre1")
	await monde.ui.cartes(["Fin du premier chapitre", "Il manque encore le vert, le rouge et le violet. Et quelque part, dans tout ce blanc, il manque Garance."], true)

# ------------------------------------------------------------------ chapitre 2 : le vert
func arrivee_collines() -> void:
	_debut()
	Jeu.faire("collines")
	var a := h.global_position
	vol(vue(a + Vector3(-3, 6, 7), a + Vector3(0, 3, -30)), vue(Vector3(24, 24, 60), Vector3(0, 10, -10)), 8.0)
	await attend(2.0)
	await dit([["plume", "Les Collines ! Le plus vert de tous les tableaux. Enfin... d'habitude."], ["plume", "Tu vois cet arbre ? Garance l'a peint pour ses dix ans. Il n'a jamais arrêté de grandir."],
		["plume", "Et là-bas, au nord... des traces d'encre. De grosses traces. Quelqu'un est passé par ici avant nous."]])
	_fin()
	monde.cam.derriere()

func _conseil_vert() -> String:
	if Jeu.total_eclats() < 8: return "Le tableau d'à côté est voilé, mais le voile s'use : il s'envolera avec huit éclats. On en a %d. Il en reste au jardin, au bourg et dans la Vallée !" % Jeu.total_eclats()
	if monde.nom != "collines": return "Dans la Galerie, un voile s'est envolé ! C'est le tableau des Collines. Sautons dedans !"
	return "Les traces d'encre vont vers le nord, derrière le grand chêne. Prends du jaune sur ton pinceau, on ne sait jamais." if not Jeu.fait("roi") else "Le Roi a rendu le vert ! Il brille au milieu de la clairière."

func roi_defi(r: Node3D) -> void:
	_debut()
	var p := r.global_position
	var d := (h.global_position - p).normalized()
	plan(p + d * 9.0 + Vector3(2.5, 2.2, 0), p + Vector3(0, 1.8, 0))
	if not Jeu.fait("roi_vu"):
		await dit([["roi", "MMMH. Qui marche sur mon herbe ?"], ["roi", "Un pinceau. Un PINCEAU ! C'est avec ça qu'elle m'a barré. Deux traits, et hop, à la corbeille !"],
			["roi", "Moi, le tout premier chien qu'elle ait dessiné ! Bon, d'accord, j'ai cinq pattes et pas de museau. Et alors ?"], ["roi", "Le vert est à moi. Je l'ai avalé. Viens le chercher !"],
			["plume", "Il est énorme ! Et il ne sent pas les coups... Mais les taches n'aiment pas la lumière. Peins du jaune par terre, et fais-le retomber dessus !"]])
		Jeu.faire("roi_vu")
	else: await dit([["roi", "Encore toi ? MMMH !"]])
	_fin()
	if Jeu.couleurs_a_soi().has("jaune"): h.couleur = "jaune"
	h.remplir()
	r.commence()

func roi_battu(r: Node3D) -> void:
	_debut()
	Jeu.couper_musique(0.5)
	await attend(1.2)
	var p := r.global_position
	h.placer(p + Vector3(0, 0.3, 4.2), PI)
	plan(p + Vector3(4.4, 2.2, 5.6), p + Vector3(0, 1.2, 1.2))
	await dit([["roi", "Ouille. Ouille ouille. Je vois des soleils partout."], ["roi", "Tu ne m'effaces pas ? ...Elle, elle m'aurait effacé."],
		["plume", "Personne ne va t'effacer. Regarde-moi : je suis un bout de tableau déchiré, et je vole très bien."],
		["roi", "Hmm. Je l'aime bien, ce petit pli. Tiens, reprends ton vert. Il me donnait mal au ventre."], ["roi", "Et si tu la retrouves, dis-lui que son premier chien garde ses collines."]])
	h.modele.geste = "salue"
	await attend(0.8)
	_fin()
	monde.cam.derriere()
	Jeu.musique(monde.air())

func _roi() -> void:
	if not Jeu.pigment("vert"): await dit([["roi", "Prends-le, ton vert ! Il est derrière moi, il brille, on ne voit que lui."]])
	elif not Jeu.a("eclats", "collines", 5): await dit([["roi", "Tu vois la pierre haute, à l'est de chez moi ? Un tapis de feuilles ne suffit pas."], ["roi", "Il faut tomber dessus de tout son poids. Moi, je sais faire ça très bien."]])
	else: await dit([["roi", "MMMH. Belle journée. Tu sais que l'herbe, c'est meilleur dehors que dedans ?"]])

func _pistache() -> void:
	if not Jeu.fait("pistache"):
		await dit([["pistache", "Mes fleurs ! Elles me répondent ! Bon, elles disent surtout qu'elles ont soif."], ["pistache", "Tu as retrouvé le vert ? Alors réveille le gros bourgeon, sur la butte derrière chez moi. Il saute jusqu'à mon verger."],
			["pistache", "Oui, mon verger flotte. Garance avait oublié de dessiner la colline en dessous. On s'y fait."]])
		Jeu.faire("pistache")
	elif not Jeu.a("eclats", "collines", 4): await dit([["pistache", "De bourgeon en bourgeon, tu arriveras à l'île du haut. Garde bien le saut appuyé !"]])
	else: await dit([["pistache", "Les pommes du verger volant sont les plus légères du monde. Forcément."]])

func _apres_vert() -> void:
	vol(vue(Vector3(20, 18, -24), Vector3(0, 6, -50)), vue(Vector3(34, 40, 70), Vector3(0, 8, 0)), 8.0)
	h.controle = false
	await attend(6.5)
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	await dit([["plume", "Ça sent l'herbe ! Tu sens ? Moi non, je n'ai pas de nez. Mais ça se voit !"], ["plume", "Pistache doit être réveillé. Sa ferme est ici, au sud-est."],
		["roi", "Dis, petit pli... Pourquoi elle efface tout ce qu'elle rate ?"], ["plume", "...Je ne sais pas. Elle ne m'a jamais raconté."]])
	Jeu.faire("chapitre2")
	await monde.ui.cartes(["Fin du deuxième chapitre", "Le vert est revenu. Mais loin d'ici, sous la terre, quelque chose gronde et fume."], true)

# ------------------------------------------------------------------ chapitre 3 : le rouge
func _compte(debut: String, n: int) -> int: return range(n).filter(func(i): return Jeu.fait("%s_%d" % [debut, i])).size()
func soufflets() -> int: return _compte("soufflet_mine", 3)
func papiers() -> int: return _compte("papier_bourg", 5)
func lampions() -> int: return _compte("brasero_fete", 3)

func _conseil_rouge() -> String:
	if not Jeu.pigment("rouge"):
		if Jeu.total_eclats() < 14: return "Le tableau du rouge s'ouvrira avec quatorze éclats. On en a %d. Maintenant qu'on a du vert, cherche les treilles nues et les bourgeons, même au jardin et au bourg !" % Jeu.total_eclats()
		if monde.nom != "mine": return "Encore un voile envolé, à la Galerie ! Celui-là est tout chaud. Allons voir."
		if Jeu.fait("soufflets"): return "La forge ronfle ! Le pigment brille juste devant."
		for x in [[0, "Il y a un soufflet au-dessus d'une treille, dans la grande salle, à l'ouest. Du vert, et tu grimpes !"], [1, "Un soufflet dort au milieu du lac de cristal, à l'ouest. On peut nager jusqu'à son rocher."],
			[2, "Un soufflet est perché sur une colonne, dans le puits, à l'est. Peins du vert au pied, et rebondis en gardant le saut appuyé."]]:
			if not Jeu.fait("soufflet_mine_%d" % x[0]): return x[1]
	if not Jeu.fait("blanc_bourg"): return "Carmin doit être réveillée ! Rentrons au bourg, je veux voir sa tête."
	if not Jeu.fait("bourg_sauve"): return "Il reste %d murs de papier, du côté du couchant. Le rouge les brûle. Approche, et peins !" % (5 - papiers())
	if not Jeu.fait("fete"): return "La montgolfière est près de l'arcade, à l'entrée du bourg. En route pour la Fête !"
	if not Jeu.fait("chapitre3"): return "Trois lampions à allumer : deux près de l'entrée, et un devant le chapiteau. Du rouge, et hop !"
	return "Le rouge ouvre des chemins partout : un braséro au jardin, un près du lac de la Vallée, un mur de papier dans les Collines... Il nous reste des éclats à trouver !"

func _vol_puis_ocre(a: Transform3D, b: Transform3D, d: float) -> void:
	vol(a, b, d)
	await attend(d - 1.0)
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))

func arrivee_mine() -> void:
	_debut()
	Jeu.faire("mine")
	vol(vue(Vector3(5, 4.5, 63), Vector3(0, 3, 40)), vue(Vector3(9, 10, 20), Vector3(-2, 1, -8)), 8.0)
	await attend(1.6)
	await dit([["plume", "La Mine de Cristal. D'habitude, on entend le marteau de Carmin jusqu'ici."], ["plume", "La forge est au fond. C'est là que Garance faisait cuire son rouge."],
		["plume", "Elle est froide... Il lui faut de l'air. Trois soufflets, je crois : un en haut d'une treille, un sur l'eau, un dans le grand puits. Saute dessus de tout ton poids !"]])
	_fin()
	monde.cam.derriere()

func soufflet() -> void:
	var n := soufflets()
	Jeu.message.emit("Un soufflet reprend !   %d / 3" % n, 2.5)
	if n < 3 or Jeu.fait("soufflets"): return
	_debut()
	await attend(1.2)
	vol(vue(Vector3(9, 9, -36), Vector3(0, 7, -53)), vue(Vector3(4.5, 6.4, -42), Vector3(0, 6.5, -53)), 5.0)
	await attend(1.4)
	Jeu.faire("soufflets")
	Jeu.son("feu", 0.6)
	monde.cam.secoue(0.4)
	monde.jour_doux(2.0)
	Formes.particules(monde.lieu, Vector3(0, 6.5, -50), Color("ff9a3c"), 40, 9.0, 0.2)
	await attend(1.6)
	await dit([["plume", "La forge se rallume ! Et regarde ce qui sort du four !"]])
	_fin()
	monde.cam.derriere()

func _apres_rouge() -> void:
	h.controle = false
	await _vol_puis_ocre(vue(Vector3(12, 12, -34), Vector3(0, 7, -54)), vue(Vector3(8, 9, 30), Vector3(0, 4, -10)), 7.0)
	await dit([["plume", "Tout ce rouge ! J'ai chaud aux plis. Pas trop près du four, hein, je suis en papier."], ["plume", "Carmin doit être debout, maintenant. Et si Carmin est debout, il y aura une fête. Elle ne sait rien faire doucement !"],
		["plume", "Rentrons au bourg !"]])

# le Blanc revient : la moitié du bourg s'efface (aucun éclat n'est perdu)
const BLANC := [3.0, 9.0, 15.0, 22.0, 30.0]
func poser_blanc() -> void:
	Jeu._g("blanc", Vector4(-1, 0, BLANC[mini(4, papiers())], 1) if monde.nom == "bourg" and Jeu.fait("blanc_bourg") and not Jeu.fait("bourg_sauve") else Vector4.ZERO)

func retour_du_blanc() -> void:
	_debut()
	monde.plume.saute_a(h.global_position + Vector3(2, 3, 2))
	vol(vue(Vector3(3, 8, 24), Vector3(-1, 3, 0)), vue(Vector3(1.5, 4.4, 15), Vector3(-2, 3, -2)), 9.0)
	await attend(1.6)
	await dit([["carmin", "Plus haut, la guirlande ! PLUS HAUT ! Ah, Ocre ! C'est toi qui m'as réveillée ? Je te dois une fière chandelle !"], ["mimosa", "On prépare la Fête Foraine. Trois cents brioches ! Ou quatre cents, j'ai perdu le compte."],
		["carmin", "La montgolfière est cousue. Il ne lui manque que du feu, et on s'envole tous !"]])
	Jeu.couper_musique(0.8)
	Jeu.son("vent")
	vol(vue(Vector3(20, 15, 26), Vector3(-14, 2, 0)), vue(Vector3(24, 21, 30), Vector3(-14, 0, 0)), 6.0)
	monde.cam.secoue(0.5)
	await attend(1.0)
	create_tween().tween_method(func(k): Jeu._g("blanc", Vector4(-1, 0, k, 1)), 72.0, BLANC[0], 0.05 if Jeu.vite else 3.4).set_trans(Tween.TRANS_SINE)
	await attend(3.8)
	await dit([["mimosa", "Le ciel... Il est tout blanc, du côté du lac !"]])
	await monde.ui.blanc(1.0, 0.9)
	Jeu.faire("blanc_bourg")
	monde.charger("bourg", "galerie")
	h.controle = false
	var p := h.global_position
	plan(p + Vector3(2.6, 1.9, 3.8), p + Vector3(0.2, 1.2, 0))
	Jeu.musique("gris")
	await monde.ui.blanc(0.0, 1.4)
	await dit([["plume", "Il est revenu. Le Blanc est revenu ! La moitié du bourg..."], ["plume", "Attends. Les maisons que tu as repeintes, elles tiennent bon ! Il ne peut pas effacer ce que TU as peint."],
		["plume", "Et ces grands murs, là-bas, c'est du papier. Moi, je sais ce qui fait peur au papier. Il y en a cinq : prends ton rouge !"]])
	_fin()
	h.couleur = "rouge"
	h.remplir()
	monde.cam.derriere()

func papier_brule() -> void:
	if monde.nom != "bourg" or Jeu.fait("bourg_sauve"): return
	var n := papiers()
	Jeu.message.emit("Un mur de papier en moins !   %d / 5" % n, 2.5)
	var fin: float = BLANC[n] if n < 5 else 75.0
	create_tween().tween_method(func(k): Jeu._g("blanc", Vector4(-1, 0, k, 1)), BLANC[n - 1], fin, 0.05 if Jeu.vite else (1.6 if n < 5 else 3.5))
	if n < 5: return
	_debut()
	Jeu.son("pigment")
	vol(vue(Vector3(20, 15, 26), Vector3(-14, 2, 0)), vue(Vector3(24, 21, 30), Vector3(-14, 0, 0)), 6.0)
	await attend(3.8)
	Jeu.faire("bourg_sauve")
	await monde.ui.rideau(1.0, 0.6)
	monde.recharger()
	h.controle = false
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	Jeu.musique("bourg")
	await monde.ui.rideau(0.0, 0.6)
	await dit([["carmin", "Il a reculé ! Tu l'as fait reculer ! Ha !"], ["carmin", "La montgolfière est sauvée. J'y vais la première, je chauffe les manèges. Rejoins-moi : elle est près de l'arcade, à l'entrée du bourg !"],
		["plume", "Tu sais ce que je me demande ? Il est arrivé juste quand tout le monde riait. Comme s'il avait peur que ce soit réussi."]])
	_fin()
	monde.cam.derriere()

# en montgolfière
func envol(b, vers: String) -> void:
	if scene or monde.occupe: return
	_debut()
	h.visible = false
	monde.plume.visible = false
	var p: Vector3 = b.global_position
	Jeu.son("feu")
	vol(vue(p + Vector3(7, 3, 11), p + Vector3(0, 4, 0)), vue(p + Vector3(9, 8, 14), p + Vector3(0, 17, 0)), 3.6)
	b.create_tween().tween_property(b.corps, "position:y", 16.0, 0.05 if Jeu.vite else 3.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await attend(3.0)
	scene = false
	monde.ui.cinema(false)
	await monde.aller(vers)
	if not scene: _fin()

func arrivee_fete() -> void:
	_debut()
	Jeu.faire("fete")
	vol(vue(Vector3(6, 5, 58), Vector3(-6, 7, 20)), vue(Vector3(22, 24, 44), Vector3(-8, 6, -6)), 9.0)
	await attend(2.0)
	await dit([["plume", "La Fête Foraine ! Elle flotte au-dessus des nuages. Garance disait que c'était plus joyeux comme ça."], ["carmin", "Te voilà ! Les manèges tournent, la roue aussi. Mais les trois lampions refusent de s'allumer, et sans lampions, pas de feu d'artifice !"],
		["plume", "Trois lampions, un peu de rouge... On devrait s'en sortir."]])
	_fin()
	monde.cam.derriere()

func brasero_allume() -> void:
	if monde.nom != "fete" or Jeu.fait("chapitre3"): return
	var n := lampions()
	if n < 3:
		if n > 0: Jeu.message.emit("Lampions allumés : %d / 3" % n, 2.5)
		return
	await feu_artifice()

func feu_artifice() -> void:
	_debut()
	await attend(1.0)
	await monde.ui.rideau(1.0, 0.6)
	Jeu.couper_musique(0.5)
	monde.heure("nuit")
	var o := h.global_position
	h.placer(Vector3(0, 0.6, 24), PI)
	monde.plume.saute_a(Vector3(1.4, 2.2, 24))
	vol(vue(Vector3(3, 2.2, 33), Vector3(-3, 15, -10)), vue(Vector3(1, 2.8, 36), Vector3(0, 19, -10)), 12.0)
	await monde.ui.rideau(0.0, 0.8)
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for i in 12:
		var p := Vector3(g.randf_range(-24, 24), g.randf_range(18, 31), g.randf_range(-34, -12))
		var c: Color = [Color("ff6a4a"), Color("ffd24a"), Color("5ab0ff"), Color("8ae06a"), Color("ff8ac0")][i % 5]
		Formes.fusee(monde.lieu, p, c)
		Jeu.son("fusee", g.randf_range(0.85, 1.15))
		await attend(0.55 if i < 8 else 0.3)
	await attend(1.0)
	await dit([["carmin", "Voilà ! ÇA, c'est du rouge !"], ["plume", "Ocre... Tu as vu ? Quand la dernière fusée a éclaté, là-haut. Derrière le ciel."], ["plume", "Une ombre. Comme quelqu'un qui regarde, de l'autre côté d'une toile."]])
	Jeu.faire("chapitre3")
	await monde.ui.cartes(["Fin du troisième chapitre", "Le rouge est revenu, et la fête avec lui. Mais derrière le ciel, quelqu'un a soupiré."], true)
	monde.heure("jour")
	h.placer(o, h.cap)
	Jeu.musique(monde.air())
	_fin()
	monde.cam.derriere()

func _carmin() -> void:
	if monde.nom != "fete": await dit([["carmin", "Regarde-moi ce papier, partout ! Donne-moi un briquet et je... Ah, tu as mieux. Vas-y, brûle-moi ça !"]])
	elif not Jeu.fait("chapitre3"): await dit([["carmin", "Trois lampions : deux par ici, un devant le chapiteau. Un coup de rouge dans chacun, et tu vas voir ce que tu vas voir."]])
	elif not Jeu.a("eclats", "fete", 4): await dit([["carmin", "Tu vois le braséro, au bout du chemin de l'est ? On s'y élance, et on plane de ballon en ballon. Moi, je suis trop lourde."]])
	else: await dit([["carmin", "Une fête réussie, c'est une fête où il reste des miettes. Regarde : il y en a partout !"]])

func _vermeil() -> void:
	var d: Array = get_tree().get_nodes_in_group("defi").filter(func(x): return not x.is_queued_for_deletion())
	if Jeu.fait("defi_ballons") or d.is_empty(): await dit([["vermeil", "Dix sur dix ! Tu m'as ruiné en ballons, toi. Bravo !"]]); return
	if d[0].reste > 0.0: await dit([["vermeil", "Ne me regarde pas, regarde les ballons !"]]); return
	await dit([["vermeil", "Approchez, approchez ! Dix ballons, quarante secondes ! Le pinceau, la tête, tout est permis !"], ["vermeil", "Prêt ? ...Partez !"]])
	d[0].commence()
