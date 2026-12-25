class_name Parcelles
extends Node3D
# La carte qu'on peint (docs/nouveau_pays.md) : sur les hauteurs, des maquettes du pays. On y peint une parcelle, et la vraie, là-bas, change.
#   jaune : le blé pousse, plus haut qu'Ocre, et les ennemis ne l'y voient plus      bleu : le sol se creuse et se remplit d'eau
#   vert : le sol se gonfle en colline                                               rouge : le sol chauffe, l'air monte, on y plane
#   l'éponge : tout redevient comme avant. On ne peut donc jamais se coincer.
# La rivière est une parcelle à part : à sec au départ, elle ne connaît que le bleu. Ce qu'on a peint reste (Jeu.partie["parcelles"]).
# Le terrain, sous chaque parcelle, est déjà creusé (outils/relief_pays.py, bassin) : une dalle posée dessus prend toutes les formes.

const QUATRE := ["jaune", "bleu", "vert", "rouge"]
const COLLINE := 4.5
const BORD := 0.35                     # l'eau s'arrête un peu sous le bord
const TEINTE := {"jaune": Vector4(1.32, 0.98, 0.36, 0.80), "vert": Vector4(0.62, 1.12, 0.36, 0.55), "rouge": Vector4(1.42, 0.66, 0.40, 0.80), "bleu": Vector4(0.30, 0.72, 1.12, 0.6), "": Vector4(1, 1, 1, 0)}
var monde
var l := {}                            # nom -> Parcelle
var maquettes: Array = []
var niveau := 0.0                      # la rivière : 0 à sec, 1 pleine
var _nappes: Array = []                # [le maillage, sa ligne dans monde.eaux]

static func etat(n: String) -> String: return Jeu.partie.get("parcelles", {}).get(n, "")
static func ordonne(n: String, c: String) -> void:
	if not Jeu.partie.has("parcelles"): Jeu.partie["parcelles"] = {}
	if c == "": Jeu.partie["parcelles"].erase(n)
	else: Jeu.partie["parcelles"][n] = c
	if n == "riviere":
		if c == "bleu": Jeu.partie["etapes"]["riviere"] = 1
		else: Jeu.partie["etapes"].erase("riviere")

# la forme du sol, à « q » du milieu d'une parcelle de rayon r ; vers : le côté où la colline tombe à pic
static func forme(c: String, q: Vector2, r: float, vers: float) -> float:
	var d := q.length()
	match c:
		"vert":
			var v := Vector2(sin(vers), cos(vers))
			var u := q.dot(v) / r
			var s := absf(q.dot(Vector2(v.y, -v.x))) / r
			return COLLINE * smoothstep(-0.97, 0.42, u) * (1.0 - smoothstep(0.80, 0.92, u)) * (1.0 - smoothstep(0.36, 0.90, s)) * (1.0 - smoothstep(0.90, 0.995, d / r)) * (1.0 + 0.05 * sin(q.x * 0.9) * cos(q.y * 0.8))
		"bleu":
			var e := r - d
			return -(0.75 * smoothstep(0.0, 1.9, e) + 2.45 * smoothstep(1.5, 4.3, e))
	return 0.0

func _init(w) -> void: monde = w
func _ready() -> void:
	name = "Parcelles"
	var i: Dictionary = monde.infos
	for n in i["parcelles"]:
		var p := Parcelle.new(self, n, i["parcelles"][n])
		add_child(p)
		l[n] = p
	if i.has("riviere"):
		for e in i["riviere"]["eaux"]:
			var m := MeshInstance3D.new()
			var pl := PlaneMesh.new()
			pl.size = Vector2(e[2] - e[0], e[3] - e[1])
			m.mesh = pl
			var me := ShaderMaterial.new()
			me.shader = preload("res://shaders/eau.gdshader")
			m.material_override = me
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = Vector3((e[0] + e[2]) / 2, e[4], (e[1] + e[3]) / 2)
			m.visible = false
			add_child(m)
			_nappes.append([m, Array(e).duplicate()])
		niveau = 1.0 if etat("riviere") == "bleu" else 0.0
		_regle_eau()
		for q in [[i["riviere"]["source"], 3.4], [i["riviere"]["chute"]["pts"], i["riviere"]["chute"]["l"]]]:      # la source, et la chute dans la mer
			var c := Cascade.new(monde, {"genre": "cascade", "pts": q[0], "l": q[1], "l2": q[1], "si": "riviere"})
			add_child(c)
	for m in i.get("maquettes", []):
		var t := Maquette.new(self, m)
		t.position = Vector3(m["pos"][0], m["pos"][1], m["pos"][2])
		add_child(t)
		maquettes.append(t)

# ---------------------------------------------------------------- la rivière
func y_riviere() -> float: return lerpf(float(monde.infos["riviere"]["sec"]), float(monde.infos["riviere"]["y"]), niveau)
func _regle_eau() -> void:
	var y := y_riviere()
	for x in _nappes:
		var coule := niveau > 0.12
		x[0].visible = coule
		x[0].position.y = y
		x[1][4] = y
		if coule and not monde.eaux.has(x[1]): monde.eaux.append(x[1])
		elif not coule: monde.eaux.erase(x[1])
func remplit(but: float, duree: float) -> void:
	var a := niveau
	var tw := create_tween()
	tw.tween_method(func(k): niveau = lerpf(a, but, k); _regle_eau(), 0.0, 1.0, duree).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# ---------------------------------------------------------------- changer
func change(n: String, c: String, d := 1.5) -> void:             # d = 0 : tout de suite
	var avant := etat(n)
	ordonne(n, c)
	Jeu.sauver()
	if n == "riviere":
		if d > 0.0: Jeu.son("eau_monte" if c == "bleu" else "eau_descend")
		if d > 0.0: remplit(1.0 if c == "bleu" else 0.0, d * 1.6)
		else: niveau = 1.0 if c == "bleu" else 0.0; _regle_eau()
	else: l[n].devient(c, d)
	if avant != c: get_tree().call_group("suit_la_carte", "carte_change")      # (ce qui dépend d'une parcelle : le bouchon de l'encrier...)

func souleve() -> void:                 # les objets sont posés après les parcelles
	for x in l.values(): x._souleve()
# dans les blés, on ne voit plus Ocre
func cache(p: Vector3) -> bool:
	for n in l:
		var x: Parcelle = l[n]
		if x.c == "jaune" and x.fini and absf(p.y - x.position.y) < 1.2 and Vector2(p.x - x.position.x, p.z - x.position.z).length() < x.r - 0.9: return true
	return false
func dedans(p: Vector3) -> String:
	for n in l:
		var x: Parcelle = l[n]
		if Vector2(p.x - x.position.x, p.z - x.position.z).length() < x.r: return n
	return ""

# ================================================================ une parcelle : un rond de sol
class Parcelle extends Node3D:
	const TOURS := [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.58, 0.66, 0.72, 0.77, 0.81, 0.85, 0.89, 0.93, 0.965, 1.0]
	const PARTS := 56
	var carte
	var nom: String
	var r := 9.0
	var vers := 0.0
	var c := ""
	var fini := true
	var dalle: MeshInstance3D
	var mat: ShaderMaterial
	var corps: StaticBody3D
	var eau: MeshInstance3D
	var ligne := []                    # sa ligne dans monde.eaux
	var ble: MultiMeshInstance3D
	var herbe: MultiMeshInstance3D
	var air: Vent
	var chaud := 0.0
	var haut_air := 16.0
	var P := PackedVector2Array()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	func _init(k, n: String, d: Dictionary) -> void:
		carte = k
		nom = n
		r = d["r"]
		vers = deg_to_rad(d["vers"])
		haut_air = float(d.get("air", 16.0))
		position = Vector3(d["pos"][0], d["pos"][1], d["pos"][2])
	func _ready() -> void:
		name = "parcelle_" + nom
		set_meta("titre", nom)
		add_to_group("poussees")
		var monde = carte.monde
		var ca: Array = monde.infos["carte"]
		var pt := func(q: Vector2):
			P.append(q)
			U.append(Vector2((position.x + q.x - ca[0]) / (ca[2] - ca[0]), (position.z + q.y - ca[1]) / (ca[3] - ca[1])))
		pt.call(Vector2.ZERO)
		for k in range(1, TOURS.size() + 1):                      # (le dernier tour passe un peu sous le bord)
			var e: float = r * TOURS[k] if k < TOURS.size() else r + 0.28
			for j in PARTS: pt.call(Vector2(sin(TAU * j / PARTS), cos(TAU * j / PARTS)) * e)
		for j in PARTS: I.append_array([0, 1 + (j + 1) % PARTS, 1 + j])
		for k in range(1, TOURS.size()):
			for j in PARTS:
				var a := 1 + (k - 1) * PARTS + j; var b := 1 + (k - 1) * PARTS + (j + 1) % PARTS
				I.append_array([a, b, b + PARTS, a, b + PARTS, a + PARTS])
		mat = monde.matiere_bati("sol_" + monde.nom).duplicate()
		mat.set_shader_parameter("enduit_ou", Vector3(position.x, position.z, r))
		dalle = MeshInstance3D.new()
		dalle.material_override = mat
		dalle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dalle)
		eau = MeshInstance3D.new()
		var me := ShaderMaterial.new()
		me.shader = preload("res://shaders/eau.gdshader")
		eau.material_override = me
		eau.mesh = _disque(r - 0.25)
		eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eau.visible = false
		add_child(eau)
		ligne = [position.x - r, position.z - r, position.x + r, position.z + r, position.y - BORD, r - 0.25]
		devient(Parcelles.etat(nom), 0.0)
	static func _disque(e: float) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 6: for j in 48:
			var q := func(kk: int, jj: int): return Vector3(sin(TAU * jj / 48), 0, cos(TAU * jj / 48)) * e * kk / 6.0
			for v in [q.call(k, j), q.call(k + 1, j + 1), q.call(k + 1, j), q.call(k, j), q.call(k, j + 1), q.call(k + 1, j + 1)]:
				st.set_normal(Vector3.UP); st.set_uv(Vector2(v.x, v.z)); st.add_vertex(v)
		return st.commit()
	func hauteurs(q: String) -> PackedFloat32Array:
		var h := PackedFloat32Array(); h.resize(P.size())
		for i in P.size(): h[i] = Parcelles.forme(q, P[i], r, vers) if P[i].length() <= r else (-0.14 if q != "bleu" else -0.05)
		return h
	func _maille(h: PackedFloat32Array) -> ArrayMesh:
		var v := PackedVector3Array(); v.resize(P.size())
		for i in P.size(): v[i] = Vector3(P[i].x, h[i], P[i].y)
		var nn := PackedVector3Array(); nn.resize(P.size()); nn.fill(Vector3.UP)
		var k := 1 + PARTS
		var bas := PARTS * (TOURS.size() - 1)
		for i in range(1, 1 + bas):                                # la pente : ce qu'il y a devant, derrière, à gauche, à droite
			var t := (i - 1) % PARTS; var a := i - t
			var dehors := mini(i + PARTS, bas + t + 1 - PARTS) if i + PARTS > bas else i + PARTS
			var dedans_ := i - PARTS if i > PARTS else 0
			var dr := v[dehors] - v[dedans_]; var dt := v[a + (t + 1) % PARTS] - v[a + (t + PARTS - 1) % PARTS]
			var no := dr.cross(dt)
			nn[i] = (no if no.y > 0.0 else -no).normalized()
		nn[0] = nn[1]
		var bl := PackedColorArray(); bl.resize(P.size()); bl.fill(Color(1, 1, 1, 0))
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = v; t[Mesh.ARRAY_NORMAL] = nn; t[Mesh.ARRAY_TEX_UV] = U; t[Mesh.ARRAY_COLOR] = bl; t[Mesh.ARRAY_INDEX] = I
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		return am
	func _solide(h: PackedFloat32Array) -> void:
		if corps: corps.queue_free(); corps = null
		if c == "bleu": return                                    # (le fond du bassin est déjà dans le terrain)
		var f := PackedVector3Array(); f.resize(I.size())
		for i in I.size(): f[i] = Vector3(P[I[i]].x, h[I[i]], P[I[i]].y)
		corps = Avance.corps(Avance._forme(f))
		corps.set_meta("matiere", "sol")
		add_child(corps)
	func _teinte(a: Vector4, e: float) -> void:
		mat.set_shader_parameter("enduit", a)
		mat.set_shader_parameter("enduit_ou", Vector3(position.x, position.z, e))
	func devient(n: String, d: float) -> void:
		var avant := c
		c = n
		fini = false
		var monde = carte.monde
		var h1 := hauteurs(n)
		if d <= 0.0:
			dalle.mesh = _maille(h1)
			_teinte(TEINTE[n], r - 0.2)
			_apres(h1)
			return
		var h0 := hauteurs(avant)
		if is_instance_valid(monde.trace): monde.trace.effacer(position, r, true)       # (la peinture d'avant s'en va avec le sol)
		dalle.visible = true
		if herbe: herbe.queue_free(); herbe = null
		if ble and n != "jaune":
			var b := ble; ble = null
			var tb := b.create_tween(); tb.tween_property(b, "scale:y", 0.02, d * 0.4); tb.tween_callback(b.queue_free)
		if air:
			var x := air; air = null
			x.create_tween().tween_method(func(k): x.regle({"force": k}), 1.0, 0.0, 0.5).finished.connect(x.queue_free)
		chaud = 0.0
		if avant == "bleu": monde.eaux.erase(ligne)
		eau.visible = "bleu" in [avant, n]
		var tw := create_tween()
		tw.tween_method(func(k: float):
			var h := PackedFloat32Array(); h.resize(h0.size())
			for i in h.size(): h[i] = lerpf(h0[i], h1[i], k)
			dalle.mesh = _maille(h)
			var y := (k if n == "bleu" else 1.0 - k) if eau.visible else 0.0
			eau.position.y = lerpf(-3.3, -BORD, y), 0.0, 1.0, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if n != "": _teinte(TEINTE[n], 0.0)
		create_tween().tween_method(func(e: float): _teinte(TEINTE[n if n != "" else avant], e if n != "" else r - e), 0.0, r - 0.2, d * 0.8)
		if n == "jaune": _seme(); ble.scale.y = 0.02; ble.create_tween().tween_property(ble, "scale:y", 1.0, d).set_delay(d * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_apres.bind(h1))
	func _apres(h: PackedFloat32Array) -> void:
		var monde = carte.monde
		_solide(h)
		dalle.visible = c != "bleu"
		eau.visible = c == "bleu"
		eau.position.y = -BORD
		if c == "bleu" and not monde.eaux.has(ligne): monde.eaux.append(ligne)
		if c == "": _teinte(TEINTE[""], r)
		if c == "jaune" and ble == null: _seme()
		if c == "rouge": _souffle()
		if c in ["", "vert"]: _herbe()
		_souleve()
		fini = true
	func _souleve() -> void:                                     # les gouttes posées là suivent le sol
		for x in carte.monde.lieu.get_children():
			if not (x is Objets.Goutte or x is Objets.Perle): continue
			var q := Vector2(x.position.x - position.x, x.position.z - position.z)
			if q.length() > r - 0.4 or not x.has_meta("y0") and x.position.y > position.y + 3.0: continue
			if not x.has_meta("y0"): x.set_meta("y0", x.position.y)
			x.position.y = float(x.get_meta("y0")) + (maxf(-0.4, Parcelles.forme(c, q, r, vers)) if c == "bleu" else Parcelles.forme(c, q, r, vers))
	func _semis(combien: int, graine: int) -> Array:             # des places au hasard, bien réparties
		var L := []
		var al := RandomNumberGenerator.new(); al.seed = graine
		for i in combien:
			var a := i * 2.399963; var e := (r - 0.55) * sqrt((i + 0.5) / combien)
			L.append([Vector2(cos(a), sin(a)) * e + Vector2(al.randf_range(-0.16, 0.16), al.randf_range(-0.16, 0.16)), al.randf(), al.randf()])
		return L
	func _multi(maille: Mesh, L: Array, mat_: Material, loin: float, f: Callable) -> MultiMeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = maille
		mm.instance_count = L.size()
		for i in L.size():
			var x: Array = f.call(L[i])
			mm.set_instance_transform(i, x[0]); mm.set_instance_color(i, x[1])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat_
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = loin
		add_child(mi)
		return mi
	func _seme() -> void:                                        # le blé, plus haut qu'Ocre
		if ble: ble.queue_free()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/herbe.gdshader")
		m.render_priority = 101
		m.set_shader_parameter("portee", Vector2(150.0, 190.0))
		ble = _multi(Parcelles.epis(), _semis(int(r * r * 7.6), hash(nom)), m, 200.0, func(q):
			var b := Basis(Vector3.UP, q[1] * TAU).scaled(Vector3(1.0, 0.86 + 0.26 * q[2], 1.0))
			return [Transform3D(b, Vector3(q[0].x, 0.0, q[0].y)), Color(1.0, 0.90 + 0.12 * q[1], 0.80 + 0.24 * q[2])])
	func _herbe() -> void:
		if herbe: herbe.queue_free(); herbe = null
		if position.y > 14.0 or carte.monde._touffe == null: return       # (le plateau est en papier)
		herbe = _multi(carte.monde._touffe, _semis(int(r * r * 1.7), hash(nom) + 1), carte.monde._mat_herbe, 78.0, func(q):
			var y := Parcelles.forme(c, q[0], r, vers)
			var pente: float = absf(Parcelles.forme(c, q[0] + Vector2(0.3, 0), r, vers) - y) + absf(Parcelles.forme(c, q[0] + Vector2(0, 0.3), r, vers) - y)
			var e: float = (0.55 + 0.5 * q[2]) * (1.0 if pente < 0.30 else 0.0)
			return [Transform3D(Basis(Vector3.UP, q[1] * TAU).scaled(Vector3.ONE * e), Vector3(q[0].x, y - 0.02, q[0].y)), Color(0.46 + 0.10 * q[1], 0.72 + 0.08 * q[2], 0.28)])
		herbe.visible = Jeu.reglages["dessin"] > 0.5
	func _souffle() -> void:                                     # l'air chaud : il monte tout droit
		if air: air.queue_free()
		air = Vent.colonne(haut_air + 0.5, r * 0.52, 15, hash(nom))
		air.regle({"vitesse": 7.0, "pas": 9.0, "trait": 5.5, "large": 0.12, "pres": Vector2(1.0, 3.0)})
		add_child(air)
		chaud = 0.01
	func _physics_process(dt: float) -> void:
		if chaud <= 0.0: return
		chaud = move_toward(chaud, 1.0, dt * 0.8)
		air.regle({"force": chaud})
		var h: Heros = carte.monde.heros
		if h.controle and h.etat in [Heros.E.SOL, Heros.E.BAS] and pousse(h.global_position) > 3.0: h.souleve()
	func pousse(p: Vector3) -> float:
		if chaud < 0.5: return 0.0
		var d := p - global_position
		if d.y < -0.4 or d.y > haut_air or Vector2(d.x, d.z).length() > r * 0.62: return 0.0
		return clampf((haut_air - d.y) * 4.0, 0.5, 10.5)

static var _epis: ArrayMesh
static func epis() -> ArrayMesh:                                  # une touffe de blé : six tiges, six épis
	if _epis: return _epis
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var al := RandomNumberGenerator.new(); al.seed = 4
	for i in 6:
		var a := TAU * i / 6.0 + al.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a)); var w := Vector3(-d.z, 0, d.x)
		var h := al.randf_range(1.35, 1.75)
		var pied := d * al.randf_range(0.02, 0.10); var tete := pied + d * al.randf_range(0.10, 0.24) + Vector3.UP * h
		var bas := Color(0.55, 0.60, 0.22); var haut := Color(0.90, 0.74, 0.32); var or_ := Color(1.0, 0.80, 0.33); var or2 := Color(0.93, 0.66, 0.22)
		for q in [[pied - w * 0.022, bas], [pied + w * 0.022, bas], [tete + w * 0.012, haut], [pied - w * 0.022, bas], [tete + w * 0.012, haut], [tete - w * 0.012, haut]]: st.set_color(q[1]); st.set_normal(Vector3.UP); st.add_vertex(q[0])
		var bout := tete + Vector3.UP * 0.34 + d * 0.07
		var m := tete.lerp(bout, 0.42)
		for e in [w, d]:                                         # l'épi : deux losanges croisés
			for q in [[tete, or2], [m + e * 0.062, or_], [bout, or_], [tete, or2], [bout, or_], [m - e * 0.062, or2]]: st.set_color(q[1]); st.set_normal(Vector3.UP); st.add_vertex(q[0])
		var f0 := pied.lerp(tete, 0.35); var f1 := f0 + (d + w * 0.5) * 0.26 + Vector3.UP * 0.10       # une feuille
		for q in [[f0, bas], [f0 + Vector3.UP * 0.09, haut], [f1, haut]]: st.set_color(q[1]); st.set_normal(Vector3.UP); st.add_vertex(q[0])
	_epis = st.commit()
	return _epis
