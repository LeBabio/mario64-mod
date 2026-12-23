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
	if not Jeu.fait("chapitre6"): return "Traverser le dernier tableau, et retrouver Garance"
	return "Se promener. Éclats retrouvés : %d / %d" % [Jeu.total_eclats(), Histoire.TOTAL]

func conseil() -> String:
	var n: String = monde.nom
	if not Jeu.fait("dernier_vu"): return "Le dernier tableau est au Jardin, sur son grand chevalet. Il lui manque un coin... et le coin, c'est moi."
	if not Jeu.fait("lanterne_vide"): return "De la lumière... Safran garde plein de vieilles choses, à la Galerie. Il a sûrement une lampe !"
	if not Jeu.fait("lanterne"):
		if n == "clocher": return "Tout en haut ! La Lanterne du bourg ne dira pas non pour une petite flamme."
		return "La Lanterne du bourg ! C'est la première chose qu'on a rallumée, tu te souviens ? Remontons au clocher."
	if n == "dernier": return conseil_dedans()
	if phares() < 3:
		for k in OU:
			if OU[k][0] != n or Jeu.fait("phare_" + k): continue
			if not Jeu.fait("verre_" + k): return "Il y a un phare, ici ! Son verre est %s. Il doit être au pied." % ({"rouge": "rouge", "vert": "vert", "bleu": "bleu"}[k])
			return {"rouge": "Les marches rouges se promènent ! Attends que l'une descende, monte, et laisse-toi porter.", "vert": "Deux vitres vertes, face à face... De l'une à l'autre, en rebondissant ! Et puis il y a les marches.",
				"bleu": "Les marches bleues tournent autour du phare. En haut, tape la grosse lampe avec ton pinceau !"}[k]
		var reste: Array = OU.keys().filter(func(k): return not Jeu.fait("phare_" + k))
		return "Un phare %s. C'est écrit au dos de la lanterne !" % (" et un autre ".join(reste.map(func(k): return OU[k][1])))
	if not Jeu.fait("toile_ouverte"): return "Regarde le ciel ! Les trois rayons vont tous du même côté. Vers chez nous. Vers le Jardin !"
	return "Le dernier tableau est ouvert, au Jardin. On y va ? ...On y va."

func conseil_dedans() -> String: return "Change de verre, et regarde ce qui apparaît."
func verre_change() -> void: pass
func lampe_changee(_l) -> void: pass

func scene_de(n: String) -> String:                       # la scène qui attend à l'arrivée
	if not Jeu.fait("chapitre5"): return ""
	if n == "jardin" and not Jeu.fait("dernier_vu"): return "devant_le_dernier"
	if n == "jardin" and phares() == 3 and not Jeu.fait("toile_ouverte"): return "les_trois_rayons"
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
	await his.dit([["plume", "Le voilà. Le dernier tableau. Celui qui devait montrer le monde entier, d'un seul coup d'oeil."], ["plume", "Regarde en haut, à droite. Il est déchiré. C'est... c'est ma place."],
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
	await his.dit([["plume", "C'est ouvert ! Et c'est... Oh. C'est tout blanc."], ["plume", "Ocre ? Tu es où ? Je ne te vois pas. Je ne vois même pas mon bec."], ["plume", "On ressort ! On ressort !"]])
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
	await his.dit([["plume", "Elle brûle ! Laisse, c'est moi qui la porte. Toi, tu as déjà les mains prises."], ["plume", "Il y a des mots gravés, au dos. « Le rouge à la Fête. Le vert aux Collines. Le bleu à la Vallée. »"],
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
	else: await his.dit([["plume", "Les trois verres ! Rouge, vert, bleu. Si on pouvait les mettre tous à la fois..."]])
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
	else: await his.dit([["plume", "Les trois ! Ocre, les trois !"], ["plume", "Ils se penchent... Ils vont tous au même endroit. Par là, c'est le Jardin !"]])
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
	await his.dit([["plume", "Rouge et vert : du jaune. Avec le bleu... Du blanc. Du blanc !"], ["plume", "C'est ça qu'elle disait. Le blanc n'est pas vide. Toutes les couleurs sont dedans !"]])
	Jeu.son("phare", 1.2)
	t.ouvre()
	Jeu.faire("toile_ouverte")
	await his.attend(2.0)
	await his.dit([["plume", "On voit quelque chose. Des marches. Des colonnes. C'est grand... C'est tellement grand."], ["plume", "Elle est là-dedans, Ocre. Quelque part. Tu es prêt ? Moi non. Allons-y."]])
	monde.heure("jour")
	Jeu.musique(monde.air())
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
