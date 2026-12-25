class_name Histoire
extends Node
# L'histoire : qui dit quoi, à quel moment, et les scènes. (docs/histoire.md raconte le tout.)

const NOMS := {"sienne": "Sienne, cartographe", "garance": "Garance", "plume": "Plume", "mimosa": "Mimosa, boulangère", "safran": "Safran, gardien de la Galerie", "indigo": "Indigo, pêcheur",
	"cobalt": "Cobalt, astronome de jour", "mouchette": "Mouchette, éteignoir", "remige": "Rémige", "grenat": "Grenat, aiguilleur", "pistache": "Pistache, jardinier", "carmin": "Carmin, forgeronne", "lilas": "Lilas, tailleur", "miel": "Miel", "enfant": "Un petit pantin", "grain": "Grain", "bulle": "Bulle", "ficelle": "Ficelle", "noyau": "Noyau", "mousse": "Mousse", "roi": "Le Roi des taches", "vermeil": "Vermeil, forain", "petite": "Une petite fille", "fusain": "Fusain", "basile": "Basile, facteur", "ambre": "Ambre, allumeuse de lanternes", "azur": "Azur, mousse", "olive": "Olive", "cerise": "Cerise, fleuriste", "prune": "Prune, musicienne", "muscade": "Muscade, boulangère", "bistre": "Bistre, horloger", "cannelle": "Cannelle, lavandière", "noisette": "Noisette", "aube": "Aube", "brune": "Brune", "outremer": "Outremer", "marine": "Marine", "voix": "Une voix", "": "", "pate": "Pâté", "mie": "Mie, une gomme", "copeau": "Copeau, taille-crayon", "pique": "Pique, une punaise", "huitplis": "Huit-Plis", "doute": "Un tout petit doute", "ombre": "L'ombre de Lilas", "tampon": "Le Grand Buvard"}
const TOTAL := 116                  # les éclats de tout le jeu
const PERLES := 231                 # et les perles
# la couleur de chacun : sans elle, il reste un dessin immobile
const COULEUR := {"sienne": "jaune", "mimosa": "jaune", "safran": "jaune", "miel": "jaune", "indigo": "bleu", "pistache": "vert", "carmin": "rouge", "vermeil": "rouge", "lilas": "violet", "basile": "jaune", "ambre": "jaune", "azur": "bleu", "cobalt": "bleu", "olive": "vert", "cerise": "rouge", "prune": "violet"}
const MANQUE := {"jaune": "le jaune", "bleu": "le bleu", "vert": "le vert", "rouge": "le rouge", "violet": "le violet"}
const PLURIEL := {"jaune": "jaunes", "bleu": "bleues", "rouge": "rouges", "vert": "vertes", "orange": "orange", "violet": "violettes"}
const TEINTES := {"jaune": Color("f4b81f"), "bleu": Color("2f7fd0"), "vert": Color("5fa53c"), "rouge": Color("e2492f"), "violet": Color("8a63d2"), "orange": Color("f08a2c")}

var monde
var h: Heros
var scene := false                 # une scène est en cours : le joueur regarde

func _ready() -> void:
	h = monde.heros

func dit(pages: Array) -> void: await monde.ui.dialogue(pages)

func croquis(i: int) -> void:                         # un croquis perdu : on le regarde un instant
	var c: Array = ObjetsB.CROQUIS[i]
	monde.ui.montre_croquis(i)
	if Jeu.fait("plume"): await dit([["plume", c[1]]])
	if ObjetsB.croquis_trouves() % 4 == 0:                # quatre croquis : un cran de plus à chaque pot
		monde.heros.remplir_pots()
		Jeu.compte_change.emit()
		Jeu.son("eclat", 1.2)
		Jeu.message.emit("%d croquis : Garance y montre comment tenir un pinceau. Ton trait s'élargit !" % ObjetsB.croquis_trouves(), 3.5)

# ------------------------------------------------------------------ parler à quelqu'un
func parler(qui: String) -> void:
	Jeu.son("parle")
	if COULEUR.has(qui) and not Jeu.pigment(COULEUR[qui]):
		var n: String = NOMS[qui].split(",")[0]
		var p := {"mimosa": "Mimosa ! La boulangère ! Elle a encore son plateau à la main...", "safran": "C'est Safran, le gardien de la Galerie. Il a la clé à la ceinture, le pauvre.",
			"indigo": "Indigo pêchait. Son fil s'est arrêté en l'air.", "pistache": "Pistache parlait à ses fleurs. Elles non plus ne répondent pas.",
			"carmin": "Même Carmin ! Elle qui n'a jamais tenu en place...", "lilas": "Lilas comptait ses points. Il s'est arrêté à douze.", "miel": "Le petit Miel... Il jouait à cache-cache avec ses amis.", "basile": "Basile, le facteur. Sa sacoche est ouverte. Et vide.",
			"ambre": "Ambre allait allumer les lanternes. Elle a encore le bras levé.", "azur": "Azur balayait le quai. Un mousse sans mer, c'est triste.", "olive": "C'est Olive. D'habitude, elle a toujours des oiseaux autour d'elle.",
			"cerise": "Cerise, la fleuriste. Même son panier est tout gris.", "prune": "Prune et son accordéon. Tu entends ? Non. Justement."}
		await dit([["plume", p.get(qui, "Il ne bouge plus...")], ["plume", "%s n'est plus qu'un croquis. Il lui manque %s." % [n, MANQUE[COULEUR[qui]]]]])
		return
	var rale: String = monde.ombres.rale(qui) if monde.ombres else ""      # (couché dans son ombre : il râle d'abord)
	if rale != "": await dit([[qui, rale]])
	if await Recits.parle(qui, self): return
	if Habitants.QUETES.has(qui): await Habitants.parler(qui, self); return
	if Habitants.FICHES.get(qui, {}).has("cherche"): await _sepien(qui); return
	match qui:
		"garance": await _garance()
		"safran":
			if Jeu.fait("galerie") and not Jeu.geste("loupe"): await _loupe(); return
			if Lecon.en_cours():
				await dit([["safran", "Psst ! Petit ! Je n'ouvre pas ! Il y a des taches plein la place, et j'ai des tableaux, moi, là-dedans."], ["safran", "Débarrasse-moi de ça, et la porte est à toi."]])
				return
			if not Jeu.fait("galerie"):
				await dit([["safran", "Oh ! La lumière ! J'étais en train de fermer la Galerie, et puis... tout blanc."], ["safran", "Maître Garance est venue, cette nuit-là. Elle regardait ses tableaux un par un. Elle avait l'air triste."],
					["safran", "Tu veux entrer ? Bien sûr, petit. Chaque tableau est un pays. On saute dedans, c'est tout !"], ["plume", "Il a tourné la clé ! La Galerie est ouverte !"]])
				Jeu.faire("galerie")
				Jeu.son("porte")
				monde.recharger()
				await _loupe()
			elif GrandPortrait.attend() and monde.nom == "bourg" and get_tree().get_first_node_in_group("portrait"): await get_tree().get_first_node_in_group("portrait").appelle()
			elif not Jeu.pigment("bleu"): await dit([["safran", "La Vallée du Miroir, c'est le premier cadre à gauche. Son lac était le plus bleu du monde."], ["safran", "Si le bleu s'est caché quelque part, c'est là-bas."]])
			elif not deux_couleurs(): await dit([["safran", "J'entends la fontaine d'ici ! Tu l'as fait, petit."], ["safran", "Les autres cadres sont voilés. Mais trouve leurs pays à pied, par la porte du nord, et les voiles tomberont tout seuls." if not Jeu.fait("collines") and not Jeu.fait("mine")
				else "Un voile est tombé, cette nuit ! Tu es passé là-bas, pas vrai ? Maintenant, tu peux y aller d'un saut."], ["safran", "Et repasse dans les tableaux que tu connais déjà. Avec une couleur de plus, on n'y marche plus de la même façon."]])
			elif Jeu.fait("blanc_bourg") and not Jeu.fait("bourg_sauve"): await dit([["safran", "J'ai fermé les volets de la Galerie. Il ne prendra pas les tableaux. Va, petit, brûle-moi ce papier !"]])
			elif await monde.finale.safran(): return
			elif Jeu.fait("chapitre5"): await dit([["safran", "Une toile s'est accrochée toute seule, cette nuit. Une ville couleur de pain d'épices. Mon grand-père avait raison !"], ["safran", "Et la tour... elle penche, non ? J'ai essayé de redresser le cadre. Le cadre était droit."]])
			elif Jeu.fait("gratter"): await dit([["safran", "Sépia... Mais oui ! Mon grand-père en parlait. Une ville couleur de pain d'épices, avec des rues en pente."], ["safran", "Et puis un matin, plus rien. Je croyais qu'il l'avait inventée."]])
			elif Jeu.fait("chapitre4") and not Galerie.peinte(): await dit([["safran", "Elle se cache dans SES tableaux ? Alors elle est chez moi, en somme. Et je ne lui ai même pas fait payer l'entrée."],
				["safran", "Tu as vu ma Galerie ? Les dorures, le dôme, les murs, les rideaux... Il ne manque plus que le rond du milieu. Il est resté tout blanc."],
				["safran", "Garance n'a jamais voulu le peindre. « Celui-là, Safran, il n'est pas pour moi. » Je lui demandais pour qui, et elle riait."]])
			elif Jeu.fait("chapitre4") and not Jeu.fait("livre"): await dit([["safran", "Trente ans que je balaie autour de ce rond. Et il y avait un pupitre dessous !"], ["safran", "C'est l'écriture de Garance, mais toute petite, toute penchée. Le livre est resté ouvert. Je crois qu'il attend quelqu'un."]])
			elif Jeu.fait("chapitre4"): await dit([["safran", "Elle se cache dans SES tableaux ? Alors elle est chez moi, en somme. Et je ne lui ai même pas fait payer l'entrée."]])
			elif Jeu.pigment("violet"): await dit([["safran", "On passe derrière, c'est ça ? Trente ans que je garde ces tableaux, et je n'ai jamais pensé à regarder au dos."]])
			elif Jeu.fait("chapitre3") and Jeu.total_eclats() >= 24: await dit([["safran", "Le voile violet est tombé tout seul, cette nuit. Le tableau est vide... On dirait qu'on voit l'envers."]])
			elif Jeu.fait("chapitre3"): await dit([["safran", "Le dernier voile, le violet... On dirait que quelqu'un le tient, de l'autre côté. À vingt-quatre éclats, tu tireras plus fort que lui."]])
			else: await dit([["safran", "Il ne reste qu'un voile, le violet. Celui-là ne s'use pas. On dirait qu'on le tient, de l'autre côté."]])
		"mimosa":
			if not Jeu.fait("mimosa"):
				Jeu.faire("mimosa")
				await dit([["mimosa", "Mes brioches ! Elles sont dorées ! ...Attends. Elles étaient au four depuis combien de temps ?"], ["mimosa", "Tiens, Ocre, prends des forces. Et regarde bien en l'air : ça brille, au-dessus de la maison au store vert."]])
				h.remplir()
				Objets.jeter_gouttes(monde, h.global_position + Vector3.UP * 1.6, 5)
			else:
				if not Jeu.fait("boutique"): await _les_perles()
				elif Jeu.fait("couleur_dite") and Jeu.partie["pigments"].size() > int(Jeu.partie["choix"].get("mimosa", 1)):
					var neuves: String = Jeu.partie["pigments"][-1]
					await dit([["mimosa", "Tiens, tu as %s, maintenant ! Alors les perles %s se montrent, elles aussi." % [Jeu.bouche(neuves), PLURIEL[neuves]]], ["mimosa", "Il doit y en avoir là où tu es déjà passé. Ton carnet compte ce qui reste, lieu par lieu."]])
				else: await dit([["mimosa", "Alors, qu'est-ce qui te ferait plaisir ?"]])
				Jeu.faire("couleur_dite")
				Jeu.partie["choix"]["mimosa"] = Jeu.partie["pigments"].size()
				if Jeu.fait("boutique") and Jeu.fait("don_loupe") and not Jeu.fait("vu_cuisine") and not Jeu.fait("mimosa_cave"):
					Jeu.faire("mimosa_cave")
					await dit([["mimosa", "Au fait ! À la cave, sous la trappe de la boulangerie, il y a une toile que Garance m'a donnée. Contre une tarte aux fraises."], ["mimosa", "Elle est toute blanche. Je n'ai jamais osé lui dire que je ne voyais rien dessus !"]])
				Jeu.faire("boutique")
				if not Jeu.vite: monde.ui.ouvrir_boutique()
		"miel": await _miel()
		"roi": await _roi()
		"tampon": await _tampon()
		"pistache": await _pistache()
		"carmin": await _carmin()
		"vermeil": await _vermeil()
		"lilas": await _lilas()
		"indigo":
			await dit([["indigo", "Ça mord ! Ah non... c'est juste que l'eau est revenue. C'est encore mieux."], ["indigo", "Tu sais nager ? Tout au fond du lac, là où c'est le plus sombre, j'ai vu quelque chose briller. Mon fil est trop court."], ["indigo", "Et le moulin tourne ! Ses planches montent jusqu'au balcon du meunier."]])
		_: await dit([["plume", "..."]])

func _garance() -> void:
	if Jeu.fait("chapitre6"): await monde.finale.garance_chez_elle(); return
	var n := pots()
	if not Jeu.fait("mission"):
		await dit([["garance", "Te voilà ! Regarde-moi ce tableau, Ocre. Demain, il sera fini. Le monde entier, d'un seul coup d'oeil !", "emerveille"],
			["garance", "Mais j'ai encore semé mes pots de couleur. Rapporte-les-moi, tu veux ? Et ce soir, tu peindras avec mes couleurs à moi.", "content"],
			["garance", "Le jaune est au milieu de la place. Le rouge, en haut de l'escalier de pierre. Et le bleu... je crois bien qu'il est tombé dans l'étang.", "curieux"]])
		Jeu.faire("mission")
		monde.poser_genre("pot")
		Jeu.message.emit("Trois pots de couleur à trouver", 3.0)
	elif n < 3:
		var ou := {"jaune": "Le jaune est au milieu de la place, sur les pierres blanches. Tu es passé devant !", "rouge": "Le rouge est tout en haut de l'escalier de pierre, là-bas.", "bleu": "Le bleu est au fond de l'étang : il faut plonger."}
		var reste := ["jaune", "rouge", "bleu"].filter(func(k): return not Jeu.fait("pot_" + k))
		await dit([["garance", ["Pas encore de pot ? Prends ton temps. Un bon peintre se promène beaucoup.", "Un sur trois ! Tu as essayé, déjà ? Peins ce que tu veux. C'est mon jardin, il en a vu d'autres.", "Plus qu'un !"][n]], ["garance", ou[reste[0]]]])
	elif not Jeu.fait("palette_pretee"): await _palette_pretee()
	else:
		var k := Veille.reveilles()
		if Jeu.fait("vu_silhouette") and not Jeu.fait("silhouette_dite"):
			Jeu.faire("silhouette_dite")
			await dit([["garance", "Quelqu'un ? Tout noir ? Où ça ?", "surpris"], ["garance", "... Non. Il n'y a que nous deux, ici. Tu as dû voir une ombre.", "triste"]])
		await dit([["garance", ["Mes croquis s'ennuient, tout gris. Approche-toi d'eux, et peins. La couleur que tu veux : ils ne sont pas difficiles.", "Il en reste %d qui dorment encore. Mais rien ne presse." % (6 - k), "Ils courent partout ! Je ne m'entends plus peindre. C'est merveilleux."][0 if k == 0 else 1 if k < 6 else 2], "content"]])
		if await monde.ui.choix("garance", "Tu as sommeil ? La nuit attendra que tu me dises oui.", ["Encore un peu !", "Oui. Bonne nuit, Garance."]) == 1: await nuit()
		else: await dit([["garance", "Alors file ! Et mets-en partout.", "content"]])

func _palette_pretee() -> void:                          # les trois pots sont là : elle lui prête toute sa palette, pour un soir
	_debut()
	var avant_: Transform3D = monde.cam.oeil.global_transform
	var p: Node3D = null
	for x in monde.lieu.get_children(): if x is Veille.Palette: p = x
	await dit([["garance", "Rouge, jaune, bleu ! Avec ces trois-là, on peut tout faire.", "content"], ["garance", "Une promesse est une promesse. Tiens : ma palette. La grande.", "emerveille"]])
	if p:
		vol(vue(p.global_position + Vector3(-4.6, 3.4, 5.6), p.global_position), vue(p.global_position + Vector3(-1.6, 3.0, 5.2), p.global_position), 4.0)
		await attend(0.7)
		Jeu.faire("palette_pretee")
		p.pose()
	else: Jeu.faire("palette_pretee")
	monde.teinter_gouttes()
	h.remplir_pots(); Jeu.compte_change.emit()
	await attend(1.6)
	await dit([["garance", "Toutes mes couleurs, rien que pour toi. Marche dans une flaque, et tes bocaux se remplissent.", "content"]])
	vol(monde.cam.fixe if monde.cam.fixe != null else avant_, avant_, 1.2)
	await dit([["garance", "Elles savent faire des choses, tu sais. Mes couleurs.", "malin"], ["garance", "Quelles choses ? ... Non. Je ne te dirai pas. Va plutôt réveiller mes croquis : ils s'ennuient, tout gris. Toi les tiens, moi les miens !", "content"]])
	_fin()
	monde.cam.derriere()
	Jeu.sauver()
	Jeu.message.emit("%s : changer de couleur" % Jeu.touche("couleur"), 4.0)

func pots() -> int:
	var n := 0
	for k in ["rouge", "jaune", "bleu"]: if Jeu.fait("pot_" + k): n += 1
	return n

func pot(k: String) -> void:
	Jeu.faire("pot_" + k)
	Jeu.son("vermillon", 0.9 + 0.1 * pots())
	Jeu.verser(k, Jeu.pot_plein())                         # il remplit son bocal : on peint tout de suite
	h.couleur = k
	monde.teinter_gouttes()
	Jeu.compte_change.emit()
	Jeu.message.emit(["", "Le pot de %s ! Garde %s appuyé : ton pinceau peint tout ce que tu veux." % [k, Jeu.touche("peindre")], "Le pot de %s !   2 / 3   (%s : changer de couleur)" % [k, Jeu.touche("couleur")], "Le pot de %s !   Garance attend les trois" % k][pots()], [0.0, 6.0, 4.0, 3.5][pots()])
	Jeu.sauver()

# les façades de la place : une par une, elles retrouvent une couleur
func facades() -> int: return range(7).filter(func(i): return Jeu.partie["maisons"].has(str(i))).size()
func maison_repeinte() -> void:
	var n := facades()
	if monde.nom == "bourg" and not Jeu.a("eclats", "bourg", 0): Jeu.message.emit("Maisons de la place repeintes : %d / 7" % n, 2.5)

func _miel() -> void:
	if await Puits.miel(monde): return
	var n := Ribambelle.rendus()
	if n < 5:
		if not Jeu.fait("miel_demande"):
			Jeu.faire("miel_demande")
			await dit([["miel", "Quatre-vingt-dix-huit, quatre-vingt-dix-neuf, cent ! J'arrive !"], ["miel", "...On jouait à cache-cache quand la nuit est tombée. J'ai compté jusqu'à cent. Et après, tout le monde s'est arrêté."],
				["miel", "Mes amis ne sont pas revenus. Ils sont cinq. Ils se cachent super bien, et personne n'est allé leur dire que c'était fini."], ["miel", "Moi, je garde le mur, au cas où. Toi, tu peux aller les chercher ? Et me les ramener ? Ils te suivront. Ils suivent tout le monde."]])
		await dit([["miel", ("Il en manque encore %d. " % (5 - n) if n else "") + "Il y en a un qui aime les hauteurs, un qui adore le lac, et un qui se met toujours derrière la Galerie."]])
	else:
		await dit([["miel", "Ils sont tous là ! Tiens, on avait trouvé ça en jouant. Ça brille, mais toi, tu en as plus besoin que nous."]])
		Jeu.faire("miel")

# l'objectif en cours, pour le menu pause
func objectif() -> String:
	if not Jeu.fait("mission"): return "Aller voir Garance, devant son chevalet"
	if not Jeu.fait("nuit"):
		if not Jeu.fait("palette_pretee"): return "Rapporter les trois pots de couleur à Garance (%d / 3)" % pots()
		return "Réveiller les croquis de Garance avec ton pinceau (%d / 6)" % Veille.reveilles() if Veille.reveilles() < 6 else "Jouer dans le jardin. Et quand tu auras sommeil, le dire à Garance"
	if not Jeu.fait("bourg"): return "Sauter dans la toile du bourg"
	if not Jeu.pigment("jaune"): return Matin.objectif(monde)
	if Lecon.en_cours(): return Lecon.objectif()
	if not Jeu.fait("galerie"): return "Parler à Safran, devant la Galerie"
	if not Jeu.pigment("bleu"): return ObjetsG.objectif()
	if not deux_couleurs(): return _objectif_pays()
	if not Jeu.fait("blanc_bourg"): return "Rentrer à Bourg-Palette"
	if not Jeu.fait("bourg_sauve"): return "Brûler les murs de papier du bourg (%d / 5)" % papiers()
	if not Jeu.fait("fete"): return "Prendre la montgolfière, à l'entrée du bourg"
	if not Jeu.fait("chapitre3"): return "Allumer les lampions, et regagner les quartiers de la roue (%d / 3)" % Stands.gagnes() if Stands.gagnes() < 3 else ("Fabriquer de l'orange : peindre la roue des couleurs, la lancer, et ne laisser personne la freiner" if not Jeu.a_couleur("orange") else "Allumer la mèche, en haut du mât, avec une étincelle")
	if not Jeu.pigment("violet"):
		if Jeu.total_eclats() < 24 and not Jeu.fait("coulisses"): return "Trouver des éclats pour dévoiler le dernier tableau (%d / 24)" % Jeu.total_eclats()
		if not Jeu.fait("coulisses"): return "Sauter dans le tableau du violet, à la Galerie"
		if not Jeu.fait("ombre_vue"): return "Allumer les trois projecteurs de la grande scène (%d / 3)" % projecteurs()
		if not Jeu.fait("fusain3"): return "Demander à Fusain où Garance est partie : il est près de l'entrée des Coulisses" if not Jeu.fait("poursuite_parle") else "Suivre l'ombre de Fusain, jusqu'à l'endroit qu'il ne montre à personne"
		return "Fabriquer du violet : un voile bleu, un voile rouge, l'un devant l'autre"
	if not Jeu.fait("reve"): return "Retourner dans la loge de Garance, couché dans une ombre à toi" if Jeu.fait("fusain3") else "Trouver la loge de Garance, dans les Coulisses"
	if not Jeu.fait("chapitre4"): return "Dans le rêve de Garance : monter jusqu'au grand blanc"
	if not Galerie.peinte(): return "À la Galerie, peindre le dernier morceau : le rond, au milieu"
	if not Jeu.fait("livre"): return "À la Galerie, sauter dans le grand livre ouvert"
	if not Jeu.fait("gratter"):
		var k: int = range(1, 7).filter(func(i): return Jeu.fait("page_livre_%d" % i)).size()
		return "Tourner les pages du livre de Garance (%d / 6)" % k if k < 6 else "Lire le nom de la ville, en haut de la tour blanche"
	if not Jeu.fait("sepia"): return "Sauter dans la toile de Sépia, à la dernière page du livre"
	if Jeu.fait("tampon_vu") and not Jeu.fait("tampon"): return "Donner à boire au Grand Buvard, sur la place haute de Sépia"
	if not Jeu.fait("horloge"): return "Trouver pourquoi l'horloge de la tour s'est arrêtée" if Jeu.fait("vu_horloge") else "Traverser Sépia, de couche en couche, jusqu'à la tour qui penche"
	if not Jeu.fait("chapitre5"): return "Monter dans la chambre de Garance, en haut de la tour"
	return monde.finale.objectif()

func _objectif_pays() -> String:                         # l'acte 2 : deux couleurs à trouver, dans l'ordre qu'on veut
	if monde.region == "collines" and not Jeu.fait("roi") and not Jeu.pigment("vert"): return _objectif_roi()      # (on y est peut-être venu par sa toile)
	if monde.nom == "mine" and not Jeu.pigment("rouge"): return _objectif_mine()
	if not Jeu.fait("cadenas") and not Jeu.fait("porte_nord"): return "Rentrer à Bourg-Palette"
	if not Jeu.fait("porte_nord"): return "Donner un coup de pinceau au cadenas de la porte du nord" if Jeu.geste("coup") else "Trouver qui a dessiné un cadenas sur la porte du nord"
	if not Jeu.fait("grandpays"): return "Passer la porte du nord, entre la Galerie et le théâtre"
	var v := "Suivre la forêt des crayons, à l'ouest, jusqu'aux Collines" if not Jeu.fait("collines") else (_objectif_roi() if not Jeu.fait("roi") else "Fabriquer du vert : peindre les deux sources du bassin, devant le Roi")
	var g := _objectif_mine()
	if Jeu.pigment("vert") or monde.nom == "mine" and not Jeu.pigment("rouge"): return g
	if Jeu.pigment("rouge") or monde.region == "collines": return v
	return "Chercher le vert à l'ouest, ou le rouge à l'est du Grand Pays"

func _objectif_mine() -> String:
	if not Jeu.fait("mine"): return "Trouver l'entrée de la Mine, sous la montagne pliée, à l'est"
	return "Remettre en marche les soufflets de la forge (%d / 3)" % soufflets() if soufflets() < 3 and not Jeu.fait("soufflets") else "Convaincre Fusain de se pousser, devant la forge froide" if not Jeu.fait("soufflets") else "Ramasser le pigment rouge, devant la forge"

func _objectif_roi() -> String:
	if ObjetsQ.terriers() == 3: return "Rapporter ses trois trésors au Roi des taches, dans sa clairière" if Jeu.fait("roi_vu") else "Suivre les traces de pattes, au nord des Collines"
	return "Trouver les trois terriers du Roi, dans les Collines (%d / 3)" % ObjetsQ.terriers() if Jeu.fait("roi_vu") else "Trouver qui a pris le vert, au nord des Collines"

# ce que Plume conseille quand on l'appelle sans avoir personne devant soi
func conseil() -> void:
	if not Jeu.fait("plume"):
		if not Jeu.fait("mission"): Jeu.message.emit("Garance t'attend devant son chevalet, au nord", 3.0)
		else: Jeu.message.emit("Pots de couleur : %d / 3" % pots(), 2.0)
		return
	var s := ""
	if monde.reflet: s = monde.reflet.conseil()
	elif monde.nom == "puits": s = Puits.conseil(monde)
	elif monde.nom == "nuit": s = Nuit.conseil(monde)
	elif monde.nom == "bourg" and Jeu.fait("galerie") and GrandPortrait.attend() and suite("portrait", 2) == 0: s = "Le grand portrait, devant la Galerie... Tu ne trouves pas qu'il a bougé ? Allons voir de plus près !"
	elif Port.attend() and suite("fil_port", 3) == 0 and Port.fil(self) != "" or Port.attend() and monde.nom in ["maison_cave", "maison_lanternes"] and Jeu.fait("ardoise_lue"): s = Port.fil(self)
	elif Puits.fil(monde) != "" and suite("fil_puits", 2) == 0: s = Puits.fil(monde)      # (une fois sur deux : l'histoire d'abord)
	elif Nuit.fil(monde) != "" and suite("fil_nuit", 2) == 0: s = Nuit.fil(monde)
	elif monde.nom == "jardin" and not Jeu.fait("bourg"): s = "Le chevalet ! La toile du bourg est encore bonne. Cours et saute dedans, tête la première !"
	elif not Jeu.pigment("jaune"):
		s = Matin.conseil(self)
	elif Lecon.en_cours(): s = Lecon.conseil(self) if monde.nom == "bourg" else "Les taches ! Il en reste sur la place du bourg."
	elif not Jeu.fait("galerie"): s = "Safran, le gardien, est devant la Galerie. C'est la grande maison au dôme bleu, au nord de la place. Va lui parler !"
	elif not Jeu.pigment("bleu"):
		s = "La Vallée du Miroir : c'est un tableau de la Galerie. Le bleu y est, je le sens dans mes plis."
		if monde.nom == "vallee":
			s = ObjetsG.conseil(self)
	elif not deux_couleurs(): s = _conseil_pays()
	elif not Jeu.fait("chapitre3"): s = _conseil_rouge()
	else: s = _conseil_violet()
	await dit([["plume", s]])

# ------------------------------------------------------------------ les scènes
func _debut() -> void:
	scene = true
	h.controle = false
	if monde.ombres: monde.ombres.debout_les_gens()
	monde.ui.cinema(true)
	for x in get_tree().get_nodes_in_group("gommes"): x.visible = false          # (elles se mettaient devant l'image)
func _fin() -> void:
	if _vol: _vol.kill()
	monde.cam.fixe = null
	monde.plume.but = null
	h.modele.geste = ""; h.modele.humeur_scene = ""
	monde.ui.cinema(false)
	scene = false
	h.controle = true
	for x in get_tree().get_nodes_in_group("gommes"): x.visible = true
func mine(m: String) -> void: h.modele.humeur_scene = m        # le visage d'Ocre, pour le reste de la scène (scripts/mines.gd)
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

func explique_pale() -> void:                            # la première fois qu'on remarque qu'un lieu est délavé
	Jeu.faire("vu_pale")
	await attend(1.6)
	if scene or monde.occupe: return
	await dit([["plume", "Tu as vu ? On a rapporté presque toutes les couleurs, et pourtant, ici, tout est pâle. On dirait une aquarelle qui a pris la pluie.", "pensif"],
		["plume", "Les éclats, c'est la vraie peinture. Trouve-les tous, et cet endroit ne déteindra plus jamais. Le carnet compte ce qu'il manque."]])

func ouverture() -> void: await Ouverture.veille(self)        # (ouverture.gd : les pages du carnet, la veille, la nuit, Plume)
func nuit() -> void: await Ouverture.nuit(self)

# la première visite d'un lieu
func _scene_de(n: String) -> String:                     # la scène qui attend à l'arrivée dans ce lieu, s'il y en a une
	if not Jeu.fait("nuit"): return ""
	if monde.finale.scene_de(n) != "": return monde.finale.scene_de(n)
	if n in ["bourg", "grandpays", "collines", "mine", "fete", "coulisses", "reve"] and not Jeu.fait(n): return "arrivee_" + n
	if n == "vallee" and not Jeu.fait("vallee_vue") and not Jeu.pigment("bleu"): return "arrivee_vallee"
	if n == "livre" and not Jeu.fait("livre"): return "arrivee_livre"
	if n == "sepia" and not Jeu.fait("sepia"): return "arrivee_sepia"
	if n == "reflet" and not Jeu.fait("reflet"): return "arrivee_reflet"
	if n == "puits" and not Jeu.fait("puits"): return "arrivee_puits"
	if n == "nuit" and not Jeu.fait("nuit_vue"): return "arrivee_nuit"
	if n == "galerie" and Galerie.arrivee() != "": return Galerie.arrivee()
	if n == "bourg" and Jeu.pigment("jaune") and not Jeu.fait("lecon_vue") and not Jeu.fait("galerie"): return "premiere_lecon"
	if n != "bourg" or Jeu.fait("blanc_bourg") and not Jeu.fait("bourg_sauve"): return ""
	if deux_couleurs() and not Jeu.fait("blanc_bourg"): return "retour_du_blanc"
	return "le_cadenas" if Jeu.fait("chapitre1") and not Jeu.fait("cadenas") and not Jeu.fait("porte_nord") else ""
func a_une_arrivee(n: String) -> bool: return _scene_de(n) != ""
func arrivee(n: String) -> void:
	var s := _scene_de(n)
	await (monde.finale if monde.finale.has_method(s) else self).call(s)
func deux_couleurs() -> bool: return Jeu.pigment("vert") and Jeu.pigment("rouge")      # le vert et le rouge, dans l'ordre qu'on veut

func apres_midi() -> void:                               # la suite de reflet.gd : midi()
	monde.charger("reflet", "ici")
	h.placer(Vector3(0, 21.3, -61.4), PI)
	monde.cam.fixe = null
	monde.cam.derriere()
	Jeu.sauver()
	await monde.ui.blanc(0.0, 0.7)
	await cadeau("ricochet")
	_fin()
	Jeu.message.emit("Maintenant, l'eau te montre aussi.", 3.0)
var _tours := {}
func suite(k: String, n: int) -> int:                    # des phrases qui passent à tour de rôle : 0, 1, 2... puis on recommence
	_tours[k] = int(_tours.get(k, -1)) + 1
	return _tours[k] % n
func arrivee_reflet() -> void: await monde.reflet.arrivee()
func arrivee_puits() -> void: await Puits.arrivee(monde)
func arrivee_nuit() -> void: await Nuit.arrivee(monde)
func arrivee_bourg() -> void:
	_debut()
	Jeu.faire("bourg")
	monde.plume.saute_a(h.global_position + Vector3(1.2, 1.9, 0.6))
	vol(vue(Vector3(-74, 23, 118), Vector3(2, 0, 10)), vue(Vector3(-30, 15, 97), Vector3(3, 4, 8)), 9.0)          # (du large : une île, et la mer en papier tout autour)
	await attend(2.6)
	await dit([["plume", "Bourg-Palette ! Une île, un pont, et la mer tout autour. D'habitude, elle bouge.", "inquiet"]])
	vol(vue(Vector3(1.5, 4.0, 65.5), Vector3(8, 9.0, 10)), vue(Vector3(9.0, 15.0, 6.0), Vector3(31, 25.0, -33)), 7.0)      # (au-dessus des toits, jusqu'au clocher)
	monde.plume.but = h.global_position + Vector3(1.2, 1.9, 0.6)
	await attend(1.0)
	await dit([["plume", "Et on entend le marché depuis la plage. Là... rien."], ["plume", "Attends. Tout en haut du clocher... Il reste un point jaune ! Tout petit !", "surpris"],
		["plume", "C'est la Lanterne. La première couleur que Garance a posée. Elle n'est pas tout à fait éteinte !"]])
	plan(h.global_position + Vector3(2.4, 1.9, 3.6), h.global_position + Vector3(0.2, 1.4, 0))
	await dit([["plume", "Vite, avant qu'elle s'éteigne pour de bon ! Je vole devant, suis-moi !", "content"]])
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
	h.remplir_pots()
	Jeu.sauver()
	Jeu.onde(p)
	for i in 3: Formes.particules(monde.lieu, p, TEINTES[k], 30, 6.0 + 2.0 * i)
	await attend(3.6)
	h.liberer()
	await call("_apres_" + k)
	h.couleur = k
	monde.teinter_gouttes()
	monde.teinter_taches()
	if k in Jeu.POTS: _gouttes_de.call_deferred(k)
	else: monde.ui.gestes_de.call_deferred(k)
	await dit([["plume", {"jaune": "Une couleur primaire ! Il y en a trois : le jaune, le bleu, le rouge. Personne ne peut les fabriquer, il faut les trouver. Et le jaune, c'est la couleur de la lumière.",
		"bleu": "Le bleu, une autre primaire ! Un deuxième bocal ! Ça glisse comme de l'eau : peins devant toi en courant, et tu iras bien plus vite.",
		"rouge": "Le rouge, la dernière primaire ! Ça brûle le papier et ça allume les braséros. Au-dessus, l'air chaud monte : saute, garde le saut appuyé, tiens bien le ruban, et je t'emmène !"}.get(k, "Une nouvelle couleur sur ta palette !")]])
	var futurs: Array = Jeu.RECETTES.keys().filter(Jeu.pressent)
	if k != "jaune" and not futurs.is_empty(): await dit([["plume", "Oh ! Regarde ta palette : il y a un « ? » entre %s." % " et entre ".join(futurs.map(func(m): return "%s et %s" % [Jeu.bouche(Jeu.RECETTES[m][0]), Jeu.bouche(Jeu.RECETTES[m][1])]))],
		["plume", "Deux primaires qui se touchent, ça fait une autre couleur. Mais il faut l'avoir mélangée une fois soi-même pour connaître la recette. Il y a sûrement un endroit pour ça !"]])
	_fin()
	monde.cam.derriere()
	Jeu.musique(monde.air())
	if k == "jaune" and not Jeu.fait("lecon_vue"): await premiere_lecon()
	get_tree().create_timer(6.0).timeout.connect(func(): Veille.rappel(k))
func premiere_lecon() -> void: await Lecon.scene(self)      # les taches descendent sur la place, Plume montre le cercle

func reveil_general() -> void:                    # l'onde passe : ceux qui portent cette couleur se gonflent l'un après l'autre
	var l := get_tree().get_nodes_in_group("pantins").filter(func(x): return x.fige)
	for x in l:
		await attend(0.45)
		if is_instance_valid(x): x.eveille()

# un mélange réussi pour la première fois : Ocre connaît la recette, et son pinceau la refera tout seul
func melange(k: String, p: Vector3) -> void:
	if Jeu.partie["pigments"].has(k): return
	_debut()
	Jeu.couper_musique(0.3)
	await attend(0.6)
	h.placer(h.global_position, h.cap)
	h.figer()
	h.remplir()
	monde.cam.fixe = null
	monde.cam.lacet = h.cap
	monde.cam.tangage = -0.1
	Jeu.son("pigment")
	var r: Array = Jeu.RECETTES[k]
	monde.ui.banniere("%s + %s = %s" % [r[0].capitalize(), r[1].capitalize(), k.capitalize()], TEINTES[k], "tu connais la recette !")
	Jeu.partie["pigments"].append(k)
	h.remplir_pots()
	Jeu.sauver()
	Jeu.compte_change.emit()
	if k in Jeu.PIGMENTS: Jeu.onde(p)
	for i in 3: Formes.particules(monde.lieu, p, TEINTES[[r[0], r[1], k][i]], 30, 6.0 + 2.0 * i)
	await attend(2.2)
	monde.teinter_gouttes()
	await attend(1.4)
	h.liberer()
	await call("_apres_" + k)
	h.couleur = k
	monde.ui.gestes_de.call_deferred(k)
	await dit([["plume", {"vert": "Et maintenant, ton pinceau le fait tout seul : un peu de jaune, un peu de bleu, et hop, du vert ! Ça pousse : peins un tapis de feuilles, saute dessus, et il te renvoie en l'air. Une attaque au sol, et c'est encore plus haut. Et sur une treille nue... du lierre !",
		"orange": "De l'orange ! Du rouge pour la chaleur, du jaune pour la lumière : ça fait une étincelle. Elle s'envole, et elle allume de loin ce que tu ne peux pas toucher.",
		"violet": "Du violet, la couleur des ombres. Tant que tu l'as en main, les ombres te portent... et les mots cachés se montrent. Et regarde ton ombre à toi : accroupis-toi, et hop, tu es dedans ! Plus rien ne t'arrête, ni rideau, ni barreau. Mais ça boit du violet..."}[k]]])
	if Jeu.couleurs_a_soi().size() == 6: await dit([["plume", "Attends... Ta palette est complète ! Trois primaires, trois mélanges. Et regarde les gouttes : il n'y en a plus une seule de grise !", "rit"]])
	else: await dit([["plume", "Tu as vu ? Les gouttes et les perles %s qui dormaient par ici viennent de se montrer. Il doit y en avoir aussi là où on est déjà passés !" % PLURIEL[k]]])
	_fin()
	monde.cam.derriere()
	Jeu.musique(monde.air())

# les perles : Mimosa explique, et en donne une
func _les_perles() -> void:
	await dit([["mimosa", "Tu regardes mon étal ? Moi, je ne prends que les perles. Tiens, je t'en donne une, pour voir."]])
	Jeu.faire("vu_perle")
	Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) + 1
	Jeu.son("vermillon")
	monde.ui.perle_prise()
	Formes.particules(monde.lieu, h.global_position + Vector3.UP * 1.8, Objets.Goutte.TEINTES["jaune"], 18, 4.0)
	await dit([["mimosa", "Une goutte, ça repousse. Une perle, jamais : il n'y en a qu'une de chaque. C'est pour ça que ça vaut quelque chose !"],
		["mimosa", "Et il y en a partout, même là où tu es déjà passé. Seulement, tant qu'une couleur te manque, tu ne vois pas ses perles."],
		["mimosa", "Les jaunes, tu les vois depuis ce matin. Les autres attendent. À chaque couleur retrouvée, va refaire un tour !"]])
func premiere_perle() -> void:
	if scene or Jeu.vite and Jeu.essais: return
	while monde.occupe: await get_tree().process_frame
	_debut()
	await dit([["plume", "Une perle ! Elles sont uniques, celles-là : une fois prises, elles sont à toi pour de bon.", "emerveille"], ["plume", "Mimosa adore ça. Je parie qu'elle t'échangerait des choses contre. Elle est au marché, sur la place du bourg."]])
	_fin()

func premier_eclat() -> void:                           # à quoi ils servent : on le dit une fois, au tout premier
	Jeu.faire("eclat_explique")
	if Jeu.vite and Jeu.essais and Jeu.passe_dialogues: return
	while scene or monde.occupe: await get_tree().process_frame
	_debut()
	await dit([["plume", "Un éclat de couleur ! C'est un morceau de la vraie peinture de Garance. Il y en a partout, cassés, éparpillés...", "emerveille"],
		["plume", "Regarde autour de toi : là où tu l'as pris, tout a retrouvé ses couleurs. Le pinceau colorie ce qu'on touche. Les éclats, eux, colorient l'endroit, et pour de bon.", "content"],
		["plume", "Il nous en faudra tout le long du chemin, même le jour où ton pinceau aura toutes ses couleurs. J'ai ajouté une page à ton carnet, pour les compter.", "decide"]])
	_fin()
	monde.cam.derriere()

func _gouttes_de(k: String) -> void:                 # après la scène, un mot sur les gouttes
	while scene: await get_tree().process_frame
	await attend(3.0)
	monde.ui.gestes_de(k)
	Jeu.message.emit("Les gouttes %s se montrent : elles remplissent ce pot. Il y en a surtout près %s." % [PLURIEL[k], {"jaune": "des lumières", "bleu": "de l'eau", "rouge": "du feu"}[k]], 4.5)
	if Jeu.partie["pigments"].size() < 2: return
	await attend(5.2)
	if not scene: Jeu.message.emit("Et une couleur de plus : ton trait s'élargit un peu !", 3.0)

func _loupe() -> void:                               # Safran prête sa loupe
	await dit([["safran", "Attends, petit. Prends ma loupe. Elle appartenait à Maître Garance."], ["safran", "Avec elle, ce qu'elle a caché se met à briller. Et il paraît qu'elle a laissé, çà et là, des toiles qui ont l'air vides..."]])
	cadeau("loupe")

func cadeau(k: String) -> void:                      # un cadeau : on le montre à bout de bras, Plume en parle, la carte s'affiche
	Jeu.faire("don_" + k)
	var d: Dictionary = ObjetsK.DONS[k]
	Jeu.son("cadeau")
	h.figer()
	Formes.particules(monde.lieu, h.global_position + Vector3.UP * 2.0, Color("ffd84a"), 22, 5.0)
	await attend(1.8)
	h.liberer()
	if d["dit"].size(): await dit(d["dit"])
	monde.ui.nouveau("Nouvel outil" if k in ["loupe", "carte", "secrets"] else "Nouveau geste" if k == "coup" else "Un cadeau d'Outremer" if k == "souffle" else "De Carmin et Vermeil" if k == "compas" else "Un cadeau de Fusain" if k == "fixatif" else "Un cadeau de Rémige" if k == "ailes" else "Un cadeau de Garance", d["nom"], d["touches"][1 if Jeu.manette else 0], d["quoi"])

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
	reveil_general()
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
	await dit([["plume", "Tu entends ? Les volets ! Les gens ! Tous ceux qui ont du jaune se réveillent !", "emerveille"], ["plume", "Le gardien de la Galerie doit être debout, lui aussi. Les tableaux de Garance sont chez lui. Allons lui parler !"]])

func arrivee_vallee() -> void:                            # on découvre le lieu avant qu'il demande quoi que ce soit
	Jeu.faire("vallee_vue")
	_debut()
	plan(h.global_position + Vector3(2.4, 1.9, 3.8), h.global_position + Vector3(-0.3, 1.5, 0))
	await attend(0.9)
	await dit([["plume", "La Vallée du Miroir... Garance venait dessiner ici tous les étés. Elle disait que c'était le seul endroit où le ciel tenait dans un lac.", "content"]])
	vol(vue(Vector3(0, 21.5, 88), Vector3(0, 4, 8)), vue(Vector3(24, 9.5, 34), Vector3(0, 5, 0)), 7.0)
	await attend(2.6)
	await dit([["plume", "Oh. Le lac. Il est tout plat, tout sec... C'est du papier. On pourrait marcher dessus !", "surpris"], ["plume", "Le bleu devrait être là. Il a toujours été là. Où est-ce qu'il est passé ?"]])
	vol(vue(Vector3(-16, 13, -20), Vector3(0, 12, -62)), vue(Vector3(-6, 15, -36), Vector3(0, 13.5, -60)), 4.5)
	await dit([["plume", "Tu vois ces trois ronds, tout en haut ? Dans le grand arbre, au belvédère, sur le toit de l'observatoire. Les miroirs de la Vallée ! Ils dorment.", "curieux"],
		["plume", "Réveillés, ils éclairent jusqu'au fond de l'eau. Si le bleu est quelque part, c'est eux qui le trouveront. Commence par où tu veux !", "decide"]])
	_fin()
	monde.cam.derriere()

# --- la gardienne du bleu : Marine, sous le lac de papier (scripts/objets_marine.gd)
func ombre_du_lac(m: Node3D) -> void:                      # la première fois qu'on marche sur le papier : quelque chose s'écarte
	_debut()
	h.figer()
	var p: Vector3 = m.global_position
	var e := (h.global_position - p) * Vector3(1, 0, 1)
	var n := e.normalized()
	monde.plume.saute_a(h.global_position + Vector3(1.2, 2.2, 0.6))
	plan(h.global_position + n * 6.5 + Vector3(0, 7.5, 0), p.lerp(h.global_position, 0.6))
	await attend(1.6)
	await dit([["plume", "Attends. Sous le papier, là... Tu as vu ?", "curieux"], ["plume", "C'était grand. Et ça s'est écarté. Je crois qu'on lui fait peur.", "inquiet"]])
	h.liberer()
	_fin()
	monde.cam.derriere()

func marine_lumieres() -> void:                            # le troisième miroir : la lumière descend dans le lac, et on voit qui est là
	var m := ObjetsD.marine(monde)
	if m == null: return
	_debut()
	h.figer()
	Jeu.couper_musique(1.2)
	Jeu.message.emit("Les trois miroirs sont réveillés !", 2.6)
	await attend(1.3)
	m._va("scene")
	m.global_position = m._vers_libre(Vector3(4.0, 0, 18.0))
	m.cap = 0.5
	m.ombre = 0.0; m.ouverts = 0.0
	var p: Vector3 = m.global_position
	vol(vue(Vector3(40, 30, 62), Vector3(-4, 4, -6)), vue(Vector3(22, 17, 42), Vector3(1, 0, 8)), 6.0)
	Jeu.son("pigment", 0.8, 0.6)
	var w := create_tween()
	w.tween_method(m.lumieres, 0.0, 1.0, 0.05 if Jeu.vite else 3.2)
	await attend(4.6)
	w = create_tween()
	w.tween_method(func(k: float): m.ombre = 0.95 * k, 0.0, 1.0, 0.05 if Jeu.vite else 1.6)
	Jeu.son("outremer", 1.4, 0.7)
	vol(monde.cam.fixe, vue(p + Vector3(3.6, 9.0, 10.0), p + Vector3(0, 0, 1.6)), 2.6)
	await dit([["plume", "La lumière traverse le papier ! Regarde ! On voit jusqu'au fond... jusqu'à...", "emerveille"]])
	w = create_tween()
	w.tween_method(func(k: float): m.ouverts = k, 0.0, 1.0, 0.05 if Jeu.vite else 0.5)
	await attend(0.9)
	await dit([["plume", "...Il y a quelqu'un, là-dessous. Quelqu'un de très grand.", "surpris"], ["plume", "Et ça brille, dans ses bras. C'est... c'est BLEU ! Elle a le bleu !"],
		["plume", "Viens. On va marcher sur le lac. Tout doucement.", "decide"]])
	Jeu.sauver()
	h.liberer()
	_fin()
	monde.cam.derriere()
	Jeu.musique(monde.air())
	m._va("attend")

func marine_defi(m: Node3D) -> void:
	_debut()
	h.figer()
	Jeu.couper_musique(0.5)
	var deja: bool = Jeu.fait("marine_vue")
	var p: Vector3 = m._vers_libre(m.global_position)
	m.global_position = p
	var n := (Vector3(p.x, 0, p.z)).normalized()               # vers la rive : Ocre et la caméra sont de ce côté, le clocher derrière elle
	var cote := n.cross(Vector3.UP)
	h.placer(p + n * 4.6 + cote * 0.8 + Vector3.UP * 0.1, atan2(-n.x, -n.z)); h.figer()
	m.cap = atan2(n.x, n.z)
	monde.plume.saute_a(h.global_position + Vector3.UP * 2.2)
	plan(p + n * 11.5 - cote * 4.6 + Vector3.UP * 3.6, p + n * 1.2 + Vector3.UP * 1.3)
	monde.cam.secoue(0.2)
	Jeu.son("pas_papier", 0.5)
	var w := create_tween()
	w.tween_method(func(k: float): m._bosse = Vector2(1.4 + 1.9 * k, 1.35 * k), 0.0, 1.0, 0.05 if Jeu.vite else (1.5 if not deja else 0.9))
	await w.finished
	m._sort(Vector3(9, 0, 0)); m._va("scene"); m.bras = 1.0; m.tete = "inquiet"
	w = create_tween()
	w.tween_property(m, "hauteur", m.DEHORS, 0.05 if Jeu.vite else 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await attend(1.0)
	if not deja:
		await dit([["marine", "Non ! N'approchez pas ! C'est à moi !", "surpris"], ["marine", "C'est mon bleu. Avec lui, je suis presque une mer.", "inquiet"],
			["plume", "Une mer ? Dans un lac ?", "curieux"]])
		m.tete = "triste"
		await dit([["marine", "C'est moi qu'elle a peinte la première. J'étais trop grande pour la corbeille. Alors elle a posé un lac par-dessus, et elle ne m'a plus jamais regardée.", "triste"],
			["marine", "Il fait noir, là-dessous. Il fait toujours noir. Je n'ai que lui, pour y voir un peu."]])
		m.tete = "inquiet"
		monde.plume.saute_a(p + n * 5.4 + cote * 2.9 + Vector3.UP * 1.7)
		plan(p + n * 9.4 + cote * 4.2 + Vector3.UP * 3.2, p + n * 1.6 + cote * 0.5 + Vector3.UP * 1.3)
		await dit([["plume", "Elle a peur du noir, Ocre. Et toi, tu as du jaune plein ton pinceau.", "pensif"],
			["plume", "Fais-lui de la lumière ! Un grand rond, tout autour d'elle, pendant qu'elle a la tête dehors. Là où tu fermes le rond, le jour entrera !", "decide"]])
		m.tete = "decide"
		await dit([["marine", "Je ne veux pas de votre lumière ! Allez-vous-en !"]])
		Jeu.faire("marine_vue")
	else: await dit([["marine", "Encore vous ? Laissez-moi mon bleu !"]])
	h.liberer()
	h.remplir()
	h.remplir_pots()
	monde.cam.lacet = atan2(n.x, n.z)
	_fin()
	Jeu.musique("combat")
	m.commence()
	m._va("plonge")

func marine_battue(m: Node3D) -> void:                     # trois ronds : le jour entre dans le lac, et elle voit enfin où elle habite
	_debut()
	Jeu.couper_musique(0.8)
	h.figer()
	await monde.ui.rideau(1.0, 0.4)
	var p := Vector3(0, ObjetsD.EAU, 18.5)
	for x in get_tree().get_nodes_in_group("gouttes"): if x.vole or absf(x.global_position.y - ObjetsD.EAU) < 1.2: x.queue_free()
	m._va("scene"); m._camera(false)
	m._fenetres = [Vector3(p.x, p.z, 3.4), m._place(1.25), m._place(-1.15)]
	m.global_position = p; m._trou = m.TROU; m._bosse = Vector2(2.5, 0.28); m.hauteur = m.DEHORS; m.cap = 0.25; m.bras = 1.0; m.tete = "surpris"; m.ouverts = 1.0
	h.placer(p + Vector3(-1.7, 0.1, 4.9), PI - 0.3); h.figer()
	h.modele.geste = ""
	monde.plume.saute_a(p + Vector3(-3.4, 2.0, 5.6))
	plan(p + Vector3(5.4, 2.5, 11.6), p + Vector3(-0.6, 1.7, 0))
	await attend(0.4)
	await monde.ui.rideau(0.0, 0.5)
	m.bras = 1.0
	await dit([["marine", "Attendez. Attendez ! ...Il y a de la lumière, en bas.", "curieux"]])
	m.tete = "emerveille"
	m.bras = -0.5
	await dit([["marine", "Il y a un jardin. Il y a des herbes. Et un escalier ! Et un clocher, la tête en bas, avec une cloche dedans...", "emerveille"],
		["marine", "...C'est chez moi, ça ?"], ["plume", "Tu ne l'avais jamais vu ?", "surpris"]])
	m.tete = "triste"
	m.bras = 1.0
	await dit([["marine", "Il faisait noir. Je croyais qu'elle m'avait cachée. Qu'elle avait honte de moi.", "triste"],
		["plume", "Cachée ? Moi, quand je cache un truc, je le mets sous un pot. Je ne lui peins pas un escalier.", "pensif"],
		["plume", "Des herbes, un clocher, une cloche... Elle ne t'a pas cachée. Elle t'a fait une maison.", "content"]])
	m.tete = "emerveille"
	plan(p + Vector3(2.8, 2.1, 7.6), p + Vector3(-0.2, 1.7, 0))
	await attend(1.0)
	await dit([["marine", "...Une maison."]])
	m.tete = "leger"
	await dit([["marine", "Je le serrais si fort qu'il n'y avait plus que moi de bleu. Le ciel est tout blanc, là-haut. Je n'avais pas vu.", "pensif"],
		["marine", "Tiens, petit pinceau. Rends-le à tout le monde. Il m'en restera bien un peu.", "content"]])
	m.tete = "content"
	m.bras = 0.0
	plan(p + Vector3(5.0, 2.7, 10.4), p + Vector3(-0.8, 1.6, 1.6))
	var g: Vector3 = m.bleu.global_position                  # il sort de ses bras, et il vole jusqu'à Ocre
	var v := Formes.noeud(monde.lieu)
	v.global_position = g
	Objets.Pigment.goutte(v, "bleu", 0.9)
	m.bleu.visible = false
	Jeu.son("miroir", 0.9)
	var fin_ := h.global_position + Vector3.UP * 2.1
	var w := create_tween()
	w.tween_method(func(k: float):
		v.global_position = g.lerp(fin_, k) + Vector3.UP * 1.4 * sin(PI * k)
		v.rotation.y = 5.0 * k, 0.0, 1.0, 0.05 if Jeu.vite else 1.7).set_trans(Tween.TRANS_SINE)
	await w.finished
	if is_instance_valid(v): v.queue_free()
	Jeu.partie["etapes"].erase("marine_coups")
	Jeu.faire("marine_amie")
	h.liberer()
	await pigment("bleu", fin_)

func marine_amie(m: Node3D) -> void:
	_debut()
	var l := [[["marine", "Tu viens nager ? C'est chez moi, ici. Il y a un escalier !", "content"], ["marine", "Je n'ai pas de pieds. Mais je l'aime beaucoup, mon escalier."]],
		[["marine", "J'ai fait sonner la cloche à l'envers. Ça fait « gnod ».", "rit"]],
		[["marine", "La nuit, maintenant, je regarde par les trois ronds. On voit des étoiles. Ou alors c'est toi qui as fait des taches.", "content"]],
		[["marine", "Dis, une vraie mer, c'est grand comment ?", "curieux"], ["plume", "Il paraît qu'on n'en voit pas le bout."], ["marine", "Pas le bout ? ...Et elle n'a pas peur, toute seule ?"]]]
	if Jeu.fait("don_souffle"): l.append([["marine", "Il y a un poisson qui dort sur mon toit. Il est encore plus grand que moi. Je crois qu'on va bien s'entendre.", "rit"]])
	await dit(l[suite("marine", l.size())])
	_fin()
	monde.cam.derriere()

func _apres_bleu() -> void:
	var c := Vector3(0, 0, 0)
	var m := ObjetsD.marine(monde)
	vol(vue(Vector3(30, 26, 82), c + Vector3(0, 4, 10)), vue(Vector3(15, 6.5, 45), c + Vector3(0, 3.5, 6)), 7.0)
	h.controle = false
	await attend(1.0)
	monde.eaux_vraies()                                  # le papier devient de l'eau, sous ses pieds
	Jeu.son("plouf", 0.6)
	if m:
		m.devient_amie()
		monde.trace.effacer(Vector3(0, -0.6, 0), 30.5, true)
		h.placer(Vector3(-1.5, -1.4, 23.5), PI)
	await attend(2.0)
	if m and not Jeu.vite: m.bondit(Vector3(-13.0, -2.6, 19.0), Vector3(9.0, -2.6, 20.0), 2.1)
	await attend(3.0)
	if m:
		m.global_position = h.global_position + Vector3(2.6, -1.5, -3.2)
		plan(h.global_position + Vector3(4.2, 2.6, 6.4), h.global_position + Vector3(0.9, 0.9, -1.0))
		m.tete = "rit"
		await dit([["marine", "Regarde ! REGARDE ! Je suis de l'eau ! De la vraie !", "rit"], ["marine", "Et toi, tu nages ! Tu nages dans moi ! C'est très chatouilleux !", "emerveille"]])
	else: plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	await dit([["plume", "De l'eau ! De la vraie ! Et le ciel, tu as vu le ciel ?", "emerveille"], ["plume", "On peut plonger, maintenant. Le clocher à l'envers doit être ouvert !", "rit"],
		["plume", "Et au bourg, la fontaine, le moulin... Tout ce qui est bleu a dû se remettre en route."]])
	Jeu.faire("chapitre1")
	Habitants.donner({"vie": 1}, monde)                 # (le premier des trois grands moments qui rendent plus solide)
	await attend(1.6)
	await monde.ui.cartes(["Il manque encore le vert, le rouge et le violet. Et quelque part, dans tout ce blanc, il manque Garance."], true)

# ------------------------------------------------------------------ l'acte 2 : le Grand Pays
func le_cadenas() -> void:
	_debut()
	var g := Vector3(-30.4, 0.7, -48.2)
	monde.plume.saute_a(h.global_position + Vector3(1.6, 2.4, 1.0))
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	Jeu.son("vent", 1.2, 0.7)
	await attend(1.0)
	await dit([["plume", "Attends. Tu sens ? Il y a du vent. Et il ne vient pas d'ici.", "curieux"]])
	vol(vue(Vector3(-15, 7.5, -20), g + Vector3(0, 3.6, 0)), vue(Vector3(-24.6, 3.0, -35.4), g + Vector3(0, 3.0, 0)), 5.0)
	await attend(2.2)
	await dit([["mimosa", "La porte du nord ! Elle a craqué ! Elle n'avait pas bougé depuis la Nuit Blanche !", "surpris"]])
	Jeu.faire("cadenas")
	monde.poser_genre("cadenas")
	var fk := fusain_objet()
	vol(monde.cam.fixe, vue(g + Vector3(3.0, 2.2, 5.6), g + Vector3(0, 1.9, 0.4)), 1.8)
	Jeu.son("frotte", 0.7, 0.7)
	await attend(1.9)
	await dit([["plume", "Eh ! Il y a un cadenas ! Hier, il n'y était pas !", "surpris"], ["plume", "...C'est un DESSIN de cadenas. Au charbon. Et ça tient quand même.", "pensif"]])
	if fk:
		var p: Vector3 = fk.global_position
		vol(vue(p + Vector3(-3.6, 2.4, 6.0), p + Vector3(0, 1.1, 0)), vue(p + Vector3(-2.2, 1.7, 4.2), p + Vector3(0, 1.0, 0)), 3.0)
		await attend(1.2)
		await dit([["mimosa", "Il y a un garnement tout noir sur la place, depuis ce matin. Il a touché à mes brioches. Elles ont des traces de doigts."], ["plume", "Du charbon sur la porte, du charbon sur les brioches... Je crois qu'on a trouvé notre serrurier."]])
	_fin()
	monde.cam.derriere()
func fusain_objet() -> Node3D:
	monde.poser_genre("fusain")
	for x in monde.lieu.get_children(): if x is Course: return x
	return null

# le cadenas vient de tomber en poussière sous le pinceau
func porte_du_nord() -> void:
	_debut()
	var g := Vector3(-30.4, 0.7, -48.2)
	plan(g + Vector3(4.2, 2.6, 7.4), g + Vector3(0, 2.4, 0))
	await attend(0.7)
	await dit([["plume", "Tac ! Plus de cadenas !", "rit"]])
	vol(monde.cam.fixe, vue(Vector3(-24.6, 3.0, -35.4), g + Vector3(0, 3.0, 0)), 1.6)
	monde.poser_genre("panorama")
	Jeu.faire("porte_nord")
	Jeu.son("porte", 0.55)
	Jeu.son("pilon", 0.5, 0.6)
	monde.cam.secoue(0.35)
	for i in 3: Formes.particules(monde.lieu, g + Vector3(-0.4 + 0.6 * i, 1.4 + i, 0.4), Color("fbf4e6"), 22, 4.0, 0.16)
	await attend(2.6)
	vol(monde.cam.fixe, vue(g + Vector3(0.5, 2.7, 1.1), g + Vector3(-7.0, 3.0, -15.0)), 5.5)
	Jeu.son("pigment", 0.8)
	await attend(4.6)
	await dit([["safran", "Le Grand Pays... C'est la table de travail de Garance. Elle y a posé tout ce qu'elle aime, et tout ce qu'elle n'a jamais fini."],
		["safran", "Tes couleurs manquantes sont par là, petit. Et si tu trouves leurs pays à pied, leurs voiles tomberont tout seuls, à la Galerie. Ça te fera des raccourcis." if not deux_couleurs() else "Les Collines, la Mine... Tu n'y es allé qu'en sautant dans les cadres, petit. À pied, on voit tout ce qu'il y a entre les deux."],
		["plume", "À pied ? On y va À PIED ? Moi qui n'ai jamais dépassé le bord du cadre !"]])
	monde.poser_genre("passage")
	_fin()
	monde.cam.derriere()

func arrivee_grandpays() -> void:
	_debut()
	Jeu.faire("grandpays")
	vol(vue(Vector3(50.6, 9.0, 196), Vector3(50, 8.0, 150)), vue(Vector3(60, 38, 138), Vector3(50, 6, 10)), 9.0)       # (devant la tour du pont : on s'élève, et tout le pays se découvre)
	await attend(3.0)
	await dit([["plume", "Oh. Oh ! Mais c'est GRAND !", "emerveille"], ["plume", "Des crayons, un encrier, des brouillons... C'est sa table. Mais avec des nuages au-dessus."]])
	vol(vue(Vector3(34, 30, 112), Vector3(-30, 14, 84)), vue(Vector3(4, 30, 92), Vector3(-80, 14, 52)), 7.0)
	await dit([["plume", "À l'ouest, la forêt des crayons. Les Collines sont juste derrière" + (" : si quelqu'un a du vert, c'est là-bas." if not Jeu.pigment("vert") else ". Tu crois que le Roi nous verra passer ?")]])
	vol(vue(Vector3(70, 28, 78), Vector3(140, 18, 22)), vue(Vector3(94, 17, 50), Vector3(126, 10, 10)), 7.0)
	await dit([["plume", "À l'est, la montagne pliée, et la Mine dessous. " + ("Tu vois ? Ça rougeoie." if not Jeu.pigment("rouge") else "Et tout en haut, il y a quelque chose qui brille.")], ["plume", "On commence par où ? Moi, je n'ai pas d'avis. Enfin, si. Mais c'est toi qui marches."]])
	vol(vue(Vector3(64, 15, 82), Vector3(30, -2, 46)), vue(Vector3(62, 24, 124), Vector3(56, 11, 114)), 8.0)       # (la rivière à sec, puis la crête : c'est par là que ça commence)
	await dit([["plume", "Sauf que... Ce grand trou, au milieu. Il n'y aurait pas eu une rivière, avant ? Comment on passe ?", "curieux"], ["plume", "Il y a quelqu'un sur la crête, juste au-dessus de nous. Avec une table ! Dehors ! Allons lui demander."]])
	_fin()
	monde.cam.derriere()

# la première fois qu'on se penche sur une table (scripts/maquette.gd) : on est déjà dans la scène, la caméra est au-dessus
func lecon_carte(m: Maquette) -> void:
	Jeu.faire("carte_peinte")
	if m.id == 0:
		await dit([["sienne", "Doucement ! C'est du papier mâché. J'y ai passé deux hivers."],
			["sienne", "C'est tout le pays, en petit. Et le croquis, punaisé là, il est de Garance : le pays comme elle le voulait."],
			["plume", "Sur le croquis, il y a de l'eau dans la rivière. Et sur la table, un grand trou sec.", "curieux"],
			["sienne", "Alors mets-y du bleu ! Moi, je n'ose plus. La dernière fois, il m'a échappé une goutte de jaune, et il a poussé du blé dans mes chaussures. Dans les vraies."]])
	else:
		await dit([["plume", "Le pays, en petit ! Et un croquis de Garance, punaisé à côté.", "emerveille"], ["plume", "Ils ne se ressemblent pas tout à fait. On dirait que quelqu'un attend qu'on finisse. Un coup de pinceau, pour voir ?", "malin"]])

const RETROUVES := {
	1: [["plume", "Une colline, là où il n'y en avait pas ! Les crayons ont dû se pousser.", "rit"]],
	2: [["plume", "Tu sens ? Il fait chaud, d'un coup. L'herbe tire vers le ciel.", "surpris"]],
	3: [["plume", "Une colline, de l'eau, du blé. Trois carrés, trois couleurs, et plus une seule place vide.", "content"], ["plume", "Sur du papier blanc, en plus. Garance n'avait jamais osé venir jusqu'ici."]],
	4: [["plume", "Le blé du moulin ! Il l'attendait, ce blé. Et la pierre haute a une épaule où s'appuyer.", "content"]],
	5: [["plume", "La mare est pleine ! Et l'encrier a un bouchon en papier. Du papier... dans de l'eau. Hm hm.", "malin"]]}
func carte_retrouvee(m: Maquette) -> void:                # le pays ressemble au croquis : on est toujours dans la scène (la maquette la referme)
	var n := Habitants.trouves("sienne")
	if n == 1 and m.id == 0:
		await dit([["plume", "Ça coule. Ça coule POUR DE VRAI ! On a peint une rivière !", "emerveille"],
			["sienne", "Le pont de papier s'est relevé, tu as vu ? Une règle et un pinceau : c'est Garance qui les avait posés là. On peut passer, maintenant."],
			["sienne", "J'ai posé cinq autres tables, sur les hauteurs. Elles ont un fanion rouge. Il faudrait que j'y monte, mais j'ai le vertige. Une cartographe qui a le vertige, oui. Tu peux rire."]])
	elif RETROUVES.has(m.id): await dit(RETROUVES[m.id])
	if n == 6: await dit([["plume", "Six tables ! Le pays est comme sur les croquis. Sienne va tomber de sa chaise. Enfin, non : elle est déjà par terre.", "rit"]])
	elif not _reste_possible() and not Jeu.fait("dit_reste_carte"):
		Jeu.faire("dit_reste_carte")
		await dit([["plume", "Les autres croquis ont des couleurs qu'on n'a pas encore. On reviendra : une table, ça ne bouge pas.", "pensif"]])
func _reste_possible() -> bool:                           # y a-t-il encore un croquis qu'on peut réussir avec nos couleurs ?
	return monde.infos["maquettes"].any(func(d): return not Jeu.fait("t_sienne_%d" % int(d["id"])) and d["croquis"].values().all(func(k): return Jeu.a_couleur(k)))

func _conseil_pays() -> String:
	if Jeu.fait("cadenas") and not Jeu.fait("porte_nord"):
		if Jeu.geste("coup"): return "Le cadenas ! Tu sais lever ton pinceau, maintenant. Va lui dire bonjour, à la porte du nord !"
		return "Du charbon sur la porte, et des traces noires sur la place... Il y a quelqu'un, là-bas, près du marché. Allons lui parler."
	if not Jeu.fait("porte_nord"): return "Il y a eu un courant d'air, tout à l'heure. Un vrai, avec de l'herbe dedans. Ça venait du bourg. Rentrons voir !"
	if not Jeu.fait("grandpays"): return "La porte du nord est ouverte ! Elle est entre la Galerie et le théâtre. Allez, viens, viens, viens !" if monde.nom != "grandpays" else "Regarde-moi tout ça !"
	if monde.region == "collines" and not Jeu.pigment("vert"): return _conseil_vert()
	if monde.nom == "mine" and not Jeu.pigment("rouge"): return _conseil_rouge()
	if monde.region == "grandpays":
		if not Jeu.geste("carte"): return "Il y a quelqu'un en haut de la crête, avec une table pleine de papiers. Allons lui parler, je n'aime pas me perdre."
		if Parcelles.etat("riviere") != "bleu" and Habitants.trouves("sienne") < 1: return "Ce grand trou sec, c'était une rivière. Sur la table de Sienne, tout en haut de la crête, elle est en papier. Avec un peu de bleu dessus... On essaie ?"
		if Habitants.trouves("sienne") < 2: return "Les fanions rouges, sur les hauteurs, ce sont les tables de Sienne. De là-haut, on voit mieux où aller. Et on peut peindre !"
	if Jeu.pigment("vert"): return "Il nous manque le rouge. La Mine est à l'est du Grand Pays, au pied de la montagne pliée. Suis la flèche rouge !"
	if Jeu.pigment("rouge"): return "Il nous manque le vert. Les Collines sont à l'ouest du Grand Pays, au bout de la forêt des crayons. Suis la flèche verte !"
	return "Le vert à l'ouest, dans les Collines. Le rouge à l'est, dans la Mine. Du vert, ça fait grimper. Du rouge, ça fait planer. À toi de voir !"

# un des deux pigments du pays : le premier, ou le second ?
func _carte_pays(titre: String, seul: String) -> void:
	if not deux_couleurs(): await monde.ui.cartes([titre, seul], true); return
	Jeu.faire("chapitre2")
	await monde.ui.cartes(["Le jaune, le bleu, le vert, le rouge. Au bourg, quelqu'un crie déjà : « Plus haut, la guirlande ! »"], true)

# ------------------------------------------------------------------ Fusain, le rival
func fusain(f: Course) -> void:                       # il propose la course
	_debut()
	Jeu.son("parle", 0.8)
	var p := f.global_position; var d := (h.global_position - p) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	var cote := d.cross(Vector3.UP)
	plan(p + d * 3.4 + cote * 2.0 + Vector3(0, 1.7, 0), p + Vector3(0, 1.05, 0))
	if not Jeu.fait("fusain_parle"):
		await dit([["fusain", "Alors c'est toi. Le brouillon qui met de la couleur partout.", "decide"], ["plume", "Eh ! Et toi, alors ? Tu es tout noir, et tu bouges ! Quelle couleur il te manque ?"],
			["fusain", "Aucune. Je n'en ai jamais eu. Elle a dit « plus tard », et puis elle a pris une autre feuille."], ["fusain", "Moi, c'est Fusain. Je trace mon chemin tout seul : une planche, je saute dessus, j'en trace une autre."],
			["fusain", "Et derrière moi, ça s'efface. Personne n'a jamais suivi jusqu'au bout."]])
		if not Jeu.fait("porte_nord"): await dit([["plume", "Et le cadenas, sur la porte ? C'est toi ?"], ["fusain", "Il est réussi, hein ? Pas de trou pour la clé. Pas de clé non plus."],
			["fusain", "Derrière, c'est grand. Les brouillons s'y perdent. Suis-moi jusqu'en haut, et je te montre comment ça s'efface."]])
		Jeu.faire("fusain_parle")
	else: await dit([["fusain", ["Encore toi. Tu veux retomber ?", "Tiens. Le brouillon.", "J'ai retaillé mon bâton. Tu viens ?"][f.ratees % 3]]])
	var r: int = await monde.ui.choix("fusain", "Alors ? Tu me suis, ou tu regardes ?", ["Je te suis !", "Plus tard"])
	if r != 0: await dit([["fusain", "C'est ça. Va colorier tes maisons."]]); _fin(); return
	_fin()
	monde.cam.derriere()
	f.ratees = 0
	f.commence(0)
	Jeu.message.emit("Suis Fusain ! Ses planches s'effacent derrière lui", 3.0)

func fusain_perdu(f: Course) -> void:                 # on est tombé : on repart du dernier toit, ou on arrête
	_debut()
	Jeu.son("parle", 0.8)
	await dit([["fusain", ["Les brouillons, ça tombe toujours.", "Tu regardes tes pieds. Regarde où tu vas.", "Saute avant le bord, pas après !", "Bon... je vais tracer un peu plus épais. Juste un peu."][mini(f.ratees - 1, 3)]]])
	Jeu.partie["etapes"]["fusain_chutes"] = int(Jeu.partie["etapes"].get("fusain_chutes", 0)) + 1
	if int(Jeu.partie["etapes"]["fusain_chutes"]) >= 4 and not Jeu.geste("coup"):      # (la porte ne doit bloquer personne : il finit par le montrer quand même)
		await _le_coup([["fusain", "Bon. Arrête de tomber, ça fait du bruit, et je n'ai pas toute la journée."], ["fusain", "Donne ton pinceau. Non, garde-le. Regarde."]])
		await dit([["fusain", "La course, elle, n'est pas finie. J'ai quelque chose pour toi, là-haut. Si tu arrives."]])
	var r: int = await monde.ui.choix("fusain", "On arrête là ?", ["Encore !" if f.depart == 0 else "Encore ! (depuis le toit)", "J'arrête"])
	await monde.ui.rideau(1.0, 0.4)
	if r == 0:
		var k: int = Course.DEPARTS[f.depart][0]; var but := Course.point(Course.DEPARTS[f.depart][1])
		var o := Course.point(k) if k >= 0 else Vector3(10.4, 0.1, -3.2)
		h.placer(o + Vector3.UP * 0.15, atan2(but.x - o.x, but.z - o.z))
		f.commence(f.depart)
	else: f.arrete()
	_fin()
	monde.cam.derriere()
	await monde.ui.rideau(0.0, 0.4)

func fusain_suivi(f: Course) -> void:                 # il ne s'y attendait pas
	_debut()
	Jeu.faire("fusain1")
	h.vh = Vector3.ZERO; h.v = 0.0
	var p := f.global_position; var c := Course.point(Course.fin())
	h.placer(c + Vector3(0.75, 0.1, 0.3), atan2(p.x - c.x - 0.75, p.z - c.z - 0.3))
	f.global_position = c + Vector3(-0.75, 0, -0.3)
	plan(c + Vector3(2.2, 1.9, 4.6), c + Vector3(-0.1, 1.0, 0))
	await attend(0.8)
	await dit([["fusain", "..."], ["fusain", "Tu cours de travers. Tu sautes de travers. Et tu es là quand même."], ["plume", "Il est fâché, ou il est content ?"],
		["fusain", "Tiens. J'ai trouvé ça dans une gouttière. C'est plein de couleurs, moi, ça ne me sert à rien."]])
	for e in get_tree().get_nodes_in_group("eclats"): if e.condition == "fusain1": e.global_position = c + Vector3(-0.7, 1.3, -0.75); e.reset_physics_interpolation()
	if not Jeu.geste("coup"): await _le_coup([["fusain", "Et ton pinceau... Tu le traînes par terre, comme un balai. C'est agaçant à regarder."], ["plume", "Il peint très bien, par terre !"]])
	await dit([["fusain", "On se reverra. Et ce jour-là, je n'attendrai pas."]])
	f.disparait()
	await attend(0.9)
	_fin()
	monde.cam.derriere()

func _le_coup(l: Array) -> void:                     # la leçon de Fusain
	await dit(l + [["fusain", "Un pinceau, ça se lève. Le poignet, pas le bras. Et là : tac. Ça marque un mur, une porte, une tête. Ne me remercie pas."]])
	await cadeau("coup")
	if not Jeu.fait("porte_nord"): await dit([["fusain", "Le cadenas, c'est du charbon. Un bon coup, et ça tombe en poussière. Voilà. Maintenant, tu sais tout ce que je sais."], ["fusain", "Presque tout."]])

# --- la deuxième rencontre : le duel de pinceaux, au-dessus du gouffre de la Mine
func fusain_duel(f: Duel) -> void:
	_debut()
	Jeu.son("parle", 0.8)
	var p := f.global_position; var d := (h.global_position - p) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	plan(p + d * 3.4 - d.cross(Vector3.UP) * 2.4 + Vector3(0, 1.7, 0), p + d * 0.6 + Vector3(0, 1.05, 0))
	if f.forge and not Jeu.fait("soufflets"):
		if not Jeu.fait("duel_parle"):
			await dit([["fusain", "Tiens. Le brouillon. C'est toi, tout ce vent ?"], ["plume", "Fusain ! Pousse-toi, on rallume la forge !", "content"], ["fusain", "Non."]])
			f.modele.geste = ""; Jeu.son("saut", 0.7, 0.6)
			await dit([["fusain", "Le noir que j'ai sur moi, il vient d'un four comme celui-là. C'était une branche de saule. On a fermé la porte, et on a attendu."],
				["plume", "...Oh.", "triste"], ["fusain", "Le rouge, ça prend tout. Après, il reste de la poussière. Alors on la laisse dormir."],
				["plume", "Mais il fait tout noir ! Et sans la forge, pas de rouge, et sans rouge...", "inquiet"], ["fusain", "Le noir, c'est très bien."],
				["fusain", "On va régler ça comme des gens qui dessinent. Au-dessus du trou, là-bas, je trace un sol. Des pavés vides. Moi je les noircis, toi tu les colories."],
				["fusain", "Celui qui en a le plus quand la craie est usée a raison. Le premier à deux manches. Si c'est toi, je me pousse."]])
			Jeu.faire("duel_parle")
		else:
			f.modele.geste = ""
			await dit([["fusain", ["Je n'ai pas bougé. Je n'ai pas changé d'avis non plus.", "Mon bâton est taillé. Et le tien ?", "Tu es têtu. Bon. Je vais courir un peu moins vite. Un peu."][mini(f.ratees, 2)]]])
	elif not Jeu.fait("duel_parle"):
		await dit([["fusain", "Tiens. Le brouillon. Tu as mis du rouge partout, là-bas. Ça me pique les yeux."], ["plume", "C'est une forge ! C'est fait pour être rouge !"],
			["fusain", "C'est fait pour être dessiné. Un trait autour, et c'est fini. Vous, vous remplissez. Pour quoi faire ?"],
			["plume", "Pour que ce soit chaud, tiens !"], ["fusain", "..."], ["fusain", "Je vais tracer un sol, là, au-dessus du trou. Des pavés vides. Moi je les noircis, toi tu les colories."],
			["fusain", "Celui qui en a le plus quand la craie est usée a raison. Le premier à deux manches."]])
		Jeu.faire("duel_parle")
	else: await dit([["fusain", "Encore un tour ?" if Jeu.fait("fusain2") else ["Tu veux encore avoir tort ?", "Mon bâton est taillé. Et le tien ?", "Bon. Je vais courir un peu moins vite. Un peu."][mini(f.ratees, 2)]]])
	var r: int = await monde.ui.choix("fusain", "On joue ?", ["On joue !", "Plus tard"])
	if r != 0: await dit([["fusain", "C'est ça. Va te laver les mains."]]); f.modele.geste = "assis" if f.forge and not Jeu.fait("soufflets") else ""; _fin(); return
	await monde.ui.rideau(1.0, 0.4)
	_fin()
	f.pose_arene()
	f.commence()
	Jeu.musique("combat")
	await monde.ui.rideau(0.0, 0.4)
	if not Jeu.fait("duel_aide"):
		Jeu.faire("duel_aide")
		Jeu.message.emit("%s : colorier.   Fais le tour d'un trou : il se remplit tout seul !" % Jeu.touche("peindre"), 4.5)

func fusain_manche(f: Duel, gagne: bool) -> void:       # la craie est usée : on compte
	scene = true
	await attend(0.6)
	if not is_instance_valid(f): scene = false; return   # (on a quitté la Mine entre-temps)
	f.points[0 if gagne else 1] += 1
	Jeu.message.emit("%d pavés contre %d. %s" % [f.combien[0], f.combien[1], "Manche gagnée !" if gagne else "Manche pour Fusain."], 2.6)
	Jeu.son("cadeau" if gagne else "coince", 1.1 if gagne else 0.8)
	h.modele.geste = "salue" if gagne else ""
	await attend(2.4)
	h.modele.geste = ""
	if not is_instance_valid(f): scene = false; return
	if f.points[0] < 2 and f.points[1] < 2:
		scene = false
		f.manche += 1
		await monde.ui.rideau(1.0, 0.3)
		if is_instance_valid(f): f.prepare()
		await monde.ui.rideau(0.0, 0.3)
		return
	var fini: bool = f.points[0] >= 2
	await monde.ui.rideau(1.0, 0.4)
	if not is_instance_valid(f): scene = false; return
	f.arrete()
	Jeu.musique(monde.air())
	h.placer(f.place + Vector3(-1.5, 0.2, 1.0), 0.0)
	h.cap = atan2(f.place.x - h.global_position.x, f.place.z - h.global_position.z)
	h.controle = true
	if fini: await fusain_duel_gagne(f)
	else: await fusain_duel_perdu(f)

func fusain_duel_perdu(f: Duel) -> void:
	f.ratees += 1
	_debut()
	var p := f.place
	plan(p + Vector3(1.6, 1.8, 3.6), p + Vector3(-0.5, 1.0, 0.2))
	await monde.ui.rideau(0.0, 0.4)
	await dit([["fusain", ["Tu vois. Un trait, c'est tout ce qu'il faut.", "Tu cours après moi. Colorie, au lieu de me suivre.", "Moi, je ne sais pas remplir. Si tu fais le tour, toi, ça se remplit. C'est agaçant."][mini(f.ratees - 1, 2)]]])
	_fin()
	monde.cam.derriere()

func fusain_duel_gagne(f: Duel) -> void:
	_debut()
	var p := f.place
	if f.forge and not Jeu.fait("soufflets"):
		Jeu.faire("fusain2")
		await _la_forge(f)
		await _baton_de_fusain()
		await _duel_range()
		return
	plan(p + Vector3(1.6, 1.8, 3.6), p + Vector3(-0.5, 1.0, 0.2))
	await monde.ui.rideau(0.0, 0.4)
	if Jeu.fait("fusain2"):
		await dit([["fusain", "Bon. Encore toi. Je m'entraîne, c'est tout."]])
	else:
		Jeu.faire("fusain2")
		await dit([["fusain", "..."], ["fusain", "J'ai fait tout le tour. Toi, tu as fait le milieu."], ["fusain", "Dis. Le rouge... Ça fait quoi, quand on en a ?"],
			["plume", "C'est comme quand on court, et qu'on s'arrête, et que les joues chauffent !"], ["fusain", "...Je n'ai pas de joues. Juste un trait, là où elles seraient."],
			["fusain", "Tiens. Je te prête mon deuxième bâton. Si tu dois vraiment remplir, au moins, fais-le avec de la poussière."]])
		Pinceaux.trouve("fusain")
		h.modele.habille()
		Jeu.son("cadeau")
		h.modele.tenue = 2.4
		await attend(1.2)
		await dit([["fusain", "Et ne le perds pas."]])
		Habitants.donner({"pot": 1}, monde)
	_duel_range()
func _duel_range() -> void:
	_fin()
	monde.cam.derriere()
	Jeu.sauver()
	if h.modele.tenue > 0.0: monde.ui.nouveau("Un pinceau pour la collection", "Le bâton de Fusain", "Pour en changer : le carnet, page Affaires", Pinceaux.TOUS["fusain"]["quoi"])

# --- la troisième rencontre : la poursuite d'ombres, dans les Coulisses
func fusain_ombre(f: Poursuite) -> void:
	_debut()
	Jeu.son("parle", 0.8)
	var p := f.global_position; var d := (h.global_position - p) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	plan(p + d * 3.4 - d.cross(Vector3.UP) * 2.2 + Vector3(0, 1.7, 0), p + d * 0.6 + Vector3(0, 1.05, 0))
	if not Jeu.fait("poursuite_parle") and not Jeu.a_couleur("violet"):
		await dit([["plume", "Fusain ! Tu l'as vue, toi aussi ? Garance !"], ["fusain", "Je la vois toutes les nuits."], ["plume", "TOUTES LES... Et tu ne nous as rien dit ?!", "decide"],
			["fusain", "Vous ne m'avez rien demandé. Vous vouliez courir. Et remplir des carreaux."], ["plume", "Elle est partie où ?"],
			["fusain", "Il y a un endroit que je ne montre à personne. On y va par terre. Couché dans son ombre."], ["plume", "Mais Ocre ne sait pas faire ça !", "inquiet"], ["fusain", "Son ombre n'a pas de bord. Elle fuit."]])
		var hp := h.global_position
		plan(hp - d.cross(Vector3.UP) * 2.7 - d * 1.5 + Vector3(0, 2.1, 0), hp - d * 0.45 + Vector3(0, 0.30, 0))
		f.modele.geste = "peint"
		await attend(0.5)
		Jeu.son("gratte", 1.2)
		f.prete_contour()
		Formes.particules(monde.lieu, h.global_position + Vector3.UP * 0.2, Rival.CHARBON, 18, 3.0, 0.11)
		await attend(0.7)
		f.modele.geste = ""
		await dit([["fusain", "Voilà. Un contour. Je te le prête : ça tient jusqu'au bout du chemin, pas plus."], ["fusain", "Si une lumière t'attrape, tant pis pour toi."]])
		Jeu.faire("poursuite_parle")
	elif not Jeu.fait("poursuite_parle"):
		await dit([["fusain", "Tu as du violet, maintenant. La couleur des ombres."], ["plume", "Il sait se coucher dans la sienne ! Presque aussi bien que toi !"],
			["fusain", "Moi, je ne me couche pas dedans. Je me suis levé, un jour, c'est tout."], ["plume", "Et qu'est-ce que tu fais là, dans le noir ?"],
			["fusain", "Il y a un endroit que je ne montre à personne. ...Si tu me suis jusqu'au bout, tu le verras. Si une lumière t'attrape, tant pis pour toi."]])
		Jeu.faire("poursuite_parle")
	else: await dit([["fusain", ["Tu reviens. Tu veux vraiment voir ?", "Les lumières tournent toujours pareil. Regarde-les, avant.", "Ma trace glisse. Reste dessus."][f.ratees % 3]]])
	var loin := f.k > 0
	var r: int = await monde.ui.choix("fusain", "Tu me suis ?", ["Je te suis !", "On reprend où on en était", "Plus tard"] if loin else ["Je te suis !", "Plus tard"])
	if r == (2 if loin else 1):
		await dit([["fusain", "Ça attendra. Ça a l'habitude."]])
		f.efface_contour()
		_fin(); return
	_fin()
	if r == 0: f.ratees = 0
	f.commence(f.k if r == 1 else 0)
	Jeu.message.emit("Suis l'ombre de Fusain ! %s (tenir) : se coucher dans la tienne" % Jeu.touche("bas"), 3.6)

func fusain_ombre_perdue(f: Poursuite) -> void:       # trop loin : il attend, on repart du dernier point de passage
	_debut()
	Jeu.son("parle", 0.8)
	await dit([["fusain", ["Tu marches. Les ombres, ça ne marche pas : ça glisse.", "La lumière, attends qu'elle passe. Moi, j'attends aussi.", "Reste sur ma trace. Le charbon, ça glisse.", "Bon. Je vais ralentir un peu. Ne le dis à personne."][mini(f.ratees - 1, 3)]]])
	var r: int = await monde.ui.choix("fusain", "On arrête là ?", ["Encore !", "J'arrête"])
	await monde.ui.rideau(1.0, 0.4)
	_fin()
	if r == 0: f.commence(f.k)
	else: f.arrete()
	monde.cam.derriere()
	await monde.ui.rideau(0.0, 0.4)

func fusain_loge(f: Poursuite) -> void:                # au bout, il y a la loge de Garance, et une feuille
	_debut()
	h.vh = Vector3.ZERO; h.v = 0.0
	await monde.ui.rideau(1.0, 0.3)
	f.range_tout()
	var c := Vector3(-35.0, 0, 2.0)
	var pf := c + Vector3(0.13, 0, -1.17); var po := c + Vector3(-0.7, 0, 0.88); var pe := c + Vector3(-1.9, 0, -1.5)      # lui, Ocre, la feuille
	f.global_position = pf; f.cap = atan2(pe.x - pf.x, pe.z - pf.z); f.regarde = false; f._avant = Vector3.INF
	h.placer(po + Vector3.UP * 0.08, atan2(pe.x - po.x, pe.z - po.z))
	var d := (po - pf).normalized(); var l := d.cross(Vector3.DOWN)                                                         # de lui vers Ocre, et de côté
	var large := func(): plan((pf + po) * 0.5 + l * 3.1 + Vector3(0, 1.55, 0), (pf + po) * 0.5 + Vector3(0, 0.62, 0))
	var visage := func(x: float): plan(pf + d * x + l * x * 0.42 + Vector3(0, 1.25, 0), pf + Vector3(0, 0.98 - x * 0.16, 0))
	var fe := Poursuite.Feuille.new()
	monde.lieu.add_child(fe)
	fe.global_position = pe; fe.rotation.y = atan2(1.9, 1.8)
	plan(c + Vector3(3.3, 2.0, 1.2), c + Vector3(-1.1, 0.55, -0.7))
	await monde.ui.rideau(0.0, 0.4)
	await attend(0.6)
	await dit([["plume", "Mais... c'est la loge de Garance ! C'est là que tu vas, toutes les nuits ?", "surpris"], ["fusain", "Chut. Regarde. C'est tout."]])
	var n := fe.global_transform.basis.z.normalized()
	var feuille := func(): plan(pe + n * 2.25 + Vector3(0, 1.25, 0), pe + Vector3(0, 1.0, 0))
	feuille.call()
	await attend(0.8)
	await dit([["plume", "Oh. C'est toi, sur la feuille !", "surpris"], ["plume", "Il y a un mot, en bas, de son écriture. « Fusain. À finir. Lui faire des joues. »"]])
	f.regarde = true
	visage.call(1.75)
	await dit([["fusain", "Elle a dit « plus tard ». Alors j'ai attendu.", "triste"], ["fusain", "Au bout d'un moment, j'ai dit que la couleur, c'était sale. C'est plus facile à dire que « j'attends »."],
		["plume", "..."], ["plume", "Ocre a un pinceau, tu sais."], ["fusain", "Je sais. Pourquoi tu crois que je cours toujours devant lui, et jamais trop loin ?"]])
	var r: int = await monde.ui.choix("fusain", "Alors ? Tu sais faire des joues ?", ["Des joues roses", "Des joues orange", "Tu es fini comme ça"])
	Jeu.partie["choix"]["fusain"] = r
	Jeu.faire("fusain3")
	large.call()
	h.cap = atan2(pf.x - po.x, pf.z - po.z)
	h.modele.tenue = 2.0; h.modele.geste = "peint"
	await attend(0.9)
	h.modele.geste = ""
	Jeu.son("splotch", 1.3, 0.6)
	if r < 2:
		f.joues()
		Formes.particules(monde.lieu, f.global_position + Vector3.UP * 1.1, [Color("ff7f86"), Color("ff9a3c")][r], 26, 3.0, 0.10)
		visage.call(1.25)
		await attend(0.8)
		await dit([["fusain", "..."], ["fusain", "Ça chauffe."], ["plume", ["Elles sont roses ! Roses comme quand on a couru !", "Elles sont orange ! On dirait deux petits soleils !"][r]], ["fusain", "C'est comme ça tout le temps, vous ? Et vous arrivez à dormir ?"]])
	else:
		fe.fini()
		feuille.call()
		await attend(1.0)
		await dit([["plume", "Ocre a barré « À finir ». Il a écrit : « Fini. »", "decide"]])
		visage.call(1.25)
		await dit([["fusain", "Fini.", "content"], ["fusain", "Je n'avais pas pensé que c'était permis.", "content"], ["plume", "Il pleure ? Ça fait des traits plus foncés. C'est joli."]])
	large.call()
	await dit([["fusain", "Tiens. C'était coincé derrière la feuille. Je le gardais pour le jour où elle reviendrait."], ["fusain", "C'est toi qui es venu."]])
	Jeu.son("cadeau")
	Habitants.donner({"pot": 1}, monde)
	if not Jeu.pigment("violet"):
		await dit([["plume", "Et Garance ? Elle n'est pas là. Son lit est encore tiède...", "triste"], ["fusain", "Elle dort là. Presque tout le temps. Ce soir, elle est sortie si vite qu'elle a oublié quelque chose, sur l'oreiller."],
			["plume", "Quoi donc ?"], ["fusain", "Un rêve. Je n'y touche pas. Un trait, ça ne dort pas : je ne saurais pas quoi en faire."],
			["fusain", "Toi, tu pourrais y entrer. Mais pas avec mon contour. Il te faut une ombre à toi. Une vraie. Une violette."]])
	# dehors, devant la tente : l'éclat, et le contour qui s'en va
	await monde.ui.rideau(1.0, 0.3)
	f.modele.geste = ""; f.regarde = true
	var o := c + Vector3(8.4, 0, -0.6)
	h.placer(o + Vector3.UP * 0.08, PI / 2)
	f.global_position = o + Vector3(1.0, 0, -1.7); f.cap = atan2(-1.0, 1.7); f._avant = Vector3.INF
	plan(o + Vector3(3.0, 1.9, 3.4), o + Vector3(0.3, 0.8, -0.7))
	await monde.ui.rideau(0.0, 0.4)
	if Poursuite.contour:
		await attend(0.3)
		Formes.particules(monde.lieu, h.global_position + Vector3.UP * 0.15, Rival.CHARBON, 24, 2.4, 0.11)
		Jeu.son("gratte", 0.8, 0.6)
		f.efface_contour()
		await attend(0.5)
	await dit(([] if Jeu.pigment("violet") else [["fusain", "Ça y est, il s'efface. Je t'avais prévenu."], ["fusain", "En s'enfuyant, elle a décroché deux voiles, sur la scène. Bleu, rouge... Les mélanges, c'est ton métier. Pas le mien."]])
		+ [["fusain", "Je passerai peut-être au bourg. Ne remplis pas tout d'ici là."]])
	f.disparait()
	await attend(0.9)
	await _les_voiles()
	_fin()
	monde.cam.derriere()
	Jeu.sauver()

func _les_voiles() -> void:                            # ils descendent des cintres
	var ve: Node3D = get_tree().get_first_node_in_group("voiles")
	if ve == null or Jeu.pigment("violet"): return
	vol(vue(Vector3(5, 5.5, 13.0), Vector3(0, 3, -4)), vue(Vector3(0.5, 4.6, 12.0), Vector3(0, 3, -4)), 5.0)
	await attend(0.5)
	ve.sort()
	await attend(1.8)
	await dit([["plume", "Les voilà ! Deux voiles tout blancs. La lumière passe à travers..."], ["plume", "Et si on en peignait un en bleu, et l'autre en rouge ?", "decide"]])

func fusain_ami(f: Rival) -> void:                    # au bourg, après
	_debut()
	Jeu.son("parle", 0.8)
	var p := f.global_position; var d := ((h.global_position - p) * Vector3(1, 0, 1)).normalized()
	plan(p + d * 3.2 + d.cross(Vector3.UP) * 1.8 + Vector3(0, 1.6, 0), p + d * 0.4 + Vector3(0, 1.0, 0))
	var c := int(Jeu.partie["choix"].get("fusain", 2))
	if not Jeu.fait("fusain_ami"):
		Jeu.faire("fusain_ami")
		await dit([["fusain", "Je passais."], ["plume", "Tu es là depuis ce matin. Miel t'a vu."], ["fusain", "...Je passais lentement."],
			["fusain", ["Mimosa a dit que ça m'allait bien. Le rose. Je n'ai rien demandé.", "Les gens me disent bonjour. À cause des joues, je crois. L'orange, ça se voit de loin.", "Un petit pantin m'a demandé où étaient mes couleurs. J'ai dit : « Je suis fini. » Il a dit : « Ah, d'accord. »"][c]]])
	elif Jeu.fait("chapitre5") and not Jeu.geste("fixatif"):      # Sépia est passée : il a vu des peintures vieilles comme tout, et qui tiennent
		await dit([["fusain", "Le charbon, ça part au premier coup de manche. Tu le savais ?"], ["plume", "Toi, tu ne pars pas."],
			["fusain", "Parce que quelqu'un m'a soufflé dessus. Il y a longtemps, avec un petit flacon. Pour que je tienne."], ["fusain", "Elle avait oublié mes joues. Mais ça, elle ne l'avait pas oublié."],
			["fusain", "Le flacon est resté dans ma poche. Tes traits à toi, ils sèchent tout le temps. C'est agaçant à regarder. Tiens."]])
		await cadeau("fixatif")
	else:
		var l: Array = [["fusain", "Tes traits sont plus droits qu'avant. Un peu."], ["fusain", ["Quand je suis près de la forge, on ne voit plus la différence. Tout le monde est rose.", "Le soir, l'orange, c'est la couleur de tout. Je me fonds.", "Le noir, ça va avec tout. Lilas me l'a dit. Elle voulait que je lui vende l'idée."][c]],
			["fusain", "Si tu retrouves Garance... dis-lui que la feuille, ce n'est plus la peine. C'est fait."], ["fusain", "J'ai refait le tour des toits. Tout seul, c'est moins bien."]]
		await dit([l[_fusain_mot % l.size()]]); _fusain_mot += 1
	_fin()
	monde.cam.derriere()
var _fusain_mot := 0

# ------------------------------------------------------------------ le vert
func arrivee_collines() -> void:
	_debut()
	Jeu.faire("collines")
	var a := h.global_position
	var ch := Vector3(-118, 24, 28); var d := (a - ch) * Vector3(1, 0, 1)
	vol(vue(a + d.normalized() * 7.0 + Vector3.UP * 6.0, ch), vue(ch + d.normalized() * 58.0 + Vector3.UP * 12.0, ch), 8.0)
	await attend(2.0)
	await dit([["plume", "Les Collines ! Le plus vert de tous les tableaux. Enfin... d'habitude.", "content"], ["plume", "Tu vois cet arbre ? Garance l'a peint pour ses dix ans. Il n'a jamais arrêté de grandir."],
		["plume", "Et là-bas, au nord... des traces d'encre. De grosses traces. Quelqu'un est passé par ici avant nous."]])
	_fin()
	monde.cam.derriere()

func _conseil_vert() -> String:
	if Jeu.fait("roi"): return "Le bassin, devant le Roi ! Il y a un soleil gravé d'un côté, et une goutte de l'autre. Un soleil, c'est jaune... Peins les deux pierres !"
	var n := ObjetsQ.terriers()
	if n == 3: return "On a ses trois trésors ! On va les lui rapporter, au nord. Il sera content. ...Non ?"
	if not Jeu.fait("roi_vu"): return "Les grosses traces vont vers le nord, derrière le grand chêne. Cinq pattes... Je me demande qui a cinq pattes."
	for x in [[0, "Il y a un terrier à l'ouest, juste derrière le grand chêne. Il y fait noir comme dans un encrier. Un peu de jaune devant l'entrée, et on y verrait clair !"],
		[1, "Un terrier est bouché par une grosse pierre, à l'est, derrière la colline. On ne peut pas la porter. Mais sur du bleu, tout glisse !"],
		[2, "Une petite tache court d'un trou à l'autre, au sud, derrière la ferme. Peins du jaune sur sa route : elle n'osera plus passer."]]:
		if not Jeu.fait("terrier_%d" % x[0]): return x[1]
	return ""

# un trésor de plus
func atelier_offert() -> void:                         # tout est retrouvé, partout : la clé de l'atelier
	Jeu.faire("atelier_offert"); Jeu.reglages["atelier"] = true
	_debut()
	var a := Vector3(sin(h.cap), 0, cos(h.cap)); var p := h.global_position
	h.modele.geste = "surpris"
	plan(p + a * 3.0 + a.cross(Vector3.UP) * 1.3 + Vector3.UP * 1.7, p + Vector3.UP * 1.0)
	monde.plume.but = p + a * 0.9 - a.cross(Vector3.UP) * 0.7 + Vector3.UP * 1.5
	await dit([["plume", "Attends... Compte avec moi. Plus un éclat, plus une perle, plus un seul coin oublié.", "surpris"], ["plume", "Il ne manque plus rien. Nulle part ! Tu as TOUT retrouvé !", "content"],
		["plume", "Alors tiens. C'est la toute dernière clé. Elle n'ouvre pas une porte... elle ouvre l'atelier. L'endroit où ce monde se fabrique."], ["plume", "Là-bas, tout est permis. Même voler sans moi !"]])
	monde.ui.banniere("La clé de l'atelier", Color("6d5a55"), "L'atelier est dans le menu de pause")
	Jeu.son("cadeau"); Jeu.sauver()
	_fin()

func terrier_vide(k: int) -> void:
	var n := ObjetsQ.terriers()
	_debut()
	var a := Vector3(sin(h.cap), 0, cos(h.cap)); var p := h.global_position
	h.modele.geste = "surpris"
	plan(p + a * 3.0 + a.cross(Vector3.UP) * 1.3 + Vector3.UP * 1.7, p + Vector3.UP * 1.0)
	monde.ui.nouveau("Un trésor du Roi" if Jeu.fait("roi_vu") else "Un trésor caché", ["Une pelote", "Un crayon mâchouillé", "Une pantoufle"][k], "%d / 3" % n, "")
	await attend(0.6)
	var l: Array = [["plume", ["De la laine, toute mordillée. Et il y a des traces de pattes partout autour. Cinq par cinq.", "Un vieux crayon, plein de traces de dents. Regarde, il y a un « G » gravé dessus. C'est celui de Garance !",
		"La pantoufle de Garance ! Elle la cherche depuis des années. Tous les matins, elle saute sur un pied."][k]]]
	if n == 3: l.append(["plume", "Et de trois ! " + ("On va les lui rapporter. Il sera content. ...Non ?" if Jeu.fait("roi_vu") else "Suivons les traces, vers le nord. Je veux savoir à qui c'est.")])
	await dit(l)
	_fin()
	monde.cam.derriere()

# la première rencontre : il ne se lève même pas
func roi_dort(r: Node3D) -> void:
	_debut()
	var p := r.global_position
	var d := (h.global_position - p).normalized()
	plan(p + d * 9.0 + Vector3(2.5, 2.2, 0), p + Vector3(0, 1.8, 0))
	await _roi_qui()
	await dit([["roi", "La source du vert, je me suis assis dessus. Elle est à moi. Et je ne bougerai pas. JAMAIS."], ["plume", "Il est plus lourd qu'une colline... On ne le poussera pas, celui-là.", "inquiet"],
		["roi", "Et pas la peine de chercher mes trois trésors, dans mes trois terriers ! Vous ne les trouverez pas. Bonne nuit."]])
	Jeu.faire("roi_vu")
	r.mode = "dort"; r.t = 0.0
	plan(h.global_position + d * 3.2 + d.cross(Vector3.UP) * 1.2 + Vector3.UP * 1.8, h.global_position + Vector3.UP * 1.2)
	await dit([["plume", "...Ocre. Il vient de nous dire qu'il a trois trésors. Dans trois terriers.", "surpris"], ["plume", "Et regarde par terre : il a laissé des traces de pattes partout !"]])
	_fin()
	monde.cam.derriere()
	Jeu.message.emit("Trois terriers à trouver, dans les Collines", 3.5)

func _roi_qui() -> void:
	await dit([["roi", "MMMH. Qui marche sur mon herbe ?", "peur"], ["roi", "Un pinceau. Un PINCEAU ! C'est avec ça qu'elle m'a barré. Deux traits, et hop, à la corbeille !"],
		["roi", "Moi, le tout premier chien qu'elle ait dessiné ! Bon, d'accord, j'ai cinq pattes et pas de museau. Et alors ?"]])

func roi_defi(r: Node3D) -> void:
	_debut()
	var p := r.global_position
	var d := (h.global_position - p).normalized()
	plan(p + d * 9.0 + Vector3(2.5, 2.2, 0), p + Vector3(0, 1.8, 0))
	if not Jeu.fait("roi_vu"): await _roi_qui()
	if not Jeu.fait("roi_leve"):
		Jeu.son("murmure", 0.6, 0.5)
		await dit([["roi", "MMMH ? Ça sent la laine. Ça sent le vieux crayon. Ça sent... LA PANTOUFLE ?!", "surpris"], ["plume", "On te rapporte tes trésors ! On a pensé que..."],
			["roi", "MES TRÉSORS ! C'est tout ce qui me reste d'elle ! On ne touche pas à MES TRÉSORS !", "peur"]])
		monde.cam.secoue(0.5); Jeu.son("pilon", 0.6)
		await dit([["plume", "Il s'est levé ! Mais il ne sent pas les coups, et le jaune ne lui fait rien...", "inquiet"], ["plume", "Regarde ta palette, Ocre. Entre le jaune et le bleu, il y a un « ? ». Je crois que c'est le moment d'essayer !"]])
		Jeu.faire("roi_leve")
	else: await dit([["roi", "Encore toi ? MMMH !", "decide"]])
	Jeu.faire("roi_vu")
	_fin()
	if Jeu.couleurs_a_soi().has("jaune"): h.couleur = "jaune"
	h.remplir()
	h.remplir_pots()
	Jeu.musique("combat")
	r.commence()

func roi_battu(r: Node3D) -> void:
	_debut()
	Jeu.couper_musique(0.5)
	var p: Vector3 = r.depart
	h.placer(p + Vector3(-1.4, 0.3, 8.6), PI)
	h.modele.geste = "surpris"
	plan(p + Vector3(2.6, 0.9, 12.5), p + Vector3(0, 8.0, 0))
	await attend(1.7)
	await dit([["plume", "Il s'envole ! OCRE ! Il s'envole ! C'est ton vert qui a fait ça !", "surpris"]])
	h.modele.geste = ""
	r._ami()                                          # il retombe à côté de la source, et il y reste
	var q: Vector3 = r.global_position
	r.global_position = q + Vector3.UP * 14.0
	r.vy = -18.0
	plan(q + Vector3(4.6, 2.6, 7.4), q + Vector3(-1.2, 1.2, 0))
	await attend(0.75)
	r.global_position = q
	Jeu.son("pilon", 0.6); monde.cam.secoue(0.5)
	Formes.poussiere(monde.lieu, q)
	await attend(0.9)
	await dit([["roi", "Ouh là. OUH LÀ. J'ai vu le verger. J'ai vu le bourg. J'ai vu mon coussin, d'en haut !", "oh"], ["roi", "...Encore ! Non. Pas encore. Attends que mon ventre redescende."],
		["roi", "Et tu ne m'effaces pas ? ...Elle, elle m'aurait effacé."], ["plume", "Personne ne va t'effacer. Regarde-moi : je suis un bout de tableau déchiré, et je vole très bien."],
		["roi", "Hmm. Je l'aime bien, ce petit pli. Et tu m'as RAPPORTÉ mes affaires. D'habitude, on les jette."]])
	h.modele.geste = "salue"
	await attend(0.8)
	var f: Node3D = get_tree().get_first_node_in_group("fontaine_verte")
	if f:                                             # là où il était assis, le bassin sort de terre
		var c := f.global_position
		vol(vue(c + Vector3(6, 5.5, 12.5), c + Vector3(0, 0.8, 0)), vue(c + Vector3(2, 6.5, 11.5), c + Vector3(0, 0.6, 0)), 9.0)
		await attend(0.8)
		await f.sort()
		await dit([["roi", "Ah. Voilà. Ça me chatouillait, aussi."], ["roi", "Il n'y a jamais eu de vert dans le sol, tu sais. Il y a du jaune d'un côté, du bleu de l'autre. Et moi, j'étais assis au milieu."]])
		for s in f.sources: Jeu.faire(s.cle()); s._eveille(false)
		await dit([["plume", "Du jaune... et du bleu... C'est ce que tu as fait par terre, Ocre ! Exactement pareil !", "emerveille"], ["roi", "Et si tu la retrouves, dis-lui que son premier chien garde ses collines."]])
		while not (f.arrive[0] and f.arrive[1]): await get_tree().process_frame
	Habitants.donner({"pot": 1}, monde)
	scene = false                                     # (le bassin prend la suite : melange())
	if f == null or Jeu.pigment("vert"): _fin(); monde.cam.derriere(); Jeu.musique(monde.air())

# --- le Grand Buvard (chapitre 5)
func tampon_defi(t: Node3D) -> void:
	_debut()
	monde.couches.met(3)                               # (sur le blanc, tout ce qu'on peint se voit)
	Jeu.couper_musique(0.4)
	var p: Vector3 = t.global_position
	var c: Vector3 = t.depart
	h.placer(c + Vector3(0, 0.3, 6.4), PI)
	plan(p + Vector3(3.2, 1.5, 8.6), p + Vector3(0, 1.7, 0))
	await attend(0.5)
	if not Jeu.fait("tampon_vu"):
		await dit([["tampon", "...Soif.", "inquiet"], ["tampon", "SOIF ! Qui est là ? Tu as de la couleur sur toi. Je la SENS.", "peur"],
			["plume", "Un tampon buvard ! Garance en avait un sur son bureau, pour sécher ses lettres. Mais pas si... si GRAND."],
			["tampon", "J'ai bu tout le blanc que j'ai pu. TOUT. Et plus j'en bois, plus j'ai soif. Donne-moi de la couleur !"]])
		plan(p + Vector3(-1.8, 2.8, 9.8), p + Vector3(0, 1.8, 0))
		t.bulle.montre([Jeu.POTS[0]])
		t.montre = true
		await dit([["plume", "Tape dessus, ça ne lui fait rien : il est bien trop sec. Regarde plutôt la bulle au-dessus de sa tête. C'est la couleur qu'il veut."],
			["plume", "Peins-la par terre, et laisse-le rouler dessus. Et quand il sera plein... boum !"]])
		Jeu.faire("tampon_vu")
	else: await dit([["tampon", "SOIF !"]])
	_fin()
	monde.cam.derriere()
	h.remplir()
	h.remplir_pots()
	Jeu.musique("combat")
	t.commence()

func tampon_battu(t: Node3D) -> void:
	_debut()
	Jeu.couper_musique(0.5)
	await attend(1.6)
	await monde.ui.rideau(1.0, 0.35)                   # (on se retrouve au milieu de la place, pas dans un coin)
	var p: Vector3 = t.depart
	t.global_position = p
	t.cap = 0.25
	h.placer(p + Vector3(-1.5, 0.3, 4.6), PI - 0.3)
	plan(p + Vector3(3.4, 1.9, 8.2), p + Vector3(-0.4, 1.1, 1.0))
	t._ami()
	await monde.ui.rideau(0.0, 0.35)
	await dit([["tampon", "...Hic. Oh. OH ! C'est fini. Je n'ai plus soif !", "content"],
		["tampon", "La nuit où elle a versé le blanc, j'étais sur son bureau. J'ai voulu l'arrêter. C'est mon métier, de boire ce qui déborde."],
		["tampon", "J'ai bu, j'ai bu, j'ai bu. Mais il y en avait plus que moi. Et après, je ne savais plus m'arrêter."],
		["plume", "Alors c'est pour ça ! C'est pour ça que le blanc est si mince, ici. C'est pour ça qu'on peut le gratter ! C'est toi qui as bu le reste !"],
		["tampon", "Ah bon ? ...Ça a servi, alors."]])
	t.cap = 0.0
	t.ventre = 0.62
	plan(p + Vector3(4.7, 0.9, 1.5), p + Vector3(0.6, 0.35, 0))
	await dit([["plume", "Attends... Il y a de l'écriture, sur ton ventre.", "curieux"],
		["tampon", "C'est une lettre. Elle l'a séchée sur moi, ce soir-là. Mais elle est à l'envers. Je n'ai jamais pu la lire."],
		["plume", "À l'envers ? Facile ! Je me plie là, et là... et moi aussi, je suis à l'envers. Alors :"],
		["plume", "« Chère Sépia. Ce soir, j'éteins tes lampes. Ce n'est pas ta faute. C'est moi qui ne sais pas finir. »"],
		["plume", "« Un jour, je reviendrai les rallumer. Gardez-moi un peu de pain. »"]])
	Jeu.son("murmure", 1.0, 0.5)
	await attend(0.8)
	t.cap = 0.25
	t.ventre = 0.0
	plan(p + Vector3(3.4, 1.9, 8.2), p + Vector3(-0.4, 1.1, 1.0))
	await dit([["tampon", "...Elle ne l'a jamais envoyée ?"], ["plume", "Non. Il n'y a que toi qui l'as."],
		["tampon", "Alors je reste là. Comme ça, ceux qui savent lire à l'envers pourront la lire."],
		["tampon", "Tiens, petit pinceau. Un coin de mon papier. Autour de tes bocaux, il gardera tout ce qui déborde."]])
	Habitants.donner({"pot": 1}, monde)
	await monde.ui.rideau(1.0, 0.7)
	t.s_installe()
	h.placer(t.global_position + Vector3(-2.3, 0.3, 2.5), 2.39)
	_fin()
	monde.cam.derriere()
	await monde.ui.rideau(0.0, 0.7)
	monde.cam.derriere()
	Jeu.musique(monde.air())

func _tampon() -> void:
	if Jeu.fait("garance_rentree") or Jeu.fait("chapitre6"): await dit([["tampon", "Elle est venue. Elle a relu sa lettre, avec un miroir. Elle a ri, et puis elle s'est mouchée dans mon coin gauche."], ["tampon", "Et elle a ajouté un mot. À l'endroit, cette fois : « Me voilà. »"]])
	elif Jeu.fait("chapitre5"): await dit([["tampon", "Muscade est montée lire la lettre. Elle avait apporté un miroir, et un bout de pain."], ["tampon", "Elle a pleuré sur moi. Ce n'est pas grave : j'ai tout bu."]])
	else: await dit([[["tampon", "Assieds-toi, si tu veux. Je me balance tout seul."], ["tampon", "Les manivelles de l'horloge ? Elles tournent, maintenant ! Pardon. J'étais assis sur le mécanisme."]][randi() % 2]])

func _roi() -> void:
	if not Jeu.fait("roi"):
		var n := ObjetsQ.terriers()
		await dit([["roi", ["MMMH. Je dors. Ma pelote dort, mon crayon dort, ma pantoufle dort. Chacun dans son terrier.", "MMMH... Tu sens la poussière de terrier, toi. Pourquoi tu sens la poussière de terrier ?", "MMMH ? Il manque quelque chose... Non. J'ai dû rêver."][mini(n, 2)]]])
	elif not Jeu.pigment("vert"): await dit([["roi", "Ton vert ? Fais-le toi-même ! Du jaune sur le soleil, du bleu sur la goutte. Je te regarde."]])
	elif not Jeu.a("eclats", "collines", 5): await dit([["roi", "Tu vois la pierre haute, au sud de chez moi ? Un tapis de feuilles ne suffit pas."], ["roi", "Il faut tomber dessus de tout son poids. Moi, je sais faire ça très bien."]])
	else: await dit([["roi", "MMMH. Belle journée. Tu sais que l'herbe, c'est meilleur dehors que dedans ?"]])

func _pistache() -> void:
	if not Jeu.fait("pistache"):
		await dit([["pistache", "Mes fleurs ! Elles me répondent ! Bon, elles disent surtout qu'elles ont soif."], ["pistache", "Tu as retrouvé le vert ? Alors réveille le gros bourgeon, sur la butte derrière chez moi. Il saute jusqu'à mon verger."],
			["pistache", "Oui, mon verger flotte. Garance avait oublié de dessiner la colline en dessous. On s'y fait."]])
		Jeu.faire("pistache")
	elif not Jeu.a("eclats", "collines", 4): await dit([["pistache", "De bourgeon en bourgeon, tu arriveras à l'île du haut. Garde bien le saut appuyé !"]])
	else: await dit([["pistache", "Les pommes du verger volant sont les plus légères du monde. Forcément."]])

func _apres_vert() -> void:
	monde.plume.saute_a(h.global_position + Vector3(1.6, 2.4, 1.0))
	vol(vue(Vector3(20, 18, -24), Vector3(0, 6, -50)), vue(Vector3(34, 40, 70), Vector3(0, 8, 0)), 8.0)
	h.controle = false
	await attend(6.5)
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	await dit([["plume", "Ça sent l'herbe ! Tu sens ? Moi non, je n'ai pas de nez. Mais ça se voit !"], ["plume", "Pistache doit être réveillé. Sa ferme est ici, au sud-est."],
		["roi", "Dis, petit pli... Pourquoi elle efface tout ce qu'elle rate ?"], ["plume", "...Je ne sais pas. Elle ne m'a jamais raconté."]] + ([["plume", "Allez, au bourg ! Carmin attend ses guirlandes."]] if deux_couleurs() else []))
	await _carte_pays("Le vert est revenu", "Mais à l'autre bout du pays, sous la montagne pliée, quelque chose gronde et fume.")

# ------------------------------------------------------------------ le rouge, puis le chapitre 3
func _compte(debut: String, n: int) -> int: return range(n).filter(func(i): return Jeu.fait("%s_%d" % [debut, i])).size()
func soufflets() -> int: return _compte("soufflet_mine", 3)
func papiers() -> int: return _compte("papier_bourg", 5)
func lampions() -> int: return _compte("brasero_fete", 3)

func _conseil_rouge() -> String:
	if not Jeu.pigment("rouge"):
		if Jeu.fait("soufflets"): return "La forge ronfle ! Le pigment brille juste devant."
		if soufflets() == 3: return "Fusain est assis devant la forge, au fond de la Mine. Il n'a pas l'air de vouloir bouger. Sur ses pavés, fais le tour d'un trou, et il se remplit tout seul !"
		if monde.nom == "mine" and not Jeu.fait("wagonnet"): return "Le wagonnet attend à la gare, juste devant l'entrée. Saute dedans, et va tout droit !"
		if monde.nom == "mine" and not Jeu.fait("lampe_mine") and randf() < 0.5: return "On n'y voit rien ! Le wagonnet jaune éclaire loin. Et du jaune au pied d'une lampe, ça l'allume pour de bon."
		for x in [[0, "Le premier soufflet est dans la galerie noire, à l'ouest. Peins le wagonnet en jaune : il voit clair, et il prend les voies à la lampe jaune."],
			[1, "Un soufflet nous attend de l'autre côté du lac. Peins le wagonnet en bleu avant l'aiguillage, et fonce : il saute par-dessus l'eau !"],
			[2, "Le dernier est en haut du puits, à l'est. En jaune dans le tunnel, puis vite, un coup de bleu : la voie bleue monte en spirale, et le grand tremplin est tout au bout !"]]:
			if not Jeu.fait("soufflet_mine_%d" % x[0]): return x[1]
	if not Jeu.fait("blanc_bourg"): return "Carmin doit être réveillée ! Rentrons au bourg, je veux voir sa tête."
	if not Jeu.fait("bourg_sauve"): return "Il reste %d murs de papier, du côté du couchant. Le rouge les brûle. Approche, et peins !" % (5 - papiers())
	if not Jeu.fait("fete"): return "La montgolfière est près de l'arcade, à l'entrée du bourg. En route pour la Fête !"
	for x in [[0, "Au tape-taches, ne regarde pas la tache : regarde sa couleur ! La violette craint le jaune, l'orange craint le bleu, la verte craint le rouge, et la rouge craint le vert."],
		[1, "Le marteau : il faut tomber de haut. Très haut. Un peu de vert à côté du plateau, tu rebondis en gardant le saut appuyé, et une fois là-haut, tu te laisses tomber dessus !"],
		[2, "Les palets : trace un chemin bleu qui contourne la barrière. Le palet le suit ! Mais il file encore un peu après, alors arrête ton trait avant le rond."]]:
		if not Stands.gagne(x[0]) and Stands.ouvert(x[0]): return x[1]
	if Stands.gagnes() < 3: return "Il reste un lampion éteint%s. Du rouge, et hop, son stand s'ouvre !" % (", devant le chapiteau" if not Stands.ouvert(2) else ", près de l'entrée")
	if not (Jeu.fait("roue_rouge") and Jeu.fait("roue_jaune")): return "La roue est entière ! Des quartiers rouges, des quartiers jaunes : à toi de peindre."
	if not Jeu.a_couleur("orange"): return "Tape dans la roue, et garde-la bien lancée ! Si des taches s'y collent, un coup de pinceau. Ou un grand trait rouge devant : ça les brûle, elles reculent."
	if not Jeu.fait("chapitre3"): return "La mèche est en haut du mât, devant le manège. Prends l'orange, vise, et envoie une étincelle !"
	return "Le rouge ouvre des chemins partout : un braséro au jardin, un près du lac de la Vallée, un mur de papier dans les Collines... Il nous reste des éclats à trouver !"

func _vol_puis_ocre(a: Transform3D, b: Transform3D, d: float) -> void:
	vol(a, b, d)
	await attend(d - 1.0)
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))

func arrivee_mine() -> void:
	_debut()
	Jeu.faire("mine")
	vol(vue(Vector3(9, 5.0, 112), Vector3(2, 1.5, 94)), vue(Vector3(7.5, 3.2, 104), Vector3(3, 1.0, 88)), 6.0)
	await attend(1.6)
	await dit([["plume", "La Mine de Cristal. D'habitude, on entend le marteau de Carmin jusqu'ici."], ["plume", "Et d'habitude, on y voit.", "inquiet"]])
	vol(vue(Vector3(-30, 13, 30), Vector3(8, 0, -6)), vue(Vector3(-22, 10, 26), Vector3(6, 4, -14)), 9.0)
	await dit([["plume", "C'est la forge qui donne la lumière, tout au fond. Garance y faisait cuire son rouge. Elle s'est éteinte, et le reste avec."],
		["plume", "Il lui faut de l'air. Trois soufflets, je crois : un dans la galerie noire, un de l'autre côté du lac, un tout en haut du grand puits. Saute dessus de tout ton poids !"]])
	plan(Vector3(7.8, 2.4, 100.5), Vector3(3.9, 0.9, 96.5))
	await dit([["plume", "C'est loin, tout ça. Heureusement, regarde : quelqu'un a laissé un wagonnet !", "emerveille"],
		["plume", "On saute dedans, on va tout droit. Et si tu lui donnais un coup de pinceau ? Les lampes des aiguillages ont chacune leur couleur...", "malin"]])
	_fin()
	monde.cam.derriere()

func soufflet() -> void:
	var n := soufflets()
	Jeu.message.emit("Un soufflet reprend !   %d / 3" % n, 2.5)
	if n < 3 or Jeu.fait("soufflets"): return
	_debut()
	await attend(1.0)
	monde.poser_genre("duel")
	var l := OmniLight3D.new()                            # le temps de la scène, juste de quoi deviner
	l.light_color = Color(0.72, 0.78, 1.0); l.omni_range = 15.0; l.light_energy = 3.0; l.position = Vector3(3, 12.2, -83)
	monde.lieu.add_child(l)
	vol(vue(Vector3(9, 12.2, -79), Vector3(0, 10.2, -96)), vue(Vector3(4.2, 9.1, -82.5), Vector3(0, 8.6, -91)), 6.0)
	await attend(1.0)
	for i in 3:                                          # la forge tousse
		Jeu.son("soufflet", 0.8 + 0.1 * i, 0.9)
		Formes.poussiere(monde.lieu, Vector3(0, 8.4, -92), 12)
		Formes.particules(monde.lieu, Vector3(0, 8.8, -92.6), Color("ffb45a"), 7, 4.0, 0.08, 0.7)
		await attend(0.75)
	await dit([["plume", "L'air arrive ! Allez, la forge, allez... Pourquoi elle ne prend pas ?", "curieux"],
		["plume", "Attends. Il y a quelqu'un d'assis juste devant. Quelqu'un de tout noir.", "surpris"]])
	l.queue_free()
	_fin()
	monde.cam.derriere()

# Fusain a perdu, il se pousse : la forge se rallume enfin
func _la_forge(f: Duel) -> void:
	var p := f.place
	h.placer(p + Vector3(-1.1, 0.2, 2.6), 0.0); h.cap = PI
	f.global_position = p + Vector3(1.3, 0, 4.2); f.place = f.global_position; f.cap = PI; f.regarde = false
	plan(p + Vector3(5.6, 3.0, 9.0), p + Vector3(0, 2.0, -1.0))
	await monde.ui.rideau(0.0, 0.5)
	await dit([["fusain", "Vas-y. Allume. Je me mets derrière. ...C'est juste pour voir si tu te brûles."]])
	vol(vue(Vector3(7.5, 10.6, -79), Vector3(0, 9.6, -96)), vue(Vector3(4.5, 9.4, -83), Vector3(0, 9.8, -96)), 5.0)
	await attend(0.8)
	Jeu.son("soufflet", 0.7)
	await attend(0.7)
	Jeu.faire("soufflets")
	Jeu.son("feu", 0.6)
	monde.cam.secoue(0.4)
	monde.jour_doux(2.6)
	Formes.particules(monde.lieu, Vector3(0, 9.7, -93), Color("ff9a3c"), 40, 9.0, 0.2)
	await attend(1.7)
	await dit([["plume", "Elle se rallume ! Et regarde ce qui sort du four !", "emerveille"]])
	vol(vue(Vector3(-34, 20, -26), Vector3(4, 2, 8)), vue(Vector3(-36, 14, 24), Vector3(8, 2, -6)), 5.0)
	ObjetsQ.toutes_les_lampes(monde)
	await attend(3.6)
	# le feu lui prête des joues, le temps d'une phrase
	var q := f.global_position
	h.placer(q + Vector3(-1.5, 0.1, 0.5), 0.0); h.cap = atan2(1.5, -0.5)
	f.create_tween().tween_method(func(k): f.modele.peau.mine("feu_joues", k), 0.0, 1.0, 0.9)
	plan(q + Vector3(-0.9, 1.75, -2.5), q + Vector3(-0.45, 0.98, 0.1))
	await attend(0.6)
	await dit([["plume", "Fusain ! Tes joues !", "surpris"], ["fusain", "Je n'ai pas de joues. Juste un trait, là où elles seraient."],
		["plume", "Si, là ! C'est le feu qui te les prête !", "content"], ["fusain", "..."], ["fusain", "C'est chaud."],
		["fusain", "Et je n'ai pas brûlé."]])
	f.create_tween().tween_method(func(k): f.modele.peau.mine("feu_joues", k), 1.0, 0.0, 6.0)      # (il s'éloigne du feu : elles s'en vont)

func _baton_de_fusain() -> void:
	await dit([["fusain", "J'ai fait tout le tour. Toi, tu as fait le milieu. Dis... Ça fait quoi, quand on en a tout le temps, du rouge ?"],
		["plume", "C'est comme quand on court, et qu'on s'arrête, et que les joues chauffent !"], ["fusain", "..."],
		["fusain", "Tiens. Je te prête mon deuxième bâton. Si tu dois vraiment remplir, au moins, fais-le avec de la poussière."]])
	Pinceaux.trouve("fusain")
	h.modele.habille()
	Jeu.son("cadeau")
	h.modele.tenue = 2.4
	await attend(1.2)
	await dit([["fusain", "Et ne le perds pas."]])
	Habitants.donner({"pot": 1}, monde)

func _apres_rouge() -> void:
	h.controle = false
	await _vol_puis_ocre(vue(Vector3(12, 15.2, -77), Vector3(0, 10.2, -97)), vue(Vector3(-30, 13, 28), Vector3(6, 2, -8)), 7.0)
	await dit([["plume", "Tout ce rouge ! J'ai chaud aux plis. Pas trop près du four, hein, je suis en papier."], ["plume", "Carmin doit être debout, maintenant. Et si Carmin est debout, il y aura une fête. Elle ne sait rien faire doucement !"]]
		+ ([["plume", "Rentrons au bourg !"]] if deux_couleurs() else [["plume", "Mais une fête sans feuilles aux guirlandes, ça ne ressemble à rien. Il nous faut le vert. Il est à l'autre bout du pays."]]))
	await _ruban()
	await _carte_pays("Le rouge est revenu", "Mais les collines sont encore blanches, et des traces d'encre mènent vers le nord.")

# la queue de Plume, c'était un ruban : au crayon, il était raide comme un trait ; en rouge, il tient quelqu'un
func _ruban() -> void:
	if Jeu.fait("ruban"): return
	var a := Vector3(sin(h.cap), 0, cos(h.cap)); var c := a.cross(Vector3.UP)
	var p := h.global_position
	var devant := p + a * 1.15 + Vector3.UP * 1.45
	monde.plume.but = devant
	plan(p + a * 1.5 - c * 3.4 + Vector3.UP * 1.7, p + a * 0.5 + Vector3.UP * 1.1)
	await attend(0.9)
	await dit([["plume", "Attends. Ça tire, derrière. Ocre, regarde ma queue !", "surpris"]])
	Jeu.faire("ruban")
	Jeu.son("retrouve", 1.1, 0.8)
	Formes.particules(monde.lieu, devant - a * 0.2, TEINTES["rouge"], 22, 3.0)
	vol(vue(p + a * 1.9 - c * 1.9 + Vector3.UP * 1.9, devant), vue(p + a * 1.5 - c * 2.3 + Vector3.UP * 1.5, devant - Vector3.UP * 0.1), 5.0)
	await attend(1.6)
	await dit([["plume", "Ce n'était pas une queue. C'était un ruban ! Au crayon, il était raide comme un trait. En rouge, il est redevenu tout doux.", "emerveille"],
		["plume", "Et il y a une boucle, là, au bout. Et une autre. Juste à la taille de tes mains."]])
	h.modele.geste = "surpris"
	monde.plume.but = p + Vector3.UP * 2.0
	plan(p + a * 3.4 - c * 1.6 + Vector3.UP * 1.3, p + Vector3.UP * 1.35)
	await attend(0.7)
	h.modele.geste = "tient"
	monde.plume.tient = true
	Jeu.son("sangle")
	await attend(1.5)
	await dit([["plume", "Je ne savais voler que pour moi. Je n'aurais jamais osé te porter : j'avais trop peur de te lâcher.", "content"],
		["plume", "Maintenant, je ne peux plus. On est attachés, toi et moi."]])
	monde.plume.tient = false
	h.modele.geste = ""
	monde.plume.but = null

# le Blanc revient : la moitié du bourg s'efface (aucun éclat n'est perdu)
const BLANC := [3.0, 9.0, 15.0, 22.0, 30.0]
func poser_blanc() -> void:
	Jeu._g("blanc", Vector4(-1, 0, BLANC[mini(4, papiers())], 1) if monde.nom == "bourg" and Jeu.fait("blanc_bourg") and not Jeu.fait("bourg_sauve") else Vector4.ZERO)

func retour_du_blanc() -> void:
	_debut()
	monde.plume.saute_a(h.global_position + Vector3(2, 3, 2))
	vol(vue(Vector3(3, 8, 24), Vector3(-1, 3, 0)), vue(Vector3(1.5, 4.4, 15), Vector3(-2, 3, -2)), 9.0)
	await attend(1.6)
	await dit([["carmin", "Plus haut, la guirlande ! PLUS HAUT ! Ah, Ocre ! C'est toi qui m'as réveillée ? Je te dois une fière chandelle !", "rit"], ["mimosa", "On prépare la Fête Foraine. Trois cents brioches ! Ou quatre cents, j'ai perdu le compte."],
		["carmin", "La montgolfière est cousue. Il ne lui manque que du feu, et on s'envole tous !"]])
	Jeu.couper_musique(0.8)
	Jeu.son("vent")
	vol(vue(Vector3(20, 15, 26), Vector3(-14, 2, 0)), vue(Vector3(24, 21, 30), Vector3(-14, 0, 0)), 6.0)
	monde.cam.secoue(0.5)
	await attend(1.0)
	create_tween().tween_method(func(k): Jeu._g("blanc", Vector4(-1, 0, k, 1)), 72.0, BLANC[0], 0.05 if Jeu.vite else 3.4).set_trans(Tween.TRANS_SINE)
	await attend(3.8)
	await dit([["mimosa", "Le ciel... Il est tout blanc, du côté du lac !", "inquiet"]])
	await monde.ui.blanc(1.0, 0.9)
	Jeu.faire("blanc_bourg")
	monde.charger("bourg", "galerie")
	h.controle = false
	h.placer(h.global_position + Vector3(0, 0.3, 3.2), PI)
	var p := h.global_position
	plan(p + Vector3(1.6, 1.9, 4.6), p + Vector3(-0.5, 1.3, 0))
	Jeu.musique("gris")
	await monde.ui.blanc(0.0, 1.4)
	await dit([["plume", "Il est revenu. Le Blanc est revenu ! La moitié du bourg...", "peur"], ["plume", "Attends. Les maisons que tu as repeintes, elles tiennent bon ! Il ne peut pas effacer ce que TU as peint."],
		["plume", "Et ces grands murs, là-bas, c'est du papier. Moi, je sais ce qui fait peur au papier. Il y en a cinq : prends ton rouge !"]])
	_fin()
	h.couleur = "rouge"
	h.remplir()
	h.remplir_pots()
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
	await dit([["carmin", "Il a reculé ! Tu l'as fait reculer ! Ha !", "rit"], ["carmin", "La montgolfière est sauvée. J'y vais la première, je chauffe les manèges. Rejoins-moi : elle est près de l'arcade, à l'entrée du bourg !"],
		["plume", "Tu sais ce que je me demande ? Il est arrivé juste quand tout le monde riait. Comme s'il avait peur que ce soit réussi."]])
	Habitants.donner({"vie": 1}, monde)                 # (le deuxième)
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
	await dit([["plume", "La Fête Foraine ! Elle flotte au-dessus des nuages. Garance disait que c'était plus joyeux comme ça.", "emerveille"], ["carmin", "Te voilà ! Les manèges tournent, la roue aussi. Mais mes trois lampions refusent de s'allumer. Et un stand sans lampion, c'est un stand fermé."],
		["carmin", "Le pire, c'est les lots. J'ai mis ma roue des couleurs en lots. Un quartier dans chaque stand."], ["plume", "Tu as découpé ta roue ?", "surpris"], ["carmin", "Ça faisait rêver ! Et puis personne ne gagne jamais."],
		["plume", "Trois lampions, un peu de rouge... et trois quartiers à gagner. Ocre, on va lui faire une surprise."]])
	_fin()
	monde.cam.derriere()

func brasero_allume() -> void:                          # un lampion : son stand s'ouvre
	if monde.nom != "fete": return
	for s in get_tree().get_nodes_in_group("stands"): if s.ouvert() and s.ampoules.get_shader_parameter("lueur") < 0.5: s.ouvre()

# un quartier de gagné : il se décroche, il traverse la Fête, et il reprend sa place sur la roue
func quartier(s: Node3D) -> void:
	while scene or monde.occupe: await get_tree().process_frame
	_debut()
	var r: Node3D = Stands.roue(monde)
	var p: Vector3 = s.lot.global_position
	var f: Vector3 = s.lot.get_parent().global_basis.z.normalized()
	h.placer(h.global_position, h.cap); h.figer()
	vol(vue(p + f * 5.6 + Vector3(0, 0.7, 0), p + Vector3(0, -0.1, 0)), vue(p + f * 4.6 + Vector3(0, 0.3, 0), p + Vector3(0, 0.5, 0)), 2.4)
	await attend(0.8)
	Jeu.son("pigment")
	var q: Node3D = Stands.quart(Stands.pales())[0]
	monde.lieu.add_child(q)
	q.global_position = p + Vector3(0, -0.3, 0); q.scale = Vector3.ONE * 0.62
	s.lot.visible = false
	var tw := create_tween().set_parallel()
	tw.tween_property(q, "position", q.position + Vector3(0, 5.0, 0) + f * 1.5, 0.05 if Jeu.vite else 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(q, "rotation:z", q.rotation.z + 9.0, 0.05 if Jeu.vite else 1.5).set_ease(Tween.EASE_IN)
	await tw.finished
	var c: Vector3 = r.roue.global_position; var b: Basis = r.global_basis
	vol(vue(c + b * Vector3(2.4, 0.9, 6.8), c), vue(c + b * Vector3(1.2, 0.3, 5.4), c), 3.4)
	q.position = c + b * Vector3(-3.0, 6.5, 3.0); q.rotation = Vector3(0, r.rotation.y, 0)
	tw = create_tween().set_parallel()
	tw.tween_property(q, "position", c + b * Vector3(0, 0, 0.3), 0.05 if Jeu.vite else 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(q, "scale", Vector3.ONE, 0.05 if Jeu.vite else 0.9)
	tw.tween_property(q, "rotation:z", TAU + PI / 2 * s.k + r.roue.rotation.z, 0.05 if Jeu.vite else 0.9)
	await tw.finished
	q.queue_free()
	r.remet(s.k)
	await attend(1.1)
	var n := Stands.gagnes()
	if n < 3: monde.ui.banniere("Un quartier de la roue !", TEINTES["jaune"], "%d / 3" % n)
	match s.k:
		0: await dit([["plume", "Huit sur huit ! La violette craint le jaune, l'orange craint le bleu, la verte et la rouge se craignent l'une l'autre... Je crois que je vais m'en souvenir !", "rit"]])
		1: await dit([["carmin", "Qui a fait DING ? Personne n'a jamais fait DING ! Je croyais que la cloche était collée !"]])
		2: await dit([["plume", "Pile dans le rond ! Il a suivi ton trait comme un petit train.", "rit"]])
	if n == 3:
		vol(vue(c + b * Vector3(-2.6, 1.6, 8.0), c + Vector3(0, -0.4, 0)), vue(c + b * Vector3(-1.0, 0.6, 6.4), c + Vector3(0, -0.3, 0)), 7.0)
		await dit([["carmin", "Trois lots sur trois ! On ne m'avait jamais fait ça. Il va falloir que j'en invente d'autres."], ["carmin", "Ma roue ! Entière ! Et toute pâle. Des quartiers rouges, des quartiers jaunes... Enfin, avant. Elle a déteint."],
			["carmin", "Quand elle tourne très vite, l'œil n'a pas le temps : il mélange tout seul. Peins-la, et tape dedans !"], ["plume", "Du rouge et du jaune... Le « ? » de ta palette ! Celui qui est entre les deux !"],
			["carmin", "Et garde un œil sur les côtés. Chaque fois que je la lance, il y a des taches qui accourent et qui se collent dessus. Elles veulent l'arrêter. Je n'ai jamais compris pourquoi."]])
	h.liberer()
	_fin()
	monde.cam.derriere()

func meche_allumee() -> void:
	if Jeu.fait("chapitre3") or scene: return
	await feu_artifice()

func _apres_orange() -> void:
	h.controle = false
	monde.plume.saute_a(h.global_position + Vector3(1.6, 2.4, 1.0))
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	var l := get_tree().get_nodes_in_group("freineuses")
	if not l.is_empty():                                     # elles étaient grises : l'orange leur rend leur vraie couleur, et c'est justement celle qu'elles craignent
		var r: Node3D = Stands.roue(monde)
		var c: Vector3 = r.roue.global_position
		plan(c + r.global_basis * Vector3(3.6, 0.5, 5.6), c + r.global_basis * Vector3(-0.3, -0.7, 0))
		for x in l: x.teindre(true)
		await dit([["plume", "Bleues ! Elles étaient BLEUES ! Voilà pourquoi elles avaient si peur que la roue tourne !", "surpris"]])
		for x in l:
			if is_instance_valid(x) and not x.is_queued_for_deletion(): x.guerit()
			await attend(0.22)
		await attend(0.7)
	plan(h.global_position + Vector3(2.6, 1.9, 3.8), h.global_position + Vector3(0.2, 1.2, 0))
	await dit([["carmin", "ORANGE ! Regarde-moi ça ! Allez, la mèche ! Elle est tout en haut du mât, devant le manège. Qui a eu cette idée ? ...C'est moi. Mais maintenant, tu as une étincelle qui vole !", "rit"]])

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
	await dit([["carmin", "Voilà ! ÇA, c'est une étincelle !", "emerveille"], ["plume", "Ocre... Tu as vu ? Quand la dernière fusée a éclaté, là-haut. Derrière le ciel."], ["plume", "Une ombre. Comme quelqu'un qui regarde, de l'autre côté d'une toile."]])
	Jeu.faire("chapitre3")
	await monde.ui.cartes(["Le rouge est revenu, et la fête avec lui. Mais derrière le ciel, quelqu'un a soupiré."], true)
	monde.heure("jour")
	h.placer(o, h.cap)
	Jeu.musique(monde.air())
	_fin()
	monde.cam.derriere()

func _carmin() -> void:
	if monde.nom != "fete" and not deux_couleurs(): await dit([["carmin", "J'ai dormi debout tout ce temps ? Avec le marteau à la main ? Merci de m'avoir rallumée, Ocre !"], ["carmin", "Je prépare une fête. Une GROSSE fête. J'ai le feu, j'ai le bruit... Il me manque du vert, pour les guirlandes. Tu vois quelqu'un qui en aurait ?"]])
	elif monde.nom != "fete": await dit([["carmin", "Regarde-moi ce papier, partout ! Donne-moi un briquet et je... Ah, tu as mieux. Vas-y, brûle-moi ça !"]])
	elif lampions() < 3: await dit([["carmin", "Trois lampions : deux par ici, un devant le chapiteau. Un coup de rouge dans chacun, et les stands ouvrent !"]])
	elif Stands.gagnes() < 3: await dit([["carmin", ["Mes lots ? Toujours pendus. Trois quartiers de roue. Personne ne gagne jamais, je te dis.", "Un quartier de gagné ! C'est la chance du débutant.", "Deux ! Bon. Je commence à transpirer."][Stands.gagnes()]]])
	elif not Jeu.a_couleur("orange"): await dit([["carmin", "Ma roue ! Du rouge d'un côté, du jaune de l'autre, et tape dessus jusqu'à ce qu'elle ronfle ! Et si des taches s'y collent, tape-les aussi !"]])
	elif not Jeu.fait("chapitre3"): await dit([["carmin", "La mèche est en haut du mât. Approche, saute, et lance ton étincelle. Et bouche-toi les oreilles !"]])
	elif not Jeu.a("eclats", "fete", 4): await dit([["carmin", "Tu vois le braséro, au bout du chemin de l'est ? On s'y élance, et on plane de ballon en ballon. Moi, je suis trop lourde."]])
	else: await dit([["carmin", "Une fête réussie, c'est une fête où il reste des miettes. Regarde : il y en a partout !"]])

func _vermeil() -> void:
	if await Puits.vermeil(monde): return
	var d: Array = get_tree().get_nodes_in_group("defi").filter(func(x): return not x.is_queued_for_deletion())
	if Jeu.fait("defi_ballons") or d.is_empty(): await dit([["vermeil", "Dix sur dix ! Tu m'as ruiné en ballons, toi. Bravo !"]]); return
	if d[0].reste > 0.0: await dit([["vermeil", "Ne me regarde pas, regarde les ballons !"]]); return
	await dit([["vermeil", "Approchez, approchez ! Dix ballons, quarante secondes ! Le pinceau, la tête, tout est permis !"], ["vermeil", "Prêt ? ...Partez !"]])
	d[0].commence()

# ------------------------------------------------------------------ chapitre 4 : derrière la toile
func projecteurs() -> int: return _compte("projecteur_coulisses", 3)
func mots() -> int: return _compte("mot_coulisses", 4)

func _conseil_violet() -> String:
	if not Jeu.pigment("violet"):
		if Jeu.total_eclats() < 24 and not Jeu.fait("coulisses"): return "Le rouge ouvre des chemins partout : un braséro au jardin, un près du lac de la Vallée, un mur de papier dans les Collines... Avec vingt-quatre éclats, le dernier voile tombera. On en a %d." % Jeu.total_eclats()
		if monde.nom != "coulisses": return "Le voile violet est tombé ! Allons voir ce qu'il y a derrière. Enfin... passe devant, toi."
		if Jeu.fait("ombre_vue") and not Jeu.fait("fusain3"):
			if not Jeu.fait("poursuite_parle"): return "Fusain est près de l'entrée, sous sa lanterne. Il a tout vu, j'en suis sûr ! Va lui parler."
			return "Fusain attend près de l'entrée. Avec son contour, tiens %s pour te coucher. Reste sur sa trace, et laisse passer les lumières !" % Jeu.touche("bas")
		if Jeu.fait("ombre_vue"): return "Les deux voiles, sur la scène ! Un en bleu, un en rouge. Et tape dessus pour les faire glisser l'un sur l'autre."
		for x in [[0, "Il y a un projecteur en haut du château de carton. Derrière, une treille nue monte jusqu'au toit : un peu de vert..."], [1, "Le projecteur de l'est est sur un échafaudage. Trop haut pour sauter. Mais il y a un poêle, pas loin : du rouge, et on plane !"],
			[2, "Un projecteur est tout en haut de la montagne de carton. Il y a un creux dans chaque crête : on passe de l'une à l'autre."]]:
			if not Jeu.fait("projecteur_coulisses_%d" % x[0]): return x[1]
	if monde.nom == "coulisses":
		if not Jeu.fait("reve"): return "La petite tente rayée, à l'ouest : sa loge. Prends le violet, accroupis-toi, et glisse-toi."
		return ["Elle a écrit quelque chose, tout près de l'entrée. On ne le voit qu'avec du violet.", "Il y a d'autres mots cachés. Regarde au dos de la grande toile.", "Des mots, encore... Sous la scène, peut-être ? Il y a une grille, dans le plancher.", "Plus qu'un mot. Tu as bien regardé dans la loge ?", "On a lu tous ses mots. Elle n'est pas fâchée contre nous, tu sais."][mini(4, mots())]
	if monde.nom == "reve":
		if not Jeu.fait("petite"): return "Il y a quelqu'un, là-bas, avec une lampe. Une petite fille !"
		if not Jeu.fait("chapitre4"): return "Le grand blanc est tout en haut, derrière la lune. Si quelque chose se réveille... on court, d'accord ?"
		return "C'est joli, chez elle, quand elle n'a pas peur."
	if not Jeu.fait("reve"): return "Sa loge est dans les Coulisses, à l'ouest. Je suis sûr qu'elle y dort !"
	if not Jeu.fait("chapitre4"): return "Retournons dans son rêve. L'oreiller est encore tiède."
	if not Jeu.fait("gratter"): return _conseil_livre()
	if not Jeu.fait("chapitre5") or monde.nom == "sepia": return _conseil_sepia()
	if not Jeu.fait("chapitre6"): return monde.finale.conseil()
	return "Avec du violet, il y a des choses à trouver au jardin, dans la Vallée et à la mine. Les ombres aussi ont leurs chemins !"

func arrivee_coulisses() -> void:
	_debut()
	Jeu.faire("coulisses")
	vol(vue(Vector3(1.5, 2.6, 41), Vector3(0, 4, 20)), vue(Vector3(0, 9, 34), Vector3(0, 4, 0)), 8.0)
	await attend(1.8)
	await dit([["plume", "On n'est pas dans le tableau. On est DERRIÈRE !", "surpris"], ["plume", "Les arbres sont en carton. Le ciel, là-haut, c'est un drap. Cousu à la main, même."]])
	vol(vue(Vector3(10, 11, 20), Vector3(0, 2, -8)), vue(Vector3(6, 7, 15), Vector3(0, 4, -12)), 7.0)
	await dit([["plume", "Et ça, c'est une scène. Il y a trois projecteurs autour : un sur le château, un sur la montagne, un sur l'échafaudage."], ["plume", "Avec un peu de jaune, on y verrait plus clair. Et toi, tu n'as pas l'impression qu'on nous regarde ?"]])
	_fin()
	monde.cam.derriere()

func projecteur() -> void:
	var n := projecteurs()
	Jeu.message.emit("Projecteurs allumés : %d / 3" % n, 2.5)
	monde.jour_doux(1.5)
	if n < 3 or Jeu.fait("ombre_vue"): return
	_debut()
	await attend(1.4)
	Jeu.couper_musique(0.8)
	var g: Node3D = get_tree().get_first_node_in_group("silhouette")
	g.visible = true
	var x0 := g.position.x
	vol(vue(Vector3(7, 4, 13), Vector3(0, 5, -14)), vue(Vector3(2.5, 3.6, 8), Vector3(0, 6, -14)), 8.0)
	await attend(2.6)
	await dit([["plume", "Ocre... Sur la toile. C'est ELLE.", "surpris"], ["voix", "...Non. Plus à gauche. Non, c'est raté. On recommence."], ["plume", "Garance ! GARANCE ! C'est nous !"]])
	create_tween().tween_property(g.corps, "rotation:y", 0.0, 0.05 if Jeu.vite else 0.5)
	await attend(1.0)
	await dit([["voix", "Ocre ? Ne regarde pas ! Il n'est pas fini. Il n'est pas... Oh, il ne sera jamais fini.", "triste"]])
	g.corps.rotation.y = -PI / 2
	create_tween().tween_property(g, "position:x", x0 - 13.0, 0.05 if Jeu.vite else 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Jeu.son("elan", 0.6)
	await attend(1.8)
	g.visible = false
	g.position.x = x0
	Jeu.faire("ombre_vue")
	Jeu.son("miroir", 0.8)
	plan(Vector3(3.4, 3.6, 7.5), Vector3(0, 2.4, 0))
	await attend(1.4)
	await dit([["plume", "Elle est partie. Personne ne l'a enlevée, alors ? Elle se cache ?", "triste"]])
	monde.poser_genre("poursuite")
	var f: Poursuite = null
	for x in get_tree().get_nodes_in_group("rival"): if x is Poursuite: f = x
	if f:
		var p := f.global_position
		vol(vue(p + Vector3(1.4, 3.2, -8.0), p + Vector3(0, 1.0, 0)), vue(p + Vector3(-0.9, 1.6, -3.3), p + Vector3(0, 0.95, 0)), 4.0)
		await attend(1.6)
		await dit([["plume", "Et là-bas, près de l'entrée... C'est Fusain ! Il a tout vu, lui aussi.", "surpris"], ["plume", "Regarde sa tête. Il n'est même pas étonné. Il SAIT où elle va !", "decide"]])
	_fin()
	monde.cam.derriere()
	Jeu.musique(monde.air())

func _apres_violet() -> void:
	h.controle = false
	await _vol_puis_ocre(vue(Vector3(16, 13, 16), Vector3(-10, 5, -6)), vue(Vector3(-4, 9, 16), Vector3(-24, 5, 2)), 7.0)
	await dit([["plume", "Même les ombres ont une couleur, maintenant. Je ne savais pas qu'il en manquait.", "curieux"], ["plume", "Et celle-là, elle est à toi ! Plus besoin du contour de Fusain. On retourne à la loge ? Sous le rideau, comme tout à l'heure." if Jeu.fait("fusain3") else "Elle est partie vers l'ouest. Il y a une petite tente, là-bas, avec de la lumière sous le rideau."]])

func decor_descendu() -> void:
	var n := _compte("levier_coulisses", 3)
	Jeu.message.emit("Décors descendus : %d / 3" % n if n < 3 else "Le soleil, la lune, le nuage : le ciel est complet !", 2.8)

# les mots de Garance (invisibles sans le violet)
const MOTS := ["« J'ai peint le ciel en dernier. J'avais peur de me tromper de bleu. »", "« Ce soir, ils dormaient tous. J'ai regardé leur monde, et je n'ai vu que mes erreurs. »",
	"« Les brouillons sont tombés de la corbeille. Je les entends pleurer sous la scène. Je n'ose pas descendre. »", "« Quand je dors, il est fini. Il est si beau. Et puis je me réveille. »"]
func mot(i: int, cle: String) -> void:
	_debut()
	Jeu.son("murmure")
	var neuf: bool = not Jeu.fait(cle)
	Jeu.faire(cle)
	await dit([["garance", MOTS[i]]])
	if neuf and i == 2: await dit([["plume", "Les taches... Ce sont ses brouillons. Elles ne sont pas méchantes, elles sont vexées."]])
	if neuf and i == 3: await dit([["plume", "Voilà pourquoi elle dort tout le temps.", "triste"]])
	_fin()
	if neuf: Jeu.message.emit("Mots cachés : %d / 4" % mots() if mots() < 4 else "Les quatre mots sont lus. Quelque chose brille, devant la loge...", 3.0)

func lit(o: Dictionary) -> void:
	if o["vers"] == "reve":
		_debut()
		if not FileAccess.file_exists("res://assets/niveaux/%s.json" % o["vers"]):
			await dit([["plume", "Sa loge. Son lit est encore tiède... Elle vient de partir."]])
			_fin()
			return
		if not Jeu.pigment("violet"): _fin(); return         # (on y est, mais avec le contour d'un autre)
		if not Jeu.fait("reve") and Jeu.fait("fusain3"):
			await dit([["plume", "Son lit est encore tiède. Elle n'est pas revenue."], ["plume", "Le rêve est toujours là, sur l'oreiller. Il brille un peu..."], ["plume", "On ne devrait pas. ...On y va ?"]])
		elif not Jeu.fait("reve"):
			await dit([["plume", "Sa loge. Son lit est encore tiède... Elle vient de partir."], ["plume", "Attends. Il est resté quelque chose sur l'oreiller. Un rêve ! Elle est sortie si vite qu'elle l'a oublié."], ["plume", "On ne devrait pas. ...On y va ?"]])
		_fin()
	monde.aller(o["vers"])

func arrivee_reve() -> void:
	_debut()
	Jeu.faire("reve")
	var r: Array = monde.infos["vues"]["arrivee"]
	vol(vue(_v(r[0]), _v(r[1])), vue(_v(r[2]), _v(r[3])), 9.0)
	await attend(2.0)
	await dit([["plume", "Alors c'est ça, qu'elle voit quand elle ferme les yeux ?", "emerveille"], ["plume", "Tout est léger, ici. Essaie de sauter, pour voir ! Moi, j'ai l'impression de savoir voler."], ["plume", "Il y a une petite lampe, là-bas. Quelqu'un dessine."]])
	_fin()
	monde.cam.derriere()
static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

# ------------------------------------------------------------------ chapitre 5 : le Livre animé
func _conseil_livre() -> String:
	if monde.nom != "livre": return "Le grand livre, à la Galerie ! Garance l'a écrit quand elle était petite. Saute sur les pages, comme dans une toile." if not Jeu.fait("livre") else "Le livre est toujours ouvert, à la Galerie. On n'a pas lu la fin !"
	var k: int = range(1, 7).filter(func(i): return Jeu.fait("page_livre_%d" % i)).size()
	return ["La languette dorée, au bout de la couverture. Un coup dessus, et la page se couche.",
		"Traverse la forêt : chaque haie a une porte, jamais au même endroit. Et il y a un étage, si tu grimpes sur les cubes, à droite.",
		"Saute de bateau en bateau, quand les vagues les rapprochent. La tirette rouge est sur l'autre rive.",
		"Peins chaque dessin de sa couleur, et il se lève. La légende est au début de la page. Ce qui est effacé, on le devine ! Et la languette est tout en haut.",
		"La languette est de l'autre côté de la roue. Il y a une porte dans chaque saison.",
		"La languette est en haut du plateau de carton, à gauche. Le dragon ondule : son écharpe est un escalier !",
		"Tout en haut de la tour, il y a une enseigne sous le blanc. Et la tirette, sur le toit d'une maison, fait sortir deux marches."][k]

func galerie_au_crayon() -> void: await Galerie.scene(self)        # (scripts/galerie.gd : les couleurs y entrent une par une)
func galerie_dernier_rond() -> void: await Galerie.scene_rond(self)
func le_lutrin() -> void:                                # le livre attendait, au milieu de la Galerie
	_debut()
	Jeu.faire("lutrin")
	vol(vue(Vector3(4.6, 3.6, 6.4), Vector3(0, 1.6, 0)), vue(Vector3(2.2, 3.0, 3.6), Vector3(0, 1.4, 0)), 6.0)
	await attend(1.6)
	await dit([["plume", "Un pupitre ! Il était sous le rond, tout ce temps. Il attendait que quelqu'un finisse.", "surpris"], ["plume", "Un livre. « Il était une fois une ville », par... Garance, sept ans et demi."],
		["plume", "La ville dont elle a perdu le nom ! C'est peut-être écrit dedans. Saute sur les pages !"]])
	_fin()
	monde.cam.derriere()
func lutrin() -> void:
	await dit([["plume", "« Il était une fois une ville », par Garance, sept ans et demi. Les lettres penchent, on dirait qu'elles courent."], ["plume", "On y entre comme dans une toile : saute dessus !"]] if not Jeu.fait("gratter")
		else [["plume", "Elle a ajouté un mot, à la dernière page. Sépia. L'encre est encore fraîche."]])

func arrivee_livre() -> void:
	_debut()
	Jeu.faire("livre")
	var r: Array = monde.infos["vues"]["arrivee"]
	vol(vue(_v(r[0]), _v(r[1])), vue(_v(r[2]), _v(r[3])), 9.0)
	await attend(2.0)
	await dit([["plume", "On est dans le livre ! Et le livre est posé... sur de l'encre. Partout. Ne tombe pas, ça ne part pas au lavage.", "emerveille"],
		["plume", "La page est debout, elle attend qu'on la tourne. Tu vois la languette dorée, au bout ? Donne-lui un bon coup !"]])
	_fin()
	monde.cam.derriere()

const PAGES := [[],
	[["plume", "« Il était une fois une forêt si épaisse que personne n'en voyait le bout. »"], ["plume", "Tout s'est déplié d'un coup ! C'est du carton, mais ça tient debout. Il y a même un étage."]],
	[["plume", "« Derrière la forêt, il y avait la mer. Et dans la mer, une baleine qui boudait. »"], ["plume", "Les bateaux suivent les vagues. Et sur l'autre rive, je vois une tirette rouge. Dans ces livres-là, quand on tire, quelque chose bouge toujours !"]],
	[["plume", "« Sur l'autre rive, il n'y avait rien. Alors quelqu'un dessina une ville. Mais elle n'avait qu'un crayon. »"], ["plume", "Cinq dessins, cinq numéros... Un coloriage ! La légende est à moitié effacée. Celles qui manquent, on les devinera."]],
	[["plume", "« La ville grandit. Un printemps, un été, un automne, un hiver. »"], ["plume", "Ça tourne ! Et au-dessus, ça tourne dans l'autre sens. J'ai la tête en papier mâché."]],
	[["plume", "« Un dragon vint. On lui offrit une écharpe, et il resta. »"], ["plume", "J'aime bien cette histoire. D'habitude, les dragons, on les chasse."]],
	[["plume", "« Et la ville s'appelait... »"], ["plume", "...Rien. La page est arrachée. Et tout est blanc. On dirait qu'elle a tout recouvert, maison par maison."], ["plume", "En haut de la tour, il y a une enseigne. Le nom est peut-être encore dessous !"]]]
func page_lue(k: int) -> void: await dit(PAGES[k])

func tirette(i: int) -> void:
	if i == 2:
		Jeu.message.emit("La baleine ouvre la gueule !", 2.5)
		if not Jeu.fait("baleine_vue"):
			Jeu.faire("baleine_vue")
			_debut()
			vol(vue(Vector3(15.5, 5.5, -45.0), Vector3(8.4, 0.6, -57.0)), vue(Vector3(14.0, 4.4, -47.0), Vector3(8.4, 0.4, -57.0)), 2.6)
			await attend(2.4)
			_fin()
			monde.cam.derriere()
	else: Jeu.message.emit("Deux marches sortent de la tour. Vite !", 2.5)

func cocottes() -> int: return range(8).filter(func(i): return Jeu.fait("cocotte_livre_%d" % i)).size()
func cocotte(i: int) -> void:
	Jeu.faire("cocotte_livre_%d" % i)
	var n := cocottes()
	Jeu.message.emit("Une cocotte en papier !   %d / 8" % n, 2.4)
	if n == 1: await dit([["plume", "Attrapée ! Elle s'est repliée toute seule, regarde. Il y en a sûrement d'autres dans le livre."], ["plume", "Elles filent quand on court. Mais accroupi, elles ne t'entendent pas venir."]])
	elif n == 8:
		await attend(0.6)
		await dit([["plume", "Huit ! Il y avait quelque chose d'écrit dessous. « Plier ici. Puis là. Puis mettre sur sa tête. »"]])
		Jeu.partie["achats"]["chapeau:papier"] = 1
		Jeu.partie["porte"]["chapeau"] = "papier"
		monde.heros.modele.habille()
		await cadeau("chapeau")

# --- Sépia
func arrivee_sepia() -> void:
	_debut()
	Jeu.faire("sepia")
	var r: Array = monde.infos["vues"]["arrivee"]
	vol(vue(Vector3(26, 46, 34), Vector3(0, 12, -30)), vue(Vector3(12, 22, 78), Vector3(0, 9, 10)), 9.0)
	await attend(2.2)
	await dit([["plume", "Sépia ! Elle est là ! Elle est... toute blanche.", "surpris"], ["plume", "On dirait qu'on a versé un pot sur la ville. Même les gens sont dessous. Bonjour ? ...Non. Rien."]])
	plan(_v(r[0]), _v(r[1]))
	await dit([["plume", "Attends. Dans le livre, tu as gratté le blanc, et la couleur était dessous. Et si on essayait ici ? Sur... tout ?"]])
	Jeu.faire("don_couches")
	Jeu.son("cadeau")
	monde.ui.nouveau("Nouveau geste", "Changer de couche", "croix vers le haut   (en l'air : Y)" if Jeu.manette else "F   (en l'air : E)", "La ville a été peinte trois fois au même endroit : l'esquisse, la peinture, le blanc. Un coup de couteau, et on passe à la couche d'en dessous.")
	_fin()
	monde.cam.derriere()
	Jeu.message.emit("%s : un coup de couteau" % Jeu.touche("gratter"), 5.0)

const COUCHE_DIT := ["", "Du crayon ! C'est l'esquisse. Tout est ouvert, rien n'est fini.", "Les couleurs ! Sépia, comme elle était. Avec des gens dedans !", "Sous l'esquisse, il n'y a que la toile. Alors le blanc recoule par-dessus."]
func gratte(c: int) -> void:                             # la première fois dans chaque couche : un mot, sans arrêter le jeu
	if Jeu.fait("couche_%d" % c) or scene: return
	Jeu.faire("couche_%d" % c)
	Jeu.message.emit("Plume : « %s »" % COUCHE_DIT[c], 5.0)

func sous_le_blanc(p: Vector3) -> void:
	Jeu.faire("vu_bosse")
	_debut()
	plan(p + (h.global_position - p).normalized() * 3.4 + Vector3(0, 1.5, 0), p + Vector3.UP * 0.8)
	await dit([["plume", "Cette bosse... Elle a une tête. Il y a quelqu'un, là-dessous !", "peur"], ["plume", "Vite, le couteau ! Tout doucement, hein. Ne lui coupe pas une oreille."]])
	_fin()

# ceux de Sépia : on leur a peint un corps, un tablier, une boutique. Le visage, elle l'avait gardé pour la fin
const SANS_VISAGE := {
	"muscade": [["C'est qui ? Approche, je ne vois rien. Il fait noir. Il fait noir depuis longtemps, non ?", "On m'a peint le tablier, le four, chaque miche une par une. Et le visage ? « Je le ferai demain », elle a dit."],
		"Mon esquisse doit être quelque part, en dessous. Elle dessinait les gens près des portes. Tout en haut, pour qu'on ne les efface pas."],
	"cannelle": [["Attention, c'est mouillé ! Enfin, je crois. Je lave, je lave, mais je ne vois pas si c'est propre.", "J'ai un visage, j'en suis sûre. Je l'ai fait tomber en me penchant. Dans l'eau."],
		"Il a coulé au fond du canal. Si seulement on pouvait enlever l'eau..."],
	"noisette": [["Hé ! T'es qui, toi ? T'as une drôle de voix. Moi, j'ai pas de figure, alors je peux pas te regarder.", "Elle me l'avait faite, pourtant ! Avec des taches de rousseur ! Je l'ai cachée. Et je me souviens plus où."],
		"C'était en haut. Très haut. J'avais grimpé dans une maison pas finie."],
	"bistre": [["Quelle heure est-il ? Ne réponds pas, je sais : la même. C'est toujours la même.", "Je règle cette horloge au toucher. On m'a donné une loupe, mais pas d'œil pour la mettre. C'est du Garance tout craché."],
		"Elle m'avait dessiné sur un bout de planche, au chantier. De l'autre côté du mur."]}
const VISAGE_RENDU := {
	"muscade": ["Oh ! Oh, mais il fait encore jour ! Et mes miches ! Elles sont... Elles sont toutes de travers.", "Elles sont magnifiques. Tiens, petit. Ne dis rien. Tiens."],
	"cannelle": ["Ça pique ! C'est l'air ? C'est l'air !", "Dix ans que je lave ce drap, et il est propre depuis le début. Eh bien, je le relaverai. Pour le plaisir."],
	"noisette": ["Je te vois ! T'es tout de travers ! T'as un bras plus long que l'autre !", "...C'est bien. Moi aussi, je fais les gens comme ça. Tiens, c'est mon trésor. Je t'en donne la moitié."],
	"bistre": ["Voilà donc l'heure qu'il est. Et voilà donc... Ah. La tour penche.", "Personne n'avait osé me le dire. Vingt ans que je cale mes rouages avec des bouts de carton, et c'était la tour !"]}
func _sepien(q: String) -> void:
	if Jeu.fait("rendu_" + q):
		for x in Habitants.DIT[q]:
			if x[0] == "" or monde.vrai(x[0]): await dit(x[1].map(func(t): return [q, t])); return
	if not Jeu.fait("portrait_" + q):
		if Jeu.fait("vu_" + q): await dit([[q, SANS_VISAGE[q][1]]])
		else:
			Jeu.faire("vu_" + q)
			await dit(SANS_VISAGE[q][0].map(func(t): return [q, t]) + [[q, SANS_VISAGE[q][1]]])
		return
	_debut()
	var n: Node3D = monde.trouve(q)
	var d: Vector3 = h.global_position - n.global_position
	d.y = 0
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	plan(n.global_position + d.rotated(Vector3.UP, 0.7) * 2.7 + Vector3.UP * 1.3, n.global_position + Vector3.UP * (0.95 if q != "noisette" else 0.72))
	await dit([[q, "C'est... c'est moi, ça ?"]])
	n.visage_rendu()
	await attend(2.0)
	await dit(VISAGE_RENDU[q].map(func(t): return [q, t]))
	_fin()
	monde.cam.derriere()
	Habitants.donner({"perles": 3}, monde)
	if ObjetsS.portraits() == 4: Jeu.message.emit("Quelque chose brille sur la place, près du canal", 4.0)

func portrait(q: String) -> void:
	var n := ["muscade", "cannelle", "noisette", "bistre"].filter(func(x): return Jeu.fait("portrait_" + x)).size()
	if n == 1: await dit([["plume", "Un visage au crayon ! Avec des yeux, un nez, tout ce qu'il faut."], ["plume", "Quelqu'un doit le chercher, là-haut, dans la peinture. %s" % ("On dirait une boulangère." if q == "muscade" else "Regarde ce sourire." if q == "cannelle" else "Oh, une petite fille !" if q == "noisette" else "Avec une loupe sur l'œil.")]])
	Jeu.message.emit("Le visage de %s   (%d / 4)   — à lui rapporter" % [q.capitalize(), n], 3.5)

func tilleul(p: Vector3) -> void:                        # l'arbre fini dans l'esquisse pousse dans les autres couches
	_debut()
	vol(vue(p + Vector3(4, 2.4, 6), p + Vector3(0, 1.2, 0)), vue(p + Vector3(9, 9, 19), p + Vector3(0, 7.5, 0)), 5.0)
	await attend(1.6)
	await dit([["plume", "C'est joli, mais il est tout petit. Attends... Regarde la peinture !"]])
	monde.couches.met(2)
	Jeu.son("gratte"); Jeu.son("pousse", 0.7)
	plan(p + Vector3(9, 9, 19), p + Vector3(0, 7.5, 0))
	await attend(1.6)
	await dit([["plume", "Il a poussé ! Ce qu'on finit dans l'esquisse, il a toujours été là dans les autres !", "emerveille"]])
	monde.couches.met(3)
	Jeu.son("gratte", 0.7)
	await attend(1.0)
	await dit([["plume", "Et sous le blanc, ses branches sont dures comme de la pierre. On dirait des marches."]])
	monde.couches.met(1)
	_fin()
	monde.cam.derriere()

func horloge_juste() -> void:                            # la même heure dans les trois couches : sept coups, et l'escalier revient
	if Jeu.fait("horloge"): return
	_debut()
	Jeu.faire("horloge")
	var r: Array = monde.infos["vues"]["horloge"]
	var t: Array = monde.infos["vues"]["tour"]
	plan(_v(r[0]), _v(r[1]))
	Jeu.couper_musique(0.6)
	await attend(1.0)
	for i in 3:
		monde.couches.met([1, 2, 3][i])
		Jeu.son("cloche", [0.8, 1.0, 0.9][i])
		monde.cam.secoue(0.15)
		await attend(1.1)
	vol(vue(_v(r[0]), _v(r[1])), vue(_v(t[0]), _v(t[1])), 3.5)
	for i in 4:
		Jeu.son("cloche", 1.0)
		monde.couches.met([2, 1, 3, 2][i])
		await attend(0.9)
	await dit([["plume", "Sept heures. Dans les trois couches en même temps !", "emerveille"], ["plume", "Et regarde, autour de la tour : des marches ! Il y en a dans le blanc, dans la peinture, dans l'esquisse. Un escalier en trois morceaux..."],
		["bistre" if Jeu.fait("vu_bistre") else "plume", "Elle montait par là tous les soirs. La lumière restait allumée très tard." if Jeu.fait("vu_bistre") else "On monte ? Prépare le couteau."]])
	Jeu.musique(monde.air())
	_fin()
	monde.cam.derriere()

func la_chambre(c: Node3D) -> void:                      # tout en haut : le tableau sous le drap, et la fin du chapitre
	if Jeu.fait("chapitre5"): return
	_debut()
	var r: Array = monde.infos["vues"]["chambre"]
	plan(_v(r[0]), _v(r[1]))
	Jeu.couper_musique(1.0)
	await attend(1.2)
	await dit([["plume", "C'est une chambre. Le lit est tout petit. Elle avait ton âge, Ocre."], ["plume", "Et là, sous le drap... On regarde ? On regarde."]])
	c.devoile()
	await attend(1.6)
	plan(c.global_position + Vector3(0.0, 2.0, 1.2), c.global_position + Vector3(-0.65, 1.45, -2.0))
	await dit([["plume", "C'est Sépia ! Vue d'ici, un soir. La tour est dessus, elle penche."], ["plume", "Il y a un mot, dans le coin. Tout petit. « Fini. »"]])
	vol(vue(c.global_position + Vector3(2.6, 2.2, 2.4), c.global_position + Vector3(-1.0, 1.2, -0.8)), vue(c.global_position + Vector3(3.0, 2.4, 0.6), c.global_position + Vector3(-1.0, 1.3, -0.8)), 14.0)
	await dit([["voix", "...Vous l'avez retrouvée."], ["voix", "Celle-là, je l'avais finie. J'étais fière. J'ai couru la montrer. Et on m'a dit : « Tiens, ta tour penche. »"], ["voix", "Après, je n'ai plus vu que ça. Chaque soir, elle penchait un peu plus. Alors un soir, j'ai pris le blanc."]])
	var tous := ObjetsS.portraits() == 4
	await dit([["plume", "Elle penche, oui. Et elle tient ! Il y a un monsieur qui la cale avec du carton, et une dame qui fait du pain tordu en bas."],
		["plume", "Ils ne te demandent pas de la redresser. " + ("Ils ont tous leur visage, maintenant. Ils t'attendaient pour la fête." if tous else "Il y en a qui cherchent encore leur visage. On va les aider.")],
		["voix", "...Muscade fait toujours son pain ?"], ["plume", "Tous les soirs, à sept heures ! Viens le goûter !"],
		["voix", "J'ai un tableau à finir, avant. Le dernier. Mais je suis entrée dedans pour le voir de plus près, et il est si blanc... Je ne trouve plus le bord."]])
	Jeu.son("eclat", 0.6)
	monde.couches.met(2)
	Jeu.faire("chapitre5")
	var v: Array = monde.infos["vues"]["haut"]
	vol(vue(_v(v[0]), _v(v[1])), vue(Vector3(-22, 38, 48), Vector3(0, 12, -30)), 12.0)
	Jeu.onde(c.global_position)
	for i in 7: get_tree().create_timer(0.5 + 0.9 * i).timeout.connect(func(): Jeu.son("cloche", 1.0, 0.5))
	await attend(3.0)
	await dit([["plume", "Le dernier tableau... Il est chez nous, au Jardin. Sur le chevalet, là où tout a commencé."], ["plume", "Il lui manque un coin. Tu sais lequel ? ...Moi. Le coin, c'est moi."]])
	await monde.ui.cartes(["Sépia n'est plus sous le blanc. Et le dernier tableau attend son coin manquant."], true)
	Jeu.musique(monde.air())
	_fin()
	monde.cam.derriere()

func revoir_sepia() -> void: await dit([["plume", "« Fini. » C'est écrit tout petit, mais c'est écrit."], ["plume", "Tu crois qu'elle l'emporterait, si on le lui rapportait ? ...Non. Laissons-le ici. C'est chez lui."]])

func _conseil_sepia() -> String:
	if monde.nom != "sepia": return "La toile de Sépia est à la dernière page du livre. Et le livre est à la Galerie." if not Jeu.fait("sepia") else "Une toile de Sépia est arrivée à la Galerie. Safran dit qu'elle s'est accrochée toute seule. On y retourne ?"
	var p := h.global_position
	if Jeu.fait("chapitre5"):
		if ObjetsS.portraits() < 4: return "Il y a encore des gens sans visage, dans la peinture. Leur esquisse est toujours dessous, quelque part en hauteur, ou au fond de l'eau."
		return "On a tout remis en place. Enfin, presque droit." if Jeu.nombre("eclats", "sepia") >= 7 else "Les branches du tilleul, la cour sans porte, le grenier du moulin... Il reste des choses à trouver, ici."
	if p.z > 50.0: return "Dans l'esquisse, il y a une planche sur le fossé. Mais la porte n'est ouverte que dans la peinture. Avance, puis gratte juste devant !"
	if p.z > 26.0: return "Le porche est bouché ? Gratte ! Quand un mur n'existe pas encore, on passe. Et plus haut, la rue est coupée : il n'y a que le blanc qui ait coulé par-dessus."
	if p.z > -34.0 and p.y < 16.0: return "Il faut passer par les toits. La première maison, au nord du canal : dans l'esquisse, sa charpente est ouverte, on y grimpe comme à une échelle."
	if p.z > -40.0: return "D'un toit à l'autre ! Il y en a un qui n'existe que dans la peinture. Et tout au bout, le blanc a coulé par-dessus le mur : c'est notre pont."
	if p.z > -74.0: return "Chaque pierre du ravin n'existe que dans une couche. Saute d'abord, et gratte en l'air ! Pour la dernière, il faut gratter deux fois."
	if Jeu.fait("tampon_vu") and not Jeu.fait("tampon"):
		var n := int(Jeu.partie["etapes"].get("tampon_coups", 0))
		return ["Regarde sa bulle : c'est ce qu'il veut boire. Peins-en par terre, mets-toi derrière, et laisse-le rouler dessus. Quand il hoquette, tape !",
			"Deux gouttes dans la bulle ? Peins l'une et l'autre, ou le mélange des deux. Dans son ventre, ça revient au même. Attention, il charge deux fois de suite, maintenant.",
			"Il veut les trois couleurs. Et les trois ensemble, ça fait du brun ! Quand il sera tout brun, colle-toi à lui, et sors le couteau (%s)." % Jeu.touche("gratter")][clampi(n, 0, 2)]
	if not Jeu.fait("horloge"):
		Jeu.faire("vu_horloge")
		return "Regarde l'horloge dans les trois couches. Dans le blanc, ses aiguilles sont prises : elles ne bougeront plus. Les deux autres ont une manivelle. Mets-les à la même heure !"
	return "Les marches tournent autour de la tour, une fois dans une couche, une fois dans l'autre. Comme au ravin !"

func premier_coup_de_couteau() -> void:
	if Jeu.fait("couteau_blanc"): return
	Jeu.faire("couteau_blanc")
	await dit([["plume", "Le blanc s'écaille ! Le couteau ne sépare pas seulement les couleurs. Il sait gratter, aussi."], ["plume", "Continue ! Une lettre par coup !"]])

func enseigne(q: Node3D) -> void:                        # la dernière lettre : la ville retrouve son nom, et sa teinte
	_debut()
	await attend(0.5)
	var c: Vector3 = q.centre()
	plan(c + Vector3(0.6, 0.5, 4.4), c + Vector3(0, 0.1, 0))
	Jeu.couper_musique(1.0)
	await attend(1.0)
	await dit([["plume", "S... É... P... I... A."], ["plume", "Sépia. La ville s'appelait Sépia !"], ["voix", "...Sépia. Les rues sentaient le pain et la pierre chaude. J'avais oublié."]])
	Jeu.faire("gratter")
	vol(vue(c + Vector3(14, 8, 24), c + Vector3(0, -6, 2)), vue(c + Vector3(20, 6, 30), c + Vector3(-1, -9, 0)), 7.0)
	Jeu.son("eclat", 0.6)
	for m in monde.lavis.values():
		m.set_shader_parameter("lavis_ou", c)
		create_tween().tween_method(func(r: float): m.set_shader_parameter("lavis", r), 0.1, 70.0, 0.05 if Jeu.vite else 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await attend(5.2)
	await dit([["plume", "Tout est encore là. Le blanc n'efface pas : il recouvre !"], ["voix", "Je l'ai peinte quand j'avais ton âge, Ocre. Et puis je l'ai trouvée de travers. Alors, un soir..."], ["plume", "Alors elle a tout repeint en blanc. Une ville entière, avec les gens dedans."]])
	for x in get_tree().get_nodes_in_group("livre_pages"): x.pose_objets("gratter")
	await monde.ui.cartes(["La ville s'appelait Sépia.", "Elle attend toujours, sous le blanc."], true)
	Jeu.musique(monde.air())
	_fin()
	monde.cam.derriere()
	Jeu.message.emit("Une toile est apparue au pied de la tour", 3.0)

func petite(q: Node3D) -> void:
	_debut()
	var d := q.global_position + Vector3.UP * 0.9
	plan(d + q.global_basis * Vector3(1.6, 0.9, 3.4), d)
	if not Jeu.fait("petite"):
		await dit([["petite", "Chut ! Elle dort. La grande."], ["plume", "La grande qui ?"], ["petite", "Ben, moi. Garance ! Quand je serai grande, je serai peintre. Je le suis déjà un peu, d'ailleurs."],
			["petite", "Je dessine un bonhomme. Il est tout de travers. Il a un bras trop long. Mais il est gentil, alors je le garde."], ["petite", "La grande, elle, elle ne garde plus rien. Elle a peur du blanc, là-haut, derrière la lune. Elle dit qu'il ne faut pas se tromper."],
			["petite", "Moi, je me trompe tout le temps ! C'est comme ça que je trouve."]])
		Jeu.faire("petite")
	elif Jeu.fait("chapitre4") and not Jeu.fait("don_couteau"): await _le_couteau()
	elif not Jeu.fait("chapitre4"): await dit([["petite", "Le blanc est tout là-haut. Il y a un cauchemar qui dort devant. Si tu cours vite, il ne t'attrape pas !"], ["petite", "Et compte bien les moutons. Sept, sans poser le pied. Moi, je m'endors toujours à cinq."]])
	else: await dit([["petite", "Tu l'as vue ? Dis-lui que mon bonhomme est toujours là. Elle comprendra."]])
	_fin()
	monde.cam.derriere()

func cauchemar_fini() -> void:
	if Jeu.fait("chapitre4"): return
	_debut()
	await attend(1.2)
	Jeu.couper_musique(0.8)
	var r: Array = monde.infos["vues"]["blanc"]
	vol(vue(_v(r[0]), _v(r[1])), vue(_v(r[2]), _v(r[3])), 9.0)
	await attend(2.4)
	await dit([["plume", "Le grand blanc. C'était ça... Une toile. Une toile vide."], ["voix", "Dans ma tête, il est parfait."], ["voix", "Et chaque fois que je pose le pinceau, il l'est un peu moins. Alors j'efface. J'efface, et j'efface..."]])
	# la réponse qu'on cherche depuis le premier matin
	await monde.ui.blanc(1.0, 1.4)
	await monde.ui.pages([["blanche", "Cette nuit-là, à force d'effacer, le blanc a débordé de la toile. Il a coulé sur le jardin, sur le bourg, sur tout."]])
	await monde.ui.blanc(0.0, 1.4)
	await dit([["voix", "La lampe, c'est moi qui l'ai soufflée. Je ne voulais plus voir."],
		["plume", "Garance ? On ne t'en veut pas, tu sais. Reviens !"], ["voix", "Si vous saviez tout ce que j'ai effacé. Des villes entières. Je ne me souviens même plus de leurs noms."], ["plume", "Elle a peur. Ocre, elle n'a pas été enlevée, elle n'est pas perdue. Elle a juste... peur."]])
	Jeu.faire("chapitre4")
	await _le_couteau()
	Habitants.donner({"vie": 1}, monde)                 # (le troisième)
	await attend(1.6)
	await monde.ui.cartes(["Elle se souvient d'une ville dont elle a perdu le nom. C'est là qu'il faut aller la chercher."], true)
	Jeu.musique(monde.air())
	_fin()
	monde.cam.derriere()

func _le_couteau() -> void:                          # la petite le donne : Ocre sait séparer les couleurs mélangées
	if Jeu.fait("don_couteau"): return
	await dit([["petite", "Dis, le bonhomme ! Avant que tu partes. Tiens."], ["petite", "C'est le couteau de la grande. Elle s'en sert pour gratter. Pour effacer."],
		["petite", "Moi, je fais autrement. Quand deux couleurs se sont mélangées, je les sépare, tout doucement. Et comme ça, rien n'est perdu."]])
	Jeu.faire("don_couteau")
	Jeu.son("cadeau")
	var d: Dictionary = ObjetsK.DONS["couteau"]
	monde.ui.nouveau("Nouvel outil", d["nom"], d["touches"][1 if Jeu.manette else 0], d["quoi"])
	await dit([["plume", "Alors une goutte violette, tu peux en refaire du bleu et du rouge ? Et une verte, du jaune et du bleu ? C'est de la magie !"]])

func coin_vu(c) -> void:                             # le premier coin oublié : Plume met sur la voie, et on cherche
	if Jeu.fait("vu_coin") or scene: return
	Jeu.faire("vu_coin")
	if Jeu.fait("couleur_juste") and not Jeu.partie["coins"].is_empty(): return
	_debut()
	h.cap = atan2(c.global_position.x - h.global_position.x, c.global_position.z - h.global_position.z)
	var a: Vector3 = (h.global_position - c.global_position); a.y = 0
	a = a.normalized() if a.length() > 0.5 else Vector3.BACK
	vol(vue(c.global_position + a * 9.5 + Vector3.UP * 6.0, c.global_position), vue(c.global_position + a.rotated(Vector3.UP, 0.5) * 8.0 + Vector3.UP * 4.5, c.global_position), 8.0)
	await attend(0.8)
	await dit([["plume", "Tiens... Ce coin-là est resté au crayon. Tu as pourtant toutes les couleurs, maintenant."], ["plume", "On dirait que tout le monde l'a oublié. Même le jaune. Même le bleu. Même le rouge."]])
	if Jeu.fait("couleur_juste"):
		h.couleur = "ocre"
		await dit([["plume", "La couleur juste ! Celle qui rappelle à chaque chose la sienne. C'est exactement ce qu'il lui faut."]])
	else:
		h.couleur = "jaune"
		await dit([["plume", "Alors il les faut peut-être les trois. En même temps, au même endroit."], ["plume", "Pose du jaune par terre, pour voir. Et par-dessus, le mélange des deux autres."]])
	h.remplir_pots()
	_fin()
	monde.cam.derriere()

func trouve_juste(p: Vector3, dessus: String, dessous: String) -> void:      # les trois couleurs l'une sur l'autre : chaque chose retrouve la sienne
	if Jeu.fait("couleur_juste") or scene or monde.occupe: return
	Jeu.faire("couleur_juste")
	_debut()
	var a := Vector3(sin(h.cap), 0, cos(h.cap))
	h.cap = atan2(p.x - h.global_position.x, p.z - h.global_position.z) if p.distance_to(h.global_position) > 0.6 else h.cap
	h.modele.geste = "surpris"
	vol(vue(p - a * 4.2 + a.cross(Vector3.UP) * 2.4 + Vector3.UP * 3.0, p), vue(p - a * 2.6 + a.cross(Vector3.UP) * 2.9 + Vector3.UP * 2.0, p + Vector3.UP * 0.4), 4.0)
	Jeu.son("retrouve", 0.8)
	for i in 4:                                             # le tourbillon grandit : le jaune, le bleu et le rouge s'en vont ensemble
		var u: Dictionary = h._rayon(p + Vector3.UP, p + Vector3.DOWN * 1.5)
		Remous.sur(monde, p, u.normal if not u.is_empty() else Vector3.UP, Jeu.POTS, "ocre", 1.2 + 0.7 * i)
		monde.trace.poser(p, "ocre", 1.1 + 0.6 * i)
		for k in 5: Remous.fleur(monde, p + Vector3(cos(k * 1.26 + i), 0, sin(k * 1.26 + i)) * (0.8 + 0.6 * i), k)
		await attend(0.42)
	await attend(0.7)
	var noms := {"jaune": "du jaune", "bleu": "du bleu", "rouge": "du rouge", "vert": "du vert", "orange": "de l'orange", "violet": "du violet"}
	h.modele.geste = ""
	await dit([["plume", "Attends, attends. Tu as mis %s sur %s... et ça n'a pas fait une couleur." % [noms.get(dessus, "une couleur"), noms.get(dessous, "le mélange des deux autres")]],
		["plume", "Regarde par terre ! C'est redevenu comme avant. L'herbe a repris son vert, la pierre son gris, les fleurs un peu de tout."],
		["plume", "Les trois ensemble, un peu de chaque. Ça ne recouvre rien. Ça laisse chaque chose se rappeler la sienne."]])
	h.couleur = "ocre"
	h.remplir_pots()
	Jeu.son("cadeau")
	h.modele.tenue = 2.4
	Formes.particules(monde.lieu, h.global_position + Vector3.UP * 1.9, Color("ffd84a"), 22, 5.0)
	_fin()
	monde.cam.derriere()
	monde.ui.nouveau("Nouvelle couleur", "La couleur juste", "%s : peindre    -    au milieu de la palette" % Jeu.touche("peindre"), "Jaune, bleu et rouge ensemble : chaque chose retrouve sa vraie couleur. Au sol, une couleur sur le mélange des deux autres suffit aussi.")

func premiere_seche(x) -> void:
	if scene or Jeu.vite and Jeu.essais: return
	await attend(1.6)
	while monde.occupe or scene: await get_tree().process_frame
	var r: Array = Jeu.RECETTES[x.k]
	var quoi := {"rouge": "la moitié rouge a brûlé", "bleu": "la moitié bleue est redevenue de l'eau", "jaune": "la moitié jaune est partie en lumière"}
	Jeu.message.emit("Tu as vu ? %s, et %s ! Il doit y avoir d'autres grosses gouttes, là où tu es déjà passé." % [quoi[r[0]].capitalize().left(1) + quoi[r[0]].substr(1), quoi[r[1]]], 5.5)

func _lilas() -> void:
	if not Jeu.fait("lilas"):
		Jeu.faire("lilas")
		await dit([["lilas", "...treize ! Où en étais-je ? Ah, l'ourlet. Tiens, il fait jour ?"], ["lilas", "Oh, tu as du violet ! Alors tu vois les ombres. Un bon tailleur coud toujours l'ombre avec l'habit, tu sais. Sinon, elle bâille."],
			["lilas", "Garance venait souvent me voir, avant. Elle regardait mes coutures. « Et si on voit le point de travers ? » Je lui disais : c'est à ça qu'on reconnaît la main."]])
	else: await dit([["lilas", "Une ombre bien cousue, ça passe partout. Sous les portes, entre les barreaux... Accroupis-toi, avec du violet, et laisse-toi aller."]])
