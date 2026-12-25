class_name Finale
extends Node
# Le chapitre 6 : le dernier tableau. D'abord la lanterne, les verres et les trois phares ; puis les quatre tableaux dans le tableau, la grande toile et la fin.
# (Attention, ce fichier raconte la fin.) Le plan : docs/dernier_tableau.md

var monde
var h: Heros:
	get: return monde.heros
var his: Histoire:
	get: return monde.histoire

static func creer(o: Dictionary, w) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"flamme": x = Flamme.new()
		"dernier": x = Dernier.new()
		"grande_toile": x = GrandeToile.new()
		"garance": x = GrandeToile.Assise.new()
		"place_vide": x = GrandeToile.Place.new()
		"tableau_fini": x = TableauFini.new()
		_: return null
	x.monde = w
	x.o = o
	return x

static func phares() -> int: return ["rouge", "vert", "bleu"].filter(func(k): return Jeu.fait("phare_" + k)).size()
static func verres() -> int: return Eclairage.a_soi().size()
const OU := {"rouge": ["fete", "à la Fête Foraine, derrière le chapiteau"], "vert": ["collines", "dans les Collines, au nord-ouest, loin derrière la grotte"], "bleu": ["vallee", "dans la Vallée du Miroir, à l'ouest du lac"]}

# ---------------------------------------------------------------- ce qu'il faut faire, et ce qu'en dit Plume
func objectif() -> String:
	if not Jeu.fait("dernier_vu"): return "Rentrer au Jardin : le dernier tableau attend son coin"
	if not Jeu.fait("lanterne_vide"): return "Demander de la lumière à Safran, devant la Galerie"
	if not Jeu.fait("lanterne"): return "Allumer la vieille lanterne à la Lanterne du bourg, en haut du clocher"
	if phares() < 3: return "Rallumer les trois phares : Fête, Collines, Vallée (%d / 3)" % phares()
	if not Jeu.fait("toile_ouverte"): return "Rentrer au Jardin : les trois rayons se croisent là-bas"
	if not Jeu.fait("dernier"): return "Sauter dans le dernier tableau, au Jardin"
	if monde.nom == "dernier_page" and not Jeu.fait("chapitre6"):
		if not Jeu.fait("garance_vue"): return "Suivre le chemin jusqu'à Garance"
		return "Donner un coup de pinceau sur la grande toile vide" if not Jeu.fait("tache") else "Peindre la grande toile, comme tu veux"
	if not Jeu.fait("chapitre6"): return "Traverser le dernier tableau, et retrouver Garance"
	if not Pinceaux.a("stylo"): return "Aller voir Garance à l'Atelier, au Jardin"
	return "Se promener. Éclats retrouvés : %d / %d" % [Jeu.total_eclats(), Histoire.TOTAL]

func conseil() -> String:
	var n: String = monde.nom
	if not Jeu.fait("dernier_vu"): return "Le dernier tableau est au Jardin, sur son grand chevalet. Il lui manque un coin... et le coin, c'est moi."
	if not Jeu.fait("lanterne_vide"): return "De la lumière... Safran garde plein de vieilles choses, à la Galerie. Il a sûrement une lampe !"
	if not Jeu.fait("lanterne"):
		if n == "clocher": return "Tout en haut ! La Lanterne du bourg ne dira pas non pour une petite flamme."
		return "La Lanterne du bourg ! C'est la première chose qu'on a rallumée, tu te souviens ? Remontons au clocher."
	if n.begins_with("dernier"): return conseil_dedans()
	if phares() < 3:
		for k in OU:
			if OU[k][0] != n or Jeu.fait("phare_" + k): continue
			if not Jeu.fait("verre_" + k): return "Il y a un phare, ici ! Son verre est %s. Il doit être au pied." % ({"rouge": "rouge", "vert": "vert", "bleu": "bleu"}[k])
			return {"rouge": "Les marches rouges se promènent ! Attends que l'une descende, monte, et laisse-toi porter.", "vert": "Deux vitres vertes, face à face... De l'une à l'autre, en rebondissant ! Et puis il y a les marches.",
				"bleu": "Les marches bleues tournent autour du phare. En haut, tape la grosse lampe avec ton pinceau !"}[k]
		var reste: Array = OU.keys().filter(func(k): return not Jeu.fait("phare_" + k))
		return "Un phare %s. C'est écrit au dos de la lanterne !" % (" et un autre ".join(reste.map(func(k): return OU[k][1])))
	if not Jeu.fait("toile_ouverte"): return "Regarde le ciel ! Les trois rayons vont tous du même côté. Vers chez nous. Vers le Jardin !"
	if not Jeu.fait("chapitre6"): return "Le dernier tableau est ouvert, au Jardin. On y va ? ...On y va."
	if not Pinceaux.a("stylo"): return "Garance est rentrée à l'Atelier, au Jardin. Elle a quelque chose pour toi. Je sais quoi, mais je ne dirai rien."
	return ["Et si on allait voir le tableau, à la Galerie ? J'aime bien me chercher dedans. Je suis tout petit, en haut à gauche.", "Avec le stylo, on peut marcher au-dessus du vide ! Il y a sûrement des perles qu'on a laissées derrière nous.",
		"Le carnet dit ce qui reste à trouver. Mais rien ne presse. C'est ça qui est bien.", "Un bon peintre se promène beaucoup. C'est Garance qui le dit."][_tour(4)]

func conseil_dedans() -> String:
	match monde.nom:
		"dernier_nuit": return ["On ne voit que ce qu'on éclaire. Un coup de pinceau sur une lampe, et elle garde la couleur du verre que tu tiens.", "Une lampe rouge, et le verre vert en main : là où les deux se touchent, c'est jaune !",
			"Si une porte de verre te barre la route, change de verre. Elle ne tient que dans sa lumière."][_tour(3)]
		"dernier_crayon": return ["Le chêne, puis le rocher aux lierres, puis la montgolfière... Elle a tout empilé, du bas de la page jusqu'en haut.", "Du rouge dans un braséro, et je plane ! De là-haut, on va loin.",
			"La tour qui penche : une marche de bois, une marche de verre, et encore une de bois. Change de verre en l'air."][_tour(3)]
		"dernier_page":
			if Jeu.fait("chapitre6"): return "C'est ici que tu es né. Drôle d'endroit, non ? Moi, je le trouve parfait."
			if not Jeu.fait("garance_vue"): return "Elle est au bout du chemin. Va. Je reste derrière toi."
			return "Vas-y. N'importe où, n'importe quelle couleur. C'est comme ça que ça commence." if not Jeu.fait("tache") else "Du bleu, du rouge, du vert ! Et si tu sautes et que tu retombes de tout ton poids, ça éclabousse !"
	return ["Change de verre, et regarde ce qui apparaît.", "Un seul verre à la fois. Mais je peux en changer très vite, même en plein saut !", "Ces gommes... Ce sont ses doutes, je crois. Elles effacent tout ce qui bouge."][_tour(3)]
var _dit := 0
func _tour(n: int) -> int: _dit += 1; return (_dit - 1) % n
func verre_change() -> void: pass
func lampe_changee(_l) -> void: pass

func scene_de(n: String) -> String:                       # la scène qui attend à l'arrivée
	if not Jeu.fait("chapitre5"): return ""
	if n == "jardin" and not Jeu.fait("dernier_vu"): return "devant_le_dernier"
	if n == "jardin" and phares() == 3 and not Jeu.fait("toile_ouverte"): return "les_trois_rayons"
	if n == "jardin" and Jeu.fait("chapitre6") and not Jeu.fait("garance_rentree"): return "chez_garance"
	if n in ["dernier", "dernier_nuit", "dernier_crayon", "dernier_page"] and not Jeu.fait(n) and Jeu.fait("toile_ouverte"): return "arrivee_" + n
	return ""

# ---------------------------------------------------------------- 1. au Jardin, devant le dernier tableau
func _toile() -> Node3D: return get_tree().get_nodes_in_group("dernier")[-1]

func devant_le_dernier() -> void:
	his._debut()
	var t := _toile()
	var c := t.global_position + Vector3.UP * 3.2
	var f := t.global_basis.z
	h.placer(t.global_position + f * 6.5, atan2(-f.x, -f.z))
	Jeu.couper_musique(1.0)
	his.vol(his.vue(c + f * 15.0 + Vector3(5, 4, 0), c), his.vue(c + f * 9.5 + Vector3(2.2, 0.4, 0), c), 7.0)
	await his.attend(2.0)
	await his.dit([["plume", "Le voilà. Le dernier tableau. Celui qui devait montrer le monde entier, d'un seul coup d'oeil.", "emerveille"], ["plume", "Regarde en haut, à droite. Il est déchiré. C'est... c'est ma place."],
		["plume", "Je me déplie, et on voit ce que ça donne ? Ne bouge pas. J'ai un peu le trac."]])
	monde.plume.but = c + Vector3(1.6, 1.6, 0).rotated(Vector3.UP, atan2(f.x, f.z)) + f * 0.25
	await his.attend(1.6)
	Jeu.son("feuille", 0.8)
	Jeu.son("eclat", 0.6)
	t.coin(true)
	monde.plume.visible = false
	await his.attend(1.0)
	await monde.ui.blanc(1.0, 0.7)
	await his.attend(0.9)
	await his.dit([["plume", "C'est ouvert ! Et c'est... Oh. C'est tout blanc.", "surpris"], ["plume", "Ocre ? Tu es où ? Je ne te vois pas. Je ne vois même pas mon bec."], ["plume", "On ressort ! On ressort !"]])
	t.coin(false)
	monde.plume.visible = true
	monde.plume.saute_a(c + f * 1.5)
	monde.plume.but = null
	await monde.ui.blanc(0.0, 0.8)
	his.plan(h.global_position + f.rotated(Vector3.UP, 2.4) * 3.0 + Vector3.UP * 1.7, h.global_position + Vector3.UP * 1.2)
	await his.dit([["plume", "Peindre ne servira à rien, là-dedans : on ne voit même pas où poser le pinceau. Il nous faut de la lumière."], ["plume", "Safran garde toutes sortes de vieilles choses, à la Galerie. Allons lui demander !"]])
	Jeu.faire("dernier_vu")
	Jeu.musique(monde.air())
	his._fin()
	monde.cam.derriere()

func revoir_le_dernier() -> void:
	if phares() < 3: await his.dit([["plume", "Si blanc qu'on n'y voit rien. Il nous faut de la lumière. Beaucoup de lumière."]])

# ---------------------------------------------------------------- 2. la lanterne
func safran() -> bool:                                    # rend vrai si Safran avait quelque chose à dire là-dessus
	if not Jeu.fait("dernier_vu") or Jeu.fait("chapitre6"): return false
	if not Jeu.fait("lanterne_vide"):
		await his.dit([["safran", "De la lumière ? Pour voir dans du blanc ? Hum. Attends voir."], ["safran", "Voilà. La lanterne de Garance. Elle travaillait la nuit avec, quand elle était petite. Il n'y a plus de flamme dedans depuis longtemps."],
			["safran", "Elle disait toujours : « Le blanc n'est pas vide, Safran. Toutes les couleurs sont dedans. Il faut juste savoir les en faire sortir. » Je n'ai jamais compris."]])
		Jeu.faire("lanterne_vide")
		Jeu.son("cadeau")
		monde.ui.nouveau("Trouvaille", "La lanterne de Garance", "", "Une vieille lanterne de peintre. Il y a une fente pour glisser un verre, et trois mots gravés au dos.")
		await his.dit([["plume", "Une flamme... La Lanterne du bourg ! Tout en haut du clocher. C'est la première chose qu'on a rallumée, toi et moi."]])
		return true
	if not Jeu.fait("lanterne"): await his.dit([["safran", "Une petite flamme, et elle repartira. Demande donc à la grande soeur, là-haut, dans le clocher."]]); return true
	if phares() < 3: await his.dit([["safran", "Trois verres, trois phares. Rouge, vert, bleu. Mon grand-père les voyait depuis la place, les soirs clairs."], ["safran", "Quand les trois rayons se croisaient, ça faisait du blanc. Du vrai. Pas celui qui mange tout : celui qui éclaire."]]); return true
	await his.dit([["safran", "Les trois rayons ! Tu les as vus ? Toute la place est dehors, le nez en l'air !"], ["safran", "Ils tombent sur le Jardin. Va, petit. Je crois que c'est maintenant."]])
	return true

func la_flamme(f: Node3D) -> void:
	his._debut()
	var p := f.global_position
	var d := h.global_position - p
	d.y = 0
	d = d.normalized() if d.length() > 0.2 else Vector3.BACK
	his.plan(h.global_position + d * 2.6 + Vector3(0, 1.9, 0) + d.cross(Vector3.UP) * 1.4, p + Vector3.UP * 0.6)
	await his.dit([["plume", "Bonsoir, madame la Lanterne. On vous emprunte une petite flamme. On vous la rend, promis."]])
	Jeu.son("lampe")
	Formes.particules(monde.lieu, p + Vector3.UP * 0.8, Color("ffd84a"), 30, 5.0)
	await his.attend(1.0)
	Jeu.faire("lanterne")
	Jeu.son("cadeau")
	f.queue_free()
	monde.ui.nouveau("Trouvaille", "La lanterne est allumée", "", "Plume la porte. Il lui manque ses trois verres : rouge, vert, bleu. Trois phares les gardent.")
	await his.dit([["plume", "Elle brûle ! Laisse, c'est moi qui la porte. Toi, tu as déjà les mains prises.", "content"], ["plume", "Il y a des mots gravés, au dos. « Le rouge à la Fête. Le vert aux Collines. Le bleu à la Vallée. »"],
		["plume", "Et dessous, tout petit : « Les trois ensemble. » Les trois phares, Ocre ! Ils sont éteints depuis si longtemps qu'on ne les regardait même plus."]])
	his._fin()
	monde.cam.derriere()

# ---------------------------------------------------------------- 3. les verres et les phares
func verre(k: String, x: Node3D) -> void:
	his._debut()
	h.figer()
	monde.cam.lacet = h.cap
	Jeu.son("verre", 1.0)
	Jeu.son("cadeau")
	Jeu.faire("verre_" + k)
	if is_instance_valid(x): x.queue_free()
	monde.lumiere.change(Eclairage.VERRES[k])
	monde.ui.banniere("Le verre %s" % k, Eclairage.TEINTES[Eclairage.VERRES[k]], "dans la lanterne de Garance")
	await his.attend(2.4)
	h.liberer()
	var n := verres()
	if n == 1: await his.dit([["plume", "Oh ! Tu as vu ? Il y a des marches ! Elles étaient là, on voyait seulement le plomb. Il leur fallait du %s." % k],
		["plume", "Ce sont des vitraux. Ils ne tiennent que dans la lumière de leur couleur. Et la lanterne ne porte pas loin : reste près de moi !"]])
	elif n == 2:
		monde.ui.nouveau("Nouveau geste", "Changer de verre", "croix vers le haut   (en l'air : Y)" if Jeu.manette else "F   (en l'air : E)", "Un seul verre à la fois dans la lanterne. Un vitrail rouge ne tient que dans le rouge, un vert que dans le vert, un bleu que dans le bleu.")
		await his.dit([["plume", "Un deuxième verre ! Mais il n'y a qu'une fente. Je peux en changer très vite, même en plein saut."]])
	else: await his.dit([["plume", "Les trois verres ! Rouge, vert, bleu. Si on pouvait les mettre tous à la fois...", "emerveille"]])
	his._fin()
	monde.cam.derriere()

func phare(x: Node3D) -> void:
	his._debut()
	var k: String = x.couleur
	var p := x.global_position
	Jeu.son("phare")
	monde.cam.secoue(0.3)
	var d := (h.global_position - p)
	d.y = 0
	d = d.normalized() if d.length() > 0.2 else Vector3.BACK
	his.vol(his.vue(p + d * 13 + Vector3(0, 0.5, 0), p + Vector3.UP * 3.0), his.vue(p + d.rotated(Vector3.UP, 0.8) * 34 + Vector3(0, -7, 0), p + Vector3.UP * 14.0), 5.0)
	Formes.particules(monde.lieu, p + Vector3.UP * 1.6, Eclairage.TEINTES[Eclairage.VERRES[k]], 40, 8.0)
	await his.attend(2.2)
	monde.ui.banniere("Le phare %s" % k, Eclairage.TEINTES[Eclairage.VERRES[k]], "éclaire à nouveau")
	await his.attend(2.4)
	var n := phares()
	var reste: Array = OU.keys().filter(func(q): return not Jeu.fait("phare_" + q))
	if n == 1: await his.dit([["plume", "On doit le voir de partout ! Regarde comme il part droit."], ["plume", "Il en reste deux : %s, et %s." % [OU[reste[0]][1], OU[reste[1]][1]]]])
	elif n == 2: await his.dit([["plume", "Deux rayons ! Là où ils se croisent, le ciel devient %s. Encore un, et..." % {"rouge": "turquoise", "vert": "rose", "bleu": "jaune"}[reste[0]]], ["plume", "Le dernier est %s." % OU[reste[0]][1]]])
	else: await his.dit([["plume", "Les trois ! Ocre, les trois !", "rit"], ["plume", "Ils se penchent... Ils vont tous au même endroit. Par là, c'est le Jardin !"]])
	his._fin()
	monde.cam.derriere()

# ---------------------------------------------------------------- 4. les trois rayons sur la toile
func les_trois_rayons() -> void:
	his._debut()
	var t := _toile()
	var c := t.global_position + Vector3.UP * 3.2
	var f := t.global_basis.z
	h.placer(t.global_position + f * 7.5, atan2(-f.x, -f.z))
	Jeu.couper_musique(1.0)
	monde.heure("nuit")
	his.vol(his.vue(c + f * 24.0 + Vector3(9, 8, 0), c + Vector3.UP * 4.0), his.vue(c + f * 11.0 + Vector3(2.5, 0.8, 0), c), 9.0)
	await his.attend(1.4)
	var i := 0
	for k in ["rouge", "vert", "bleu"]:
		Jeu.son("lampe", [0.84, 1.0, 1.19][i])
		t.rayon(k)
		i += 1
		await his.attend(1.3)
	await his.dit([["plume", "Rouge et vert : du jaune. Avec le bleu... Du blanc. Du blanc !"], ["plume", "C'est ça qu'elle disait. Le blanc n'est pas vide. Toutes les couleurs sont dedans !", "emerveille"]])
	Jeu.son("phare", 1.2)
	t.ouvre()
	Jeu.faire("toile_ouverte")
	await his.attend(2.0)
	await his.dit([["plume", "On voit quelque chose. Des marches. Des colonnes. C'est grand... C'est tellement grand."], ["plume", "Elle est là-dedans, Ocre. Quelque part. Tu es prêt ? Moi non. Allons-y.", "decide"]])
	monde.heure("jour")
	Jeu.musique(monde.air())
	his._fin()
	monde.cam.derriere()

# ---------------------------------------------------------------- 5. dedans : quatre tableaux, l'un dans l'autre
func _vues_arrivee(d: float) -> void:
	var v: Array = monde.infos["vues"]["arrivee"]
	his.vol(his.vue(his._v(v[0]), his._v(v[1])), his.vue(his._v(v[2]), his._v(v[3])), d)

func arrivee_dernier() -> void:
	his._debut()
	Jeu.faire("dernier")
	_vues_arrivee(10.0)
	await his.attend(2.6)
	await his.dit([["plume", "Des colonnes. Des escaliers. Tout est droit, tout est parfait. Et il n'y a personne."], ["plume", "On dirait qu'elle a fait très attention. Trop."],
		["plume", "Tu vois ces cercles de plomb, dans le vide ? Ce sont des vitraux. Rouge, vert, bleu... Il faudra changer de verre en chemin."]])
	his._fin()
	monde.cam.derriere()

func arrivee_dernier_nuit() -> void:
	his._debut()
	Jeu.faire("dernier_nuit")
	_vues_arrivee(9.0)
	await his.attend(2.4)
	await his.dit([["plume", "Un tableau dans le tableau ! Et celui-là est tout noir."], ["plume", "Elle n'arrivait pas à peindre le jour, alors elle a essayé la nuit."],
		["plume", "Il y a des lampes. Si tu leur donnes un coup de pinceau, je crois qu'elles garderont la couleur de notre verre. Deux lumières l'une sur l'autre, tu te souviens de ce que ça fait ?"]])
	his._fin()
	monde.cam.derriere()

func arrivee_dernier_crayon() -> void:
	his._debut()
	Jeu.faire("dernier_crayon")
	_vues_arrivee(10.0)
	await his.attend(2.2)
	await his.dit([["plume", "Encore un ! Au crayon, cette fois. C'est plus petit. C'est plus... gai ?"], ["plume", "Mais je reconnais tout ! Le chêne, le rocher aux lierres, la montgolfière, la tour qui penche. Tout notre voyage, l'un sur l'autre !"],
		["plume", "Elle dessinait déjà tout ça à onze ans. Le bourg est tout en haut, évidemment."]])
	his._fin()
	monde.cam.derriere()

func arrivee_dernier_page() -> void:
	his._debut()
	Jeu.faire("dernier_page")
	Jeu.couper_musique(1.5)
	_vues_arrivee(11.0)
	await his.attend(3.4)
	await his.dit([["plume", "... Oh."], ["plume", "Du crayon de cire. Une maison, un soleil. Une fleur plus haute que la maison."], ["plume", "Le N est à l'envers. Regarde, Ocre : elle avait six ans."]])
	Jeu.musique(monde.air())
	his._fin()
	monde.cam.derriere()

func la_place(x: Node3D) -> void:                        # à côté de la petite fille, il manque quelqu'un
	his._debut()
	Jeu.faire("place_vue")
	var p := x.global_position
	var f := x.global_basis.z
	var d := x.global_basis.x
	his.vol(his.vue(h.global_position + Vector3(0.4, 1.9, 1.6), p + Vector3(0, 1.0, 0) + d * 0.7), his.vue(p + f * 5.0 + Vector3(0, 1.4, 0), p + Vector3(0, 1.1, 0) + d * 0.75), 4.5)
	await his.attend(2.8)
	await his.dit([["plume", "Ça, c'est elle. Avec ses couettes. Elle donne la main à quelqu'un..."], ["plume", "Mais il n'y a personne. Il ne reste que la place."]])
	h.placer(p + f * 0.10, atan2(f.x, f.z))
	his.vol(his.vue(p + f * 4.2 + Vector3(0, 1.3, 0), p + Vector3(0, 0.9, 0) + d * 0.5), his.vue(p + f * 3.0 + Vector3(0, 1.1, 0) + d * 0.3, p + Vector3(0, 0.85, 0) + d * 0.35), 7.0)
	Jeu.son("miroir", 0.9)
	await his.attend(2.6)
	await his.dit([["plume", "Un béret de travers.", "curieux"], ["plume", "Un bras plus long que l'autre."], ["plume", "..."], ["plume", "Ocre. C'est toi.", "surpris"]])
	await his.attend(1.2)
	await his.dit([["plume", "« Il est tout de travers, mais il est gentil, alors je le garde. » C'est ce qu'elle disait, la petite, dans le rêve."],
		["plume", "Tu es son tout premier dessin. Voilà pourquoi tu as encore tes couleurs. La nuit où elle a tout effacé, elle n'a pas pu t'effacer, toi."], ["plume", "Viens. Je crois qu'elle est juste là, derrière la maison."]])
	h.placer(p + f * 1.3, atan2(-p.x + 1.0, -8.0))
	his._fin()
	monde.cam.derriere()

func _garance() -> Node3D: return get_tree().get_nodes_in_group("garance_assise")[-1] if not get_tree().get_nodes_in_group("garance_assise").is_empty() else null
func _grande() -> GrandeToile: return get_tree().get_nodes_in_group("grande_toile")[-1]

func _physics_process(_dt: float) -> void:                # au bout du chemin
	if monde == null or monde.nom != "dernier_page" or monde.occupe or his.scene or Jeu.fait("garance_vue") or Jeu.fait("chapitre6"): return
	if h.controle and h.global_position.z < -1.5 and h.global_position.y > -1.0: garance_vue()

func garance_vue() -> void:
	his._debut()
	Jeu.faire("garance_vue")
	var g := _garance()
	var p := g.global_position
	h.placer(p + Vector3(1.9, 0, 3.4), PI)
	his.vol(his.vue(p + Vector3(7.5, 3.4, 9.5), p + Vector3(0, 1.0, -6)), his.vue(p + Vector3(3.6, 2.0, 5.2), p + Vector3(0, 1.0, -3)), 8.0)
	await his.attend(3.0)
	await his.dit([["garance", "J'entends des pas. Ne dis rien. Si je me retourne, je vais voir tout ce que j'ai raté.", "inquiet"], ["garance", "Regarde-la, plutôt. La dernière. Elle doit montrer le monde entier, d'un seul coup d'oeil."],
		["garance", "Je sais tout ce qu'il y a dessus. Le lac, le clocher, la grande roue. Dans ma tête, elle est parfaite."], ["garance", "Et chaque fois que j'approche mon pinceau, elle l'est un peu moins. Alors j'efface."]])
	his.vol(his.vue(p + Vector3(-1.5, 1.15, -3.6), p + Vector3(0.35, 0.62, 0.0)), his.vue(p + Vector3(-0.8, 0.95, -2.7), p + Vector3(0.30, 0.60, 0.0)), 9.0)
	await his.dit([["plume", "Garance ! C'est nous ! C'est Plume. Et c'est Ocre.", "emerveille"], ["garance", "...Ocre ?"], ["garance", "Tu as fait tout ce chemin. Avec ton grand bras et ton petit bras.", "content"],
		["garance", "J'ai effacé un lac, une montagne, une ville entière. Je ne sais plus par où commencer, Ocre. Je ne sais plus commencer.", "triste"]])
	_grande().ouvre()
	his.vol(his.vue(p + Vector3(2.6, 2.4, 4.4), p + Vector3(-0.5, 0.4, -9)), his.vue(p + Vector3(1.4, 5.5, 3.0), p + Vector3(0, 0, -16)), 5.0)
	await his.attend(2.0)
	await his.dit([["plume", "Il ne répond pas. Il regarde la toile.", "pensif"], ["plume", "Ocre ? ...Tu penses à la même chose que moi ?", "decide"]])
	his._fin()
	monde.cam.derriere()
	Jeu.message.emit("La toile est vide. Donne-lui un coup de pinceau.", 4.0)

func parle_garance(g: Node3D) -> void:
	if not Jeu.fait("tache"): await his.dit([["garance", "Un seul trait, et elle ne sera plus parfaite. Tu comprends ?"]]); return
	var k := _grande().part() / GrandeToile.ASSEZ
	g.saute()
	await his.dit([["garance", "Oh, le lac ! Il est là, juste là ! Continue !" if k < 0.4 else "Tu dépasses de partout. C'est merveilleux. Ne t'arrête pas !" if k < 0.8 else "Encore un peu, Ocre. Elle respire déjà toute seule."]])

const EUX := -7.0                                       # où sont Garance et Ocre, dans le tableau
func premiere_tache(t: GrandeToile, d: Vector2, _c: String, co: Color) -> void:      # le premier coup de pinceau : une tache, de travers
	if his.scene: return
	his._debut()
	d = Vector2(clampf(d.x, -t.l / 2 + 4.0, t.l / 2 - 4.0), clampf(d.y, -t.p / 2 + 4.0, t.p / 2 - 4.5))
	if d.x > t.l / 2 - 13.0 and d.y > t.p / 2 - 6.0: d.x = t.l / 2 - 13.0      # (le coin où l'on signe)
	if d.y > t.p / 2 - 9.0 and absf(d.x - EUX) < 4.6: d.x = EUX + 4.6 * (1.0 if d.x > EUX - 2.0 else -1.0)      # (là, il y aura quelqu'un)
	Jeu.faire("tache")
	Jeu.couper_musique(0.4)
	Jeu.son("splotch", 0.55)
	monde.cam.secoue(0.5)
	var p := t.global_position + Vector3(d.x, 0, d.y)
	Jeu.partie["choix"]["tache"] = [d.x, d.y, 2.6, 1.0 + fmod(absf(d.x), 2.0), co.to_html(false)]
	t.mat.set_shader_parameter("tache_c", co)
	Formes.particules(monde.lieu, p + Vector3.UP * 0.3, co, 60, 9.0, 0.18)
	create_tween().tween_method(func(k: float): t.mat.set_shader_parameter("tache", Vector4(d.x, d.y, 2.6 * k, 1.0 + fmod(absf(d.x), 2.0))), 0.0, 1.0, 0.05 if Jeu.vite else 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	his.vol(his.vue(p + Vector3(3.5, 6.5, 6.5), p), his.vue(p + Vector3(2.0, 10.5, 9.5), p + Vector3(0, 0, 1.0)), 5.0)
	await his.attend(3.6)
	var g := _garance()
	var q := g.global_position
	g.leve = true; g.vers = p
	his.vol(his.vue(q + Vector3(1.9, 1.5, -3.2), q + Vector3(0, 1.0, 0)), his.vue(q + Vector3(1.1, 1.6, -2.3), q + Vector3(0, 1.25, 0)), 6.0)
	await his.attend(2.4)
	await his.dit([["garance", "Une tache."], ["garance", "Au beau milieu. De travers."], ["plume", "Il l'a fait exprès. Enfin... je crois.", "malin"]])
	his.vol(his.vue(p + Vector3(0, 9.0, 7.0), p), his.vue(p + Vector3(0, 7.0, 5.0), p), 6.0)
	await his.dit([["garance", "Attends. Penche la tête. On dirait un nuage. Ou un mouton qui court."], ["garance", "...On dirait quelque chose."], ["garance", "Elle n'est plus parfaite. Elle a commencé."]])
	create_tween().tween_property(g, "position", g.position + Vector3(1.6, 0, 0.6), 0.05 if Jeu.vite else 1.2)
	his.plan(q + Vector3(0.2, 1.7, -3.4), q + Vector3(1.2, 1.2, 0.2))
	g.saute()
	await his.dit([["garance", "Celle-là, je ne l'efface pas. Tu m'entends ? Personne ne l'efface !", "rit"], ["garance", "Continue, Ocre. Mets-en partout. Je veux voir !"]])
	g.vers = null
	Jeu.musique("fin")
	his._fin()
	t.ouvre()
	h.remplir_pots()
	monde.cam.derriere()
	Jeu.message.emit("Peins, comme tu veux, avec les couleurs que tu veux !", 4.0)

var _dits := {}
func toile_avance(t: GrandeToile) -> void:
	var k := t.part()
	var g := _garance()
	for x in [[0.08, "« Le ciel ! C'est le ciel ! »"], [0.20, "« Je reconnais ce toit... »"], [0.33, "« Oh, ils sont tous là. »"], [0.44, "« Encore ! Encore un peu ! »"]]:
		if k > x[0] and not _dits.has(x[0]):
			_dits[x[0]] = 1
			Jeu.message.emit("Garance : " + x[1], 2.6)
			if g: g.saute()
	if k >= GrandeToile.ASSEZ and not his.scene: toile_finie(t)

func toile_finie(t: GrandeToile) -> void:
	his._debut()
	var c := t.global_position
	var d := h.global_position - c
	Jeu.son("eclat", 0.7)
	t.vient(Vector2(d.x, d.z), 6.0)
	his.vol(his.vue(h.global_position + Vector3(0, 9, 8), h.global_position), his.vue(c + Vector3(0, 40.0, 17.0), c + Vector3(0, 0, 0.8)), 7.0)
	await his.attend(8.2)
	await his.dit([["garance", "Le lac. Le clocher. La grande roue. Et la Mine, et la fête, et la ville dont j'avais oublié le nom...", "emerveille"], ["garance", "Tout y est. Rien n'est droit. Et tout y est."]])
	var q := c + Vector3(9.0, 0, t.p / 2 + 2.6)
	var g := _garance()
	g.global_position = q; g.leve = true; g.vers = c + Vector3(14, 0, 14)
	h.placer(q + Vector3(1.6, 0, 0.3), PI)
	his.vol(his.vue(q + Vector3(-2.2, 1.9, -4.2), q + Vector3(0.7, 1.0, 0)), his.vue(q + Vector3(-1.2, 1.7, -3.4), q + Vector3(0.8, 1.05, 0)), 8.0)
	await his.dit([["garance", "Il manque quelque chose, en bas, à droite. La seule chose que je n'ai jamais faite sur un tableau."], ["plume", "La signature !"]])
	var r: int = await monde.ui.choix("garance", "On ne signe que ce qui est fini. Alors... qui signe ?", ["Garance", "Garance et Ocre", "Une autre tache"])
	Jeu.partie["choix"]["signature"] = clampi(r, 0, 2)
	var s := c + Vector3(t.l / 2 - GrandeToile.PAS.x, 0, t.p / 2 - GrandeToile.PAS.y)
	his.vol(his.vue(s + Vector3(0, 7.0, 6.5), s + Vector3(0, 0, -0.4)), his.vue(s + Vector3(0, 5.2, 4.6), s), 5.0)
	await his.attend(0.8)
	Jeu.son("pinceau", 0.9)
	Jeu.son("splotch", 0.8 if r == 2 else 1.5, 0.7)
	var l := GrandeToile.signe(t, t.mat, t.l, t.p, clampi(r, 0, 2))
	if l: l.modulate.a = 0.0; create_tween().tween_property(l, "modulate:a", 1.0, 0.05 if Jeu.vite else 1.2)
	await his.attend(2.0)
	his.plan(q + Vector3(-1.2, 1.7, -3.4), q + Vector3(0.8, 1.05, 0))
	await his.dit([[["garance", "Garance. Tout simplement. Ça fait drôle, de l'écrire.", "content"], ["garance", "Tous les deux. Ça me paraît juste. C'est toi qui as commencé."], ["garance", "Une tache pour signer ! ...Oui. Personne ne pourra l'imiter."]][clampi(r, 0, 2)],
		["garance", "C'est fini.", "content"], ["garance", "C'est fini, et c'est de travers. Et je ne changerais rien.", "rit"],
		["plume", "Et moi ? Il faut que je retourne dans mon coin ?"], ["garance", "Le coin restera déchiré, Plume. On verra un peu de ciel au travers. Rentrons à la maison."]])
	Jeu.faire("toile_finie")
	await monde.ui.blanc(1.0, 1.6)
	await la_fete()

# ---------------------------------------------------------------- 6. la fête au bourg, et les noms
const DITS := [["mimosa", "Tournée générale ! Aujourd'hui, les perles, je n'en veux pas !"], ["safran", "La Lanterne n'a jamais éclairé aussi loin. On la voit jusque dans les autres tableaux."],
	["carmin", "J'ai apporté toutes mes fusées. TOUTES."]]
func la_fete() -> void:
	Jeu.couper_musique(0.5)
	Jeu.faire("chapitre6")
	monde.charger("bourg", "galerie")
	monde.heure("nuit")
	monde.vif = true                                     # ce soir, tout est en couleurs
	his.scene = true
	h.controle = false
	monde.ui.cinema(true)
	Jeu.musique("fin")
	var gens := {}                                       # tout le monde est là, en couleurs, même ceux des autres tableaux
	for x in get_tree().get_nodes_in_group("pantins"): if x is Objets.Pantin and monde.lieu.is_ancestor_of(x) and x.qui != "": gens[x.qui] = x
	for q in ["pistache", "carmin", "vermeil", "sienne"] + ["muscade", "bistre", "cannelle", "noisette"].filter(func(k): return Jeu.fait("rendu_" + k)):
		if gens.has(q): continue
		gens[q] = Objets.Pantin.new(monde, {"qui": q})
		monde.lieu.add_child(gens[q])
	var n := 0
	for q in RONDE.filter(func(k): return gens.has(k)):
		var x: Objets.Pantin = gens[q]
		var a: float = lerpf(0.75, TAU - 0.75, n / maxf(1.0, RONDE.filter(func(k): return gens.has(k)).size() - 1.0))      # (devant, on laisse la place de regarder)
		var p := Vector3(sin(a), 0, cos(a)) * (7.0 + 0.9 * (n % 2))
		x.tour_ = []
		x.global_position = _au_sol(p)
		x.rotation.y = lerp_angle(atan2(-p.x, -p.z), 0.0, 0.35)
		x.tourne = x.rotation.y
		x.eveille()
		n += 1
	var g := GrandeToile.Assise.new()
	g.monde = monde; g.o = {}
	monde.lieu.add_child(g)
	g.debout = 1.0; g.leve = true
	g.global_position = _au_sol(Vector3(2.6, 0, 13.2))
	g.rotation.y = PI
	h.placer(_au_sol(Vector3(0.8, 0, 13.4)), PI)
	monde.plume.saute_a(h.global_position + Vector3(-1.2, 1.8, 0))
	his.vol(his.vue(Vector3(1.6, 13, 38), Vector3(0, 7, -6)), his.vue(Vector3(0.4, 4.4, 20.5), Vector3(0, 2.7, 0)), 11.0)      # par la rue du sud, entre les maisons
	await monde.ui.blanc(0.0, 1.4)
	_fusees(40)
	await his.attend(4.0)
	for k in 3:
		_pres_de(gens[DITS[k][0]], 1.0 if k != 1 else -1.0)
		await his.dit([DITS[k]])
	if Jeu.fait("fusain3"):
		for r in get_tree().get_nodes_in_group("rival"):
			if not monde.lieu.is_ancestor_of(r): continue
			var p: Vector3 = r.global_position
			var u := Vector3(-p.x, 0, -p.z).normalized()
			his.vol(his.vue(p + u * 4.0 + Vector3(0.8, 1.3, 0.8), p + Vector3.UP * 0.9), his.vue(p + u * 3.0 + Vector3(0.4, 1.0, 0.6), p + Vector3.UP * 0.9), 6.0)
		await his.dit([["fusain", "Je ne suis pas venu pour la fête. Je passais. ...C'est quoi, ces gâteaux ?"]])
	var q := h.global_position
	his.vol(his.vue(q + Vector3(-2.6, 1.6, -3.0), q + Vector3(0.9, 1.1, 0)), his.vue(q + Vector3(-1.4, 1.5, -2.8), q + Vector3(0.9, 1.2, 0)), 8.0)
	g.saute()
	await his.dit([["garance", "Dire que j'ai failli ne jamais voir ça."], ["garance", "Demain, je commence autre chose. Un tout petit tableau. Raté, si possible."], ["garance", "Merci, Ocre."]])
	his.vol(his.vue(Vector3(0, 5, 22), Vector3(0, 9, -10)), his.vue(Vector3(2.4, 17, 40), Vector3(0, 13, -12)), 40.0)
	await his.attend(0.6)
	await monde.ui.generique()
	await monde.ui.rideau(1.0, 1.4)
	monde.charger("bourg", "galerie")
	monde.heure("jour")
	Jeu.musique(monde.air())
	Jeu.sauver()
	his._fin()
	monde.cam.derriere()
	await monde.ui.rideau(0.0, 1.0)
	await his.dit([["plume", "Tu sais ce que j'aime, dans une histoire finie ? C'est qu'on peut continuer à se promener dedans."], ["plume", "Garance est rentrée à l'Atelier, au Jardin. Elle a dit qu'elle avait quelque chose pour toi."]])

const RONDE := ["miel", "lilas", "mimosa", "vermeil", "azur", "carmin", "ambre", "muscade", "cerise", "sienne", "safran", "bistre", "olive", "pistache", "cannelle", "indigo", "basile", "noisette", "prune"]

func _pres_de(x: Node3D, cote: float) -> void:            # de près, le ciel et les fusées derrière
	var p := x.global_position
	var f := x.global_basis.z.normalized()
	var d := x.global_basis.x.normalized() * cote
	his.vol(his.vue(p + f * 2.6 + d * 0.35 + Vector3.UP * 0.95, p + Vector3.UP * 1.1), his.vue(p + f * 2.1 + d * 0.15 + Vector3.UP * 0.9, p + Vector3.UP * 1.1), 6.0)

func _au_sol(p: Vector3) -> Vector3:
	var r: Dictionary = monde.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 6.0, 1))
	return r.position if not r.is_empty() else p

func _fusees(n: int) -> void:                             # elles partent toutes seules, tant qu'on est là
	var g := RandomNumberGenerator.new()
	g.seed = 11
	for i in n:
		if monde.nom != "bourg" or not his.scene: return
		Formes.fusee(monde.lieu, Vector3(g.randf_range(-30, 30), g.randf_range(20, 36), g.randf_range(-44, -14)), [Color("ff6a4a"), Color("ffd24a"), Color("5ab0ff"), Color("8ae06a"), Color("ff8ac0"), Color("b98af0")][i % 6])
		Jeu.son("fusee", g.randf_range(0.85, 1.15), 0.7)
		var gens: Array = get_tree().get_nodes_in_group("pantins").filter(func(x): return x is Objets.Pantin and not x.fige)      # et on saute de joie
		for k in 3: if not gens.is_empty(): gens[g.randi() % gens.size()]._joie = 1.7
		await his.attend(g.randf_range(0.4, 1.5))

# ---------------------------------------------------------------- 7. après
func chez_garance() -> void:                              # elle est rentrée à l'Atelier
	his._debut()
	Jeu.faire("garance_rentree")
	var g: Node3D = monde.trouve("garance")
	var p := g.global_position
	var f := g.global_basis.z
	var a := h.global_position
	var c0: float = h.cap
	his.vol(his.vue(p + f * 9.0 + Vector3(2, 5.0, 0), p + Vector3.UP * 1.5), his.vue(p + f * 5.0 + Vector3(0.5, 2.2, 0), p + Vector3.UP * 1.2), 5.0)
	await his.attend(2.2)
	await his.dit([["plume", "Elle est revenue ! Et elle a déjà de la peinture jusque dans les cheveux."]])
	h.placer(a, c0)
	his._fin()
	monde.cam.derriere()

func garance_chez_elle() -> void:
	if Pinceaux.a("stylo") and not Jeu.geste("eau"):
		await his.dit([["garance", "Tu as mis de la couleur partout, dis-moi. J'ai fait le tour. Partout, partout."], ["garance", "Avant, quand j'avais peur, je mettais du blanc. Ça cachait tout, et ça n'arrangeait rien."],
			["garance", "Alors, si un jour tu veux une feuille propre, prends plutôt ça : de l'eau. Elle n'enlève que tes coups de pinceau. Ce qui a retrouvé ses couleurs, elle n'y touche pas."]])
		await his.cadeau("eau")
		return
	if Pinceaux.a("stylo"):
		await his.dit([["garance", ["Je peins une pomme. Elle est carrée. J'en suis très contente.", "Tu as vu le tableau, à la Galerie ? Les gens cherchent ta tache. C'est devenu un jeu.",
			"Il paraît qu'il reste des éclats, des perles, des coins oubliés... Prends ton temps. Un bon peintre se promène beaucoup."][_tour(3)]]])
		return
	await his.dit([["garance", "Ocre ! Entre, entre. Attention, ça sèche."], ["garance", "J'ai longtemps dessiné à plat. Et puis je t'ai vu courir d'un tableau à l'autre, et je me suis dit : et si un trait pouvait tenir tout seul ?"],
		["garance", "Alors j'ai fabriqué ça. Avec, tu ne peins plus sur les choses. Tu peins des choses."]])
	Pinceaux.trouve("stylo")
	h.modele.habille()
	Jeu.son("cadeau")
	monde.ui.nouveau("Le dernier pinceau", "Le stylo en relief", "RT, en retombant ou en marchant dans le vide" if Jeu.manette else "clic droit ou K, en retombant ou en marchant dans le vide", "La peinture durcit en l'air : une planche sous tes pieds, puis une autre. Avec lui, on va partout.")
	await his.dit([["garance", "Maintenant, il n'y a plus un seul endroit où tu ne puisses pas aller. Même là où je n'ai rien dessiné."], ["plume", "Même les perles qu'on n'attrapait pas ? Ocre ! On y retourne !"]])

class TableauFini extends StaticBody3D:                   # à la Galerie, sur son chevalet, avec sa tache et sa signature
	var monde
	var o: Dictionary
	var toile: Node3D
	func _ready() -> void:
		collision_layer = 1
		var l: float = o.get("l", 3.9)
		var p := l * 0.75
		var c := CollisionShape3D.new()
		var k := BoxShape3D.new()
		k.size = Vector3(l + 0.4, p + 1.2, 0.5)
		c.shape = k
		c.position = Vector3(0, (p + 1.2) / 2, -0.12)
		add_child(c)
		var bois := Formes.matiere(Color("9a6238"))
		var or_ := Formes.matiere(Color("e0b04a"))
		for m in [bois, or_]: m.set_shader_parameter("vivant", 1.0)
		toile = Formes.noeud(self, Vector3(0, 0.86 + p / 2, 0))
		toile.rotation.x = -0.07
		for q in [[Vector3(0, p / 2 + 0.10, 0), Vector3(l + 0.40, 0.20, 0.16)], [Vector3(0, -p / 2 - 0.10, 0), Vector3(l + 0.40, 0.20, 0.16)], [Vector3(-l / 2 - 0.10, 0, 0), Vector3(0.20, p, 0.16)], [Vector3(l / 2 + 0.10, 0, 0), Vector3(0.20, p, 0.16)]]:
			Formes.pose(toile, Formes.boite(q[1]), or_, q[0])
		Formes.pose(toile, Formes.boite(Vector3(l, p, 0.05)), bois, Vector3(0, 0, -0.04))
		var q := QuadMesh.new()
		q.size = Vector2(l, p)
		var m := GrandeToile.matiere()
		m.set_shader_parameter("taille", Vector2(44, 33))
		Formes.pose(toile, q, m, Vector3(0, 0, 0.03)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		GrandeToile.remets(toile, m, l, p, true)
		var s := toile.get_node_or_null("signature")
		if s: s.position.z = 0.05
		Formes.pose(self, Formes.boite(Vector3(l * 0.94, 0.12, 0.40)), bois, Vector3(0, 0.62, 0.05))
		for x in [-1, 1]: Formes.pose(self, Formes.boite(Vector3(0.14, p + 1.5, 0.12)), bois, Vector3(x * l * 0.36, (p + 1.4) / 2, -0.20)).rotation = Vector3(-0.07, 0, x * 0.05)
		Formes.pose(self, Formes.boite(Vector3(0.14, p + 1.0, 0.12)), bois, Vector3(0, (p + 0.7) / 2, -0.85)).rotation.x = 0.34
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := global_transform.affine_inverse() * h.global_position
		if d.z < 0.3 or d.z > 3.4 or absf(d.x) > 2.2 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "regarder")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.finale.regarde(self)

func regarde(x: TableauFini) -> void:
	his._debut()
	var p := x.toile.global_position
	var f := x.global_basis.z
	var d := x.global_basis.x
	his.vol(his.vue(p + f * 3.9 + Vector3.UP * 0.2, p), his.vue(p + f * 3.1 + Vector3.UP * 0.1 + d * 0.3, p + d * 0.2), 9.0)
	h.visible = false
	monde.plume.visible = false
	await his.attend(2.0)
	await his.dit([[["plume", "Le monde entier, d'un seul coup d'oeil. Elle avait raison : c'est le plus beau de tous."], ["plume", "Et le plus de travers."]],
		[["plume", "Le jour d'un côté, la nuit de l'autre. Elle n'a pas voulu choisir."]],
		[["plume", "Tu nous vois, tous les deux ? Moi, je vole en haut, à gauche. Je suis très ressemblant."]],
		[["plume", "La tache est toujours là. Hier, un petit pantin a dit que c'était un dragon qui dort."]]][_tour(4)])
	h.visible = true
	monde.plume.visible = true
	his._fin()
	monde.cam.derriere()

# ---------------------------------------------------------------- les objets
class Flamme extends Node3D:                              # en haut du clocher : on allume la vieille lanterne à la grande
	var monde
	var o: Dictionary
	func _physics_process(_dt: float) -> void:
		if Jeu.fait("lanterne") or not Jeu.fait("lanterne_vide") or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var d: Vector3 = h.global_position - global_position
		if Vector2(d.x, d.z).length() > 3.2 or absf(d.y) > 2.5: return
		monde.ui.invite(self, "prendre une flamme")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.finale.la_flamme(self)

class Dernier extends Node3D:                             # le dernier tableau, sur son grand chevalet, au Jardin
	const L := 6.4
	const H := 4.8
	const BAS := 1.0
	var monde
	var o: Dictionary
	var mat: ShaderMaterial
	var _entre := false
	func _ready() -> void:
		add_to_group("dernier")
		name = "dernier"
		var bois := Formes.matiere(Color("9a6a42")); var clair := Formes.matiere(Color("c08a58"))
		for m in [bois, clair]: m.set_shader_parameter("vivant", 1.0)
		var haut := BAS + H + 1.1
		for s in [-1.0, 1.0]:
			var n := Formes.noeud(self, Vector3(s * 1.9, 0, -0.35))
			n.rotation = Vector3(-0.07, 0, -s * 0.10)
			Formes.pose(n, Formes.boite(Vector3(0.26, haut + 0.6, 0.20)), bois, Vector3(0, haut / 2 - 0.2, 0))
		var a := Formes.noeud(self, Vector3(0, haut - 0.4, -0.5))
		a.rotation.x = 0.30
		Formes.pose(a, Formes.boite(Vector3(0.24, haut + 0.4, 0.20)), bois, Vector3(0, -haut / 2, 0))
		Formes.pose(self, Formes.boite(Vector3(L + 0.6, 0.24, 0.62)), clair, Vector3(0, BAS - 0.14, 0.02))
		Formes.pose(self, Formes.boite(Vector3(1.0, 0.3, 0.4)), clair, Vector3(0, BAS + H + 0.12, 0.0))
		Formes.pose(self, Formes.boite(Vector3(L - 0.1, H - 0.1, 0.14)), Formes.matiere(Color("e6d8b8")), Vector3(0, BAS + H / 2, -0.10))
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/dernier.gdshader")
		mat.set_shader_parameter("dedans", load("res://assets/textures/toile_dernier.webp"))
		var q := QuadMesh.new()
		q.size = Vector2(L, H)
		Formes.pose(self, q, mat, Vector3(0, BAS + H / 2, 0.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var bo := BoxShape3D.new()
		bo.size = Vector3(L, BAS + H, 0.3)
		f.shape = bo
		f.position = Vector3(0, (BAS + H) / 2, -0.22)
		b.add_child(f)
		add_child(b)
		if Jeu.fait("toile_ouverte"): coin(true); mat.set_shader_parameter("ouvert", 1.0)
		if Jeu.fait("toile_ouverte") and not Jeu.fait("chapitre6"): for k in ["rouge", "vert", "bleu"]: rayon(k, true)
	func coin(oui: bool) -> void: mat.set_shader_parameter("coin", 1.0 if oui else 0.0)
	func ouvre() -> void:
		coin(true)
		create_tween().tween_method(func(k): mat.set_shader_parameter("ouvert", k), 0.0, 1.0, 0.05 if Jeu.vite else 2.4).set_trans(Tween.TRANS_SINE)
	func rayon(k: String, vite := false) -> void:         # un rayon qui descend du ciel jusque sur la toile
		var x := Eclairage.faisceau(self, Eclairage.TEINTES[Eclairage.VERRES[k]], 120.0, 1.1, 5.0)
		var i: int = ["rouge", "vert", "bleu"].find(k)
		x.position = Vector3(0, BAS + H * 0.55, 0.1)
		x.rotation = Vector3(0.62, 0, [0.75, 0.0, -0.75][i])
		if vite: return
		x.scale = Vector3(0.01, 1, 0.01)
		create_tween().tween_property(x, "scale", Vector3.ONE, 0.05 if Jeu.vite else 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		if _entre or monde.occupe or monde.histoire.scene or not h.controle: return
		var d := to_local(h.global_position)
		if absf(d.x) > L / 2 + 0.3 or d.z < -0.6 or d.z > 4.0 or d.y > BAS + H: return
		if not Jeu.fait("toile_ouverte"):
			if d.y > 1.5: return
			monde.ui.invite(self, "regarder")
			if h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.finale.revoir_le_dernier()
			return
		if d.z < 0.75 and d.y > 0.25:                     # on saute dedans
			_entre = true
			h.visible = false
			monde.aller("dernier")
