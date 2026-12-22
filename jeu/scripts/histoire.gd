class_name Histoire
extends Node
# L'histoire : qui dit quoi, à quel moment, et les scènes. (docs/histoire.md raconte le tout.)

const NOMS := {"garance": "Garance", "plume": "Plume", "mimosa": "Mimosa, boulangère", "safran": "Safran, gardien de la Galerie", "indigo": "Indigo, pêcheur",
	"pistache": "Pistache, jardinier", "carmin": "Carmin, forgeronne", "lilas": "Lilas, tailleur", "miel": "Miel", "enfant": "Un petit pantin", "": ""}
# la couleur de chacun : sans elle, il reste un dessin immobile
const COULEUR := {"mimosa": "jaune", "safran": "jaune", "miel": "jaune", "indigo": "bleu", "pistache": "vert", "carmin": "rouge", "lilas": "violet"}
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
			else: await dit([["safran", "J'entends la fontaine d'ici ! Tu l'as fait, petit."], ["safran", "Les autres cadres sont encore voilés. Il leur faut des couleurs que personne n'a revues..."]])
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
	return "Chapitre 1 terminé. Éclats retrouvés : %d / 15" % Jeu.total_eclats()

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
	else: s = "On a retrouvé le jaune et le bleu ! Pour les autres couleurs, il faudra attendre que les cadres se dévoilent. En attendant, il reste sûrement des éclats..."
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
		"bleu": "Et tu as du bleu sur ta palette ! Ça glisse comme de l'eau : peins devant toi en courant, et tu iras bien plus vite."}.get(k, "Une nouvelle couleur sur ta palette !")]])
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
