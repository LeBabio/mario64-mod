class_name Reperes
extends Control
# F5 : le code de tout ce qu'on voit, comme dans le manuel (docs/manuel.pdf). « VAL-E3 » : Vallée, éclat 3 ; « T-103 » : une texture.
# Un petit rond marque le milieu de l'image : ce qu'il touche est écrit en bas à gauche. Les choses proches portent leur étiquette.
# F6 : la même image rangée dans Images/Le Monde sans Couleurs, avec une ligne dans signalements.txt.

const LETTRES := "ABCDEFGH"
const COULEURS := {"E": Color("ffd86a"), "P": Color("ff9ad0"), "C": Color("fff6e4"), "O": Color("a8e08a"), "A": Color("bfe4ff"), "G": Color("bfe4ff"), "Q": Color("ffc6d8"), "H": Color("ffb870"), "N": Color("ff8a78"), "I": Color("d8ffd0"), "S": Color("8fc8ff"), "M": Color("d3a8ff")}
const NOMS := {"A": "coin oublié, à colorier", "G": "grosse goutte sèche", "Q": "grosse huître"}
static var _codes := {}
static var _faces := {}                    # maillage -> TriangleMesh (pour viser juste)
var monde
var vu := {}                               # ce qu'on regarde : {code, nom, tex, loin}
var dossier := ""                          # (les essais rangent leurs photos ailleurs)
var _t := 0.0
var _voisins: Array = []

static func codes() -> Dictionary:
	if _codes.is_empty(): _codes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/codes.json"))
	return _codes
static func prefixe(n: String) -> String: return codes()["lieux"].get(n, "???")

# la case de la carte du manuel : A à H d'ouest en est, 1 à 8 du nord au sud
static func case_de(n: String, p: Vector3) -> String:
	var c: Array = codes()["cadres"][n]
	var x := floori((p.x - c[0]) / c[2] * 8.0)
	var z := floori((p.z - c[1]) / c[2] * 8.0)
	return LETTRES[x] + str(z + 1) if x >= 0 and x < 8 and z >= 0 and z < 8 else "hors carte"

func _init(w) -> void:
	monde = w
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	visible = Jeu.triche["infos"]
	if not visible or not monde.lieu: return
	_t -= dt
	if _t <= 0.0:
		_t = 0.2
		var o: Camera3D = monde.cam.oeil
		vu = vise(o.global_position, -o.global_basis.z)
		_voisins = voisins(26.0, 14)
	queue_redraw()

# ce que touche un trait tiré depuis l'œil : la chose, et la texture de l'endroit exact
func vise(de: Vector3, dir: Vector3, loin := 400.0) -> Dictionary:
	var r := {}
	var au := de + dir * loin
	for m: MeshInstance3D in monde.lieu.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree(): continue
		var inv := m.global_transform.affine_inverse()
		var a := inv * de
		var b := inv * au
		if not m.get_aabb().grow(0.02).intersects_segment(a, b) and not m.get_aabb().has_point(a): continue
		var n := porteur(m)
		if n == null and not m.has_meta("nappe"): continue
		if n and not _ici(n): continue
		var p: Variant = null
		if m.skin or m.get_parent() is Skeleton3D: p = m.get_aabb().intersects_segment(a, b)
		else:
			var k := m.mesh.get_instance_id()
			if not _faces.has(k): _faces[k] = m.mesh.generate_triangle_mesh()
			if _faces[k] == null: continue
			var q: Dictionary = _faces[k].intersect_segment(a, b)
			if not q.is_empty(): p = q["position"]
		if p == null: continue
		var d := (m.global_transform * (p as Vector3)).distance_to(de)
		if d < 0.3 or d >= r.get("loin", INF): continue
		r = {"loin": d, "code": n.get_meta("code") if n else "", "nom": nom_de(n) if n else "l'eau", "tex": texture_de(m), "ou": m.global_transform * (p as Vector3)}
	return r

func _ici(n: Node) -> bool:                                # (Sépia : la bonne couche ; le Reflet : le bon côté)
	if monde.couches and n.has_meta("couches"): return Array(n.get_meta("couches")).has(float(monde.couches.ici)) or Array(n.get_meta("couches")).has(monde.couches.ici)
	if monde.reflet and n.has_meta("cote"): return (0 if n.get_meta("cote") == "matin" else 1) == monde.reflet.ici
	return true

static func porteur(m: Node) -> Node:                      # de quelle chose numérotée fait-il partie ?
	while m:
		if m.has_meta("code"): return m
		m = m.get_parent()
	return null

static func nom_de(n: Node) -> String:
	var c := codes()
	if n.has_meta("decor"): return c["decors"].get(n.get_meta("decor"), n.get_meta("decor"))
	var g: String = n.get_meta("genre", "")
	var s: Array = c["sortes"].get(g, ["", NOMS.get(str(n.get_meta("code")).get_slice("-", 1).left(1), g)])
	var q: Dictionary = n.get_meta("o", {})
	if g == "eclat": return "éclat « %s »" % q.get("nom", "")
	if g == "pantin": return c["figures"].get("pantin_" + str(q.get("qui", "")), ["", str(q.get("qui", "")).capitalize()])[1]
	if g == "decor" or g == "arbre": return s[1]
	return s[1] + (" vers " + str(q["vers"]) if q.has("vers") and q["vers"] is String else "")

static func texture_de(m: MeshInstance3D) -> String:
	var c: Dictionary = codes()["textures"]
	if m.has_meta("nappe"): return "%s %s" % [c["eau"][0], c["eau"][1]]
	if not m.has_meta("tex"): return ""
	var t: Array = c.get(m.get_meta("tex"), [])
	return "%s %s" % [t[0], t[1]] if t.size() else str(m.get_meta("tex"))

func voisins(rayon: float, nb: int) -> Array:              # les choses numérotées tout près, sans les décors : [[loin, code, nœud]...]
	var r := []
	var p: Vector3 = monde.heros.global_position
	for x in monde.lieu.get_children():
		if not x is Node3D or not x.has_meta("code") or x.has_meta("decor") or x.get_meta("code") == "" or not x.visible: continue
		var d: float = x.global_position.distance_to(p)
		if d < rayon: r.append([d, x.get_meta("code"), x])
	r.sort_custom(func(a, b): return a[0] < b[0])
	return r.slice(0, nb)

func ou_je_suis() -> String:
	var p: Vector3 = monde.heros.global_position
	var cote := ""
	if monde.reflet: cote = "  %s" % ("matin" if monde.reflet.ici == 0 else "soir")
	if monde.couches: cote = "  %s" % ["", "esquisse", "peinture", "blanc"][monde.couches.ici]
	return "%s  case %s%s   (%.1f  %.1f  %.1f)" % [prefixe(monde.region), case_de(monde.nom, p), cote, p.x, p.y, p.z]
func regarde() -> String:
	if vu.is_empty(): return "le ciel"
	return "  ".join([vu["code"], vu["nom"]].filter(func(x): return x != "")) + ("   ·   " + vu["tex"] if vu["tex"] != "" else "") + "   ·   %.0f m" % vu["loin"]

func _mot(p: Vector2, s: String, t: int, c: Color, centre := false) -> void:
	var f := preload("res://assets/polices/grandstander-latin-700-normal.woff2")
	if centre: p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x / 2.0
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, 8, Color("20182c"))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, c)

func _draw() -> void:
	var o: Camera3D = monde.cam.oeil
	for v in _voisins:
		if not is_instance_valid(v[2]) or not v[2].visible: continue
		var q: Vector3 = v[2].global_position + Vector3.UP * 0.9
		if o.is_position_behind(q): continue
		var s: String = v[1].get_slice("-", 1)
		_mot(o.unproject_position(q), s, 19, COULEURS.get(s.left(1), Color.WHITE), true)
	var m := size / 2.0
	draw_arc(m, 7.0, 0.0, TAU, 24, Color("20182c"), 5.0)
	draw_arc(m, 7.0, 0.0, TAU, 24, Color("ffe28a"), 2.0)
	var h: Heros = monde.heros
	var l := [["Tu es : " + ou_je_suis(), Color("ffe28a")], ["Au milieu : " + regarde(), Color("d8ffd0")],
		["%d images/s   %d dessins   vitesse %.1f   %s   F6 : photo" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Vector2(h.velocity.x, h.velocity.z).length(), Heros.E.keys()[h.etat]], Color("c8c0d8")]]
	if not Jeu.entendus.is_empty(): l.insert(2, ["Derniers sons : " + ", ".join(Jeu.entendus.map(func(x): return "%s %s" % [codes()["sons"].get(x, "?"), x])), Color("bfe4ff")])
	for i in l.size(): _mot(Vector2(22, size.y - 36 - (l.size() - 1 - i) * 28), l[i][0], 20 if i < l.size() - 1 else 16, l[i][1])

# F6 : une photo avec les codes, et une ligne dans le carnet des signalements
func signale() -> String:
	var avant: bool = Jeu.triche["infos"]
	Jeu.triche["infos"] = true
	_t = 0.0
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var d := dossier
	if d == "":
		var im := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		d = (im if im != "" else OS.get_user_data_dir()).path_join("Le Monde sans Couleurs")
	if DirAccess.make_dir_recursive_absolute(d) != OK: d = OS.get_user_data_dir().path_join("signalements"); DirAccess.make_dir_recursive_absolute(d)
	var t := Time.get_datetime_dict_from_system()
	var f := "%s_%s_%02d-%02d_%02dh%02dm%02d.png" % [prefixe(monde.region), case_de(monde.nom, monde.heros.global_position).replace(" ", "-"), t["day"], t["month"], t["hour"], t["minute"], t["second"]]
	var ok := get_viewport().get_texture().get_image().save_png(d.path_join(f)) == OK
	var c := d.path_join("signalements.txt")
	var e := FileAccess.open(c, FileAccess.READ_WRITE if FileAccess.file_exists(c) else FileAccess.WRITE)
	if e: e.seek_end(); e.store_line("%s   %s   regardé : %s   photo : %s" % [ou_je_suis(), "", regarde(), f]); e.close()
	Jeu.triche["infos"] = avant
	Jeu.message.emit("Photo rangée : %s" % d.get_base_dir().get_file().path_join(d.get_file()) if ok and e else "La photo n'a pas pu être rangée", 2.4)
	return d.path_join(f) if ok and e else ""
