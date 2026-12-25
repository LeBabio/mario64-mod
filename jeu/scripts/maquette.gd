class_name Maquette
extends Node3D
# Le pays en papier mâché, sur une table, à côté d'un cadre de Sienne : on y peint une parcelle, et la vraie change (scripts/parcelles.gd).
# Elle est tournée comme le pays : ce qu'on voit derrière la table, c'est ce qu'il y a dessus.

const HAUT := 0.84                      # le dessus de la table
const EFFET := {"jaune": "du blé", "bleu": "de l'eau", "vert": "une colline", "rouge": "de l'air chaud", "": "comme avant"}
const TACHES := {"jaune": Color("f4b81f"), "bleu": Color("3f97e8"), "vert": Color("5cb83c"), "rouge": Color("ee4a34"), "": Color("f3ead6")}
var carte: Parcelles
var monde
var o: Dictionary
var id := 0
var r := 60.0                          # ce qu'elle montre, en mètres
var large := 1.2                       # et ce que ça fait sur la table
var e := 0.02                          # l'échelle
var liste: Array = []
var pays: Node3D                       # tout ce qui est à l'échelle
var minis := {}                        # nom -> {dalle, eau, ble, air...}
var ligne_eau: MeshInstance3D
var pinceau: Corps
var anneau: MeshInstance3D
var pots := {}
var panneau: Control
var choisi := 0
var encre := ""
var ouverte := false
var bas := -7.0
var _but := Vector3.ZERO
var _pose := 0.0
var _age := 0.0

func _init(c: Parcelles, d: Dictionary) -> void:
	carte = c; monde = c.monde; o = d
	id = int(d["id"]); r = float(d["r"]); large = 1.24 * float(d["t"])
	liste = d["parcelles"]
	e = large / r
func reussi() -> bool: return Jeu.fait("t_sienne_%d" % id)
func juste() -> bool: return o["croquis"].keys().all(func(n): return Parcelles.etat(n) == o["croquis"][n])
func couleurs() -> Array: return (["bleu"] if liste[choisi] == "riviere" else Parcelles.QUATRE).filter(func(k): return Jeu.a_couleur(k)) + [""]
func vers_la_vue() -> Vector3:          # du côté où l'on arrive
	var a := deg_to_rad(float(o["angle"]))
	return Vector3(-sin(a), 0, -cos(a))

func _ready() -> void:
	name = "maquette_%d" % id
	add_to_group("maquettes")
	var bois := Formes.matiere(Color("9a6238")); var clair := Formes.matiere(Color("c98f58"))
	var R := large + 0.13
	Formes.pose(self, Formes.tour([Vector2(0.0, HAUT - 0.09), Vector2(R - 0.05, HAUT - 0.09), Vector2(R, HAUT - 0.05), Vector2(R, HAUT + 0.03), Vector2(R - 0.03, HAUT + 0.055), Vector2(R - 0.075, HAUT + 0.05), Vector2(R - 0.09, HAUT), Vector2(0.0, HAUT)], 48), clair)
	Formes.pose(self, Formes.tour([Vector2(0.13, 0.0), Vector2(0.13, 0.05), Vector2(0.09, 0.12), Vector2(0.075, 0.42), Vector2(0.12, 0.62), Vector2(0.34, HAUT - 0.09)], 18), bois)
	for i in 3:
		var a := TAU * i / 3.0 + deg_to_rad(float(o["angle"]))
		Formes.pose(self, Formes.boite(Vector3(0.10, 0.09, 0.62 * large)), bois, Vector3(sin(a) * 0.30 * large, 0.085, cos(a) * 0.30 * large), Vector3.ONE, Vector3(0.09, a, 0))
		Formes.pose(self, Formes.boule(0.075, 10), bois, Vector3(sin(a) * 0.60 * large, 0.045, cos(a) * 0.60 * large))
	# les pots, sur une planchette, du côté de la vue
	var v := vers_la_vue(); var w := Vector3(v.z, 0, -v.x)
	var tab := Formes.noeud(self, v * (R + 0.11) + Vector3.UP * (HAUT - 0.03))
	tab.rotation.y = atan2(v.x, v.z)
	Formes.pose(tab, Formes.boite(Vector3(1.14, 0.045, 0.26)), clair)
	for s in [-1, 1]: Formes.pose(tab, Formes.boite(Vector3(0.05, 0.05, 0.30)), bois, Vector3(s * 0.42, -0.045, -0.06))
	var verre := [Vector2(0.0, 0.0), Vector2(0.066, 0.0), Vector2(0.075, 0.02), Vector2(0.075, 0.115), Vector2(0.066, 0.13), Vector2(0.055, 0.125)]
	for i in 5:
		var k: String = (Parcelles.QUATRE + [""])[i]
		var q := Formes.noeud(tab, Vector3((i - 2) * 0.205, 0.022, 0.0))
		Formes.pose(q, Formes.tour(verre, 16), Formes.matiere(Color("efe6d2")))
		var su: bool = k == "" or Jeu.a_couleur(k)
		var m := Formes.matiere(TACHES[k] if su else Color("8e877c"), 0.12 if su and k != "" else 0.0, false)
		if su: m.set_shader_parameter("vivant", 1.0)
		if k == "": Formes.pose(q, Formes.boite(Vector3(0.105, 0.075, 0.085)), Formes.matiere(Color("f2cf6a")), Vector3(0, 0.135, 0), Vector3.ONE, Vector3(0.10, 0.3, 0.16))      # l'éponge, qui dépasse de son pot
		else: Formes.pose(q, Formes.cylindre(0.060, 0.060, 0.02, 16), m, Vector3(0, 0.108, 0))
		pots[k] = q
	var c := CollisionShape3D.new()
	var k := CylinderShape3D.new()
	k.radius = R; k.height = 1.0
	c.shape = k; c.position.y = 0.5
	var b := StaticBody3D.new()
	b.collision_layer = 16; b.collision_mask = 0
	b.add_child(c)
	add_child(b)

# ---------------------------------------------------------------- le petit pays (il se construit quand on approche)
func _matiere(image := false, t := Vector4(1, 1, 1, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/maquette.gdshader")
	m.set_shader_parameter("centre", Vector3(o["centre"][0], 0, o["centre"][1]))
	m.set_shader_parameter("bord", r * 1.004)
	m.set_shader_parameter("par_image", image)
	m.set_shader_parameter("teinte", t)
	if image: m.set_shader_parameter("image", load(Avance.image("sol_" + monde.nom)))
	return m
func haut(x: float, z: float) -> float:                    # la hauteur du vrai pays, autour du milieu de la maquette ; sous une parcelle, celle de son bord
	for q in liste:
		if q == "riviere": continue
		var p: Parcelles.Parcelle = carte.l[q]
		if Vector2(p.position.x - o["centre"][0] - x, p.position.z - o["centre"][1] - z).length() < p.r + 0.4: return p.position.y - 0.25
	return _grille(x, z)
func _grille(x: float, z: float) -> float:
	var n := int(o["n"]); var h: Array = o["h"]
	var u := clampf((x + r) / (2.0 * r) * (n - 1), 0.0, n - 1.001); var v := clampf((z + r) / (2.0 * r) * (n - 1), 0.0, n - 1.001)
	var i := int(u); var j := int(v)
	return lerpf(lerpf(h[j * n + i], h[j * n + i + 1], u - i), lerpf(h[(j + 1) * n + i], h[(j + 1) * n + i + 1], u - i), v - j) * 0.01
func _batit() -> void:
	pays = Formes.noeud(self)
	bas = 1000.0
	const T := 46; const A := 96
	var P: Array[Vector2] = [Vector2.ZERO]
	for i in range(1, T + 1): for j in A: P.append(Vector2(sin(TAU * j / A), cos(TAU * j / A)) * r * i / T)
	var v := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	var ca: Array = monde.infos["carte"]
	for q in P:
		var y := haut(q.x, q.y)
		bas = minf(bas, y)
		v.append(Vector3(q.x, y, q.y))
		u.append(Vector2((o["centre"][0] + q.x - ca[0]) / (ca[2] - ca[0]), (o["centre"][1] + q.y - ca[1]) / (ca[3] - ca[1])))
		c.append(Color.WHITE)
	var k := func(i: int, j: int) -> int: return 0 if i == 0 else 1 + (i - 1) * A + (j % A)
	for j in A: ix.append_array([0, k.call(1, j + 1), k.call(1, j)])
	for i in range(1, T): for j in A: ix.append_array([k.call(i, j), k.call(i, j + 1), k.call(i + 1, j + 1), k.call(i, j), k.call(i + 1, j + 1), k.call(i + 1, j)])
	bas -= 1.2
	for j in A + 1:                                         # la tranche : du papier mâché
		var q := P[k.call(T, j)]
		for y in [haut(q.x, q.y), bas]: v.append(Vector3(q.x, y, q.y)); u.append(Vector2.ONE * 0.001); c.append(Color("b99a74"))
	var n0 := P.size()
	for j in A: ix.append_array([n0 + j * 2, n0 + j * 2 + 2, n0 + j * 2 + 3, n0 + j * 2, n0 + j * 2 + 3, n0 + j * 2 + 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in v.size(): st.set_uv(u[i]); st.set_color(c[i]); st.set_smooth_group(0 if i < n0 else 1); st.add_vertex(v[i])
	for i in ix: st.add_index(i)
	st.generate_normals()
	var sol := Formes.pose(pays, st.commit(), _matiere(true))
	sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pays.scale = Vector3(e, e * 1.15, e)
	pays.position.y = HAUT + 0.004 - bas * e * 1.15
	var i_loin: Dictionary = Lointains.index()["maquettes"]
	var nom := "maquette_%d" % id
	if i_loin.has(nom):
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Corps.tableaux_loin(Lointains.DOSSIER, nom, i_loin[nom]))
		Formes.pose(pays, am, _matiere()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in liste: _mini(q)
	pinceau = Corps.new(Pinceaux.modele(Pinceaux.mien()), true)
	add_child(pinceau)
	pinceau.scale = Vector3.ONE * 0.62
	pinceau.visible = false
	var t := TorusMesh.new()
	t.inner_radius = 0.955; t.outer_radius = 1.045; t.rings = 40; t.ring_segments = 8
	var or_ := Formes.matiere(Color("ffd24a"), 0.7, false); or_.set_shader_parameter("vivant", 2.0)
	anneau = Formes.pose(pays, t, or_)
	anneau.visible = false

# une parcelle, en tout petit : exagérée, pour qu'on la reconnaisse
func _mini(q: String) -> void:
	var c := Vector3(o["centre"][0], 0, o["centre"][1])
	if q == "riviere":
		var x := Formes.noeud(pays)
		for f in monde.infos["riviere"]["eaux"]:
			var p := PlaneMesh.new()
			p.size = Vector2(f[2] - f[0], f[3] - f[1]); p.subdivide_width = 30; p.subdivide_depth = 20
			var g := Formes.pose(x, p, _matiere(false, Vector4(0.28, 0.66, 0.96, 1.0)), Vector3((f[0] + f[2]) / 2, f[4], (f[1] + f[3]) / 2) - c)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.material_override.set_shader_parameter("centre", Vector3(o["centre"][0], 0, o["centre"][1]) + g.position)
			g.material_override.set_shader_parameter("milieu", Vector2(o["centre"][0], o["centre"][1]))
		minis[q] = {"noeud": x}
		_etat_mini(q, 1.0 if Parcelles.etat(q) == "bleu" else 0.0)
		return
	var p: Parcelles.Parcelle = carte.l[q]
	var x := Formes.noeud(pays, p.position - c)
	minis[q] = {"noeud": x, "c": "?"}
	_change_mini(q, Parcelles.etat(q), 0.0)
func _etat_mini(q: String, k: float) -> void:             # la rivière
	var x: Node3D = minis[q]["noeud"]
	x.visible = k > 0.02
	x.position.y = -6.5 * (1.0 - k)
func _change_mini(q: String, c: String, d: float) -> void:
	if q == "riviere":
		var a := 1.0 if c == "bleu" else 0.0
		if d <= 0.0: _etat_mini(q, a)
		elif absf(minis[q]["noeud"].position.y) > 0.1 or a < 0.5: create_tween().tween_method(func(k): _etat_mini(q, k), 1.0 - a, a, d)
		return
	var m: Dictionary = minis[q]
	if m["c"] == c: return
	m["c"] = c
	var p: Parcelles.Parcelle = carte.l[q]
	var x: Node3D = m["noeud"]
	var vieux: Node3D = m.get("forme")
	var f := Formes.noeud(x)
	m["forme"] = f
	var t: Vector4 = Parcelles.TEINTE[c]
	var am := _rond(p, c)
	var g := Formes.pose(f, am, _matiere(true, Vector4(t.x, t.y, t.z, minf(1.0, t.w * 1.15)) if c != "bleu" else Vector4(0.28, 0.66, 0.96, 1.0)))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.material_override.set_shader_parameter("centre", p.position)
	if c == "jaune":
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Formes.cylindre(0.12, 0.42, 3.0, 5)
		var s: Array = p._semis(150, 5)
		mm.instance_count = s.size()
		for i in s.size(): mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3((s[i][1] - 0.5) * 0.5, 0, (s[i][2] - 0.5) * 0.5)).scaled(Vector3(1, 0.8 + 0.5 * s[i][1], 1)), Vector3(s[i][0].x, 1.4, s[i][0].y)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Formes.matiere(Color("f2bd3c"), 0.05, false)
		mi.material_override.set_shader_parameter("vivant", 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(mi)
	if c == "rouge":
		var air := Vent.colonne(15.0, p.r * 0.55, 9, 3)
		air.regle({"vitesse": 7.0, "pas": 9.0, "trait": 5.0, "large": 0.34, "pres": Vector2(-1.0, -0.5)})
		f.add_child(air)
	if d <= 0.0:
		if vieux: vieux.queue_free()
		return
	f.scale = Vector3(0.05, 0.05, 0.05)
	f.create_tween().tween_property(f, "scale", Vector3.ONE, d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if vieux: get_tree().create_timer(d * 0.7).timeout.connect(vieux.queue_free)
func _rond(p: Parcelles.Parcelle, c: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ca: Array = monde.infos["carte"]
	var pt := func(q: Vector2):
		st.set_smooth_group(0)
		st.set_color(Color.WHITE)
		st.set_uv(Vector2((p.position.x + q.x - ca[0]) / (ca[2] - ca[0]), (p.position.z + q.y - ca[1]) / (ca[3] - ca[1])))
		var y := 0.12 if c == "bleu" else 0.12 + Parcelles.forme(c, q, p.r, p.vers) * 1.5
		st.add_vertex(Vector3(q.x, y if q.length() < p.r else -0.6, q.y))
	pt.call(Vector2.ZERO)
	for i in range(1, 12): for j in 40: pt.call(Vector2(sin(TAU * j / 40), cos(TAU * j / 40)) * p.r * minf(i / 10.0, 1.02))
	for j in 40:
		for x in [0, 1 + (j + 1) % 40, 1 + j]: st.add_index(x)
		for i in 10:
			var a := 1 + i * 40 + j; var b := 1 + i * 40 + (j + 1) % 40
			for x in [a, b, b + 40, a, b + 40, a + 40]: st.add_index(x)
	st.generate_normals()
	return st.commit()

# ---------------------------------------------------------------- on s'en approche
func invite_en() -> Vector3: return global_position + Vector3.UP * 2.0
func _physics_process(_dt: float) -> void:
	var h: Heros = monde.heros
	var d := h.global_position.distance_to(global_position)
	if pays == null:
		if d < 46.0: _batit()
		return
	if ouverte or monde.occupe or monde.histoire.scene or absf(h.global_position.y - global_position.y) > 1.6 or d > large + 1.15: return
	monde.ui.invite(self, "peindre la carte")
	if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): ouvre()

func en(q: String) -> Vector3:                             # où est une parcelle, sur la table
	if q == "riviere": return pays.to_global(Vector3(monde.infos["riviere"].get("ici", [50.0, 0.9, 52.6])[0] - o["centre"][0], 0.9, monde.infos["riviere"].get("ici", [50.0, 0.9, 52.6])[2] - o["centre"][1]))
	return minis[q]["noeud"].global_position
func rayon(q: String) -> float: return 8.5 if q == "riviere" else carte.l[q].r

func ouvre() -> void:
	var his = monde.histoire
	var h: Heros = monde.heros
	ouverte = true
	his._debut()
	Jeu.son("carte")
	var v := vers_la_vue(); var w := Vector3(v.z, 0, -v.x)
	h.visible = false
	_cadre(false)
	monde.plume.visible = false
	var cam := global_position + v * (large * 1.62 + 0.62) + Vector3.UP * (HAUT + large * 1.34 + 0.52)
	his.vol(monde.cam.oeil.global_transform, his.vue(cam, _mire()), 0.8)
	await his.attend(0.5)
	if not Jeu.fait("carte_peinte"): await his.lecon_carte(self)
	panneau = Panneau.new(self)
	monde.ui.add_child(panneau)
	encre = Parcelles.etat(liste[choisi])
	if not couleurs().has(encre): encre = ""
	pinceau.visible = true; anneau.visible = true
	_vise(true)
	var reste := true
	while reste:
		await get_tree().process_frame
		if not is_inside_tree(): return
		var pas := int(Input.is_action_just_pressed("droite")) - int(Input.is_action_just_pressed("gauche"))
		if pas != 0 and liste.size() > 1:
			choisi = posmod(choisi + pas * _sens(w), liste.size())
			if not couleurs().has(encre): encre = Parcelles.etat(liste[choisi])
			Jeu.son("tic", 1.1)
			_vise(false)
		var k := int(Input.is_action_just_pressed("arriere") or Input.is_action_just_pressed("couleur")) - int(Input.is_action_just_pressed("avant") or Input.is_action_just_pressed("couleur_avant"))
		if k != 0:
			var l := couleurs()
			encre = l[posmod(l.find(encre) + k, l.size())]
			Jeu.son("goutte", 0.9 + 0.1 * l.find(encre))
			_vise(false)
		if ["saut", "coup", "peindre", "parler"].any(func(a): return Input.is_action_just_pressed(a)): reste = await _peint(cam)
		elif Input.is_action_just_pressed("bas") or Input.is_action_just_pressed("pause"): reste = false
	ferme()

func _cadre(oui: bool) -> void:                            # le cadre de Sienne est entre la table et nous : on l'enlève le temps de peindre
	for x in get_tree().get_nodes_in_group("vues"): if int(x.id) == id: x.visible = oui
func _mire() -> Vector3: return global_position + vers_la_vue() * (0.20 * large + 0.10) + Vector3.UP * (HAUT + 0.02)
func _sens(w: Vector3) -> int:                             # « droite » va vers la droite de l'image
	var a := (en(liste[0]) - en(liste[-1])).dot(w)
	return -1 if a > 0.0 else 1
func ferme() -> void:
	if panneau: panneau.queue_free(); panneau = null
	pinceau.visible = false; anneau.visible = false
	for k in pots: pots[k].position.y = 0.022; pots[k].scale = Vector3.ONE
	ouverte = false
	monde.heros.visible = true
	_cadre(true)
	monde.plume.visible = true
	monde.histoire._fin()

func _vise(vite: bool) -> void:
	var q: String = liste[choisi]
	anneau.global_position = en(q) + Vector3.UP * 0.02
	anneau.scale = Vector3(rayon(q), 3.0, rayon(q))
	_but = en(q) + Vector3.UP * 0.12
	if vite: _pose = 0.0; pinceau.global_position = _but + Vector3.UP * 0.6
	for k in pots:                                             # le pot choisi se soulève
		var m := pots[k] as Node3D
		var la: bool = k == encre
		if not vite: m.create_tween().tween_property(m, "position:y", 0.092 if la else 0.022, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else: m.position.y = 0.092 if la else 0.022
		m.scale = Vector3.ONE * (1.14 if la else 1.0)
	if pinceau.poils:
		pinceau.poils.set_shader_parameter("teinte", TACHES[encre])
		pinceau.poils.set_shader_parameter("vivant", 1.0)
func _process(dt: float) -> void:
	if not ouverte or pinceau == null or not pinceau.visible: return
	_age += dt
	var v := vers_la_vue(); var w := Vector3(v.z, 0, -v.x)
	# la pointe en bas, le manche penché vers celui qui peint
	var y := -(Vector3.UP * 0.86 + v * 0.38 + w * 0.34).normalized()
	var x := y.cross(v).normalized()
	var b := Basis(x, y, x.cross(y)).scaled(Vector3.ONE * 0.62)
	var pointe := _but + Vector3.UP * (0.035 * sin(_age * 2.4) + 0.03 - _pose * 0.13) + w * (0.05 * sin(_age * 22.0) * _pose)
	var but := pointe - b * Vector3(0, 0.86, 0)
	pinceau.global_transform = Transform3D(b, pinceau.global_position.lerp(but, 1.0 - exp(-14.0 * dt)))
	anneau.material_override.set_shader_parameter("lueur", 0.5 + 0.35 * sin(_age * 4.0))

# un coup de pinceau : la petite parcelle change, puis on va voir la grande. Rend faux quand il faut s'arrêter là (le croquis est retrouvé)
func _peint(cam: Vector3) -> bool:
	var q: String = liste[choisi]
	if Parcelles.etat(q) == encre: Jeu.son("tic", 0.7); panneau.secoue(); return true
	var his = monde.histoire
	panneau.muet = true
	Jeu.son("peinture")
	create_tween().tween_property(self, "_pose", 1.0, 0.12)
	Formes.particules(self, to_local(_but), TACHES[encre], 14, 0.9, 0.02, 0.5, true)
	_change_mini(q, encre, 0.05 if Jeu.vite else 0.7)
	await his.attend(0.75)
	create_tween().tween_property(self, "_pose", 0.0, 0.2)
	panneau.visible = false
	await _va_voir(q)
	if not is_inside_tree(): return false
	his.vol(his.vue(cam + Vector3.UP * 0.25, _mire()), his.vue(cam, _mire()), 0.5)
	if juste() and not reussi():
		await _retrouve()
		return false
	panneau.visible = true
	panneau.muet = false
	return true

func _va_voir(q: String) -> void:                          # la vraie parcelle, pendant qu'elle change
	var his = monde.histoire
	var c: Vector3; var de: Vector3
	var neuf: bool = not Jeu.fait("vu_parcelle_" + q)
	Jeu.faire("vu_parcelle_" + q)
	if q == "riviere":
		c = Vector3(46, 0.5, 52); de = Vector3(73, 21, 101)
	else:
		var p: Parcelles.Parcelle = carte.l[q]
		c = p.global_position + Vector3.UP * (1.2 if encre != "rouge" else 4.0)
		var d := (global_position - c) * Vector3(1, 0, 1)
		de = c + d.normalized() * p.r * 1.95 + Vector3.UP * (p.r * 0.85 + 2.0)
	var x := monde.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 2.0, de, 1)) as Dictionary
	if not x.is_empty(): de = x["position"] + (c - de).normalized() * 0.8 + Vector3.UP * 0.6
	await monde.ui.rideau(1.0, 0.22)
	his.vol(his.vue(de, c), his.vue(de.lerp(c, 0.12) + Vector3.UP * 0.6, c), 4.0)
	monde.ui.rideau(0.0, 0.2)
	await his.attend(0.25)
	carte.change(q, encre, 0.05 if Jeu.vite else 1.5)
	var t := (4.0 if q == "riviere" else 2.7) if neuf else 1.9
	while t > 0.0:                                         # (n'importe quel bouton : on a compris)
		await get_tree().process_frame
		if not is_inside_tree(): return
		t -= get_process_delta_time() * (20.0 if Jeu.vite else 1.0)
		if t < 1.4 and ["saut", "coup", "peindre", "parler", "bas"].any(func(a): return Input.is_action_just_pressed(a)): break
	await monde.ui.rideau(1.0, 0.22)
	monde.ui.rideau(0.0, 0.2)

func _retrouve() -> void:
	var his = monde.histoire
	Jeu.son("vue")
	anneau.visible = false; pinceau.visible = false
	for q in liste: Formes.particules(self, to_local(en(q)), Color("ffd24a"), 16, 1.2, 0.025, 0.9, true)
	monde.ui.lieu("C'est le croquis !", o["titre"])
	await his.attend(1.6)
	Habitants.trouve("sienne", id, monde)
	get_tree().call_group("vues", "_teinte")
	await his.carte_retrouvee(self)

# ================================================================ ce qui s'affiche : l'endroit, les couleurs, les touches, le croquis
class Panneau extends Control:
	var q
	var muet := false
	var _s := 0.0
	var police := preload("res://assets/polices/grandstander-latin-700-normal.woff2")
	var croquis: Texture2D
	func _init(m) -> void:
		q = m
		set_anchors_preset(PRESET_FULL_RECT)
		mouse_filter = MOUSE_FILTER_IGNORE
		var f := "res://assets/textures/croquis_carte_%d.webp" % q.id
		if ResourceLoader.exists(f): croquis = load(f)
	func secoue() -> void: _s = 1.0
	func _process(dt: float) -> void: _s = move_toward(_s, 0.0, dt * 3.0); queue_redraw()
	func mot(p: Vector2, s: String, t: int, c := Color("fff8e8")) -> void:
		p.x -= police.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x / 2
		draw_string_outline(police, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, 11, Color("2b2438"))
		draw_string(police, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, c)
	func _draw() -> void:
		var l := size.x; var m := l / 2
		var n: String = q.liste[q.choisi]
		var titre: String = q.monde.infos["riviere"]["titre"] if n == "riviere" else q.monde.infos["parcelles"][n]["titre"]
		mot(Vector2(m, 118), ("‹   %s   ›" if q.liste.size() > 1 else "%s") % titre, 34)
		var la: Vector2 = get_viewport().get_camera_3d().unproject_position(q.pots[q.encre].global_position + Vector3.UP * 0.13)      # le nom de l'effet, au-dessus du pot choisi
		la.x += sin(_s * 26.0) * 6.0 * _s
		mot(la + Vector2(0, -30), Maquette.EFFET[q.encre], 24, Color("ffe9b0"))
		var ici: Vector2 = get_viewport().get_camera_3d().unproject_position(q.pots.get(Parcelles.etat(n), q.pots[""]).global_position)      # un point clair sous ce qu'il y a là-bas en ce moment
		draw_circle(ici + Vector2(0, 26), 5.0, Color("fff8e8"), true, -1, true)
		var aide := "%s : peindre      %s : partir      haut, bas : la couleur" % [Jeu.touche("saut"), Jeu.touche("bas")]
		if q.liste.size() > 1: aide += "      gauche, droite : l'endroit"
		mot(Vector2(m, size.y - 26), aide, 21, Color("e9dcc0"))
		if croquis:                                        # le croquis de Garance, épinglé dans le coin
			var g := Vector2(272, 204); var p := Vector2(l - g.x - 54, 96)
			draw_set_transform(p + g / 2, 0.035)
			draw_rect(Rect2(-g / 2 - Vector2(13, 13) + Vector2(5, 7), g + Vector2(26, 26)), Color(0, 0, 0, 0.28))
			draw_rect(Rect2(-g / 2 - Vector2(13, 13), g + Vector2(26, 26)), Color("f7efdc"))
			draw_texture_rect(croquis, Rect2(-g / 2, g), false)
			draw_circle(Vector2(0, -g.y / 2 - 8), 8.0, Color("e2503c"), true, -1, true)
			draw_set_transform(Vector2.ZERO)
			mot(p + Vector2(g.x / 2, g.y + 46), "le croquis de Garance" if not q.reussi() else "retrouvé !", 21)
