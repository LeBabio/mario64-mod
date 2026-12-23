extends Node
# Les photos du manuel (outils/manuel.py) : les cartes vues du ciel, et chaque chose toute seule sur du papier.
# godot --resolution 900x900 -- --catalogue <dossier> carte:bourg formes:bourg objets:bourg figures:0/2 matieres
var e                                       # essais.gd : de quoi préparer un lieu et prendre une photo
var monde
var dossier := ""
const PAPIER := Color("fbf3e2")
const ETATS := {"livre": "livre7", "sepia": "sepia/tilleul,horloge,chapitre5", "dernier": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte", "dernier_nuit": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte,dernier",
	"dernier_crayon": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte,dernier,dernier_nuit", "dernier_page": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte,dernier,dernier_nuit,dernier_crayon"}
# les plafonds : on coupe tout ce qui est plus haut
const COUPE := {"mine": 9.0, "coulisses": 12.0, "clocher": 20.0, "galerie": 3.4, "maison_boulangerie": 2.3, "maison_cave": 2.3, "maison_pecheur": 2.3, "maison_tailleur": 2.3, "maison_biblio": 2.3, "maison_enfants": 2.3, "maison_envers": 2.3, "cuisine": 22.0, "bibliotheque": 38.0, "iles": 180.0}
# les lieux en hauteur : une coupe, vue du sud. [z de la coupe, bas, haut]
const PROFILS := {"clocher": [0.0], "bibliotheque": [2.0], "cuisine": [999.0], "dernier_crayon": [999.0], "iles": [999.0], "reve": [999.0]}

func fait(args: Array) -> void:
	dossier = args[0]
	for a in args.slice(1):
		var x: PackedStringArray = (a as String).split(":")
		match x[0]:
			"carte": await _carte(x[1])
			"formes": await _formes(x[1])
			"objets": await _objets(x[1])
			"figures": await _figures(x[1])
	print("catalogue fini")

func _prepare(n: String) -> void:
	await e.lieu(n, ETATS.get(n, "tout"))
	monde.ui.visible = false
	monde.heros.visible = false
	monde.plume.visible = false
	monde.env.fog_enabled = false
	monde.env.glow_enabled = false
	get_viewport().mesh_lod_threshold = 0.0
	_de_loin(monde.lieu)
	if COUPE.has(n): monde.env.background_mode = Environment.BG_COLOR; monde.env.background_color = PAPIER
	else: monde.env.background_mode = Environment.BG_SKY
	if n in ["mine", "coulisses", "dernier_nuit"]:         # (des lieux sombres : on allume pour la photo)
		monde.env.ambient_light_color = Color.WHITE
		monde.env.ambient_light_energy = 1.5 if n == "dernier_nuit" else 0.9

func _de_loin(x: Node) -> void:                        # l'œil est à deux cents mètres : rien ne doit disparaître avec la distance
	for m in x.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 0.0

func _camera(t: Transform3D, taille: float, pres := 0.1) -> void:
	monde.cam.fixe = t
	var o: Camera3D = monde.cam.oeil
	o.projection = Camera3D.PROJECTION_ORTHOGONAL
	o.size = taille; o.near = pres; o.far = 900.0

func _carte(n: String) -> void:
	await _prepare(n)
	for g in ["gouttes", "eclats", "perles_ici", "ennemis"]: for x in get_tree().get_nodes_in_group(g): x.visible = false
	var c: Array = Reperes.codes()["cadres"][n]
	var m := Vector3(c[0] + c[2] / 2.0, 200.0, c[1] + c[2] / 2.0)
	var cotes := 2 if monde.reflet else 1
	var couches := [1, 2, 3] if monde.couches else [0]
	for k in cotes:
		for q in couches:
			if monde.reflet: monde.reflet.met(k)
			if q > 0: monde.couches.met(q)
			_camera(Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), m), c[2], 200.0 - COUPE.get(n, 199.0))
			await e.images(12)
			await e._photo("%s/carte_%s%s.png" % [dossier, n, ("_%d" % k if cotes > 1 else "") + ("_%d" % q if q > 0 else "")])
	if PROFILS.has(n):
		var b := AABB()
		for x in monde.lieu.find_children("*", "MeshInstance3D", true, false):
			if x.has_meta("tex") and x.is_visible_in_tree():
				var bb: AABB = x.global_transform * x.get_aabb()
				b = bb if b.size == Vector3.ZERO else b.merge(bb)
		var l := maxf(b.size.y * 1.04, c[2])
		var y := b.position.y + b.size.y / 2.0
		_camera(Transform3D(Basis.IDENTITY, Vector3(m.x, y, 400.0)), l, 400.0 - PROFILS[n][0] if PROFILS[n][0] < 900.0 else 0.1)
		monde.env.background_mode = Environment.BG_COLOR; monde.env.background_color = PAPIER
		await e.images(8)
		await e._photo("%s/profil_%s.png" % [dossier, n])
		print("PROFIL %s %.2f %.2f %.2f" % [n, m.x - l / 2.0, y + l / 2.0, l])      # ouest, haut, côté
		monde.env.background_mode = Environment.BG_SKY

# une chose toute seule, bien cadrée, de trois quarts
func _boite(x: Node3D) -> AABB:
	var b := AABB()
	for m in [x] + x.find_children("*", "GeometryInstance3D", true, false):
		if not (m is MeshInstance3D or m is MultiMeshInstance3D or m is Sprite3D) or not m.visible: continue
		var bb: AABB = m.global_transform * m.get_aabb()
		if bb.size.length() < 0.01 or bb.size.length() > 700.0: continue
		b = bb if b.size == Vector3.ZERO else b.merge(bb)
	return b

func _seule(vus: Array, chemin: String, cap := 0.6, haut := 0.42) -> bool:
	for y in monde.lieu.get_children(): if y is Node3D: y.visible = y in vus
	var b := AABB()
	for x in vus:
		var bb := _boite(x)
		if bb.size != Vector3.ZERO: b = bb if b.size == Vector3.ZERO else b.merge(bb)
	if b.size == Vector3.ZERO: return false
	var dir := Vector3(sin(cap) * cos(haut), sin(haut), cos(cap) * cos(haut))
	var base := Basis.looking_at(-dir)
	var l := 0.0                                       # la plus grande étendue, à l'écran
	for i in 8:
		var q: Vector3 = base.inverse() * (b.get_endpoint(i) - b.get_center())
		l = maxf(l, maxf(absf(q.x), absf(q.y)) * 2.0)
	_camera(Transform3D(base, b.get_center() + dir * 300.0), l * 1.10)
	monde.env.background_mode = Environment.BG_COLOR
	monde.env.background_color = PAPIER
	await e.images(3)
	await e._photo(chemin)
	return true

func _formes(n: String) -> void:                       # un exemplaire de chaque sorte de décor sculpté (le premier)
	await _prepare(n)
	var faits := {}
	var l: Array = monde.lieu.get_children().filter(func(x): return x.has_meta("decor"))
	for x in l:
		var d: String = x.get_meta("decor")
		if faits.has(d) or d == "terrain" and n != "jardin": continue
		faits[d] = 1
		if monde.couches and x.has_meta("couches"): monde.couches.met(int(x.get_meta("couches")[-1]))
		if monde.reflet and x.has_meta("cote"): monde.reflet.met(0 if x.get_meta("cote") == "matin" else 1)
		await _seule([x], "%s/d_%s_%s.png" % [dossier, n, d])

func _objets(n: String) -> void:                       # chaque sorte d'objet, posée comme dans le lieu ; « bourg/pantin,porte » : celles-là seulement
	var veut := n.get_slice("/", 1).split(",") if "/" in n else PackedStringArray()
	n = n.get_slice("/", 0)
	await _prepare(n)
	var faits := {}
	for o in monde.infos["objets"]:
		var g: String = o["genre"]
		if faits.has(g) or veut.size() and not veut.has(g): continue
		var p := {}
		for k in o: if k not in ["si", "sauf", "condition"]: p[k] = o[k]
		var x: Node3D = Objets.creer(p, monde)
		if x == null: continue
		faits[g] = 1
		x.position = Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
		x.rotation.y = deg_to_rad(o.get("angle", 0))
		monde.lieu.add_child(x)
		await e.images(6)
		if is_instance_valid(x): _de_loin(x)
		if is_instance_valid(x):
			if not await _seule([x], "%s/o_%s.png" % [dossier, g], deg_to_rad(o.get("angle", 0)) + 0.5, 0.35): print("rien à voir : ", g)
			x.queue_free()

func _figures(q: String) -> void:                      # « 0/3 » : un tiers des figures
	await _prepare("jardin")
	var noms: Array = Reperes.codes()["figures"].keys()
	for i in noms.size():
		if i % int(q.get_slice("/", 1)) != int(q.get_slice("/", 0)): continue
		var c := Corps.new(noms[i], true)
		monde.lieu.add_child(c)
		c.global_position = Vector3(0, 60, 0)
		c.rotation.y = 0.0
		c.vit(0.01)
		for b in [["brasG", 0.9], ["brasD", -0.9]]: if c.os.has(b[0]): c.os[b[0]].rotation.z = b[1] * 0.35
		await e.images(4)
		await _seule([c], "%s/f_%s.png" % [dossier, noms[i]], 0.45, 0.16)
		c.queue_free()
