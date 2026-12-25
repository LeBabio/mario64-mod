class_name Corps
extends Node3D
# Un personnage sculpté (outils/personnages.py) : un squelette, une peau, un visage qui s'anime.

const VISAGES := {
	"ocre": {"taille": Vector2(0.50, 0.40), "oeil": Vector2(0.134, -0.020), "grand": Vector2(0.051, 0.078), "iris": Color("1fa7a6"), "bouche_y": -0.128, "bouche_l": 0.036, "sourcil": Color("8a4d24")},
	"fusain": {"taille": Vector2(0.50, 0.40), "oeil": Vector2(0.126, -0.018), "grand": Vector2(0.046, 0.074), "iris": Color("8b87a0"), "cil": Color("24222b"), "sourcil": Color("33313d"), "rose": Color("a9a5b4"), "joues": 0.35, "humeur": 0.3, "bouche_y": -0.126, "bouche_l": 0.034},
	"garance": {"taille": Vector2(0.43, 0.36), "oeil": Vector2(0.100, 0.004), "grand": Vector2(0.037, 0.054), "iris": Color("a5642c"), "sourcil": Color("a82740"), "bouche_y": -0.102, "bouche_l": 0.030, "joues": 0.9},
	"petite": {"taille": Vector2(0.47, 0.37), "oeil": Vector2(0.110, 0.002), "grand": Vector2(0.043, 0.062), "iris": Color("a5642c"), "sourcil": Color("a82740"), "bouche_y": -0.108, "bouche_l": 0.028},
	"tache": {"encre": 1.0, "taille": Vector2(0.68, 0.46), "oeil": Vector2(0.128, 0.034), "grand": Vector2(0.088, 0.108), "iris": Color("2a1c5a"), "cil": Color("2a1f5e"), "genre": 2, "rose": Color("ff8fc0"), "joues": 0.9, "humeur": 0.4, "bouche_y": -0.112, "bouche_l": 0.052, "croc": 1.0},
	"roi": {"encre": 1.0, "taille": Vector2(0.62, 0.42), "oeil": Vector2(0.122, 0.046), "grand": Vector2(0.080, 0.098), "iris": Color("4a1018"), "cil": Color("5a1418"), "genre": 2, "rose": Color("ff8fc0"), "joues": 0.9, "humeur": 0.4, "bouche_y": -0.112, "bouche_l": 0.056, "croc": 1.0},
	"chat": {"taille": Vector2(0.66, 0.44), "oeil": Vector2(0.128, 0.052), "grand": Vector2(0.076, 0.094), "iris": Color("3f8f4a"), "cil": Color("6b3410"), "genre": 2, "rose": Color("ff8f8f"), "joues": 0.8, "bouche_y": -0.072, "bouche_l": 0.040},
	"gomme": {"taille": Vector2(0.70, 0.42), "oeil": Vector2(0.150, 0.010), "grand": Vector2(0.044, 0.064), "cil": Color("6b2440"), "sourcil": Color("b84560"), "genre": 1, "rose": Color("ff5f86"), "bouche_y": -0.082, "bouche_l": 0.040, "humeur": 0.4},
	"taillecrayon": {"taille": Vector2(0.72, 0.30), "oeil": Vector2(0.150, 0.012), "grand": Vector2(0.070, 0.092), "iris": Color("2a4a8a"), "cil": Color("5a3410"), "sourcil": Color("a8641a"), "rose": Color("ff8a5c"), "bouche_y": -0.40, "bouche_l": 0.001, "joues": 0.9, "humeur": 0.3},
	"punaise": {"taille": Vector2(0.70, 0.40), "oeil": Vector2(0.132, 0.030), "grand": Vector2(0.072, 0.092), "iris": Color("5a1f3a"), "cil": Color("6b1430"), "sourcil": Color("a82740"), "rose": Color("ffb0a0"), "joues": 0.9, "bouche_y": -0.098, "bouche_l": 0.040, "humeur": 0.4},
	"colle": {"taille": Vector2(0.60, 0.40), "oeil": Vector2(0.118, 0.022), "grand": Vector2(0.064, 0.084), "iris": Color("b0522a"), "cil": Color("7a4a1c"), "sourcil": Color("c98a3c"), "rose": Color("ff8a7a"), "joues": 1.0, "bouche_y": -0.088, "bouche_l": 0.046, "humeur": -0.2},
	"faufil": {"taille": Vector2(0.34, 0.25), "oeil": Vector2(0.074, 0.012), "grand": Vector2(0.052, 0.064), "iris": Color("2a1f5e"), "cil": Color("221a48"), "genre": 2, "rose": Color("ff8fc0"), "joues": 0.9, "bouche_y": -0.066, "bouche_l": 0.014, "humeur": -0.6},
	"cameleon": {"taille": Vector2(0.42, 0.26), "oeil": Vector2(0.108, 0.024), "grand": Vector2(0.050, 0.056), "iris": Color("3a4a2a"), "cil": Color("4a3a30"), "sourcil": Color("8a7a68"), "genre": 1, "rose": Color("ff9f8a"), "joues": 0.7, "bouche_y": -0.066, "bouche_l": 0.050, "humeur": 0.0},
	"agrafeuse": {"taille": Vector2(0.44, 0.27), "oeil": Vector2(0.092, 0.012), "grand": Vector2(0.052, 0.066), "iris": Color("4a1f2a"), "cil": Color("6b1420"), "sourcil": Color("8a1f2a"), "rose": Color("ffb09a"), "joues": 0.8, "bouche_y": -0.40, "bouche_l": 0.001, "humeur": 0.5},
	"adhesif": {"taille": Vector2(0.40, 0.32), "oeil": Vector2(0.084, 0.014), "grand": Vector2(0.044, 0.060), "iris": Color("4a2f18"), "cil": Color("5a3818"), "sourcil": Color("8a5a34"), "genre": 0, "rose": Color("ff8a6a"), "joues": 0.9, "bouche_y": -0.070, "bouche_l": 0.028, "humeur": 0.2},
	"buvard": {"taille": Vector2(0.62, 0.42), "oeil": Vector2(0.124, 0.030), "grand": Vector2(0.066, 0.084), "iris": Color("5a2f4a"), "cil": Color("6b3048"), "sourcil": Color("a8607a"), "genre": 2, "rose": Color("ff8fa8"), "joues": 0.9, "bouche_y": -0.092, "bouche_l": 0.034, "humeur": 0.0},
	"tampon": {"taille": Vector2(1.16, 0.60), "oeil": Vector2(0.250, 0.055), "grand": Vector2(0.092, 0.112), "iris": Color("3a2418"), "cil": Color("5a3216"), "sourcil": Color("f6ddb0"), "genre": 2, "rose": Color("ff8a5c"), "joues": 0.9, "bouche_y": -0.225, "bouche_l": 0.060, "humeur": 0.0},
	"outremer": {"taille": Vector2(1.04, 0.60), "oeil": Vector2(0.235, 0.075), "grand": Vector2(0.098, 0.125), "iris": Color("1c2a6e"), "cil": Color("1c2a5e"), "genre": 2, "rose": Color("ff9fb4"), "joues": 0.9, "bouche_y": -0.105, "bouche_l": 0.085, "humeur": 0.0, "sourcil": Color("2a3f96")},
	"marine": {"taille": Vector2(1.86, 1.02), "oeil": Vector2(0.420, 0.045), "grand": Vector2(0.178, 0.228), "iris": Color("1f8fb4"), "cil": Color("14305e"), "genre": 0, "rose": Color("ff9fc4"), "joues": 0.9, "bouche_y": -0.255, "bouche_l": 0.105, "humeur": 0.0, "sourcil": Color("c8ebfd")},
	"sepiole": {"taille": Vector2(0.52, 0.34), "oeil": Vector2(0.108, 0.034), "grand": Vector2(0.072, 0.086), "iris": Color("6a1f56"), "cil": Color("6b1f4a"), "genre": 2, "rose": Color("ff6f8f"), "joues": 0.9, "bouche_y": -0.075, "bouche_l": 0.022, "humeur": 0.25},
	"oursin": {"taille": Vector2(0.36, 0.22), "oeil": Vector2(0.066, 0.010), "grand": Vector2(0.030, 0.040), "iris": Color("241642"), "cil": Color("2a1f5e"), "genre": 1, "rose": Color("c89cff"), "bouche_y": -0.040, "bouche_l": 0.018, "humeur": 0.8},
	"v_grenouille": {"taille": Vector2(0.60, 0.40), "oeil": Vector2(0.155, 0.082), "grand": Vector2(0.066, 0.080), "iris": Color("3a2f4a"), "cil": Color("3a2f3e"), "genre": 2, "rose": Color("ff8f8f"), "joues": 0.8, "bouche_y": -0.052, "bouche_l": 0.075, "humeur": 0.0},
	"v_canard": {"taille": Vector2(0.36, 0.22), "oeil": Vector2(0.092, 0.006), "grand": Vector2(0.036, 0.050), "iris": Color("3a2f3e"), "cil": Color("3a2f3e"), "genre": 2, "rose": Color("ff8f8f"), "joues": 0.8, "bouche_y": -0.40, "bouche_l": 0.001, "humeur": 0.0},
	"v_papillon": {"peau": true, "taille": Vector2(0.25, 0.20), "oeil": Vector2(0.058, 0.004), "grand": Vector2(0.027, 0.036), "iris": Color("4a3a56"), "cil": Color("3a2f3e"), "genre": 2, "rose": Color("ff8f8f"), "joues": 0.9, "bouche_y": -0.046, "bouche_l": 0.016, "humeur": 0.0},
	"v_escargot": {"peau": true, "taille": Vector2(0.29, 0.21), "oeil": Vector2(0.066, 0.006), "grand": Vector2(0.030, 0.040), "iris": Color("5a3a2a"), "cil": Color("5a3a2a"), "genre": 2, "rose": Color("ff9a7a"), "joues": 0.9, "bouche_y": -0.048, "bouche_l": 0.022, "humeur": 0.0},
	"v_moulinet": {"peau": true, "taille": Vector2(0.21, 0.18), "oeil": Vector2(0.044, 0.012), "grand": Vector2(0.019, 0.027), "iris": Color("5a3a2a"), "cil": Color("5a3a2a"), "genre": 2, "rose": Color("ff9a7a"), "joues": 0.9, "bouche_y": -0.030, "bouche_l": 0.020, "humeur": 0.0},
	"v_cerfvolant": {"taille": Vector2(0.44, 0.34), "oeil": Vector2(0.090, 0.024), "grand": Vector2(0.040, 0.054), "iris": Color("3a2f4a"), "cil": Color("3a2f3e"), "genre": 2, "rose": Color("ff8f8f"), "joues": 0.9, "bouche_y": -0.058, "bouche_l": 0.036, "humeur": 0.0},
	"v_tomates": {"taille": Vector2(0.33, 0.26), "oeil": Vector2(0.072, 0.012), "grand": Vector2(0.034, 0.046), "iris": Color("3a2f3e"), "cil": Color("3a2f3e"), "genre": 2, "rose": Color("ff8f8f"), "joues": 0.9, "bouche_y": -0.052, "bouche_l": 0.024, "humeur": -0.6},
	"v_mouton": {"peau": true, "taille": Vector2(0.30, 0.24), "oeil": Vector2(0.078, 0.024), "grand": Vector2(0.030, 0.040), "iris": Color("4a3a30"), "cil": Color("4a3a30"), "genre": 2, "rose": Color("ff9a8a"), "joues": 0.8, "bouche_y": -0.082, "bouche_l": 0.018, "humeur": 0.0},
	"pantin": {"taille": Vector2(0.44, 0.36), "oeil": Vector2(0.105, 0.002), "grand": Vector2(0.027, 0.043), "genre": 1, "sourcil": Color("a5652f"), "rose": Color("ff7f66"), "bouche_y": -0.082, "bouche_l": 0.038},
}
static var _cache := {}
static var _shader_perso: Shader = preload("res://shaders/perso.gdshader")
static var _shader_visage: Shader = preload("res://shaders/visage.gdshader")
static var _shader_contour: Shader = preload("res://shaders/contour.gdshader")

class Os:
	var sk: Skeleton3D
	var i: int
	var repos: Vector3
	var rotation := Vector3.ZERO:
		set(v):
			rotation = v
			sk.set_bone_pose_rotation(i, Quaternion.from_euler(v))
	var decale := Vector3.ZERO:
		set(v):
			decale = v
			sk.set_bone_pose_position(i, repos + v)
	func vers(r: Vector3, k: float) -> void: rotation = rotation.lerp(r, k)
	func taille(e: Vector3) -> void: sk.set_bone_pose_scale(i, e)

var nom: String
var teinte := Color.WHITE        # pour les pièces « teinte » (la peinture d'un pot)
var sk := Skeleton3D.new()
var os := {}
var matieres: Array[ShaderMaterial] = []
var visage: ShaderMaterial
var poils: ShaderMaterial          # la touffe d'un pinceau : elle prend la couleur choisie
var vivant := false
var a_ocre := false       # Ocre et ce qu'il porte : toujours en couleurs, même quand le monde n'en a plus
var clin := 2.0
var dort := false                  # les yeux fermés pour de bon
var parle := 0.0
var haut := 1.5
var _age := 0.0

func _init(n: String, v := false) -> void:
	nom = n
	vivant = v

static func tableaux(p: Dictionary, o: PackedByteArray) -> Array:
	var s := func(k: String) -> PackedByteArray: return o.slice(int(p[k][0]), int(p[k][1]))
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = s.call("v").to_vector3_array()
	t[Mesh.ARRAY_NORMAL] = s.call("n").to_vector3_array()
	t[Mesh.ARRAY_TEX_UV] = s.call("uv").to_vector2_array()
	var c: PackedByteArray = s.call("col")
	var cols := PackedColorArray()
	cols.resize(c.size() / 4)
	for i in cols.size(): cols[i] = Color8(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
	t[Mesh.ARRAY_COLOR] = cols
	t[Mesh.ARRAY_BONES] = s.call("os").to_int32_array()
	t[Mesh.ARRAY_WEIGHTS] = s.call("poids").to_float32_array()
	t[Mesh.ARRAY_INDEX] = s.call("t").to_int32_array()
	return t

static func tableaux_bati(s: Dictionary, octets: PackedByteArray) -> Array:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	var ns := int(s["ns"])
	var lit := func(k: String, w: int) -> PackedByteArray: return octets.slice(int(s[k]), int(s[k]) + w)
	t[Mesh.ARRAY_VERTEX] = lit.call("v", ns * 12).to_vector3_array()
	t[Mesh.ARRAY_NORMAL] = lit.call("n", ns * 12).to_vector3_array()
	t[Mesh.ARRAY_TEX_UV] = lit.call("uv", ns * 8).to_vector2_array()
	t[Mesh.ARRAY_COLOR] = lit.call("col", ns * 16).to_color_array()
	t[Mesh.ARRAY_INDEX] = lit.call("i", int(s["nt"]) * 12).to_int32_array()
	return t

# les versions allégées, pour ce qui est loin (outils/lods.gd)
static func lire_lods(chemin: String) -> Array:
	if not FileAccess.file_exists(chemin): return []
	var f := FileAccess.open(chemin, FileAccess.READ)
	var n := f.get_64()
	return bytes_to_var(f.get_buffer(f.get_length() - 8).decompress(n, FileAccess.COMPRESSION_DEFLATE))

static func tableaux_loin(dossier: String, n: String, m: Dictionary) -> Array:      # (une maquette de lointains.gd)
	var o := FileAccess.get_file_as_bytes(dossier + n + ".bin").decompress(int(m["taille"]), FileAccess.COMPRESSION_DEFLATE)
	var ns := int(m["ns"])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = o.slice(0, ns * 12).to_vector3_array()
	t[Mesh.ARRAY_NORMAL] = o.slice(ns * 12, ns * 24).to_vector3_array()
	t[Mesh.ARRAY_COLOR] = o.slice(ns * 24, ns * 40).to_color_array()
	t[Mesh.ARRAY_INDEX] = o.slice(ns * 40).to_int32_array()
	return t

static func charger(n: String) -> Dictionary:
	if _cache.has(n): return _cache[n]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/persos/%s.json" % n))
	var o := FileAccess.get_file_as_bytes("res://assets/persos/%s.bin" % n)
	var m := ArrayMesh.new()
	var mats := []
	var lods := lire_lods("res://assets/persos/%s_lods.bin" % n)
	for p in d["pieces"]:
		var t := tableaux(p, o)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t, [], lods[mats.size()] if lods.size() > mats.size() else {})
		mats.append(p["matiere"])
	_cache[n] = {"mesh": m, "matieres": mats, "os": d["os"], "haut": d.get("haut", 1.5), "coques": d.get("coques", [])}
	return _cache[n]

func _ready() -> void:
	var d := charger(nom)
	haut = d["haut"]
	add_child(sk)
	for o in d["os"]: sk.add_bone(o["nom"])
	for i in d["os"].size():
		var o = d["os"][i]
		var p := int(o["parent"])
		var t := Vector3(o["tete"][0], o["tete"][1], o["tete"][2])
		if p >= 0:
			sk.set_bone_parent(i, p)
			var q = d["os"][p]["tete"]
			t -= Vector3(q[0], q[1], q[2])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, t))
		var x := Os.new()
		x.sk = sk
		x.i = i
		x.repos = t
		os[o["nom"]] = x
	sk.reset_bone_poses()
	var mi := MeshInstance3D.new()
	mi.mesh = d["mesh"]
	mi.skin = sk.create_skin_from_rest_transforms()
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.custom_aabb = AABB(Vector3(-1.2, -0.5, -1.2), Vector3(2.4, 3.0, 2.4)).merge((d["mesh"] as Mesh).get_aabb().grow(0.1))      # (un arbre est plus grand que ça : sinon il disparaît quand son pied sort de l'écran)
	var trait_ := ShaderMaterial.new()
	trait_.shader = _shader_contour
	trait_.set_shader_parameter("par_sommet", true)
	for i in d["matieres"].size():
		var mat := ShaderMaterial.new()
		match d["matieres"][i]:
			"visage":
				mat.shader = _shader_visage
				var f: Dictionary = VISAGES.get(nom, VISAGES["pantin"])
				for k in f: mat.set_shader_parameter(k, f[k])
				visage = mat
			_:
				mat.shader = _shader_perso
				mat.set_shader_parameter("par_sommet", true)
				if d["matieres"][i] in ["metal", "encre"]: mat.set_shader_parameter("brillant", 0.9)
				match d["matieres"][i]:
					"poils": mat.set_shader_parameter("lueur", 0.15); mat.set_shader_parameter("teinte", Color("e2492f")); poils = mat
					"lampe": mat.set_shader_parameter("lueur", 1.6)
					"feuilles": mat.set_shader_parameter("feuillage", 1.0)
					"encre": mat.set_shader_parameter("encre", 1.0)
					"cheveux": mat.set_shader_parameter("meches", 1.0)
				if d["matieres"][i] == "teinte": mat.set_shader_parameter("teinte", teinte); teintees.append(mat)
				if d["matieres"][i] != "lampe": mat.next_pass = trait_
				if d["matieres"][i] == "feuilles" and (nom.begins_with("arbre") or nom.begins_with("buisson")):      # le vent : le trait suit les feuilles
					mat.set_shader_parameter("vent", 1.0)
					mat.next_pass = trait_.duplicate()
					mat.next_pass.set_shader_parameter("vent", 1.0)
		if nom == "roi":                                   # (une encre rouge : les réglages de l'encre sont faits pour la violette)
			mat.set_shader_parameter("encre_bas", Vector3(1.24, 1.26, 1.20)); mat.set_shader_parameter("encre_haut", Vector3(0.90, 0.80, 0.80))
		mat.set_shader_parameter("vivant", 2.0 if a_ocre else 1.0 if vivant else 0.0)
		mat.set_shader_parameter("doux", 0.24)
		mi.set_surface_override_material(i, mat)
		matieres.append(mat)

func attache(o: String, n: Node3D) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.bone_name = o
	sk.add_child(a)
	a.add_child(n)
	return a

func regle(k: String, v) -> void:
	for m in matieres: m.set_shader_parameter(k, v)
# un arbre devant l'œil : son feuillage s'efface (la caméra y entre sans que l'écran devienne noir). Le trait, lui, se voit de l'intérieur : il part tout à fait.
func efface_feuilles(v: float) -> void:
	v = snappedf(v, 0.05)
	if v == _pres: return
	_pres = v
	for m in matieres:
		if m.get_shader_parameter("vent") != 1.0: continue
		m.set_shader_parameter("pres", v)
		m.next_pass.set_shader_parameter("pres", minf(1.0, v * 6.0))
# le milieu et les demi-tailles du feuillage, dans le modèle
static var _houppes := {}
static func houppe(nom_: String) -> AABB:
	if _houppes.has(nom_): return _houppes[nom_]
	var d := charger(nom_)
	var b := AABB()
	for i in d["matieres"].size():
		if d["matieres"][i] != "feuilles": continue
		for p in (d["mesh"] as Mesh).surface_get_arrays(i)[Mesh.ARRAY_VERTEX]: b = AABB(p, Vector3.ZERO) if b.size == Vector3.ZERO and b.position == Vector3.ZERO else b.expand(p)
	_houppes[nom_] = b
	return b
var _pres := 0.0
func pres(v: float) -> void:                 # trop près de la caméra : on voit à travers
	v = snappedf(v, 0.05)
	if v == _pres: return
	_pres = v
	for m in matieres:
		m.set_shader_parameter("pres", v)
		if m.next_pass is ShaderMaterial:
			if v > 0.0 and not m.next_pass.resource_local_to_scene: m.next_pass = m.next_pass.duplicate(); m.next_pass.resource_local_to_scene = true      # (le trait est partagé par tout le monde)
			m.next_pass.set_shader_parameter("pres", minf(1.0, v * 6.0))      # (de près, on verrait l'envers du trait : une tache noire. Il part le premier)
func teint(c: Color) -> void:                 # la peau et les pièces « teinte » changent de couleur (un buvard, et ce qu'il a bu)
	if c == teinte and _teint: return
	teinte = c; _teint = true
	if visage and not VISAGES.get(nom, {}).get("peau", false): visage.set_shader_parameter("teinte", Vector3(c.r, c.g, c.b))      # (« peau » : son visage garde sa couleur)
	for m in teintees: m.set_shader_parameter("teinte", c)
var _teint := false
# une tache d'une autre encre : la même goutte joufflue, mais orange, rouge, verte...
func encrer(c: Color, origine := Color("6a55c4"), fonce := Color("4a3a9e")) -> void:
	var de := PackedVector3Array(); var en := PackedVector3Array()
	var sombre := c.darkened(0.30)
	for q in [origine, fonce, Color(-9, 0, 0), Color(-9, 0, 0)]: de.append(Vector3(q.r, q.g, q.b))
	for q in [c, sombre, c, c]: en.append(Vector3(q.r, q.g, q.b))
	var k := Vector3(c.r / origine.r, c.g / origine.g, c.b / origine.b)
	for m in matieres:
		if m.shader == _shader_perso:
			m.set_shader_parameter("de", de); m.set_shader_parameter("en", en); m.set_shader_parameter("echanges", 2)
			m.set_shader_parameter("encre_bas", Vector3(1.24, 1.26, 1.20)); m.set_shader_parameter("encre_haut", Vector3(0.90, 0.80, 0.80))
			if m.next_pass: m.next_pass.set_shader_parameter("teinte", k)
	if visage:
		visage.set_shader_parameter("teinte", k)
		visage.set_shader_parameter("encre_bas", Vector3(1.24, 1.26, 1.20)); visage.set_shader_parameter("encre_haut", Vector3(0.90, 0.80, 0.80))
		visage.set_shader_parameter("iris", c.darkened(0.78)); visage.set_shader_parameter("cil", c.darkened(0.80))
var teintees: Array[ShaderMaterial] = []
func mine(k: String, v) -> void:
	if visage: visage.set_shader_parameter(k, v)

# les yeux clignent, la bouche suit les paroles
func vit(dt: float) -> void:
	_age += dt
	clin -= dt
	if clin < -0.14: clin = randf_range(1.6, 4.5)
	if visage == null: return
	visage.set_shader_parameter("ouvert", 0.0 if dort else 1.0 if clin > 0.0 else absf(clin + 0.07) / 0.07)
	if parle > 0.0:
		parle -= dt
		visage.set_shader_parameter("bouche", clampf(0.35 + 0.65 * sin(_age * 23.0) * sin(_age * 13.7), 0.0, 1.0) if parle > 0.0 else 0.0)
