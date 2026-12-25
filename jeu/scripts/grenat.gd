class_name Grenat
# Grenat, l'aiguilleur de la Mine (docs/nouvelle_mine.md, docs/recits.md). Il entend passer les wagonnets, et il ne sait jamais qui est dedans.
# Ce qu'on fait : sonner la cloche du wagonnet en passant devant sa cabine ; puis, la forge rallumée, l'emmener. Ensuite, il attend tout le monde au quai d'honneur, une ardoise à la main.
# Étapes : grenat_repond (il a entendu la cloche), grenat_vu (on s'est parlé), grenat_monte (il est dans le wagonnet), grenat_voyage (il a fait sa première descente), descente (la grande descente, avec ou sans lui).

const CABINE := Vector3(3.0, 0.0, 26.0)
const PLANCHER := 2.72
const QUAI := [Vector3(-17.7, 0.42, 81.3), 60.0]
const ENTEND := 24.0                     # jusqu'où il entend la cloche

static func homme(monde) -> Homme: return monde.trouve("grenat") as Homme

static func parle(his) -> bool:
	if not Jeu.fait("grenat_repond"): await his.dit([["grenat", "Chut. J'écoute."], ["grenat", "Il en passe encore. Je les entends rouler. Je compte les rails."],
		["grenat", "Avant, on me sonnait. Deux coups de cloche : bonjour. Maintenant, plus personne. Ils doivent rouler tout seuls."], ["plume", "Ocre... Notre wagonnet, il a une cloche, non ?", "malin"]]); return true
	if not Jeu.fait("grenat_vu"): await _rencontre(his); return true
	if Jeu.fait("grenat_voyage"): await _au_quai(his); return true
	if Jeu.fait("soufflets"): await _propose(his); return true
	await his.dit([["grenat", [["La lampe jaune, c'est la galerie noire. Mon premier soufflet est tout au fond. Il me manque.", "Lampe bleue : le lac. Il faut arriver vite. Très vite. Plus vite que ça.",
		"Le puits ? Du jaune pour le tunnel, et du bleu dès qu'on en sort. Moi, je ferais ça en criant."][_reste()], "Tu sonnes toujours, hein ? Même quand je sais que c'est toi. Surtout quand je sais que c'est toi."].pick_random()]])
	return true

static func _reste() -> int:
	for i in 3: if not Jeu.fait("soufflet_mine_%d" % i): return i
	return 2

# la cabine est vitrée tout autour : on regarde entre deux poteaux, Ocre à sa place
static func _cadre(his, k := 0) -> void:
	var c := Vector3(CABINE.x, PLANCHER, CABINE.z)
	if k == 0:
		his.monde.heros.placer(c + Vector3(0.62, 0.05, -0.62), atan2(-1.0, 0.9))
		homme(his.monde).rotation.y = atan2(1.0, -0.9)
		his.plan(c + Vector3(3.15, 1.75, 3.15), c + Vector3(0.05, 0.85, -0.05))
	else: his.plan(c + Vector3(2.9, 1.55, 0.55), c + Vector3(-0.35, 1.0, 0.25))

static func _rencontre(his) -> void:
	var m = his.monde
	var p := homme(m)
	his._debut()
	_cadre(his)
	p.leve = 1.0
	await his.dit([["grenat", "C'était toi ? C'était TOI ! Attends, je lève la lanterne."]])
	await his.attend(0.5)
	await his.dit([["grenat", "...Ah. Tu es plus petit que le bruit."], ["plume", "Vous êtes l'aiguilleur ?"],
		["grenat", "Grenat. Douze leviers, cinq lampes. Je sais où va chaque wagonnet, à la planche près."], ["grenat", "Je n'ai jamais su QUI."]])
	_cadre(his, 1)
	await his.dit([["grenat", "Garance a dessiné les rails. Les wagonnets. La cabine, et moi dedans. Elle n'a jamais dessiné de voyageur."], ["grenat", "Alors, je les envoie. Ils partent. Et je tends l'oreille. J'en ai deux bonnes, remarque."]])
	var k: int = await m.ui.choix("grenat", "Et toi, là-dedans, on est bien assis ?", ["On voit tout !", "Pourquoi ne pas descendre ?"])
	await his.dit([["grenat", ["Tout ? TOUT ? ...Ne me raconte pas. Si. Raconte.", "Un aiguilleur, ça ne quitte pas sa cabine. ...Et puis il y a la marche du bas. Dans le noir, je ne la vois plus."][k]],
		["grenat", "Retiens ça : lampe jaune, la galerie noire. Lampe bleue, le lac. La verte, c'est plus court, mais c'est plein de trous."], ["grenat", "Et quand tu passes, tu sonnes ! Que je sache que ce n'est pas du vent."]])
	Jeu.faire("grenat_vu"); Jeu.sauver()
	p.leve = 0.0
	his._fin(); m.cam.derriere()

static func _propose(his) -> void:
	var m = his.monde
	var p := homme(m)
	his._debut()
	_cadre(his)
	if not Jeu.fait("grenat_demande"):
		Jeu.faire("grenat_demande")
		await his.dit([["grenat", "On y voit. On voit TOUT ! Regarde-moi ces ponts ! C'est à moi, ça ?", "emerveille"], ["grenat", "Et la voie du haut, là. Je l'aiguille depuis toujours. Je l'entends partir de la forge, elle monte, elle monte... et puis plus rien."],
			["plume", "Elle descend jusqu'à la gare ! Par-dessus la gare, même.", "malin"], ["grenat", "PAR-DESSUS ?"]])
	else: await his.dit([["grenat", "La voie du haut... Par-dessus la gare. J'y pense la nuit. J'y pense le jour aussi, maintenant qu'il y en a un."]])
	var k: int = await m.ui.choix("grenat", "Dis. Dedans, il y a de la place pour combien ?", ["Pour deux. Monte !", "Je te raconterai"])
	if k == 1:
		await his.dit([["grenat", "...Oui. C'est plus prudent. Tu me raconteras. Avec les virages, hein."]])
		his._fin(); m.cam.derriere(); return
	await his.dit([["grenat", "Moi ? Avec mes douze leviers ?"], ["grenat", "..."], ["grenat", "Tiens-moi la main pour la marche du bas."]])
	Jeu.son("pas", 0.7, 0.9)
	await his.dit([["grenat", "Oh. Elle est moins haute que dans ma tête."]])
	Jeu.faire("grenat_monte")
	await en_voiture(his)

# le rideau, et l'on est à la forge, dans le wagonnet, Grenat devant
static func en_voiture(his) -> void:
	var m = his.monde
	his.scene = true
	await m.ui.rideau(1.0, 0.5)
	var w := ObjetsW.wagon(m)
	if m.heros.wagon == null: w.monte(m.heros)
	w.appelle_ici("montee", 1.0)
	w.couleur = ""; w._teint()
	place(m)
	his._fin()
	m.cam.derriere()
	await m.ui.rideau(0.0, 0.5)
	Jeu.message.emit("Grenat : « Doucement au début. Doucement ! ...Non, plus vite. »", 4.0)

# il est dans la cabine, dans le wagonnet, ou au quai : selon l'histoire
static func place(m) -> void:
	var p := homme(m)
	var w := ObjetsW.wagon(m)
	if p == null or w == null: return
	var dedans: bool = Jeu.fait("grenat_monte") and not Jeu.fait("grenat_voyage")
	p.visible = not dedans
	p.collision_layer = 0 if dedans else 1
	p.process_mode = Node.PROCESS_MODE_DISABLED if dedans else Node.PROCESS_MODE_INHERIT
	if dedans and w.passager == null: w.passager = Passager.new(w); w.caisse.add_child(w.passager)
	if not dedans and w.passager: w.passager.queue_free(); w.passager = null
	if Jeu.fait("grenat_voyage"):
		p.global_position = QUAI[0]; p.angle0 = deg_to_rad(QUAI[1]); p.rotation.y = p.angle0

# au bout de la grande descente : le quai d'honneur
static func arrive(his, temps: float) -> void:
	var m = his.monde
	var premiere := not Jeu.fait("descente")
	var record := float(Jeu.partie.get("descente", 0.0))
	if temps > 0.0 and (record <= 0.0 or temps < record): Jeu.partie["descente"] = snappedf(temps, 0.1)
	Jeu.faire("descente"); Jeu.sauver()
	for x in m.get_tree().get_nodes_in_group("ardoises_mine"): x.ecris()
	if Jeu.fait("grenat_monte") and not Jeu.fait("grenat_voyage"): await _premier_voyage(his, temps)
	elif Jeu.fait("grenat_voyage") and temps > 0.0:
		var p := homme(m)
		p._joie = 1.7
		Jeu.message.emit("Grenat : « %s »" % (("%s ! C'est le meilleur temps ! ...Ils sont tous de toi, mais quand même." if record > 0.0 and temps < record else "%s. Et tu souriais, dans le dernier virage. Je t'ai vu.") % duree(temps)), 4.5)
	elif premiere: Jeu.message.emit("La grande descente ! De la forge à la gare, d'une seule traite.", 4.0)

static func duree(t: float) -> String: return "%.0f secondes" % t if t < 60.0 else "%.0f min %02.0f" % [floorf(t / 60.0), fmod(t, 60.0)]

static func _premier_voyage(his, temps: float) -> void:
	var m = his.monde
	var p := homme(m)
	his._debut()
	await m.ui.rideau(1.0, 0.5)
	m.heros.placer(QUAI[0] + Vector3(-1.7, 0.1, 0.1), PI / 2)
	Jeu.faire("grenat_voyage"); place(m)
	var q: Vector3 = p.global_position
	p.rotation.y = -PI / 2; m.heros.cap = PI / 2
	his.plan(q + Vector3(0.6, 1.6, -4.2), q + Vector3(-0.8, 0.9, 0.2))
	await m.ui.rideau(0.0, 0.5)
	await his.attend(0.5)
	await his.dit([["grenat", "..."], ["grenat", "J'ai tout vu. Les ponts. Les lampes. MES lampes ! Elles changent de couleur, quand on arrive dessus. Je ne savais pas."], ["plume", "Et là-dedans, alors ? Il y avait quelqu'un ?", "malin"],
		["grenat", "...Il y avait moi."]])
	p._joie = 1.8
	his.plan(q + Vector3(-1.9, 1.5, -2.2), q + Vector3(-0.1, 1.05, 0.1))
	await his.dit([["grenat", "%s ! Trente ans que j'écoute, et ça dure %s." % ["Moi", duree(temps) if temps > 0.0 else "le temps d'un cri"]], ["grenat", "Je ne remonte pas. Je reste sur ce quai. D'ici, je les verrai arriver. Tous. De face !"],
		["grenat", "Tiens. C'est ce que les wagonnets perdent dans les virages. Je les ramassais au bruit."]])
	Habitants.donner({"perles": 5}, m)
	await his.dit([["grenat", "Et si tu refais la descente, je te prends le temps. J'ai une ardoise. J'ai TOUJOURS voulu avoir une ardoise."]])
	for x in m.get_tree().get_nodes_in_group("ardoises_mine"): x.ecris()
	Jeu.sauver()
	his._fin(); m.cam.derriere()

static func _au_quai(his) -> void:
	var r := float(Jeu.partie.get("descente", 0.0))
	await his.dit([["grenat", ["Sonne la cloche, là, et il revient. Moi, je reste en bas. C'est d'en bas que c'est beau.",
		"%s, ton meilleur temps. C'est écrit. À la craie, mais c'est écrit." % duree(r).capitalize() if r > 0.0 else "J'attends. L'ardoise est propre.",
		"Mes leviers ? Ils marchent tout seuls, figure-toi. Ils n'attendaient que ça, que je m'en aille.",
		"Hier, un wagonnet est passé vide. Je lui ai fait bonjour quand même."].pick_random()]])

# ---------------------------------------------------------------- lui, en bois
class Homme extends Objets.Pantin:
	var feu: OmniLight3D
	var _appel := 0.0                       # le temps avant qu'il appelle encore
	func _ready() -> void:
		super()
		add_to_group("aiguilleur")
		if not fige: _vivant()
		feu = OmniLight3D.new()
		feu.light_color = Color("ffd98a"); feu.omni_range = 9.0; feu.light_energy = 0.0
		feu.position = Vector3(0, 1.5, 0.4); add_child(feu)
		(func(): Grenat.place(monde)).call_deferred()
	func _physics_process(dt: float) -> void:
		super(dt)
		var h: Heros = monde.heros
		var d := h.global_position.distance_to(global_position)
		var salue := leve
		if Jeu.fait("grenat_repond") and h.wagon and d < ENTEND: salue = 1.0
		_haut = move_toward(_haut, salue, dt * 3.0)
		feu.light_energy = lerpf(0.5 if Jeu.fait("grenat_repond") else 0.0, 3.2, _haut) * (1.0 if monde.noirceur() > 0.3 else 0.35)
		# la première fois : il n'entend que les roues
		_appel -= dt
		if Jeu.fait("grenat_repond") or h.wagon == null or absf(h.wagon.v) < 2.0 or d > 16.0 or _appel > 0.0 or monde.occupe: return
		_appel = 14.0
		if not Jeu.fait("grenat_appelle"):
			Jeu.faire("grenat_appelle")
			Jeu.message.emit("« Encore un... Ohé ! Il y a quelqu'un, là-dedans ? »     %s : sonner la cloche du wagonnet" % Jeu.touche("parler"), 5.0)
		else: Jeu.message.emit(["« ...Encore un wagonnet tout seul. »", "« Ohé ! Répondez, au moins ! »", "« Un de plus. Bon voyage, personne. »"].pick_random() + "     %s : sonner" % Jeu.touche("parler"), 3.5)
		Jeu.son("parle", 0.7, 0.8)
	func entend(ou_: Vector3) -> void:                  # la cloche du wagonnet
		if ou_.distance_to(global_position) > ENTEND: return
		if not Jeu.fait("grenat_repond"):
			Jeu.faire("grenat_repond"); Jeu.sauver()
			_haut = 1.0; _joie = 1.7
			Jeu.message.emit("« On a sonné ! ON A SONNÉ ! Monte me voir, que je te regarde ! »", 5.0)
		await get_tree().create_timer(0.45).timeout
		if is_inside_tree(): Jeu.son("carillon", 0.8, 0.7)

# --- Grenat, assis à l'avant du wagonnet : les bras en l'air dans les descentes, et il annonce les couleurs
class Passager extends Node3D:
	const ANNONCES := {
		"viaduc": [[4.0, "", "« La lampe bleue ! Il y a un trou, je l'entends d'ici ! Du BLEU ! »"], [96.0, "", "« Jaune, maintenant ! C'est MA lampe, là, la jaune ! »"]],
		"lanternes": [[30.0, "", "« Du rouge ! Cette feuille, elle repousse tous les soirs ! »"], [66.0, "", "« Bleu ! BLEU ! C'est la gare, en dessous ! »"], [116.0, "", "« AAAAAAH ! ...Encore ? »"]]}
	var w: Wagonnet
	var corps: Corps
	var _dites := {}
	var age := 0.0
	var _bras := 0.0
	func _init(wagon: Wagonnet) -> void: w = wagon
	func _ready() -> void:
		corps = Corps.new("pantin_grenat", true)
		add_child(corps)
		position = Vector3(0, 0.36, 0.46)
		for c in ["G", "D"]:
			corps.os["cuisse" + c].rotation = Vector3(-1.45, 0, 0); corps.os["tibia" + c].rotation = Vector3(1.0, 0, 0)
	func _process(dt: float) -> void:
		age += dt
		var descend: float = -w.tangente().y * absf(w.v)
		_bras = lerpf(_bras, 1.0 if descend > 1.6 or w.hy > 0.3 else 0.0, 1.0 - exp(-7.0 * dt))
		var s := sin(age * 13.0) * 0.12 * _bras
		corps.os["brasG"].rotation = Vector3(-0.9, 0, 0.35).lerp(Vector3(-0.2, 0, 2.6 + s), _bras); corps.os["brasD"].rotation = Vector3(-0.9, 0, -0.35).lerp(Vector3(-0.2, 0, -2.6 + s), _bras)
		corps.os["tete"].rotation = Vector3(-0.10 * _bras, 0.55 * sin(age * 0.9) * (1.0 - _bras), 0.06 * sin(age * 2.1))
		corps.os["torse"].rotation = Vector3(0.05 * sin(age * 6.0) * clampf(absf(w.v) / 8.0, 0.0, 1.0), 0, 0)
		corps.mine("bouche", 0.15 + 0.85 * _bras); corps.mine("sourire", 1.1)
		if w.pilote == null: return
		for a in ANNONCES.get(w.voie.id, []):
			var k := "%s%.0f" % [w.voie.id, a[0]]
			if w.s > a[0] and w.s < a[0] + 14.0 and w.regard > 0.0 and not _dites.has(k):
				_dites[k] = true
				Jeu.message.emit("Grenat : " + a[2], 3.2)
				Jeu.son("parle", 0.7, 0.8)
		if w.voie.id == "montee": _dites = {}

# --- l'ardoise du quai d'honneur : le meilleur temps, à la craie
class Ardoise extends Node3D:
	var monde
	var t: Label3D
	func _init(m) -> void: monde = m
	func _ready() -> void:
		add_to_group("ardoises_mine")
		var bois := Formes.matiere(Color("a9743f"))
		for x in [-0.42, 0.42]: Formes.pose(self, Formes.cylindre(0.035, 0.045, 1.5, 8), bois, Vector3(x, 0.72, -0.05), Vector3.ONE, Vector3(-0.08, 0, 0))
		Formes.pose(self, Formes.boite(Vector3(1.10, 0.78, 0.07)), bois, Vector3(0, 1.12, 0.0))
		Formes.pose(self, Formes.boite(Vector3(0.98, 0.66, 0.05)), Formes.matiere(Color("3a4450")), Vector3(0, 1.12, 0.025))
		t = Label3D.new()
		t.font = preload("res://assets/polices/patrick-hand-latin-400-normal.woff2")
		t.font_size = 60; t.pixel_size = 0.0023; t.outline_size = 0; t.modulate = Color("fffaf0"); t.position = Vector3(0, 1.13, 0.056)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(t)
		ecris()
	func ecris() -> void:
		visible = Jeu.fait("descente")
		var r := float(Jeu.partie.get("descente", 0.0))
		t.text = "La grande descente\n%s" % (("meilleur temps\n%.1f s" % r) if r > 0.0 else "à refaire\nd'une traite !")
