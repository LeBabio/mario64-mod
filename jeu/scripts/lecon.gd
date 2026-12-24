class_name Lecon
extends Node
# La première leçon du jaune : quand la Lanterne se rallume, les taches qui dormaient dans le clocher descendent sur la place.
# Plume trace un cercle autour de la première ; Ocre fait les autres. Safran n'ouvre la Galerie qu'après.
const PLACES := [Vector3(4.7, 0, 6.6), Vector3(-7.7, 0, -2.5), Vector3(0.2, 0, -7.9)]      # (sur trois des dalles de la place)
const GROSSE := 2                      # celle qui dormait sur la Lanterne : il faut un rond plus large, et deux fois
var monde
var _t := 0.0
static func en_cours() -> bool: return Jeu.pigment("jaune") and Jeu.fait("lecon_vue") and not Jeu.fait("lecon")
static func faites() -> int: return range(PLACES.size()).filter(func(i): return Jeu.fait("lecon_%d" % i)).size()
static func objectif() -> String: return "Enfermer les taches de la place dans un rond de jaune (%d / %d)" % [faites(), PLACES.size()]
static func conseil(hi) -> String:
	return ["Une tache, il lui manque de la lumière. Garde « %s » appuyé et cours autour d'elle : quand ton trait se referme, tout s'allume dedans !" % Jeu.touche("peindre"),
		"Elles n'osent pas marcher sur du jaune tout frais. Mais il sèche vite : quand il ne brille plus, il ne leur fait plus rien.",
		"La grosse, tourne plus loin d'elle : il te faut un grand rond. Et une fois ne suffit pas !",
		"Plus de jaune ? Les gouttes jaunes remplissent ton bocal. Il y en a tout autour de la place."][hi.suite("lecon", 4)]

func _init(m) -> void: monde = m
func _ready() -> void: for i in PLACES.size(): if not Jeu.fait("lecon_%d" % i): _tache(i)
func sol(p: Vector3) -> Vector3:
	var r: Dictionary = monde.heros._rayon(p + Vector3.UP * 5.0, p + Vector3.DOWN * 5.0)
	return p if r.is_empty() else r.position
func _tache(i: int) -> Objets.Tache:
	var x := Objets.Tache.new(monde)
	if i == GROSSE and not Jeu.fait("lecon_grosse"): x.gros = 1.8
	x.position = sol(PLACES[i]) + Vector3.UP * 0.1
	x.set_meta("lecon", i); x.set_meta("code", "BOU-L%d" % (i + 1)); x.set_meta("genre", "tache")
	x.guerie.connect(_guerie.bind(i))
	add_child(x)
	return x
func ici(i: int) -> Objets.Tache:
	for x in get_children(): if x.get_meta("lecon") == i and not x.is_queued_for_deletion(): return x
	return null
func _process(dt: float) -> void:                      # une tache tombée à l'eau revient : la leçon ne se perd pas
	_t += dt
	if _t < 2.0: return
	_t = 0.0
	for i in PLACES.size(): if not Jeu.fait("lecon_%d" % i) and ici(i) == null: _tache(i)
func _guerie(i: int) -> void:
	Jeu.faire("lecon_%d" % i)
	if faites() < PLACES.size():
		if en_cours(): Jeu.message.emit("Taches de la place : %d / %d" % [faites(), PLACES.size()], 2.0)
	elif not Jeu.fait("lecon"): _finie.call_deferred()
func _finie() -> void:
	Jeu.faire("lecon")
	await get_tree().create_timer(0.05 if Jeu.vite else 1.3).timeout
	if monde.histoire.scene: return
	Jeu.son("porte")
	await monde.histoire.dit([["plume", "Tu as vu ? Elles n'étaient pas méchantes. Il leur manquait juste un peu de lumière.", "content"], ["plume", "Écoute ! Un verrou... Safran ressort. Allons le voir, à la porte de la Galerie !"]])

# la scène : elles descendent, puis Plume montre
static func scene(hi) -> void:
	var monde = hi.monde; var h: Heros = hi.h
	hi._debut()
	var l: Lecon = monde.lecon if is_instance_valid(monde.lecon) else null
	if l == null: l = Lecon.new(monde); monde.lecon = l; monde.lieu.add_child(l)
	var c := l.sol(PLACES[0])
	await monde.ui.rideau(1.0, 0.5)
	h.placer(l.sol(Vector3(0.4, 0, 11.6)) + Vector3.UP * 0.1, PI)
	h.figer()
	monde.plume.saute_a(h.global_position + Vector3(1.2, 2.0, 0.4))
	for i in PLACES.size():                              # elles tombent du ciel, une par une
		var x := l.ici(i)
		if x: x.sage = true; x.global_position = l.sol(PLACES[i]) + Vector3.UP * (9.0 + 5.0 * i); x.vy = 0.0
	hi.vol(hi.vue(Vector3(13.5, 8.0, 15.5), Vector3(0, 1.8, 0)), hi.vue(Vector3(10.0, 5.6, 14.6), Vector3(1.2, -1.6, 2.0)), 4.0)
	await monde.ui.rideau(0.0, 0.4)
	for i in PLACES.size():
		await hi.attend(0.55 if i else 0.9)
		Jeu.son("splotch", 0.55 if i == GROSSE else 0.9 + 0.12 * i, 0.9)
		if i == GROSSE: monde.cam.secoue(0.25)
		Formes.particules(monde.lieu, l.sol(PLACES[i]) + Vector3.UP * 0.3, Objets.Tache.COULEURS["violet"], 30 if i == GROSSE else 14, 5.0, 0.10, 0.6, true)
	await hi.attend(0.8)
	await hi.dit([["plume", "Des taches ! Elles dormaient dans le clocher, elles aussi. Et... oh. La grosse. Elle est revenue avec ses copines.", "peur"],
		["plume", "Avant, on ne pouvait que s'enfuir. Mais regarde ton pinceau : il a une couleur ! Prête-m'en un peu, je te montre."]])
	hi.plan(c + Vector3(1.4, 6.6, 6.2), c + Vector3(0, 0.2, 0))
	Jeu.son("goutte")
	await _rond(monde, l, c, 2.3)
	await hi.attend(2.6)
	var x := l.ici(0)
	if x: x.guerit()                                     # (on ne laisse pas une scène au hasard)
	Jeu.faire("lecon_0")
	hi.plan(h.global_position + Vector3(2.6, 1.7, -3.6), h.global_position + Vector3(0.2, 1.1, 0))
	monde.plume.but = null
	await hi.dit([["plume", "Le violet et le jaune sont contraires. Donne à une tache la couleur qui lui manque, et pouf, elle n'est plus fâchée !"],
		["plume", "Garde « %s » appuyé et cours autour d'elle. Quand le trait se referme, tout s'allume dedans. Fais vite : le jaune ne brille que tant qu'il est frais." % Jeu.touche("peindre")],
		["plume", "Il en reste deux. Commence par la petite... La grosse, il lui faudra un rond bien plus large !"]])
	Jeu.faire("lecon_vue")
	for t in l.get_children(): t.sage = false
	h.couleur = "jaune"
	h.remplir_pots()
	h.liberer()
	hi._fin()
	monde.cam.derriere()
	Jeu.sauver()
# Plume vole en rond, la pointe du bec dans la peinture
static func _rond(monde, l: Lecon, c: Vector3, r: float) -> void:
	monde.trace.nouveau_trait()
	var n := int(TAU * r / 0.30)
	for i in n + 4:
		var a := 0.6 + TAU * i / n
		var p := l.sol(c + Vector3(sin(a), 0, cos(a)) * r)
		monde.plume.but = p + Vector3(sin(a + 0.35), 0, cos(a + 0.35)) * 0.2 + Vector3.UP * 0.45
		monde.plume.vite = true
		monde.trace.poser(p, "jaune", 0.95); monde.trace.boucle(p, "jaune", 0.95)
		if i % 6 == 0: Jeu.son("pinceau", randf_range(0.95, 1.1), 0.35)
		await monde.get_tree().create_timer(0.01 if Jeu.vite else 0.055).timeout
	monde.plume.vite = false
	monde.plume.but = c + Vector3(0, 2.4, 2.9)
