class_name Ombres
extends Node3D
# Le violet sur n'importe quoi : on peint l'ombre au pied d'une chose, du côté où l'on veut, et elle s'y couche.
# On passe à travers ; et avec le violet en main, on marche dessus, même au-dessus du vide : une chose haute fait un pont.
# Du jaune la relève. Ce qui est couché le reste, même quand on quitte le jeu (Jeu.partie["ombres"]).
# Restent debout : le sol, les falaises, ce qu'on ne peut pas contourner, et ce qui porte autre chose (une porte, un éclat, une perle...).

const PORTEE := 1.35                     # jusqu'où on peint, autour du pied
const LARGE := 4.6                       # plus large que ça, ce n'est plus une chose, c'est un endroit
const LONG := 16.0                       # la plus longue des ombres
const PLUME_DIT := "Avec le violet, regarde le pied des choses : c'est là que leur ombre est accrochée. Peins-la !"
const COUCHEE := "Couchée dans son ombre ! On passe à travers, et avec le violet en main, on marche dessus. Du jaune la relève."
const DEBOUT := ["terrasse", "quai", "arcade", "estrade", "pilier", "scene", "passerelle", "ponton"]      # des sols, des portes, ce qui tient un plafond
# ce qui ne gêne pas : posé près d'une chose, ça ne l'empêche pas de se coucher
const LEGERS := ["goutte", "arbre", "decor", "tache", "gomme", "taillecrayon", "punaise", "buvard", "sepiole", "oursin", "colle", "faufil", "agrafeuse", "adhesif", "cameleon", "semis", "moineaux", "papillons", "courant", "nenuphars", "pantin", "caisse", "enfant", "silhouette"]
# ce qu'ils disent, à plat par terre
const RALE := {
	"mimosa": ["Petit, je suis à plat. Et mes brioches aussi. Ce n'est pas ce que j'appelle une pâte feuilletée."],
	"safran": ["Trente ans que je me tiens droit devant cette porte. Et voilà."],
	"indigo": ["Vu d'ici, tu es très grand. Et très mal élevé."],
	"pistache": ["Je vois les fleurs par-dessous. C'est intéressant. Relève-moi quand même."],
	"carmin": ["Je te préviens : quand je me relève, je suis de mauvaise humeur."],
	"lilas": ["Un tailleur, ça se plie. Ça ne s'étale pas."],
	"miel": ["Encore ! Encore ! Oh... Et maintenant, on me relève ?"],
	"basile": ["Une lettre, ça passe sous une porte. Un facteur, je découvre."],
	"ambre": ["Moi, l'allumeuse de lanternes, couchée dans une ombre. Très drôle."],
	"azur": ["Homme à la mer ! Enfin, pantin au sol."],
	"olive": ["Fais attention où tu marches. C'est mon nez."],
	"cerise": ["Au moins, d'ici, je vois si les tiges sont coupées droit."],
	"prune": ["Même mon accordéon est à plat. Écoute. Non, justement."],
	"cobalt": ["Tiens. D'ici, on voit encore mieux le ciel."],
	"grenat": ["L'oreille par terre, on entend encore mieux les rails. Ce n'est pas une raison."],
	"vermeil": ["Mesdames et messieurs, l'homme le plus plat du monde ! Bon. Relève-moi."],
	"sienne": ["Une carte se pose à plat. Une cartographe, non."]}
const RALE_TOUS := ["Je suis tout plat ! Un peu de jaune, s'il te plaît !", "On ne marche pas sur les gens. Même quand ils sont des ombres.", "Je te parle d'en bas. Penche-toi, au moins."]

class Chose:
	var id := ""
	var vue: Node3D                      # ce qu'on voit
	var corps: CollisionObject3D         # ce qu'on touche
	var gens := ""                       # un habitant : son nom
	var ou := Vector3.ZERO               # à peu près, tant qu'on n'a pas regardé
	var vu := 0                          # 0 : pas encore regardée ; 1 : elle se couche ; -1 : elle reste debout
	var pied := Vector3.ZERO
	var r := -1.0                        # le rayon du pied
	var h := 1.0
	var pts := PackedVector3Array()
	var bu := 0.0                        # le violet déjà peint à son pied (en mètres)
	var sens := Vector3.ZERO
	var leve := 0.0
	var couche := false
	var dir := Vector3.FORWARD
	var lat := Vector3.RIGHT
	var k := 1.0                         # l'ombre est plus courte que la chose, si un mur la gêne
	var long := 1.0
	var t0: Transform3D
	var habits := []                     # [maillage, sa matière, son ombre portée]
	var eteint := []
	var calque := 1
	var planche: StaticBody3D
	var goutte: Node3D
	var sieges := []
	var cache := []                      # ce qui était dessous
	func besoin() -> float: return clampf(1.0 + 1.5 * r + 0.16 * h, 1.4, 8.0)

var monde
var choses := []
var actif := false
var mat := ShaderMaterial.new()
var _rond: MeshInstance3D
var _pres: Chose
var _force := 0.0
var _file := []                          # ceux qui attendent qu'Ocre s'écarte pour redevenir solides
var _tic := 0
var _caches := []                        # celles qui cachent quelque chose : une lueur, à leur pied

func _init(w) -> void: monde = w
func _ready() -> void:
	mat.shader = preload("res://shaders/couche.gdshader")
	_rond = MeshInstance3D.new()
	_rond.mesh = PlaneMesh.new()
	_rond.material_override = ShaderMaterial.new()
	_rond.material_override.shader = preload("res://shaders/pied.gdshader")
	_rond.material_override.render_priority = 100
	_rond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rond.visible = false
	add_child(_rond)

# ------------------------------------------------------------- ce qu'il y a dans ce lieu
func recenser() -> void:
	actif = true
	if monde.infos.get("interieur", false) or monde.couches or monde.reflet or monde.infos.has("maillages") and not monde.infos.has("batis"): return
	for q in monde.debouts:                                   # [la fiche, ce qu'on voit, ce qu'on touche]
		var d: Dictionary = q[0]
		if not is_instance_valid(q[1]) or not is_instance_valid(q[2]) or d["nom"].rstrip("0123456789") in DEBOUT: continue
		var c := Chose.new()
		c.id = d["code"] if d.get("code", "") != "" else "%s@%d,%d" % [d["nom"], roundi(d["pos"][0] * 2.0), roundi(d["pos"][2] * 2.0)]
		c.vue = q[1]; c.corps = q[2]; c.ou = Vector3(d["pos"][0], d["pos"][1], d["pos"][2])
		choses.append(c)
	for x in monde.lieu.get_children(): ajoute(x)
	for x in monde.lieu.get_children():                       # ce qui est caché dessous : on regarde tout de suite sa cachette
		if not x.has_meta("o") or not x.get_meta("o").get("dessous", false): continue
		var qui: Chose = null
		for c in choses: if c.gens == "" and (qui == null or c.ou.distance_to(x.global_position) < qui.ou.distance_to(x.global_position)): qui = c
		if qui and qui.ou.distance_to(x.global_position) < 3.0 and qui.vu == 0: regarde(qui)
		if qui and qui.cache.has(x): _caches.append(qui)
	var su: Dictionary = Jeu.partie["ombres"].get(monde.nom, {})
	if su.is_empty(): return
	for c in choses:
		if su.has(c.id):
			if c.vu == 0: regarde(c)
			if c.vu == 1: coucher(c, Vector3(su[c.id][0], 0, su[c.id][1]), true)

func ajoute(x: Node) -> void:                                 # un arbre, un rocher, une caisse, quelqu'un
	var c := Chose.new()
	if x is Objets.Decor:
		c.id = "%s@%d,%d" % [x.o["nom"], roundi(x.position.x * 2.0), roundi(x.position.z * 2.0)]
		c.vue = x.corps
		if x.o.has("solide"): c.r = float(x.o["solide"]) * float(x.o.get("taille", 1.0)) + 0.1
	elif x is Objets.Caisse: c.id = "caisse@%d,%d" % [roundi(x.position.x * 2.0), roundi(x.position.z * 2.0)]; c.vue = x.get_child(1); c.r = 0.75
	elif x is Objets.Pantin and x.corps:
		if x.fiche.has("cherche") or x.qui in ["garance", "petite"]: return
		c.id = "gens:" + x.qui; c.gens = x.qui; c.vue = x.corps; c.r = 0.45
	else: return
	c.corps = x; c.ou = x.global_position
	choses.append(c)

# les points d'une chose : ceux de sa collision, ou les coins de ce qu'on voit
func _points(c: Chose) -> PackedVector3Array:
	var l := PackedVector3Array()
	if c.corps is StaticBody3D and not (c.corps is Objets.Decor or c.corps is Objets.Caisse):
		for s in c.corps.get_children():
			if s is CollisionShape3D and s.shape is ConcavePolygonShape3D:
				var f: PackedVector3Array = s.shape.get_faces()
				var pas := maxi(1, f.size() / 1500)
				for i in range(0, f.size(), pas): l.append(s.global_transform * f[i])
	if l.is_empty():
		for m in _maillages(c.vue):
			var b: AABB = m.get_aabb()
			for i in 8: l.append(m.global_transform * b.get_endpoint(i))
	return l
static func _maillages(n: Node) -> Array:
	var l := n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D: l.append(n)
	return l.filter(func(m): return m.mesh != null)

func _sous(p: Vector3, haut: float, bas: float, sauf: Array) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, haut, p.z), Vector3(p.x, bas, p.z), 1)
	q.exclude = sauf
	return get_world_3d().direct_space_state.intersect_ray(q)

# est-ce qu'elle se couche ? il faut du sol tout autour, et qu'elle ne porte rien
func regarde(c: Chose) -> void:
	c.vu = -1
	if not is_instance_valid(c.corps) or not is_instance_valid(c.vue): return
	c.pts = _points(c)
	if c.pts.is_empty(): return
	var b := AABB(c.pts[0], Vector3.ZERO)
	for p in c.pts: b = b.expand(p)
	if c.gens != "":
		c.pied = c.corps.global_position; c.h = b.end.y - c.pied.y; c.vu = 1
		return
	var m := b.get_center() if c.r < 0.0 else c.corps.global_position
	var large := maxf(b.size.x, b.size.z) / 2.0
	if large > LARGE * 1.6: return
	var sauf := [c.corps.get_rid()]
	var tour := (c.r if c.r > 0.0 else minf(large, LARGE)) + 0.7
	var ys := []
	for i in 8:
		var a := TAU * i / 8.0
		var s := _sous(m + Vector3(sin(a), 0, cos(a)) * tour, minf(b.end.y + 0.3, m.y + b.size.y / 2.0 + 2.0), b.position.y - 2.0, sauf)
		if not s.is_empty() and s.normal.y > 0.6: ys.append(s.position.y)
	if ys.size() < 6: return
	ys.sort()
	var y0: float = ys[ys.size() / 2]
	if ys.filter(func(y): return absf(y - y0) < 1.3).size() < 6: return
	if absf(y0 - b.position.y) > 2.5 and b.position.y > y0: return                # (elle pend : une stalactite, un lustre)
	if b.position.y > y0 + 0.5: return
	c.pied = Vector3(m.x, y0, m.z)
	if c.r < 0.0:                                             # le pied : ce qui touche presque le sol
		var bas := AABB(); var un := false
		for p in c.pts:
			if p.y < y0 + 0.9:
				bas = bas.expand(p) if un else AABB(p, Vector3.ZERO); un = true
		if un: c.pied = Vector3(bas.get_center().x, y0, bas.get_center().z); c.r = maxf(0.25, maxf(bas.size.x, bas.size.z) / 2.0)
		else: c.r = large
	c.h = b.end.y - y0
	if c.r > LARGE or c.h < 0.45: return
	# ce qu'elle porte, ce qui y est accroché
	var boite := AABB(b.position - Vector3(0.35, 0.3, 0.35), b.size + Vector3(0.7, 2.3, 0.7))
	for x in monde.lieu.get_children():
		if x == c.corps or not x is Node3D or not boite.has_point(x.global_position): continue
		if x is Siege: c.sieges.append(x); continue
		if x is Mobile: return
		if not x.has_meta("genre") and str(x.get_meta("code", "")) == "" or x.has_meta("decor"): continue
		var o: Dictionary = x.get_meta("o") if x.has_meta("o") else {}
		if o.get("dessous", false): c.cache.append(x)
		elif not str(x.get_meta("genre", "")) in LEGERS: return
	c.vu = 1
	if not c.couche: _dessous(c, false)

func _dessous(c: Chose, on: bool) -> void:                    # ce qui est caché dessous n'est là que quand elle est couchée
	for x in c.cache:
		if not is_instance_valid(x): continue
		x.visible = on
		x.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

# ------------------------------------------------------------- le pinceau
func _au_pied(p: Vector3, marge := 0.0) -> Chose:             # la chose debout la plus proche, si on est à son pied
	var qui: Chose = null
	var pres := PORTEE + marge
	for c in choses:
		if c.couche or c.vu < 0 or not is_instance_valid(c.corps): continue
		if c.gens != "":
			if Vector2(p.x - c.corps.global_position.x, p.z - c.corps.global_position.z).length() > 6.0: continue
			if c.corps.fige: continue
			c.pied = c.corps.global_position
		if c.vu == 0:
			if Vector2(p.x - c.ou.x, p.z - c.ou.z).length() > LARGE + 4.0: continue
			regarde(c)
			if c.vu < 0: continue
		if absf(p.y - c.pied.y) > 1.4: continue
		var e: float = Vector2(p.x - c.pied.x, p.z - c.pied.z).length() - c.r
		if e < pres: pres = e; qui = c
	return qui
func _dans(c: Chose, p: Vector3) -> bool:                     # sur l'ombre couchée, ou à son pied
	var v := p - c.pied
	if v.length() < c.r + 1.0: return true
	var a := v.dot(c.dir)
	return a > -0.5 and a < c.long + 0.5 and absf(v.dot(c.lat)) < maxf(c.r, 0.6) + 0.7 and absf(v.dot(c.dir.cross(c.lat))) < 1.2

func peint(p: Vector3, k: String, pas: float) -> void:        # Ocre vient de donner un coup de brosse
	if not actif: return
	if k == "violet":
		var c := _au_pied(p)
		if c == null: return
		var v := p - c.pied; v.y = 0.0
		if v.length() > 0.05: c.sens += v.normalized() * pas
		c.bu += pas
		if c.bu >= c.besoin(): coucher(c, c.sens)
	elif k in ["jaune", "eau"]:
		for c in choses:
			if c.couche and _dans(c, p):
				c.leve += pas
				if c.leve >= 0.7: relever(c)
				return

func cercle(k: String, b: Dictionary) -> void:                # le trait s'est refermé autour d'elle
	if not actif or not k in ["violet", "jaune"]: return
	for c in choses:
		if c.vu < 0 or not is_instance_valid(c.corps): continue
		if c.ou.distance_to(b["milieu"]) > b["rayon"] * 3.0 + 6.0: continue
		if c.gens != "" and not c.couche: c.pied = c.corps.global_position
		if c.vu == 0: regarde(c)
		if c.vu < 0 or not monde.trace.dans(b, c.pied): continue
		if k == "violet" and not c.couche: coucher(c, c.sens)
		elif k == "jaune" and c.couche: relever(c)

# ------------------------------------------------------------- se coucher
func _plie(c: Chose, u: float) -> Transform3D:                # u : 0, debout ; 1, à plat
	var haut := Vector3.UP.slerp(c.dir, u)
	var fond := c.lat.cross(haut)                             # (vers où regardait l'épaisseur)
	var base := Vector3(c.dir.x, 0, c.dir.z).normalized()
	var y := haut * lerpf(1.0, c.k, u)
	var e := fond * lerpf(1.0, 0.003, smoothstep(0.35, 1.0, u))
	var m := Basis(c.lat * c.lat.x + e * base.x, y, c.lat * c.lat.z + e * base.z)
	return Transform3D(m, c.pied + Vector3.UP * 0.05 * u - m * c.pied)

func coucher(c: Chose, sens: Vector3, vite := false) -> void:
	if c.couche or c.vu != 1: return
	c.couche = true; c.bu = 0.0; c.leve = 0.0; c.sens = Vector3.ZERO
	sens.y = 0.0
	if sens.length() < 0.05: sens = -monde.soleil.global_basis.z; sens.y = 0.0
	var d := sens.normalized()
	c.lat = Vector3.UP.cross(d)
	var sauf := [c.corps.get_rid(), monde.heros.get_rid()]
	# un mur l'arrête ; une pente la soulève ; le vide ne la retient pas
	var l := minf(c.h, LONG)
	var q := PhysicsRayQueryParameters3D.create(c.pied + Vector3.UP * 0.8, c.pied + Vector3.UP * 0.8 + d * (l + 0.3), 1)
	q.exclude = sauf
	var mur := get_world_3d().direct_space_state.intersect_ray(q)
	if not mur.is_empty() and mur.normal.y < 0.5: l = maxf(minf(0.8, l), mur.position.distance_to(q.from) - 0.1)
	var pente := -0.45; var su := false
	var s := maxf(0.5, c.r)
	while s <= l + 0.01:
		var r := _sous(c.pied + d * s, c.pied.y + 0.8 + s * 0.8, c.pied.y - 0.6 - s * 0.8, sauf)
		if not r.is_empty() and r.normal.y > 0.35: pente = maxf(pente, (r.position.y - c.pied.y) / s); su = true
		s += 0.6
	c.dir = (d + Vector3.UP * (clampf(pente, -0.45, 0.7) if su else 0.0)).normalized()
	c.long = l; c.k = l / maxf(c.h, 0.1)
	# elle devient une silhouette
	c.t0 = c.vue.global_transform
	c.habits = []; c.eteint = []
	for m in _maillages(c.vue):
		c.habits.append([m, m.material_override, m.cast_shadow])
		m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in c.vue.find_children("*", "Light3D", true, false): if m.visible: m.visible = false; c.eteint.append(m)
	c.corps.set_meta("couche", true)
	c.calque = c.corps.collision_layer
	c.corps.collision_layer = 0
	for x in c.sieges: if is_instance_valid(x): x.visible = false
	_dessous(c, true)
	_pose_planche(c, d)
	if not Jeu.partie["ombres"].has(monde.nom): Jeu.partie["ombres"][monde.nom] = {}
	Jeu.partie["ombres"][monde.nom][c.id] = [snappedf(d.x, 0.001), snappedf(d.z, 0.001)]
	# toujours de quoi la relever
	var g := Objets.Goutte.new(monde)
	g.vraie = "jaune"; g.repousse = true
	var pg := c.pied - d * (c.r + 0.9)
	var sg := _sous(pg, pg.y + 1.6, pg.y - 2.0, sauf)
	g.position = (sg.position if not sg.is_empty() else c.pied) + Vector3.UP * 0.7
	monde.lieu.add_child(g); g.teinter(); c.goutte = g
	if vite: c.vue.global_transform = _plie(c, 1.0) * c.t0; return
	Jeu.son("ombre", 0.8); Jeu.son("chute", 0.6, 0.5)
	Formes.particules(monde.lieu, c.pied + Vector3.UP * 0.3, Color("5a3a9a"), 22, 4.0, 0.13)
	var tw := create_tween()
	tw.tween_method(func(u: float): if is_instance_valid(c.vue) and c.couche: c.vue.global_transform = _plie(c, u) * c.t0, 0.0, 1.0, 0.05 if Jeu.vite else 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if c.couche: Jeu.son("pas_papier", 0.5, 0.9); Formes.poussiere(monde.lieu, c.pied + c.dir * c.long * 0.6, Color("cbb8f0"), 9))
	if not Jeu.fait("vu_couche"):
		Jeu.faire("vu_couche")
		Jeu.message.emit(COUCHEE, 5.5)

func _pose_planche(c: Chose, _d: Vector3) -> void:            # avec le violet en main, elle porte
	var plan := PackedVector2Array()
	for p in c.pts:
		var v := p - c.pied
		if v.y > -0.2: plan.append(Vector2(v.dot(c.lat), maxf(0.0, v.y) * c.k))
	plan = Geometry2D.convex_hull(plan)
	if plan.size() < 4: return
	var n := c.dir.cross(c.lat)
	if n.y < 0.0: n = -n
	var pts := PackedVector3Array()
	for i in plan.size() - 1:
		var x := plan[i]
		var p := c.pied + Vector3.UP * 0.05 + c.lat * x.x + c.dir * x.y
		pts.append(p); pts.append(p - n * 0.24)
	var f := ConvexPolygonShape3D.new(); f.points = pts
	c.planche = StaticBody3D.new()
	c.planche.collision_layer = 1; c.planche.collision_mask = 0
	c.planche.set_meta("matiere", "sol"); c.planche.set_meta("ombre", true)
	var cs := CollisionShape3D.new(); cs.shape = f; cs.disabled = true
	c.planche.add_child(cs)
	monde.lieu.add_child(c.planche)

func relever(c: Chose, vite := false) -> void:
	if not c.couche: return
	c.couche = false; c.leve = 0.0; c.bu = 0.0
	if Jeu.partie["ombres"].has(monde.nom): Jeu.partie["ombres"][monde.nom].erase(c.id)
	if is_instance_valid(c.planche): c.planche.queue_free()
	if is_instance_valid(c.goutte): c.goutte.queue_free()
	_dessous(c, false)
	var fini := func():
		if not is_instance_valid(c.vue) or c.couche: return
		c.vue.global_transform = c.t0
		for h in c.habits: if is_instance_valid(h[0]): h[0].material_override = h[1]; h[0].cast_shadow = h[2]
		for m in c.eteint: if is_instance_valid(m): m.visible = true
		for x in c.sieges: if is_instance_valid(x): x.visible = true
		c.corps.remove_meta("couche")
		if not _file.has(c): _file.append(c)
	if vite or Jeu.vite: fini.call(); return
	Jeu.son("eclat", 1.5, 0.4); Jeu.son("boing", 0.8, 0.5)
	Formes.particules(monde.lieu, c.pied + Vector3.UP * 0.4, Color("ffd766"), 26, 5.0, 0.12)
	var tw := create_tween()
	tw.tween_method(func(u: float): if is_instance_valid(c.vue): c.vue.global_transform = _plie(c, u) * c.t0, 1.0, 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(fini)

func tout_debout() -> void:                                    # l'eau claire est passée partout
	for c in choses: if c.couche: relever(c)
func debout_les_gens() -> void:                               # une scène commence : on a besoin d'eux
	for c in choses: if c.couche and c.gens != "" and is_instance_valid(c.corps): relever(c, true)
func rale(qui: String) -> String:                             # ce qu'il dit, à plat ; vide : il est debout
	for c in choses:
		if c.gens == qui and c.couche: return (RALE.get(qui, RALE_TOUS) as Array).pick_random()
	return ""

func _physics_process(dt: float) -> void:
	if not actif:
		_tic += 1                                             # (que tout soit posé, et les murs avec)
		if _tic > 2 and monde._tard.is_empty() and Jeu.partie["pigments"].has("violet") and Jeu.fait("nuit"): recenser()
		return
	var on: bool = ObjetsV.violet(monde)
	var h: Heros = monde.heros
	_force = move_toward(_force, 1.0 if on else 0.0, dt * 6.0)
	mat.set_shader_parameter("force", _force)
	for c in choses:
		if c.couche and is_instance_valid(c.planche) and c.planche.get_child_count() > 0:
			var cs: CollisionShape3D = c.planche.get_child(0)
			if cs.disabled == on: cs.disabled = not on
	# elle se relève : Ocre est poussé dehors avant qu'elle soit solide
	for c in _file.duplicate():
		if not is_instance_valid(c.corps) or c.couche: _file.erase(c); continue
		var v: Vector3 = h.global_position - c.pied
		var e := Vector2(v.x, v.z).length()
		if e < c.r + 0.55 and v.y > -1.0 and v.y < c.h and h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.AIR]:
			var u: Vector3 = Vector3(v.x, 0, v.z) / maxf(e, 0.01) if e > 0.05 else -c.dir
			h.global_position += u * minf(c.r + 0.6 - e, 6.0 * dt)
			continue
		c.corps.collision_layer = c.calque
		_file.erase(c)
	# le pointillé au pied de la plus proche
	_tic += 1
	if _tic % 4 == 0:
		_pres = _au_pied(h.global_position, 1.8) if on and h.etat in [Heros.E.SOL, Heros.E.BAS] and not monde.histoire.scene and not monde.occupe else null
		if _pres and _pres.gens != "" and _pres.bu <= 0.0 and Vector2(h.global_position.x - _pres.pied.x, h.global_position.z - _pres.pied.z).length() > 2.4: _pres = null
	if _pres != null and (not is_instance_valid(_pres.corps) or _pres.couche): _pres = null
	_rond.visible = _pres != null
	if _pres:
		var R := _pres.r + PORTEE
		_rond.global_position = _pres.pied + Vector3.UP * 0.06
		(_rond.mesh as PlaneMesh).size = Vector2.ONE * R * 2.3
		var m: ShaderMaterial = _rond.material_override
		m.set_shader_parameter("dedans", _pres.r); m.set_shader_parameter("dehors", R)
		m.set_shader_parameter("plein", clampf(_pres.bu / _pres.besoin(), 0.0, 1.0))
		m.set_shader_parameter("sens", atan2(_pres.sens.x, _pres.sens.z)); m.set_shader_parameter("force", _force)
		if not Jeu.fait("vu_couche"):
			monde.ui.invite_mur(_pres.pied + Vector3.UP * minf(_pres.h, 1.4), "peindre son ombre", "peindre")
			if not Jeu.fait("vu_pied"): Jeu.faire("vu_pied"); Jeu.message.emit(PLUME_DIT, 5.0)
	if _tic % 50 == 0 and _force > 0.0:
		for c in _caches:
			if c.couche or not is_instance_valid(c.vue) or not c.cache.any(func(x): return is_instance_valid(x)): continue
			if c.pied.distance_to(h.global_position) < 15.0:
				var a := randf() * TAU
				Formes.particules(monde.lieu, c.pied + Vector3(sin(a) * c.r, 0.25, cos(a) * c.r), Color("c9a8ff"), 5, 1.6, 0.07, 0.8)
	if not h.peint:                                           # pas fini : ça s'efface doucement
		for c in choses: if c.bu > 0.0: c.bu = maxf(0.0, c.bu - dt * 0.25); if c.bu == 0.0: c.sens = Vector3.ZERO
