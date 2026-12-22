extends Node3D
# Le monde : charge un lieu (fabriqué par outils/exporter_niveaux.py), y pose les objets, tient les règles.

const TEXTES := {
	"accueil": "Te voilà, Ocre ! Le Monde a perdu ses couleurs... Chaque éclat que tu trouves en rend un peu.\nIl y en a cinq dans ce jardin. Pour monter haut : trois sauts de suite, en courant !",
	"toile": "Cette toile-là n'est pas finie. Saute dedans, et tu verras la Vallée du Miroir de tes propres yeux.",
	"cheminee": "Deux murs bien serrés, et pas d'escalier... Saute contre l'un, puis saute encore : tu rebondiras sur l'autre !",
	"ilots": "Ces îlots sont trop loin pour un saut ordinaire. Cours, accroupis-toi, et saute aussitôt : tu voleras loin !",
	"vallee_123": "Voici la Vallée du Miroir. Le lac est si calme qu'il ne reflète pas le clocher : il en cache un vrai, à l'envers !\nPlonge, et entre par une fenêtre. La sortie du reflet est en bas...",
	"vallee_124": "Mon observatoire ne voit plus rien ! Il me faut trois miroirs : dans le grand arbre du bois, au belvédère de l'ouest, et sur mon toit.\nRéveille-les d'une attaque au sol !",
}

var nom := ""
var infos := {}
var fond := -60.0
var eaux := []
var heros: Heros
var cam: Node3D
var ui
var lieu: Node3D
var gouttes := 0
var vermillons := 0
var soleil: DirectionalLight3D
var occupe := false
var _depuis := ""
static var _matieres := {}

func _ready() -> void:
	Engine.max_fps = 0
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var ciel := Sky.new()
	var mc := ShaderMaterial.new()
	mc.shader = preload("res://shaders/ciel.gdshader")
	ciel.sky_material = mc
	ciel.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	ciel.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.82, 1.0)
	e.ambient_light_energy = 0.33
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.86, 0.88, 0.92)
	e.fog_depth_begin = 70.0
	e.fog_depth_end = 420.0
	e.fog_density = 0.55
	e.fog_sky_affect = 0.0
	env.environment = e
	add_child(env)
	# l'encre : un trait autour des formes, tiré de la profondeur de l'image
	var encre := MeshInstance3D.new()
	var plein := QuadMesh.new()
	plein.size = Vector2(2, 2)
	encre.mesh = plein
	var me := ShaderMaterial.new()
	me.shader = preload("res://shaders/encre.gdshader")
	me.render_priority = 100
	encre.material_override = me
	encre.extra_cull_margin = 16000.0
	encre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soleil = DirectionalLight3D.new()
	soleil.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-38), 0)
	soleil.light_color = Color(1.0, 0.95, 0.85)
	soleil.light_energy = 0.60
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 90.0
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	soleil.shadow_blur = 1.2
	add_child(soleil)
	cam = load("res://scripts/camera.gd").new()
	add_child(cam)
	cam.oeil.add_child(encre)
	heros = Heros.new()
	heros.niveau = self
	heros.cam = cam
	add_child(heros)
	cam.cible = heros
	ui = load("res://scripts/interface.gd").new()
	ui.monde = self
	add_child(ui)
	charger("jardin")
	if Jeu.essais:
		var t: Node = load("res://scripts/essais.gd").new()
		t.monde = self
		add_child(t)
	else:
		ui.titre()

static func matiere(tex: String) -> ShaderMaterial:
	if not _matieres.has(tex):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/monde.gdshader")
		m.set_shader_parameter("image", load("res://assets/textures/%s.png" % tex))
		_matieres[tex] = m
	return _matieres[tex]

static func matiere_unie(c: Color, vent := 0.0) -> ShaderMaterial:
	var cle := "%s/%s" % [c.to_html(), vent]
	if not _matieres.has(cle):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/monde.gdshader")
		var i := Image.create(4, 4, false, Image.FORMAT_RGB8)
		i.fill(Color.WHITE)
		m.set_shader_parameter("image", ImageTexture.create_from_image(i))
		m.set_shader_parameter("teinte", c)
		m.set_shader_parameter("vent", vent)
		_matieres[cle] = m
	return _matieres[cle]

func charger(n: String) -> void:
	if lieu:
		remove_child(lieu)
		lieu.queue_free()
	_depuis = nom
	nom = n
	infos = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % n))
	fond = infos["fond"]
	eaux = infos["eaux"]
	gouttes = 0
	vermillons = 0
	lieu = Node3D.new()
	add_child(lieu)
	var octets := FileAccess.get_file_as_bytes("res://assets/niveaux/%s.bin" % n)
	# le décor, un maillage par texture
	var maille := ArrayMesh.new()
	for g in infos["maillages"]:
		var nb := int(g["sommets"])
		var f := octets.slice(int(g["debut"]), int(g["debut"]) + nb * 32).to_float32_array()
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array()
		v.resize(nb); nn.resize(nb); uv.resize(nb)
		for i in nb:
			var k := i * 8
			v[i] = Vector3(f[k], f[k + 1], f[k + 2])
			nn[i] = Vector3(f[k + 3], f[k + 4], f[k + 5])
			uv[i] = Vector2(f[k + 6], f[k + 7])
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = v
		t[Mesh.ARRAY_NORMAL] = nn
		t[Mesh.ARRAY_TEX_UV] = uv
		maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		maille.surface_set_material(maille.get_surface_count() - 1, matiere(g["texture"]))
	var decor := MeshInstance3D.new()
	decor.mesh = maille
	lieu.add_child(decor)
	# les collisions
	var c = infos["collision"]
	var fc := octets.slice(int(c["debut"]), int(c["debut"]) + int(c["sommets"]) * 12).to_float32_array()
	var faces := PackedVector3Array()
	faces.resize(int(c["sommets"]))
	for i in faces.size(): faces[i] = Vector3(fc[i * 3], fc[i * 3 + 1], fc[i * 3 + 2])
	var forme := ConcavePolygonShape3D.new()
	forme.backface_collision = true
	forme.set_faces(faces)
	var corps := StaticBody3D.new()
	corps.collision_layer = 1
	corps.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = forme
	corps.add_child(cs)
	lieu.add_child(corps)
	for w in eaux:
		var m := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(w[2] - w[0], w[3] - w[1])
		m.mesh = p
		var me := ShaderMaterial.new()
		me.shader = preload("res://shaders/eau.gdshader")
		m.material_override = me
		m.position = Vector3((w[0] + w[2]) / 2, w[4], (w[1] + w[3]) / 2)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lieu.add_child(m)
	for o in infos["objets"]:
		var x: Node3D = Objets.creer(o, self)
		if x:
			x.position = Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
			x.rotation.y = deg_to_rad(o.get("angle", 0))
			lieu.add_child(x)
	Jeu.rayon_max = 160.0 if n == "jardin" else 330.0
	Jeu.couleurs(Jeu.saturation(Jeu.nombre("eclats", n), int(infos["eclats"])))
	Jeu.musique(infos["musique"])
	var a: Array = infos["arrivee"]
	var pos := Vector3(a[0], a[1], a[2])
	var cap := deg_to_rad(infos["angle"])
	if n == "jardin" and _depuis == "vallee":          # on ressort devant la toile
		for t in get_tree().get_nodes_in_group("toiles"):
			if t.get_parent() == lieu:
				pos = t.global_position + t.global_basis.z * 3.0 + Vector3.UP * 0.6
				cap = t.global_rotation.y
	heros.placer(pos, cap)
	heros.visible = true
	heros.vie = 6 if heros.vie <= 0 or _depuis != nom else heros.vie
	cam.derriere()
	Jeu.compte_change.emit()

func eau_a(p: Vector3) -> float:
	for w in eaux:
		if p.x > w[0] and p.x < w[2] and p.z > w[1] and p.z < w[3] and p.y < w[4] + 0.2: return w[4]
	return -INF

func aller(vers: String) -> void:
	if occupe: return
	occupe = true
	heros.controle = false
	Jeu.son("toile")
	await ui.rideau(1.0, 0.75)
	charger(vers)
	await get_tree().create_timer(0.15).timeout
	heros.controle = true
	occupe = false
	await ui.rideau(0.0, 0.8)
	Jeu.message.emit(infos["titre"], 2.5)

func recommencer() -> void:
	if occupe: return
	heros.vie = 6
	aller(nom)

func goutte() -> void:
	gouttes += 1
	if gouttes % 10 == 0 and heros.vie < 6:            # dix gouttes : une couleur de plus sur la palette
		heros.vie += 1
	Jeu.compte_change.emit()

func vermillon() -> void:
	vermillons += 1
	Jeu.son("vermillon", 1.0 + vermillons * 0.04)
	Jeu.message.emit("%d / 8" % vermillons, 1.0)
	Jeu.compte_change.emit()

func pantins_dire(t: String) -> void:
	ui.dialogue(TEXTES.get(t, "..."))

func eclat_pris(e: Node3D, id: int, titre: String) -> void:
	var total := int(infos["eclats"])
	var avant := Jeu.saturation(Jeu.nombre("eclats", nom), total)
	var nouveau: bool = not Jeu.a("eclats", nom, id)
	Jeu.noter("eclats", nom, id)
	var apres := Jeu.saturation(Jeu.nombre("eclats", nom), total)
	heros.figer()
	heros.vie = 6
	Jeu.son("eclat")
	cam.lacet = heros.cap                               # la caméra passe devant lui
	cam.tangage = -0.12
	if nouveau: Jeu.onde(e.global_position, avant, apres)
	Jeu.compte_change.emit()
	ui.eclat(titre, nouveau, Jeu.nombre("eclats", nom), total)
	await get_tree().create_timer(2.6).timeout
	heros.liberer()
	cam.derriere_doux()
	if nouveau and Jeu.nombre("eclats", nom) == total:
		Jeu.message.emit("%s a retrouvé toutes ses couleurs !" % infos["titre"], 4.0)
