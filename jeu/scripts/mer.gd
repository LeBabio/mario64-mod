class_name Mer
extends Node3D
# La mer sans fin, autour du bourg et du Grand Pays (docs/ile.md). Le rivage vient de outils/mer.py, le dessin de shaders/mer.gdshader.
# Sans le bleu : une feuille de papier, qu'on suit jusqu'à ce qu'il n'y ait plus rien de dessiné ; Plume ramène Ocre.
# Avec le bleu : les vagues grossissent, Ocre se fatigue, puis il coule ; il se réveille sur la plage.

const PALIT := 34.0                 # le papier commence à blanchir pour de bon
const PERDU := 62.0                 # plus rien de dessiné
const VAGUES := 32.0
const LAS := 50.0                   # il se fatigue
const COULE := 76.0
var monde
var y := -0.8
var d := 75.0
var e := 295.0
var temps := 0.0
var mat: ShaderMaterial
var plages: Array = []
var _la: PackedByteArray            # là où il y a de la mer (une case : _pl m)
var _nl := 0
var _terre: PackedByteArray         # à combien on est de la terre, puis du pont
var _nt := 0
var _digues: Array = []             # les récifs qui prolongent la muraille (outils/recifs.py) : on ne la contourne pas
var _nord := PackedVector2Array()   # derrière elle
var _au_nord := 0.0
var _blanc: ColorRect
var _dit := 0                       # ce que Plume a déjà dit pendant cette sortie
var sans_reflets := false           # (pour peindre les cartes)
var las := 0.0                      # 0 frais, 1 épuisé

static func de(infos: Dictionary) -> bool: return infos.has("mer")

func _init(w) -> void: monde = w

func _ready() -> void:
	var m: Dictionary = monde.infos["mer"]
	y = m["y"]; d = m["d"]; e = m["large"]
	plages = m["plages"]
	_nl = int(m["nl"]); _nt = int(m["nt"])
	_la = Marshalls.base64_to_raw(m["la"]).decompress(_nl * _nl, FileAccess.COMPRESSION_DEFLATE)
	_terre = Marshalls.base64_to_raw(m["terre"]).decompress(_nt * _nt * 2, FileAccess.COMPRESSION_DEFLATE)
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/mer.gdshader")
	mat.set_shader_parameter("rivage", load("res://assets/textures/rivage_%s.png" % monde.nom))
	mat.set_shader_parameter("large", load("res://assets/textures/large_%s.png" % monde.nom))
	mat.set_shader_parameter("d", d)
	mat.set_shader_parameter("e", e)
	var s := MeshInstance3D.new()
	s.mesh = _nappe()
	s.material_override = mat
	s.position.y = y
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.extra_cull_margin = 4.0
	s.set_meta("nappe", true)
	s.set_meta("mer", true)
	add_child(s)
	# le fond, au-delà du terrain
	var f := MeshInstance3D.new()
	f.mesh = _cadre_plat()
	var mf := ShaderMaterial.new()
	mf.shader = preload("res://shaders/fond_mer.gdshader")
	f.material_override = mf
	f.position.y = -7.0
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	for r in _autour(e): _boite(r, -7.0)
	for l in m.get("digues", []):                    # le long des récifs, un mur qu'on ne voit pas ; et un courant qui en éloigne
		var q := PackedVector2Array()
		for k in l: q.append(Vector2(k[0], k[1]))
		_digues.append(q)
		for i in q.size() - 1:
			var t := BoxShape3D.new()
			t.size = Vector3(0.6, 60.0, q[i].distance_to(q[i + 1]) + 0.6)
			var c := (q[i] + q[i + 1]) / 2
			var x: StaticBody3D = monde._solide(t, Vector3(c.x, 20.0, c.y))
			x.collision_layer = 16
			x.rotation.y = atan2(q[i + 1].x - q[i].x, q[i + 1].y - q[i].y)
	for k in m.get("nord", []): _nord.append(Vector2(k[0], k[1]))
	if not _digues.is_empty(): add_to_group("courants_eau")
	for r in m.get("murs", []):                      # le pays qui continue n'est qu'un décor : on n'y aborde pas
		var b := BoxShape3D.new()
		b.size = Vector3(float(r[2]) - float(r[0]), 60.0, float(r[3]) - float(r[1]))
		monde._solide(b, Vector3((float(r[0]) + float(r[2])) / 2, 20.0, (float(r[1]) + float(r[3])) / 2)).collision_layer = 16      # (la caméra l'ignore)
	if not Jeu.pigment("bleu"):
		for r in m["cases"] + _autour(e): monde.papier.append(_boite(r, y))
	var c := CanvasLayer.new()
	c.layer = 0
	_blanc = ColorRect.new()
	_blanc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blanc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blanc.visible = false
	c.add_child(_blanc)
	add_child(c)
	monde.cam.oeil.far = 2600.0
	_teintes()

func _exit_tree() -> void:
	monde.cam.oeil.far = 900.0

# quatre bandes autour du carré du terrain
func _autour(g: float) -> Array: return [[-g, -g, g, -d], [-g, d, g, g], [-g, -d, -d, d], [d, -d, g, d]]

func _boite(r: Array, haut: float) -> StaticBody3D:
	var b := BoxShape3D.new()
	b.size = Vector3(float(r[2]) - float(r[0]), 0.4, float(r[3]) - float(r[1]))
	return monde._solide(b, Vector3((float(r[0]) + float(r[2])) / 2, haut - 0.2, (float(r[1]) + float(r[3])) / 2))

# une toile d'araignée : serrée près de la terre, là où il y a des vagues ; très large au loin
func _nappe() -> ArrayMesh:
	var rs := PackedFloat32Array([0.0])
	var r := 6.0
	while r < 2500.0:
		rs.append(r)
		r += clampf(r * 0.045, 3.0, 3.4) if r < d + 95.0 else r * 0.16
	rs.append(2500.0)
	var na := 128
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	for q in rs:
		for a in na:
			v.append(Vector3(sin(TAU * a / na) * q, 0, cos(TAU * a / na) * q))
			n.append(Vector3.UP)
	for k in rs.size() - 1:
		for a in na:
			var b := (a + 1) % na
			ix.append_array([k * na + a, (k + 1) * na + b, (k + 1) * na + a, k * na + a, k * na + b, (k + 1) * na + b])
	return _maillage(v, n, ix)

func _cadre_plat() -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	for r in _autour(700.0):
		var i := v.size()
		for p in [[0, 1], [2, 1], [2, 3], [0, 3]]:
			v.append(Vector3(r[p[0]], 0, r[p[1]])); n.append(Vector3.UP)
		ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	return _maillage(v, n, ix)

func _maillage(v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array) -> ArrayMesh:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v; t[Mesh.ARRAY_NORMAL] = n; t[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m

# ---------------------------------------------------------------- où est-on ?
func mer_ici(x: float, z: float) -> bool:
	var i := clampi(int((x + d) / (2.0 * d) * _nl), 0, _nl - 1)
	var j := clampi(int((z + d) / (2.0 * d) * _nl), 0, _nl - 1)
	return _la[j * _nl + i] > 0

func terre(x: float, z: float) -> float:           # à combien de mètres de la terre (ou du pont, quand la porte est ouverte)
	var i := clampi(int((x + e) / (2.0 * e) * _nt), 0, _nt - 1)
	var j := clampi(int((z + e) / (2.0 * e) * _nt), 0, _nt - 1)
	var k := (j * _nt + i) * 2
	return minf(_terre[k], _terre[k + 1] + 10.0) if Jeu.fait("porte_nord") else float(_terre[k])

func houle(x: float, z: float) -> float:           # (la même chose dans shaders/mer.gdshader)
	var a := 0.95 * smoothstep(28.0, 80.0, terre(x, z))
	return 0.05 * sin(temps * 0.8 + x * 0.05) + a * (0.55 * sin(x * 0.16 + z * 0.09 + temps * 1.1) + 0.45 * sin(z * 0.21 - x * 0.07 + temps * 1.45))

func niveau(p: Vector3) -> float:                  # la surface au-dessus de ce point, ou -INF
	if p.y > y + 2.0 or not mer_ici(p.x, p.z): return -INF
	var h := y + houle(p.x, p.z)
	return h if p.y < h + 0.2 else -INF

func papier_ici(p: Vector3) -> bool: return absf(p.y - y) < 0.35 and mer_ici(p.x, p.z)

func au_nord(p: Vector3) -> bool: return not _nord.is_empty() and p.y < y + 1.1 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), _nord)

func pousse_eau(p: Vector3) -> Vector3:            # (heros.gd, quand il nage)
	var a := Vector2(p.x, p.z)
	for q: PackedVector2Array in _digues:
		for i in q.size() - 1:
			var b := Geometry2D.get_closest_point_to_segment(a, q[i], q[i + 1])
			var r := a.distance_to(b)
			if r > 7.0 or r < 0.01: continue
			var v := (a - b) / r * 3.4 * smoothstep(7.0, 1.5, r)
			return Vector3(v.x, 0, v.y)
	return Vector3.ZERO

# ---------------------------------------------------------------- trop loin
func _teintes() -> void:
	mat.set_shader_parameter("temps", temps)
	mat.set_shader_parameter("vraie", 1.0 if Jeu.pigment("bleu") and monde.papier.is_empty() else 0.0)
	mat.set_shader_parameter("pont", 1.0 if Jeu.fait("porte_nord") else 0.0)
	var v: Vector3 = monde.soleil.global_basis.z
	var a: Color = monde.env.ambient_light_color * monde.env.ambient_light_energy
	var b: Color = monde.soleil.light_color * monde.soleil.light_energy * PI * maxf(0.0, v.y)
	mat.set_shader_parameter("soleil", Vector3(1, 0, 0) if sans_reflets else v)
	mat.set_shader_parameter("jour", Vector3(a.r + b.r, a.g + b.g, a.b + b.b))
	mat.set_shader_parameter("soir", monde.mat_ciel.get_shader_parameter("soir"))
	mat.set_shader_parameter("nuit", monde.mat_ciel.get_shader_parameter("nuit"))

func _process(_dt: float) -> void: _teintes()

func _physics_process(dt: float) -> void:
	temps += dt
	var h: Heros = monde.heros
	if h == null or monde.occupe or not is_instance_valid(h): return
	var p := h.global_position
	var l := terre(p.x, p.z) if mer_ici(p.x, p.z) else 0.0
	_au_nord = _au_nord + dt if au_nord(p) and not monde.histoire.scene else 0.0
	if _au_nord > 0.9: _au_nord = 0.0; _ramene(false, true); return           # il est tombé de la muraille, ou du pont
	if not monde.papier.is_empty(): _sur_le_papier(p, l)
	else: _dans_l_eau(h, l, dt)
	if l < 12.0: _dit = 0

func _sur_le_papier(p: Vector3, l: float) -> void:
	var k := smoothstep(PALIT, PERDU, l)
	_blanc.visible = k > 0.0
	_blanc.color = Color(0.985, 0.972, 0.94, k * k)
	if monde.histoire.scene: return
	if l > 20.0 and _dit < 1:
		_dit = 1
		if Jeu.fait("plume"): Jeu.message.emit("Plume : « Les vagues s'effacent... On ne devrait pas aller plus loin. »", 3.4)
	if l > PERDU - 1.0 or p.y < y - 3.0: _ramene(false)

func _dans_l_eau(h: Heros, l: float, dt: float) -> void:
	_blanc.visible = false
	var nage := h.etat == Heros.E.NAGE
	las = move_toward(las, smoothstep(LAS - 6.0, COULE, l) if nage else 0.0, dt * (0.6 if nage else 0.5))
	h.fatigue = las
	if not nage or monde.histoire.scene: return
	if l > VAGUES + 4.0 and _dit < 1:
		_dit = 1
		if Jeu.fait("plume"): Jeu.message.emit("Plume : « Les vagues grossissent ! Il n'y a plus rien, par là. Demi-tour ? »", 3.4)
	if l > LAS + 3.0 and _dit < 2:
		_dit = 2
		Jeu.message.emit("Ocre se fatigue...", 2.4)
	if l > COULE: _ramene(true)

# la plage la plus proche ; on s'y réveille, sans avoir rien perdu
func plage(p: Vector3) -> Array:
	var b: Array = []
	var m := INF
	for q in plages:
		var k := Vector2(p.x - q[0], p.z - q[2]).length_squared()
		if k < m: m = k; b = q
	return b

func _ramene(coule: bool, nord := false) -> void:
	var h: Heros = monde.heros
	var q := plage(h.global_position)
	if q.is_empty(): return
	monde.occupe = true
	h.controle = false
	h.fatigue = 1.0 if coule else 0.0
	if coule or nord: Jeu.son("plouf", 0.6, 0.8)
	await monde.ui.rideau(1.0, 1.1 if coule else 0.7)
	if not is_inside_tree(): return
	h.fatigue = 0.0; las = 0.0
	h.placer(Vector3(q[0], float(q[1]) + 0.3, q[2]), deg_to_rad(q[3]))
	monde.plume.saute_a(h.global_position + Vector3(0.8, 1.6, 0.4))
	monde.cam.derriere()
	_blanc.visible = false
	_dit = 0
	monde.occupe = false
	var fois := "mer_nord" if nord else ("mer_coule" if coule else "mer_blanche")
	if Jeu.fait("plume") and not Jeu.fait(fois):
		Jeu.faire(fois)
		monde.histoire._debut()
		monde.ui.rideau(0.0, 0.9)
		await monde.histoire.dit([["plume", "Tu respires ? Tu respires. Ouf.", "surpris"], ["plume", "La mer, elle n'a pas de bord. Garance l'a peinte comme ça : pour que ça donne envie."], ["plume", "Mais pour aller loin, il faut une route. Pas des bras."]] if coule
			else [["plume", "Plouf ! La vague t'a ramené. Elle est têtue, par ici.", "surpris"], ["plume", "Derrière la muraille, il n'y a que du rocher et du courant. Pour aller au nord, il y a une porte. C'est même à ça qu'elle sert."]] if nord
			else [["plume", "Il n'y a plus rien de dessiné, là-bas. Même pas du vide."], ["plume", "J'ai tiré très fort sur ton foulard. Pardon pour le foulard."]])
		monde.histoire._fin()
		return
	h.controle = true
	monde.ui.rideau(0.0, 0.9)
