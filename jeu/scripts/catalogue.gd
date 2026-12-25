extends Node
# Les photos du manuel (outils/manuel.py) : les cartes vues du ciel, et chaque chose toute seule sur du papier.
# godot --resolution 900x900 -- --catalogue <dossier> carte:bourg formes:bourg objets:bourg figures:0/2 matieres
var e                                       # essais.gd : de quoi préparer un lieu et prendre une photo
var monde
var dossier := ""
const PAPIER := Color("fbf3e2")
const ETATS := {"livre": "livre7", "puits": "tout/outremer", "sepia": "sepia/tilleul,horloge,chapitre5", "dernier": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte", "dernier_nuit": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte,dernier",
	"dernier_crayon": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte,dernier,dernier_nuit", "dernier_page": "fin/verre_rouge,verre_vert,verre_bleu,toile_ouverte,dernier,dernier_nuit,dernier_crayon"}
# les plafonds : on coupe tout ce qui est plus haut
const COUPE := {"mine": 9.0, "coulisses": 12.0, "clocher": 20.0, "galerie": 3.4, "maison_boulangerie": 2.3, "maison_cave": 2.3, "maison_pecheur": 2.3, "maison_tailleur": 2.3, "maison_biblio": 2.3, "maison_enfants": 2.3, "maison_envers": 2.3, "maison_ocre": 2.3, "maison_observatoire": 2.6, "maison_fleurs": 2.3, "maison_auberge": 2.3, "maison_facteur": 2.3, "maison_lanternes": 2.3, "maison_serre": 2.3, "maison_musique": 2.3, "maison_freres": 2.3, "maison_timide": 2.3, "maison_cabane": 2.3, "maison_theatre": 3.0, "maison_moulin": 2.6, "maison_vent": 2.3, "maison_atelier": 2.3, "maison_ferme": 2.3, "maison_phare": 2.6, "cuisine": 22.0, "bibliotheque": 38.0, "iles": 180.0, "puits": 26.0}
# les lieux en hauteur : une coupe, vue du sud. [z de la coupe, bas, haut]
const PROFILS := {"clocher": [0.0], "bibliotheque": [2.0], "cuisine": [999.0], "dernier_crayon": [999.0], "iles": [999.0], "reve": [999.0], "puits": [0.0]}

# la photo d'ouverture de chaque lieu : [d'où, vers où]
const VUES := {
	"jardin": [Vector3(20, 12, 44), Vector3(-4, 4, -10)], "bourg": [Vector3(4, 17, 48), Vector3(0, 5, 0)], "clocher": [Vector3(8, 20, 3), Vector3(-6, 15, -3)], "galerie": [Vector3(0, 4.2, 10), Vector3(0, 2.6, -8)],
	"maison_boulangerie": [Vector3(2.6, 2.6, 4.4), Vector3(-1.6, 1.0, -4)], "maison_cave": [Vector3(1.5, 2.4, 4.4), Vector3(-1.2, 1.7, -3)], "maison_pecheur": [Vector3(2.4, 2.6, 4.4), Vector3(-1, 1, -4)],
	"maison_tailleur": [Vector3(-2.4, 2.6, 4.4), Vector3(1, 1.0, -4)], "maison_biblio": [Vector3(2.2, 2.6, 4.4), Vector3(-0.4, 1.4, -4)], "maison_enfants": [Vector3(2.4, 2.6, 4.4), Vector3(-1, 1, -4)], "maison_envers": [Vector3(2.4, 2.2, 4.4), Vector3(-1, 1.6, -4)], "maison_ocre": [Vector3(2.4, 2.6, 4.4), Vector3(-1, 1.3, -4)],
	"maison_observatoire": [Vector3(-0.6, 2.3, 5.6), Vector3(0.4, 2.7, -3)],
	"maison_fleurs": [Vector3(2.0, 2.7, 4.4), Vector3(-0.8, 1.0, -3.4)], "maison_auberge": [Vector3(-1.6, 2.8, 4.4), Vector3(0.8, 0.8, -3)], "maison_facteur": [Vector3(2.0, 2.8, 4.4), Vector3(-0.8, 1.1, -3.4)], "maison_lanternes": [Vector3(1.6, 2.5, 4.4), Vector3(-0.4, 1.9, -3)],
	"maison_serre": [Vector3(-1.0, 2.9, 4.9), Vector3(0.4, 1.6, -3)], "maison_musique": [Vector3(1.6, 2.7, 4.4), Vector3(-0.6, 1.3, -3.4)], "maison_freres": [Vector3(0.0, 3.0, 4.6), Vector3(0.0, 0.9, -3)], "maison_timide": [Vector3(-0.8, 2.3, 3.4), Vector3(0.6, 1.3, -3)],
	"maison_cabane": [Vector3(2.8, 2.7, 4.4), Vector3(-0.8, 1.0, -3)], "maison_theatre": [Vector3(0.0, 3.4, 6.8), Vector3(0, 2.2, -4)], "maison_moulin": [Vector3(-1.8, 3.0, 4.2), Vector3(0.6, 1.7, -2)], "maison_vent": [Vector3(1.2, 2.2, 3.9), Vector3(-0.4, 2.0, -3)],
	"maison_atelier": [Vector3(1.6, 3.0, 5.2), Vector3(-0.8, 1.1, -3.4)], "maison_ferme": [Vector3(1.6, 2.7, 4.4), Vector3(-0.4, 1.0, -3.4)], "maison_phare": [Vector3(0.6, 2.8, 4.2), Vector3(0, 1.7, -3)],
	"vallee": [Vector3(6, 22, 76), Vector3(0, 5, -10)], "reflet": [Vector3(6, 20, 74), Vector3(-2, 6, -10)], "puits": [Vector3(-8.4, 30.0, -4.6), Vector3(1.0, 26, 0)], "grandpays": [Vector3(60, 42, 150), Vector3(50, 6, 20)], "collines": [Vector3(-100, 24, 128), Vector3(-110, 14, 40)],
	"mine": [Vector3(-30, 15, 30), Vector3(14, -2, -12)], "fete": [Vector3(8, 20, 70), Vector3(0, 9, -10)], "coulisses": [Vector3(4, 13, 42), Vector3(-2, 5, -10)], "reve": [Vector3(6, 24, 74), Vector3(0, 14, -20)],
	"livre": [Vector3(-17, 14, 34), Vector3(4, 3, -4)], "sepia": [Vector3(10, 26, 78), Vector3(0, 12, -10)], "iles": [Vector3(-26, 34, 40), Vector3(-2, 22, -2)], "cuisine": [Vector3(5, 11, 13), Vector3(-3, 8.5, -14)],
	"bibliotheque": [Vector3(6, 13, 11), Vector3(-6, 9, -12)], "dernier": [Vector3(10, 16, 66), Vector3(-2, 6, 0)], "dernier_nuit": [Vector3(4, 13, 52), Vector3(-2, 3, -6)], "dernier_crayon": [Vector3(40, 40, 60), Vector3(0, 24, 0)],
	"dernier_page": [Vector3(0, 9, 34), Vector3(0, 4, -10)], "nuit": [Vector3(-20, 14, 30), Vector3(4, 22, -50)]}
# un exemple de chaque matière calculée : lieu, état, d'où, vers où
const MATIERES := {
	"eau": ["bourg", "tout", Vector3(-18, 5, 34), Vector3(-28, 0, 26)], "papier": ["bourg", "jaune", Vector3(-18, 5, 34), Vector3(-28, 0, 26)], "herbe": ["jardin", "tout", Vector3(6, 1.6, 22), Vector3(-2, 0.2, 14)],
	"ciel": ["jardin", "tout", Vector3(0, 12, 20), Vector3(0, 22, -20)], "miroir": ["reflet", "tout", Vector3(4, 5, 50), Vector3(-2, 0, 10)], "vitrail": ["dernier", "", Vector3(3.5, 3.0, 51), Vector3(0, 0.4, 44)],
	"encre_mer": ["livre", "livre7", Vector3(0, 16, 60), Vector3(24, -4, 20)], "voile": ["coulisses", "tout", Vector3(5, 5, 8), Vector3(0, 3.0, -3.6)], "ombre": ["coulisses", "tout+e", Vector3(29.5, 16.5, -9.5), Vector3(25.8, 13.0, -14.6)],
	"filet": ["collines", "tout+e", Vector3(0, 0, 0), Vector3(0, 0, 0)], "mots": ["coulisses", "tout+e", Vector3(3.6, 2.0, 37.2), Vector3(3.8, 1.6, 41.2)], "seche": ["jardin", "tout", Vector3(-5.5, 2.4, 35.5), Vector3(-9, 1.0, 31)],
	"blanc": ["bourg", "gris", Vector3(4, 17, 48), Vector3(0, 5, 0)], "verre": ["bourg", "tout", Vector3(3, 3.4, 20), Vector3(8, 2.6, 19)]}

func _vue(n: String) -> void:                          # « bourg » ou « bourg/x,y,z/x,y,z » pour chercher une place
	var q := n.split("/"); n = q[0].get_slice("!", 0)       # (« bourg!tout+3/… » : dans un autre état)
	await e.lieu(n, q[0].get_slice("!", 1).replace("=", "/") if "!" in q[0] else ETATS.get(n, "tout"))      # (« bourg!tout=porte_nord,roi/… » : avec ces étapes)
	monde.ui.visible = false; monde.heros.visible = false; monde.plume.visible = false
	var v: Array = VUES[n]
	if q.size() == 3: v = [_v(Array(q[1].split_floats(","))), _v(Array(q[2].split_floats(",")))]
	if OS.has_environment("VUE_NUE"):                 # (le décor tout seul : les modèles des dessins, outils/croquis.py)
		for x in monde.lieu.find_children("*", "Node3D", true, false):
			if (x.get("code") is String and RegEx.create_from_string("^[A-Z]+-[GECSN]").search(x.code)) or x.is_in_group("gouttes") or x.is_in_group("perles") or x.is_in_group("eclats") or x.is_in_group("croquis") or x.is_in_group("seches"): x.visible = false
	e._oeil(v[0], v[1])
	await e.images(30)
	await e._photo("%s/vue_%s.png" % [dossier, n])

func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _matiere(n: String) -> void:
	var m: Array = MATIERES[n]
	await e.lieu(m[0], ETATS[m[0]] if m[1] == "" else m[1])
	monde.ui.visible = false; monde.heros.visible = false; monde.plume.visible = false
	if n in ["mots", "ombre"]: monde.heros.couleur = "violet"
	var a: Vector3 = m[2]; var b: Vector3 = m[3]
	if n == "filet":
		for o in monde.infos["objets"]: if o["genre"] == "fontaine_verte": b = _v(o["pos"]) + Vector3(0, 1.4, 0); a = b + Vector3(4.5, 3, 7)
	e._oeil(a, b)
	await e.images(40)
	await e._photo("%s/t_%s.png" % [dossier, n])

# une chose à sa place, dans le lieu : pour ce qui ne se voit pas tout seul (un courant d'air, une ombre...). « vallee/courant,geyser », « livre/=plateau » pour un décor
const SITU := {"duel": 16.0, "encre": 30.0, "ronds_eau": 34.0, "constellation": 40.0, "cauchemar": 16.0, "courant": 16.0, "geyser": 12.0, "pages": 30.0, "nenuphars": 14.0, "guirlande": 14.0, "monte": 14.0, "souffle": 14.0, "passage": 14.0, "store": 7.0, "mot": 4.5, "fontaine_verte": 15.0, "defi": 9.0,
	"poursuite": 9.0, "cintre": 10.0, "projecteur": 9.0, "gardelivres": 9.0, "cerfvolant": 9.0, "draps": 9.0, "moineaux": 4.0, "croquis": 3.4, "curieux": 5.0, "ombre": 7.0, "=guirlande": 14.0, "=rails": 12.0, "=velours": 14.0, "=suspendu": 9.0, "=cerf": 7.0, "=clocher7": 8.0, "papier": 11.0, "papillons": 2.6, "courant_eau": 12.0, "bonde": 12.0, "niveau_eau": 30.0, "outremer": 26.0, "dechiree": 5.0}
func _situ(q_: String) -> void:                         # « mine/papier!bleu » : à un autre moment de la partie
	var q := q_.get_slice("!", 0)
	var n := q.get_slice("/", 0)
	await e.lieu(n, q_.get_slice("!", 1) if "!" in q_ else ETATS.get(n, "tout+e"))
	monde.ui.visible = false; monde.heros.visible = false; monde.plume.visible = false
	for g in q.get_slice("/", 1).split(","):
		if g == "mot": monde.heros.couleur = "violet"
		var p := Vector3.INF
		var cap := 0.0
		for o in monde.infos["objets"]: if o["genre"] == g and p == Vector3.INF: p = _v(o["pos"]); cap = deg_to_rad(o.get("angle", 0))
		for x in monde.lieu.get_children():
			if x.has_meta("decor") and "=" + x.get_meta("decor") == g and p == Vector3.INF: p = _boite(x).get_center() - Vector3.UP * 0.8
		if p == Vector3.INF: print("rien à voir : ", g); continue
		p += Vector3.UP * 0.8
		var d: float = SITU.get(g, 6.0)
		var mieux := -9.0
		var de := p + Vector3(0, d * 0.4, d)
		for h in [0.35, 0.7]:
			for i in 16:                               # d'où la voit-on le mieux ? plutôt de face
				var a := cap + TAU * i / 16.0 + 0.35
				var dir := Vector3(sin(a) * cos(h), sin(h), cos(a) * cos(h))
				var r: Dictionary = monde.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + dir * 0.9, p + dir * d, 1))
				var libre: float = 1.0 if r.is_empty() else p.distance_to(r["position"]) / d
				if libre + 0.22 * cos(a - cap) - h * 0.1 > mieux: mieux = libre + 0.22 * cos(a - cap) - h * 0.1; de = p + dir * d * libre * 0.94
		e._oeil(de, p)
		await e.images(40)
		await e._photo("%s/%s.png" % [dossier, "o_" + g if g[0] != "=" else "d_%s_%s" % [n, g.substr(1)]])

func _donnees() -> void:                               # ce que le jeu sait et que le manuel recopie
	var coins := {}
	for n in Oublis.COINS: coins[n] = Oublis.COINS[n].map(func(c): return [c[0].x, c[0].y, c[0].z, c[2]])
	var seches := {}
	for n in Oublis.SECHES: seches[n] = Oublis.SECHES[n].map(func(c): return [c[0].x, c[0].y, c[0].z, c[1], c[2], c[3]])
	var huitres := {}
	for n in Oublis.HUITRES: huitres[n] = [[Oublis.HUITRES[n].x, Oublis.HUITRES[n].y, Oublis.HUITRES[n].z]]
	FileAccess.open(dossier + "/donnees.json", FileAccess.WRITE).store_string(JSON.stringify({"fiches": Habitants.FICHES, "quetes": Habitants.QUETES, "lettres": Habitants.LETTRES, "noms": Histoire.NOMS, "coins": coins, "seches": seches, "huitres": huitres,
		"pinceaux": Pinceaux.TOUS, "dons": ObjetsK.DONS, "croquis": ObjetsB.CROQUIS, "gestes": Menus.GESTES, "commandes": Menus.COMMANDES, "moments": Menus.MOMENTS, "etal": monde.ui.ETAL, "rayons": monde.ui.RAYONS, "titres": Menus.LIEUX, "total": Histoire.TOTAL,
		"recits": Recits.TOUS, "portrait": GrandPortrait.ETAPES, "chantiers": Chantiers.TOUS, "niveaux": Jeu.NIVEAUX}, " "))

func fait(args: Array) -> void:
	dossier = args[0]
	for a in args.slice(1):
		var x: PackedStringArray = (a as String).split(":")
		match x[0]:
			"carte": await _carte(x[1])
			"formes": await _formes(x[1])
			"objets": await _objets(x[1])
			"figures": await _figures(x[1])
			"vue": await _vue(x[1])
			"matiere": await _matiere(x[1])
			"donnees": _donnees()
			"situ": await _situ(x[1])
			"icone": await _icone()
			"page": await _page(x[1])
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
		FileAccess.open("%s/profil_%s.json" % [dossier, n], FileAccess.WRITE).store_string("[%.2f, %.2f, %.2f]" % [m.x - l / 2.0, y + l / 2.0, l])      # ouest, haut, côté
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

func _figures(q: String) -> void:                      # « 0/3 » : un tiers des figures ; « conque,huitre » : celles-là
	await _prepare("jardin")
	var noms: Array = Reperes.codes()["figures"].keys() if "/" in q else Array(q.split(","))
	for i in noms.size():
		if "/" in q and i % int(q.get_slice("/", 1)) != int(q.get_slice("/", 0)): continue
		var c := Corps.new(noms[i], true)
		monde.lieu.add_child(c)
		c.global_position = Vector3(0, 60, 0)
		c.rotation.y = 0.0
		c.vit(0.01)
		if noms[i] in ["huitre", "benitier"]: c.os["haut"].rotation.x = -0.62                       # (ouverts, pour la photo)
		for b in [["brasG", 0.9], ["brasD", -0.9]]: if c.os.has(b[0]): c.os[b[0]].rotation.z = b[1] * 0.35
		await e.images(4)
		await _seule([c], "%s/f_%s.png" % [dossier, noms[i]], 0.45, 0.16)
		c.queue_free()

func _icone() -> void:                                 # Ocre tout seul, sur du vide : la tête de l'icône du jeu (outils/icone.py)
	await _prepare("bourg")
	var c := Cabine.new(monde, Vector2i(1024, 1024))
	monde.ui.add_child(c)
	c.size = Vector2(1024, 1024)
	c._vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	c.ocre.cap = 0.42
	c.montre({})
	for x in c.ocre.get_children():
		if x is MeshInstance3D: x.visible = false          # (sans son estrade)
		if x is Camera3D:
			x.fov = 21.0
			x.position = Vector3(0.0, 1.42, 4.3)
			x.basis = Basis.looking_at(Vector3(0.0, 1.20, 0) - x.position)
	await e.images(50)
	var im: Image = c._vue.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.save_png("%s/icone_ocre.png" % dossier)
	c.queue_free()

# les images du début (outils/pages.py en fait des dessins) : « toile », « bourg », « apprenti », « blanche ». Le dossier contient grande.png, la peinture de la grande toile
func _page(n: String) -> void:
	await e.lieu("bourg" if n == "bourg" else "jardin", "tout" if n == "bourg" else "veille")
	monde.ui.visible = false; monde.plume.visible = false
	for x in monde.lieu.find_children("*", "Node3D", true, false):
		if (x.get("code") is String and RegEx.create_from_string("^[A-Z]+-[GECSN]").search(x.code)) or x.is_in_group("gouttes") or x.is_in_group("perles") or x.is_in_group("eclats") or x.is_in_group("croquis") or x.is_in_group("seches"): x.visible = false
	var g: Node3D = monde.trouve("garance")
	var h: Heros = monde.heros
	h.visible = false
	match n:
		"toile":                                        # une toile grande comme une maison, et elle, toute petite, devant
			var c := Formes.noeud(monde.lieu, Vector3(-1.0, 11.0, -4.0))
			c.rotation = Vector3(-0.05, 0.16, 0)
			for x in monde.lieu.get_children():
				if x.has_meta("decor") and x.global_position.length() > 9.0 and x.get_meta("decor") != "terrain" and not (x.get_meta("decor") as String).begins_with("terrain"): x.visible = false
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_texture = ImageTexture.create_from_image(Image.load_from_file("%s/../grande.png" % dossier))
			var q := QuadMesh.new(); q.size = Vector2(28, 19)
			Formes.pose(c, q, m, Vector3(0, 0, 0.08))
			var bois := Formes.matiere(Color("a8703c"))
			for s in [-1, 1]:
				Formes.pose(c, Formes.boite(Vector3(0.7, 20.4, 0.7)), bois, Vector3(s * 14.3, 0, 0)); Formes.pose(c, Formes.boite(Vector3(29.2, 0.7, 0.7)), bois, Vector3(0, s * 9.8, 0))
				Formes.pose(c, Formes.boite(Vector3(0.6, 26.0, 0.6)), bois, Vector3(s * 9, -1, -2.4), Vector3.ONE, Vector3(-0.14, 0, s * 0.10))
			g.global_position = Vector3(-4.2, 0.35, 3.4); g.tourne = PI + 0.25
			g.scale = Vector3.ONE * 1.5
			for q2 in [[-6.4, 3.6, "e2553d"], [-6.9, 4.4, "2f86e0"], [-6.2, 4.9, "ffcf33"]]:      # ses pots
				var p := Corps.new("etal_pot", true)
				monde.lieu.add_child(p); p.global_position = Vector3(q2[0], 0.75, q2[1]); p.scale = Vector3.ONE * 1.1
			e._oeil(Vector3(-9.0, 1.9, 20.0), Vector3(-0.8, 8.4, -4.0))
		"bourg": e._oeil(Vector3(8.6, 5.6, 14.6), Vector3(-1.6, 4.0, -6.0))
		"apprenti", "blanche":
			h.visible = true
			h.placer(Vector3(-3.5, 0.35, -23.0), -1.0); h.controle = false; h.modele.tenue = 90.0
			g.global_position = Vector3(-5.3, 0.35, -23.2); g.tourne = 1.25
			g.corps.parle = 9.0
			if n == "blanche":                               # la nuit où... (la page du Rêve)
				h.visible = false; g.corps.parle = 0.0; g.tourne = PI - 0.35; monde.heure("nuit")
			e._oeil(Vector3(-3.1, 1.45, -18.4), Vector3(-4.75, 1.62, -25.5))
	await e.images(50)
	await e._photo("%s/page_%s.png" % [dossier, n])
	if n == "apprenti":                                   # et lui tout seul : il gardera ses couleurs
		monde.lieu.visible = false
		monde.env.background_mode = Environment.BG_COLOR; monde.env.background_color = Color(0, 1, 0)
		await e.images(3)
		await e._photo("%s/page_ocre.png" % dossier)
	if n == "blanche":
		for x in monde.lieu.get_children(): if x is Node3D and x != g: x.visible = false
		monde.env.background_mode = Environment.BG_COLOR; monde.env.background_color = Color(0, 1, 0)
		await e.images(3)
		await e._photo("%s/page_seule.png" % dossier)
