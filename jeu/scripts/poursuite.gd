class_name Poursuite
extends Rival
# La troisième rencontre avec Fusain, dans les Coulisses : il se couche dans son ombre et il file. On le suit de la même façon.
# Des projecteurs de poursuite balaient le sol : dans la lumière, une ombre s'efface, la sienne comme celle d'Ocre. Des rideaux tombent
# en travers : on passe dessous. Sur sa trace de charbon, l'ombre d'Ocre glisse plus vite. Au bout, il y a la loge.
# Elle vient avant le violet : Ocre n'a pas encore d'ombre à lui, Fusain lui prête un contour de charbon. Au bout du chemin, il s'efface.

static var en_cours: Poursuite = null
static var contour := false              # le contour prêté : Ocre peut se coucher dans son ombre sans avoir le violet
const TRONCONS := [
	[Vector3(0.5, 0, 34.5), Vector3(-3.5, 0, 30), Vector3(-8, 0, 25), Vector3(-15, 0, 22), Vector3(-17, 0, 17.5), Vector3(-11, 0, 16.5), Vector3(-3, 0, 18.6), Vector3(4, 0, 17.4), Vector3(10.5, 0, 17), Vector3(16.6, 0, 19.6), Vector3(21.4, 0, 16.6), Vector3(20, 0, 11)],
	[Vector3(20, 0, 11), Vector3(18, 0, 3.5), Vector3(22, 0, -2), Vector3(19, 0, -9), Vector3(13.6, 0, -11.5), Vector3(11.8, 0, -17.6), Vector3(4, 0, -16.4), Vector3(-2, 0, -16.7), Vector3(-9.8, 0, -17.4), Vector3(-16.5, 0, -18.5), Vector3(-21, 0, -14), Vector3(-20, 0, -7)],
	[Vector3(-20, 0, -7), Vector3(-17, 0, -1.5), Vector3(-19.5, 0, 4), Vector3(-15, 0, 8.5), Vector3(-15.5, 0, 13.5), Vector3(-20, 0, 18), Vector3(-25, 0, 18), Vector3(-27, 0, 12.5), Vector3(-25, 0, 7.5), Vector3(-26.8, 0, 2.6), Vector3(-30.2, 0, 2), Vector3(-33.6, 0, 1.2)]]
# les projecteurs, par tronçon : [à combien de mètres du départ, de combien il s'écarte de chaque côté, durée d'un aller-retour, décalage, angle avec la route]
const LUMIERES := [
	[[13.0, 3.6, 5.0, 0.0, 90.0], [27.0, 3.6, 4.6, 0.5, 90.0], [45.0, 3.8, 5.4, 0.2, 60.0], [62.0, 3.4, 4.4, 0.6, 90.0]],
	[[11.0, 3.6, 4.6, 0.3, 90.0], [24.0, 3.6, 4.8, 0.0, 110.0], [37.0, 4.2, 5.2, 0.6, 25.0], [54.0, 4.4, 5.0, 0.2, 20.0], [70.0, 3.6, 4.2, 0.5, 90.0]],
	[[9.0, 3.6, 4.4, 0.1, 90.0], [21.0, 3.4, 4.2, 0.5, 90.0], [30.0, 3.4, 4.2, 0.0, 90.0], [41.0, 3.8, 4.8, 0.8, 70.0], [49.0, 2.8, 3.8, 0.35, 90.0]]]
# les rideaux : [à combien de mètres, largeur]
const RIDEAUX := [[[20.0, 6.0], [53.5, 5.4]], [[17.0, 7.0], [46.0, 4.4]], [[15.0, 5.6], [36.0, 6.0]]]
const RAYON := 2.3                       # d'un rond de lumière
const LOIN := 21.0
const DIT := [["Fusain : « Tu tiens dans une flaque. C'est déjà ça. »", "Fusain : « Ici, personne ne regarde. C'est reposant. »"], ["Fusain : « Encore là. Tu n'as rien d'autre à colorier ? »", "Fusain : « Le dernier bout, je ne l'ai jamais montré. »"]]

var mode := "attend"                     # attend, plonge, file, souffle, bout
var k := 0
var s := 0.0
var ligne := Curve3D.new()
var place := Vector3.ZERO
var ratees := 0
var peur := 0.0                          # touché : il détale
var touches := 0
var perdu := 0.0
var flaque: MeshInstance3D
var trace := []                          # [point, né quand, la tache]
var lampes := []
var rideaux := []
var _age := 0.0
var _seme := 0.0
var _al := 0.0
var _dit := false
var devance := false
var anneau: MeshInstance3D               # le contour, aux pieds d'Ocre tant qu'il est debout

func _ready() -> void:
	super()
	place = global_position
	flaque = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(2.8, 2.8)
	flaque.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ombre.gdshader")
	m.render_priority = 101
	m.set_shader_parameter("charbon", 1.0)
	flaque.material_override = m
	flaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flaque.position.y = 0.07
	flaque.visible = false
	add_child(flaque)
func _exit_tree() -> void:
	if en_cours == self: en_cours = null
	efface_contour()
func prete_contour() -> void:                          # un rond de charbon, tracé d'un geste autour de ses pieds
	if contour or Jeu.a_couleur("violet"): return
	contour = true
	anneau = MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = 0.33; m.outer_radius = 0.43; m.rings = 40; m.ring_segments = 6
	anneau.mesh = m
	anneau.material_override = _encre()
	anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	niveau.heros.add_child(anneau)
	anneau.position.y = 0.05
	anneau.scale = Vector3(0.05, 0.12, 0.05)
	anneau.create_tween().tween_property(anneau, "scale", Vector3(1.45, 0.12, 1.45), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func efface_contour() -> void:
	contour = false
	if is_instance_valid(anneau): anneau.queue_free()
	anneau = null
func file() -> bool: return mode in ["plonge", "file", "souffle"]

# --- ce que le reste du jeu demande
func glisse(p: Vector3) -> float:                      # sur sa trace, on va plus vite
	for x in trace: if x[0].distance_squared_to(p) < 3.4: return 1.26
	return 1.0
func eclaire(p: Vector3, plus := 0.0) -> bool:
	return lampes.any(func(l): return is_instance_valid(l) and l.allume and Vector2(l.global_position.x - p.x, l.global_position.z - p.z).length() < RAYON + plus)

# --- le déroulé
func commence(t_: int) -> void:
	range_tout()
	en_cours = self
	k = t_; perdu = 0.0; peur = 0.0; _dit = false
	ligne = Curve3D.new()
	var l: Array = TRONCONS[k]
	for i in l.size():
		var d: Vector3 = (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]) / 6.0
		ligne.add_point(l[i], -d, d)
	for x in LUMIERES[k]:
		var o := ligne.sample_baked(x[0]); var u := _sens(x[0]).rotated(Vector3.UP, deg_to_rad(x[4])) * float(x[1])
		var p := Lampe.new([o - u, o + u, x[2], x[3]])
		niveau.lieu.add_child(p); lampes.append(p)
	for i in RIDEAUX[k].size():
		var x: Array = RIDEAUX[k][i]
		var ou := ligne.sample_baked(x[0]); var u := _sens(x[0])
		var o := {"genre": "rideau", "id": 20 + k * 4 + i, "l": x[1], "h": 4.2, "teinte": "4b4760", "pos": [ou.x, 0, ou.z]}
		var r: Node3D = ObjetsV.creer(o, niveau)
		niveau.lieu.add_child(r)
		r.rotation.y = atan2(u.x, u.z)
		r.global_position = ou + Vector3.UP * 12.0
		create_tween().tween_property(r, "global_position", ou, 0.7).set_delay(0.3 + 0.3 * i).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		rideaux.append(r)
	s = 3.4
	_pose(s)
	var h: Heros = niveau.heros
	var a := ligne.sample_baked(0.0); var b := ligne.sample_baked(2.0)
	h.placer(a + Vector3.UP * 0.1, atan2(b.x - a.x, b.z - a.z))
	if Jeu.a_couleur("violet"): h.couleur = "violet"
	else: prete_contour()
	for g in get_tree().get_nodes_in_group("gommes"): g.visible = false; g.process_mode = Node.PROCESS_MODE_DISABLED      # (elles dorment, le temps de la poursuite)
	niveau.cam.derriere()
	mode = "plonge"; va(E.SOL); v = 0.0
	Jeu.son("projecteur")
func _sens(x: float) -> Vector3: return (ligne.sample_baked(x + 0.4) - ligne.sample_baked(x - 0.4)).normalized()
func range_tout() -> void:
	for g in get_tree().get_nodes_in_group("gommes"): g.visible = true; g.process_mode = Node.PROCESS_MODE_INHERIT
	for x in lampes + rideaux: if is_instance_valid(x): x.queue_free()
	for x in trace: if is_instance_valid(x[2]): x[2].queue_free()
	lampes = []; rideaux = []; trace = []
	if en_cours == self: en_cours = null
func arrete() -> void:
	range_tout()
	efface_contour()
	mode = "attend"; _montre(true)
	global_position = place; _avant = Vector3.INF
	va(E.SOL)
func _pose(x: float) -> void:
	var p := ligne.sample_baked(x); var q := ligne.sample_baked(minf(x + 0.6, ligne.get_baked_length()))
	if p.distance_to(q) > 0.05: cap = atan2(q.x - p.x, q.z - p.z)
	global_position = p
	_avant = Vector3.INF
func _montre(debout: bool) -> void:
	modele.visible = debout
	flaque.visible = not debout
	Formes.particules(niveau.lieu, global_position + Vector3.UP * 0.3, CHARBON, 16, 4.0, 0.12)
func vite() -> float:
	if peur > 0.0: return 13.0
	if devance: return 11.5                                      # Ocre l'a doublé : il n'aime pas ça
	return clampf(10.6 - 0.32 * global_position.distance_to(niveau.heros.global_position), 4.6, 9.2) * minf(1.05, Jeu.allure()) - 0.5 * mini(ratees, 4)

func joue(dt: float) -> void:
	var h: Heros = niveau.heros
	_age += dt
	if file() and Course.suspendu(niveau): return
	while not trace.is_empty() and _age - trace[0][1] > 8.0: trace.pop_front()[2].queue_free()
	flaque.material_override.set_shader_parameter("allonge", _al)
	flaque.rotation.y = cap - rotation.y
	_al = lerpf(_al, clampf(v / 8.0, 0.0, 1.0) if mode == "file" else 0.0, 1.0 - exp(-8.0 * dt))
	if file(): _lumieres(h)
	if is_instance_valid(anneau): anneau.visible = h.etat != Heros.E.OMBRE and h.is_on_floor()
	match mode:
		"attend":
			arret(dt)
			var d := h.global_position.distance_to(global_position)
			if d < 9.0 and not Jeu.fait("poursuite_vue") and not niveau.occupe and not niveau.histoire.scene:
				Jeu.faire("poursuite_vue"); Jeu.message.emit("Fusain est là. Il regarde les ombres.", 3.0)
			if d < 2.7 and h.etat == E.SOL and not niveau.occupe and not niveau.histoire.scene:
				niveau.ui.invite(self)
				if h.controle and Input.is_action_just_pressed("parler"): niveau.histoire.fusain_ombre(self)
		"plonge":
			arret(dt)
			if t > 1.1: mode = "file"; _montre(false); Jeu.son("ombre", 0.75)
		"file": _file(h, dt)
		"souffle":
			arret(dt)
			if h.global_position.distance_to(global_position) < 5.5 and t > 0.7:
				if not _dit: _dit = true; t = 0.0; Jeu.message.emit(DIT[k][mini(ratees, 1)], 2.6); Jeu.son("parle", 0.8)
				elif t > 1.7: _suivant()
		"bout":
			arret(dt)
			var d := h.global_position - global_position
			if Vector2(d.x, d.z).length() < 3.0 and h.global_position.x < -30.6 and h.etat in [E.SOL, E.BAS, E.OMBRE] and h.controle and not niveau.occupe and not niveau.histoire.scene: mode = "fini"; niveau.histoire.fusain_loge(self)
		"fini": arret(dt)
func _suivant() -> void:                                # le tronçon d'après part de là où l'on est
	var h: Heros = niveau.heros
	var p := h.global_position; var c := h.cap; var coul := h.couleur; var lac: float = niveau.cam.lacet
	commence(k + 1)
	h.placer(p, c); h.couleur = coul; niveau.cam.lacet = lac
func _lumieres(h: Heros) -> void:
	if h.etat == E.OMBRE and eclaire(h.global_position, -0.35):
		h.eblouit()
		if not Jeu.fait("poursuite_lumiere"): Jeu.faire("poursuite_lumiere"); Jeu.message.emit("La lumière efface les ombres : passe quand elle est ailleurs !", 3.0)
func _file(h: Heros, dt: float) -> void:
	peur = maxf(0.0, peur - dt)
	devance = ligne.get_closest_offset(h.global_position) > s + 1.5 and h.global_position.distance_to(global_position) > 2.0
	var devant := ligne.sample_baked(s + 2.0)
	var stop := eclaire(devant, 0.5) and not eclaire(global_position, 0.3) and peur <= 0.0 and not devance      # il attend, lui aussi, que la lumière passe
	v = move_toward(v, 0.0 if stop else vite(), (46.0 if stop else 24.0) * dt)
	s += v * dt
	var p := ligne.sample_baked(s); var q := ligne.sample_baked(s + 0.5)
	if p.distance_to(q) > 0.05: cap = rotate_toward(cap, atan2(q.x - p.x, q.z - p.z), 12.0 * dt)
	global_position = p
	_seme += v * dt
	if _seme > 0.42: _seme = 0.0; _tache(p)
	var d := h.global_position.distance_to(global_position)
	if d < 1.5 and h.etat == E.OMBRE and peur <= 0.0:                    # touché !
		peur = 1.3; touches += 1
		Jeu.son("boing", 1.3)
		Formes.particules(niveau.lieu, global_position + Vector3.UP * 0.2, CHARBON, 20, 5.0, 0.12)
		if touches == 1: Jeu.message.emit("« Hé ! »", 1.2)
	perdu = perdu + dt if d > LOIN else maxf(0.0, perdu - 2.0 * dt)
	if perdu > 2.4 and h.controle: perdu = 0.0; ratees += 1; niveau.histoire.fusain_ombre_perdue(self); return
	if s >= ligne.get_baked_length() - 0.05:
		v = 0.0
		_montre(true); Jeu.son("saut3", 0.8, 0.6)
		mode = "souffle" if k < TRONCONS.size() - 1 else "bout"
		va(E.SOL)
		if mode == "bout": en_cours = null; for x in lampes: if is_instance_valid(x): x.eteint()
func _tache(p: Vector3) -> void:
	var m := Formes.pose(niveau.lieu, _rond(), null)
	m.material_override = _encre()
	m.global_position = p + Vector3(randf_range(-0.10, 0.10), 0.035 + 0.002 * (trace.size() % 7), randf_range(-0.10, 0.10))
	m.scale = Vector3(randf_range(0.95, 1.15), 1, randf_range(0.95, 1.15))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.create_tween().tween_property(m, "scale", Vector3(0.05, 1, 0.05), 2.2).set_delay(5.8)
	trace.append([p, _age, m])
static var _disque: Mesh
static var _mat: ShaderMaterial
static func _rond() -> Mesh:
	if _disque == null: _disque = CylinderMesh.new(); _disque.top_radius = 0.62; _disque.bottom_radius = 0.62; _disque.height = 0.01; _disque.radial_segments = 20; _disque.rings = 0
	return _disque
static func _encre() -> Material:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = preload("res://shaders/charbon.gdshader"); _mat.render_priority = 100
	return _mat

# ---------------------------------------------------------------- un projecteur de poursuite : un rond de lumière qui se promène
class Lampe extends Node3D:
	var x: Array
	var t := 0.0
	var allume := false
	var rond: Node3D
	func _init(q: Array) -> void: x = q
	func _ready() -> void:
		rond = Formes.noeud(self)
		var c := Formes.pose(rond, Formes.cylindre(0.35, Poursuite.RAYON, 15.0, 28), null, Vector3(0, 7.5, 0))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/faisceau.gdshader"); m.render_priority = 101
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for q in [[Poursuite.RAYON, 0.30, 0.05], [Poursuite.RAYON * 0.82, 0.22, 0.06]]:
			var d := Formes.pose(rond, Formes.cylindre(q[0], q[0], 0.01, 36), null, Vector3(0, q[2], 0))
			d.material_override = ObjetsV._claire(Color(1.0, 0.86, 0.50, q[1]), true)
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.light_color = Color("ffe0a0"); l.light_energy = 1.6; l.omni_range = 5.0; l.position.y = 1.6
		rond.add_child(l)
		rond.scale = Vector3(0.01, 1, 0.01)
		_va()
		var tw := create_tween()
		tw.tween_interval(0.25 + randf() * 0.5)
		tw.tween_property(rond, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): allume = true)
	func eteint() -> void:
		allume = false
		var tw := create_tween()
		tw.tween_property(rond, "scale", Vector3(0.01, 1, 0.01), 0.3)
		tw.tween_callback(queue_free)
	func _va() -> void: global_position = (x[0] as Vector3).lerp(x[1], 0.5 - 0.5 * cos(TAU * (t / x[2] + x[3])))
	func _physics_process(dt: float) -> void: t += dt; _va()

# ---------------------------------------------------------------- la feuille de Garance, sur son petit chevalet
class Feuille extends Node3D:
	var mot: Label3D
	func _ready() -> void:
		var bois := Formes.matiere(Color("a8683c"))
		for x in [-1, 1]: Formes.pose(self, Formes.cylindre(0.035, 0.045, 1.95, 10), bois, Vector3(x * 0.34, 0.95, -0.06), Vector3.ONE, Vector3(-0.10, 0, x * -0.13))
		Formes.pose(self, Formes.cylindre(0.03, 0.04, 1.7, 10), bois, Vector3(0, 0.80, -0.38), Vector3.ONE, Vector3(0.34, 0, 0))
		var t := BoxMesh.new(); t.size = Vector3(1.0, 0.06, 0.12)
		Formes.pose(self, t, bois, Vector3(0, 0.62, 0.04))
		var f := BoxMesh.new(); f.size = Vector3(0.92, 1.32, 0.02)
		Formes.pose(self, f, Formes.matiere(Color("fbf4e2")), Vector3(0, 1.31, 0.02))
		var n := Formes.noeud(self, Vector3(0, 0.98, 0.05))
		n.scale = Vector3(0.62, 0.62, 0.02)
		var c := Corps.new("fusain", true)
		n.add_child(c)
		c.mine("joues", 0.0)
		var gris := ObjetsV._claire(Color("8d8796")); gris.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED; gris.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		mot = Label3D.new()
		mot.font = preload("res://assets/polices/patrick-hand-latin-400-normal.woff2")
		mot.text = "Fusain. À finir.\nLui faire des joues."
		mot.font_size = 64; mot.pixel_size = 0.0016; mot.modulate = Color("4a4458"); mot.outline_size = 0; mot.line_spacing = -8.0
		mot.position = Vector3(0, 0.82, 0.045)
		add_child(mot)
	func fini() -> void:
		mot.text = "Fusain.\nFini."

# ---------------------------------------------------------------- et après : il revient au bourg, et on peut lui parler
class Ami extends Rival:
	var _signe := false
	func joue(dt: float) -> void:
		arret(dt)
		var h: Heros = niveau.heros
		if not _signe and Jeu.fait("fusain_ami") and Jeu.fait("chapitre5") and not Jeu.geste("fixatif") and not niveau.occupe and not niveau.histoire.scene and h.global_position.distance_to(global_position) < 13.0:
			_signe = true; Jeu.message.emit("Fusain cache quelque chose dans son dos. Il regarde ailleurs. Très fort.", 4.0)
		if h.global_position.distance_to(global_position) < 2.7 and h.etat == E.SOL and not niveau.occupe and not niveau.histoire.scene:
			niveau.ui.invite(self)
			if h.controle and Input.is_action_just_pressed("parler"): niveau.histoire.fusain_ami(self)
