class_name Siege
extends Node3D
# Un banc, un tabouret : on s'y assoit, on balance les pieds, on se repose. Le jeu ne s'arrête pas : on se relève quand on veut.
# S'asseoir rend toute la vie, et c'est là qu'on se réveille quand on tombe (Monde.recommencer).
const REPOS := 0.45                      # une pastille après l'autre, le temps de les voir revenir
# ce que dit Plume quand on reste un peu (une phrase par lieu, puis les autres)
const ICI := {
	"jardin": ["C'est ici qu'on attendait que la peinture sèche.", "D'ici, on voit tout le jardin. Et même un peu derrière."],
	"bourg": ["Écoute. La fontaine, les volets, quelqu'un qui balaie.", "On pourrait rester là et regarder passer les gens. Toi, tu regardes. Moi, je commente."],
	"vallee": ["Le lac ne bouge pas. On dirait qu'il nous écoute.", "Compte les ronds dans l'eau. Moi, je m'endors à sept."],
	"fete": ["J'ai la tête qui tourne, et je ne suis même pas monté dedans.", "Ça sent la brioche. Tu crois que le papier, ça mange ?"],
	"iles": ["Un banc dans le ciel. Il a fallu que quelqu'un le porte jusqu'ici."],
	"sepia": ["Trois villes l'une sur l'autre, et un seul banc. Il a dû en voir.", "Quelqu'un a gravé deux initiales sur le bois. On ne les lit plus."],
	"nuit": ["Personne ne parle fort, la nuit. Même moi."],
	"collines": ["Ça monte, ça descend. Heureusement que quelqu'un a pensé aux bancs.", "Écoute l'herbe. Elle raconte tout au vent."],
	"grandpays": ["Regarde comme c'est grand. Et dire qu'on vient de là-bas.", "Les crayons font de l'ombre. C'est bien pensé."],
	"mine": ["Il fait frais. Ça sent le caillou.", "Tu entends la goutte ? Moi, je l'attends."],
	"coulisses": ["Au premier rang ! Chut, ça va commencer.", "Tout ce qui est grand, ici, est en carton. Sauf le trac."],
	"reve": ["S'asseoir dans un rêve... Tu crois qu'on dort deux fois ?"],
	"livre": ["Un banc plié dans une page. Je me sens chez moi.", "Ne corne pas la page. Je dis ça, je suis moi-même un coin."],
	"puits": ["On entend le bourg, tout là-haut. Tout petit.", "Garde tes pieds au sec. Moi, je garde tout au sec."],
	"clocher": ["On souffle un peu. Les marches ne vont pas s'en aller."],
	"galerie": ["Quelqu'un s'est assis ici des heures, à regarder une toile. Ça se voit au bois."],
	"cuisine": ["Un sucre rien que pour nous. Ne le mange pas, on est assis dessus."],
	"bibliotheque": ["Un dé ! On a fait cinq. C'est bien, cinq ?"],
	"dernier": ["Un banc de musée, et rien aux murs. On a tout le temps de regarder rien."],
	"dernier_nuit": ["Une fenêtre allumée, et on se sent moins loin."],
	"dernier_crayon": ["Si on reste longtemps, elle va nous dessiner."],
	"reflet": ["Quelqu'un est assis de l'autre côté, juste sous nous. Il te ressemble."]}
const DEDANS := ["Il fait bon, chez les gens.", "Ne touche à rien. Enfin, touche, mais remets."]
var monde
var haut := 0.495
var demi := 0.85                         # la moitié de la largeur d'un banc ; 0 : un tabouret, on s'y tourne comme on veut
var tourne := 0.0                        # l'angle du regard
var place := Vector3.ZERO
var _reste := 0.0
static var _dit := {}

static func depuis(w, p: Vector3, angle: float, h: float, l: float) -> Siege:
	var s := Siege.new()
	s.monde = w; s.haut = h; s.demi = l
	s.position = p; s.rotation.y = deg_to_rad(angle)
	return s
func _ready() -> void: add_to_group("sieges")
func pris() -> bool: return monde.heros.siege == self

func _physics_process(dt: float) -> void:
	var h: Heros = monde.heros
	if pris(): _repose(h, dt); return
	if h.etat != Heros.E.SOL or not h.controle or monde.occupe or monde.histoire.scene or not is_visible_in_tree(): return
	var d := to_local(h.global_position)
	if absf(d.y) > 0.75: return
	if demi > 0.0 and (absf(d.x) > demi + 0.35 or d.z < -0.9 or d.z > 1.35): return
	if demi <= 0.0 and Vector2(d.x, d.z).length() > 1.05: return
	var ui = monde.ui
	if ui.invite_active() and ui._invite != self: return      # (quelqu'un à qui parler, une porte : d'abord)
	ui.invite(self, "s'asseoir")
	if not Input.is_action_just_pressed("parler"): return
	tourne = global_rotation.y if demi > 0.0 else atan2(h.global_position.x - global_position.x, h.global_position.z - global_position.z)
	var x := clampf(d.x, -demi + 0.34, demi - 0.34) if demi > 0.0 else 0.0
	_prend(h, x)
	if monde.nom != "" and Jeu.partie["bancs"].get(monde.nom, []) != _ici():
		Jeu.partie["bancs"][monde.nom] = _ici()
		Jeu.sauver()
	if not Jeu.fait("vu_banc") and Jeu.fait("nuit"): Jeu.faire("vu_banc"); Jeu.message.emit("Un banc : toute ta vie revient. Si tu tombes, c'est ici que tu te réveilleras.", 5.0)
	var c := -1.0 if demi > 0.0 and x < 0.0 else 1.0             # la caméra d'un côté, Plume de l'autre
	monde.plume.but = to_global(Vector3(x - 0.62 * c, haut + 0.62, -0.28)) if demi > 0.0 else place - Vector3(cos(tourne), 0, -sin(tourne)) * 0.60 + Vector3.UP * 0.75
	monde.cam.tourne(tourne + 0.70 * c, -0.14, 1.8)

func _ici() -> Array: return [snappedf(global_position.x, 0.01), snappedf(global_position.y, 0.01), snappedf(global_position.z, 0.01)]
func _prend(h: Heros, x: float) -> void:
	place = to_global(Vector3(x, haut, 0.10 if demi > 0.0 else 0.0))
	if demi <= 0.0: place += Vector3(sin(tourne), 0, cos(tourne)) * 0.10
	_reste = 0.0
	h.asseoir(self)
func reveille(h: Heros) -> void:                       # il était tombé : il se réveille ici, assis
	tourne = global_rotation.y
	h.placer(to_global(Vector3(0, haut, 0.10)), tourne)
	_prend(h, 0.0)
	h.t = Heros.ASSEOIR
	monde.cam.derriere()
	monde.plume.saute_a(to_global(Vector3(0.62, haut + 0.62, -0.28)))

func _repose(h: Heros, dt: float) -> void:
	var avant := _reste
	_reste += dt
	if fmod(_reste, REPOS) < fmod(avant, REPOS): h.soigne()
	if avant < REPOS and _reste >= REPOS and Jeu.geste("fixatif") and h.bouffees < h.BOUFFEES: h.bouffees = h.BOUFFEES; Jeu.son("goutte", 0.7); Jeu.message.emit("Le flacon est plein.", 1.8)
	if avant < 4.0 and _reste >= 4.0 and Jeu.fait("nuit") and not monde.occupe:
		var l: Array = ICI.get(monde.region, DEDANS if monde.infos.get("interieur", false) else [])
		var n: int = _dit.get(monde.region, 0)
		if n < l.size(): _dit[monde.region] = n + 1; Jeu.message.emit("Plume : « %s »" % l[n], 4.5); monde.plume.corps.parle = 2.5
func quitte() -> void: monde.plume.but = null
