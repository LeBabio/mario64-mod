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
	await his.dit([["plume", "Oh. Oh ! On est... dans le ciel. Dans un ciel PEINT. Regarde, on voit les coups de pinceau !"], ["plume", "Garance a dû le faire une nuit où elle ne dormait pas."]])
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
			await his.dit([["plume", "Un moulin ! On a relié des points, et ça a fait un MOULIN !"], ["plume", "Et il souffle ! Tu sens ? Son vent monte jusqu'à la rivière, là-haut. Il n'y a qu'à sauter dedans."]])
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
	await his.dit([["plume", "Autre chose de tout petit... C'est MOI ?! On est de la MÊME FEUILLE ?"]])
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
