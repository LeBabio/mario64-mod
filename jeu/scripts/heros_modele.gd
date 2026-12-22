extends Node3D
# Les animations d'Ocre : tout est calculé (pas de fichier d'animation). Le corps vient de outils/personnages.py.
# Il regarde vers +z ; l'origine est aux pieds.

var peau := Corps.new("ocre", true)
var pinceau := Corps.new("pinceau", true)
var corps: Corps.Os        # tourne sur lui-même pour les saltos (pivot au centre)
var bassin: Corps.Os
var torse: Corps.Os
var tete: Corps.Os
var bras: Array[Corps.Os] = []
var avbras: Array[Corps.Os] = []
var cuisse: Array[Corps.Os] = []
var tibia: Array[Corps.Os] = []
var foulard: Array[Corps.Os] = []
var dos: Node3D
var main: Node3D
var phase := 0.0
var geste := ""             # une pose demandée par l'histoire : "dort", "salue", "surpris"
var _ecrase := 1.0
var _bas_y := -0.28
var _corps_y := 0.8

func _ready() -> void:
	add_child(peau)
	var o := peau.os
	corps = o["corps"]; bassin = o["bassin"]; torse = o["torse"]; tete = o["tete"]
	for c in ["G", "D"]:
		bras.append(o["bras" + c]); avbras.append(o["avbras" + c]); cuisse.append(o["cuisse" + c]); tibia.append(o["tibia" + c])
	for i in 3: foulard.append(o["foulard%d" % i])
	dos = Node3D.new()
	dos.rotation = Vector3(0, 0, 0.75)
	peau.attache("dos", dos)
	main = Node3D.new()
	peau.attache("mainD", main)
	dos.add_child(pinceau)
	habille()

# les tenues achetées au marché : on échange des teintes
const TENUES := {"beret": ["e2492f", "a82f20"], "blouse": ["18949c", "127078"]}
func habille() -> void:
	var de := PackedVector3Array(); var en := PackedVector3Array()
	for k in TENUES:
		var c: String = Jeu.partie["porte"].get(k, "")
		if c == "": continue
		for i in 2:
			var a := Color(TENUES[k][i]).srgb_to_linear()
			var b := Color(c).darkened(0.28 * i).srgb_to_linear()
			de.append(Vector3(a.r, a.g, a.b)); en.append(Vector3(b.r, b.g, b.b))
	var n := de.size()
	de.resize(4); en.resize(4)
	for m in peau.matieres:
		m.set_shader_parameter("de", de); m.set_shader_parameter("en", en); m.set_shader_parameter("echanges", n)

func _mine(h) -> void:
	var s := 0.7; var b := 0.0; var hu := 0.0; var r := Vector2.ZERO
	match h.etat:
		Heros.E.BLESSE: s = -0.9; b = 0.8; hu = -1.0
		Heros.E.FIGE: s = 1.3; b = 0.9
		Heros.E.PILON, Heros.E.PLONGEON: s = 0.2; hu = 0.8; b = 0.3
		Heros.E.AIR:
			s = 1.0; b = 0.6 if h.figure in ["triple", "long", "haut"] else 0.0
			if h.vy < -14.0: s = -0.5; b = 0.7; hu = -0.9
		Heros.E.NAGE: s = 0.3
	if h.coup > 0.0: hu = 0.8; s = 0.4; b = 0.35
	if h.vie == 1 and h.etat == Heros.E.SOL: s = -0.4; hu = -0.8
	match geste:
		"surpris": s = -0.3; b = 1.0; hu = -1.0; r = Vector2(0, 0.5)
		"triste": s = -0.8; hu = -1.0; r = Vector2(0, -0.5)
	if h.etat == Heros.E.SOL and h.v < 0.3 and geste == "": r = Vector2(sin(Time.get_ticks_msec() * 0.0007) * 0.6, 0.0)
	peau.mine("sourire", s); peau.mine("humeur", hu); peau.mine("regard", r)
	if peau.parle <= 0.0: peau.mine("bouche", b)
	if geste == "dort": peau.clin = -0.07; peau.mine("ouvert", 0.0)

func _vers(n: Corps.Os, r: Vector3, k: float) -> void:
	n.rotation = n.rotation.lerp(r, k)

func anime(h, dt: float) -> void:
	var k := 1.0 - exp(-18.0 * dt)
	const E = Heros.E
	# (rotations visées : bras 0 = gauche, 1 = droit ; x négatif = vers l'avant)
	var bx := [0.0, 0.0]; var bz := [0.18, -0.18]; var ax := [-0.35, -0.35]
	var cx := [0.0, 0.0]; var gx := [0.05, 0.05]; var cz := [0.0, 0.0]
	var tor := Vector3.ZERO; var tet := Vector3.ZERO; var bas_y := -0.28; var tour_x := 0.0; var direct := false
	var en_main := false
	var vitesse: float = h.v
	match h.etat:
		E.SOL:
			var u := clampf(vitesse / 9.6, 0.0, 1.2)
			phase += vitesse * dt * 1.55 + (0.0 if vitesse > 0.3 else dt * 0.0)
			var s := sin(phase)
			if h.derape > 0.0:
				tor.x = -0.35; cx = [-0.9, -0.3]; gx = [0.4, 0.2]; bx = [-0.8, 0.6]; bz = [0.7, -0.7]; bas_y = -0.34
			elif vitesse > 0.3:
				cx = [-s * (0.35 + 0.75 * u), s * (0.35 + 0.75 * u)]
				gx = [0.15 + maxf(0.0, -cos(phase)) * 1.5 * u, 0.15 + maxf(0.0, cos(phase)) * 1.5 * u]
				bx = [s * (0.3 + 0.8 * u), -s * (0.3 + 0.8 * u)]
				ax = [-0.4 - 0.9 * u, -0.4 - 0.9 * u]
				tor.x = 0.06 + 0.26 * u; tor.y = s * 0.16 * u; tet.x = -0.18 * u
				bas_y = -0.28 + absf(cos(phase)) * 0.055 * u - 0.03 * u
			else:
				var r := sin(Time.get_ticks_msec() * 0.0022)
				tor.x = 0.02 * r; bas_y = -0.285 + 0.006 * r; bz = [0.2 + 0.02 * r, -0.2 - 0.02 * r]
				tet.y = 0.35 * sin(Time.get_ticks_msec() * 0.0006) * smoothstep(1.5, 3.0, h.t)
		E.BAS:
			phase += vitesse * dt * 2.2
			cx = [-1.35 + sin(phase) * 0.3, -1.35 - sin(phase) * 0.3]; gx = [1.9, 1.9]; bas_y = -0.46; tor.x = 0.55; tet.x = -0.45; bx = [-0.6, -0.6]
		E.AIR:
			var p: float = h.t
			match h.figure:
				"saut", "tombe":
					var m: bool = h.vy > 0.0
					bx = [-2.5 if m else -1.2, 0.5]; bz = [0.25, -0.5]; cx = [-0.9, 0.35] if m else [-0.5, 0.15]; gx = [1.1, 0.5]; tor.x = 0.1
				"double":
					bx = [-2.7, -2.7]; bz = [0.35, -0.35]; cx = [-0.25, 0.3]; gx = [0.5, 0.9]
				"triple":
					var q := clampf((p - 0.05) / 0.62, 0.0, 1.0)
					tour_x = q * TAU * 1.0; direct = q < 1.0
					if q < 1.0: cx = [-1.7, -1.7]; gx = [1.9, 1.9]; bx = [-1.2, -1.2]; ax = [-1.2, -1.2]; tor.x = 0.5
					else: bx = [-2.6, -2.6]; bz = [0.8, -0.8]; cx = [-0.3, 0.3]
				"plane":
					bx = [-3.05, -3.05]; ax = [-0.1, -0.1]; bz = [0.10, -0.10]; tor.x = 0.12; tet.x = -0.2
					cx = [-0.35 + 0.22 * sin(p * 4.0), -0.15 - 0.22 * sin(p * 4.0)]; gx = [0.5, 0.7]
				"vert":
					var q := clampf(p / 0.7, 0.0, 1.0)
					bx = [-2.7, -2.7]; bz = [0.7, -0.7]; cx = [-0.2, 0.25]; cz = [0.2, -0.2]; tor.y = q * TAU; if q >= 1.0: tor.y = 0.0
				"haut":
					bx = [-3.0, -3.0]; cx = [0.1, 0.1]; bz = [0.1, -0.1]
				"arriere", "cote":
					var q := clampf(p / 0.6, 0.0, 1.0)
					tour_x = -q * TAU; direct = q < 1.0
					cx = [-1.1, -1.1]; gx = [1.3, 1.3]; bx = [-1.6, -1.6]
				"long":
					tor.x = 0.85; tet.x = -0.6; bx = [-2.4, -2.4]; cx = [0.6, 0.9]; gx = [0.3, 0.3]; bas_y = -0.2
				"mur":
					bx = [-1.8, 0.7]; bz = [0.5, -0.9]; cx = [-1.2, 0.4]; gx = [1.4, 0.2]; tor.x = 0.15
				"roulade":
					var q := clampf(p / 0.4, 0.0, 1.0)
					tour_x = q * TAU; direct = q < 1.0
					cx = [-1.8, -1.8]; gx = [2.0, 2.0]; bx = [-1.0, -1.0]; tor.x = 0.7
			if h._colle:
				tor.x = -0.1; bx = [-2.6, -2.6]; bz = [0.5, -0.5]; cx = [-1.0, -0.4]; gx = [1.4, 1.0]; tet.x = -0.3
		E.PLONGEON:
			tour_x = 1.35 - clampf(h.vy, -6, 6) * 0.05; bx = [-2.9, -2.9]; ax = [0, 0]; cx = [0.15, -0.1]; tet.x = -0.7
		E.GLISSE:
			tour_x = 1.5; bx = [-2.9, -2.9]; ax = [0, 0]; cx = [0.1, 0.1]; tet.x = -0.9; bas_y = -0.28
		E.PILON:
			var q := clampf(h.t / 0.24, 0.0, 1.0)
			tour_x = q * TAU; direct = q < 1.0
			cx = [-1.6, -1.6]; gx = [1.0, 1.0]; tor.x = 0.1; bx = [-0.4, -0.4]; bz = [1.0, -1.0]
		E.PILON_SOL:
			cx = [-1.5, -1.5]; gx = [0.4, 0.4]; cz = [0.3, -0.3]; bas_y = -0.62; bx = [0.3, 0.3]; bz = [0.9, -0.9]
		E.CORNICHE:
			bx = [-2.95, -2.95]; bz = [0.12, -0.12]; ax = [-0.1, -0.1]; cx = [-0.25, 0.1]; gx = [0.5, 0.3]; tet.x = -0.35
			if h._monte >= 0.0: bx = [-1.0, -1.0]; cx = [-1.5, 0.2]; tor.x = 0.7
		E.GRIMPE:
			phase += (absf(h.vy) + h.vh.length()) * dt * 1.7
			var s := sin(phase)
			bx = [-2.4 - 0.5 * s, -2.4 + 0.5 * s]; bz = [0.25, -0.25]; ax = [-0.5, -0.5]
			cx = [-0.9 + 0.5 * s, -0.9 - 0.5 * s]; gx = [1.3, 1.3]; cz = [0.3, -0.3]; tet.x = -0.3
		E.NAGE:
			var dv: float = h.vh.length()
			phase += (3.0 + dv * 0.9) * dt
			tour_x = 0.25 + clampf(dv / 6.4, 0, 1) * 0.95 - clampf(h.vy, -6, 6) * 0.10
			var s := sin(phase)
			bx = [-1.9 + s * 0.9, -1.9 + s * 0.9]; bz = [0.6 + 0.6 * cos(phase), -0.6 - 0.6 * cos(phase)]
			cx = [s * 0.5, -s * 0.5]; gx = [0.4, 0.4]; tet.x = -0.6 * clampf(dv / 6.4, 0, 1)
		E.BLESSE:
			tour_x = -0.7; bx = [-1.6, -1.6]; bz = [0.9, -0.9]; cx = [-1.0, -0.8]; gx = [0.4, 0.6]; tet.x = 0.4
		E.FIGE:
			var q := smoothstep(0.1, 0.45, h.t)
			tour_x = 0.0; en_main = true
			bx = [-0.2, -3.0 * q]; bz = [0.9 * q, -0.15]; ax = [-1.1 * q, -0.1]; cz = [0.15, -0.15]; tet.x = -0.25 * q
	if h.coup > 0.0:
		en_main = true
		var q: float = 1.0 - h.coup / 0.32
		var sens := 1.0 if h.coup_n == 0 else -1.0
		tor.y = lerpf(-1.1, 1.1, smoothstep(0.0, 0.6, q)) * sens
		bx[1] = -1.55; bz[1] = 0.0; ax[1] = 0.0; k = 1.0 - exp(-45.0 * dt)
	match geste:
		"dort": tour_x = -1.45; bx = [0.1, 0.1]; bz = [0.5, -0.5]; ax = [-0.2, -0.9]; cx = [-0.1, -0.5]; gx = [0.1, 0.9]; tet = Vector3(0.1, 0.4, 0)
		"salue": bx[1] = -2.9; bz[1] = -0.25 + sin(Time.get_ticks_msec() * 0.012) * 0.35; ax[1] = -0.3
		"surpris": bx = [-0.9, -0.9]; bz = [0.9, -0.9]; ax = [-1.0, -1.0]; tor.x = -0.18; tet.x = -0.1
		"triste": tet.x = 0.4; tor.x = 0.12; bx = [0.05, 0.05]; ax = [-0.1, -0.1]
	for i in 2:
		_vers(bras[i], Vector3(bx[i], 0, bz[i]), k)
		_vers(avbras[i], Vector3(ax[i], 0, 0), k)
		_vers(cuisse[i], Vector3(cx[i], 0, cz[i]), k)
		_vers(tibia[i], Vector3(gx[i], 0, 0), k)
	_vers(torse, tor, k)
	_vers(tete, tet, k)
	_bas_y = lerpf(_bas_y, bas_y, k)
	bassin.decale = Vector3(0, _bas_y + 0.28, 0)
	var rx: float = corps.rotation.x
	if direct: rx = tour_x
	else:
		if absf(rx) > PI: rx = wrapf(rx, -PI, PI)
		rx = lerpf(rx, tour_x, k * 0.8)
	corps.rotation = Vector3(rx, 0, 0)
	_corps_y = lerpf(_corps_y, 0.8 if h.etat != E.GLISSE else 0.34, k)
	corps.decale = Vector3(0, _corps_y - 0.8, 0)
	# le pinceau change de place
	var ou := main if en_main else dos
	if pinceau.get_parent() != ou:
		pinceau.reparent(ou, false)
		pinceau.position = Vector3(0, 0.12, 0.0) if not en_main else Vector3(0, -0.1, 0.3)
		pinceau.rotation = Vector3.ZERO if not en_main else Vector3(PI * 0.62, 0, 0)
	if h.etat == E.FIGE and en_main: pinceau.rotation = Vector3(PI, 0, 0); pinceau.position = Vector3(0, -0.35, 0)
	_mine(h)
	peau.vit(dt)
	# le foulard vole avec la vitesse
	var vent := clampf(Vector3(h.velocity.x, 0, h.velocity.z).length() / 9.0, 0.0, 1.3)
	for i in 3:
		var o := sin(Time.get_ticks_msec() * 0.009 - i * 0.9) * (0.08 + 0.22 * vent)
		foulard[i].rotation = foulard[i].rotation.lerp(Vector3((0.95 if i == 0 else 0.15) * (vent - 1.0) + (0.35 if i == 0 else 0.0) + clampf(h.velocity.y * 0.03, -0.6, 0.6), o, 0), k)
	# écrasement et étirement
	var cible := 1.0
	if h.etat == E.AIR: cible = 1.0 + clampf(absf(h.vy) * 0.006, 0.0, 0.1)
	elif h.etat == E.SOL and h.t < 0.09 and h.t_sol < 0.1: cible = 0.84
	elif h.etat == E.PILON_SOL: cible = 0.8 if h.t < 0.12 else 1.0
	_ecrase = lerpf(_ecrase, cible, 1.0 - exp(-26.0 * dt))
	peau.scale = Vector3(1.0 / sqrt(_ecrase), _ecrase, 1.0 / sqrt(_ecrase))
	visible = h.invincible <= 0.0 or h.etat == E.BLESSE or fmod(h.invincible, 0.16) > 0.07
