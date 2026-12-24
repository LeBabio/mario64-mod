class_name Puits
# Le Puits, côté histoire : l'arrivée, le réveil d'Outremer, la bonde, ce qu'il raconte, et les conseils de Plume. Les objets : objets_puits.gd ; le plan : docs/puits.md

static func pol(a: float, r: float, y: float) -> Vector3: return Vector3(r * sin(deg_to_rad(a)), y, r * cos(deg_to_rad(a)))

# ---------------------------------------------------------------- le fil : la toile déchirée du vieux puits, la moitié de Miel, le ballon de Vermeil
# cadre_puits : on a vu la toile ; veut_ballon : Miel a dit son prix ; a_ballon : Vermeil l'a donné ; a_coin : l'échange est fait
static func cadre(monde, x) -> void:
	var his: Histoire = monde.histoire
	if Jeu.fait("a_coin"):
		his._debut()
		his.plan(x.to_global(Vector3(-1.5, 2.6, 3.9)), x.centre())
		await x.recolle()
		await his.attend(0.6)
		await his.dit([["plume", "Elle tient ! Regarde-moi ça... Un puits. Dans un puits."], ["plume", "Et ce gros machin bleu, tu crois que c'est un poisson ? Il est DEBOUT !"]])
		Jeu.message.emit("Un tableau caché : Le Puits", 4.0)
		his._fin()
		monde.cam.derriere()
		return
	if Jeu.fait("cadre_puits"): await his.dit([["plume", "Il lui manque toujours sa moitié." + (" Un ballon, a dit Miel. Et les ballons, ça s'achète à la Fête !" if Jeu.fait("veut_ballon") else " Quelqu'un l'a remontée, dans le seau peut-être. Quelqu'un de petit, qui fouille partout.")]]); return
	await his.dit([["plume", "Un tableau ! Au fond du puits ! Qui accroche ses tableaux au fond d'un puits ?", "surpris"], ["plume", "Oh. Il en manque la moitié. On voit un oeil, une nageoire... et puis plus rien."],
		["plume", "On ne peut pas entrer dans la moitié d'un tableau. L'autre moitié doit être quelque part au bourg. Chez quelqu'un qui ramasse tout ce qui brille..."]])
	Jeu.faire("cadre_puits")

# Miel a l'autre moitié ; il veut un ballon. Vrai : c'est lui qui a parlé de ça
static func miel(monde) -> bool:
	if not Jeu.fait("cadre_puits") or Jeu.fait("a_coin"): return false
	var his: Histoire = monde.histoire
	if Jeu.fait("a_ballon"):
		var bleu: bool = int(Jeu.partie["choix"].get("vermeil", 0)) == 1
		await his.dit([["miel", "UN BALLON ! " + ("Bleu ! Bleu comme quand on ouvre les yeux sous l'eau !" if bleu else "Rouge ! Rouge comme... comme un ballon rouge !")], ["miel", "Il tire vers le haut ! Il veut partir ! Je le tiens !"], ["miel", "Tiens, ton bout de poisson. Un marché, c'est un marché."]])
		Jeu.faire("a_coin")
		Jeu.son("cadeau")
		var p = monde.trouve("miel")
		if p: ObjetsU.ballon(p); p._joie = 1.9; Formes.particules(monde.lieu, p.global_position + Vector3.UP * 1.6, Color("4f9fe0" if bleu else "ec4a3c"), 22, 5.0)
		Jeu.message.emit("L'autre moitié du tableau ! Elle va au fond du vieux puits", 4.0)
	elif Jeu.fait("veut_ballon"): await his.dit([["miel", "Alors, mon ballon ? Vermeil en a plein, à la Fête. Un vrai, hein ! Un qui tire sur la main."]])
	else:
		await his.dit([["plume", "Dis, Miel... Tu n'aurais pas trouvé un bout de tableau ? Avec une moitié de poisson ?"], ["miel", "C'est à MOI ! Je l'ai pêché. Avec le seau du vieux puits. C'est mon plus gros poisson."],
			["miel", "...Bon. Je te l'échange. Contre un ballon. Un qui vole tout seul, comme à la Fête."]])
		Jeu.faire("veut_ballon")
	return true

static func vermeil(monde) -> bool:
	if not Jeu.fait("veut_ballon") or Jeu.fait("a_ballon"): return false
	var his: Histoire = monde.histoire
	if not Jeu.fait("defi_ballons"):
		if Jeu.fait("vermeil_ballon"): return false
		Jeu.faire("vermeil_ballon")
		await his.dit([["vermeil", "Un ballon pour Miel ? Un ballon, ça ne se vend pas, ça se gagne ! Crève-m'en dix, et je t'en donne un. C'est la logique foraine."]])
		return false                                  # (et il enchaîne sur son défi)
	var c: int = await monde.ui.choix("vermeil", "Un ballon, pour Miel ? Il me reste les deux derniers. Lequel je lui gonfle ?", ["Le rouge", "Le bleu"])
	Jeu.partie["choix"]["vermeil"] = c
	Jeu.faire("a_ballon")
	Jeu.son("cadeau", 1.2)
	await his.dit([["vermeil", ["Le rouge ! Le roi des ballons. ", "Le bleu ! On le perd de vue plus vite, mais on y pense plus longtemps. "][c] + "Ne le lâche pas en route. J'en ai déjà trois sur la lune."]])
	Jeu.message.emit("Un ballon %s, pour Miel" % ["rouge", "bleu"][c], 3.5)
	return true

# ce que Plume dit de tout ça, là où ça se passe ; "" : rien de neuf
static func fil(monde) -> String:
	if Jeu.fait("vu_puits"): return "Le tableau du vieux puits est entier ! On plonge dedans ?" if monde.nom == "bourg" and not Jeu.fait("puits") else ""
	if monde.nom == "bourg":
		if Jeu.fait("a_coin"): return "On a l'autre moitié du tableau ! Elle va au fond du vieux puits, au bord de la grande rue."
		if Jeu.fait("a_ballon"): return "Le ballon commence à me tirer les plumes. Vite, donnons-le à Miel !"
		if Jeu.fait("cadre_puits") and not Jeu.fait("veut_ballon"): return "Une moitié de tableau, avec une moitié de poisson dessus... Miel ramasse tout ce qui traîne, sur la place. On lui demande ?"
	if monde.nom == "fete" and Jeu.fait("veut_ballon") and not Jeu.fait("a_ballon"): return "Le ballon de Miel ! C'est Vermeil qui les gonfle, au stand du tir."
	return ""

static func arrivee(monde) -> void:
	var his: Histoire = monde.histoire
	his._debut()
	Jeu.faire("puits")
	monde.plume.saute_a(pol(236, 7.6, 27.9))
	his.vol(his.vue(pol(258, 8.5, 38.0), Vector3(2, 14, -2)), his.vue(pol(262, 9.0, 31.0), Vector3(3, 20, 0)), 7.0)
	await his.attend(1.4)
	await his.dit([["plume", "Mais... on est encore dans le puits ? En dix fois plus grand !"], ["plume", "Regarde les murs : des dessins à la craie. Une fille, un soleil, un bateau. Et une toise, avec « Garance, six ans »."]])
	his.vol(his.vue(pol(250, 5.0, 31.0), Vector3(0, 6, 0)), his.vue(pol(250, 4.0, 29.0), Vector3(0, 2, 0)), 5.0)
	await his.attend(0.5)
	await his.dit([["plume", "Et au fond... tu vois la grosse chose bleue ? On dirait qu'elle respire.", "curieux"], ["plume", "Il y a un coquillage, sur le quai. Un grand. Tu crois qu'on peut souffler dedans ?"]])
	his._fin()
	monde.cam.derriere()

# la première conque : l'eau bouge, et il ouvre les yeux
static func eveil(monde) -> void:
	var his: Histoire = monde.histoire
	var x = ObjetsU.outremer(monde)
	if x == null or his.scene: return
	his._debut()
	Jeu.faire("outremer")
	var n := ObjetsU.niveau(monde)
	x.scene_ = true
	x.rotation.y = deg_to_rad(240)
	x.corps.mine("ouvert", 0.0)
	await his.attend(0.8)
	var y0: float = x.position.y
	var y1: float = n.cible + x.FRANC - x.TETE
	var tw: Tween = monde.create_tween()
	tw.tween_property(x, "position:y", y1, 0.1 if Jeu.vite else 4.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var o := pol(249, 7.8, 0)                        # (entre les marches vertes et le quai : les deux bouchaient la vue)
	his.vol(his.vue(o + Vector3.UP * (maxf(y0 + 13.0, n.cible - 3.0) + 2.0), Vector3(0, y0 + 13.5, 0)), his.vue(pol(256, 10.4, n.cible + 3.4), Vector3(0, n.cible + 0.6, 0)), 4.6)
	Jeu.son("outremer_dort")
	await his.attend(4.6)
	x.corps.mine("ouvert", 1.0)
	Jeu.son("outremer")
	monde.cam.secoue(0.25)
	x._vy = 0.0
	x.scene_ = false
	await his.attend(0.8)
	await his.dit([["outremer", "...Mmmh ? C'est déjà l'heure ?"], ["plume", "Il parle ! Le poisson parle ! Il est ÉNORME et il parle !", "surpris"], ["outremer", "Bonjour, l'oiseau. Bonjour, petit. Moi, c'est Outremer. Garance m'a dessiné quand elle avait six ans."],
		["outremer", "Elle ne savait pas encore mesurer. Alors j'ai fini plus long que le puits n'est large. Couché, je ne rentre pas. Je tiens debout."], ["plume", "Tout le temps ?"],
		["outremer", "Tout le temps. Je monte quand l'eau monte, je descends quand elle descend. On s'habitue. Monte sur ma tête, si tu veux voyager."],
		["outremer", "Mais fais attention à mon nez. Il est très, très chatouilleux."]])
	his._fin()
	monde.cam.derriere()

# une chaîne tirée ; à la troisième, la bonde s'en va
static func chaine(monde) -> void:
	var n := ObjetsU.chaines()
	if n < 3:
		Jeu.message.emit(["", "Cling ! Tout au fond, quelque chose a bougé. Il doit y avoir d'autres chaînes.", "Deux chaînes ! L'eau gronde, sous le puits. Il en reste une."][n], 4.0)
		return
	if not Jeu.fait("bonde_puits"): await bonde(monde)

static func bonde(monde) -> void:
	var his: Histoire = monde.histoire
	while his.scene: await monde.get_tree().process_frame
	var x = ObjetsU.outremer(monde)
	var b = monde.get_tree().get_first_node_in_group("bonde")
	if x == null or b == null: return
	his._debut()
	Jeu.faire("bonde_puits")
	var n := ObjetsU.niveau(monde)
	if n.y != float(n.o["niveaux"][0]): n.met(float(n.o["niveaux"][0]))          # (elles ne se tirent qu'à sec : l'eau est en bas)
	await monde.ui.rideau(1.0, 0.4)
	x.scene_ = true
	x.position = Vector3(0, n.y + x.FRANC - x.TETE, 0)
	x.rotation.y = PI
	his.vol(his.vue(Vector3(5.4, -8.0, 3.4), b.global_position), his.vue(Vector3(5.0, -9.0, 2.0), b.global_position), 5.0)
	await monde.ui.rideau(0.0, 0.4)
	Jeu.son("bonde")
	b.ouvre()
	monde.cam.secoue(0.5)
	for i in 6:
		ObjetsU.bulles(monde, b.global_position + Vector3(randf_range(-3, 3), randf_range(-3, 3), 0.8), 16, 5.0, 0.16)
		await his.attend(0.4)
	await his.attend(0.8)
	await his.dit([["outremer", "Oh. Oh ! Ça tire sur ma queue. C'est... un trou ? Un grand trou ? Un trou de travers ?"]])
	# il se couche, pour la première fois, et file dans la rivière
	his.vol(his.vue(Vector3(5.6, -7.0, 4.6), Vector3(0, -7, -4)), his.vue(Vector3(5.2, -8.4, 5.4), Vector3(0, -9.4, -12)), 4.0)
	Jeu.son("outremer")
	var tw: Tween = monde.create_tween()
	tw.set_parallel()
	var d := 0.1 if Jeu.vite else 1.0
	tw.tween_property(x.porteur, "rotation:x", PI / 2, 2.4 * d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(x, "position", Vector3(0, -9.6, 4.5), 2.4 * d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_property(x, "position", Vector3(0, -9.6, -17.0), 1.8 * d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await his.attend(2.2)
	await his.dit([["outremer", "JE NAGE DE TRAVERS !", "rit"]])
	await tw.finished
	await monde.ui.rideau(1.0, 0.6)
	# il revient, la tête la première
	x.porteur.rotation = Vector3.ZERO
	x.position = Vector3(0, n.y + x.FRANC - x.TETE, 0)
	x._vy = 0.0
	x.rotation.y = deg_to_rad(300)
	x.scene_ = false
	h_au_bord(monde, n.y)
	his.vol(his.vue(pol(284, 10.2, n.y + 2.2), Vector3(0, n.y + 0.4, 0)), his.vue(pol(306, 9.6, n.y + 2.8), Vector3(0, n.y + 0.4, 0)), 9.0)
	await monde.ui.rideau(0.0, 0.6)
	Jeu.son("plouf")
	await his.dit([["outremer", "Petit. Petit ! Il y a un lac, au bout. Un vrai. Avec un ciel dessus, et de la place pour se retourner !"], ["outremer", "Je me suis retourné trois fois. Quatre, si on compte celle où je me suis coincé."],
		["plume", "C'est le lac de la Vallée ! L'eau du bourg et l'eau du lac... c'est la même !"], ["outremer", "L'eau, c'est tout le même chemin. Mais le courant est fort. Il te faudrait du souffle."],
		["outremer", "Tiens. Je le gardais depuis toujours, celui-là. C'est mon plus grand."]])
	monde.cam.fixe = null
	monde.cam.derriere()
	Jeu.son("souffle")
	await his.cadeau("souffle")
	his._fin()

static func h_au_bord(monde, eau: float) -> void:           # sur l'anneau du fond, face à lui
	monde.heros.placer(pol(318, 8.8, eau + 0.4), deg_to_rad(318 + 180))
	monde.plume.saute_a(pol(326, 8.4, eau + 2.0))

# ---------------------------------------------------------------- ce qu'il raconte
static func parle(monde, x) -> void:
	var his: Histoire = monde.histoire
	Jeu.son("outremer", randf_range(0.95, 1.05), 0.7)
	var l := []
	if monde.nom != "puits":
		l = [["Tu as vu ? Je fais la planche. Avant, je faisais le poteau."], ["C'est grand, ici ! Tu as vu, je sais me tourner. À gauche. À droite. Et encore à gauche."], ["Un poisson plus petit que toi m'a dit bonjour. Tout le monde est plus petit que moi. Ça ne m'avait jamais gêné, dans le puits : il n'y avait personne."]]
		var q := l[his.suite("outremer_lac", l.size())] as Array
		await his.dit(q.map(func(s): return ["outremer", s]))
		if monde.nom == "vallee" and await monde.ui.choix("outremer", "Je rentre au puits, de temps en temps. Je t'emmène ?", ["Oui, au puits !", "Non, je reste ici"]) == 0: monde.aller("puits", "vallee")
		return
	if Jeu.fait("don_souffle"):
		l = [["Coup de pinceau, sous l'eau : tu files tout droit. Avec Saut, tu montes. Avec Maj, tu descends. Enfin, chez toi ça s'appelle peut-être autrement."] if not Jeu.manette else ["X, sous l'eau : tu files tout droit. Avec A, tu montes. Avec LB, tu descends."],
			["Derrière la bonde, la rivière passe sous le bourg. Quand le courant pousse, souffle. Quand il se repose, repose-toi."],
			["Dans les lacs, il y a de grosses huîtres. J'en ai chatouillé une. Elle a eu très peur."],
			["Garance venait me voir, avant. Elle s'asseyait sur la margelle, les pieds dans le vide, et elle me racontait sa journée."]]
	elif ObjetsU.chaines() > 0: l = [["J'entends des chaînes. Il y en a trois : une à l'est, une à l'ouest, une au nord. Toutes les trois tiennent la grosse bonde, sous ma queue."], ["Dans l'eau, on ne pèse rien. Même moi. Pour tirer une chaîne, il faut avoir les pieds au sec."]]
	else:
		l = [["L'eau vient toujours jusqu'à la conque où l'on souffle. Jamais plus haut, jamais plus bas. Elle est très obéissante."],
			["Tu as vu la citerne, à l'est ? Quand l'eau est haute, il y a des bouchons. C'est tout ce qu'il reste des bouteilles de Maître Garance."],
			["À l'ouest, il y a un jardin de corail. Le vieux bénitier mange tout le temps. Compte dans ta tête, avant de mettre la main."],
			["Les tuyaux du nord ? Je n'y suis jamais allé. Je ne passe pas. Je ne passe nulle part, en fait."],
			["Tout en haut, il y a un seau. Il brille, la nuit. Si seulement quelque chose pouvait te lancer jusque là... Aïe, rien que d'y penser, mon nez me gratte."]]
	var s := l[his.suite("outremer", l.size())] as Array
	Jeu.faire("vu_outremer")
	await his.dit(s.map(func(q): return ["outremer", q]))

# ---------------------------------------------------------------- les conseils de Plume
static func conseil(monde) -> String:
	var e := func(i: int) -> bool: return Jeu.a("eclats", "puits", i)
	if not Jeu.fait("outremer"): return "La conque d'ici ne fait rien : l'eau est déjà là. Il y en a une autre plus bas, sous l'eau, sur le quai du nord. Plonge, et souffle !"
	var l := []
	if not e.call(0): l.append("Il y a un mur de papier, sous le quai où on est arrivés. Trempé, il ne brûle pas. Fais descendre l'eau, et passe-le au rouge !")
	if not e.call(1): l.append("La citerne, à l'est : on y entre par en haut, quand l'eau est haute. Les bouchons s'enfoncent si on reste dessus. Alors on ne reste pas !")
	if not e.call(2): l.append("Le jardin de corail, à l'ouest. Le grand bénitier ne s'ouvre que sous l'eau. Attends qu'il bâille, prends, et file !")
	if not e.call(3): l.append("Les tuyaux, au nord, se prennent à la nage. Suis les gouttes, elles connaissent le chemin. Et tout au bout, il y a une conque... un peu cassée.")
	if not e.call(4): l.append("Un éclat dans le seau, tout en haut ! Outremer est chatouilleux du nez, non ? Et si l'eau était au plus haut ?")
	if not e.call(5):
		if not Jeu.fait("bonde_puits"): l.append("La bonde tient par trois chaînes : à l'est, à l'ouest, au nord. Il t'en reste %d. Il faut les tirer à sec, quand l'eau est tout en bas." % (3 - ObjetsU.chaines()))
		else: l.append("La rivière, tout au fond ! Le courant est trop fort pour nager. Mais avec le grand souffle...")
	if not e.call(6): l.append("Les perles... Il y en a dans les huîtres. Elles boudent quand elles sont au sec. Fais-leur monter l'eau par-dessus la tête !")
	if l.is_empty(): return "On a tout trouvé ! On remonte sur sa tête, pour le plaisir ?"
	return l[monde.histoire.suite("plume_puits", l.size())]
