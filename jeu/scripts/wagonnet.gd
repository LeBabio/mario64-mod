class_name Wagonnet
extends AnimatableBody3D
# Le wagonnet de la Mine (docs/nouvelle_mine.md) : on saute dedans, on le conduit, et sa couleur change ce qu'il fait.
#   jaune   il éclaire loin devant          bleu    il file, et passe les tremplins
#   vert    il bondit par-dessus les trous   rouge   il brûle les barrages de papier
#   violet  il passe sous les barreaux       orange  il lance des étincelles
# Il ne tombe jamais : il suit sa voie, même au-dessus d'un vide (la voie y est dessinée comme une courbe de vol). Devant ce qu'il ne sait pas passer, il freine, et sa lampe clignote.

const LENT := 9.0
const VITE := 17.0
const DESCENTE := 8.0                    # ce qu'une pente ajoute, au plus
const ACCEL := 8.0
const ACCEL_BLEU := 11.0
const FREIN := 15.0
const PENTE := 7.5
const ELAN := 11.0                       # la vitesse qu'il faut à un tremplin (bleu)
const BOND := 7.6                        # le bond du vert, et ce qui le fait retomber
const CHUTE := 18.0
const ELAN_VERT := 5.5
const SIEGE := Vector3(0, 0.46, -0.10)
const RAIL := 0.19                       # le dessus des rails, au-dessus du sol de la voie

# ---------------------------------------------------------------- une voie : une suite de points, à peu près tous les 50 cm
class Voie:
	var id := ""
	var pts := PackedVector3Array()
	var l := PackedFloat32Array()
	var long := 0.0
	var bouts := ["", ""]                # les nœuds, au début et à la fin
	var couleur := ""                    # celle qu'il faut au wagonnet pour la prendre à un aiguillage ("" : toutes)
	var trous: Array = []                # [de, à, "tremplin" ou "trou"], en mètres le long de la voie
	var barrages: Array = []             # [où, "papier", "feuille", "grille" ou "forge", numéro]
	func _init(o: Dictionary) -> void:
		id = o["id"]; bouts = [o["de"], o["vers"]]; couleur = o.get("couleur", "")
		var n := 0.0
		for p in o["pts"]:
			var q := Vector3(p[0], p[1], p[2])
			if not pts.is_empty(): n += pts[-1].distance_to(q)
			pts.append(q); l.append(n)
		long = n
		trous = o.get("trous", []); barrages = o.get("barrages", [])
	func _rang(s: float) -> int: return clampi(l.bsearch(clampf(s, 0.0, long)) - 1, 0, pts.size() - 2)
	func ou(s: float) -> Vector3:
		var i := _rang(s)
		return pts[i].lerp(pts[i + 1], clampf((s - l[i]) / maxf(0.001, l[i + 1] - l[i]), 0.0, 1.0))
	func sens(s: float) -> Vector3:
		var d := ou(s + 0.6) - ou(s - 0.6)
		return d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	func proche(p: Vector3) -> float:    # l'endroit de la voie le plus près d'un point
		var k := 0; var m := INF
		for i in pts.size():
			var d := pts[i].distance_squared_to(p)
			if d < m: m = d; k = i
		return l[k]

# ---------------------------------------------------------------- toutes les voies d'un lieu, et ce qui les relie
class Reseau:
	var voies: Array[Voie] = []
	var noeuds := {}                     # nom -> [[voie, bout], ...]
	var ouverts := {}                    # les feuilles qui viennent de brûler (elles repoussent)
	func _init(liste: Array) -> void:
		for o in liste:
			var x := Voie.new(o)
			voies.append(x)
			for b in 2:
				if not noeuds.has(x.bouts[b]): noeuds[x.bouts[b]] = []
				noeuds[x.bouts[b]].append([x, b])
	func voie(id: String) -> Voie:
		for x in voies: if x.id == id: return x
		return null
	# en arrivant au bout d'une voie : celles qui continuent devant, sans demi-tour
	func devant(x: Voie, bout: int) -> Array:
		var va := x.sens(x.long) if bout == 1 else -x.sens(0.0)
		var o := []
		for q in noeuds[x.bouts[bout]]:
			if q[0] == x and q[1] == bout: continue
			var part: Vector3 = q[0].sens(0.0) if q[1] == 0 else -q[0].sens(q[0].long)
			if part.dot(va) > 0.25: o.append(q)
		return o
	# laquelle il prend, selon sa couleur : la sienne d'abord, sinon celle qui accepte tout le monde. S'il n'y en a qu'une, il la suit, quelle que soit sa couleur
	func suite(x: Voie, bout: int, couleur: String) -> Array:
		var libre := []
		var ch := devant(x, bout)
		if ch.size() == 1: return ch[0]
		for q in ch:
			if q[0].couleur != "" and q[0].couleur == couleur: return q
			if q[0].couleur == "" and libre.is_empty(): libre = q
		return libre

var monde
var reseau: Reseau
var voie: Voie
var s := 0.0                             # où il en est, en mètres
var v := 0.0                             # sa vitesse, dans le sens de la voie
var couleur := ""
var pilote: Heros = null
var hy := 0.0                            # au-dessus de la voie
var vhy := 0.0
var regard := 1.0                        # vers où l'on regarde : le sens de la voie, ou l'autre
var bloque := false                      # quelque chose devant qu'il ne sait pas passer
var _vol: Array = []                     # le trou qu'il est en train de passer
var _sort := 0.0                         # on vient d'en descendre : on n'y remonte pas tout de suite
var _incline := 0.0
var _nez := 0.0
var _dit := 0.0
var _son := 0.0
var _vus := {}
var _aplat := 0.0
var age := 0.0

var caisse: Node3D
var roues: Array[Node3D] = []
var corps: Corps
var lampe: ShaderMaterial
var phare: SpotLight3D
var lueur: OmniLight3D

func _init(w, r: Reseau, depart: String, ou_ := 0.0) -> void:
	monde = w; reseau = r
	voie = r.voie(depart); s = ou_

func _ready() -> void:
	add_to_group("wagonnets")
	sync_to_physics = false
	collision_layer = 1; collision_mask = 0
	set_meta("matiere", "bois")
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.5, 0.75, 2.1); c.shape = b; c.position.y = 0.62; add_child(c)
	_bati()
	_teint()
	_place(1.0)

func _bati() -> void:
	caisse = Formes.noeud(self)
	corps = Corps.new("wagon", true)                 # (sa couleur commande tout : elle se voit franchement, même dans une mine encore pâle)
	caisse.add_child(corps)
	for q in corps.find_children("*", "MeshInstance3D", true, false):
		for i in q.mesh.get_surface_count():
			var x: Material = q.get_active_material(i)
			if x is ShaderMaterial and x.get_shader_parameter("lueur") != null and float(x.get_shader_parameter("lueur")) > 1.0: lampe = x
	for x in [-1, 1]:
		for z in [-0.6, 0.6]:
			var r := Corps.new("roue_wagon", true)
			r.position = Vector3(x * 0.62, 0.27, z); if x > 0: r.rotation.y = PI
			caisse.add_child(r)
			roues.append(r)
	phare = SpotLight3D.new()
	phare.light_color = Color("ffe6a8"); phare.spot_range = 38.0; phare.spot_angle = 40.0; phare.spot_attenuation = 0.7; phare.light_energy = 0.0; phare.shadow_enabled = false
	caisse.add_child(phare); phare.position = Vector3(0, 1.30, 1.4); phare.rotation = Vector3(-0.10, PI, 0)
	lueur = OmniLight3D.new()
	lueur.light_color = Color("ffe0a0"); lueur.omni_range = 7.0; lueur.light_energy = 1.6; lueur.shadow_enabled = false
	caisse.add_child(lueur); lueur.position = Vector3(0, 1.9, 1.5)

func _teint() -> void:
	var c: Color = Color("9a7a62") if couleur == "" else Histoire.TEINTES[couleur]
	for m in corps.teintees: m.set_shader_parameter("teinte", c)

func bleu() -> bool: return couleur == "bleu"
func occupe() -> bool: return pilote != null
func tangente() -> Vector3: return voie.sens(s)

# ---------------------------------------------------------------- monter, descendre, peindre
func _proche(h: Heros) -> bool:
	var q := to_local(h.global_position)
	return absf(q.x) < 1.7 and absf(q.z) < 2.0 and q.y > -0.6 and q.y < 1.9
func _dedans(h: Heros) -> bool:
	var q := to_local(h.global_position)
	return absf(q.x) < 0.8 and absf(q.z) < 1.1 and q.y > 0.7 and q.y < 1.5
func monte(h: Heros) -> void:
	pilote = h; _but = -1.0
	h.entre_wagon(self)
	regard = 1.0 if h.avant().dot(tangente()) >= 0.0 else -1.0
	if monde.cam: monde.cam.derriere_doux()
	Jeu.son("embarque", 1.0, 0.8)
	_nez = 0.10
	if not Jeu.fait("wagonnet"):
		Jeu.faire("wagonnet")
		Jeu.message.emit("En avant pour rouler, en arrière pour freiner. %s : descendre. %s : le peindre ! %s : sa cloche." % [Jeu.touche("saut"), Jeu.touche("coup"), Jeu.touche("parler")], 7.0)
func quitte() -> void:                   # (appelé par Ocre, quand il fait autre chose)
	pilote = null
	chrono = -1.0
	_sort = 0.7
	_vus.clear()
# la petite cloche du devant : ding. Quelqu'un l'attend depuis longtemps (scripts/grenat.gd)
func sonne() -> void:
	if _cloche > 0.0: return
	_cloche = 0.5
	_nez = maxf(_nez, 0.05)
	Jeu.son("carillon", 1.6, 0.7)
	for x in get_tree().get_nodes_in_group("aiguilleur"): x.entend(global_position)
# --- la grande descente : de la forge au quai d'honneur, sans descendre du wagonnet. Le temps part avec lui.
var chrono := -1.0
var passager: Node3D = null              # Grenat, la première fois
func _descente(dt: float) -> void:
	if voie.id == "montee" and s < DEPART: chrono = 0.0 if regard > 0.0 else -1.0; return
	if chrono < 0.0: return
	if voie.id not in ["montee", "viaduc", "lanternes"]: chrono = -1.0; return
	chrono += dt
	if voie.id == "lanternes" and s > voie.long - 2.5 and absf(v) < 4.0:
		var t := chrono
		chrono = -1.0
		Grenat.arrive(monde.histoire, t)
const DEPART := 5.0
var _cloche := 0.0
func peins(c: String) -> void:
	if c in ["", "eau"]: return
	couleur = c
	_teint()
	Jeu.son("splotch", 1.0)
	Formes.particules(monde.lieu, global_position + Vector3.UP * 0.9, Histoire.TEINTES[c], 26, 5.0, 0.12)
	_nez = -0.12

# ---------------------------------------------------------------- ce qu'il y a devant
func _barre(q: Array) -> bool:           # ce barrage-là l'arrête-t-il ?
	if ObjetsW.ouvert(monde, reseau, q): return false
	return couleur != {"papier": "rouge", "feuille": "rouge", "grille": "violet"}.get(q[1], "?")
# la distance jusqu'à ce qui l'arrêtera, dans le sens où il va (ou INF)
func _obstacle(sg: float) -> float:
	var x := voie; var p := s; var dit := 0.0; var g := sg
	for tour in 3:
		var bout := 1 if g > 0.0 else 0
		var fin: float = x.long if bout == 1 else 0.0
		var pres := INF
		for t in x.trous:
			var bord: float = t[0] if g > 0.0 else t[1]
			var d := (bord - p) * g
			if d >= -0.05 and d < pres and not _passe(t, dit + d): pres = d
		for b in x.barrages:
			var d2: float = (b[0] - p) * g
			if d2 > 0.0 and d2 < pres and _barre(b): pres = d2 - 0.6
		if pres < INF: return dit + pres
		dit += (fin - p) * g
		if dit > 14.0: return INF
		var n := reseau.suite(x, bout, couleur)
		if n.is_empty(): return dit - 0.5
		x = n[0]; g = 1.0 if n[1] == 0 else -1.0; p = 0.0 if n[1] == 0 else x.long
	return INF
func _passe(t: Array, d: float) -> bool:
	if t[2] == "tremplin": return bleu() and sqrt(v * v + 2.0 * ACCEL_BLEU * maxf(0.0, d)) >= ELAN
	return couleur == "vert" and (d > 0.35 or hy > 0.02) and absf(v) >= ELAN_VERT * 0.7

# ---------------------------------------------------------------- rouler
# k : ce que demande le joueur, de -1 à 1, dans le sens de la voie
func avance(dt: float, k: float, saute := false) -> void:
	if saute and hy <= 0.0 and _vol.is_empty():
		vhy = BOND if couleur == "vert" else 0.0
		if vhy > 0.0: hy = 0.01; Jeu.son("boing", 1.15, 0.8)
	if _vol.is_empty():
		var sommet := (VITE if bleu() else LENT) + clampf(-voie.sens(s).y * signf(v) * 55.0, 0.0, DESCENTE)      # (en descente, il se laisse aller)
		var a := ACCEL_BLEU if bleu() else ACCEL
		if absf(k) > 0.05: v += k * (a if k * v >= -0.1 else FREIN) * dt * (1.0 if absf(v) < sommet or k * v < 0.0 else 0.0)
		else: v = move_toward(v, 0.0, 1.6 * dt)
		if pilote: v -= PENTE * voie.sens(s).y * dt * (1.0 if absf(k) > 0.05 or absf(v) > 0.6 else 0.0)
		else: v = move_toward(v, 0.0, 9.0 * dt)
		if absf(v) > sommet: v = move_toward(v, signf(v) * sommet, 5.0 * dt)
		v = clampf(v, -VITE * 1.4, VITE * 1.4)
	var sg := signf(v)
	bloque = false
	if sg != 0.0 and _vol.is_empty():
		var d := _obstacle(sg)
		if d < 9.0:
			bloque = true
			var lim := sqrt(2.0 * FREIN * maxf(0.0, d - 0.25))
			if absf(v) > lim:
				if absf(v) - lim > 2.5: _nez = 0.16; Jeu.son("grince", 1.1, 0.7)
				v = sg * lim
	elif sg == 0.0 and absf(k) > 0.05 and _obstacle(signf(k)) < 0.6: bloque = true
	_deplace(v * dt)
	if hy > 0.0 or vhy > 0.0:
		vhy -= CHUTE * dt; hy += vhy * dt
		if hy <= 0.0: hy = 0.0; vhy = 0.0; _retombe()

func _deplace(d: float) -> void:
	var sg := signf(d)
	var reste := absf(d)
	for tour in 4:
		if reste <= 0.0: break
		if _vol.is_empty():
			for t in voie.trous:
				var bord: float = t[0] if sg > 0.0 else t[1]
				if (bord - s) * sg >= -0.02 and (bord - s) * sg <= reste:
					_vol = t; Jeu.son("elan", 0.9 if bleu() else 1.2); break
			for b in voie.barrages:
				if (b[0] - s) * sg > 0.0 and (b[0] - s) * sg <= reste + 1.2 and b[1] in ["papier", "feuille"] and couleur == "rouge" and not ObjetsW.ouvert(monde, reseau, b): _brule(b)
		var fin: float = voie.long if sg > 0.0 else 0.0
		var place := (fin - s) * sg
		if reste < place: s += sg * reste; reste = 0.0
		else:
			reste -= place
			var bout := 1 if sg > 0.0 else 0
			var n := reseau.suite(voie, bout, couleur)
			if n.is_empty():             # un butoir
				s = fin
				if absf(v) > 2.0: Jeu.son("coince", 1.0); _nez = 0.14
				v = 0.0; break
			var av := voie.sens(s) * sg
			voie = n[0]; s = 0.0 if n[1] == 0 else voie.long
			var g := 1.0 if n[1] == 0 else -1.0
			if g != sg: v = -v; regard = -regard; sg = g
			if reseau.noeuds[voie.bouts[n[1]]].size() > 2: Jeu.son("tic", 0.8, 0.6)
			_incline = lerpf(_incline, 0.0, 0.5); av = av
	if not _vol.is_empty():
		var u := clampf((s - _vol[0]) / maxf(0.1, _vol[1] - _vol[0]), 0.0, 1.0)
		var h: float = (1.5 if _vol[2] == "tremplin" else 1.1) * 4.0 * u * (1.0 - u)
		if _vol[2] == "trou": hy = maxf(hy, h); vhy = maxf(vhy, 0.0) if u < 0.5 else vhy
		else: hy = h
		if (s >= _vol[1] - 0.01 and v > 0.0) or (s <= _vol[0] + 0.01 and v < 0.0):
			_vol = []
			hy = 0.0 if hy < 0.3 else hy; vhy = 0.0
			if hy == 0.0: _retombe()

func _retombe() -> void:
	Jeu.son("chute", 0.8, 0.9)
	_nez = 0.13
	if monde.cam and pilote: monde.cam.secoue(0.12)
	Formes.particules(monde.lieu, global_position + Vector3.UP * 0.15, Color("ffd48a"), 10, 3.4, 0.06, 0.35, true)

func _brule(b: Array) -> void:
	if b[1] == "papier": Jeu.noter("barrages", monde.nom, int(b[2]))
	else: reseau.ouverts[int(b[2])] = true
	for x in get_tree().get_nodes_in_group("barrages"): if x.id == int(b[2]): x.brule()

# ---------------------------------------------------------------- à chaque pas
func _physics_process(dt: float) -> void:
	age += dt
	_sort = maxf(0.0, _sort - dt)
	_dit = maxf(0.0, _dit - dt)
	_cloche = maxf(0.0, _cloche - dt)
	if pilote and not is_instance_valid(pilote): pilote = null
	if pilote == null:
		avance(dt, _tout_seul(dt))
		_place(dt)
		_invite()
	_phares(dt)

func _invite() -> void:
	var h: Heros = monde.heros
	if h == null or _sort > 0.0 or not h.controle or monde.occupe or not _proche(h): return
	if h.etat in [Heros.E.SOL, Heros.E.AIR] and _dedans(h) and h.vy <= 0.5: monte(h); return      # on saute dedans
	if h.etat != Heros.E.SOL: return
	if monde.ui.invite_active() and monde.ui._invite != self: return
	monde.ui.invite(self, "monter")
	if Input.is_action_just_pressed("parler"): monte(h)

# Ocre est aux commandes (appelé par le héros, à chaque pas)
func conduit(dt: float, dir: Vector3, saute: bool) -> void:
	var tg := tangente()
	var k := clampf(dir.dot(Vector3(tg.x, 0, tg.z).normalized()) * 1.25, -1.0, 1.0) if dir.length() > 0.15 else 0.0
	avance(dt, k, saute)
	if absf(v) > 3.0 and signf(v) != regard: regard = signf(v)
	_place(dt)
	_descente(dt)
	_bouscule()
	if bloque and absf(v) < 0.4 and _dit <= 0.0 and absf(k) > 0.3: _dit = 7.0; Jeu.message.emit(_pourquoi(signf(k)), 3.4)

func _pourquoi(sg: float) -> String:
	for t in voie.trous:
		var d: float = ((t[0] if sg > 0.0 else t[1]) - s) * sg
		if d >= -0.1 and d < 3.0:
			if t[2] == "tremplin": return "Il faut plus d'élan. Recule un bon coup, et fonce !" if bleu() else "C'est trop loin pour lui. Il lui faudrait de la vitesse..."
			return "Un trou dans la voie. Fais-le sauter juste avant le bord !" if couleur == "vert" else "Un trou dans la voie. S'il pouvait bondir..."
	for b in voie.barrages:
		if absf(b[0] - s) < 3.0 and _barre(b): return {"grille": "Des barreaux. Même une ombre aurait du mal... quoique.", "forge": "La barrière est baissée. Elle se lèvera quand le feu brûlera."}.get(b[1], "Du papier, partout. Ça doit bien brûler.")
	return "L'aiguillage attend une autre couleur." if not reseau.devant(voie, 1 if sg > 0.0 else 0).is_empty() else "C'est le bout de la voie."

func _bouscule() -> void:                # lancé, il fait voler les taches
	if absf(v) < 4.0: return
	var nez := global_position + tangente() * signf(v) * 1.2 + Vector3.UP * 0.5
	for x in get_tree().get_nodes_in_group("taches"):
		if x.global_position.distance_to(nez) > 1.5 + float(x.rayon): continue
		if age - float(_vus.get(x, -9.0)) < 1.0: continue
		_vus[x] = age
		x.frappe("coup", pilote)

func _place(dt: float) -> void:
	var tg := voie.sens(s) * regard
	var plat := Vector3(tg.x, 0, tg.z)
	global_position = voie.ou(s) + Vector3.UP * (RAIL + hy)
	var tourne_ := atan2(tg.x, tg.z)
	var avant_ := rotation.y
	rotation = Vector3(-asin(clampf(tg.y, -0.8, 0.8)), tourne_, 0)
	var virage := clampf(angle_difference(avant_, tourne_) / maxf(dt, 0.001), -3.0, 3.0) if absf(v) > 1.0 and plat.length() > 0.1 else 0.0
	_incline = lerpf(_incline, -virage * absf(v) * 0.016, 1.0 - exp(-6.0 * dt))
	_nez = lerpf(_nez, 0.0, 1.0 - exp(-7.0 * dt))
	caisse.rotation = Vector3(_nez * sin(age * 22.0) * 0.6 + _nez * 0.5, 0, _incline)
	caisse.position.y = 0.012 * sin(age * 31.0) * clampf(absf(v) / LENT, 0.0, 1.0) if hy <= 0.0 else 0.0
	for r in roues: r.rotation.x += v * regard * dt / 0.27 * (-1.0 if r.rotation.y > 1.0 else 1.0)
	var but := 0.0
	if couleur == "violet" and pilote:
		for b in voie.barrages: if b[1] == "grille" and absf(b[0] - s) < 4.0: but = 1.0
	_aplat = move_toward(_aplat, but, 4.0 * dt)
	caisse.scale = Vector3(1.0 + 0.25 * _aplat, 1.0 - 0.94 * _aplat, 1.0 + 0.15 * _aplat)
	_ecoute(dt)

# le bruit de la voie : un « ta-tac » à chaque joint des rails, et entre les deux, il gronde ; dans les airs, plus rien
const JOINT := 4.4
var _gronde: AudioStreamPlayer
func _ecoute(dt: float) -> void:
	var pres := 1.0 if pilote else clampf(1.0 - monde.heros.global_position.distance_to(global_position) / 34.0, 0.0, 1.0)
	_son -= absf(v) * dt
	if _son <= 0.0 and absf(v) > 1.0 and hy <= 0.0: _son = JOINT; Jeu.son("rail", randf_range(0.95, 1.05) * (0.86 + 0.018 * absf(v)), pres * clampf(0.30 + 0.03 * absf(v), 0.0, 0.8))
	if _gronde == null:
		if Jeu._sons.get("rail_roule", []).is_empty(): return
		_gronde = AudioStreamPlayer.new(); _gronde.stream = Jeu._boucle(Jeu._sons["rail_roule"][0]); _gronde.bus = Jeu.MONDE; _gronde.volume_db = -60.0
		add_child(_gronde); _gronde.play()
	var fort: float = pres * clampf(absf(v) / LENT, 0.0, 1.6) * 0.55 * float(hy <= 0.0) * Jeu.reglages["sons"]
	_gronde.volume_db = linear_to_db(maxf(0.001, lerpf(db_to_linear(_gronde.volume_db), fort, 1.0 - exp(-9.0 * dt))))
	_gronde.pitch_scale = clampf(0.72 + 0.035 * absf(v), 0.7, 1.5)

func aplati() -> bool: return _aplat > 0.4
func siege() -> Vector3: return caisse.global_transform * SIEGE

func _phares(dt: float) -> void:
	var loin := couleur == "jaune"
	phare.light_energy = lerpf(phare.light_energy, 9.0 if loin else 0.0, 1.0 - exp(-5.0 * dt))
	phare.visible = phare.light_energy > 0.05
	lueur.omni_range = lerpf(lueur.omni_range, 13.0 if loin else 6.0, 1.0 - exp(-5.0 * dt))
	var c := 1.0 if not bloque or pilote == null else (1.0 if fmod(age, 0.5) < 0.25 else 0.1)
	if lampe: lampe.set_shader_parameter("lueur", (1.8 if loin else 1.1) * c)
	lueur.light_energy = (3.2 if loin else 1.4) * lerpf(0.4, 1.0, c)

func appelle_ici(id: String, ou_: float) -> void:      # (essais : posé là, avec Ocre dedans)
	voie = reseau.voie(id); s = ou_; v = 0.0; hy = 0.0; vhy = 0.0; _vol = []; regard = 1.0; _dit = 0.0; _but = -1.0
	_place(1.0)
# une cloche l'appelle : il disparaît, et revient en roulant, depuis « de »
var _but := -1.0
func vient(ou_: float) -> void: _but = ou_
func _tout_seul(_dt: float) -> float:
	if _but < 0.0: return 0.0
	var d := _but - s
	if absf(d) < 0.12: _but = -1.0; v = 0.0; Jeu.son("grince", 1.3, 0.3); return 0.0
	v = signf(d) * minf(7.0, sqrt(2.0 * 6.0 * absf(d)))          # (il arrive, il freine, il s'arrête juste devant)
	return 0.0
func appelle(id: String, ou_: float, de := -1.0) -> void:
	if pilote: return
	Formes.particules(monde.lieu, global_position + Vector3.UP * 0.8, Color("e8dcc8"), 18, 3.0, 0.12)
	voie = reseau.voie(id); s = clampf(de if de >= 0.0 else ou_, 0.0, voie.long); v = 0.0; hy = 0.0; vhy = 0.0; _vol = []
	_but = clampf(ou_, 0.0, voie.long)
	regard = signf(_but - s) if absf(_but - s) > 0.2 else regard
	_place(1.0)
	Formes.particules(monde.lieu, global_position + Vector3.UP * 0.8, Color("e8dcc8"), 18, 3.0, 0.12)
	Jeu.son("embarque", 0.9)
