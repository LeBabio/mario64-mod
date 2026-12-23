class_name Course
extends Rival
# La première rencontre avec Fusain : une course sur les toits du bourg. Il dessine une planche, saute dessus, et derrière lui elle s'efface.
# On perd si on retombe en bas, ou si la planche d'après n'est plus là ; on repart alors du dernier toit atteint.

# [genre, x, z, y] : une planche de charbon, ou un toit qui existe déjà
const ROUTE := [["toit", 12.0, -5.0, 0.0], ["planche", 13.8, -8.0, 1.2], ["planche", 12.6, -11.5, 2.6], ["planche", 14.6, -14.6, 4.0], ["planche", 18.0, -15.8, 5.4], ["planche", 21.2, -14.6, 6.9],
	["toit", 18.68, -10.74, 8.34], ["toit", 20.73, -5.94, 8.28], ["planche", 22.2, -1.6, 9.0], ["planche", 24.2, 2.8, 9.6], ["planche", 24.6, 7.6, 10.2], ["planche", 22.6, 12.4, 10.0], ["planche", 18.4, 15.4, 9.0], ["planche", 14.8, 17.8, 7.6],
	["toit", 11.92, 17.64, 6.02], ["toit", 7.22, 19.94, 6.06], ["planche", 3.4, 22.0, 7.2], ["planche", -0.8, 22.6, 8.2], ["planche", -4.4, 21.4, 8.8],
	["toit", -7.02, 19.54, 8.73], ["toit", -11.67, 17.14, 8.74], ["planche", -19.9, 11.7, 8.0], ["planche", -17.4, 8.2, 8.6], ["planche", -16.9, 3.6, 9.2], ["planche", -17.2, -1.0, 9.4], ["planche", -18.6, -4.6, 9.2],
	["toit", -19.57, -8.3, 8.34], ["toit", -16.95, -12.8, 8.48], ["planche", -15.2, -16.6, 9.4], ["planche", -12.2, -20.0, 10.2], ["planche", -9.0, -23.4, 11.0], ["planche", -6.0, -27.0, 11.8],
	["toit", -2.5, -32.0, 12.4], ["toit", 2.5, -32.0, 12.4], ["planche", 8.4, -32.0, 12.6], ["planche", 12.8, -31.0, 13.4], ["planche", 17.0, -30.6, 14.4], ["planche", 21.2, -30.8, 15.4],
	["planche", 25.0, -33.6, 16.6], ["planche", 26.4, -38.0, 17.9], ["planche", 30.6, -39.6, 19.2], ["planche", 35.2, -38.2, 20.5], ["planche", 37.4, -34.0, 21.8], ["planche", 36.6, -29.0, 23.2]]
# (sur les toits, on passe à côté du faîte : la cheminée est de l'autre côté)
const DEPARTS := [[-1, 0], [19, 20], [32, 33]]      # [où l'on met Ocre, où attend Fusain] : le sol, un toit, le dôme de la Galerie
const DOME := 32                                    # du dôme, on saute par-dessus la pointe
const TIENT := 8.0                                  # secondes avant que la planche s'efface, une fois Fusain parti
const PRES := 14.5                                  # il n'attend que si on est plus loin que ça

var mode := "attend"           # attend, trace, court, vole, fin
var i := 0                     # le point où est Fusain
var atteint := 0               # le point où est Ocre
var planches := {}
var pause := 0.0
var depart := 0                # le dernier départ atteint
var ratees := 0                # à force de tomber, les planches tiennent un peu plus
var _bas := 0.0

static func point(k: int) -> Vector3: return Vector3(ROUTE[k][1], ROUTE[k][3], ROUTE[k][2])
static func fin() -> int: return ROUTE.size() - 1

func en_course() -> bool: return mode != "attend"
static func suspendu(w) -> bool: return w.heros.etat == E.FIGE or w.histoire.scene      # (un éclat pris en route : tout le monde attend)
func joue(dt: float) -> void:
	var h: Heros = niveau.heros
	if en_course() and suspendu(niveau): return
	match mode:
		"attend":
			arret(dt)
			var d := h.global_position.distance_to(global_position)
			if d < 15.0 and not Jeu.fait("fusain_vu") and not niveau.occupe and not niveau.histoire.scene:
				Jeu.faire("fusain_vu"); Jeu.message.emit("Quelqu'un attend sur la place. Il est tout noir...", 3.0)
			if d < 2.7 and h.etat == E.SOL and not niveau.occupe and not niveau.histoire.scene:
				niveau.ui.invite(self)
				if h.controle and Input.is_action_just_pressed("parler"): niveau.histoire.fusain(self)
			return
		"trace":
			arret(dt)
			pause -= dt
			if pause <= 0.0 and i < fin() and (i - atteint <= 3 and h.global_position.distance_to(global_position) < PRES): _part()
		"court":
			if court(point(i + 1), clampf(9.6 - h.global_position.distance_to(global_position) * 0.25, 5.6, 8.2), dt): _arrive()
			var r := _rayon(global_position + Vector3.UP * 0.8, global_position - Vector3.UP * 0.8)
			if not r.is_empty(): global_position.y = r["position"].y
		"vole": if en_vol(dt): _arrive()
		"fin": arret(dt)
	if not niveau.histoire.scene: _surveille(h, dt)

# --- Fusain avance
func commence(k: int) -> void:
	for p in planches.values(): if is_instance_valid(p): p.efface()
	planches = {}
	depart = k
	var d: Array = DEPARTS[k]
	i = d[1]; atteint = maxi(0, d[0]); _bas = 0.0
	global_position = point(i); _avant = Vector3.INF
	va(E.SOL)
	mode = "trace"
	pause = 0.8
	_trace()
func _trace() -> void:                         # la planche d'après, d'un coup de fusain
	if i >= fin() or ROUTE[i + 1][0] != "planche": return
	coup = 0.32; coup_n = 1 - coup_n
	var p := Planche.new(niveau)
	if point(i).distance_to(point(i + 1)) > 7.0: p.long = 5.2          # le grand saut : elle est longue, elle aussi
	planches[i + 1] = p
	niveau.lieu.add_child(p)
	var a := point(i); var b := point(i + 1)
	p.global_position = b
	p.rotation.y = atan2(b.x - a.x, b.z - a.z)
	p.reset_physics_interpolation()
	Jeu.son("pinceau", 0.7, 0.5)
func _part() -> void:
	if planches.has(i) and is_instance_valid(planches[i]): planches[i].compte(TIENT + 1.5 * mini(ratees, 4))
	var meme_toit: bool = ROUTE[i][0] == "toit" and ROUTE[i + 1][0] == "toit" and i != DOME
	if meme_toit: mode = "court"; return
	mode = "vole"
	saute(point(i + 1), 2.7 if i == DOME else 1.25, 7.2 if point(i).distance_to(point(i + 1)) < 7.0 else 10.0, "saut" if i % 5 else "long")
func _arrive() -> void:
	i += 1
	if i >= fin(): mode = "fin"; return
	mode = "trace"
	pause = 0.34 if niveau.heros.global_position.distance_to(global_position) > 6.0 else 0.16
	_trace()

# --- et Ocre, il suit ?
func _la(h: Heros, k: int) -> bool:
	var p := point(k)
	return Vector2(p.x - h.global_position.x, p.z - h.global_position.z).length() < ((1.6 if point(k - 1).distance_to(p) < 7.0 else 3.0) if ROUTE[k][0] == "planche" else 2.8) and absf(p.y - h.global_position.y) < 1.3
func _surveille(h: Heros, dt: float) -> void:
	if not h.is_on_floor() and h.etat != E.NAGE: _bas = 0.0; return
	for k in range(atteint + 1, i + 1): if _la(h, k): atteint = k
	if depart < DEPARTS.size() - 1 and atteint >= DEPARTS[depart + 1][0]: depart += 1; ratees = 0
	if atteint >= fin() and mode == "fin": mode = "attend"; niveau.histoire.fusain_suivi(self); return
	var rate: bool = h.global_position.y < point(atteint).y - 3.5
	if not rate and atteint < i and ROUTE[atteint + 1][0] == "planche" and not is_instance_valid(planches.get(atteint + 1)): rate = not (atteint == 0 and i <= 1)
	_bas = _bas + dt if rate else 0.0
	if _bas > 0.35 and h.controle: _bas = 0.0; ratees += 1; niveau.histoire.fusain_perdu(self)
func arrete() -> void:                          # il redescend à sa place et attend
	for p in planches.values(): if is_instance_valid(p): p.efface()
	planches = {}; mode = "attend"; i = 0; atteint = 0; depart = 0
	Formes.particules(niveau.lieu, global_position + Vector3.UP, CHARBON, 14, 3.0, 0.12)
	global_position = point(0); _avant = Vector3.INF
	va(E.SOL)

# ---------------------------------------------------------------- une planche dessinée au charbon
class Planche extends StaticBody3D:
	const L := 2.3
	var long := L
	var niveau
	var corps: Node3D
	var reste := -1.0          # elle attend qu'il soit parti
	var age := 0.0
	var mats := []
	func _init(w) -> void: niveau = w
	func _ready() -> void:
		collision_layer = 1; collision_mask = 0
		set_meta("matiere", "bois")
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new(); f.shape.size = Vector3(L, 0.24, long)
		f.position.y = -0.12
		add_child(f)
		corps = Formes.noeud(self)
		for k in 3:                                        # trois lattes un peu de travers, comme tracées à main levée
			var m := Formes.matiere([Color("4a4756"), Color("5b5768"), Color("403d4b")][k])
			mats.append(m)
			Formes.pose(corps, Formes.boite(Vector3(L / 3.0 - 0.05, 0.16, long + 0.10 * (k - 1))), m, Vector3((k - 1) * L / 3.0, -0.08, 0.05 * (k % 2)), Vector3.ONE, Vector3(0, 0.03 * (k - 1), 0))
		var clair := Formes.matiere(Color("b9b4c6"), 0.0, false)
		for k in 5 if long < 3.0 else 12:                  # les hachures
			Formes.pose(corps, Formes.boite(Vector3(0.05, 0.02, 0.62)), clair, Vector3(-0.8 + 0.4 * (k % 5), 0.006, 0.4 * (long - 1.2) * sin(k * 2.1)), Vector3.ONE, Vector3(0, 0.5, 0))
		corps.scale = Vector3(0.05, 1, 0.05)
		create_tween().tween_property(corps, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Formes.particules(niveau.lieu, global_position, CHARBON, 8, 2.5, 0.09)
	func compte(s: float) -> void: if reste < 0.0: reste = s * Jeu.large()
	func _physics_process(dt: float) -> void:
		age += dt
		if reste < 0.0 or Course.suspendu(niveau): return
		reste -= dt
		if reste < 2.2:                                    # elle tremble avant de partir
			corps.position = Vector3(0.05 * sin(age * 47.0), 0.03 * sin(age * 39.0), 0.0) * (1.0 - reste / 2.2)
			for k in 3: corps.get_child(k).scale.x = clampf(0.35 + reste * 0.5, 0.35, 1.0)
		if reste <= 0.0: efface()
	func efface() -> void:
		if is_queued_for_deletion(): return
		for k in 2: Formes.particules(niveau.lieu, global_position + Vector3(0, -0.1, 0.5 - k), CHARBON if k else Color("8f8a9e"), 10, 2.0, 0.11)
		if niveau.heros.global_position.distance_to(global_position) < 14.0: Jeu.son("splotch", 0.7, 0.35)
		queue_free()
