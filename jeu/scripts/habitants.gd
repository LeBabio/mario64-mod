class_name Habitants
# Les habitants : ce qu'ils tiennent, ce qu'ils font de leurs journées, ce qu'ils ont perdu.
# Sans leur couleur, ce sont des dessins plats posés debout ; quand elle revient, ils se gonflent, sautent de joie, et la vie reprend.

# outil : ce qu'ils ont en main ; geste : ce qu'ils font ; taille : largeur, hauteur ; tour : où ils se promènent (x, z, temps d'arrêt), par lieu
const FICHES := {
	"garance": {},
	"mimosa": {"outil": "plateau", "geste": "plateau", "taille": [1.04, 1.0]},
	"safran": {"outil": "plumeau", "geste": "plumeau", "taille": [0.98, 1.08], "tour": {"bourg": [[2.6, -18.6, 5.0], [-2.6, -18.6, 5.0]]}},
	"indigo": {"outil": "canne", "geste": "canne", "taille": [1.10, 0.98]},
	"pistache": {"outil": "arrosoir", "geste": "arrose", "taille": [0.98, 0.98]},
	"carmin": {"outil": "marteau", "geste": "forge", "taille": [1.12, 1.06]},
	"vermeil": {"geste": "jongle", "taille": [0.94, 1.10]},
	"lilas": {"outil": "ciseaux", "geste": "coud", "taille": [0.92, 1.02]},
	"miel": {"geste": "joue", "taille": [0.72, 0.72], "vite": 2.6, "tour": {"bourg": [[-5.6, 12.6, 1.0], [-7.6, 13.4, 0.2], [-8.6, 11.8, 0.2], [-7.0, 10.6, 0.6]]}},
	"basile": {"outil": "lettre", "geste": "lettre", "taille": [0.98, 1.04], "vite": 1.7, "tour": {"bourg": [[2.6, 33.0, 4.0], [0.6, 24.0, 0.0], [0.4, 19.0, 3.0], [0.6, 24.0, 0.0], [2.6, 33.0, 0.0], [0.2, 43.0, 4.0]]}},
	"ambre": {"outil": "perche", "geste": "perche", "taille": [0.94, 1.0], "tour": {"bourg": [[-8.4, -8.4, 5.0], [-8.6, -1.6, 0.0], [-8.4, 6.6, 2.0], [-8.6, -1.6, 0.0]]}},
	"azur": {"outil": "balai", "geste": "balaie", "taille": [0.92, 0.88], "tour": {"bourg": [[-15.0, 16.4, 5.0], [-14.2, 19.6, 5.0]]}},
	"olive": {"geste": "miettes", "taille": [0.98, 0.86], "tour": {"bourg": [[-3.4, -11.6, 9.0], [3.4, -11.6, 9.0]]}},
	"cerise": {"outil": "panier", "geste": "panier", "taille": [0.92, 0.96], "tour": {"bourg": [[8.2, 4.4, 4.0], [8.4, -3.8, 4.0], [5.2, -7.4, 3.0], [8.4, -3.8, 0.0]]}},
	"sienne": {"outil": "carte", "geste": "lettre", "taille": [0.96, 1.02], "tour": {"grandpays": [[55.0, 117.6, 9.0], [53.2, 114.6, 4.0]]}},
	"cobalt": {"taille": [0.94, 1.02]},
	"grenat": {"outil": "lanterne", "geste": "lanterne", "taille": [1.0, 0.92]},                  # (la Mine : grenat.gd)
	"prune": {"outil": "accordeon", "geste": "accordeon", "taille": [1.0, 1.0]},
	"aube": {"taille": [0.86, 0.86], "vite": 3.0},                  # (le Reflet : objets_reflet.gd)
	"brune": {"taille": [0.86, 0.86], "vite": 3.0},
	# Sépia : ils cherchent leur visage (« cherche » : sans esquisse retrouvée, pas de visage)
	"muscade": {"outil": "pelle", "geste": "enfourne", "taille": [1.08, 0.98], "cherche": true},
	"bistre": {"outil": "cle", "geste": "regle", "taille": [0.96, 1.08], "cherche": true},
	"cannelle": {"outil": "battoir", "geste": "bat", "taille": [1.0, 1.0], "cherche": true},
	"noisette": {"outil": "craie", "geste": "dessine", "taille": [0.72, 0.70], "cherche": true},
}

# ce qu'ils disent : la première ligne dont la condition est vraie. (« q: » : la recherche en cours)
const DIT := {
	"basile": [
		["pigment:violet", ["J'ai fini ma tournée, et j'ai compris une chose : ces lettres, elle ne voulait pas les envoyer. Elle voulait les écrire.", "Moi, je les ai toutes distribuées quand même. À toi."]],
		["pigment:vert", ["Tu passes par les collines ? Il paraît qu'on y a vu du papier voler. Du papier avec un timbre !"]],
		["", ["Une lettre, ça ne pèse rien. Dix lettres, ça pèse déjà quelqu'un."]]],
	"ambre": [
		["bourg_sauve", ["Quand le Blanc est revenu, mes lanternes n'ont pas bougé. Pas une. C'est ton jaune, ça tient !"]],
		["phare_bourg", ["Quelqu'un a remonté mon petit phare. Le verre, l'huile, la mèche, tout ! Ce n'est pas moi. Tu n'as rien vu, toi ? Tu as de l'huile, là, sur la manche."]],
		["", ["Il faut les allumer dans l'ordre : de la plus proche à la plus seule."]]],
	"azur": [
		["pigment:rouge", ["Un jour, je partirai. Loin ! Au moins jusqu'à l'autre bord du lac."]],
		["", ["Je balaie le quai tous les matins. Le lac le resalit tous les soirs. On s'entend bien."]]],
	"olive": [
		["pigment:rouge", ["Tu as grandi, toi. Ou alors c'est moi qui me tasse. Un peu des deux, sûrement."]],
		["", ["Chut. Celui de gauche s'appelle Miette. Celui de droite aussi. Ils ne m'en veulent pas."]]],
	"cerise": [
		["chapitre3", ["J'ai envoyé des fleurs à la Fête. Elles sont revenues avec une peluche. On progresse !"]],
		["", ["Rouge devant, jaune derrière. Jamais l'inverse. Ne me demande pas pourquoi, c'est comme ça depuis toujours."]]],
	"sienne": [
		["pigment:vert&pigment:rouge", ["Tu as fait les Collines ET la Mine ? À pied ? Moi, je les ai faites au crayon. C'est plus rapide, et on ne se salit pas."]],
		["pigment:vert", ["Les Collines sentent le vert jusqu'ici. Il reste la Mine, à l'est : sous la montagne pliée. Moi, je ne descends pas non plus sous terre."]],
		["pigment:rouge", ["Il fait plus chaud depuis que tu es remonté de la Mine. Il reste les Collines, au bout de la forêt des crayons."]],
		["", ["La forêt des crayons à l'ouest, la montagne pliée à l'est. Tu commences par où tu veux : ma carte ne juge pas."]]],
	"muscade": [
		["chapitre5", ["J'ai fait un pain tout tordu, ce matin. Je l'ai mis en vitrine. C'est le premier qui est parti !"]],
		["horloge", ["Sept heures ! Il a sonné sept heures ! Tu entends ? Le four est chaud, la soirée commence enfin."]],
		["", ["La roue du moulin monte, elle redescend. Tout en haut, il y a le grenier à farine. Fermé ! Le meunier a muré la porte après avoir peint le mur. Ou l'inverse."]]],
	"cannelle": [
		["chapitre5", ["On m'a dit que tout avait été blanc. Moi, le blanc, je connais : ça se lave."]],
		["", ["Sous la grille du lavoir, l'eau continue. Elle va dans une cour que personne n'a jamais vue. On a oublié d'y faire une porte.", "Moi, je n'y vais pas. On y entre, mais je ne sais pas comment on en sort !"]]],
	"noisette": [
		["chapitre5", ["J'ai dessiné la tour. Elle penche. J'ai fait exprès, comme la vraie !"]],
		["tilleul", ["Il a poussé ! Il est grand ! Je l'ai dessiné hier, et il a cent ans !"]],
		["", ["Il devait y avoir un arbre, sur la place. Elle l'a commencé, au crayon, et puis elle est partie goûter.", "Il est toujours dessous. Il attend du vert."]]],
	"bistre": [
		["chapitre5", ["On m'a proposé de redresser la tour. J'ai demandé pourquoi. On n'a pas su me répondre."]],
		["horloge", ["Les trois ensemble. Tu les as entendues ? Je n'avais jamais entendu les trois ensemble. Et regarde : l'escalier est revenu !"]],
		["", ["Mon horloge a trois cadrans, l'un sur l'autre. Celui d'en dessous, le mien, et celui qui est pris dans le blanc.", "Le blanc, on ne le bougera pas. Alors c'est aux autres de se mettre à son heure. Il y a une manivelle ici, et une dans l'esquisse."]]],
	"prune": [
		["", ["On m'avait dessinée sans les oreilles. Garance les a ajoutées après, pour que je m'entende jouer. C'est gentil, non ?"]]],
}

# ce qu'ils ont perdu. nb : combien ; debut, reste, fin : les répliques ; donne : la récompense ; choix : une question avant la fin
const QUETES := {
	"basile": {"nb": 6, "quoi": "lettres", "couleur": "jaune",
		"debut": ["Bonjour, bonjour ! Pas de courrier pour toi. Pas de courrier pour personne, d'ailleurs.", "Le vent du Blanc a retourné ma sacoche. Six lettres, envolées ! Il y en a partout, jusque dans les tableaux.", "Si tu en trouves une, rapporte-la-moi. Et si tu la lis... je n'ai rien vu."],
		"reste": ["%d sur six. Les autres sont loin : au Jardin, en haut du clocher, dans les tableaux... Le papier, ça voyage."],
		"choix": ["La dernière n'a pas d'adresse. « Pour qui la trouvera. » Alors, on fait quoi ?", "On l'ouvre ensemble", "Garde-la fermée, elle attendra"],
		"fin": [["D'accord. Je lis : « Je n'arrive pas à finir. Si quelqu'un trouve cette lettre, qu'il ne m'en veuille pas. »", "...Eh bien. Moi, je ne lui en veux pas. Et toi ?", "Tiens, prends mon grand encrier. Je n'écris jamais, je porte."],
			["Fermée. Oui. Il y a des lettres qui ont besoin d'attendre.", "Je la mettrai dans la boîte de l'atelier. Elle la trouvera en rentrant.", "Tiens, prends mon grand encrier. Je n'écris jamais, je porte."]],
		"donne": {"pot": 1}},
	"ambre": {"nb": 5, "quoi": "lanternes", "couleur": "jaune",
		"debut": ["La lumière est revenue ! Mais pas partout. Il me reste cinq lanternes éteintes, et ma perche est trop courte.", "Un peu de jaune dessus, et elles repartiront. Il y en a une au bout du ponton, une derrière la Galerie... Les autres, tu les verras bien. Enfin, justement, non : elles sont éteintes."],
		"reste": ["%d sur cinq. Cherche là où il fait sombre : le ponton, la Galerie, le clocher, le théâtre, le moulin."],
		"fin": [["Cinq ! Le bourg n'a plus un seul coin noir. Tu sais que c'est la première fois ?", "Prends ça : c'est un cœur de lanterne. Garde-le sur toi : il éclaire tout seul quand il fait noir."]],
		"donne": {"coeur": 1}},
	"azur": {"nb": 3, "quoi": "bouteilles", "couleur": "bleu",
		"debut": ["De l'eau, de la vraie ! J'attendais ça pour envoyer mes bouteilles. Trois bouteilles à la mer, avec un message dedans !", "...Elles ont coulé. J'avais oublié les bouchons. Tu sais nager, toi ?"],
		"reste": ["%d sur trois. Elles brillent un peu, au fond du lac. Cherche du côté des roseaux, et sous le ponton."],
		"choix": ["Il y en a une qui n'est pas à moi. Elle est vieille, avec un dessin de poisson dedans. Elle est à qui, tu crois ?", "À toi, garde-la", "À Indigo, le pêcheur"],
		"fin": [["À moi ? Alors j'ai reçu une réponse ! La mer m'a répondu !", "Tiens, j'ai quatre perles de côté. C'était pour un bateau. Mais maintenant, j'ai mieux."],
			["À Indigo ? ...Oui. C'est son écriture. Il en envoyait aussi, quand il était petit !", "Il a dit : « Le poisson du dessin, il existe. » Et il m'a donné quatre perles pour toi."]],
		"donne": {"perles": 4}},
	"olive": {"nb": 5, "quoi": "moineaux", "couleur": "vert",
		"debut": ["Je les nourris tous les jours, mes moineaux. Mais le Blanc leur a fait peur, et ils se sont posés trop haut.", "Ils sont cinq, sur les toits. Il suffit de s'approcher doucement : ils redescendront me voir."],
		"reste": ["%d sur cinq. Regarde en l'air ! Une vieille dame ne monte pas sur les toits. Enfin, plus maintenant."],
		"fin": [["Miette, Miette, Miette, Miette... et Miette. Ils sont tous là.", "Tu es monté sur tous ces toits pour une vieille dame ? Tiens. Les moineaux ramassent tout ce qui brille. Moi, je n'en fais rien."]],
		"donne": {"perles": 5}},
	"cerise": {"nb": 6, "quoi": "semis", "couleur": "rouge",
		"debut": ["Des fleurs, des fleurs, il me faut des fleurs ! J'ai semé partout, et rien ne pousse. La terre a oublié comment on fait.", "Tu as du vert, non ? Un coup de pinceau sur chaque semis, et on verra. Il y en a six dans le bourg."],
		"reste": ["%d sur six ! Cherche la terre retournée, près des murs et au bord des chemins."],
		"fin": [["Six ! Regarde-moi ça ! On dirait que le bourg a mis un chapeau.", "Prends ce grand pot, je n'en ai plus besoin : maintenant, tout pousse par terre."]],
		"donne": {"pot": 1}},
	"sienne": {"nb": 6, "quoi": "points de vue", "couleur": "jaune",
		"debut": ["Ne bouge plus ! ...Bon. Tu as bougé. Tant pis, je te dessinerai de dos.", "Je suis Sienne. Je fais la carte de ce pays. En papier mâché, sur des tables : le papier plat, ça ne montre pas les trous.", "Il y a six tables, une sur chaque hauteur, avec un fanion rouge. Et à côté, un croquis de Garance : le pays comme elle le voulait.",
			"Quand on peint la table, le pays suit. Pour de vrai ! Fais-la ressembler au croquis, et tout se remet en place. Tiens, prends ma carte, elle est plate, celle-là."],
		"reste": ["%d sur six ! Je le vois d'ici, le pays bouge. Et mes chaussures sont sèches. Les tables qui restent ont un fanion rouge, sur la carte."],
		"choix": ["Six sur six ! Il reste un trou, tout au nord, derrière le Grand Cadre. Là, il n'y a pas de croquis. Du papier. Je ne sais pas quoi mettre.", "Dessine ce que tu imagines", "Laisse du blanc"],
		"fin": [["Ce que j'imagine ? Mais... et si je me trompe ?", "...Une maison. Avec de la lumière à la fenêtre. Voilà. Tu iras voir si j'avais raison.", "Et tu sais quoi ? Pendant que je dessinais, je suis montée sur ma chaise. Je n'ai même pas eu peur !"],
			["Du blanc. Oui. Ça veut dire : « Personne n'y est encore allé. » C'est plutôt joli, au fond.", "Garance, elle, le blanc la réveillait la nuit. Moi, il me donne envie de partir.", "Et tu sais quoi ? J'ai dessiné le sommet de la montagne debout sur ma chaise. Je n'ai même pas eu peur !"]],
		"donne": {"perles": 4}},
	"prune": {"nb": 5, "quoi": "notes", "couleur": "violet",
		"debut": ["Écoute. Ding, dong, ding... et là, un trou. Il me manque cinq notes. Le Blanc les a prises, et on ne peut pas les voir.", "Mais tu as du violet, toi. Tu vois ce qu'on cache. Prends-le en main, et ouvre les yeux autant que les oreilles."],
		"reste": ["%d sur cinq. Le violet en main ! Sinon tu passeras devant sans rien voir."],
		"fin": [["Ding, dong, ding, dong... DING ! Voilà. C'est la berceuse que Garance chantait en peignant.", "Je la jouerai ce soir. Peut-être qu'elle l'entendra, de l'autre côté."]],
		"donne": {"perles": 5}},
}
# les lettres : à qui, et ce qui dépasse de l'enveloppe
const LETTRES := [
	"« Pour Mimosa. Vos brioches du dimanche me manquent. Je n'ose pas venir avec de la peinture plein les mains. »",
	"« Pour Safran. Ne vends jamais le petit tableau du coin. Il est raté, mais c'est le premier où il fait beau. »",
	"« Pour Lilas. Le bleu de ta veste, je l'ai cherché trois mois. Tu avais raison : il fallait juste laver le pinceau. »",
	"« Pour Indigo. Ton poisson existe. Je l'ai peint trop gros, et je l'ai caché. Pardon. »",
	"« Pour Pistache. J'ai fait les collines d'un seul geste, un matin. Je n'ai plus jamais réussi à refaire ce matin-là. »",
	"« Pour qui la trouvera. » L'enveloppe est fermée.",
]

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"trouvaille": return Trouvaille.new(monde, o)
		"semis": return Semis.new(monde, o)
		"mecheteinte": return Lanterne.new(monde, o)
		"moineaux": return Moineaux.new(monde, o)
	return null

static func trouves(q: String) -> int:
	var n := 0
	for i in int(QUETES[q]["nb"]): if Jeu.fait("t_%s_%d" % [q, i]): n += 1
	return n
static func trouve(q: String, i: int, monde) -> void:
	Jeu.faire("t_%s_%d" % [q, i])
	Jeu.son("vermillon", 0.9 + 0.08 * trouves(q))
	Jeu.message.emit("%s : %d / %d" % [String(QUETES[q]["quoi"]).capitalize(), trouves(q), int(QUETES[q]["nb"])] + ("   — à rapporter à %s" % q.capitalize() if trouves(q) == int(QUETES[q]["nb"]) else ""), 2.6)
	Formes.particules(monde.lieu, monde.heros.global_position + Vector3.UP, Histoire.TEINTES[QUETES[q]["couleur"]], 18, 5.0)

# la conversation avec quelqu'un qui cherche quelque chose
static func parler(qui: String, his) -> void:
	var q: Dictionary = QUETES[qui]
	var dire := func(l: Array): await his.dit(l.map(func(t): return [qui, t]))
	if Jeu.fait("q_" + qui):
		for x in DIT[qui]:
			if x[0] == "" or his.monde.vrai(x[0]): await dire.call(x[1]); return
	var n := trouves(qui)
	if n >= int(q["nb"]):
		var c := 0
		if q.has("choix"): c = await his.monde.ui.choix(qui, q["choix"][0], q["choix"].slice(1))
		await dire.call(q["fin"][c])
		Jeu.faire("q_" + qui)
		if q.has("choix"): Jeu.partie["choix"][qui] = c
		donner(q["donne"], his.monde)
	elif not Jeu.fait("vu_" + qui):
		Jeu.faire("vu_" + qui)
		await dire.call(q["debut"])
		if qui == "sienne": await his.cadeau("carte")
	else: await dire.call([String(q["reste"][0]) % n])

static func donner(d: Dictionary, monde) -> void:
	var a: Dictionary = Jeu.partie["achats"]
	if d.has("vie"): Jeu.partie["cadeaux"]["vie"] = int(Jeu.partie["cadeaux"].get("vie", 0)) + 1; monde.heros.remplir(); monde.ui.lieu("Une pastille de vie de plus !", "%d, maintenant" % monde.heros.vie_pleine())
	if d.has("pot"): Jeu.partie["cadeaux"]["pot"] = int(Jeu.partie["cadeaux"].get("pot", 0)) + 1; monde.heros.remplir_pots(); monde.ui.lieu("Des bocaux plus grands !", "%d mètres de trait, maintenant" % Pinceaux.metres())
	if d.has("medium"): Jeu.partie["cadeaux"]["medium"] = int(Jeu.partie["cadeaux"].get("medium", 0)) + 1; monde.ui.lieu("Ta peinture sèche moins vite !", "Son pouvoir dure plus longtemps")
	if d.has("coeur"): Jeu.partie["cadeaux"]["coeur"] = 1; monde.ui.lieu("Un cœur de lanterne !", "Tu portes ta propre lumière, dans le noir")
	if d.has("perles"): Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) + int(d["perles"]); Jeu.faire("vu_perle"); monde.ui.perle_prise(); Jeu.message.emit("+ %d perles" % int(d["perles"]), 3.0)
	Jeu.son("eclat", 1.2)
	Jeu.sauver()
	Jeu.compte_change.emit()

# ---------------------------------------------------------------- une chose perdue : une lettre, une bouteille, une note, un moineau sur un toit
class Trouvaille extends Node3D:
	var monde
	var q: String
	var id: int
	var m: Node3D
	var age := randf() * 5.0
	var t := -1.0
	func _init(w, o: Dictionary) -> void:
		monde = w
		q = o["quete"]
		id = int(o["id"])
	func _ready() -> void:
		if Jeu.fait("t_%s_%d" % [q, id]): queue_free(); return
		add_to_group("trouvailles")
		m = Formes.noeud(self)
		match q:
			"basile":
				var c := Corps.new("outil_lettre", true)
				c.scale = Vector3.ONE * 2.2
				m.add_child(c)
			"azur":
				var v := Formes.matiere(Color("7fd0c0"), 0.25)
				Formes.pose(m, Formes.tour([Vector2(0.0, -0.32), Vector2(0.13, -0.31), Vector2(0.15, -0.26), Vector2(0.15, 0.02), Vector2(0.06, 0.15), Vector2(0.055, 0.30), Vector2(0.075, 0.31), Vector2(0.0, 0.33)], 16), v, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, 0.5))
				Formes.pose(m, Formes.cylindre(0.05, 0.05, 0.24, 10), Formes.matiere(Color("fff3df")), Vector3(0.02, -0.08, 0.16), Vector3.ONE, Vector3(0, 0, 0.5))
				var l := OmniLight3D.new()
				l.light_color = Color("9ff0e0"); l.light_energy = 1.2; l.omni_range = 4.0
				add_child(l)
			"olive": m.add_child(Moineau.new())
			"prune":
				var v := Formes.matiere(Color("b58af0"), 0.5)
				v.set_shader_parameter("vivant", 1.0)
				Formes.pose(m, Formes.boule(0.15, 14), v, Vector3(-0.10, -0.22, 0), Vector3(1.2, 0.85, 0.8), Vector3(0, 0, 0.35))
				Formes.pose(m, Formes.cylindre(0.028, 0.028, 0.62, 8), v, Vector3(0.05, 0.10, 0))
				Formes.pose(m, Formes.boite(Vector3(0.24, 0.10, 0.05)), v, Vector3(0.15, 0.36, 0), Vector3.ONE, Vector3(0, 0, -0.45))
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		if q == "prune":                                        # on ne les voit qu'avec le violet en main
			visible = h.couleur == "violet"
			if not visible: return
		if t >= 0.0:                                            # le moineau s'envole vers Olive
			t += dt
			var but: Node3D = monde.trouve("olive")
			var vers: Vector3 = (but.global_position if but else global_position + Vector3(0, 20, 0)) + Vector3.UP * 2.0
			global_position = global_position.move_toward(vers, 11.0 * dt) + Vector3.UP * (4.0 * dt if t < 0.6 else 0.0)
			look_at(vers + Vector3(0, 0.01, 0.01), Vector3.UP, true)
			(m.get_child(0) as Moineau).vole = true
			if global_position.distance_to(vers) < 0.6 or t > 9.0: queue_free()
			return
		if q != "olive": m.rotation.y += 1.3 * dt; m.position.y = 0.08 * sin(age * 2.0)
		var d: Vector3 = h.global_position + Vector3.UP * 0.7 - global_position
		if absf(d.y) > (1.4 if q != "olive" else 2.2) or Vector2(d.x, d.z).length() > (1.1 if q != "olive" else 2.2) or monde.occupe or monde.histoire.scene: return
		if not Jeu.fait("vu_" + q) and q == "olive": return
		Habitants.trouve(q, id, monde)
		if q == "basile": monde.histoire.dit([["plume" if Jeu.fait("plume") else "", "Une lettre ! %s" % Habitants.LETTRES[id]]])
		if q == "prune": Jeu.son("carillon", [1.0, 1.125, 1.25, 1.5, 1.68][id])
		if q == "olive": t = 0.0
		else: queue_free()

# ---------------------------------------------------------------- un moineau, tout rond
class Moineau extends Node3D:
	var vole := false
	var age := randf() * 9.0
	var ailes := []
	var corps: Node3D
	func _ready() -> void:
		corps = Formes.noeud(self)
		var brun := Formes.matiere(Color("a9743f")); var clair := Formes.matiere(Color("f6e2bf")); var noir := Formes.matiere(Color("3a2a2a"), 0.0, false); var bec := Formes.matiere(Color("f0a030"))
		Formes.pose(corps, Formes.boule(0.15, 16), brun, Vector3(0, 0.17, 0), Vector3(1, 0.95, 1.12))
		Formes.pose(corps, Formes.boule(0.115, 14), clair, Vector3(0, 0.135, 0.065), Vector3(1, 0.95, 1.0))
		Formes.pose(corps, Formes.boule(0.03, 8), bec, Vector3(0, 0.19, 0.185), Vector3(0.7, 0.6, 1.4))
		Formes.pose(corps, Formes.boite(Vector3(0.09, 0.02, 0.17)), brun, Vector3(0, 0.20, -0.20), Vector3.ONE, Vector3(0.5, 0, 0))
		for s in [-1, 1]:
			Formes.pose(corps, Formes.boule(0.018, 8), noir, Vector3(s * 0.07, 0.225, 0.14))
			var a := Formes.noeud(corps, Vector3(s * 0.13, 0.20, 0))
			Formes.pose(a, Formes.boule(0.1, 12), Formes.matiere(Color("8a5a30")), Vector3(s * 0.02, -0.02, -0.02), Vector3(0.35, 0.8, 1.15))
			ailes.append(a)
	func _process(dt: float) -> void:
		age += dt
		if vole:
			for i in 2: ailes[i].rotation.z = (1 if i else -1) * (1.2 + 0.9 * sin(age * 34.0))
			corps.position.y = 0.0
			return
		for a in ailes: a.rotation.z = 0.0
		var c := fmod(age, 2.4)                              # il sautille, il picore
		corps.position.y = 0.10 * absf(sin(c * 9.0)) if c < 0.7 else 0.0
		corps.rotation.x = 0.7 * maxf(0.0, sin((c - 1.2) * 12.0)) if c > 1.2 and c < 2.0 else 0.0

# ---------------------------------------------------------------- une bande de moineaux : on approche, ils s'envolent, ils reviennent
class Moineaux extends Node3D:
	var monde
	var o: Dictionary
	var l := []
	var t := 0.0
	var loin := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		for i in int(o.get("nb", 5)):
			var m := Moineau.new()
			add_child(m)
			var a := i * 2.4
			m.position = Vector3(cos(a), 0, sin(a)) * (0.45 + 0.28 * i)
			m.rotation.y = randf() * TAU
			l.append([m, m.position, Vector3(cos(a * 1.7) * 7.0, 7.0 + i, sin(a * 1.7) * 7.0)])
	func _physics_process(dt: float) -> void:
		var d: float = monde.heros.global_position.distance_to(global_position)
		if d > 70.0: return
		t += dt
		if not loin and d < 3.4 and Vector2(monde.heros.velocity.x, monde.heros.velocity.z).length() > 2.6: loin = true; t = 0.0; Jeu.son("plane", 1.6, 0.5)
		elif loin and t > 7.0 and d > 5.0: loin = false; t = 0.0
		for x in l:
			var m: Moineau = x[0]
			var but: Vector3 = x[2] if loin else x[1]
			var e := but - m.position
			m.vole = e.length() > 0.15
			m.visible = not loin or t < 1.6
			if m.vole:
				m.position = m.position.move_toward(but, (9.0 if loin else 6.0) * dt)
				m.rotation.y = atan2(e.x, e.z)

# ---------------------------------------------------------------- le semis de Cerise : un coup de vert, et tout sort de terre
class Semis extends ObjetsC.Peignable:
	var fleurs := []
	func cle() -> String: return "t_cerise_%d" % int(o["id"])
	func construit() -> void:
		couleur = "vert"
		portee = 1.9
		au_sol = true
		Formes.pose(self, Formes.boule(0.75, 18), Formes.matiere(Color("8a5a3c")), Vector3.ZERO, Vector3(1.25, 0.20, 0.8))
		var g := RandomNumberGenerator.new()
		g.seed = int(o["id"]) + 4
		for i in 9:
			var n := Formes.noeud(self, Vector3(g.randf_range(-0.75, 0.75), 0.08, g.randf_range(-0.42, 0.42)))
			var c: Color = [Color("f2553d"), Color("ffcb3d"), Color("fff3df"), Color("f4a3c0")][i % 4]
			var ht := g.randf_range(0.30, 0.55)
			Formes.pose(n, Formes.cylindre(0.018, 0.024, ht, 6), Formes.matiere(Color("5f9f45")), Vector3(0, ht / 2, 0))
			for k in 5: Formes.pose(n, Formes.boule(0.062, 10), Formes.matiere(c), Vector3(cos(TAU * k / 5) * 0.075, ht, sin(TAU * k / 5) * 0.075), Vector3(1, 0.6, 1))
			Formes.pose(n, Formes.boule(0.05, 10), Formes.matiere(Color("f0a030")), Vector3(0, ht + 0.02, 0))
			n.rotation = Vector3(g.randf_range(-0.2, 0.2), g.randf() * TAU, g.randf_range(-0.2, 0.2))
			n.scale = Vector3.ONE * 0.001
			n.visible = false
			fleurs.append(n)
	func consigne() -> String: return "faire pousser"
	func eveil(vite: bool) -> void:
		for i in fleurs.size():
			fleurs[i].visible = true
			if vite or Jeu.vite: fleurs[i].scale = Vector3.ONE
			else: create_tween().tween_property(fleurs[i], "scale", Vector3.ONE, 0.7).set_delay(i * 0.07).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if vite: return
		Jeu.son("pousse")
		Habitants.trouve("cerise", int(o["id"]), monde)

# ---------------------------------------------------------------- une lanterne d'Ambre, éteinte : un peu de jaune, ou une étincelle
class Lanterne extends ObjetsC.Peignable:
	var c: Corps
	var l: OmniLight3D
	func cle() -> String: return "t_ambre_%d" % int(o["id"])
	func construit() -> void:
		couleur = "jaune"
		au_sol = true
		portee = 1.9
		collision_layer = 1
		var k := CollisionShape3D.new()
		var f := CylinderShape3D.new()
		f.radius = 0.2; f.height = 3.4
		k.shape = f
		k.position.y = 1.7
		add_child(k)
		c = Corps.new("lanterne")
		add_child(c)
		c.regle("vivant", -1.0)
		l = OmniLight3D.new()
		l.light_color = Color("ffd98a"); l.omni_range = 9.0; l.light_energy = 0.0
		l.position.y = 3.0
		add_child(l)
	func touche(p: Vector3) -> bool: return p.distance_to(global_position + Vector3.UP * 3.0) < 1.3 or p.distance_to(global_position + Vector3.UP * 1.0) < 1.0
	func consigne() -> String: return "allumer"
	func eveil(vite: bool) -> void:
		c.regle("vivant", 1.0)
		l.light_energy = 1.8
		if vite: return
		Jeu.son("pigment", 1.5, 0.6)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 3.0, Color("ffd98a"), 26, 4.5)
		Habitants.trouve("ambre", int(o["id"]), monde)
