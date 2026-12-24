class_name Galerie
extends Node3D
# La Galerie est restée au crayon. Chaque couleur trouvée y entre avec Ocre, la fois d'après, par le vitrail : le jaune dore toute la salle,
# puis viennent le dôme (bleu), les murs (vert), les bois et les rideaux (rouge), le voile du fond (violet).
# Un seul morceau attend la fin : le rond du milieu, que Garance n'a jamais voulu peindre. C'est Ocre qui le finit, avec les trois primaires ensemble.
const VITRAIL := Vector3(0, 1.6, -10.6)             # par où les couleurs entrent
const DIT := {"jaune": "Le jaune est entré dans la Galerie.", "bleu": "Le bleu est rentré par le vitrail. Il a filé droit au plafond !", "vert": "Le vert est rentré. Tous les murs l'attendaient.",
	"rouge": "Le rouge est rentré. Le plancher, les portes, les rideaux... il y en avait partout !", "violet": "Le violet est rentré. Il ne manque presque plus rien."}
var monde

static func peinte() -> bool: return Jeu.fait("galerie_peinte") or Jeu.fait("lutrin")
static func a_finir() -> bool: return Jeu.fait("chapitre4") and not peinte()
static func nouvelles() -> Array: return Jeu.PIGMENTS.filter(func(k): return Jeu.pigment(k) and not Jeu.fait("galerie_" + k))
static func deja() -> void:                         # (l'atelier, les essais : on y est déjà revenu avec chaque couleur)
	if Jeu.partie["pigments"].size() < 2: return
	for x in ["vue"] + Jeu.partie["pigments"]: Jeu.partie["etapes"]["galerie_" + x] = 1
static func arrivee() -> String:                    # la scène qui attend quand on y entre
	if peinte(): return "" if Jeu.fait("lutrin") or not Jeu.fait("chapitre4") else "le_lutrin"
	return "galerie_au_crayon" if not Jeu.fait("galerie_vue") else "galerie_dernier_rond" if a_finir() and not Jeu.fait("rond_vu") else ""

static func regle(m, n: String) -> void:            # à l'entrée de chaque lieu
	if n != "galerie" or not Jeu.fait("nuit") or peinte(): return
	var g := Galerie.new()
	g.monde = m
	m.lieu.add_child(g)

func _ready() -> void:
	if a_finir(): add_child(Rond.new(monde))
	var l := nouvelles()
	if l.is_empty(): return
	var avant: Array = Jeu.PIGMENTS.map(func(k): return 1.0 if Jeu.pigment(k) and k not in l else 0.0)
	Jeu.couleurs(avant)
	if not Jeu.fait("galerie_vue"): return            # (la première fois, c'est la scène qui l'appelle)
	await get_tree().create_timer(0.05 if Jeu.vite else 1.5).timeout
	entrent(l)
func entrent(l: Array) -> void:                     # les couleurs neuves entrent par le vitrail
	Jeu.son("retrouve", 1.0)
	Jeu.onde(VITRAIL, Jeu.palette(), 3.2)
	for k in l:
		Formes.particules(monde.lieu, VITRAIL + Vector3.UP, Objets.Goutte.TEINTES[k], 24, 6.0, 0.12, 1.2)
		Jeu.faire("galerie_" + k)
	Jeu.message.emit(DIT[l[-1]], 4.5)
	Jeu.sauver()

# la première visite : presque rien n'a de couleur, et le jaune entre derrière Ocre
static func scene(hi) -> void:
	var g: Galerie = hi.monde.lieu.get_children().filter(func(x): return x is Galerie)[0]
	hi._debut()
	Jeu.faire("galerie_vue")
	hi.vol(hi.vue(Vector3(5.2, 2.6, 8.4), Vector3(-1.5, 3.0, -4)), hi.vue(Vector3(3.0, 3.6, 7.0), Vector3(0, 3.4, -6)), 7.0)
	await hi.attend(1.0)
	await hi.dit([["plume", "Même ici... La Galerie, c'était l'endroit le plus coloré du bourg. Il ne reste que les traits."]])
	g.entrent(nouvelles())
	await hi.attend(3.4)
	await hi.dit([["plume", "Oh ! Le jaune est entré avec toi ! Tout est doré... On dirait la fin d'un après-midi."],
		["plume", "Mais le dôme, les murs, les rideaux attendent encore leur couleur à eux. Il faudra revenir avec chacune."],
		["plume", "Et le premier cadre, là, à gauche ? C'est la Vallée du Miroir. Garance y gardait son bleu."]])
	hi._fin()
	hi.monde.cam.derriere()

# tout y est, sauf le milieu
static func scene_rond(hi) -> void:
	hi._debut()
	Jeu.faire("rond_vu")
	hi.vol(hi.vue(Vector3(3.2, 9.0, 6.4), Vector3(0, 0.6, 0)), hi.vue(Vector3(1.8, 5.4, 4.0), Vector3(0, 0, 0)), 6.0)
	await hi.attend(1.4)
	var l := nouvelles()
	if not l.is_empty(): await hi.attend(2.4)
	await hi.dit([["plume", "Les dorures, le dôme, les murs, les rideaux... Tout est revenu. Tout, sauf ce rond, au milieu."],
		["plume", "Safran dit que Garance ne voulait pas le peindre elle-même. Qu'il n'était pas pour elle."],
		["plume", "Ton pinceau a toutes les couleurs, maintenant. Alors... il est peut-être pour toi."]])
	if Jeu.fait("couleur_juste"):
		hi.h.couleur = "ocre"
		await hi.dit([["plume", "Avec la couleur juste, bien sûr !"]])
	else:
		hi.h.couleur = "jaune"
		await hi.dit([["plume", "De quelle couleur ? Toutes les parts se touchent, là, au milieu. Il les faut peut-être toutes ensemble : du jaune par terre, et par-dessus, le mélange des deux autres."]])
	hi.h.remplir_pots()
	hi._fin()
	hi.monde.cam.derriere()

# le dernier morceau : un coin resté au crayon, au milieu de la mosaïque
class Rond extends ObjetsO.Coin:
	func _init(m) -> void: super(m, 0, [Vector3.ZERO, 1.95, ""])
	func retrouve() -> void:
		if fini or monde.histoire.scene: return
		fini = true
		_regle(0.0)
		Galerie.finie(monde.histoire)

static func finie(hi) -> void:
	var monde = hi.monde
	hi._debut()
	Jeu.faire("galerie_peinte")
	for k in nouvelles(): Jeu.faire("galerie_" + k)
	Input.action_release("peindre")
	hi.h.modele.geste = "surpris"
	hi.vol(hi.vue(Vector3(6.4, 3.4, 7.6), Vector3(0, 1.8, 0)), hi.vue(Vector3(2.0, 1.7, 9.6), Vector3(0, 5.2, -2)), 6.5)
	Jeu.son("pigment")
	for i in Jeu.ROUE.size(): Formes.particules(monde.lieu, Vector3(0, 0.3, 0), Objets.Goutte.TEINTES[Jeu.ROUE[i]], 16, 6.0 + i, 0.13, 1.4)
	Jeu.onde(Vector3.ZERO, Jeu.palette(), 4.6)
	await hi.attend(5.0)
	await hi.dit([["plume", "Elle est finie. Toute la Galerie. Il y a des années qu'il manquait ce morceau-là.", "emerveille"], ["plume", "Et le dernier coup de pinceau, c'était le tien.", "rit"]])
	hi.h.modele.geste = ""
	# le rond s'ouvre : ce qui attendait dessous monte
	if hi.h.global_position.length() < 2.6: hi.h.placer(Vector3(0, 0.05, 3.4), PI)
	hi.h.figer()
	monde.cam.secoue(0.2)
	Jeu.son("porte", 0.8)
	monde.poser_genre("lutrin")
	for x in [monde.bati_tardif("lutrin"), monde.get_tree().get_first_node_in_group("lutrins")]:      # le pupitre, et sa poussière d'or
		if x == null: continue
		x.position.y = -2.2
		var t: Tween = monde.create_tween()
		t.tween_property(x, "position:y", 0.0, 0.05 if Jeu.vite else 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 5: Formes.poussiere(monde.lieu, Vector3(cos(i * 1.26), 0.1, sin(i * 1.26)) * 1.2)
	await hi.attend(2.6)
	hi.h.liberer()
	hi._fin()
	Jeu.sauver()
	await hi.le_lutrin()
