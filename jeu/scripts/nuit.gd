class_name Nuit
# La Nuit étoilée, côté histoire : l'arrivée, les constellations qui se plient, Mouchette, la lune. Les objets : objets_nuit.gd ; le plan : docs/nuit.md

static func e(i: int) -> bool: return Jeu.a("eclats", "nuit", i)
static func c(i: int) -> bool: return Jeu.fait("nuit_c%d" % i)
static func lune(monde) -> Vector3: var l: Array = monde.infos["chemins"]["lune"]; return Vector3(l[0], l[1], l[2])

static func arrivee(monde) -> void:
	var his: Histoire = monde.histoire
	his._debut()
	Jeu.faire("nuit_vue")
	monde.plume.saute_a(Vector3(2.2, 3.4, -1.4))
	his.vol(his.vue(Vector3(-24, 13, 26), Vector3(-2, 26, -52)), his.vue(Vector3(-9, 7, 15), Vector3(1, 21, -40)), 7.0)
	await his.attend(1.6)
	await his.dit([["plume", "Oh. Oh ! On est... dans le ciel. Dans un ciel PEINT. Regarde, on voit les coups de pinceau !", "emerveille"], ["plume", "Garance a dû le faire une nuit où elle ne dormait pas."]])
	var f = ObjetsN.figure(monde, 0)
	if f: his.vol(his.vue(f.ou(8.0, 9.0, 27.0), f.ou(9.0, 8.5)), his.vue(f.ou(10.5, 8.5, 21.0), f.ou(10.5, 8.0)), 6.0)
	await his.attend(1.2)
	await his.dit([["plume", "Et là, regarde : des étoiles, avec des pointillés entre elles. On dirait un jeu, dans un journal. On relie les points !"], ["plume", "Relier des étoiles... Avec un compas ! Tu sautes, tu en attrapes une, et tu passes à l'autre. Sans te poser, sinon le trait s'arrête."]])
	his._fin()
	monde.cam.derriere()
	Jeu.message.emit("En l'air, « %s » : planter le compas dans une étoile. « %s » : s'élancer" % [Jeu.touche("coup"), Jeu.touche("saut")], 5.0)

# où chaque constellation nous dépose
static func depose(monde, n: int) -> Vector3:
	match n:
		0: return ObjetsN.ile(monde, 2) + Vector3(-1.4, 0.05, 1.7)
		1: return ObjetsN.ile(monde, 3) + Vector3(1.4, 0.05, 0.6)
		2: return ObjetsN.ile(monde, 5) + Vector3(-1.6, 0.05, 1.8)
		3: return ObjetsN.ile(monde, 6) + Vector3(0.9, 0.05, -3.4)
	return lune(monde) + Vector3(2.4, -5.0, 0)

# tous les traits y sont : elle devient toute d'or, elle se plie, et elle prend vie
static func reliee(monde, f) -> void:
	var his: Histoire = monde.histoire
	var h: Heros = monde.heros
	while his.scene: await monde.get_tree().process_frame
	his._debut()
	h.figer()
	h.invincible = 3.0
	var cad: Array = f.o["cadre"]
	var m: float = (float(cad[0]) + float(cad[1])) / 2.0
	var loin := maxf((float(cad[1]) - float(cad[0])) / 1.75, 21.0)
	var haut := float(f.o["haut"]) + 1.5
	monde.cam.face = null
	his.vol(monde.cam.global_transform, his.vue(f.ou(m, haut + 1.0, loin), f.ou(m, haut)), 1.5)
	# les étoiles le reposent tout doucement
	var de := h.global_position
	var a: Vector3 = depose(monde, f.n)
	var tw: Tween = monde.create_tween()
	tw.tween_method(func(k: float):
		h.global_position = de.lerp(a, k) + Vector3.UP * 3.0 * sin(PI * k)
		h.vy = 0.0; h.velocity = Vector3.ZERO
		if fmod(k, 0.05) < 0.012: Formes.particules(monde.lieu, h.global_position + Vector3.UP * 0.8, Color("ffd98a"), 3, 2.0, 0.08, 0.6), 0.0, 1.0, 0.1 if Jeu.vite else 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	h.global_position = a
	h.reset_physics_interpolation()
	await his.attend(0.3)
	h.modele.geste = "surpris"
	await f.plie()
	h.modele.geste = ""
	Jeu.faire("nuit_c%d" % f.n)
	Reveils.reveille(monde, "nuit_c%d" % f.n)
	await _apres(monde, f, a)
	h.liberer()
	his._fin()
	h.cap = atan2(f.nor.x, f.nor.z)
	monde.cam.derriere()
	Jeu.sauver()

static func _apres(monde, f, a: Vector3) -> void:
	var his: Histoire = monde.histoire
	match f.n:
		0:
			his.vol(his.vue(a + Vector3(4.2, 3.0, 8.5), a + Vector3(0.8, 2.4, -3)), his.vue(a + Vector3(2.8, 2.4, 7.4), a + Vector3(1.0, 2.8, -3)), 6.0)
			await his.attend(0.6)
			await his.dit([["plume", "Un moulin ! On a relié des points, et ça a fait un MOULIN !", "emerveille"], ["plume", "Et il souffle ! Tu sens ? Son vent monte jusqu'à la rivière, là-haut. Il n'y a qu'à sauter dedans."]])
		1:
			var b = monde.lieu.get_children().filter(func(x): return x is ObjetsN.Bateau)
			var p: Vector3 = b[0].global_position if b.size() else a
			his.vol(his.vue(p + Vector3(-7.0, 4.4, 7.5), p + Vector3.UP), his.vue(p + Vector3(-5.6, 3.4, 6.0), p + Vector3.UP), 6.0)
			await his.attend(0.6)
			await his.dit([["plume", "Un bateau de papier ! Un vrai, comme quand il pleut et que le caniveau devient un fleuve."], ["plume", "Tu crois qu'il flotte sur des étoiles ? ...Il flotte sur des étoiles !"]])
		2:
			his.vol(his.vue(f.ou(17, 9.0, 24), f.ou(18, 2.5)), his.vue(f.ou(23, 7.5, 18), f.ou(24, 3.5)), 6.0)
			await his.attend(0.8)
			await his.dit([["plume", "Il s'étire ! Il pose ses pattes d'une île à l'autre, et... il se rendort. Les chats, vraiment."], ["plume", "Marche doucement sur son dos. Je crois qu'il aime ça."]])
		3: await _remige(monde, a)
		4: await _petit(monde, a)

# la grande sœur de Plume : elle lui montre comment on attend le vent
static func _remige(monde, a: Vector3) -> void:
	var his: Histoire = monde.histoire
	var l: Array = monde.lieu.get_children().filter(func(x): return x is ObjetsN.Oiseau)
	if l.is_empty(): return
	var r = l[0]
	var p: Vector3 = r.global_position
	var tete := p + Vector3.UP * 1.9
	var ici := a.lerp(p, 0.42) + Vector3.UP * 1.7
	monde.plume.but = ici
	var cote := (p - a).cross(Vector3.UP).normalized()
	his.plan(a.lerp(p, 0.5) - cote * 6.4 + Vector3.UP * 2.4, a.lerp(p, 0.62) + Vector3.UP * 1.6)
	Jeu.son("grande_aile")
	await his.attend(1.4)
	await his.dit([["plume", "..."], ["plume", "Ocre. Elle est pliée comme moi. Les mêmes plis. EXACTEMENT les mêmes plis."], ["remige", "Tiens. Un petit coin de papier qui parle trop."], ["plume", "Tu me CONNAIS ?"],
		["remige", "Garance m'a pliée la première. J'étais trop grande pour la maison, alors elle m'a accrochée dehors. Avec ce qui restait de la feuille, elle a fait autre chose. De tout petit."]])
	his.plan(ici + (tete - ici).normalized() * 1.9 - cote * 0.6 + Vector3.UP * 0.2, ici)
	await his.dit([["plume", "Autre chose de tout petit... C'est MOI ?! On est de la MÊME FEUILLE ?", "surpris"]])
	his.plan(a.lerp(p, 0.5) + cote * 5.6 + Vector3.UP * 2.2, a.lerp(p, 0.6) + Vector3.UP * 1.5)
	await his.dit([["remige", "Montre-moi comme tu voles. ...Mmh. Tu bats trop. Tu as peur de tomber."], ["plume", "Évidemment que j'ai peur de tomber !"], ["remige", "Ouvre les ailes, et attends. Le vent vient toujours. C'est lui qui fait le travail."]])
	monde.plume.but = null
	if not Jeu.fait("don_ailes"): await his.cadeau("ailes")
	await his.dit([["remige", "Monte sur mon dos, quand tu voudras. Je vais à la lune."]])

# Celle qui n'a pas de nom (on la laisse au joueur : personne n'explique qui elle est)
static func _petit(monde, a: Vector3) -> void:
	var his: Histoire = monde.histoire
	var l: Array = monde.lieu.get_children().filter(func(x): return x is ObjetsN.Petit)
	if l.is_empty(): return
	var p: Vector3 = l[0].global_position
	his.vol(his.vue(p + Vector3(3.0, 2.2, 5.4), p + Vector3(1.6, 0.9, 0)), his.vue(p + Vector3(2.4, 1.7, 4.0), p + Vector3(1.6, 0.9, 0)), 7.0)
	await his.attend(1.6)
	await his.dit([["plume", "Un tout petit bonhomme. Avec un béret. Et un pinceau."], ["plume", "...Ocre ? C'est drôle, il te ressemble."], ["plume", "Il y a quelque chose d'écrit derrière la lune, au crayon : « Le tout premier. Je l'accroche ici pour ne pas le perdre. »"], ["plume", "Le premier quoi ? Elle n'a pas fini sa phrase."]])
	if Jeu.fait("mouchette_part"): return
	his.plan(p + Vector3(1.0, 1.5, 4.6), p + Vector3(3.6, 0.6, -0.4))
	await his.dit([["mouchette", "...Elle ne pique pas les yeux, celle-là."], ["plume", "Mouchette ? Tu ne l'éteins pas ?"], ["mouchette", "Je suis fatiguée. Tellement fatiguée. Garance m'a dessinée pour souffler les lampes, un soir où elle voulait dormir. Et après elle a peint tout ÇA."],
		["mouchette", "J'en éteins une, il y en a dix mille. Je n'ai jamais dormi. Pas une fois. Je ne sais même pas comment on fait."]])
	var k: int = await monde.ui.choix("plume", "Il faudrait un endroit pour elle... Tu as une idée ?", ["L'observatoire : une seule étoile au plafond", "Chez Cobalt, qui a peur du noir"])
	await his.dit([["plume", ["Mais oui ! Chez Cobalt, on n'en laissera qu'une d'allumée. Ni trop, ni trop peu.", "Lui, il a peur quand c'est éteint. Toi, quand c'est allumé. Il doit bien y avoir un milieu !"][k]], ["mouchette", "Une seule ? Une toute petite ?"], ["plume", "La plus petite de toutes."], ["mouchette", "...Je prends mon manche et j'arrive."]])
	Jeu.partie["choix"]["mouchette"] = k
	Jeu.faire("mouchette_part")
	for x in monde.get_tree().get_nodes_in_group("mouchette"): x.s_en_va()
	await his.attend(1.2)

# en route
static func sur_la_riviere(monde, k: float) -> void:
	if k > 0.30 and not Jeu.fait("nuit_riviere"):
		Jeu.faire("nuit_riviere")
		Jeu.message.emit("Plume : « Je trempe une aile... C'est tiède ! Et ça chatouille ! »", 4.0)

static func sur_la_lune(monde) -> void:
	if Jeu.fait("nuit_lune_vue"): return
	Jeu.faire("nuit_lune_vue")
	Jeu.faire("nuit_lune")
	var his: Histoire = monde.histoire
	var l := lune(monde)
	his._debut()
	his.vol(his.vue(l + Vector3(3, -1.5, 15), l + Vector3(0, -3, 0)), his.vue(l + Vector3(-2.0, -3.4, 9), l + Vector3(-3.6, -4.4, 0)), 5.0)
	await his.attend(1.6)
	await his.dit([["mouchette", "Hnnnn... HNNNNN ! Pffff."], ["plume", "Elle essaie d'éteindre la lune. Avec son petit chapeau."], ["mouchette", "Elle est trop grosse. Elle a toujours été trop grosse. Je fais juste un tour, tous les soirs, pour vérifier."],
		["mouchette", "Ah, c'est encore vous ! Les rallumeurs. Allez-y, je ne vous arrête plus. Il en reste une à relier, juste au-dessus. Sept étoiles, d'un seul trait. Personne ne l'a jamais finie."]])
	his._fin()
	monde.cam.derriere()
	Reveils.reveille(monde, "nuit_lune")

# un coup de compas, et Mouchette perd sa place
static func mouchette(_monde, n: int) -> void:
	Jeu.message.emit(["Mouchette : « Hé ! Je venais de l'éteindre, celle-là ! »", "Mouchette : « Encore toi ! Mais tu les rallumes TOUTES ! »", "Mouchette : « Oh non. Pas celle-ci. J'étais presque endormie... »", "Mouchette : « ...Je suis trop fatiguée pour crier. »"][mini(n, 3)], 3.5)

# ---------------------------------------------------------------- les conseils de Plume
static func conseil(monde) -> String:
	if not c(0): return "Le Moulin d'abord : cinq étoiles, juste au bord de l'île. Saute, plante le compas, balance-toi, et passe à la suivante sans te poser !" if monde.heros.global_position.distance_to(ObjetsN.ile(monde, 1)) < 9.0 else "Le petit bout d'île, là, au nord-est ! C'est de là qu'on attrape la première étoile."
	if not c(1): return "Le Bateau : ses étoiles filent quand on s'y accroche. Laisse-toi porter jusqu'au bout, et saute sur la suivante avant qu'elle reparte."
	if not c(2): return "Le Chat cligne des étoiles. Mais tant que tu en tiens une, elle ne s'éteint pas ! Attends que la suivante se rallume, et saute."
	if not c(3): return "L'Oiseau est immense. Entre deux étoiles, garde le saut appuyé : je me déplie, et on plane !"
	if not c(4): return "Celle qui n'a pas de nom : sept étoiles, d'une seule traite, au-dessus de la lune. Suis les pointillés dans l'ordre, et prends de l'élan." if Jeu.fait("nuit_lune_vue") else "Rémige va à la lune ! Grimpe sur son dos, elle attend près de son nid."
	var l := []
	for i in 5: if not e(i): l.append("Il reste un éclat : celui %s. Il t'attend là où la constellation nous a posés." % ["du Moulin", "du Bateau", "du Chat", "de l'Oiseau", "de la lune"][i])
	if l.is_empty(): return "Tout le ciel est relié. On devrait rester un peu, non ? Juste pour regarder."
	return l[monde.histoire.suite("plume_nuit", l.size())]

# ================================================================ le compas de Carmin et Vermeil (à la Fête, après leur nuit)
static func compas(his) -> bool:
	if Jeu.fait("don_compas"): return false
	await his.dit([["carmin", "Attends, Ocre. Ne pars pas comme ça. Vermeil ! Tu l'as encore, ta moitié ?"], ["vermeil", "Dans ma poche. Depuis toujours. Et toi ?"], ["carmin", "Sous mon enclume. Je tapais à côté. Exprès."], ["plume", "Vos moitiés de QUOI ?"],
		["carmin", "Le grand compas de Garance. Un jour, on s'est disputés pour savoir qui le rangerait. On a tiré chacun de son côté."], ["vermeil", "Et ça a fait clac. Elle a gardé la pointe, et moi la mine."]])
	Jeu.son("pilon", 1.3)
	Formes.particules(his.monde.lieu, his.h.global_position + his.h.avant() * 1.6 + Vector3.UP * 1.2, Color("ffb45a"), 26, 6.0)
	await his.attend(0.5)
	await his.dit([["carmin", "Voilà. Un coup de marteau. Un petit. Il est comme neuf."], ["vermeil", "Un compas, c'est deux jambes qui s'écartent pour mieux revenir."], ["carmin", "...C'est beau, ça. Tu l'as préparé ?"], ["vermeil", "Depuis douze ans."]])
	await his.cadeau("compas")
	if Jeu.fait("cobalt_vu"): await his.dit([["plume", "Des anneaux de cuivre... Les étoiles de Cobalt ! Il a dit qu'elles s'y étaient accrochées !"]])
	Jeu.sauver()
	return true

# ================================================================ Cobalt, astronome de jour (l'observatoire de la Vallée)
const OU := {"mine": "celle qui est tombée vers la mine, dans la montagne", "fete": "celle de la fête, au-dessus des nuages", "grandpays": "celle du Grand Pays, au-dessus de la mer"}
static func tombee(monde, l: String) -> void:            # au bout des anneaux : on vient d'en attraper une
	Jeu.faire("tombee_" + l)
	Jeu.son("petite_etoile")
	Formes.particules(monde.lieu, monde.heros.global_position + Vector3.UP * 1.4, Color("ffe9a8"), 40, 6.0, 0.12, 0.9)
	monde.heros.remplir()
	var n := Observatoire.trouvees()
	monde.ui.lieu("Une étoile tombée !", "%d sur 3" % n)
	Jeu.message.emit("Plume : « Elle est toute tiède ! %s »" % (["On la rapporte à Cobalt ?", "Et de deux ! Il doit déjà regarder son plafond.", "C'était la dernière ! Vite, à l'observatoire !"][n - 1] if Jeu.fait("cobalt_vu") else "Elle a dû tomber de quelque part. Il y a un observatoire, dans la Vallée. On demande ?"), 5.0)
	Jeu.sauver()

static func cobalt(his) -> bool:
	if not Jeu.fait("cobalt_vu"): await _cobalt_vu(his)
	var a_pendre := Observatoire.LIEUX.filter(func(l): return Jeu.fait("tombee_" + l) and not Jeu.fait("pendue_" + l))
	if a_pendre.size():
		for l in a_pendre: await _pend(his, l)
		return true
	if not Jeu.fait("nuit_ouverte"):
		var reste := Observatoire.LIEUX.filter(func(l): return not Jeu.fait("tombee_" + l))
		if not Jeu.fait("don_compas"): await his.dit([["cobalt", ["Des anneaux de cuivre, oui. Tout en hauteur. Il faudrait quelque chose qui s'accroche, et qui tourne autour. Un bras ? Non. C'est trop court, un bras.", "J'ai demandé à un nuage. Il est passé juste à côté. Ils ne font jamais attention."][his.suite("cobalt", 2)]]])
		else: await his.dit([["cobalt", "Ce grand compas ! Avec ça, on dirait une grue. Une petite grue avec un béret."], ["cobalt", "Je pense à %s. La nuit, je l'entends presque. ...Enfin, j'imagine. Je mets un oreiller sur ma tête." % OU[reste[his.suite("cobalt_ou", reste.size())]]]])
		return true
	if not Jeu.fait("cobalt_fini") and range(5).all(func(i): return c(i)) and Jeu.fait("mouchette_part"): await _cobalt_fini(his); return true
	if Jeu.fait("cobalt_fini"):
		await his.dit([["cobalt", ["Chut... Elle dort. J'ai appris à compter les nuages sans bouger les lèvres.", "Cette nuit, j'ai ouvert un œil. Il faisait bleu. Je l'ai refermé.", "Un nuage de nuit, ça existe ! J'en ai vu un. Il marchait sur la pointe des pieds.", "Elle ronfle un tout petit peu. Ça fait comme une cuillère dans un verre."][his.suite("cobalt_fin", 4)]]])
		return true
	var n := ObjetsN.reliees()
	if not Jeu.fait("nuit_vue"): await his.dit([["cobalt", "Sautez dedans, comme dans les autres. Je reste devant. Si quelqu'un sort, je dirai que vous êtes en rendez-vous."]])
	elif n < 5: await his.dit([["cobalt", "J'ai mis l'œil au télescope. Pour voir. Il y a un moulin, là-haut ? J'ai cru que c'était une tache." if n == 1 else "Rien n'a changé, là-haut. Vous m'aviez dit qu'on reliait les points ? Je les vois, moi, les points. Entre mes doigts." if n == 0 else "Il y en a %d, de reliées ! Je les ai dessinées. J'ai dépassé un peu : ma main tremblait. Mais moins qu'hier." % n]])
	else: await his.dit([["cobalt", "Tout le ciel est relié. Et moi qui croyais que c'était du noir, avec des trous dedans."]])
	return true

static func _cobalt_vu(his) -> void:
	his._debut()
	var p: Node3D = his.monde.trouve("cobalt")
	var q := p.global_position if p else Vector3(1.7, 0, 0.7)
	his.vol(his.vue(q + Vector3(-1.4, 2.0, 4.6), q + Vector3(-0.2, 1.3, 0)), his.vue(q + Vector3(-1.0, 1.7, 3.5), q + Vector3(-0.1, 1.2, 0)), 5.0)
	await his.dit([["cobalt", "Chut ! ...Quatre mille treize. Quatre mille quatorze. Voilà. Bonjour ! Je comptais les nuages.", "surpris"], ["plume", "Vous êtes astronome, et vous comptez les NUAGES ?"], ["cobalt", "Astronome DE JOUR. C'est un vrai métier. J'avais une plaque, mais il a plu dessus."],
		["plume", "Et la nuit ?"], ["cobalt", "La nuit, je ferme tout, j'allume mes neuf lampes, et j'attends que ça passe."], ["cobalt", "...J'ai peur du noir. Voilà. C'est dit. Un astronome. Vous pouvez rire."],
		["plume", "Personne ne rit. J'en connais un, c'est le bruit. Je ne dirai pas qui." if Jeu.fait("bouquet_secret") else "Personne ne rit. Moi, c'est les ciseaux."]])
	var t: Node3D = Observatoire.objet(his.monde, Observatoire.Tourne)
	if t: his.vol(his.vue(t.to_global(Vector3(0.9, 1.9, 4.2)), t.to_global(Vector3(0, 1.4, 0))), his.vue(t.to_global(Vector3(0.4, 1.7, 3.1)), t.to_global(Vector3(0, 1.4, 0))), 6.0)
	var k: int = await his.monde.ui.choix("cobalt", "Vous regardez quoi, là ? Pas le tableau, j'espère.", ["Pourquoi est-il tourné ?", "Qu'est-ce qu'il y a dessus ?"])
	await his.dit([["cobalt", ["Il me regardait. Tout noir, tout grand. Je l'ai mis au coin.", "La nuit. Peinte en GRAND. « Pour que vous vous habituiez », m'a dit Garance. Quelle idée !"][k]], ["cobalt", "Et la nuit où tout est devenu blanc, trois étoiles en sont tombées. Par derrière ! Elles ont filé par la fente du toit. J'ai tout vu. Entre mes doigts."]])
	his.plan(q + Vector3(-1.0, 1.7, 3.5), q + Vector3(-0.1, 1.2, 0))
	await his.dit([["cobalt", "Une vers la mine, dans la montagne. Une vers la fête, au-dessus des nuages. Une dans le Grand Pays, au-dessus de la mer."], ["cobalt", "Elles se sont accrochées en route, à des anneaux de cuivre. Très haut. Toutes seules. Les pauvres."], ["plume", "On va vous les ramener !"],
		["cobalt", "Vous feriez ça ? ...Si je les avais là, à mon plafond, je crois que je pourrais éteindre."], ["cobalt", "Pas TOUT ! Trois lampes. Pour voir."]])
	Jeu.faire("cobalt_vu")
	Jeu.sauver()
	his._fin()
	his.monde.cam.derriere()

# une étoile de plus au plafond, trois lampes de moins
static func _pend(his, l: String) -> void:
	var monde = his.monde
	var h: Heros = monde.heros
	var pl: Node3D = Observatoire.objet(monde, Observatoire.Plafond)
	var n := Observatoire.pendues()
	var i: int = Observatoire.LIEUX.find(l)
	his._debut()
	await his.dit([["cobalt", ["Oh. OH ! Vous en avez une ! ...Elle est toute petite. De loin, on les croit méchantes.", "Encore une ! Attendez, je pousse un peu la première. Voilà. Il y a de la place.", "La troisième. ...Vous savez ce que ça veut dire. Après, il n'y a plus de lampe du tout."][n]]])
	var a := h.global_position + Vector3.UP * 2.0
	var b: Vector3 = pl.ou(i) if pl else a + Vector3.UP * 3.0
	his.vol(his.vue(Vector3(0.6, 1.9, 5.3), b - Vector3.UP * 0.9), his.vue(Vector3(0.3, 1.6, 4.9), b - Vector3.UP * 0.3), 4.0)
	h.modele.geste = "tient"
	var e := Observatoire.Poupee.new()
	e.taille = 0.46
	monde.lieu.add_child(e)
	e.global_position = a
	Jeu.son("petite_etoile")
	var t: Tween = monde.create_tween()
	t.tween_method(func(k: float):
		e.global_position = a.lerp(b, k) + Vector3.UP * 0.5 * sin(PI * k)
		e.rotation.y = TAU * 2.0 * k
		if fmod(k, 0.06) < 0.02: Formes.particules(monde.lieu, e.global_position, Color("ffe9a8"), 2, 1.5, 0.07, 0.7), 0.0, 1.0, 0.1 if Jeu.vite else 2.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	h.modele.geste = ""
	e.queue_free()
	if pl: pl.met(i)
	Formes.particules(monde.lieu, b, Color("ffe9a8"), 24, 3.0, 0.1, 0.8)
	Jeu.son("miroir", [1.0, 1.12, 1.26][n], 0.8)
	await his.attend(1.0)
	var p: Node3D = monde.trouve("cobalt")
	var q := p.global_position if p else Vector3(1.7, 0, 0.7)
	his.plan(q + Vector3(-1.2, 1.9, 4.2), q + Vector3(-0.3, 1.5, 0))
	if n == 0: await his.dit([["cobalt", "Bon. Une chose promise... Trois lampes. Un. Deux."]])
	elif n == 1: await his.dit([["cobalt", "Regardez comme elles se penchent ! Elles se racontent quelque chose. ...Trois de plus. Je ne les compte même pas."]])
	else:
		var k: int = await monde.ui.choix("cobalt", "Je n'ai pas dormi dans le noir depuis... Je n'ai jamais dormi dans le noir.", ["Je reste à côté de vous", "On compte ensemble ?"])
		await his.dit([["cobalt", "Là ? Tout près ? ...D'accord. Ne bougez pas."]] if k == 0 else [["cobalt", "Ensemble. Un... Deux..."], ["plume", "Trois !"]])
	Jeu.faire("pendue_" + l)
	Jeu.son("lampe_souffle")
	monde.jour_doux(2.4)
	await his.attend(2.6)
	if n == 0: await his.dit([["cobalt", "...Trois. Ah !"], ["cobalt", "Ah. Non, ça va. ÇA VA ! On y voit. Autrement, mais on y voit."], ["cobalt", "Il en reste deux, là-bas, toutes seules. Vous y pensez ? Moi, j'y pense."]])
	elif n == 1: await his.dit([["cobalt", "...Si. Je les ai comptées."], ["plume", "On les voit mieux, comme ça, vous trouvez pas ?"], ["cobalt", "C'est vrai. C'est vexant pour les lampes."]])
	else: await _bleu(his)
	his._fin()
	monde.cam.derriere()
	Jeu.sauver()

# plus une lampe : il ouvre les yeux, et il retourne le tableau
static func _bleu(his) -> void:
	var monde = his.monde
	var p: Node3D = monde.trouve("cobalt")
	var q := p.global_position if p else Vector3(1.7, 0, 0.7)
	his.vol(his.vue(q + Vector3(-0.9, 1.6, 3.4), q + Vector3(-0.1, 1.35, 0)), his.vue(q + Vector3(-0.5, 1.5, 2.5), q + Vector3(0, 1.35, 0)), 6.0)
	await his.dit([["cobalt", "..."], ["plume", "Monsieur Cobalt ? Vous pouvez ouvrir les yeux."], ["cobalt", "..."], ["cobalt", "C'est bleu."], ["cobalt", "On m'avait dit que c'était noir. Tout le monde le dit ! Mais c'est BLEU !"], ["cobalt", "Toute ma vie, j'ai eu peur d'une couleur. Et c'est la mienne."]])
	var t: Node3D = Observatoire.objet(monde, Observatoire.Tourne)
	Jeu.faire("nuit_ouverte")
	if t:
		if p: p.rotation.y = atan2(t.global_position.x - q.x, t.global_position.z - q.z)
		his.vol(his.vue(t.to_global(Vector3(2.4, 2.3, 5.2)), t.to_global(Vector3(0, 1.4, 0.4))), his.vue(t.to_global(Vector3(0.9, 1.7, 3.9)), t.to_global(Vector3(0, 1.45, 0))), 5.0)
		await his.dit([["cobalt", "Le tableau. Elle ne me regardait pas, alors. C'est moi qui n'osais pas."]])
		await t.retourne()
		Jeu.son("miroir", 0.8)
		await his.attend(1.4)
	await his.dit([["plume", "Oh ! C'est... On dirait que ça tourne !", "emerveille"], ["cobalt", "Il y a de la place, là-dedans. Allez-y, vous. Moi, je garde la porte, et je n'allume rien. ...J'essaie."]])
	Jeu.message.emit("La Nuit étoilée est ouverte. Saute dedans !", 4.0)

# le ciel est relié, et quelqu'un s'est installé dans le tiroir
static func _cobalt_fini(his) -> void:
	his._debut()
	var monde = his.monde
	var m: Node3D = Observatoire.objet(monde, Observatoire.Lit)
	var p: Node3D = monde.trouve("cobalt")
	var q := p.global_position if p else Vector3(1.7, 0, 0.7)
	his.plan(q + Vector3(-1.0, 1.7, 3.5), q + Vector3(-0.1, 1.2, 0))
	await his.dit([["cobalt", "Chut ! Elle dort."], ["plume", "Qui ça ?"]])
	if m:
		var o: Vector3 = m.ou_
		var vers := Vector3(-o.x, 0, -o.z).normalized()
		his.vol(his.vue(o + vers * 2.8 + Vector3.UP * 0.9, o + Vector3.UP * 0.35), his.vue(o + vers * 1.9 + Vector3.UP * 0.6, o + Vector3.UP * 0.35), 7.0)
	await his.attend(0.8)
	await his.dit([["cobalt", "La petite en laiton. Elle est sortie du tableau, un soir, sur la pointe des pieds. Elle a soufflé deux étoiles, elle a regardé la troisième, et elle a dit : « Celle-là, ça va. »"]])
	his.plan(q + Vector3(-1.0, 1.7, 3.5), q + Vector3(-0.1, 1.2, 0))
	await his.dit([["cobalt", "Elle, c'est la lumière qui lui pique les yeux. Moi, c'est le noir. On a gardé une étoile. Une seule. On a dormi TOUS LES DEUX."], ["cobalt", "Dix heures ! J'ai raté quatre cents nuages."], ["plume", "Vous êtes triste, pour les nuages ?"], ["cobalt", "Pas du tout. Tenez. Je gardais ça pour acheter une dixième lampe."]])
	Jeu.faire("cobalt_fini")
	Habitants.donner({"perles": 6}, monde)
	his._fin()
	monde.cam.derriere()

static func tableau(monde) -> void:                      # on voudrait bien regarder l'autre côté
	var his: Histoire = monde.histoire
	if not Jeu.fait("cobalt_vu"): await _cobalt_vu(his); return
	await his.dit([["cobalt", ["Non non non ! Celui-là, on ne le retourne pas. Pas avec neuf lampes. Il en faudrait douze.", "Pas encore. J'y pense, remarquez. J'y pense de loin.", "Presque. ...Presque ! Encore une étoile."][mini(2, Observatoire.pendues())]]])
static func telescope(monde) -> void:
	var l := ["On voit un nuage, de très près. Au crayon, sur le tube : « 4013. Mon préféré. »"] if not Jeu.fait("nuit_ouverte") else ["On voit la lune. Il y a quelqu'un d'assis dessus, avec un chapeau pointu. Quelqu'un qui bâille."] if not Jeu.fait("mouchette_part") else ["On voit la lune. Elle est toute seule, et elle a l'air de bien dormir, elle aussi."]
	await monde.histoire.dit(l.map(func(t): return ["plume", t]))
static func dodo(monde) -> void:
	await monde.histoire.dit([["mouchette", ["...zzz... trois mille douze... pffff... trois mille treize...", "...mmh... pas la grosse... elle est trop haute...", "...zzz... celle-là, ça va..."][monde.histoire.suite("dodo", 3)]]])

# le fil, dans la bouche de Plume quand on lui demande un conseil (une fois sur deux)
static func fil(monde) -> String:
	if Jeu.fait("nuit_ouverte"):
		if Jeu.fait("nuit_vue") or not monde.nom in ["vallee", "maison_observatoire"]: return "" if not (Jeu.fait("mouchette_part") and not Jeu.fait("cobalt_fini") and monde.nom == "vallee") else "J'aimerais bien savoir si Mouchette a trouvé l'observatoire. On passe voir ?"
		return "Le tableau de Cobalt est retourné ! Le ciel nous attend dedans."
	if Observatoire.trouvees() > Observatoire.pendues(): return "On a une étoile dans la poche, Ocre. Elle chauffe ! Cobalt l'attend, à l'observatoire de la Vallée."
	if not Jeu.fait("don_compas"):
		if monde.nom == "fete" and Jeu.fait("bouquet"): return "Carmin te fait de grands signes. Je crois qu'elle a oublié de te donner quelque chose."
		return "Il y a de la lumière dans l'observatoire. Beaucoup de lumière. En plein jour ! On frappe ?" if monde.nom == "vallee" and Jeu.pigment("bleu") and not Jeu.fait("cobalt_vu") else ""
	if monde.nom in Observatoire.LIEUX and not Jeu.fait("tombee_" + monde.nom):
		return {"mine": "Des anneaux de cuivre, au-dessus du gouffre ! Et tout au bout, ça brille.", "fete": "Des anneaux de cuivre, pendus à des ballons ! Et quelque chose d'or, au bout.", "grandpays": "Des anneaux de cuivre, tenus par des cerfs-volants ! Ils partent du plus grand crayon, droit vers le large."}[monde.nom]
	return ""
