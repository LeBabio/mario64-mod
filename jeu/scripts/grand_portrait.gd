class_name GrandPortrait
extends StaticBody3D
# Le grand portrait du bourg, sur son chevalet devant la Galerie. Garance l'a laissé au crayon.
# Il se peint au fil des éclats, et à chaque fois Safran se souvient : comment elle a peint celui-ci, celle-là. C'est l'histoire de Garance, dans l'ordre :
# d'abord elle rit, puis elle efface, puis elle recommence encore et encore.
# L'image vient d'une photo de famille prise dans le jeu : essais.gd -- --captures portrait, puis outils/peindre_portrait.py.

# n : combien d'éclats il faut ; qui : ceux qui retrouvent leurs couleurs ; oeil : où la caméra regarde (0 à 1 sur la toile) ; donne : voir Habitants.donner
const ETAPES := [
	{"n": 5, "qui": ["mimosa", "basile"], "nom": "Mimosa et le rhume", "donne": {"perles": 3}, "dit": [
		["safran", "Tiens ! Mimosa est revenue. Et Basile, derrière elle, qui sent déjà les brioches."],
		["safran", "C'est par eux que Garance a commencé. Elle avait un gros rhume, ce jour-là. Elle a tout peint : la croûte, le beurre, la petite vapeur..."],
		["safran", "...et elle a oublié le goût. Elle n'a jamais osé le dire à Mimosa. Alors chut."]]},
	{"n": 12, "qui": ["azur", "indigo"], "nom": "Les deux bleus", "donne": {"perles": 4}, "dit": [
		["safran", "Les deux bleus ! Ce matin-là, il ne restait qu'un fond de pot."],
		["safran", "Indigo a eu tout le foncé. Azur, elle l'a peint avec l'eau du pinceau. C'est pour ça qu'il est si clair, et qu'il ne pense qu'à la mer."],
		["safran", "Elle riait ! Elle disait : « Quand on n'a plus assez de peinture, on a des idées. »"]]},
	{"n": 22, "qui": ["carmin", "vermeil"], "nom": "Un seul pot de rouge", "donne": {"medium": 1}, "dit": [
		["safran", "Carmin et Vermeil. Le même soir, avec le même pot de rouge."],
		["safran", "Tout le feu d'un côté, tout le rire de l'autre. Ils se chamaillaient avant même d'être secs !"],
		["safran", "Garance aurait pu les refaire. Elle a dit : « Non, laisse. C'est vivant. »"]]},
	{"n": 34, "qui": ["olive", "cerise", "ambre"], "nom": "Les mains d'Olive", "donne": {"perles": 6}, "dit": [
		["safran", "Olive... Regarde bien ses mains. Garance les a refaites trois fois."],
		["safran", "Olive lui a dit : « Laisse donc, ma petite. Des vieilles mains, ça tremble. » Alors Garance a gardé celles qui tremblent."],
		["safran", "C'est la première fois que je l'ai vue effacer quelque chose. Je n'y ai pas fait attention."]]},
	{"n": 46, "qui": ["miel", "sienne"], "nom": "Miel ne tient pas en place", "donne": {"perles": 5}, "dit": [
		["safran", "Miel n'a jamais voulu poser. Garance l'a peint en courant derrière lui !"],
		["safran", "Il a une oreille un peu à côté, tu vois ? Moi, c'est mon préféré. Elle, elle disait qu'il était raté."],
		["plume", "Et Miel, il a dit quoi ?"],
		["safran", "« C'est moi ! » Et il est reparti jouer."]]},
	{"n": 60, "qui": ["lilas", "prune", "pistache"], "nom": "L'œil de Lilas", "donne": {"medium": 1}, "dit": [
		["safran", "Lilas est resté debout toute une nuit. Garance recommençait son œil gauche. Encore, et encore, et encore."],
		["safran", "Au matin, il dormait debout. Depuis, il s'endort partout, le pauvre."],
		["plume", "Et l'œil ? Elle a gardé lequel ?"],
		["safran", "Le premier. Après toute une nuit... elle est revenue au premier."]]},
	{"n": 75, "qui": ["safran"], "nom": "L'homme au plumeau", "donne": {"perles": 10}, "dit": [
		["safran", "Et celui-là, là-haut, qui est-ce que... Oh."],
		["safran", "C'est moi. Trente ans que je l'époussette, et je croyais que ma place était restée vide."],
		["safran", "Il y a un mot, tout petit, en bas. « Sans lui, on ne verrait que la poussière. »"],
		["safran", "...J'ai quelque chose dans l'œil. De la poussière, sûrement."]]},
	{"n": 90, "qui": ["fusain", "tache"], "nom": "Ce qui n'était pas fini", "donne": {"perles": 8}, "dit": [
		["safran", "Ce trait noir, tout au bord... Je croyais que c'était une salissure. J'ai frotté dessus pendant des années !"],
		["plume", "C'est Fusain ! Il est sur le portrait. Il y est depuis le début !"],
		["safran", "Et devant lui, il y a un brouillon tombé de la corbeille. Elle ne les avait pas oubliés, tu vois."],
		["safran", "Elle ne savait pas comment les finir. Ce n'est pas du tout la même chose."]]},
	{"n": 110, "qui": ["garance", "ocre"], "nom": "La place du milieu", "donne": {"palette": 1}, "dit": [
		["safran", "Il restait un trou, au milieu. Elle a peint tout le monde, et elle s'est oubliée."],
		["plume", "Il n'est plus vide ! C'est elle. Et regarde qui lui donne la main !"],
		["safran", "Ce n'est pas Garance qui a peint ce bout-là. Je connais sa touche. Ici, c'est plus... de travers."],
		["safran", "C'est toi, petit. À force de rendre leurs couleurs aux autres, tu as fini le tableau."]]},
]
# la photo de famille : le corps, sa place (x, y, z), son angle
const POSE := {
	"carmin": [-4.15, 1.2, -15.0, 0.25], "vermeil": [-2.85, 1.2, -15, 0.15], "safran": [-1.35, 1.2, -15.1, 0.05], "pistache": [1.45, 1.2, -15, -0.05], "indigo": [2.75, 1.2, -15, -0.15], "lilas": [4.0, 1.2, -15, -0.2],
	"ambre": [-4.75, 0.5, -13.6, 0.3], "cerise": [-3.5, 0.5, -13.5, 0.2], "basile": [-2.2, 0.5, -13.6, 0.1], "prune": [2.15, 0.5, -13.5, -0.1], "sienne": [3.4, 0.5, -13.5, -0.2], "olive": [4.65, 0.5, -13.6, -0.3],
	"garance": [-0.45, 0.0, -12.7, 0.1], "ocre": [0.62, 0.0, -12.2, -0.15],
	"mimosa": [-1.75, 0.0, -12.0, 0.15], "azur": [-3.0, 0.0, -11.9, 0.2], "miel": [1.95, 0, -11.8, -0.2], "tache": [3.75, 0, -11.7, -0.3], "fusain": [5.3, 0.0, -12.9, -0.75],
}
const L := 4.8
const P := 2.7

var monde
var o: Dictionary
var toile: Node3D
var m: ShaderMaterial

static func faites() -> int: return range(ETAPES.size()).filter(func(i): return Jeu.fait("portrait_%d" % i)).size()
static func dues() -> int: return ETAPES.filter(func(e): return Jeu.total_eclats() >= int(e["n"])).size()
static func attend() -> bool: return Jeu.pigment("jaune") and dues() > faites()
static func prochain() -> int: return int(ETAPES[faites()]["n"]) if faites() < ETAPES.size() else 0
static func sans_fin() -> bool: return Jeu.fait("portrait_%d" % (ETAPES.size() - 1))

static func image() -> ShaderMaterial:
	var x := ShaderMaterial.new()
	x.shader = preload("res://shaders/portrait.gdshader")
	x.set_shader_parameter("couleurs", load("res://assets/textures/portrait.webp"))
	x.set_shader_parameter("crayon", load("res://assets/textures/portrait_crayon.webp"))
	x.set_shader_parameter("places", load("res://assets/textures/portrait_places.png"))
	x.set_shader_parameter("fait", float(faites()))
	return x

func _ready() -> void:
	add_to_group("portrait")
	collision_layer = 1
	var c := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = Vector3(L + 0.4, P + 1.2, 0.5)
	c.shape = k
	c.position = Vector3(0, (P + 1.2) / 2, -0.12)
	add_child(c)
	var bois := Formes.matiere(Color("9a6238"))
	var or_ := Formes.matiere(Color("e0b04a"))
	toile = Formes.noeud(self, Vector3(0, 0.95 + P / 2, 0))
	toile.rotation.x = -0.07
	for q in [[Vector3(0, P / 2 + 0.10, 0), Vector3(L + 0.40, 0.20, 0.16)], [Vector3(0, -P / 2 - 0.10, 0), Vector3(L + 0.40, 0.20, 0.16)], [Vector3(-L / 2 - 0.10, 0, 0), Vector3(0.20, P, 0.16)], [Vector3(L / 2 + 0.10, 0, 0), Vector3(0.20, P, 0.16)]]:
		Formes.pose(toile, Formes.boite(q[1]), or_, q[0])
	Formes.pose(toile, Formes.boite(Vector3(L, P, 0.05)), bois, Vector3(0, 0, -0.04))
	var q := QuadMesh.new()
	q.size = Vector2(L, P)
	m = image()
	Formes.pose(toile, q, m, Vector3(0, 0, 0.03)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Formes.pose(self, Formes.boite(Vector3(L * 0.94, 0.12, 0.40)), bois, Vector3(0, 0.70, 0.05))
	for x in [-1, 1]: Formes.pose(self, Formes.boite(Vector3(0.14, P + 1.7, 0.12)), bois, Vector3(x * L * 0.36, (P + 1.5) / 2, -0.20)).rotation = Vector3(-0.07, 0, x * 0.05)
	Formes.pose(self, Formes.boite(Vector3(0.14, P + 1.0, 0.12)), bois, Vector3(0, (P + 0.7) / 2, -0.85)).rotation.x = 0.34

func _physics_process(_dt: float) -> void:
	var h: Heros = monde.heros
	var d := global_transform.affine_inverse() * h.global_position
	if d.z < 0.3 or d.z > 4.0 or absf(d.x) > 2.8 or monde.occupe or monde.histoire.scene: return
	monde.ui.invite(self, "regarder")
	if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): regarde()

# où est quelqu'un, sur la toile (de -0,5 à 0,5) ; les places sont celles de la photo (peindre_portrait.py)
func _point(i: int) -> Vector3:
	var a := Vector2.ZERO
	for x in ETAPES[i]["qui"]: a += Vector2(PLACES[x][0], PLACES[x][1])
	a /= ETAPES[i]["qui"].size()
	return toile.to_global(Vector3((a.x - 0.5) * L, (0.5 - a.y) * P, 0.05))

static func dit_carnet() -> String:
	if attend(): return "Au bourg, le grand portrait a bougé : quelqu'un y attend ses couleurs."
	if prochain() == 0: return "Le grand portrait du bourg est fini. Tout le monde y est."
	return "Le grand portrait du bourg : le prochain souvenir à %d éclats." % prochain()

func appelle() -> void:                                  # Safran nous y emmène
	await monde.histoire.dit([["safran", "Ah, te voilà ! Viens, viens. Le grand portrait a bougé, je te dis. Bougé tout seul !"]])
	monde.heros.placer(global_position + global_basis.z * 3.0 + global_basis.x * 0.6 + Vector3.UP * 0.3, rotation.y + PI)
	await regarde()

func regarde() -> void:
	var his = monde.histoire
	his._debut()
	var f := toile.global_basis.z
	var p := toile.global_position
	var u := toile.global_basis.x
	his.vol(his.vue(p + f * 5.4 + Vector3.UP * 0.2, p), his.vue(p + f * 4.3 + Vector3.UP * 0.1, p), 7.0)
	if not Jeu.pigment("jaune"):
		await his.attend(1.2)
		await his.dit([["plume", "Tout le bourg est là, sur cette toile. Au crayon."], ["plume", "Garance ne l'a jamais fini. Il y a même une place vide, au milieu."]])
	elif not attend():
		await his.attend(1.4)
		var r := prochain() - Jeu.total_eclats()
		if faites() == 0: await his.dit([["safran", "Le grand portrait du bourg. Garance l'a laissé au crayon."], ["safran", "Les éclats que tu trouves... on dirait qu'il les sent. Encore %d, et je parie qu'il se passe quelque chose." % r]])
		elif prochain() == 0: await his.dit([["plume", "Il est fini. Et il est un peu de travers. C'est mon tableau préféré."]])
		else: await his.dit([["plume", ["Ils ont l'air contents d'être revenus.", "Regarde, Safran a encore épousseté le cadre.", "La place du milieu est toujours vide."][faites() % 3]], ["plume", "Encore %d éclat%s, et quelqu'un d'autre retrouvera ses couleurs." % [r, "" if r == 1 else "s"]]])
	else:
		if faites() == 0: await his.dit([["safran", "Le grand portrait ! Il était tout au crayon, hier soir encore. Regarde-le, il bouge !"]])
		await _souvenir(faites())
	his._fin()
	monde.cam.derriere()

func _souvenir(i: int) -> void:
	var his = monde.histoire
	var e: Dictionary = ETAPES[i]
	var f := toile.global_basis.z
	var p := toile.global_position
	var c := _point(i)
	his.vol(his.vue(p + f * 4.4, p), his.vue(c + f * (2.7 if e["qui"].size() > 1 else 2.1), c), 2.4)
	await his.attend(1.5)
	Jeu.son("splotch", 0.9)
	Jeu.son("vermillon", 1.1, 0.7)
	if Jeu.vite: m.set_shader_parameter("fait", i + 1.0)
	else:
		var tw := create_tween()
		tw.tween_method(func(v): m.set_shader_parameter("fait", v), float(i), i + 1.0, 2.2).set_trans(Tween.TRANS_SINE)
	for k in 3: Formes.particules(monde.lieu, c + f * 0.2, [Color("ffd24a"), Color("5ab0ff"), Color("ff8a6a")][k], 10, 2.6, 0.08)
	Jeu.faire("portrait_%d" % i)
	monde.ui.banniere("« %s »" % e["nom"], Color("ffd84a"), "un souvenir de Garance   %d / %d" % [i + 1, ETAPES.size()])
	await his.attend(2.6)
	await his.dit(e["dit"])
	if e["donne"].has("palette"):
		Jeu.son("cadeau")
		await his.dit([["plume", "Il y a quelque chose, au pied du chevalet. Sa palette ! Il y a ton nom dessus."]])
		monde.heros.remplir_pots()
		monde.ui.nouveau("Le dernier souvenir", "La palette de Garance", "tout le temps", "Tes bocaux de peinture ne se vident plus jamais.")
	else: Habitants.donner(e["donne"], monde)
	Jeu.sauver()

# (écrit par outils/peindre_portrait.py : le milieu de chacun sur la toile)
const PLACES := {"carmin": [0.166, 0.467], "vermeil": [0.264, 0.454], "safran": [0.374, 0.464], "pistache": [0.579, 0.462], "indigo": [0.677, 0.412], "lilas": [0.769, 0.46], "ambre": [0.073, 0.506], "cerise": [0.177, 0.596], "basile": [0.286, 0.581], "prune": [0.652, 0.584], "sienne": [0.757, 0.576], "olive": [0.859, 0.597], "garance": [0.427, 0.647], "ocre": [0.525, 0.693], "mimosa": [0.292, 0.692], "azur": [0.162, 0.756], "miel": [0.661, 0.759], "tache": [0.848, 0.759], "fusain": [0.978, 0.662]}
