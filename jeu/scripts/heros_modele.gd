extends Node3D
# Les animations d'Ocre : tout est calculé (pas de fichier d'animation). Le corps vient de outils/personnages.py.
# Il regarde vers +z ; l'origine est aux pieds. Chaque état donne une pose visée ; des ressorts l'y emmènent (d'où les
# petits dépassements), puis les mains vont se poser sur le manche du pinceau (cinématique inverse).

class Ressort:
	var x := Vector3.ZERO
	var v := Vector3.ZERO
	func pas(but: Vector3, w: float, z: float, dt: float) -> Vector3:
		v += ((but - x) * w * w - v * 2.0 * z * w) * dt
		x += v * dt
		return x

var peau := Corps.new("ocre", true)
var pinceau := Corps.new("pinceau", true)
var os := {}
var corps: Corps.Os        # tourne sur lui-même pour les saltos (pivot au centre)
var bassin: Corps.Os
var torse: Corps.Os
var tete: Corps.Os
var bras: Array[Corps.Os] = []
var avbras: Array[Corps.Os] = []
var paume: Array[Corps.Os] = []
var cuisse: Array[Corps.Os] = []
var tibia: Array[Corps.Os] = []
var pied: Array[Corps.Os] = []
var foulard: Array[Corps.Os] = []
var phase := 0.0
var rival := false          # c'est Fusain : il regarde Ocre, et ne s'habille pas au marché
var geste := ""             # une pose demandée par l'histoire : "dort", "salue", "surpris", "triste", "assis"
var tirage := 0.0           # (geste "tire" : la corde de la cloche, de 1 à 0)
var _r := {}                # un ressort par os
var _ecrase := 1.0
var _bas_y := -0.28
var _dort := false
var _corps_y := 0.8
# le pinceau
const JAMBE := 0.62         # ses jambes sont courtes : le bassin descend d'autant moins
var tenue := 0.0            # combien de temps il le garde encore en main
var _gratte := 0.0                        # le coup de couteau à palette (Sépia) : le temps qui reste
var couteau: Node3D
var _sorti := 0.0           # 0 : dans le dos ; 1 : en main
var _w := [0.0, 0.0]        # la force avec laquelle chaque main tient le manche
var _balai := 0.0
var _teinte := Color("d98f35")
var ruban := Ruban.new()
# ce qui réagit
var _choc := 0.0; var _choc_v := 0.0      # l'enfoncement à l'atterrissage
var _vy_avant := 0.0
var _cap_avant := 0.0
var _penche := 0.0                        # dans les virages
var _dans := 0.0                          # dans le wagonnet : il se penche avec lui
var _elan := 0.0                          # à l'accélération et au freinage
var _v_avant := 0.0
var _vel := Vector3.ZERO
var _repos := 0.0                         # depuis combien de temps il ne fait rien
var _regard := Vector2.ZERO
var _cherche := 0.0
var _vers_quoi := Vector2.ZERO
var _bord := false

func _a_lui(c: Corps) -> Corps:                        # Ocre est le seul à garder ses couleurs quand le monde perd les siennes
	c.a_ocre = not rival
	return c
func _ready() -> void:
	_a_lui(peau); _a_lui(pinceau)
	add_child(peau)
	os = peau.os
	corps = os["corps"]; bassin = os["bassin"]; torse = os["torse"]; tete = os["tete"]
	for c in ["G", "D"]:
		bras.append(os["bras" + c]); avbras.append(os["avbras" + c]); paume.append(os["main" + c])
		cuisse.append(os["cuisse" + c]); tibia.append(os["tibia" + c]); pied.append(os["pied" + c])
	for i in 3: foulard.append(os["foulard%d" % i])
	for n in os: _r[n] = Ressort.new()
	peau.sk.add_child(pinceau)
	ruban.top_level = true
	add_child(ruban)
	add_child(compas)
	habille()

# les tenues achetées au marché : on échange des teintes
const TENUES := {"beret": ["f2553d", "c23c2a"], "blouse": ["2ba3ac", "1e858f"]}
func habille(porte = null) -> void:                    # porte : ce qu'il a sur lui (sinon, ce que dit la partie)
	if rival: return
	var p: Dictionary = Jeu.partie["porte"] if porte == null else porte
	prend(p.get("pinceau", ""))
	_chapeau(p.get("chapeau", ""))
	var de := PackedVector3Array(); var en := PackedVector3Array()
	for k in TENUES:
		var c: String = p.get(k, "")
		if c == "": continue
		for i in 2:
			var a := Color(TENUES[k][i])
			var b := (Color.from_hsv(fmod(_arc, 1.0), 0.62, 0.95) if c == "arc" else Color(c)).darkened(0.20 * i)
			de.append(Vector3(a.r, a.g, a.b)); en.append(Vector3(b.r, b.g, b.b))
	var n := de.size()
	de.resize(4); en.resize(4)
	for m in peau.matieres:
		m.set_shader_parameter("de", de); m.set_shader_parameter("en", en); m.set_shader_parameter("echanges", n)

var _arc := 0.0                                        # la blouse arc-en-ciel : sa teinte tourne tout doucement
var _arc_t := 0.0
func _process(dt: float) -> void:
	if rival or Jeu.partie["porte"].get("blouse", "") != "arc": return
	_arc += dt * 0.09
	_arc_t -= dt
	if _arc_t > 0.0: return
	_arc_t = 0.1
	var a := Color(TENUES["blouse"][0])
	for m in peau.matieres:
		var en: PackedVector3Array = m.get_shader_parameter("en")
		var de: PackedVector3Array = m.get_shader_parameter("de")
		for i in de.size() - 1:
			if not de[i].is_equal_approx(Vector3(a.r, a.g, a.b)): continue
			for k in 2:
				var b := Color.from_hsv(fmod(_arc, 1.0), 0.62, 0.95).darkened(0.20 * k)
				en[i + k] = Vector3(b.r, b.g, b.b)
			m.set_shader_parameter("en", en)
			break

var _pinceau := ""
func prend(n: String) -> void:                         # un autre pinceau de la collection (scripts/pinceaux.gd)
	if n == _pinceau or not Pinceaux.TOUS.has(n): return
	_pinceau = n
	var tr := pinceau.transform
	var vu := pinceau.visible
	pinceau.queue_free()
	pinceau = _a_lui(Corps.new(Pinceaux.modele(n), true))
	peau.sk.add_child(pinceau)
	pinceau.transform = tr
	pinceau.visible = vu
	manche = []

# un chapeau remplace le béret : celui de papier (huit cocottes attrapées dans le Livre animé) est plié ici, les autres sont sculptés
var chapeau: BoneAttachment3D
var _couvre := ""
func _chapeau(n: String) -> void:
	os["beret"].sk.set_bone_pose_scale(os["beret"].i, Vector3.ONE * (0.01 if n != "" else 1.0))
	if n != "" and n != _couvre:
		if chapeau: chapeau.queue_free()
		_couvre = n
		chapeau = BoneAttachment3D.new()
		chapeau.bone_idx = os["tete"].i
		peau.sk.add_child(chapeau)
		if n != "papier":
			var c := _a_lui(Corps.new("chapeau_" + n, true))
			c.position = -peau.sk.get_bone_global_rest(os["tete"].i).origin
			chapeau.add_child(c)
			chapeau.visible = true
			return
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var haut := Vector3(0.03, 0.52, 0)
		var tour: Array[Vector3] = []
		for i in 12: tour.append(Vector3(cos(TAU * i / 12) * 0.40, 0.0, sin(TAU * i / 12) * 0.27))
		for i in 12:
			var a := tour[i]; var b := tour[(i + 1) % 12]
			var a2 := a * 1.14 + Vector3.UP * (0.15 - 0.05 * absf(cos(TAU * i / 12))); var b2 := b * 1.14 + Vector3.UP * (0.15 - 0.05 * absf(cos(TAU * (i + 1) / 12)))
			for q in [[a, b, haut], [a, a2, b2], [a, b2, b]]:
				for k in [q, [q[0], q[2], q[1]]]:
					var no: Vector3 = (k[2] - k[0]).cross(k[1] - k[0]).normalized()
					for v in k: st.set_normal(no); st.add_vertex(v + no * 0.006)
		Formes.pose(chapeau, st.commit(), Formes.matiere(Color("f6eeda")), Vector3(0, 0.36, -0.02), Vector3.ONE, Vector3(-0.10, 0, 0.06))
	if chapeau: chapeau.visible = n != ""

# --- le visage : une expression pour chaque moment (scripts/mines.gd). L'histoire passe avant le reste.
var mines: Mines
var humeur := ""            # demandée par une scène, ou par ce qu'on lui dit : "triste", "emerveille", "pensif"...
var humeur_scene := ""      # (celle qui dure toute la scène ; ce qu'on lui dit passe par-dessus)
var _humeur_t := 0.0        # (le temps qu'il reste à une petite expression, hors des scènes)
var _souffle := 0.0
func montre(m: String, duree := 1.6) -> void:            # une expression, un instant
	humeur = m; _humeur_t = duree
func _mine(h, dt: float) -> void:
	if mines == null or mines.peau != peau: mines = Mines.new(peau)
	if _humeur_t > 0.0:
		_humeur_t -= dt
		if _humeur_t <= 0.0: humeur = ""
	_souffle += dt
	var m := _quelle(h)
	var plus := {}
	if m == "fatigue": plus = {"bouche": 0.16 + 0.16 * sin(_souffle * 4.2)}        # il est essoufflé
	mines.vers(m, _regard, dt, plus)
	peau.dort = geste == "dort"
func _quelle(h) -> String:
	match geste:
		"surpris": return humeur if humeur != "" else humeur_scene if humeur_scene != "" else "surpris"
		"triste": return "triste"
		"tire": return "effort"
		"salue": return humeur if humeur != "" else "rit"
	if h.etat == Heros.E.BLESSE: return "aie"
	if humeur != "": return humeur
	if humeur_scene != "": return humeur_scene
	match h.etat:
		Heros.E.FIGE: return "emerveille" if h.t < 1.0 else "rit"
		Heros.E.PILON, Heros.E.AVION: return "fonce"
		Heros.E.PILON_SOL: return "effort"
		Heros.E.NAGE: return "apnee" if h.niveau and h.niveau.eau_a(h.global_position) - h.global_position.y > 1.30 else "content"
		Heros.E.CORNICHE, Heros.E.GRIMPE: return "effort"
		Heros.E.WAGON: return "content" if not h.wagon or absf(h.wagon.v) < 6.0 else ("emerveille" if h.wagon.hy > 0.35 or h.wagon.tangente().y * h.wagon.v < -1.4 else "rit")
		Heros.E.COMPAS, Heros.E.VENT: return "leger"
		Heros.E.GLISSE: return "leger"
		Heros.E.AIR:
			if h.vy < -14.0: return "peur"
			if h.figure in ["triple", "long", "haut", "plane", "vert"]: return "leger"
	if h is Heros and h.fixe_t > 0.0: return "apnee" if h.fixe_t > h.FIXER * 0.55 else "oh"      # il gonfle les joues, et il souffle
	if h.coup > 0.0 or _gratte > 0.0: return "fonce"
	if h.peint: return "applique"
	if _bord: return "inquiet"
	if h.vie == 1 and h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.ASSIS]: return "fatigue"
	if h.etat == Heros.E.ASSIS or geste == "assis": return "content"
	if geste == "tient": return "emerveille"
	if _pose == "etire": return "baille"
	if _pose in ["jongle", "beret"]: return "content"
	if _repos > 26.0: return "pensif" if fmod(_repos, 14.0) < 6.0 else "calme"
	if _vers_quoi != Vector2.ZERO: return "curieux"
	return "calme"

# --- la cinématique inverse : la main c va en « cible », le coude pointe vers « coude » (repère du squelette)
var compas := Compas.new()
func main_ici(c: int) -> Vector3: return peau.get_global_transform_interpolated() * _main_ou(c)      # où est cette main, dans le monde
func _au_compas(h, tour_x: float, dt: float) -> void:   # les deux mains au bout de la jambe à la mine
	var pris: bool = h.etat == Heros.E.COMPAS and is_instance_valid(h.anneau)
	if not pris: compas.suit(false, Vector3.ZERO, Vector3.ZERO, Vector3.UP, dt); return
	var b := Basis(Vector3.RIGHT, tour_x)
	for i in 2: _tend(i, Vector3(0, 0.8, 0) + b * Vector3(0.045 - 0.09 * i, h.COMPAS_BRAS, 0.10), b * Vector3(1.0 - 2.0 * i, 0.2, 0.3), 1.0)
	var m := (_main_ou(0) + _main_ou(1)) * 0.5
	compas.suit(true, h.anneau.point(), peau.global_transform * m, -h._cd - Vector3.UP * 0.2, dt)

func gratte() -> void:
	_gratte = GRATTE
	tenue = 0.0
const GRATTE := 0.36
func _pose_couteau(dt: float) -> void:                   # il ne sort que le temps du geste
	_gratte = maxf(0.0, _gratte - dt)
	if _gratte <= 0.0:
		if couteau: couteau.visible = false
		return
	if couteau == null:
		couteau = Formes.noeud(self)
		Formes.pose(couteau, Formes.gelule(0.035, 0.24), Formes.matiere(Color("a5502f")), Vector3(0, 0.02, 0))
		Formes.pose(couteau, Formes.cylindre(0.014, 0.014, 0.12, 6), Formes.matiere(Color("d9c08a")), Vector3(0, 0.18, 0))
		Formes.pose(couteau, Formes.boule(0.5), Formes.matiere(Color("dfe6ee"), 0.25), Vector3(0, 0.37, 0), Vector3(0.13, 0.36, 0.02))
	couteau.visible = true
	var q := smoothstep(0.0, 0.75, 1.0 - _gratte / GRATTE)
	couteau.transform = _tige(_main_ou(1), Vector3(lerpf(-0.7, 0.7, q), 0.15, 0.9), 0.0)

# le flacon de Fusain : un petit pot de verre et ses deux tuyaux en coude ; Ocre le porte à sa bouche, et souffle
var flacon: Node3D
var _flacon_w := 0.0
func _pose_flacon(h, dt: float) -> void:
	var on: bool = h is Heros and h.fixe_t > 0.0
	_flacon_w = move_toward(_flacon_w, 1.0 if on else 0.0, dt * 7.0)
	if _flacon_w <= 0.0:
		if flacon: flacon.visible = false
		return
	if flacon == null:
		flacon = Formes.noeud(self)
		var fer := Formes.matiere(Color("c9b27a"), 0.1)
		Formes.pose(flacon, Formes.tour([Vector2(0.0, -0.13), Vector2(0.075, -0.13), Vector2(0.085, -0.10), Vector2(0.085, 0.0), Vector2(0.04, 0.045), Vector2(0.04, 0.075), Vector2(0.0, 0.075)], 14), Formes.matiere(Color("b7783a"), 0.12))
		Formes.pose(flacon, Formes.boite(Vector3(0.115, 0.08, 0.004)), Formes.matiere(Color("f5ecd6")), Vector3(0, -0.06, 0.086))
		Formes.pose(flacon, Formes.cylindre(0.012, 0.012, 0.10, 8), fer, Vector3(0, 0.12, 0))
		Formes.pose(flacon, Formes.cylindre(0.012, 0.012, 0.15, 8), fer, Vector3(0, 0.165, -0.07), Vector3.ONE, Vector3(PI / 2, 0, 0))
	flacon.visible = true
	var tt := peau.sk.get_bone_global_pose(os["tete"].i)
	var bouche := tt * Vector3(0, 0.155, 0.36)
	var m := bouche + Vector3(0, -0.165, 0.15)               # le tuyau arrive juste devant la bouche
	flacon.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(0.05, _flacon_w)), m)
	for i in 2: _tend(i, m + Vector3(0.095 - 0.19 * i, -0.04, 0.0), Vector3(1.0 - 2.0 * i, -0.4, 0.1), _flacon_w)

func _tend(c: int, cible: Vector3, coude: Vector3, w: float) -> void:
	if w < 0.01: return
	var sk := peau.sk
	var b := bras[c]; var a := avbras[c]
	var p := sk.get_bone_global_pose(sk.get_bone_parent(b.i))
	var s := p * b.repos
	var l1 := a.repos.length()
	var r2 := paume[c].repos + Vector3(0, -0.045, 0)
	var l2 := r2.length()
	var d := cible - s
	var n := clampf(d.length(), 0.08, l1 + l2 - 0.002)
	var u := d.normalized()
	var ca := clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0)
	var pole := (coude - u * coude.dot(u)).normalized()
	var e := u * l1 * ca + pole * l1 * sqrt(1.0 - ca * ca)
	var q1 := Quaternion(a.repos.normalized(), (p.basis.inverse() * e.normalized()).normalized())
	sk.set_bone_pose_rotation(b.i, Quaternion.from_euler(b.rotation).slerp(q1, w))
	var g := p.basis * Basis(q1)
	var q2 := Quaternion(r2.normalized(), (g.inverse() * (u * n - e).normalized()).normalized())
	sk.set_bone_pose_rotation(a.i, Quaternion.from_euler(a.rotation).slerp(q2, w))

func _main_ou(c: int) -> Vector3: return peau.sk.get_bone_global_pose(paume[c].i) * Vector3(0, -0.045, 0.02)

# le pinceau tenu en m, la touffe dans la direction y ; « prise » : où la main tient le manche
static func _tige(m: Vector3, y: Vector3, prise: float) -> Transform3D:
	y = y.normalized()
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(0, 1, 0)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), m - y * prise)
const POINTE := 0.86
func pointe() -> Vector3: return pinceau.global_transform * Vector3(0, POINTE, 0)

# --- le corps, en gros : des oeufs accrochés aux os (centre dans le repère de l'os, rayons). Le pinceau n'a pas le droit d'y entrer.
const OEUFS := {"tete": [Vector3(0, 0.30, 0.01), Vector3(0.36, 0.31, 0.33)], "nuque": [Vector3(0, 0.06, 0.03), Vector3(0.37, 0.26, 0.16)], "beret": [Vector3(-0.045, 0.07, -0.03), Vector3(0.36, 0.19, 0.34)],
	"torse": [Vector3(0, 0.17, 0.01), Vector3(0.19, 0.26, 0.20)], "piedG": [Vector3(0.01, 0.0, 0.05), Vector3(0.09, 0.075, 0.14)], "piedD": [Vector3(-0.01, 0.0, 0.05), Vector3(0.09, 0.075, 0.14)]}
var manche := []                          # le long du pinceau : où, quelle épaisseur (mesurées sur le modèle : une plume n'est pas une craie)
static var _manches := {}
static func mesure(n: String) -> Array:
	if not _manches.has(n):
		var r := {}
		var m: Mesh = Corps.charger(n)["mesh"]
		for s in m.get_surface_count():
			for v in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var k := roundi(v.y / 0.12)
				r[k] = maxf(r.get(k, 0.0), Vector2(v.x, v.z).length())
		var l := []
		for k in range(r.keys().min(), r.keys().max() + 1): l.append([k * 0.12, clampf(r.get(k, 0.03) * 0.9, 0.025, 0.16)])
		_manches[n] = l
	return _manches[n]
# de combien le pinceau, tenu en tr, entre dans chaque partie : {partie: [profondeur, où sur le manche, vers où le pousser]}
func dedans(tr: Transform3D) -> Dictionary:
	var r := {}
	for n in OEUFS:
		if not os.has(n) or n == "beret" and chapeau and chapeau.visible: continue
		var b: Transform3D = peau.sk.get_bone_global_pose(os[n].i)
		if n == "beret": b = peau.sk.get_bone_global_pose(os["tete"].i) * Transform3D(b.basis.orthonormalized(), os["beret"].repos)
		var inv := b.affine_inverse()
		if manche.is_empty(): manche = mesure(Pinceaux.modele(_pinceau))
		for q in manche:
			var l: Vector3 = inv * (tr * Vector3(0, q[0], 0)) - OEUFS[n][0]
			var ray: Vector3 = OEUFS[n][1] + Vector3.ONE * q[1]
			var u := l / ray
			var d := u.length()
			if d >= 1.0: continue
			var f: float = (1.0 - d) * minf(ray.x, minf(ray.y, ray.z))
			if not r.has(n) or f > r[n][0]: r[n] = [f, q[0], (b.basis * (u / ray)).normalized()]
	return r

# --- ce qui l'intéresse : quelqu'un, un éclat, une tache
func _observe(h) -> Vector2:
	var m := Vector2.ZERO; var best := 7.0
	for g in ["pantins", "enfants", "taches", "eclats", "petite"] if not rival else ["heros"]:
		for x in h.get_tree().get_nodes_in_group(g):
			if x.is_queued_for_deletion() or not x.is_visible_in_tree() or x.get("actif") == false: continue
			var d: Vector3 = x.global_position + Vector3.UP * (1.1 if g in ["pantins", "heros"] else 0.3) - h.global_position - Vector3.UP * 1.2
			var l := d.length()
			if l > best: continue
			var a := angle_difference(h.cap, atan2(d.x, d.z))
			if absf(a) > 1.9: continue
			best = l
			m = Vector2(clampf(a, -1.05, 1.05), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.5))
	return m

# --- au bord du vide : rien sous la pointe des pieds
func _au_bord(h) -> bool:
	var p: Vector3 = h.global_position + Vector3.UP * 0.3
	return h._rayon(p + h.avant() * 0.42, p + h.avant() * 0.42 + Vector3.DOWN * 1.6).is_empty() and h._rayon(p + h.avant() * 0.75, p + h.avant() * 0.75 + Vector3.DOWN * 1.6).is_empty()

func anime(h, dt: float) -> void:
	const E = Heros.E
	var tps := Time.get_ticks_msec() * 0.001
	# --- ce qui a changé depuis la dernière image
	var vel: Vector3 = Basis(Vector3.UP, h.cap).inverse() * h.velocity
	var acc := (vel - _vel) / maxf(dt, 0.001)
	_vel = vel
	var vire := angle_difference(_cap_avant, h.cap) / maxf(dt, 0.001)
	_cap_avant = h.cap
	_penche = lerpf(_penche, clampf(vire * h.v * 0.0085, -0.34, 0.34) if h.etat == E.SOL else 0.0, 1.0 - exp(-9.0 * dt))
	_elan = lerpf(_elan, clampf((h.v - _v_avant) / maxf(dt, 0.001) * 0.008, -0.30, 0.26) if h.etat == E.SOL else 0.0, 1.0 - exp(-10.0 * dt))
	_v_avant = h.v
	if h.etat in [E.SOL, E.BAS] and _vy_avant < -3.0: _choc_v = -clampf(-_vy_avant, 4.0, 30.0) * 0.33
	_vy_avant = h.vy if h.etat == E.AIR else 0.0
	_choc_v += (-_choc * 420.0 - _choc_v * 25.0) * dt
	_choc = clampf(_choc + _choc_v * dt, -0.26, 0.04)
	var calme: bool = h.etat == E.SOL and h.v < 0.3 and geste == "" and not h.peint and h.coup <= 0.0
	_repos = _repos + dt if calme else 0.0
	_cherche -= dt
	if _cherche <= 0.0:
		_cherche = 0.25
		_vers_quoi = _observe(h) if h.etat in [E.SOL, E.BAS] and geste == "" else Vector2.ZERO
		_bord = calme and _au_bord(h)
	# --- la pose visée (bras 0 = gauche, 1 = droit ; x négatif = vers l'avant)
	var bx := [0.0, 0.0]; var bz := [0.16, -0.16]; var ax := [-0.30, -0.30]; var az := [0.0, 0.0]
	var cx := [0.0, 0.0]; var gx := [0.05, 0.05]; var cz := [0.03, -0.03]; var px := [0.0, 0.0]
	var tor := Vector3.ZERO; var tet := Vector3.ZERO; var bas := Vector3.ZERO; var bas_y := -0.28
	var tour_x := 0.0; var tour_y := 0.0; var saute_y := 0.0; var direct := false
	var mode := ""                              # ce qu'il fait du pinceau : porte, peint, frappe, brandit, jongle
	var vif_bras := 24.0; var vif_jambes := 30.0
	var vitesse: float = h.v
	match h.etat:
		E.SOL:
			var u := clampf(vitesse / Heros.V_MAX, 0.0, 1.25)
			phase += vitesse * dt * 1.72
			var s := sin(phase); var c := cos(phase)
			if h.derape > 0.0:
				tor = Vector3(-0.42, 0.25, 0); cx = [-1.05, -0.35]; gx = [0.45, 0.30]; px = [-0.35, -0.2]; bx = [-1.1, 0.7]; bz = [0.9, -0.9]; bas_y = -0.37; tet.x = 0.15
			elif vitesse > 0.3:
				var a := 0.42 + 0.62 * u                                # l'amplitude des jambes
				for i in 2:
					var q := s if i == 0 else -s                        # cette jambe-ci est devant quand q > 0
					var avance := c if i == 0 else -c                   # ... et elle avance quand c'est positif
					cx[i] = -q * a - 0.16 * u
					gx[i] = 0.10 + 0.12 * u + maxf(0.0, avance) * (0.75 + 1.05 * u) + maxf(0.0, -q) * 0.35 * u
					px[i] = maxf(0.0, -q) * (0.35 + 0.5 * u) - maxf(0.0, q) * 0.30
					bx[i] = q * (0.35 + 0.85 * u) + 0.10 * u
					ax[i] = -0.35 - 1.15 * u - maxf(0.0, -q) * 0.35 * u
					bz[i] = (0.16 + 0.10 * u) * (1.0 if i == 0 else -1.0)
				bas = Vector3(0.05 * u, -0.20 * s * minf(1.0, u + 0.35), 0.05 * c * u)
				tor = Vector3(0.05 + 0.24 * u, 0.36 * s * minf(1.0, u + 0.3), -0.04 * c * u)
				tet = Vector3(-0.20 * u, -0.16 * s * u, 0.0)
				bas_y = -0.285 + 0.062 * u * s * s - 0.030 * u - 0.012 * (1.0 - u) * c * c
			else:
				var r := sin(tps * 2.1); var l := sin(tps * 0.55)
				tor = Vector3(0.025 * r, 0.03 * l, -0.03 * l); bas = Vector3(0, -0.05 * l, 0.045 * l); bas_y = -0.292 + 0.006 * r
				cz = [0.05 - 0.045 * l, -0.05 - 0.045 * l]; bz = [0.20 + 0.03 * r, -0.20 - 0.03 * r]; bx = [0.05, 0.05]
				ax = [-0.38, -0.38]; tet = Vector3(-0.02 * r, 0.30 * sin(tps * 0.6) * smoothstep(1.5, 3.0, _repos), 0.05 * l)
				if _bord:                                                # il se rattrape
					var g := tps * 11.0
					tor = Vector3(-0.22 + 0.10 * sin(g * 0.5), 0, 0.10 * sin(g * 0.37)); bx = [-1.5 + 1.0 * sin(g), -1.5 - 1.0 * sin(g)]; bz = [1.1 + 0.3 * cos(g), -1.1 - 0.3 * cos(g)]; ax = [-0.2, -0.2]
					cx = [0.12, -0.35 - 0.2 * sin(g * 0.5)]; gx = [0.2, 0.5]; px = [0.25, 0.1]; bas_y = -0.31; tet = Vector3(0.45, 0, 0); _repos = 0.0
				elif _vers_quoi == Vector2.ZERO and not h.niveau.histoire.scene: mode = _s_occupe(tps, bx, bz, ax, cx, gx, cz)
				match _pose:
					"beret": tet = Vector3(0.10, 0.0, -0.18 + 0.06 * sin(tps * 9.0)); tor.z = 0.05
					"etire": tor = Vector3(-0.22, 0, 0.12 * sin(tps * 2.0)); tet.x = -0.35; bas_y = -0.27; px = [0.25, 0.25]
					"assis": bas_y = -0.64; tor = Vector3(-0.10, 0, 0); tet = Vector3(-0.22 + 0.05 * r, 0.25 * l, 0.06 * l)
					"jongle": tet = Vector3(-0.12, -0.35, 0)
			tor.z -= _penche; bas.z -= _penche * 0.5; tet.z += _penche * 0.6; tor.x += _elan; bas.x += _elan * 0.3
		E.BAS:
			phase += vitesse * dt * 2.3
			var s := sin(phase)
			cx = [-1.42 + s * 0.34, -1.42 - s * 0.34]; gx = [2.0, 2.0]; px = [-0.45, -0.45]; bas_y = -0.50; tor = Vector3(0.52, 0.12 * s, 0); tet.x = -0.45
			bx = [-0.75 - 0.3 * s, -0.75 + 0.3 * s]; bz = [0.35, -0.35]; ax = [-0.9, -0.9]
		E.AIR:
			var p: float = h.t
			match h.figure:
				"saut", "tombe":
					var m: bool = h.vy > 0.0
					var f := clampf(-h.vy / 22.0, 0.0, 1.0)             # plus il tombe, plus il bat des bras
					if m: bx = [-2.55, 0.65]; bz = [0.30, -0.55]; ax = [-0.25, -1.0]; cx = [-1.75, 0.55]; gx = [1.75, 0.75]; px = [0.35, 0.9]; tor = Vector3(0.05, -0.22, 0)
					else:
						bx = [-1.5 + 0.7 * f * sin(p * 26.0), -1.5 - 0.7 * f * sin(p * 26.0)]; bz = [1.0, -1.0]; ax = [-0.35, -0.35]; cx = [-0.95 - 0.25 * f * sin(p * 21.0), 0.25 + 0.25 * f * sin(p * 21.0)]; gx = [1.05, 0.75]; px = [0.2, 0.5]; tor.x = 0.12; tet.x = 0.22
				"double":
					var q := smoothstep(0.0, 0.42, p)
					tour_y = q * TAU if q < 1.0 else 0.0; direct = q < 1.0
					bx = [-2.7, -2.7] if h.vy > 0.0 else [-1.4, -1.4]; bz = [0.35, -0.35] if h.vy > 0.0 else [1.0, -1.0]; cx = [-1.1, 0.65]; gx = [1.7, 1.25]; px = [0.6, 0.8]
				"triple":
					var q := clampf((p - 0.06) / 0.62, 0.0, 1.0)               # une seule pirouette, bien ronde : c'est le plus beau de ses sauts
					tour_x = smoothstep(0.0, 1.0, q) * TAU; direct = q < 1.0
					if q < 1.0: cx = [-1.9, -1.9]; gx = [2.1, 2.1]; bx = [-1.3, -1.3]; ax = [-1.5, -1.5]; tor.x = 0.6; tet.x = 0.3
					else: bx = [-2.7 + 0.2 * sin(p * 14.0), -2.7 - 0.2 * sin(p * 14.0)]; bz = [0.9, -0.9]; cx = [-0.4, 0.35]; gx = [0.5, 0.7]; px = [0.6, 0.6]; cz = [0.25, -0.25]
				"plane":
					var b := sin(p * 3.6)
					bx = [-3.05, -3.05]; ax = [-0.12, -0.12]; bz = [0.10, -0.10]; tor = Vector3(0.10 + clampf(vel.z * 0.02, -0.1, 0.25), 0, 0.06 * b); tet.x = -0.25
					cx = [-0.40 + 0.26 * b, -0.15 - 0.26 * b]; gx = [0.55 + 0.2 * b, 0.75 - 0.2 * b]; px = [0.6, 0.6]
				"vert":
					var q := clampf(p / 0.7, 0.0, 1.0)
					bx = [-2.7, -2.7]; bz = [0.8, -0.8]; cx = [-0.2, 0.25]; cz = [0.3, -0.3]; px = [0.7, 0.7]; tour_y = smoothstep(0.0, 1.0, q) * TAU if q < 1.0 else 0.0; direct = q < 1.0
				"haut":
					bx = [-3.0, -3.0]; cx = [0.1, 0.1]; bz = [0.1, -0.1]; px = [0.8, 0.8]
				"arriere":                                                # le saut accroupi : un ressort. Il s'étire de tout son long, puis il s'ouvre pour descendre
					if h.vy > 0.0:
						var q := smoothstep(0.10, 0.45, p)
						bx = [-3.0, -3.0]; bz = [0.16, -0.16]; ax = [-0.05, -0.05]; tor.x = lerpf(0.10, -0.16, q); tet.x = lerpf(-0.15, -0.42, q)
						cx = [lerpf(0.15, -0.95, q), lerpf(0.15, -0.55, q)]; gx = [lerpf(0.05, 1.45, q), lerpf(0.05, 1.05, q)]; px = [0.8, 0.8]; tour_x = -0.10 * q
					else: bx = [-1.75, -1.75]; bz = [1.05, -1.05]; ax = [-0.25, -0.25]; cx = [-0.55, -0.05]; gx = [0.75, 0.45]; px = [0.3, 0.4]; tor.x = 0.10; tet.x = 0.22
				"cote":                                                   # le demi-tour sauté : il pivote en montant
					var q := clampf(p / 0.36, 0.0, 1.0)
					tour_y = PI * (1.0 - smoothstep(0.0, 1.0, q)); direct = q < 1.0
					if h.vy > 0.0: bx = [-2.7, -1.2]; bz = [0.45, -1.0]; cx = [-1.25, 0.25]; gx = [1.55, 0.9]; px = [0.5, 0.8]; tor.z = 0.10
					else: bx = [-1.6, -1.6]; bz = [1.0, -1.0]; cx = [-0.5, -0.1]; gx = [0.7, 0.5]
				"long":
					tor.x = 0.95; tet.x = -0.7; bx = [-2.6, -2.6]; bz = [0.25, -0.25]; ax = [-0.05, -0.05]; cx = [0.65, 0.95]; gx = [0.30, 0.25]; px = [0.8, 0.8]; bas_y = -0.2
				"mur":
					bx = [-1.8, 0.7]; bz = [0.5, -0.9]; cx = [-1.2, 0.5]; gx = [1.5, 0.3]; tor = Vector3(0.15, 0.3, 0); px = [0.4, 0.8]
				"roulade":
					var q := clampf(p / 0.4, 0.0, 1.0)
					tour_x = q * TAU; direct = q < 1.0
					cx = [-1.8, -1.8]; gx = [2.0, 2.0]; bx = [-1.0, -1.0]; tor.x = 0.7
			if h._colle:
				tor.x = -0.1; bx = [-2.6, -2.6]; bz = [0.5, -0.5]; cx = [-1.1, -0.4]; gx = [1.5, 1.0]; px = [-0.3, -0.3]; tet = Vector3(-0.2, 0.7, 0); tour_x = 0.0; tour_y = 0.0; direct = false
		E.AVION:
			tour_x = 1.35 - clampf(h.vy, -6, 6) * 0.05; bx = [-2.95, -2.95]; ax = [0, 0]; bz = [0.12, -0.12]; cx = [0.18, -0.12]; gx = [0.15, 0.25]; px = [0.9, 0.9]; tet.x = -0.8
		E.VENT:                                                          # à plat ventre dans le vent, les bras écartés comme des ailes
			var b := sin(tps * 2.3)
			tour_x = 1.30 - clampf(h.vy, -8, 8) * 0.06; bx = [-0.5, -0.5]; bz = [1.55 + 0.12 * b, -1.55 + 0.12 * b]; ax = [-0.05, -0.05]; cx = [0.12 + 0.10 * b, 0.12 - 0.10 * b]; gx = [0.2, 0.3]; px = [0.9, 0.9]; tet.x = -0.85; tor.z = 0.12 * b
		E.COMPAS:                                                        # pendu au compas : le corps est dans la ligne, les jambes suivent l'élan
			var w: float = clampf(h._cw * 0.30, -1.0, 1.0)
			tour_x = -h._ca; direct = true
			bx = [-2.95, -2.95]; bz = [0.10, -0.10]; ax = [-0.15, -0.15]
			cx = [-0.35 - 0.75 * w, 0.10 - 0.80 * w]; gx = [0.55 + 0.5 * maxf(0.0, -w), 0.85 + 0.4 * maxf(0.0, -w)]; px = [0.5, 0.7]; cz = [0.06, -0.06]
			tor = Vector3(0.10 - 0.18 * w, 0, 0); tet.x = -0.25 + 0.30 * w + 0.35 * h._ca; vif_jambes = 14.0
		E.GLISSE:
			tour_x = 1.5; bx = [-2.95, -2.95]; ax = [0, 0]; cx = [0.1 + 0.08 * sin(h.t * 14.0), 0.1 - 0.08 * sin(h.t * 14.0)]; gx = [0.35, 0.15]; px = [0.9, 0.9]; tet.x = -1.0; bas_y = -0.28
		E.PILON:
			var q := smoothstep(0.0, Heros.PILON_TEMPS, h.t)          # il remonte les genoux et s'assoit en l'air ; les bras s'envolent quand il tombe
			var b := sin(h.t * 22.0) * 0.12 * q
			cx = [-1.60 * q, -1.60 * q]; gx = [1.25 * q, 1.25 * q]; cz = [0.16, -0.16]; tor.x = 0.12; tet.x = 0.10; px = [0.1, 0.1]
			bx = [lerpf(-0.5, -2.5, q) + b, lerpf(-0.5, -2.5, q) - b]; bz = [0.95, -0.95]; ax = [-0.2, -0.2]
		E.PILON_SOL:
			cx = [-1.5, -1.5]; gx = [0.4, 0.4]; cz = [0.35, -0.35]; bas_y = -0.62 + 0.05 * sin(PI * clampf(h.t / 0.3, 0.0, 1.0)); bx = [0.2, 0.2]; bz = [1.0, -1.0]; tet.x = 0.14 * (1.0 - smoothstep(0.0, 0.25, h.t))
		E.CORNICHE:
			var r := sin(tps * 2.6)
			bx = [-2.95, -2.95]; bz = [0.12, -0.12]; ax = [-0.1, -0.1]; cx = [-0.25 + 0.12 * r, 0.1 - 0.12 * r]; gx = [0.5, 0.3]; px = [0.6, 0.6]; tet.x = -0.35; bas.z = 0.05 * r
			if h._monte >= 0.0: bx = [-1.0, -1.0]; bz = [0.5, -0.5]; ax = [-1.0, -1.0]; cx = [-1.6, 0.2]; gx = [1.5, 0.4]; tor.x = 0.7
		E.GRIMPE:
			phase += (absf(h.vy) + h.vh.length()) * dt * 1.7
			var s := sin(phase)
			bx = [-2.4 - 0.55 * s, -2.4 + 0.55 * s]; bz = [0.25, -0.25]; ax = [-0.5 + 0.3 * s, -0.5 - 0.3 * s]; tor.z = 0.08 * s; bas.z = -0.08 * s
			cx = [-0.95 + 0.55 * s, -0.95 - 0.55 * s]; gx = [1.4 - 0.4 * s, 1.4 + 0.4 * s]; cz = [0.35, -0.35]; tet.x = -0.35
		E.NAGE:
			var dv: float = h.vh.length() + absf(h.vy) * 0.5
			phase += (2.6 + dv * 0.75) * dt
			var k := clampf(dv / 6.0, 0.0, 1.0)
			tour_x = 0.25 + clampf(h.vh.length() / 6.4, 0, 1) * 0.95 - clampf(h.vy, -6, 6) * 0.10
			var s := sin(phase); var tire := 0.5 + 0.5 * s                # la brasse : on tend, on écarte, on ramène
			bx = [lerpf(-2.9, -1.2, tire), lerpf(-2.9, -1.2, tire)]; bz = [lerpf(0.05, 1.25, tire), lerpf(-0.05, -1.25, tire)]; ax = [lerpf(0.0, -0.9, tire), lerpf(0.0, -0.9, tire)]
			var plie := maxf(0.0, sin(phase + 0.9))
			cx = [-0.9 * plie * k + 0.12 * (1.0 - k) * s, -0.9 * plie * k - 0.12 * (1.0 - k) * s]; gx = [1.7 * plie * k + 0.3, 1.7 * plie * k + 0.3]; cz = [0.15 + 0.45 * plie, -0.15 - 0.45 * plie]; px = [0.8, 0.8]
			tet.x = -0.6 * k
		E.BLESSE:
			tour_x = -0.7; bx = [-1.7, -1.7]; bz = [1.0, -1.0]; cx = [-1.1, -0.8]; gx = [0.4, 0.7]; px = [-0.3, -0.3]; tet.x = 0.4
		E.ASSIS:                                                         # sur un banc : les pieds ne touchent pas terre, il les balance
			var q := smoothstep(0.55, 1.0, clampf(h.t / h.ASSEOIR, 0.0, 1.0))
			var u := sin(tps * 2.6); var l := sin(tps * 0.5)
			bas_y = lerpf(-0.28, -0.60, q); cx = [-1.30 * q - 0.05 * u, -1.30 * q + 0.05 * u]; gx = [(1.05 + 0.42 * u) * q, (1.05 - 0.42 * u) * q]; cz = [0.10, -0.10]
			bx = [lerpf(-0.9, 0.28, q), lerpf(-0.9, 0.28, q)]; bz = [0.42, -0.42]; ax = [-0.12, -0.12]; tor = Vector3(-0.05 + 0.02 * sin(tps * 1.9), 0, 0.03 * l); tet = Vector3(-0.06, 0.38 * l, 0.05 * l)
		E.WAGON:                                                         # assis dans le wagonnet : il se penche dans les virages, se cramponne quand ça descend
			var w: Wagonnet = h.wagon
			if w:
				var f: float = clampf(absf(w.v) / Wagonnet.VITE, 0.0, 1.0)
				var pente: float = clampf(w.tangente().y * signf(w.v), -0.35, 0.35)
				_dans = lerpf(_dans, -w._incline * 2.2, 1.0 - exp(-6.0 * dt))
				bas_y = -0.50 + 0.02 * sin(tps * 23.0) * f; bas.x = 0.0
				cx = [-1.42, -1.42]; gx = [1.30, 1.42]; cz = [0.16, -0.16]
				var leve: float = smoothstep(0.10, 0.26, -pente) * f                     # (ça descend fort : les bras en l'air !)
				bx = [lerpf(-0.75, -2.7, leve), lerpf(-0.75, -2.7, leve)]; bz = [lerpf(0.55, 0.45, leve), lerpf(-0.55, -0.45, leve)]; ax = [lerpf(-0.75, -0.2, leve), lerpf(-0.75, -0.2, leve)]
				tor = Vector3(0.16 * f - 0.10 * leve, 0, _dans); tet = Vector3(-0.10 * f, 0, -0.5 * _dans)
				if w.hy > 0.35: tor.x = -0.12; bx = [-2.5, -2.5]; bz = [0.6, -0.6]; bas_y += 0.10
				if h._coup_wagon > 0.0:
					var c: float = clampf(h._coup_wagon / 0.3, 0.0, 1.0)
					mode = "peint"; bx[1] = lerpf(-0.6, -2.4, c); ax[1] = -0.3; tor.y = 0.5 * sin(PI * c)
		E.FIGE:                                                          # un éclat ! un tour sur lui-même, et le pinceau vers le ciel
			var q := smoothstep(0.0, 0.42, h.t)
			tour_y = q * TAU if q < 1.0 else 0.0; direct = q < 1.0; saute_y = 0.42 * sin(PI * clampf(h.t / 0.42, 0.0, 1.0))
			mode = "brandit"
			bx = [-0.4, -2.9 * q]; bz = [1.15 * q, -0.20]; ax = [-1.7 * q, -0.1]; cz = [0.16, -0.16]; tet = Vector3(-0.28 * q, 0, 0.08)
			if q < 1.0: cx = [-0.7, -0.7]; gx = [1.1, 1.1]
			else: bas_y = -0.285 + 0.012 * sin(h.t * 9.0); tor.z = 0.05 * sin(h.t * 4.5)
	# --- peindre : la touffe balaie le sol devant lui
	if h.peint and h.etat in [E.SOL, E.BAS]:
		var u := clampf(vitesse / 8.0, 0.0, 1.0)
		_balai += dt * lerpf(9.0, 13.0, u)
		mode = "peint"
		var s := sin(_balai)
		tor = Vector3(lerpf(0.42, 0.40, u), -0.10 + lerpf(0.34, 0.16, u) * s, -0.05); tet = Vector3(lerpf(0.12, -0.12, u), 0.12 - 0.2 * s * (1.0 - u), 0.0)
		bx[0] = lerpf(0.35, 0.55, u) - 0.25 * s; bz[0] = lerpf(0.65, 1.05, u); ax[0] = -0.75
		if u < 0.3: cx = [-0.35, 0.18]; gx = [0.45, 0.30]; px = [-0.1, 0.1]; bas_y = -0.33
	# --- le coup de pinceau : un grand moulinet
	var q_coup := 0.0
	if h.coup > 0.0:
		mode = "frappe"
		q_coup = smoothstep(0.0, 0.72, 1.0 - h.coup / 0.32)
		var sens := 1.0 if h.coup_n == 0 else -1.0
		tor.y = lerpf(-0.95, 0.85, q_coup) * sens; tor.x = 0.22; bas.y = lerpf(-0.35, 0.35, q_coup) * sens; bx[0] = 0.5; bz[0] = 1.0; vif_bras = 48.0
		if vitesse < 2.0: cx = [-0.55, 0.40]; gx = [0.55, 0.35]; bas_y = -0.33
	if _gratte > 0.0:                                     # un grand trait de couteau, de droite à gauche
		var q := smoothstep(0.0, 0.75, 1.0 - _gratte / GRATTE)
		mode = ""
		tor.y = lerpf(-0.7, 0.75, q); tor.x = 0.16; bx[1] = lerpf(-1.9, -1.2, q); bz[1] = lerpf(-1.1, 0.35, q); ax[1] = -0.35; bx[0] = 0.4; bz[0] = 0.8; vif_bras = 46.0
	match geste:
		"dort": tour_x = -1.45; bx = [0.1, 0.1]; bz = [0.5, -0.5]; ax = [-0.2, -0.9]; cx = [-0.1, -0.5]; gx = [0.1, 0.9]; tet = Vector3(0.1, 0.4, 0); tor = Vector3(0.03 * sin(tps * 1.6), 0, 0)
		"salue": bx[1] = -2.9; bz[1] = -0.25 + sin(tps * 12.0) * 0.35; ax[1] = -0.3; tor.z = 0.06; tet.z = 0.10
		"surpris": bx = [-0.9, -0.9]; bz = [0.9, -0.9]; ax = [-1.0, -1.0]; tor.x = -0.18; tet.x = -0.1; cx = [0.1, -0.2]
		"tire":                                              # les deux mains en haut, puis il se laisse tomber de tout son poids
			var q := sin(PI * clampf(tirage, 0.0, 1.0))
			mode = ""; vif_bras = 40.0
			bx = [lerpf(-2.9, -1.3, q), lerpf(-2.9, -1.3, q)]; ax = [lerpf(-0.1, -1.3, q), lerpf(-0.1, -1.3, q)]; bz = [0.14, -0.14]
			tor.x = lerpf(-0.10, 0.34, q); tet.x = lerpf(-0.35, 0.10, q); cx = [-0.55 * q, -0.45 * q]; gx = [0.95 * q, 0.85 * q]
		"triste": tet.x = 0.4; tor.x = 0.12; bx = [0.05, 0.05]; ax = [-0.1, -0.1]
		"tient": bx = [-3.0, -3.0]; ax = [-0.12, -0.12]; bz = [0.10, -0.10]; tet.x = -0.38; tor.x = -0.06
		"assis": _assis(bx, bz, ax, cx, gx, cz); bas_y = -0.64; tor.x = -0.10
	# --- la tête suit ce qui l'intéresse
	var vu := _vers_quoi if h.etat in [E.SOL, E.BAS] and h.coup <= 0.0 and not h.peint and geste == "" else Vector2.ZERO
	if vu != Vector2.ZERO:
		var f := 1.0 if vitesse < 1.0 else 0.45
		tet.y = clampf(vu.x * 0.75, -0.8, 0.8) * f; tet.x += vu.y * 0.7 * f; tor.y += clampf(vu.x * 0.18, -0.2, 0.2) * f
	var oeil := Vector2(clampf(vu.x * 0.9, -0.9, 0.9), clampf(-vu.y, -0.7, 0.7)) if vu != Vector2.ZERO else (Vector2(sin(tps * 0.7) * 0.6, 0.0) if _repos > 0.4 else Vector2.ZERO)
	_regard = _regard.lerp(oeil, 1.0 - exp(-14.0 * dt))
	# --- l'enfoncement à l'atterrissage : le bassin descend, les genoux plient, les pieds restent au sol
	var enfonce := maxf(0.0, -_choc) if h.etat in [E.SOL, E.BAS] else 0.0
	if enfonce > 0.002:
		var a := acos(clampf(1.0 - enfonce / 0.40, -1.0, 1.0))
		for i in 2: cx[i] -= a; gx[i] += 2.0 * a; px[i] -= a; bx[i] -= 1.6 * enfonce; bz[i] += 3.0 * enfonce * (1.0 if i == 0 else -1.0)
		tor.x += 1.7 * enfonce; tet.x -= 1.0 * enfonce
	# --- de petits bras, une grosse tête : les bras s'écartent quand ils se lèvent, et ne rentrent pas dans la blouse
	for i in 2:
		var c := 1.0 if i == 0 else -1.0
		var leve := smoothstep(1.1, 2.3, -bx[i] - ax[i] * 0.45)
		bz[i] = c * maxf(bz[i] * c, lerpf(0.34, 0.92, leve))
		az[i] = -c * 0.35 * leve
	# --- on y va
	dt = minf(dt, 0.034)
	var k := 1.0 - exp(-vif_jambes * dt)
	for i in 2:
		var c: String = ["G", "D"][i]
		bras[i].rotation = _r["bras" + c].pas(Vector3(bx[i], 0, bz[i]), vif_bras, 0.72, dt)
		avbras[i].rotation = _r["avbras" + c].pas(Vector3(ax[i], 0, az[i]), vif_bras * 0.9, 0.62, dt)
		paume[i].rotation = _r["main" + c].pas(Vector3(clampf(-_r["avbras" + c].v.x * 0.05, -0.5, 0.5), 0, 0), 20.0, 0.5, dt)
		cuisse[i].vers(Vector3(cx[i], 0, cz[i]), k)
		tibia[i].vers(Vector3(gx[i], 0, 0), k)
		pied[i].vers(Vector3(px[i], 0, 0), k)
	bassin.vers(bas, k)
	torse.rotation = _r["torse"].pas(tor, 22.0 if h.coup <= 0.0 else 44.0, 0.72, dt)
	tete.rotation = _r["tete"].pas(tet, 17.0, 0.62, dt)
	_bas_y = lerpf(_bas_y, bas_y, k)
	bassin.decale = Vector3(0, (_bas_y + 0.28 - enfonce) * JAMBE, 0)
	var rx: float = corps.rotation.x
	if direct: rx = tour_x
	else:
		if absf(rx) > PI: rx = wrapf(rx, -PI, PI)
		rx = lerpf(rx, wrapf(tour_x, -PI, PI), (1.0 - exp(-18.0 * dt)) * 0.8)      # (un salto fini vaut zéro : sinon il courait après un tour entier, et n'arrêtait plus de tourner)
	corps.rotation = Vector3(rx, tour_y, 0)
	if geste == "dort" or _dort: _dort = geste == "dort"; pinceau.visible = not _dort       # (on ne dort pas sur son pinceau)
	_corps_y = lerpf(_corps_y, 0.30 if geste == "dort" else 0.8 if h.etat != E.GLISSE else 0.34, 1.0 - exp(-18.0 * dt))
	corps.decale = Vector3(0, _corps_y - 0.8 + saute_y, 0)
	_souple(h, vel, acc, dt)
	if h is Heros: _ecart_murs(h, dt)
	_tient(h, mode, q_coup, dt)
	_au_compas(h, tour_x, dt)
	_pose_couteau(dt)
	_pose_flacon(h, dt)
	_mine(h, dt)
	peau.vit(dt)
	# écrasement et étirement
	var cible := 1.0
	if h.etat == E.AIR: cible = 1.0 + clampf(absf(h.vy) * 0.007, 0.0, 0.13)
	elif h.etat == E.SOL and h.t < 0.09 and h.t_sol < 0.1: cible = 0.86
	elif h.etat == E.PILON_SOL: cible = 0.90 if h.t < 0.10 else 1.0
	_ecrase = lerpf(_ecrase, cible, 1.0 - exp(-26.0 * dt))
	peau.scale = Vector3(1.0 / sqrt(_ecrase), _ecrase, 1.0 / sqrt(_ecrase))
	visible = not h.cache and h.etat != E.OMBRE and (h.invincible <= 0.0 or h.etat == E.BLESSE or fmod(h.invincible, 0.16) > 0.07)

# --- quand il ne fait rien : il s'occupe, puis il s'assoit
var _pose := ""
func _s_occupe(tps: float, bx: Array, bz: Array, ax: Array, cx: Array, gx: Array, cz: Array) -> String:
	_pose = ""
	if _repos > 26.0:
		_pose = "assis"
		_assis(bx, bz, ax, cx, gx, cz)
		return ""
	var i := int(_repos / 5.0)                      # toutes les cinq secondes, quelque chose
	var t := fmod(_repos, 5.0)
	if i == 0 or t > 2.2: return ""
	match (i - 1) % 3:
		0:                                          # il fait tourner son pinceau
			_pose = "jongle"
			bx[1] = -1.15; bz[1] = -0.45; ax[1] = -1.0
			return "jongle"
		1:                                          # il rajuste son béret
			_pose = "beret"
			bx[1] = -2.6; bz[1] = -0.35; ax[1] = -1.5
		2:                                          # il s'étire
			_pose = "etire"
			bx[0] = -3.0; bx[1] = -3.0; bz[0] = 0.35 + 0.1 * sin(tps * 3.0); bz[1] = -0.35 - 0.1 * sin(tps * 3.0); ax[0] = -0.1; ax[1] = -0.1
	return ""
func _assis(bx: Array, bz: Array, ax: Array, cx: Array, gx: Array, cz: Array) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		bx[i] = 0.75; bz[i] = 0.35 * s; ax[i] = 0.0; cx[i] = -1.55; gx[i] = 0.20 if i == 0 else 0.55; cz[i] = 0.14 * s

# --- le béret, la mèche, la nuque, le foulard : ils traînent derrière le mouvement
func _souple(h, vel: Vector3, acc: Vector3, dt: float) -> void:
	var a := acc.limit_length(90.0)
	var tps := Time.get_ticks_msec() * 0.001
	os["beret"].rotation = _r["beret"].pas(Vector3(clampf(-a.z * 0.0035 + vel.y * 0.010 - vel.z * 0.010, -0.30, 0.22), 0, clampf(a.x * 0.004, -0.2, 0.2) - _penche * 0.5), 19.0, 0.32, dt)
	os["beret"].decale = Vector3(0, clampf(-vel.y * 0.0022, -0.01, 0.055), 0)
	os["nuque"].rotation = _r["nuque"].pas(Vector3(clampf(-vel.z * 0.05 + vel.y * 0.035 - a.z * 0.004, -0.75, 0.5), 0, _penche), 15.0, 0.35, dt)
	os["meche"].rotation = _r["meche"].pas(Vector3(clampf(-vel.z * 0.03 + vel.y * 0.03, -0.6, 0.5), 0, 0.08 * sin(tps * 3.0)), 17.0, 0.3, dt)
	var vent := clampf(Vector2(vel.x, vel.z).length() / 9.0, 0.0, 1.35)
	for i in 3:
		var o := sin(tps * (7.0 + 3.0 * vent) - i * 1.0) * (0.06 + 0.24 * vent)
		var but := Vector3((1.0 if i == 0 else 0.18) * (vent - 1.0) + (0.35 if i == 0 else 0.0) + clampf(vel.y * 0.035, -0.7, 0.9), o - _penche, 0.3 * o)
		foulard[i].rotation = _r["foulard%d" % i].pas(but, 16.0 - 3.0 * i, 0.42, dt)

# --- le pinceau : dans le dos, ou en main
# d'une tenue à l'autre : la touffe tourne au plus court, et la main passe par le côté droit (jamais à travers lui)
static func _entre(a: Transform3D, b: Transform3D, prise: float, q: float, large: float) -> Transform3D:
	var da := a.basis.y.normalized(); var db := b.basis.y.normalized()
	if da.dot(db) < -0.92: da = (da + Vector3(-0.5, 0.1, 0.1)).normalized()
	var p := (a * Vector3(0, prise, 0)).lerp(b * Vector3(0, prise, 0), q) + Vector3(-large, 0, 0) * sin(PI * q)
	return _tige(p, da.slerp(db, q), prise)
# s'il touche la tête ou la blouse, on l'écarte : il pivote autour de la main, et la main suit
func _ecarte(tr: Transform3D, prise: float) -> Transform3D:
	for n in 7:
		var pire := []
		var d := dedans(tr)
		for k in d: if pire.is_empty() or d[k][0] > pire[0]: pire = d[k]
		if pire.is_empty(): break
		var g := tr * Vector3(0, prise, 0)
		var bras_ := tr * Vector3(0, pire[1], 0) - g
		var pousse: Vector3 = pire[2] * (pire[0] + 0.006)
		var y := tr.basis.y.normalized()
		if bras_.length() > 0.14:
			var axe := bras_.cross(pousse)
			if axe.length() > 0.0001: y = y.rotated(axe.normalized(), minf(0.5, pousse.length() / bras_.length()) * 0.8)
			g += pousse * 0.3
		else: g += pousse
		tr = _tige(g, y, prise)
	return tr
# --- devant un mur, un meuble, un arbre : il le replie contre lui. De combien ? Juste assez (0 : pas du tout, 1 : tout droit, serré)
var _pli := 0.0
func _touche_mur(h, tr: Transform3D) -> bool:          # un bout du manche est-il derrière quelque chose, vu depuis le corps d'Ocre ?
	var g: Transform3D = peau.sk.global_transform * tr
	for y in [POINTE, 0.55, -0.48]:
		var p: Vector3 = g * Vector3(0, y, 0)
		var a := Vector3(h.global_position.x, clampf(p.y, h.global_position.y + 0.35, h.global_position.y + 1.15), h.global_position.z)
		var d := p - a
		if d.length() < 0.05: continue
		var r: Dictionary = h._rayon(a, p + d.normalized() * 0.05)
		if not r.is_empty() and (absf(r.normal.y) < 0.6 or p.y > a.y): return true      # (le sol, c'est normal : il peint)
	return false
func _plie(h, tr: Transform3D, range_: Transform3D, prise: float, dt: float, en_main := true) -> Transform3D:
	var k := 0.0
	if _touche_mur(h, tr):
		k = 1.0
		for q in [0.25, 0.5, 0.75]: if not _touche_mur(h, _replie(tr, range_, prise, q, en_main)): k = q; break
	_pli = move_toward(_pli, k, dt * (26.0 if k > _pli else 4.0))
	return tr if _pli <= 0.0 else _replie(tr, range_, prise, _pli, en_main)
func _replie(tr: Transform3D, range_: Transform3D, prise: float, q: float, en_main: bool) -> Transform3D:
	var r := _entre(tr, range_, prise, q, 0.0)
	return _ecarte(r, prise) if en_main else r
# contre un mur, son corps (la tête, le béret) est un peu plus large que lui : on l'en décolle, à l'image seulement. Dans une porte, les deux côtés s'annulent
var _decolle := Vector3.ZERO
var _loin_mur := Vector3.ZERO                          # vers où est la place, dans le repère du squelette
func _ecart_murs(h, dt: float) -> void:
	const E = Heros.E
	var v := Vector3.ZERO
	if h.etat in [E.SOL, E.BAS, E.AIR, E.FIGE, E.PILON_SOL]:
		var a: Vector3 = h.global_position + Vector3.UP * (0.85 if h.etat != E.BAS else 0.5)
		for i in 8:
			var d := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8))
			var r: Dictionary = h._rayon(a, a + d * 0.52)
			if not r.is_empty() and absf(r.normal.y) < 0.35: v += r.normal * Vector3(1, 0, 1) * (0.52 - a.distance_to(r.position))
	_loin_mur = (peau.sk.global_basis.inverse() * v).normalized() if v.length() > 0.02 else Vector3.ZERO
	_decolle = _decolle.lerp(v.limit_length(0.15), 1.0 - exp(-14.0 * dt))
	peau.position = global_basis.inverse() * _decolle if _decolle.length() > 0.004 else Vector3.ZERO

var _mode := ""
var _tr := Transform3D.IDENTITY         # où il était à l'image d'avant
var _de := Transform3D.IDENTITY         # d'où il part quand on change de tenue
var _fondu := 1.0
var _prise := -0.34
func _tient(h, mode: String, q_coup: float, dt: float) -> void:
	const E = Heros.E
	var libre: bool = h.etat in [E.SOL, E.BAS, E.AIR, E.FIGE, E.PILON, E.PILON_SOL] and geste == ""
	if mode in ["peint", "frappe"]: tenue = 1.5
	elif mode != "": tenue = maxf(tenue, 0.2)
	if not libre: tenue = 0.0
	tenue = maxf(0.0, tenue - dt)
	if mode == "" and tenue > 0.0: mode = "porte"
	var vite := 0.07 if mode == "frappe" else 0.17
	_sorti = move_toward(_sorti, 1.0 if mode != "" else 0.0, dt / vite)
	if mode == "" and _sorti > 0.0: mode = "porte"
	var sk := peau.sk
	var dos := sk.get_bone_global_pose(os["dos"].i) * Transform3D(Basis(Vector3(0, 0, 1), 1.12), Vector3(-0.10, 0.02, -0.02))
	var m := _main_ou(1)
	var but := dos
	var prise := -0.34
	var w := 0.0
	match mode:
		"porte": but = _tige(m, Vector3(-0.50, 0.82, -0.22) if h.v > 2.0 else Vector3(-0.46, 0.88, 0.10), prise)
		"jongle":                                         # il le lance, le pinceau fait trois tours, il le rattrape
			var u := smoothstep(0.0, 1.0, (fmod(_repos, 5.0) - 0.35) / 1.45)
			var a := u * TAU * 3.0
			prise = 0.05
			but = _tige(m + Vector3(-0.16, 0.10 + 2.6 * u * (1.0 - u), 0.10), Vector3(-0.22, cos(a), sin(a)), prise)
		"brandit": but = _tige(m, Vector3(-0.42, 0.90, 0.08), prise)
		"peint":
			var u := clampf(h.v / 6.4, 0.0, 1.0)
			var s := sin(_balai)
			var p := Vector3(-0.24 + 0.09 * s, 0.47, lerpf(0.25, 0.28, u))
			var sol := Vector3(-0.14 + lerpf(0.55, 0.26, u) * s, 0.03, lerpf(0.86, 0.98, u))
			prise = POINTE - p.distance_to(sol)
			but = _tige(p, sol - p, prise)
			w = 1.0
		"frappe":                                         # la main part de l'épaule ; il tient le manche par le bout
			var sens := 1.0 if h.coup_n == 0 else -1.0
			var a := lerpf(-2.1, 1.75, q_coup) * sens
			var d := Vector3(sin(a), (0.32 - 0.62 * q_coup) if sens > 0.0 else lerpf(-0.06, 0.22, q_coup), cos(a)).normalized()
			prise = -0.47
			var ep := sk.get_bone_global_pose(sk.get_bone_parent(bras[1].i)) * bras[1].repos
			but = _tige(ep + (d + Vector3(0, -0.12, 0.55 * maxf(0.0, cos(a * 0.5)))).normalized() * 0.23, d, prise)
			w = 1.0
	# changer de tenue : pas de saut, une courte reprise depuis là où il était
	var tenu := mode if _sorti > 0.0 else ""
	if tenu != _mode:
		_fondu = 0.0 if _mode != "" and tenu != "" else 1.0
		_de = _tr
		_mode = tenu
	_fondu = minf(1.0, _fondu + dt / (0.045 if mode == "frappe" else 0.14))
	_prise = lerpf(prise, _prise, exp(-22.0 * dt)) if _fondu < 1.0 else prise
	if _fondu < 1.0: but = _entre(_de, but, _prise, smoothstep(0.0, 1.0, _fondu), 0.06)
	var q := smoothstep(0.0, 1.0, _sorti)
	var tr := but if q >= 1.0 else (dos if q <= 0.0 else _entre(dos, but, _prise, q, 0.30))
	if q <= 0.0:                                        # dans le dos : si la nuque le touche (il plonge, il lève la tête), il glisse vers l'arrière
		var arriere := -sk.get_bone_global_pose(os["dos"].i).basis.z.normalized()
		for i in 3:
			var d := dedans(tr)
			for n in d: tr.origin += arriere * (d[n][0] * 1.1 + 0.004)
			if d.is_empty(): break
		if h is Heros: tr = _plie(h, tr, _tige(sk.get_bone_global_pose(os["dos"].i) * Vector3(0, 0.02, -0.04) + _loin_mur * 0.10, Vector3(0, 1.0, -0.10) + _loin_mur * 0.22, 0.0), 0.0, dt, false)
	else:
		var libre_ := _ecarte(tr, _prise)
		if h is Heros and mode != "jongle":
			libre_ = _plie(h, libre_, _tige(m * Vector3(0.8, 1.0, 0.8) + Vector3(-0.02, 0.06, 0.02) + _loin_mur * 0.13, Vector3(-0.10, 1.0, 0.0) + _loin_mur * 0.42, _prise), _prise, dt)
		if w <= 0.0: w = clampf((libre_ * Vector3(0, _prise, 0)).distance_to(m) * 14.0 - 0.1, 0.0, 1.0) * float(mode != "jongle" or _fondu < 1.0)      # (écarté : la main le suit)
		tr = libre_
	_tr = tr
	if _sorti > 0.0 and _sorti < 1.0: w = maxf(w, sin(PI * minf(1.0, _sorti * 0.5 + 0.35)))       # la main va le chercher
	_w[1] = move_toward(_w[1], w, dt * 14.0)
	pinceau.transform = tr
	if _w[1] > 0.0: _tend(1, tr * Vector3(0, _prise, 0), Vector3(-0.8, -0.5, -0.5), _w[1])
	# la touffe prend la couleur choisie ; un ruban de couleur suit le coup
	var c: Color = h.couleur_vive()
	_teinte = _teinte.lerp(c, 1.0 - exp(-10.0 * dt))
	if pinceau.poils: pinceau.poils.set_shader_parameter("teinte", _teinte)
	ruban.suit(mode == "frappe" and q_coup < 0.98 and _fondu >= 1.0 and _sorti >= 1.0, pinceau.global_transform * Vector3(0, 0.35, 0), pointe(), c)

# ---------------------------------------------------------------- le ruban de couleur que laisse le pinceau
class Ruban extends MeshInstance3D:
	const N := 14
	var pts := []
	var im := ImmediateMesh.new()
	func _init() -> void:
		mesh = im
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.render_priority = 102
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func suit(actif: bool, a: Vector3, b: Vector3, c: Color) -> void:
		global_transform = Transform3D.IDENTITY
		if actif: pts.push_front([a, b, c])
		elif pts.size() > 0: pts.pop_back()
		if pts.size() > N: pts.pop_back()
		im.clear_surfaces()
		if pts.size() < 2: return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var k := 1.0 - float(i) / (pts.size() - 1)
			var q: Color = pts[i][2]
			im.surface_set_color(Color(q.r, q.g, q.b, 0.0)); im.surface_add_vertex(pts[i][0].lerp(pts[i][1], 0.25 * (1.0 - k)))
			im.surface_set_color(Color(q.r, q.g, q.b, 0.95 * sqrt(k))); im.surface_add_vertex(pts[i][1])
		im.surface_end()
