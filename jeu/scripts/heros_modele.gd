extends Node3D
# Le corps d'Ocre et ses animations : tout est calculé (pas de fichier d'animation).
# Le modèle regarde vers +z ; l'origine est aux pieds.

var corps: Node3D          # tourne sur lui-même pour les saltos (pivot au centre)
var bassin: Node3D
var torse: Node3D
var tete: Node3D
var bras: Array[Node3D] = []
var avbras: Array[Node3D] = []
var cuisse: Array[Node3D] = []
var tibia: Array[Node3D] = []
var pinceau: Node3D
var dos: Node3D
var main: Node3D
var poils: ShaderMaterial
var foulard: Array[Node3D] = []
var phase := 0.0
var matieres: Array[ShaderMaterial] = []
var _pose := {}
var _ecrase := 1.0

const BLOUSE := Color("1f8a8c")
const BERET := Color("d8402b")
const PEAU := Color("f3bf98")
const CHEVEUX := Color("5a3322")
const PANTALON := Color("3d3560")
const BOTTES := Color("b8743a")
const FOULARD := Color("f2c233")

func _mat(c: Color) -> ShaderMaterial:
	var m := Formes.matiere(c)
	matieres.append(m)
	return m

func _ready() -> void:
	corps = Formes.noeud(self, Vector3(0, 0.8, 0))
	bassin = Formes.noeud(corps, Vector3(0, -0.28, 0))
	torse = Formes.noeud(bassin)
	var blouse := _mat(BLOUSE)
	var peau := _mat(PEAU)
	var clair := _mat(Color("f7ecd6"))
	Formes.pose(torse, Formes.tour([Vector2(0.0, -0.12), Vector2(0.25, -0.12), Vector2(0.27, -0.06), Vector2(0.235, 0.08), Vector2(0.21, 0.24),
		Vector2(0.17, 0.36), Vector2(0.08, 0.43), Vector2(0.0, 0.44)]), blouse)
	# des taches de peinture sur la blouse
	for d in [[0.6, 0.06, BERET], [-0.5, 0.17, FOULARD], [0.1, -0.03, Color("7a62c9")], [2.4, 0.1, Color("f7ecd6")]]:
		var a: float = d[0]
		Formes.pose(torse, Formes.boule(0.045, 10), Formes.matiere(d[2], 0.0, false), Vector3(sin(a) * 0.225, d[1], cos(a) * 0.225), Vector3(1, 1, 0.35), Vector3(0, a, 0))
	# le foulard : un anneau et deux pans qui volent
	var jaune := _mat(FOULARD)
	var an := TorusMesh.new()
	an.inner_radius = 0.09
	an.outer_radius = 0.19
	an.rings = 16
	an.ring_segments = 8
	Formes.pose(torse, an, jaune, Vector3(0, 0.40, 0), Vector3(1, 0.8, 1))
	var prec: Node3D = Formes.noeud(torse, Vector3(0.05, 0.40, -0.16))
	for i in 3:
		foulard.append(prec)
		Formes.pose(prec, Formes.boite(Vector3(0.12 - i * 0.015, 0.03, 0.17)), jaune, Vector3(0, 0, -0.08))
		prec = Formes.noeud(prec, Vector3(0, 0, -0.16))
	# la tête
	tete = Formes.noeud(torse, Vector3(0, 0.46, 0))
	Formes.pose(tete, Formes.boule(0.25, 24), peau, Vector3(0, 0.22, 0.0), Vector3(1.0, 0.96, 0.95))
	Formes.pose(tete, Formes.boule(0.055, 12), Formes.matiere(Color("e8936e"), 0.0, false), Vector3(0, 0.185, 0.236), Vector3(1, 0.9, 1))
	for s in [-1, 1]:
		var blanc := Formes.pose(tete, Formes.boule(0.062, 16), Formes.matiere(Color("fffaf0"), 0.15, false), Vector3(s * 0.085, 0.25, 0.196), Vector3(0.85, 1.25, 0.55), Vector3(0, s * 0.3, 0))
		var iris := Formes.pose(blanc, Formes.boule(0.040, 14), Formes.matiere(Color("20182c"), 0.0, false), Vector3(-s * 0.008, -0.004, 0.036), Vector3(0.95, 1.05, 0.9))
		Formes.pose(iris, Formes.boule(0.013, 8), Formes.matiere(Color.WHITE, 0.6, false), Vector3(0.012, 0.018, 0.032))
		Formes.pose(tete, Formes.boule(0.045, 10), Formes.matiere(Color("f0957a"), 0.0, false), Vector3(s * 0.155, 0.165, 0.175), Vector3(1, 0.7, 0.4))
		Formes.pose(tete, Formes.boule(0.06, 10), peau, Vector3(s * 0.245, 0.21, -0.01), Vector3(0.6, 1, 0.8))
		Formes.pose(tete, Formes.boite(Vector3(0.075, 0.018, 0.02)), Formes.matiere(CHEVEUX, 0.0, false), Vector3(s * 0.09, 0.345, 0.212), Vector3.ONE, Vector3(-0.25, 0, s * -0.12))
	var chev := _mat(CHEVEUX)
	Formes.pose(tete, Formes.boule(0.262, 20), chev, Vector3(0, 0.25, -0.035), Vector3(1.0, 0.92, 0.95))
	Formes.pose(tete, Formes.boule(0.09, 10), chev, Vector3(0.1, 0.40, 0.17), Vector3(1.3, 0.7, 0.9), Vector3(0, 0, -0.4))
	# le béret, un peu de travers
	var beret := _mat(BERET)
	var b := Formes.noeud(tete, Vector3(-0.02, 0.41, -0.02))
	b.rotation = Vector3(-0.12, 0, 0.2)
	Formes.pose(b, Formes.boule(0.30, 22), beret, Vector3(0.02, 0.03, -0.01), Vector3(1.05, 0.38, 1.05))
	Formes.pose(b, Formes.cylindre(0.22, 0.24, 0.06, 20), _mat(Color("a82c1e")), Vector3(0, -0.05, 0))
	Formes.pose(b, Formes.gelule(0.02, 0.1), beret, Vector3(0.02, 0.16, 0), Vector3.ONE, Vector3(0, 0, 0.3))
	# les bras et les jambes
	for s in [1, -1]:
		var e := Formes.noeud(torse, Vector3(s * 0.19, 0.33, 0))
		Formes.pose(e, Formes.gelule(0.068, 0.25), blouse, Vector3(0, -0.10, 0))
		var c := Formes.noeud(e, Vector3(0, -0.2, 0))
		Formes.pose(c, Formes.gelule(0.06, 0.2), blouse, Vector3(0, -0.07, 0))
		Formes.pose(c, Formes.cylindre(0.072, 0.066, 0.05), clair, Vector3(0, -0.15, 0))
		Formes.pose(c, Formes.boule(0.078, 12), peau, Vector3(0, -0.21, 0.0), Vector3(0.95, 1.1, 1))
		bras.append(e)
		avbras.append(c)
		var h := Formes.noeud(bassin, Vector3(s * 0.105, -0.06, 0))
		Formes.pose(h, Formes.gelule(0.085, 0.28), _mat(PANTALON), Vector3(0, -0.1, 0))
		var g := Formes.noeud(h, Vector3(0, -0.21, 0))
		Formes.pose(g, Formes.gelule(0.072, 0.22), _mat(PANTALON), Vector3(0, -0.06, 0))
		Formes.pose(g, Formes.cylindre(0.095, 0.088, 0.13), _mat(BOTTES), Vector3(0, -0.13, 0))
		Formes.pose(g, Formes.boule(0.105, 14), _mat(BOTTES), Vector3(0, -0.195, 0.055), Vector3(0.92, 0.66, 1.45))
		cuisse.append(h)
		tibia.append(g)
	# le grand pinceau, dans le dos ou à la main
	dos = Formes.noeud(torse, Vector3(0, 0.2, -0.27))
	dos.rotation = Vector3(0, 0, 0.75)
	main = Formes.noeud(avbras[1], Vector3(0, -0.22, 0.02))
	pinceau = Formes.noeud(dos)
	Formes.pose(pinceau, Formes.cylindre(0.024, 0.036, 0.95, 10), _mat(Color("c98a45")), Vector3(0, 0.0, 0))
	Formes.pose(pinceau, Formes.cylindre(0.05, 0.075, 0.16, 12), _mat(Color("c9ccd6")), Vector3(0, 0.54, 0))
	poils = Formes.matiere(BERET, 0.15)
	Formes.pose(pinceau, Formes.tour([Vector2(0.07, 0.0), Vector2(0.105, 0.08), Vector2(0.10, 0.17), Vector2(0.05, 0.27), Vector2(0.0, 0.33)], 14), poils, Vector3(0, 0.61, 0))

func _vers(n: Node3D, r: Vector3, k: float) -> void:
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
	for i in 2:
		_vers(bras[i], Vector3(bx[i], 0, bz[i]), k)
		_vers(avbras[i], Vector3(ax[i], 0, 0), k)
		_vers(cuisse[i], Vector3(cx[i], 0, cz[i]), k)
		_vers(tibia[i], Vector3(gx[i], 0, 0), k)
	_vers(torse, tor, k)
	_vers(tete, tet, k)
	bassin.position.y = lerpf(bassin.position.y, bas_y, k)
	if direct: corps.rotation.x = tour_x
	else:
		corps.rotation.x = wrapf(corps.rotation.x, -PI, PI) if absf(corps.rotation.x) > PI else corps.rotation.x
		corps.rotation.x = lerpf(corps.rotation.x, tour_x, k * 0.8)
	corps.position.y = lerpf(corps.position.y, 0.8 if h.etat != E.GLISSE else 0.34, k)
	# le pinceau change de place
	var ou := main if en_main else dos
	if pinceau.get_parent() != ou:
		pinceau.reparent(ou, false)
		pinceau.position = Vector3(0, 0.25, 0.0) if not en_main else Vector3(0, -0.1, 0.3)
		pinceau.rotation = Vector3.ZERO if not en_main else Vector3(PI * 0.62, 0, 0)
	if h.etat == E.FIGE and en_main: pinceau.rotation = Vector3(PI, 0, 0); pinceau.position = Vector3(0, -0.35, 0)
	# le foulard vole avec la vitesse
	var vent := clampf(Vector3(h.velocity.x, 0, h.velocity.z).length() / 9.0, 0.0, 1.3)
	for i in 3:
		var o := sin(Time.get_ticks_msec() * 0.009 - i * 0.9) * (0.08 + 0.22 * vent)
		foulard[i].rotation = foulard[i].rotation.lerp(Vector3((0.95 if i == 0 else 0.15) * (vent - 1.0) + clampf(h.velocity.y * 0.03, -0.6, 0.6), o, 0), k)
	# écrasement et étirement
	var cible := 1.0
	if h.etat == E.AIR: cible = 1.0 + clampf(absf(h.vy) * 0.006, 0.0, 0.1)
	elif h.etat == E.SOL and h.t < 0.09 and h.t_sol < 0.1: cible = 0.84
	elif h.etat == E.PILON_SOL: cible = 0.8 if h.t < 0.12 else 1.0
	_ecrase = lerpf(_ecrase, cible, 1.0 - exp(-26.0 * dt))
	scale = Vector3(1.0 / sqrt(_ecrase), _ecrase, 1.0 / sqrt(_ecrase))
	visible = h.invincible <= 0.0 or h.etat == E.BLESSE or fmod(h.invincible, 0.16) > 0.07
