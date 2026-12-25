extends Node3D
# Le monde : charge un lieu (fabriqué par outils/exporter_niveaux.py), y pose les objets, tient les règles.

var nom := ""
var infos := {}
var fond := -60.0
var eaux := []
var heros: Heros
var cam: Node3D
var ui
var lieu: Node3D
var gouttes := 0
var soleil: DirectionalLight3D
var occupe := false
var _depuis := ""
var porte := ""                     # par où l'on vient d'entrer (« ici » : on n'a pas bougé)
var plume: Plume
var histoire: Histoire
var trace: Trace
var couches: Couches                 # à Sépia seulement : les trois couches de peinture
var reflet: Reflet                   # le lac aux deux mondes : ce qui est du matin, ce qui est du soir
var lumiere: Eclairage               # à la fin du jeu : la lanterne et ses verres (dans les lieux où il y a des vitraux)
var finale: Finale
var env: Environment
var sous: SousEau                          # ce qu'on voit et entend sous l'eau
var mat_ciel: ShaderMaterial
var facades := {}                   # les maisons qu'on peut repeindre : numéro -> matières
var mat_encre: ShaderMaterial
var mer: Mer                                         # la mer, là où il y en a une (scripts/mer.gd)
var papier := []                    # les eaux qui ne sont que du papier (sans le bleu)
static var _matieres := {}
static var _touffe: ArrayMesh
static var _mat_herbe: ShaderMaterial
static var _fleur: ArrayMesh

func _ready() -> void:
	Engine.max_fps = 0
	get_tree().node_added.connect(_une_lampe)
	Jeu.palette_change.connect(_lampes)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	env = e
	var ciel := Sky.new()
	var mc := ShaderMaterial.new()
	mat_ciel = mc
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
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.12
	we.environment = e
	add_child(we)
	# l'encre : un trait autour des formes, tiré de la profondeur de l'image
	var encre := MeshInstance3D.new()
	var plein := QuadMesh.new()
	plein.size = Vector2(2, 2)
	encre.mesh = plein
	var me := ShaderMaterial.new()
	me.shader = preload("res://shaders/encre.gdshader")
	me.render_priority = 100
	encre.material_override = me
	mat_encre = me
	encre.extra_cull_margin = 16000.0
	encre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soleil = DirectionalLight3D.new()
	soleil.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-38), 0)
	soleil.light_color = Color(1.0, 0.95, 0.85)
	soleil.light_energy = 0.60
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 90.0
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	soleil.shadow_blur = 1.2
	add_child(soleil)
	dessin()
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
	plume = Plume.new()
	plume.monde = self
	add_child(plume)
	finale = Finale.new()
	finale.monde = self
	add_child(finale)
	histoire = Histoire.new()
	histoire.monde = self
	add_child(histoire)
	trace = Trace.new()
	trace.monde = self
	add_child(trace)
	trace.cercle.connect(cercle_ferme)
	sous = SousEau.new(self)
	add_child(sous)
	charger(Jeu.partie["lieu"] if not Jeu.essais else "jardin")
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

func vrai(c: String) -> bool:                       # une condition écrite dans un fichier de niveau : « a&b », ou « a|b&c » (a, ou bien b et c)
	if "|" in c: return Array(c.split("|")).any(vrai)
	for x in c.split("&"):
		if x.begins_with("!"):                           # « !x » : pas encore x
			if vrai(x.substr(1)): return false
		elif x.begins_with("pigment:"):
			if not (Jeu.fait("nuit") and Jeu.pigment(x.substr(8))): return false
		elif x.begins_with("eclat:"):                    # un éclat précis : « eclat:jardin:3 »
			if not Jeu.a("eclats", x.get_slice(":", 1), int(x.get_slice(":", 2))): return false
		elif x.begins_with("eclats:"):
			if Jeu.total_eclats() < int(x.substr(7)): return false
		elif not Jeu.fait(x): return false
	return true

func trouve(g: String) -> Node3D:
	for x in lieu.get_children(): if x is Objets.Pantin and x.qui == g: return x
	return null

func _exit_tree() -> void: Avance.range()
var _tard: Array = []                                  # les objets lointains, posés après coup, un peu à chaque image (glisser)
func _pose_tard(budget: int) -> void:
	var t0 := Time.get_ticks_usec()
	while not _tard.is_empty() and Time.get_ticks_usec() - t0 < budget:
		var o: Dictionary = _tard.pop_front()
		_poser(o)
		if o["genre"] == "eclat": _poser(_papillons(o))
		if _tard.is_empty():
			colorer_gouttes()
			broussaille.queue_free()
			broussaille = Broussaille.new(self)
			lieu.add_child(broussaille)
func _papillons(o: Dictionary) -> Dictionary: return {"genre": "papillons", "pos": o["pos"], "cle": "eclat:%s:%d" % [chez(o), int(o["id"])]}
var _pret := {"mailles": [], "faces": {}, "corps": {}}             # ce qui a été préparé en marchant (avance.gd)
func charger(n: String, par := "", pres := Vector3.INF) -> void:      # pres : on arrive là, en marchant ; ce qui est loin se posera juste après
	if Regions.DANS.has(n):                            # une région : on charge le pays, et on arrive chez elle
		if par == "": par = nom if nom.begins_with("maison_") else n      # (en sortant d'une maison, on est devant sa porte)
		n = Regions.pays(n)
	sous.change_de_lieu()
	_tard = []
	if lieu:
		remove_child(lieu)
		lieu.queue_free()
	_depuis = nom if nom != n or par == "" else _depuis
	porte = par if par != "" else _depuis
	nom = n; region = n
	_pret = Avance.prend(n)
	infos = _pret["infos"]
	if Jeu.fait("nuit"): Jeu.partie["etapes"]["ici_" + n] = 1
	fond = infos["fond"]
	eaux = infos["eaux"].duplicate()
	parcelles = null
	papier = []
	gouttes = 0
	lieu = Node3D.new()
	add_child(lieu)
	var octets: PackedByteArray = _pret["octets"]
	facades = {}
	debouts = []
	plis = []
	lavis = {}
	couches = null
	if infos.has("couches"):
		couches = Couches.new()
		couches.monde = self
		lieu.add_child(couches)
	else:                                             # un lieu tout en blanc (3) ou tout au crayon (1) : le dernier tableau
		var asp := float(infos.get("aspect", 0))
		RenderingServer.global_shader_parameter_set("couche", Vector4(asp, asp, 9999.0, 1.0) if asp > 0.0 else Vector4.ZERO)
	reflet = null
	mat_ciel.set_shader_parameter("lac", 0.0)
	if infos.has("reflet"):
		reflet = Reflet.new()
		reflet.monde = self
		lieu.add_child(reflet)
	lumiere = null
	if Eclairage.utile(infos):
		lumiere = Eclairage.new()
		lumiere.monde = self
		lieu.add_child(lumiere)
	# le décor, un maillage par texture
	var maille := ArrayMesh.new()
	for g in infos["maillages"]:
		var nb := int(g["sommets"])
		var k := int(g["debut"])
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = octets.slice(k, k + nb * 12).to_vector3_array()
		t[Mesh.ARRAY_NORMAL] = octets.slice(k + nb * 12, k + nb * 24).to_vector3_array()
		t[Mesh.ARRAY_TEX_UV] = octets.slice(k + nb * 24, k + nb * 32).to_vector2_array()
		maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		maille.surface_set_material(maille.get_surface_count() - 1, matiere(g["texture"]))
	if maille.get_surface_count() > 0:
		var decor := MeshInstance3D.new()
		decor.mesh = maille
		lieu.add_child(decor)
	if infos.has("collision"): lieu.add_child(Avance.garnit(Avance.corps(), _faces(octets, infos["collision"])))
	_i_lod = 0
	if infos.has("batis"):
		for d in infos["batis"]: _bati(d, octets, _pret["lods"])
	var loins: Dictionary = _pret.get("loins", {})
	_pret = {"mailles": [], "faces": {}, "corps": {}}
	for m in lavis.values(): m.set_shader_parameter("lavis", 200.0 if Jeu.fait("gratter") else 0.0)
	_herbes(octets)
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
		m.set_meta("nappe", true)
		lieu.add_child(m)
		if not Jeu.pigment("bleu"):                   # du papier : on marche dessus
			var b := BoxShape3D.new()
			b.size = Vector3(w[2] - w[0], 0.4, w[3] - w[1])
			papier.append(_solide(b, m.position - Vector3.UP * 0.2))
	if infos.has("parcelles"):
		parcelles = Parcelles.new(self)
		lieu.add_child(parcelles)
	mer = Mer.new(self) if Mer.de(infos) else null
	if mer: lieu.add_child(mer)
	mat_encre.set_shader_parameter("mer", mer.y if mer else -1000.0)
	if Lointains.a(n): lieu.add_child(Lointains.new(self, loins))
	var i_e := 0
	Jeu.sans_peinture()
	_ronds = {}; _places = []
	for o in infos["objets"]:
		var pos := Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
		if o["genre"] == "eclat":
			o["rang"] = i_e
			if Jeu.a("eclats", chez(o), int(o["id"])): _ronds[i_e] = pos
			i_e += 1
		if pres != Vector3.INF and pos.distance_to(pres) > 40.0: _tard.append(o); continue
		_poser(o)
		if o["genre"] == "eclat": _poser(_papillons(o))
	for d in infos.get("batis", []):
		if d.has("siege") and not (d.has("si") and not vrai(d["si"])): _siege(Siege.depuis(self, Vector3(d["pos"][0], d["pos"][1], d["pos"][2]), d["siege"][0], d["siege"][1], d["siege"][2]), d)
	for q in infos.get("sieges", []): lieu.add_child(Siege.depuis(self, Vector3(q[0], q[1], q[2]), q[3], q[4], q[5]))
	if Jeu.pigment("rouge") and not Jeu.fait("ruban"): Jeu.faire("ruban")         # (une partie d'avant le ruban)
	vif = false
	sombre = noirceur()
	Jeu._g("sombre", sombre)
	for r in Regions.toutes(n): if Jeu.fait("rendu_lieu_" + r): arc(false, r)
	for r in Regions.toutes(n):
		for k in Oublis.COINS.get(r, []).size():
			if Jeu.fait("nuit") and not Jeu.partie["coins"].get(r, []).has(k): _oubli(ObjetsO.Coin.new(self, k, Oublis.COINS[r][k], r), "A", k, r)
		for k in Oublis.SECHES.get(r, []).size():
			if Jeu.fait("nuit"): _oubli(ObjetsO.Seche.new(self, k, Oublis.SECHES[r][k], r), "G", k, r)
	if Oublis.HUITRES.has(n) and Jeu.fait("nuit"):
		var hu := ObjetsU.creer({"genre": "grosse_huitre"}, self)
		hu.position = Oublis.HUITRES[n]
		_oubli(hu, "Q", 0, n)
	Eclairage.lointains(self)
	var ca: Array = infos.get("carte", [])
	trace.ouvrir(infos.get("feuille", n), Rect2(ca[0], ca[1], ca[2] - ca[0], ca[3] - ca[1]) if ca.size() == 4 else _cadre())
	trace.remettre()
	Jeu.rayon_max = float(infos.get("rayon", 200.0))
	Jeu.couleurs()
	histoire.poser_blanc()
	colorer_gouttes()
	if couches: couches.regle()
	heure("jour")
	if reflet: reflet.regle()
	_carte_sol = null
	var a: Array = infos["arrivee"]
	var cle := par if par != "" else _depuis
	if infos.get("arrivees", {}).has(cle): a = infos["arrivees"][cle]
	heros.placer(Vector3(a[0], a[1], a[2]), deg_to_rad(a[3] if a.size() > 3 else infos["angle"]))
	region = Regions.a(infos, n, pres if pres != Vector3.INF else heros.global_position); _t_region = 0.0; _a_decouvrir = ""
	if Jeu.fait("nuit"): Jeu.partie["etapes"]["ici_" + region] = 1
	Jeu.musique(air())
	Jeu.ambiance(fond_sonore())
	pale = Jeu.pale(region)
	Jeu._g("pale", pale)
	_range_ronds(true)
	if infos.has("dehors"): _entre_d_un_pas()
	heros.visible = true
	heros.pesanteur = float(infos.get("pesanteur", 1.0))
	if heros.vie <= 0 or _depuis == "": heros.remplir()             # (changer de lieu ne soigne plus)
	plume.visible = Jeu.fait("plume")
	Jeu.souple_repart()
	plume.saute_a(heros.global_position + Vector3(1, 2, 0))
	cam.derriere()
	Jeu.partie["lieu"] = region if not infos.get("interieur", false) or n == "galerie" else infos.get("dehors", "bourg")
	Jeu.sauver()
	Jeu.compte_change.emit()
	broussaille = Broussaille.new(self)
	lieu.add_child(broussaille)
	ombres = Ombres.new(self)
	lieu.add_child(ombres)
	ObjetsH.chien(self)
	if n == "bourg": lieu.add_child(Ribambelle.new(self))
	lecon = Lecon.new(self) if n == "bourg" and Lecon.en_cours() else null
	if lecon: lieu.add_child(lecon)
	Galerie.regle(self, n)
	if parcelles: parcelles.souleve()
	if not Jeu.essais: add_child(Prechauffe.new(self))

func _cadre() -> Rect2:                               # le lieu vu du ciel, en carré
	var b := AABB()
	for x in lieu.get_children():
		if x is MeshInstance3D and x.mesh is ArrayMesh: b = x.get_aabb() if b.size == Vector3.ZERO else b.merge(x.get_aabb())
	var c := minf(maxf(b.size.x, b.size.z), 260.0)
	var m := b.get_center()
	return Rect2(m.x - c / 2, m.z - c / 2, c, c)

func _faces(octets: PackedByteArray, c: Dictionary) -> Array:
	return _pret["faces"][int(c["debut"])] if _pret["faces"].has(int(c["debut"])) else Avance.decoupe(Avance.faces(octets, c))

# un bâtiment sculpté (outils/bourg.py) : un maillage par matière, et ses collisions
const MOTIF := {"crepi": 0.30, "roche": 0.24, "uni": 0.5, "bois": 0.55, "pierre": 0.42, "touches": 0.17, "lune": 0.13, "feuille": 0.21}
static func matiere_bati(tex: String) -> Material:
	if not _matieres.has("b_" + tex):
		var m := ShaderMaterial.new()
		if tex == "eau": m.shader = preload("res://shaders/eau.gdshader")
		else:
			m.shader = preload("res://shaders/bati.gdshader")
			m.set_shader_parameter("image", load(Avance.image(tex)))
			m.set_shader_parameter("par_uv", tex == "tuile" or tex.begins_with("sol"))
			m.set_shader_parameter("sol", tex.begins_with("sol"))
			m.set_shader_parameter("image_roche", load("res://assets/textures/b_roche.png"))
			m.set_shader_parameter("echelle", MOTIF.get(tex, 0.5))
			if tex == "roche":
				m.set_shader_parameter("a_plat", true)
				m.set_shader_parameter("image_dessus", load("res://assets/textures/b_dessus.png"))
			m.set_shader_parameter("lueur", {"verre": 0.55, "vitre": 1.7, "lune": 0.42}.get(tex, 0.0))
		_matieres["b_" + tex] = m
	return _matieres["b_" + tex]

const SOMBRES := {"maison_cave": 1.0}      # là où il fait noir, le jaune frais éclaire
var sombre := 0.0
func noirceur() -> float: return 1.0 if nom == "mine" and not ObjetsQ.forge() else SOMBRES.get(nom, 0.0)      # (la Mine sort du noir quand la forge se rallume)
var lecon: Lecon                                      # les taches de la place, juste après le jaune
var broussaille: Broussaille                          # les buissons et les fleurs du lieu, qui freinent
var ombres: Ombres                                    # ce que le violet couche par terre
var parcelles: Parcelles                              # la carte qu'on peint (le Grand Pays)
var debouts := []                                     # ce qui pourrait se coucher : [la fiche, ce qu'on voit, ce qu'on touche]
static func _souple(tex: String) -> ShaderMaterial:   # des fleurs : elles s'écartent quand Ocre passe
	if not _matieres.has("s_" + tex):
		var m: ShaderMaterial = matiere_bati(tex).duplicate()
		m.set_shader_parameter("souple", true)
		_matieres["s_" + tex] = m
	return _matieres["s_" + tex]
var _i_lod := 0
var plis: Array[Dictionary] = []                      # les morceaux d'un livre animé : voir objets_livre.gd
var lavis := {}                                       # les matières du décor qui changera de teinte d'un coup (la ville sans nom)
func bati_tardif(quoi: String) -> Node3D:              # un bâtiment (« si »…) qui arrive en cours de visite
	var z := FileAccess.get_file_as_bytes("res://assets/niveaux/%s.bin" % nom)
	var octets := z.decompress(int(infos["taille"]), FileAccess.COMPRESSION_DEFLATE)
	var lods := Corps.lire_lods("res://assets/niveaux/%s_lods.bin" % nom)
	_i_lod = 0
	for d in infos["batis"]:
		if d["nom"] != quoi: _i_lod += d["surfaces"].size(); continue
		var n := lieu.get_child_count()
		_bati(d, octets, lods)
		return lieu.get_child(n)
	return null
func _bati(d: Dictionary, octets: PackedByteArray, lods: Array) -> void:
	if d.has("si") and not vrai(d["si"]):
		_i_lod += d["surfaces"].size()
		return
	var mob: bool = d.has("mobile")                   # un morceau qui bouge : tout est posé autour de son axe
	var axe := Vector3(d["pos"][0], d["pos"][1], d["pos"][2]) if mob else Vector3.ZERO
	var n: Node3D = Mobile.new(d["mobile"]) if mob else Node3D.new()
	n.name = d["nom"]
	n.set_meta("code", d.get("code", "")); n.set_meta("decor", d["nom"])      # (F5 : scripts/reperes.gd)
	for k in ["couches", "cote"]: if d.has(k): n.set_meta(k, d[k])
	n.position = axe
	lieu.add_child(n, true)
	var pli := n                                      # une page, ou un décor qui se dresse : tout pend à un nœud posé sur le pli
	var pied := Vector3.ZERO
	if d.has("page"):
		pied = Vector3(d["pos"][0], -7.0 if d["nom"] in ["vague", "baleine", "machoire", "lambeau"] else 0.0, d["pos"][2])
		pli = Formes.noeud(n, pied - axe)
	var corps: CollisionObject3D = n if mob else null
	var perso := {}
	for s in d["surfaces"]:
		var am: ArrayMesh = _pret["mailles"][_i_lod] if _i_lod < _pret["mailles"].size() else null
		if am == null: am = Avance.maille(s, octets, lods, _i_lod)
		_i_lod += 1
		var mi := MeshInstance3D.new()
		mi.mesh = am
		var mat := Reflet.matiere(s["tex"]) if reflet else matiere_bati(s["tex"]) if couches == null or not d.has("couches") else Couches.matiere(s["tex"], Couches.bits(d["couches"]))
		if infos.has("roche") and s["tex"].begins_with("sol"):
			mat.set_shader_parameter("falaise", true)
			mat.set_shader_parameter("teinte_roche", Color(infos["roche"]))
		if d.has("facade") and mat is ShaderMaterial:      # chaque maison se repeint : il lui faut ses propres matières
			if not perso.has(s["tex"]): perso[s["tex"]] = mat.duplicate()
			mat = perso[s["tex"]]
		if d["nom"] == "massif" and s["tex"] == "uni" and not couches and not reflet: mat = _souple(s["tex"])
		if d.get("page", 0) == 6 and mat is ShaderMaterial:
			if not lavis.has(s["tex"]): lavis[s["tex"]] = mat.duplicate()
			mat = lavis[s["tex"]]
		mi.material_override = mat
		mi.set_meta("tex", s["tex"])
		if s["detail"] or s["tex"] in ["verre", "vitre", "eau"] or s["tex"].begins_with("sol"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if s["detail"]:
			mi.visibility_range_end = 95.0
		mi.position = -(pied if d.has("page") else axe)
		pli.add_child(mi)
	if d.has("collision") and mob:
		for l in _faces(octets, d["collision"]): Avance._ajoute(n, Avance._forme(l)).position = -axe
	elif d.has("collision"):
		var c: StaticBody3D = _pret["corps"].get(int(d["collision"]["debut"]))
		c = Avance.garnit(c if c else Avance.corps(), _faces(octets, d["collision"]))          # (bâti d'avance, en marchant ; s'il manque des morceaux, on les pose)
		lieu.add_child(c)
		corps = c
		if d.has("fin"): c.collision_layer = 16      # (un poteau : Ocre s'y cogne, la caméra l'ignore)
		var gros := ""; var nt := 0
		for s in d["surfaces"]: if not s["detail"] and int(s["nt"]) > nt: nt = int(s["nt"]); gros = s["tex"]
		c.set_meta("matiere", "sol" if gros.begins_with("sol") else gros)
		if d.has("facade"): c.set_meta("facade", int(d["facade"]))
		if d.has("rebond"):                                # (une gomme, au bout d'un crayon)
			c.set_meta("rebond", float(d["rebond"]))
			c.set_meta("droit", true)
	if couches or reflet: (couches if couches else reflet).ajoute_mur(d, n, corps, octets.slice(int(d["collision"]["debut"]), int(d["collision"]["debut"]) + int(d["collision"]["sommets"]) * 12).to_vector3_array() if d.has("collision") else PackedVector3Array())
	if d.has("page"): plis.append({"d": d, "pli": pli, "corps": corps})
	elif corps and not mob and not d.has("facade") and not d.has("couches") and not d.has("cote"): debouts.append([d, n, corps])
	if d.has("facade"): facades[int(d["facade"])] = {"mats": perso.values(), "pos": Vector3(d["pos"][0], d["pos"][1], d["pos"][2])}

func _oubli(x: Node3D, lettre: String, k: int, r: String) -> void:
	x.set_meta("code", "%s-%s%d" % [Reperes.prefixe(r), lettre, k + 1])
	lieu.add_child(x)

func _siege(s: Siege, d: Dictionary) -> void:
	lieu.add_child(s)
	if reflet: reflet.ajoute(s, d.get("cote"))
	if couches and d.has("couches"): couches.ajoute(s, d["couches"], d.get("quand", ""))
const ENNEMIS := ["tache", "gomme", "taillecrayon", "punaise", "sepiole", "oursin", "buvard", "faufil", "agrafeuse", "adhesif"]      # (le pot de colle et le caméléon ne font de mal à personne très longtemps : ils restent)
func _poser(o: Dictionary) -> Node3D:
	if o["genre"] in ENNEMIS and not o.get("reste", false) and protege(Vector3(o["pos"][0], o["pos"][1], o["pos"][2])): return null      # (ce coin est à nous)
	if Jeu.triche["paix"] and (o["genre"] in ENNEMIS or o["genre"] in ["colle", "cameleon"]): return null
	if o.has("si") and not vrai(o["si"]) or o.has("sauf") and vrai(o["sauf"]): return null
	var x: Node3D = Objets.creer(o, self)
	if x:
		x.position = Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
		x.rotation.y = deg_to_rad(o.get("angle", 0))
		x.set_meta("code", o.get("code", "")); x.set_meta("genre", o["genre"]); x.set_meta("o", o)
		lieu.add_child(x)
		if reflet and not x.has_method("chez_elle") and not x.has_method("calque_fait"): reflet.ajoute(x, o.get("cote"))
		if couches and (o.has("couches") or o.has("quand")): couches.ajoute(x, o.get("couches", [1, 2, 3]), o.get("quand", ""))
	return x

func poser_genre(g: String) -> void:                  # des objets qui n'arrivent qu'en cours de route
	for o in infos["objets"]: if o["genre"] == g: _poser(o)

func dessin() -> void:                                # complet, ou léger pour les petites machines
	var beau: bool = Jeu.reglages["dessin"] > 0.5
	for x in get_tree().get_nodes_in_group("herbes"): x.visible = beau
	get_viewport().msaa_3d = Viewport.MSAA_4X if beau else Viewport.MSAA_DISABLED
	get_viewport().mesh_lod_threshold = 2.5 if beau else 4.0     # (deux fois moins de triangles qu'à 1, et l'œil n'y voit rien)
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if beau else DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 90.0 if beau else 40.0

func recharger() -> void:                             # même endroit, objets remis à jour
	var p := heros.global_position
	var c := heros.cap
	var l: float = cam.lacet
	var g := gouttes
	charger(nom, "ici")
	heros.placer(p, c)
	heros.etat = Heros.E.SOL
	gouttes = g
	cam.lacet = l

func air() -> String:
	if not Jeu.fait("nuit"): return "jardin"
	if nom in ["bourg", "galerie"]: return Jeu.partie.get("air_bourg", "bourg") if Jeu.pigment("jaune") else "gris"      # (l'air choisi au kiosque : scripts/chantiers.gd)
	if nom == "clocher": return "gris"
	if region != nom: return infos["regions"][region]["musique"]
	return infos["musique"] if nom != "jardin" or Jeu.pigment("jaune") else "gris"

func fond_sonore() -> String:
	if nom in ["galerie", "clocher"]: return "dedans"
	if Jeu.fait("nuit") and not Jeu.pigment("jaune"): return "blanc"
	return "nuit_etoilee" if nom == "nuit" else region

# ce qu'il y a sous les pieds d'Ocre : la matière du bâtiment, ou la couleur du sol peint
var _carte_sol: Image
func pas_sous(p: Vector3) -> String:
	if sur_papier(p): return "pas_papier"
	var r := heros._rayon(p + Vector3.UP * 0.4, p - Vector3.UP * 0.6)
	if r.is_empty(): return "pas"
	var m: String = r["collider"].get_meta("matiere", "") if r["collider"] else ""
	if m in ["bois", "tuile"]: return "pas_bois"
	if m == "sol" and infos.has("carte"):
		if _carte_sol == null:
			_carte_sol = load("res://assets/textures/b_sol_%s.webp" % nom).get_image()
			if _carte_sol.is_compressed(): _carte_sol.decompress()
			_carte_sol.resize(256, 256, Image.INTERPOLATE_BILINEAR)
		var c: Array = infos["carte"]
		var k := _carte_sol.get_pixel(clampi(int((p.x - c[0]) / (c[2] - c[0]) * 256.0), 0, 255), clampi(int((p.z - c[1]) / (c[3] - c[1]) * 256.0), 0, 255))
		if k.g > k.r * 1.04: return "pas_herbe" if Jeu.pigment("vert") else "pas_papier"      # (de l'herbe sans vert, c'est du papier)
		return "pas_pierre" if k.s < 0.45 else "pas"
	if nom == "reve" and m in ["uni", "crepi", "verre"]: return "pas_papier"          # (des nuages, des oreillers)
	return "pas_pierre" if m != "" else "pas"

func souffle_a(p: Vector3) -> float:                  # l'air chaud : à quelle vitesse il emporte vers le haut
	var s := 0.0
	for b in get_tree().get_nodes_in_group("souffles"): s = maxf(s, b.souffle(p))
	return s

func poussee_a(p: Vector3) -> float:
	var s := 0.0
	for b in get_tree().get_nodes_in_group("poussees"): s = maxf(s, b.pousse(p))
	return s

func _rayon_eclat() -> float: return float(infos.get("rayon_eclat", 20.0))

func _entre_d_un_pas() -> void:
	var l := lieu
	var p := heros.global_position
	for i in 2: await get_tree().physics_frame             # (que les murs soient là)
	if lieu != l or Vector2(heros.global_position.x - p.x, heros.global_position.z - p.z).length() > 0.2 or histoire.scene: return
	var k: float = cam._avance_libre(p + Vector3.UP * 0.8, heros.avant() * 1.1, 0.42, 25)
	heros.placer(p + heros.avant() * k, heros.cap)
	cam.derriere()
	plume.saute_a(heros.global_position + Vector3(1, 2, 0))
func _solide(f: Shape3D, p := Vector3.ZERO) -> StaticBody3D:
	var corps := Avance.corps(f)
	corps.position = p
	lieu.add_child(corps)
	return corps

# l'eau sans bleu n'est qu'une feuille de papier tendue : on marche dessus, elle plie et elle renvoie
func sur_papier(p: Vector3) -> bool:
	if papier.is_empty(): return false
	for w in eaux: if p.x > w[0] and p.x < w[2] and p.z > w[1] and p.z < w[3] and absf(p.y - w[4]) < 0.35: return true
	return mer != null and mer.papier_ici(p)
func choc_papier(p: Vector3, force: float) -> void:
	Jeu.son("pas_papier", 0.6, 1.0)
	Jeu.son("boing", 0.75, 0.45)
	for x in lieu.get_children() + (mer.get_children() if mer else []):
		if not x.has_meta("nappe"): continue
		x.material_override.set_shader_parameter("choc", Vector4(p.x, p.z, 0.0, force))
		var mt: ShaderMaterial = x.material_override
		x.create_tween().tween_method(func(k): mt.set_shader_parameter("choc", Vector4(p.x, p.z, k, force)), 0.0, 1.0, 0.9)

func eaux_vraies() -> void:
	for x in papier: x.queue_free()
	papier = []

# l'herbe et les fleurs : préparées par l'exportateur, par carrés de terrain
func _herbes(octets: PackedByteArray) -> void:
	if _touffe == null:
		_mat_herbe = ShaderMaterial.new()
		_mat_herbe.shader = preload("res://shaders/herbe.gdshader")
		_mat_herbe.render_priority = 101
		_touffe = _brins(6, 0.36, 0.046, 0.0)
		_fleur = _brins(1, 0.38, 0.016, 0.15)
	for g in infos.get("herbes", []):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _fleur if g["fleur"] else _touffe
		mm.instance_count = int(g["n"])
		mm.buffer = octets.slice(int(g["debut"]), int(g["debut"]) + int(g["n"]) * 64).to_float32_array()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat_herbe
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 78.0
		mi.add_to_group("herbes")
		mi.visible = Jeu.reglages["dessin"] > 0.5
		if reflet: mi.layers = 6
		lieu.add_child(mi)

static func _brins(n: int, haut: float, larg: float, fleur: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# l'alpha dit ce que c'est : 1 la feuille ou le pétale (teinté), 0,6 la tige, 0,2 le coeur
	var tri := func(q: Array, k: float) -> void:
		st.set_color(Color(1, 1, 1, k))
		for x in q: st.add_vertex(x)
	for i in n:                                     # une feuille large, courbée, au bout rond
		var a := TAU * i / n + 0.5 * (i % 3)
		var d := Vector3(cos(a), 0, sin(a))
		var l := Vector3(-d.z, 0, d.x)
		var h := haut * (0.62 + 0.38 * ((i * 5) % 7) / 6.0)
		var pts := []
		for k in 5:
			var u := k / 4.0
			var c := d * ((0.03 + 0.19 * u * u) if fleur == 0.0 else 0.03 * u) + Vector3.UP * h * (u - 0.14 * u * u * float(fleur == 0.0))
			pts.append([c, larg * [0.62, 1.0, 1.0, 0.74, 0.20][k] if fleur == 0.0 else larg])
		for k in 4:
			var p: Array = pts[k]; var q: Array = pts[k + 1]
			tri.call([p[0] - l * p[1], p[0] + l * p[1], q[0] + l * q[1], p[0] - l * p[1], q[0] + l * q[1], q[0] - l * q[1]], 1.0 if fleur == 0.0 else 0.6)
	if fleur > 0.0:
		var c := Vector3(0.03, haut, 0)
		for i in 5:
			var a := TAU * i / 5.0
			var u := Vector3(cos(a), 0.18, sin(a)) * fleur
			var w := Vector3(-sin(a), 0, cos(a)) * fleur
			var bout := c + u * 1.02
			for q in [[c, c + u * 0.45 - w * 0.40, c + u * 0.85 - w * 0.36], [c, c + u * 0.85 - w * 0.36, bout], [c, bout, c + u * 0.85 + w * 0.36], [c, c + u * 0.85 + w * 0.36, c + u * 0.45 + w * 0.40]]: tri.call(q, 1.0)
		for i in 6:
			var a := TAU * i / 6.0; var b := TAU * (i + 1) / 6.0
			var y := c + Vector3.UP * fleur * 0.16
			tri.call([y + Vector3.UP * fleur * 0.14, y + Vector3(cos(a), 0, sin(a)) * fleur * 0.32, y + Vector3(cos(b), 0, sin(b)) * fleur * 0.32], 0.2)
	st.generate_normals()
	return st.commit()

# --- la lumière : le jour gris, le jour doré, la nuit, les intérieurs
var _lum := []
func _lumiere(l: Array) -> void:                       # couleur et force du soleil, couleur et force de l'ambiance, brume, nuit
	_lum = l
	soleil.light_color = Jeu.connue(l[0])
	soleil.light_energy = l[1]
	env.ambient_light_color = Jeu.connue(l[2])
	env.ambient_light_energy = l[3]
	env.fog_light_color = Jeu.connue(l[4])
	mat_ciel.set_shader_parameter("nuit", l[5])
	mat_ciel.set_shader_parameter("soir", float(_heure() == "soir" and l[5] < 0.5))
	Chantiers.allume(self, 0.0 if _heure() == "" else 0.55 if l[5] < 0.5 else 1.0)
	mat_ciel.set_shader_parameter("peint", 1.0 if infos.get("ambiance", "") == "nuit" else 0.0)
	mat_ciel.set_shader_parameter("reve", 1.0 if infos.get("ambiance", "") == "reve" else 0.0)

func _lampes(_x = null) -> void:                         # la lumière n'a que les couleurs qu'on a retrouvées
	if _lum.size() > 0: _lumiere(_lum)
	for n in get_tree().get_nodes_in_group("lampes_teintes"): n.light_color = Jeu.connue(n.get_meta("vraie"))
func _une_lampe(n: Node) -> void:
	if not (n is OmniLight3D or n is SpotLight3D): return
	(func():
		if not is_instance_valid(n) or n.has_meta("vraie"): return
		n.set_meta("vraie", n.light_color); n.add_to_group("lampes_teintes"); n.light_color = Jeu.connue(n.light_color)).call_deferred()

func _clos() -> bool: return infos.get("interieur", false) or infos.get("ambiance", "") in ["mine", "coulisses", "cuisine", "biblio", "puits"]

func _jour() -> Array:
	match infos.get("ambiance", ""):
		"reflet": return Reflet.lum(maxi(0, Reflet.ici_static))
		"coulisses":                                      # derrière la toile : la pénombre, et la scène quand les projecteurs sont allumés
			var k := 0.10 * histoire.projecteurs() / 3.0
			return [Color(1.0, 0.92, 0.84), 0.26 + k, Color(0.90, 0.82, 1.0), 0.72 + k, Color(0.20, 0.14, 0.30), 0.0]
		"sepia":
			match Couches.ici_static:
				1: return [Color(1.0, 0.98, 0.94), 0.30, Color(0.95, 0.92, 0.94), 0.66, Color(0.92, 0.87, 0.76), 0.0]
				3: return [Color(1.0, 0.98, 0.94), 0.36, Color(0.84, 0.87, 1.0), 0.56, Color(0.80, 0.84, 0.93), 0.0]
			return [Color(1.0, 0.78, 0.50), 0.44, Color(0.96, 0.82, 0.84), 0.58, Color(0.97, 0.76, 0.52), 0.0]
		"observatoire": return Observatoire.lum(Observatoire.ombre())
		"puits": return [Color(0.92, 0.96, 1.0), 0.22, Color(0.74, 0.86, 1.0), 0.70, Color(0.22, 0.40, 0.56), 0.0]      # un peu de jour, tout en haut
		"blanc": return [Color(1.0, 0.98, 0.94), 0.36, Color(0.84, 0.87, 1.0), 0.56, Color(0.86, 0.885, 0.95), 0.0]
		"crayon": return [Color(1.0, 0.98, 0.94), 0.30, Color(0.95, 0.92, 0.94), 0.66, Color(0.92, 0.87, 0.76), 0.0]
		"noir": return [Color(0.62, 0.68, 1.0), 0.16, Color(0.52, 0.56, 0.95), 0.62, Color(0.05, 0.05, 0.14), 1.0]      # l'essai de la nuit
		"cire": return [Color(1.0, 0.95, 0.84), 0.22, Color(0.95, 0.94, 1.0), 0.55, Color(0.97, 0.94, 0.86), 0.0]      # la première page
		"nuit": return [Color(0.78, 0.84, 1.0), 0.30, Color(0.58, 0.66, 1.0), 0.66, Color(0.12, 0.20, 0.50), 1.0]      # la Nuit étoilée
		"reve": return [Color(0.88, 0.84, 1.0), 0.32, Color(0.74, 0.68, 1.0), 0.72, Color(0.42, 0.34, 0.72), 1.0]
	if infos.get("ambiance", "") == "mine":             # sous la terre : des cristaux froids, et la forge quand elle est rallumée
		if not ObjetsQ.forge():                          # la forge est froide : on n'y voit que les cristaux, et ce qu'on allume (le temps du duel, la craie de Fusain éclaire un peu)
			return [Color(0.80, 0.84, 1.0), 0.14, Color(0.70, 0.74, 1.0), 0.50, Color(0.16, 0.15, 0.30), 0.0] if Duel.en_cours else [Color(0.78, 0.82, 1.0), 0.04, Color(0.62, 0.66, 1.0), 0.16, Color(0.09, 0.08, 0.17), 0.0]
		return [Color(0.92, 0.92, 1.0), 0.26, Color(0.84, 0.78, 1.0), 0.72, Color(0.28, 0.25, 0.48), 0.0]
	if nom == "maison_cave": return [Color(0.80, 0.82, 1.0), 0.05, Color(0.72, 0.74, 1.0), 0.20, Color(0.16, 0.14, 0.20), 0.0]      # une cave : on n'y voit goutte
	if infos.get("interieur", false) or infos.get("ambiance", "") in ["cuisine", "biblio"]:
		var clair: bool = Jeu.pigment("jaune")
		return [Color(1.0, 0.93, 0.80) if clair else Color(0.93, 0.93, 1.0), 0.28 if clair else 0.24, Color(1.0, 0.92, 0.84) if clair else Color(0.92, 0.92, 1.0), 0.70 if clair else 0.66, Color(0.5, 0.45, 0.5), 0.0]
	if not Jeu.pigment("jaune"): return [Color(1.0, 0.97, 0.92), 0.27, Color(0.93, 0.91, 0.96), 0.66, Color(0.92, 0.88, 0.80), 0.0]
	match Jeu.partie.get("heure", ""):                   # l'heure choisie sur le banc d'Olive (scripts/chantiers.gd)
		"soir": return [Color(1.0, 0.70, 0.44), 0.42, Color(0.93, 0.78, 0.90), 0.56, Color(0.96, 0.66, 0.52), 0.0]
		"nuit": return [Color(0.66, 0.76, 1.0), 0.27, Color(0.52, 0.58, 0.95), 0.56, Color(0.12, 0.14, 0.32), 1.0]
	if not Jeu.pigment("bleu"): return [Color(1.0, 0.88, 0.68), 0.33, Color(0.96, 0.91, 0.93), 0.63, Color(0.98, 0.86, 0.66), 0.0]
	return [Color(1.0, 0.92, 0.74), 0.36, Color(0.82, 0.87, 1.0), 0.64, Color(0.80, 0.89, 0.97), 0.0]

func heure(q: String) -> void:
	var dedans := _clos()
	soleil.shadow_enabled = not dedans
	env.background_mode = Environment.BG_COLOR if infos.get("poupee", false) else Environment.BG_SKY      # (une maison ouverte : dessinée sur une page)
	env.background_color = Jeu.connue(Color("efe4cb"))
	soleil.rotation = Vector3(deg_to_rad(-62), deg_to_rad(-28), 0) if dedans else _soleil(q)
	env.fog_depth_end = 420.0 if couches == null and not infos.has("aspect") else 210.0
	_lumiere([Color(0.62, 0.72, 1.0), 0.24, Color(0.46, 0.52, 0.92), 0.52, Color(0.10, 0.12, 0.28), 1.0] if q == "nuit" else _jour())

func _heure() -> String: return Jeu.partie.get("heure", "") if not _clos() and infos.get("ambiance", "") == "" and couches == null and not infos.get("interieur", false) else ""
func _soleil(q: String) -> Vector3:                    # le soir, il est bas, au-dessus du lac
	return Vector3(deg_to_rad(-17), deg_to_rad(74), 0) if q != "nuit" and _heure() == "soir" else Vector3(deg_to_rad(-44), deg_to_rad(-38), 0)
func passe_heure(k: String, d: float) -> void:         # le temps passe, d'un coup, pendant qu'on est assis
	var a := _lum.duplicate()
	var r := soleil.rotation
	var s0 := float(_heure() == "soir")
	Jeu.partie["heure"] = k
	var b := _jour()
	var r1 := _soleil("jour")
	create_tween().tween_method(func(q: float):
		_lumiere(range(6).map(func(i): return lerp(a[i], b[i], q)))
		mat_ciel.set_shader_parameter("soir", lerpf(s0, float(k == "soir"), q))
		Chantiers.allume(self, maxf(_lum[5], 0.55 * lerpf(s0, float(k == "soir"), q)))
		soleil.rotation = Vector3(lerp_angle(r.x, r1.x, q), lerp_angle(r.y, r1.y, q), 0), 0.0, 1.0, 0.05 if Jeu.vite else d)

func jour_doux(d: float) -> void:
	var a := _lum.duplicate()
	var b := _jour()
	var s0 := sombre; sombre = noirceur()
	create_tween().tween_method(func(k): _lumiere(range(6).map(func(i): return lerp(a[i], b[i], k))); Jeu._g("sombre", lerpf(s0, sombre, k)), 0.0, 1.0, 0.05 if Jeu.vite else d)

func eau_a(p: Vector3) -> float:
	if papier.size() > 0: return -INF
	for w in eaux:                                    # (une sixième valeur : l'eau est ronde)
		if p.x > w[0] and p.x < w[2] and p.z > w[1] and p.z < w[3] and p.y < w[4] + 0.2 and (w.size() < 6 or Vector2(p.x - (w[0] + w[2]) / 2, p.z - (w[1] + w[3]) / 2).length() < w[5]): return w[4]
	return mer.niveau(p) if mer else -INF

func aller(vers: String, par := "") -> void:
	if occupe: return
	occupe = true
	heros.controle = false
	Jeu.son("toile")
	await ui.rideau(1.0, 0.75)
	charger(vers, par)
	if _au_banc: _reveil_au_banc()
	await get_tree().create_timer(0.15).timeout
	occupe = false
	if histoire.a_une_arrivee(vers):                     # la première fois, une scène
		ui.rideau(0.0, 0.8)
		await histoire.arrivee(vers)
		return
	heros.controle = true
	await ui.rideau(0.0, 0.8)
	Jeu.message.emit(titre(), 2.5)
	if pale > 0.2 and not Jeu.fait("vu_pale") and not Jeu.essais: histoire.explique_pale()

# Au milieu du pont, la même tour existe des deux côtés, à dec l'une de l'autre (sas.gd) : portes fermées, Ocre passe de l'une à l'autre sans s'arrêter, sans se tourner, et sans qu'on lui prenne la main.
var venu_par_la_tour := false
func glisser(vers: String, dec: Vector3) -> void:
	if occupe: return
	occupe = true
	await ui.fige()
	var h := heros
	var e := [h.global_position + dec, h.cap, h.v, h.vy, h.vh, h.velocity, h.etat, h.plane]
	var c := [cam.lacet, cam.tangage, cam._pivot + dec, cam._recul]
	var q := plume.global_position + dec
	charger(vers, "", e[0])
	h.placer(e[0], e[1])
	h.v = e[2]; h.vy = e[3]; h.vh = e[4]; h.velocity = e[5]; h.etat = e[6]; h.plane = e[7]
	cam.lacet = c[0]; cam.tangage = c[1]; cam._pivot = c[2]; cam._recul = c[3]
	plume.saute_a(q)
	for i in 2: await get_tree().process_frame
	occupe = false
	ui.degele(0.3)
	venu_par_la_tour = true                               # (le nom du pays, et la première fois sa scène : quand il sort de la tour)

# À pied, d'un pays à l'autre : pas de rideau. La dernière image reste à l'écran, le pays d'en face apparaît dessous, et Ocre ne s'arrête pas de marcher.
func passer(vers: String, par := "") -> void:
	if occupe: return
	occupe = true
	heros.controle = false
	var allure_ := maxf(heros.v, 4.5)
	var ecart := wrapf(cam.lacet - heros.cap - PI, -PI, PI)
	var tang: float = cam.tangage
	heros.seul = Vector3(sin(heros.cap), 0, cos(heros.cap)) * 0.8
	await get_tree().create_timer(0.12).timeout
	await ui.fige()
	charger(vers, par)
	heros.etat = Heros.E.SOL
	var pose_: bool = infos.get("arrivees", {}).get(par, []).size() > 4             # (une arrivée sans élan : au bord d'une terrasse)
	heros.v = 0.0 if pose_ else allure_
	heros.seul = Vector3.ZERO if pose_ else Vector3(sin(heros.cap), 0, cos(heros.cap)) * 0.8
	if absf(ecart) < 0.9: cam.lacet = wrapf(cam.lacet + ecart, -PI, PI); cam.tangage = tang
	for i in 4: await get_tree().process_frame
	occupe = false
	if histoire.a_une_arrivee(vers):
		heros.seul = Vector3.ZERO
		ui.degele(1.2)
		await histoire.arrivee(vers)
		return
	ui.degele(0.9)
	await get_tree().create_timer(0.7).timeout
	heros.seul = Vector3.ZERO
	if not histoire.scene: heros.controle = true
	Jeu.message.emit(infos["titre"], 2.5)
	if pale > 0.2 and not Jeu.fait("vu_pale") and not Jeu.essais: histoire.explique_pale()

# plus une seule pastille : il s'endort, et se réveille sur le dernier banc où il s'est assis dans ce lieu (à l'entrée, s'il n'y en a pas)
func recommencer() -> void:
	if occupe: return
	_au_banc = true
	aller(nom)
var _au_banc := false
func _reveil_au_banc() -> void:
	_au_banc = false
	heros.remplir()
	var b: Array = Jeu.partie["bancs"].get(nom, [])
	if b.size() < 3: return
	var ici := Vector3(b[0], b[1], b[2])
	for s in get_tree().get_nodes_in_group("sieges"):
		if lieu.is_ancestor_of(s) and s.global_position.distance_to(ici) < 0.6:
			s.reveille(heros)
			return

# Une goutte se ramasse toujours. Grise ou d'une couleur à soi, elle rend un quart de pastille s'il en manque ; une primaire remplit aussi son bocal.
# Une couleur mélangée (elles sont rares) rend toute une pastille, et quand Ocre sait séparer les couleurs, elle remplit aussi ses deux bocaux.
# La peinture qu'un choc vient de renverser (soin faux) ne soigne pas : elle retourne seulement dans son bocal. Rend vrai si elle a servi à quelque chose.
func goutte(k := "gris", q := 3.0, soin := true) -> bool:
	var prise := false
	if soin and not Jeu.RECETTES.has(k) and heros.soigne_quart():
		prise = true
		if not Jeu.fait("vu_quart") and Jeu.fait("nuit"):
			Jeu.faire("vu_quart")
			Jeu.message.emit("Une goutte rend un quart de vie. Quatre gouttes, et tu as une pastille toute neuve !", 3.6)
	if k in Jeu.POTS: prise = Jeu.verser(k, q) or prise
	elif Jeu.RECETTES.has(k):
		prise = heros.soigne()
		if Jeu.fait("don_couteau"):
			for i in 2:
				if not Jeu.verser(Jeu.RECETTES[k][i], q): continue
				prise = true
				lieu.add_child(Objets.Separee.new(self, Jeu.RECETTES[k][i], 1.0 - 2.0 * i))
	gouttes += 1
	Jeu.compte_change.emit()
	return prise
func goutte_utile(k: String) -> bool:                  # (pour le foulard aimanté : il n'attire que ce qui sert)
	if heros.vie < heros.vie_pleine(): return true
	if k in Jeu.POTS: return Jeu.partie["pots"][k] < Jeu.pot_plein() - 0.2
	return Jeu.RECETTES.has(k) and Jeu.fait("don_couteau") and Jeu.RECETTES[k].any(goutte_utile)
# quelqu'un parle, ou une scène se joue : personne n'attaque
func hors_de_vue() -> bool: return parle() or parcelles != null and parcelles.cache(heros.global_position)      # les ennemis ne l'embêtent pas : on se parle, ou il est dans les blés
func parle() -> bool: return occupe or histoire != null and histoire.scene or ui != null and ui.boite.visible

# la vraie couleur de chaque goutte : près de l'eau, bleue ; près d'une lampe, jaune ; près du feu, rouge ; et ailleurs, de tout
const PARTS := {"jaune": 0.31, "bleu": 0.27, "rouge": 0.26, "vert": 0.06, "orange": 0.05, "violet": 0.05}      # (les mélangées soignent : elles sont rares)
func colorer_gouttes() -> void:
	var l := get_tree().get_nodes_in_group("gouttes").filter(func(g): return lieu.is_ancestor_of(g) and not g.vole)
	var reste := l.size()
	for k in PARTS:
		var s := sources(k)
		var d := []
		for i in l.size():
			if l[i].vraie != "gris": continue
			var p: Vector3 = l[i].global_position
			var q: float = 1000.0 + ((i * 7 + k.length() * 5) % 13)              # (rien de tel ici : quelques gouttes, réparties)
			for x in s: q = minf(q, (p.distance_to(x) if x is Vector3 else _vers_eau(p, x)))
			d.append([q, i])
		d.sort()
		var part := mini(d.size(), reste if k == "violet" else roundi(l.size() * PARTS[k]))
		reste -= part
		for i in part:
			l[d[i][1]].vraie = k
			if d[i][0] < 7.0: l[d[i][1]].set_meta("source", true)
	for g in l: g.teinter()
	repousser()
func repousser() -> void:                             # elles reviennent là où un éclat a tout repeint, et près de leur source
	for g in get_tree().get_nodes_in_group("gouttes"):
		if lieu.is_ancestor_of(g) and not g.vole: g.repousse = protege(g.global_position) or g.has_meta("source") and Jeu.a_couleur(g.vraie)
# une couleur de plus : les gouttes et les perles qui l'attendaient se montrent
func teinter_gouttes(fete := true) -> void:
	for g in get_tree().get_nodes_in_group("gouttes"): if lieu.is_ancestor_of(g): g.teinter(fete)
	for x in get_tree().get_nodes_in_group("perles_ici"): if lieu.is_ancestor_of(x) and not x.is_queued_for_deletion(): x.montre(fete)
	repousser()
func teinter_taches() -> void:                          # une couleur de plus : l'encre des taches qu'elle peut battre se montre
	for x in get_tree().get_nodes_in_group("taches"): if lieu.is_ancestor_of(x) and x.has_method("teindre"): x.teindre(true)

# --- les perles
func serie(r := region) -> String:                         # la couleur de la série du lieu : la plus nombreuse
	var n := {}
	for o in infos["objets"]: if o["genre"] == "perle" and chez(o) == r: n[o["couleur"]] = n.get(o["couleur"], 0) + 1
	return "" if n.is_empty() else n.keys().reduce(func(a, k): return k if n[k] > n[a] else a)
static func perles_de(inf: Dictionary, n: String, k := "") -> Array:     # [trouvées, en tout] ; k : d'une couleur seulement
	var l: Array = inf["objets"].filter(func(o): return o["genre"] == "perle" and Regions.de(o, n) and (k == "" or o["couleur"] == k) and (not o.get("dessous", false) or Jeu.a_couleur("violet")))
	var a: Array = Jeu.partie["perles"].get(n, [])
	return [l.filter(func(o): return a.has(int(o["id"]))).size(), l.size()]
func perle(x: Node3D) -> void:
	if not Jeu.partie["perles"].has(x.chez): Jeu.partie["perles"][x.chez] = []
	Jeu.partie["perles"][x.chez].append(x.id)
	Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) + 1
	var q := perles_de(infos, x.chez, x.couleur)
	Jeu.son("vermillon", 1.0 + 0.04 * (q[0] % 9))
	Jeu.message.emit("Perles %s : %d / %d" % [Histoire.PLURIEL[x.couleur], q[0], q[1]], 1.4)
	if not Jeu.fait("vu_perle"): Jeu.faire("vu_perle"); histoire.premiere_perle.call_deferred()
	ui.perle_prise()
	Jeu.sauver()
	Jeu.compte_change.emit()

func _vers_eau(p: Vector3, w: Array) -> float:
	return Vector3(maxf(0.0, maxf(w[0] - p.x, p.x - w[2])), minf(0.0, w[4] - p.y + 1.5), maxf(0.0, maxf(w[1] - p.z, p.z - w[3]))).length()

func sources(k: String) -> Array:
	if k == "bleu": return Array(eaux) + infos.get("mer", {}).get("sources", [])
	var l := []
	if k not in Jeu.POTS: return l
	for o in infos["objets"]:
		var feu: bool = o["genre"] in ["brasero", "soufflet", "foyer"] or o["genre"] == "lumiere" and Color(o.get("couleur", "ffd08a")).h < 0.095
		var lampe: bool = o["genre"] in ["lumiere", "projecteur", "lampion", "lampe_mine"] or o["genre"] == "decor" and o.get("nom", "") == "lanterne"
		if feu if k == "rouge" else (lampe and not feu): l.append(Vector3(o["pos"][0], o["pos"][1], o["pos"][2]))
	return l

# un coin que les éclats ont repeint est vivant : les gouttes y repoussent, les ennemis n'y reviennent plus
func protege(p: Vector3) -> bool:
	for o in infos["objets"]:
		if o["genre"] == "eclat" and Jeu.a("eclats", chez(o), int(o["id"])) and Vector3(o["pos"][0], o["pos"][1], o["pos"][2]).distance_to(p) < _rayon_eclat(): return true
	return false

func condition(c: String, r := region) -> bool:       # quand un éclat caché apparaît-il ?
	match c:
		"perles":
			var q := perles_de(infos, r, serie(r))
			return q[0] >= q[1]
		"facades": return range(7).all(func(i): return Jeu.partie["maisons"].has(str(i)))
		"miroirs": return Jeu.nombre("miroirs", nom) >= 3
		"projecteurs": return Jeu.fait("ombre_vue")
		"mots": return histoire.mots() >= 4
		"portraits": return ObjetsS.portraits() >= 4
		"coloriage": return range(5).all(func(i): return Jeu.fait("case_livre_%d" % i))
	return Jeu.fait(c)

# le trait vient de se refermer : la couleur agit sur tout ce qu'il entoure
func cercle_ferme(k: String, b: Dictionary) -> void:
	Jeu.son("eclat", 1.6, 0.35)
	Objets.Lueur.sur(self, b["milieu"], Trace.TEINTES[k], b["rayon"] + 0.9)
	for x in get_tree().get_nodes_in_group("cerclables"):
		if trace.dans(b, x.global_position): x.au_cercle(k)
	if ombres: ombres.cercle(k, b)
	Jeu.partie["cercles"] = int(Jeu.partie.get("cercles", 0)) + 1

func eclat_pris(e: Node3D, id: int, titre: String, rang: int) -> void:
	var r: String = e.chez if e is Objets.Eclat else nom
	var total := eclats_de(r)
	var nouveau: bool = not Jeu.a("eclats", r, id)
	Jeu.noter("eclats", r, id)
	heros.figer()
	heros.soigne()
	for p in Jeu.pots_a_soi(): Jeu.verser(p, Jeu.pot_plein())      # (un éclat : une pastille, et des bocaux pleins)
	repousser.call_deferred()
	Jeu.son("eclat")
	cam.tourne(heros.cap, -0.12)                        # la caméra passe devant lui
	if nouveau: _ronds[rang] = e.global_position; _rond_neuf(rang)
	ui.eclat(titre, nouveau, Jeu.nombre("eclats", r), total, r)
	await get_tree().create_timer(2.6).timeout
	heros.liberer()
	cam.derriere_doux()
	if nouveau: await Reveils.scene(self, "eclat:%s:%d" % [r, id])
	if nouveau and not Jeu.fait("eclat_explique"): await histoire.premier_eclat()
	if nouveau and Jeu.nombre("eclats", r) == total:
		Jeu.message.emit("%s : tous les éclats sont retrouvés !" % titre_de(r), 4.0)
	if nouveau: rendu(r)
	if nouveau and Jeu.fait("galerie") and GrandPortrait.ETAPES.any(func(x): return int(x["n"]) == Jeu.total_eclats()):
		await get_tree().create_timer(0.1 if Jeu.vite else 1.5).timeout
		Jeu.message.emit("Au bourg, quelque chose a bougé sur le grand portrait...", 4.5)

# --- les régions (regions.gd) : l'ouest du Grand Pays s'appelle les Collines
var region := ""                                      # celle où marche Ocre ; ailleurs, le nom du lieu
var _t_region := 0.0
var _a_decouvrir := ""                                # une région où l'on vient d'entrer, et dont la première scène attend qu'il ait les pieds par terre
func chez(o: Dictionary) -> String: return o.get("lieu", nom)
func titre_de(r: String) -> String: return infos["regions"][r]["titre"] if infos.get("regions", {}).has(r) else infos["titre"]
func titre() -> String: return titre_de(region)
func eclats_de(r: String) -> int: return Oublis.ECLATS.get(r, int(infos["eclats"]))
func _suit_region(dt: float) -> void:
	if not infos.has("regions") or occupe or histoire.scene or ui._titre_ouvert: return
	var r := Regions.a(infos, nom, heros.global_position)
	_t_region = _t_region + dt if r != region else 0.0
	if _t_region > 0.8:                                # (pas à chaque pas, quand on longe la rivière)
		_t_region = 0.0
		region = r
		var neuve: bool = not Jeu.fait("ici_" + r)
		Jeu.partie["etapes"]["ici_" + r] = 1
		Jeu.partie["lieu"] = r
		Jeu.musique(air()); Jeu.ambiance(fond_sonore())
		Jeu.compte_change.emit()
		if r == nom: Jeu.faire(nom)                       # (sorti des Collines à pied, sans être jamais passé par le pont)
		_a_decouvrir = r if r != nom and histoire.a_une_arrivee(r) else ""
		if _a_decouvrir == "" and (neuve or r != nom): Jeu.message.emit(titre(), 2.5)
	if _a_decouvrir != "" and _a_decouvrir == region and heros.controle and heros.etat == Heros.E.SOL and heros.is_on_floor():
		_a_decouvrir = ""
		if histoire.a_une_arrivee(region): histoire.arrivee(region)

# les ronds repeints autour des éclats trouvés. L'image n'en garde que huit à la fois : ailleurs, c'est assez ; dans le Grand Pays, les huit plus proches
const NB_RONDS := 8
var _ronds := {}                                      # le rang de l'éclat -> où il était
var _places: Array = []                               # huit places : le rang qui y est, ou -1
var _t_ronds := 0.0
func _range_ronds(vite := false) -> void:
	_t_ronds -= get_physics_process_delta_time()
	if not vite and (_ronds.size() <= NB_RONDS or _t_ronds > 0.0): return
	_t_ronds = 0.5
	if _places.is_empty(): _places.resize(NB_RONDS); _places.fill(-1)
	var p := heros.global_position
	var l := _ronds.keys()
	l.sort_custom(func(a, b): return p.distance_to(_ronds[a]) < p.distance_to(_ronds[b]))
	for q in l.slice(0, NB_RONDS):
		if _places.has(q): continue
		var i := _places.find(-1)
		if i < 0:                                       # plus de place : le plus loin s'en va, s'il est nettement plus loin
			for k in NB_RONDS: if i < 0 or p.distance_to(_ronds[_places[k]]) > p.distance_to(_ronds[_places[i]]): i = k
			if not vite and p.distance_to(_ronds[_places[i]]) < p.distance_to(_ronds[q]) + 15.0: continue
		_places[i] = q
		if vite: Jeu.peinture(i, _ronds[q], _rayon_eclat())
		else: Jeu.peindre(i, _ronds[q], _rayon_eclat(), 1.4)
func _rond_neuf(rang: int) -> void:
	if _places.is_empty(): _places.resize(NB_RONDS); _places.fill(-1)
	var i := _places.find(-1)
	if i < 0: for k in NB_RONDS: if i < 0 or heros.global_position.distance_to(_ronds[_places[k]]) > heros.global_position.distance_to(_ronds[_places[i]]): i = k
	_places[i] = rang
	Jeu.peindre(i, _ronds[rang], _rayon_eclat())

# --- un lieu arrive délavé, et retrouve ses couleurs éclat par éclat (Jeu.pale). Quand il ne lui manque plus rien, un arc-en-ciel s'y installe
var pale := 0.0
var vif := false                                      # une scène veut toutes les couleurs (la fête de la fin)
func arc(neuf: bool, r := region) -> void:
	var a: Array = Oublis.ARCS.get(r, [Vector3(0, -8, -0.52 * float(infos.get("rayon", 200))), 0.5 * float(infos.get("rayon", 200))])
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/arc.gdshader")
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = a[0]; m.scale = Vector3.ONE * a[1]
	m.add_to_group("arcs")
	lieu.add_child(m)
	if neuf: m.create_tween().tween_method(func(k): s.set_shader_parameter("force", k), 0.0, 1.0, 0.1 if Jeu.vite else 4.0).set_trans(Tween.TRANS_SINE)
	else: s.set_shader_parameter("force", 1.0)
func rendu(r := region) -> void:                      # après un éclat ou un coin : ce lieu a-t-il retrouvé toutes ses couleurs ?
	if not Jeu.a_repeindre(r) or Jeu.fait("rendu_lieu_" + r) or Jeu.part_couleurs(r) < 1.0: return
	var n := nom
	Jeu.faire("rendu_lieu_" + r)
	await get_tree().create_timer(0.1 if Jeu.vite else 3.0).timeout
	if nom != n: return
	arc(true, r)
	Jeu.son("pigment", 1.1)
	for k in 18: Formes.particules(lieu, heros.global_position + Vector3(cos(k * 0.35), 0.4 + 0.15 * (k % 3), sin(k * 0.35)) * 3.0, Objets.Goutte.TEINTES[Jeu.ROUE[k % 6]], 8, 6.0, 0.10, 1.2)
	Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) + 3
	Jeu.faire("vu_perle")
	ui.perle_prise()
	ui.lieu(titre_de(r), "Toutes ses couleurs sont revenues !  Trois perles pour toi.")
	Jeu.sauver()
	Jeu.compte_change.emit()
	if Oublis.rendus() >= Oublis.BLOUSE_A and not Jeu.partie["achats"].has("blouse:arc"):
		Jeu.partie["achats"]["blouse:arc"] = 1
		Jeu.partie["porte"]["blouse"] = "arc"
		heros.modele.habille()
		ui.nouveau("Une tenue pour les affaires d'Ocre", "La blouse arc-en-ciel", "Pour l'enlever : le carnet, page Affaires", "Cinq lieux ont retrouvé toutes leurs couleurs. Il en restait un peu pour toi.")

var _guette := 2.0
func _physics_process(dt: float) -> void:
	if not _tard.is_empty(): _pose_tard(4000)
	_suit_region(dt)
	_range_ronds()
	var but := 0.0 if vif else Jeu.pale(region)
	if pale != but:
		pale = but if Jeu.vite else move_toward(pale, but, dt * 0.12)
		Jeu._g("pale", pale)
	_guette -= dt
	if _guette <= 0.0: _guette = 2.0; Recits.guette(self)
	if _guette == 2.0 and not Jeu.fait("atelier_offert") and heros.controle and not occupe and not histoire.scene and heros.etat == Heros.E.SOL and Jeu.tout_trouve(): histoire.atelier_offert()
	# personne devant soi : on demande conseil à Plume
	if heros.controle and not occupe and not histoire.scene and heros.etat == Heros.E.SOL and not ui.invite_active() and Input.is_action_just_pressed("parler"):
		histoire.conseil()
