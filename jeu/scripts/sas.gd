class_name Sas
extends Node3D
# La Tour du Pli, au milieu du pont (outils/pont.py). Elle existe dans les deux pays, au même endroit. On y entre, la porte se referme, et quand elle est fermée
# on est déjà dans l'autre pays : c'est l'autre porte qui s'ouvre. Les deux ne sont jamais ouvertes ensemble, et de dehors on ne voit jamais au travers.
# « bout » : le côté d'où l'on vient dans ce lieu-ci (+1 au bourg : le sud ; -1 au Grand Pays : le nord).

const APPROCHE := 11.0                 # à combien de la tour la porte s'ouvre
const MILIEU := 0.7                    # (un peu de jeu : on peut hésiter au milieu sans que la porte batte)
var monde
var o: Dictionary
var bout := 1.0
var ferme := false                     # on a passé le milieu : elle se referme
var _attend := 0.0
var _dehors := false                   # il est déjà sorti de la tour, dans ce lieu
var _ouverte := false
var _dedans := false

func _init(w, d: Dictionary) -> void:
	monde = w
	o = d
	bout = float(d["bout"])

func _ready() -> void: add_to_group("sas")

func portes() -> Array:
	return get_tree().get_nodes_in_group("portes_sas").filter(func(m): return float(m.m["bout"]) == bout and not m.is_queued_for_deletion())

func ou(p: Vector3) -> float: return (p.z - global_position.z) * bout           # vers sa porte : positif
func a_l_interieur(p: Vector3) -> bool:
	var d := p - global_position
	return absf(d.x) < 3.4 and absf(d.z) < 7.0 and d.y > -1.5 and d.y < 6.0

func _physics_process(dt: float) -> void:
	var p: Vector3 = monde.heros.global_position
	var d := p - global_position
	if absf(d.x) < 40.0 and absf(d.z) < 48.0: Avance.prepare(o["vers"])             # (l'autre pays se prépare pendant qu'on approche)
	var s := ou(p)
	var la := a_l_interieur(p)
	if la: ferme = s < (MILIEU if ferme else -MILIEU)
	else: ferme = false
	var ouvre := not ferme and (la or (s > 0.0 and s < 7.0 + APPROCHE and absf(d.x) < 8.0 and absf(d.y) < 6.0))
	var l := portes()
	for x in l: x.tire = 1.0 if ouvre else 0.0
	if ouvre != _ouverte:
		_ouverte = ouvre
		if not l.is_empty(): Jeu.son("porte", 0.6, 0.72 if ouvre else 0.62)
	if not la and s > 8.2 and s < 20.0 and _dedans: _sort()
	if la: _dedans = true
	if not ferme or not la or monde.occupe or monde.histoire.scene: _attend = 0.0; return
	if l.any(func(x): return x.ouverture() > 0.001): return
	_attend += dt                                                                    # elle est fermée : l'autre pays est-il prêt ?
	if Avance.pret(o["vers"]) or _attend > 2.0 or Jeu.vite: monde.glisser(o["vers"], Vector3(o["dec"][0], o["dec"][1], o["dec"][2]))

# il sort de la tour : c'est là qu'on découvre le pays
func _sort() -> void:
	_dedans = false
	if _dehors or monde.occupe or monde.histoire.scene: return
	_dehors = true
	if monde.histoire.a_une_arrivee(monde.nom): monde.histoire.arrivee(monde.nom)
	elif monde.venu_par_la_tour: Jeu.message.emit(monde.infos["titre"], 2.5)
	monde.venu_par_la_tour = false
