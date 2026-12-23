class_name Rival
extends Node3D
# Fusain, le rival : un grand dessin au charbon. Il court et saute avec les animations d'Ocre (scripts/heros_modele.gd),
# mais il suit un chemin écrit d'avance ; ce fichier imite donc ce que le modèle lit sur le héros.

const TAILLE := 1.10
const E = Heros.E
const Modele = preload("res://scripts/heros_modele.gd")
const CHARBON := Color("33313d")

# --- ce que le modèle lit
var niveau
var etat := E.SOL
var t := 0.0
var cap := 0.0
var v := 0.0
var vh := Vector3.ZERO
var vy := 0.0
var velocity := Vector3.ZERO
var figure := ""
var coup := 0.0
var coup_n := 0
var peint := false
var derape := 0.0
var invincible := 0.0
var cache := false
var vie := 6
var t_sol := 9.0
var _colle := false
var _monte := -1.0
func avant() -> Vector3: return Vector3(sin(cap), 0, cos(cap))
func couleur_vive() -> Color: return CHARBON
func _rayon(a: Vector3, b: Vector3) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))

var modele: Node3D
var corps: Corps:
	get: return modele.peau
var _avant := Vector3.INF
var _saut := {}                    # le saut en cours : de, vers, haut, duree
var regarde := true                # à l'arrêt, il suit Ocre des yeux

func _init(w) -> void:
	niveau = w
func _ready() -> void:
	add_to_group("rival")
	modele = Modele.new()
	modele.peau.free(); modele.pinceau.free()
	modele.peau = Corps.new("fusain", true)
	modele.pinceau = Corps.new("fusain_baton", true)
	modele.rival = true
	add_child(modele)
	joues()
	modele.scale = Vector3.ONE * TAILLE

func joues() -> void:                # celles qu'Ocre lui a peintes, ou pas
	var c := int(Jeu.partie["choix"].get("fusain", 2))
	if Jeu.fait("fusain3") and c < 2: modele.peau.mine("rose", [Color("ff7f86"), Color("ff9a3c")][c]); modele.peau.mine("joues", 1.0)
func va(e: int, f := "") -> void:
	etat = e; t = 0.0
	if f != "": figure = f

# il court vers p (en suivant le sol) ; vrai quand il y est
func court(p: Vector3, vite: float, dt: float) -> bool:
	if etat != E.SOL: va(E.SOL); t_sol = 0.0
	var d := p - global_position
	var plat := Vector2(d.x, d.z).length()
	v = move_toward(v, vite, 22.0 * dt)
	var pas := minf(plat, v * dt)
	if plat > 0.02:
		cap = rotate_toward(cap, atan2(d.x, d.z), 11.0 * dt)
		global_position += Vector3(d.x, 0, d.z).normalized() * pas
		global_position.y += d.y * pas / maxf(plat, 0.01)
	return plat - pas < 0.05
func saute(p: Vector3, haut := 1.2, vite := 7.6, fig := "saut") -> void:       # haut : de combien il monte au-dessus du plus haut des deux points
	var d := p - global_position
	var plat := Vector2(d.x, d.z).length()
	_saut = {"de": global_position, "vers": p, "k": 0.0, "duree": maxf(0.45, plat / vite), "haut": maxf(0.0, d.y) + haut}
	cap = atan2(d.x, d.z)
	v = vite
	va(E.AIR, fig)
	Jeu.son("saut", 0.8, 0.5)
func en_vol(dt: float) -> bool:                                                 # vrai quand il se pose
	_saut["k"] = minf(1.0, _saut["k"] + dt / _saut["duree"])
	var k: float = _saut["k"]
	var a: Vector3 = _saut["de"]; var b: Vector3 = _saut["vers"]
	var sommet: float = a.y + float(_saut["haut"])                                 # une parabole qui passe par a, le sommet et b
	var h1 := sommet - a.y; var h2 := sommet - b.y
	var m := sqrt(h1) / maxf(0.001, sqrt(h1) + sqrt(h2))
	var y := sommet - h1 * pow((m - k) / m, 2.0) if k < m else sommet - h2 * pow((k - m) / maxf(0.001, 1.0 - m), 2.0)
	var p := a.lerp(b, k)
	global_position = Vector3(p.x, y, p.z)
	if k >= 1.0:
		va(E.SOL); t_sol = 0.0
		Jeu.son("pas_bois", 0.8, 0.5)
		return true
	return false
func arret(dt: float) -> void:
	if etat != E.SOL: va(E.SOL); t_sol = 0.0
	v = move_toward(v, 0.0, 26.0 * dt)
	if regarde:
		var d: Vector3 = niveau.heros.global_position - global_position
		if Vector2(d.x, d.z).length() > 0.3: cap = rotate_toward(cap, atan2(d.x, d.z), 5.0 * dt)

func _physics_process(dt: float) -> void:
	t += dt; t_sol += dt
	coup = maxf(0.0, coup - dt)
	joue(dt)
	velocity = (global_position - _avant) / dt if _avant != Vector3.INF else Vector3.ZERO
	if velocity.length() > 40.0: velocity = Vector3.ZERO
	_avant = global_position
	vh = Vector3(velocity.x, 0, velocity.z)
	vy = velocity.y if etat == E.AIR else 0.0
	modele.rotation.y = cap - rotation.y
	modele.anime(self, dt)
func joue(_dt: float) -> void: pass                                             # à écrire dans chaque rencontre

# il s'efface en poussière de charbon
func disparait() -> void:
	for i in 3: Formes.particules(niveau.lieu, global_position + Vector3.UP * (0.4 + 0.5 * i), CHARBON if i != 1 else Color("c9c5d4"), 16, 3.0 + i, 0.13)
	Jeu.son("splotch", 0.6, 0.6)
	queue_free()
