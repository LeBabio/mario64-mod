extends Node
# L'inspection des collisions d'un lieu (--collisions <lieu>) : ce qu'on voit est-il solide ? ce qui est solide se voit-il ?
# peut-on tomber dans un trou sans sortie, passer derrière le décor, se coincer ?  Chargé seulement par les essais.

const PAS := 0.6                       # la maille du parcours
const VU := 1 << 10                    # la couche de ce qu'on voit
var m                                  # le monde
var h
var ss: PhysicsDirectSpaceState3D
var noms := {}                         # le corps visible -> nom du bâti
var capsule := CapsuleShape3D.new()
var noeuds := {}                       # Vector2i -> [hauteurs où l'on tient debout]
var atteints := {}                     # Vector3i(x, rang, z) -> true
var venu := {}                         # d'où l'on y est arrivé la première fois
var retour := {}                       # arêtes à l'envers
var _debout := {}

func _rayon(a: Vector3, b: Vector3, masque: int, dos := true) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, masque)
	q.hit_back_faces = dos
	return ss.intersect_ray(q)

func _libre(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.80)
	q.collision_mask = 25
	return ss.intersect_shape(q, 1).is_empty()

func _passe(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.transform = Transform3D(Basis.IDENTITY, a + Vector3.UP * 0.80)
	q.motion = b - a
	q.collision_mask = 1
	return ss.cast_motion(q)[1] >= 1.0

func _lieu3(c: Vector2i, i: int) -> Vector3: return Vector3(c.x * PAS, noeuds[c][i], c.y * PAS)

func _colonne(c: Vector2i, haut: float, bas: float) -> Array:
	if noeuds.has(c): return noeuds[c]
	var l := []
	var y := haut
	for k in 24:
		var r := _rayon(Vector3(c.x * PAS, y, c.y * PAS), Vector3(c.x * PAS, bas, c.y * PAS), 1)
		if r.is_empty(): break
		if r.normal.y > 0.62 and _libre(r.position + Vector3.UP * 0.06): l.append(r.position.y)
		y = r.position.y - 0.12
	noeuds[c] = l
	return l

func _groupes(points: Array, rayon := 2.5) -> Array:            # [[centre, nombre, nom]] : des points voisins et de même nom
	var g := []
	for p in points:
		var mis := false
		for x in g:
			if x[2] == p[1] and x[0].distance_to(p[0]) < rayon: x[0] = x[0].lerp(p[0], 1.0 / (x[1] + 1)); x[1] += 1; mis = true; break
		if not mis: g.append([p[0], 1, p[1]])
	g.sort_custom(func(a, b): return a[1] > b[1])
	return g

func _ecrit(titre: String, points: Array, mini: int, rayon := 2.5) -> void:
	var g := _groupes(points, rayon).filter(func(x): return x[1] >= mini)
	print("== %s : %d endroits" % [titre, g.size()])
	for x in g.slice(0, 14): print("   %-22s (%.1f, %.1f, %.1f)  x%d" % [x[2], x[0].x, x[0].y, x[0].z, x[1]])

func inspecte(monde, nom: String, camera_ = null) -> void:
	m = monde; h = m.heros
	capsule.radius = 0.28; capsule.height = 1.30
	var t0 := Time.get_ticks_msec()
	# --- la copie visible du décor
	var infos: Dictionary = m.infos
	var octets := FileAccess.get_file_as_bytes("res://assets/niveaux/%s.bin" % nom).decompress(int(infos["taille"]), FileAccess.COMPRESSION_DEFLATE)
	var vus := []                          # [faces, nom du bâti, détail]
	var solides := []
	for b in infos["batis"]:
		if b.has("si") and not m.vrai(b["si"]) or b.has("sauf") and m.vrai(b["sauf"]): continue       # (il n'est pas là)
		for s in b["surfaces"]:
			if s["tex"] == "eau": continue
			var t: Array = Corps.tableaux_bati(s, octets)
			var v: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
			var f := PackedVector3Array()
			for i in t[Mesh.ARRAY_INDEX]: f.append(v[i])
			vus.append([f, b["nom"], s["detail"]])
			var forme := ConcavePolygonShape3D.new()
			forme.set_faces(f)
			var c := StaticBody3D.new()
			c.collision_layer = VU; c.collision_mask = 0
			var cs := CollisionShape3D.new()
			cs.shape = forme
			c.add_child(cs)
			add_child(c)
			noms[c] = b["nom"]
		if b.has("collision"):
			var c: Dictionary = b["collision"]
			solides.append([octets.slice(int(c["debut"]), int(c["debut"]) + int(c["sommets"]) * 12).to_vector3_array(), b["nom"]])
	for i in 3: await get_tree().physics_frame
	ss = m.get_world_3d().direct_space_state
	# --- le parcours : où peut-on tenir debout, et aller ?
	var boite := AABB()
	for s in solides: for p in s[0]: boite = AABB(p, Vector3.ZERO) if boite.size == Vector3.ZERO and boite.position == Vector3.ZERO else boite.expand(p)
	var haut := boite.end.y + 3.0
	var bas := maxf(boite.position.y - 1.0, float(infos.get("fond", -60)) - 2.0)
	var file := []
	var depart := []
	var seme := func(p: Vector3, l: Array):
		var c := Vector2i(roundi(p.x / PAS), roundi(p.z / PAS))
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var col := _colonne(c + d, haut, bas)
			var best := -1
			for i in col.size(): if col[i] < p.y + 0.6 and col[i] > p.y - 9.0 and (best < 0 or col[i] > col[best]): best = i
			if best < 0: continue
			var n := Vector3i(c.x + d.x, best, c.y + d.y)
			if not _rayon(p + Vector3.UP * 0.2, _lieu3(c + d, best) + Vector3.UP * 0.5, 1).is_empty(): continue        # (l'intérieur creux d'un mur)
			l.append(n)
			if not atteints.has(n): atteints[n] = true; file.append(n)
			return
	var arr: Array = infos["arrivee"]
	seme.call(Vector3(arr[0], arr[1], arr[2]), depart)
	for o in infos["objets"]:
		if o["genre"] in ["goutte", "eclat", "perle", "pantin", "tache", "bocal"]: seme.call(Vector3(o["pos"][0], o["pos"][1], o["pos"][2]), [])
	var sorties := {}
	var tete := 0
	while tete < file.size() and Time.get_ticks_msec() - t0 < 45000:
		var n: Vector3i = file[tete]; tete += 1
		var c := Vector2i(n.x, n.z)
		var p := _lieu3(c, n.y) + Vector3.UP * 0.06
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var col := _colonne(c + d, haut, bas)
			var q := Vector3((c.x + d.x) * PAS, 0, (c.y + d.y) * PAS)
			var vide := true
			for i in col.size():
				var dy: float = col[i] - n_y(n)
				if dy > 3.6: continue
				q.y = col[i] + 0.06
				var y := maxf(p.y, q.y) + (0.12 if absf(dy) < 0.45 else 0.30)
				var a := Vector3(p.x, y, p.z); var b := Vector3(q.x, y, q.z)
				if not _passe(p, a) or not _passe(a, b): continue
				if not _passe(b, q): continue
				vide = false
				var v := Vector3i(c.x + d.x, i, c.y + d.y)
				if not retour.has(v): retour[v] = []
				retour[v].append(n)
				if not atteints.has(v): atteints[v] = true; file.append(v); venu[v] = n
				if dy > -0.1: continue
				break
			if vide and _passe(p + Vector3.UP * 0.3, Vector3(q.x, p.y + 0.3, q.z)) and _rayon(Vector3(q.x, p.y + 0.3, q.z), Vector3(q.x, bas, q.z), 1).is_empty(): sorties[n] = true
			elif vide:                                                      # une pente raide : on glisse jusqu'où ?
				var x := Vector3(q.x, p.y + 0.4, q.z)
				if not _passe(p + Vector3.UP * 0.4, x): continue
				for k in 60:
					var r := _rayon(x, Vector3(x.x, bas, x.z), 1)
					if r.is_empty(): sorties[n] = true; break
					if r.normal.y > 0.62:
						var cc := Vector2i(roundi(x.x / PAS), roundi(x.z / PAS))
						var l := _colonne(cc, haut, bas)
						for i in l.size():
							if absf(l[i] - r.position.y) > 0.9: continue
							var v := Vector3i(cc.x, i, cc.y)
							if not retour.has(v): retour[v] = []
							retour[v].append(n)
							if not atteints.has(v): atteints[v] = true; file.append(v); venu[v] = n
							break
						break
					var pente := Vector3(r.normal.x, 0, r.normal.z).normalized()
					var w: Vector3 = r.position + pente * 0.35 + Vector3.UP * 0.5
					if not _rayon(r.position + r.normal * 0.3, w, 1).is_empty(): sorties[n] = true; break       # (une paroi : on ne sait pas, on laisse)
					x = w
	print("%s : %d endroits où l'on tient, parcourus en %.0f s%s" % [nom, atteints.size(), (Time.get_ticks_msec() - t0) / 1000.0, "" if tete >= file.size() else "  (INCOMPLET)"])
	if camera_ != null: await _camera(nom, camera_); return
	# --- les trous sans sortie : d'où l'on ne revient ni au départ, ni au vide (qui ramène)
	var ok := {}
	var pile := depart.duplicate()
	for s in sorties: pile.append(s)
	for n in atteints:                                                # dans l'eau, on nage
		var p := _lieu3(Vector2i(n.x, n.z), n.y)
		if infos.has("mer") and p.y < infos["mer"]["y"] + 0.05: pile.append(n)       # (dans la mer aussi)
		for e in infos["eaux"]: if p.x > e[0] and p.z > e[1] and p.x < e[2] and p.z < e[3] and p.y < e[4]: pile.append(n)
	for s in pile: ok[s] = true
	while pile.size() > 0:
		var n = pile.pop_back()
		for a in retour.get(n, []): if not ok.has(a): ok[a] = true; pile.append(a)
	var pieges := []; var pieges_n := {}
	for n in atteints: if not ok.has(n) and not _dans(_lieu3(Vector2i(n.x, n.z), n.y) + Vector3.UP * 0.8): pieges.append([_lieu3(Vector2i(n.x, n.z), n.y), "trou"]); pieges_n[n] = true
	_ecrit("sans retour (sauts de 3,6 m)", pieges, 1, 5.0)
	var dits := 0
	for n in pieges_n:                                                # par où y entre-t-on ?
		var a = venu.get(n)
		if a != null and pieges_n.has(a): continue
		dits += 1
		if dits < 9: print("      entrée : ", _lieu3(Vector2i(a.x, a.z), a.y).snapped(Vector3.ONE * 0.1) if a != null else "un objet posé là", " -> ", _lieu3(Vector2i(n.x, n.z), n.y).snapped(Vector3.ONE * 0.1))
	# --- derrière le décor : autour de lui, ce sont des envers
	var envers := []
	for n in atteints:
		var p: Vector3 = _lieu3(Vector2i(n.x, n.z), n.y) + Vector3.UP * 0.9
		var dos := 0
		for d in [Vector3.UP, Vector3(1, 0.15, 0), Vector3(-1, 0.15, 0), Vector3(0, 0.15, 1), Vector3(0, 0.15, -1)]:
			var r1 := _rayon(p, p + d * 90.0, VU, true)
			if r1.is_empty(): continue
			var r2 := _rayon(p, p + d * 90.0, VU, false)
			if r2.is_empty() or r2.position.distance_to(p) > r1.position.distance_to(p) + 0.02: dos += 1
		if dos >= 3: envers.append([p, "envers"])
	_ecrit("derrière le décor", envers, 2, 5.0)
	# --- ce qu'on voit mais qu'on traverse ; ce qui arrête sans qu'on le voie
	# --- des objets enfermés dans un mur, ou loin de tout endroit où l'on tient
	var murs := []; var loin := []
	for o in infos["objets"]:
		if o["genre"] not in ["goutte", "eclat", "perle", "pantin", "tache", "bocal"]: continue
		var p := Vector3(o["pos"][0], o["pos"][1] + 0.35, o["pos"][2])
		if _dans(p): murs.append([p, o["genre"]])
		elif o["genre"] in ["goutte", "perle", "eclat"]:
			var best := 99.0
			for dx in range(-4, 5): for dz in range(-4, 5):
				var c := Vector2i(roundi(p.x / PAS) + dx, roundi(p.z / PAS) + dz)
				for i in noeuds.get(c, []).size():
					if atteints.has(Vector3i(c.x, i, c.y)) and noeuds[c][i] < p.y + 0.8: best = minf(best, p.y - noeuds[c][i])
			if best > 4.6: loin.append([p, o["genre"] + (" (%.0f m)" % best)])
	_ecrit("objets dans un mur", murs, 1, 0.1)
	_ecrit("objets à plus de 4,6 m de tout appui", loin, 1, 0.1)
	var pres := {}
	for n in atteints:
		var y: float = n_y(n)
		for dx in range(-2, 3): for dz in range(-2, 3):
			var k := Vector2i(n.x + dx, n.z + dz)
			if not pres.has(k): pres[k] = []
			pres[k].append(y)
	var touche := func(p: Vector3) -> bool:
		for y in pres.get(Vector2i(roundi(p.x / PAS), roundi(p.z / PAS)), []): if p.y > y + 0.15 and p.y < y + 1.7: return true
		return false
	var g := RandomNumberGenerator.new(); g.seed = 7
	var echantillon := func(f: PackedVector3Array, densite: float) -> Array:
		var l := []
		var reste := g.randf()
		for i in range(0, f.size(), 3):
			var e1 := f[i + 1] - f[i]; var e2 := f[i + 2] - f[i]
			var x := e1.cross(e2)
			var aire := x.length() * 0.5
			reste += aire * densite
			while reste >= 1.0:
				reste -= 1.0
				var u := g.randf(); var v := g.randf()
				if u + v > 1.0: u = 1.0 - u; v = 1.0 - v
				l.append([f[i] + e1 * u + e2 * v, -x.normalized()])        # (sens horaire vu de dehors)
		return l
	var mous := []; var fantomes := []
	for v in vus:
		if v[2]: continue
		for e in echantillon.call(v[0], 3.0):
			var p: Vector3 = e[0]; var n: Vector3 = e[1]
			if absf(n.y) > 0.75 or not touche.call(p): continue
			var a := p + n * 0.5
			if not _rayon(p + n * 0.02, a, VU).is_empty() or _dans(a): continue           # un creux, ou l'intérieur d'un mur
			if not _rayon(a, a + n * 1.0, 1).is_empty(): continue                          # une paroi nous arrête avant
			if _rayon(a, p - n * 0.45, 1).is_empty() and _rayon(p - n * 0.45, a, 1).is_empty():
				var d := _rayon(a, p - n * 2.0, 1)
				mous.append([p, v[1] + (" (rien)" if d.is_empty() else " (%.1f m)" % (d.position.distance_to(p)))])
	for s in solides:
		for e in echantillon.call(s[0], 3.0):
			var p: Vector3 = e[0]; var n: Vector3 = e[1]
			if not touche.call(p + Vector3.UP * (0.3 if n.y > 0.6 else 0.0)): continue
			if _rayon(p + n * 0.4, p - n * 0.4, VU).is_empty() and _rayon(p - n * 0.4, p + n * 0.4, VU).is_empty(): fantomes.append([p, s[1]])
	_ecrit("on passe à travers", mous, 3)
	_ecrit("on bute sur du vide", fantomes, 3)
	print("(%.0f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))

# à l'intérieur d'un solide ? la première paroi rencontrée est alors vue de dos (dans deux directions sur trois)
func _dans(p: Vector3) -> bool:
	var n := 0
	for d in [Vector3(0.013, 1, 0.017), Vector3(1, 0.31, 0.12), Vector3(-0.2, 0.33, 1)]:
		var q := PhysicsRayQueryParameters3D.create(p, p + d * 60.0, 1)
		q.hit_back_faces = true
		var r := ss.intersect_ray(q)
		if r.is_empty(): continue
		q.hit_back_faces = false
		var f := ss.intersect_ray(q)
		if f.is_empty() or f.position.distance_to(p) > r.position.distance_to(p) + 0.02: n += 1
	return n >= 2

# --camera <lieu> : Ocre court vers tous les murs, dans tous les sens ; la caméra passe-t-elle dans le décor ?
func _camera(nom: String, essais) -> void:
	var t0 := Time.get_ticks_msec()
	var g := RandomNumberGenerator.new(); g.seed = 11
	var l := []
	for n in atteints:                                          # les endroits où il y a un mur, à moins de deux mètres
		var p := _lieu3(Vector2i(n.x, n.z), n.y) + Vector3.UP * 1.0
		for k in 8:
			var d := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0))
			var r := _rayon(p, p + d * 2.0, 1)
			if not r.is_empty() and absf(r.normal.y) < 0.5: l.append([p - Vector3.UP * 0.95, d]); break
	for i in range(l.size() - 1, 0, -1): var j := g.randi_range(0, i); var x = l[i]; l[i] = l[j]; l[j] = x
	var fautes := []; var vus_ := 0; var passes := 0; var profond := []
	for x in l:
		if Time.get_ticks_msec() - t0 > 55000: break
		h.placer(x[0], atan2(x[1].x, x[1].z)); h.liberer()
		m.cam.derriere()
		m.cam.lacet = g.randf() * TAU; m.cam.tangage = [-0.32, -0.7, 0.15][g.randi() % 3]; m.cam._repos = 0.0
		h.entrees_test["dir"] = x[1]
		for k in 22:
			await essais.images(1)
			m.occupe = true                                      # (pas de sortie : on reste dans ce lieu)
			if m.cam.fixe != null or m.histoire.scene: m.cam.fixe = null; m.histoire.scene = false; h.liberer(); passes += 1; break       # (une scène, un passage)
			if k % 7 != 6: continue
			vus_ += 1
			var c: Vector3 = m.cam.oeil.global_position
			var b: Vector3 = h.global_position + Vector3.UP * 1.1
			if h.etat == Heros.E.NAGE or m.cam.premiere: continue
			var r := _rayon(b, c, VU)
			var q := PhysicsShapeQueryParameters3D.new()
			var s := SphereShape3D.new(); s.radius = 0.07          # (le coin de l'image, à 5 cm de l'œil)
			q.shape = s; q.transform = Transform3D(Basis.IDENTITY, c); q.collision_mask = VU
			var o := ss.intersect_shape(q, 1)
			if OS.has_environment("CAMDIT") and not r.is_empty(): print(noms[r.collider], " ", r.position.snappedf(0.1), " cam ", c.snappedf(0.1), " ocre ", b.snappedf(0.1), " recul ", snappedf(m.cam._recul, 0.01), " etat ", h.etat, " k ", k, " pivot ", m.cam._pivot.snappedf(0.1), " fixe ", m.cam.fixe != null, " sol ", h.is_on_floor(), " dessus ", m.cam.dessus, " face ", m.cam.face != null)
			if OS.has_environment("CAMIMG") and (not r.is_empty() or not o.is_empty()):      # (une image de chaque faute)
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_png(OS.get_environment("CAMIMG") + "/%s_%02d.png" % [nom, fautes.size()])
			if not r.is_empty(): profond.append(r.position.distance_to(c))
			if not r.is_empty() and r.position.distance_to(b) > 0.35: fautes.append([c, ("derrière " if r.position.distance_to(c) > 0.25 else "effleure ") + noms[r.collider]]); break
			elif not o.is_empty(): fautes.append([c, "dans " + noms[o[0].collider]]); break
	h.entrees_test["dir"] = Vector3.ZERO
	profond.sort()
	print("== %s, la caméra : %d images regardées près de %d murs, %d fautes (%d scènes passées) ; le décor dépasse de %s m" % [nom, vus_, l.size(), fautes.size(), passes, str(profond.slice(0, 1) + [profond[profond.size() / 2]] + profond.slice(-1)) if profond.size() > 0 else "0"])
	_ecrit("la caméra dans le décor", fautes, 1, 3.0)

func n_y(n: Vector3i) -> float: return noeuds[Vector2i(n.x, n.z)][n.y]

# --- lâché partout, il gigote : reste-t-il coincé ? passe-t-il sous le sol ?
func chutes(monde, nom: String, essais) -> void:
	m = monde; h = m.heros
	ss = m.get_world_3d().direct_space_state
	var g := RandomNumberGenerator.new(); g.seed = 11
	var pts := []
	for o in m.infos["objets"]: pts.append(Vector3(o["pos"][0], o["pos"][1], o["pos"][2]))
	var coinces := []; var dessous := []; var fait := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 45000:
		var o: Vector3 = pts[g.randi() % pts.size()]
		var p := o + Vector3(g.randf_range(-6, 6), g.randf_range(1, 6), g.randf_range(-6, 6))
		if not _rayon(o + Vector3.UP * 0.6, p, 1).is_empty() or _dans(p) or not _libre(p): continue      # (la tête non plus, pas dans le plafond)
		fait += 1
		h.remplir(); h.invincible = 5.0
		h.placer(p, g.randf() * TAU)
		var angle := g.randf() * TAU
		var immobile := 0; var air := 0
		var avant: Vector3 = p; var pose := Vector3.INF; var ecart := 0.0
		var trace: Array[Vector3] = [p]
		for k in 150:
			if k % 25 == 0: angle += g.randf_range(-1.5, 1.5)
			if k % 40 == 20: Input.action_press("saut")
			if k % 40 == 30: Input.action_release("saut")
			essais.va(Vector3(sin(angle), 0, cos(angle)))
			await get_tree().physics_frame
			if h.etat == Heros.E.AIR and h.global_position.distance_to(avant) < 0.012: air += 1
			else: air = 0
			avant = h.global_position
			trace.append(avant)
			if air > 25: coinces.append([avant, "en l'air"]); break
			if k == 45: pose = h.global_position
			if k > 45: ecart = maxf(ecart, h.global_position.distance_to(pose))
			if h.global_position.distance_to(p) > 60.0 or m.nom != nom: break
			if k == 149:
				if ecart < 0.8: coinces.append([avant, "au sol (%s)" % Heros.E.keys()[h.etat]])
				elif _dans(avant + Vector3.UP * 0.75): 
					var i := trace.size() - 1                                   # par où est-il entré ?
					while i > 0 and _dans(trace[i] + Vector3.UP * 0.75): i -= 1
					coinces.append([avant, "dans un mur, entré par %s (%s)" % [trace[i].snapped(Vector3.ONE * 0.1), Heros.E.keys()[h.etat]]])
		Input.action_release("saut")
		if m.nom != nom: await essais.lieu(nom, "tout"); essais.sans_ennemis(); ss = m.get_world_3d().direct_space_state; continue
	print("%s : %d chutes" % [nom, fait])
	_ecrit("coincé", coinces, 1, 1.5)

# --- les sauts sont-ils confortables ? chaque parcours est joué par neuf joueurs différents : l'un saute trop tôt, l'autre trop tard,
# un autre court moins vite ou vise un peu à côté. Aucun ne corrige finement en l'air.  (--sauts <lieu> [parcours...])
func sauts(monde, nom: String, essais, seuls: Array) -> void:
	m = monde; h = m.heros
	ss = m.get_world_3d().direct_space_state
	h.couleur = "violet"; await essais.images(10)                  # (les ombres portent)
	var c: Dictionary = m.infos.get("chemins", {}).duplicate()
	if m.infos.has("chemin"): c["montée"] = m.infos["chemin"]
	for k in c:
		if not seuls.is_empty() and not seuls.has(k): continue
		if c[k].is_empty() or not c[k][0] is Array or c[k][0].size() < 3: continue
		var pts: Array = c[k].map(func(q): return Vector3(q[0], q[1], q[2]))
		print("== ", k)
		for i in pts.size() - 1:
			if c[k][i + 1].size() > 3 and int(c[k][i + 1][3]) == 0: continue      # (on y va en marchant)
			var a := _pose_sur(pts[i]); var b := _pose_sur(pts[i + 1])
			var d := Vector2(b.x - a.x, b.z - a.z).length()
			var dy := b.y - a.y
			if absf(a.y - pts[i].y) > 0.6 or absf(b.y - pts[i + 1].y) > 0.6: print("   %2d  %s : pas de sol ici (%.1f, %.1f)" % [i, pts[i + 1].snapped(Vector3.ONE * 0.1), a.y - pts[i].y, b.y - pts[i + 1].y]); continue
			if d > 13.0 or dy > 4.4: print("   %2d  %s : %.1f m, monte de %.1f (un autre geste)" % [i, b.snapped(Vector3.ONE * 0.1), d, dy]); continue
			var reussi := 0; var tete := 0; var n := 0
			for v in 9:
				n += 1
				if await _essaie(a, b, [0.0, 0.35, 0.8, 0.0, 0.5, 0.0, 0.5, 0.2, 0.2][v], [1.0, 1.0, 1.0, 0.8, 0.8, 1.0, 1.0, 1.0, 1.0][v], [0, 0, 0, 0, 0, 0.45, -0.45, 0.25, -0.25][v], essais): reussi += 1
				if h.cognes.size() > 0: tete += 1; h.cognes = []
			print("  %s%2d  %s : %.1f m, monte de %.1f : %d / %d%s" % ["  " if reussi >= 7 and tete < 3 else "! ", i, b.snapped(Vector3.ONE * 0.1), d, dy, reussi, n, "  tête x%d" % tete if tete else ""])

func _pose_sur(p: Vector3) -> Vector3:
	var r := _rayon(p + Vector3.UP * 1.0, p - Vector3.UP * 3.0, 1, false)
	return r.position if not r.is_empty() else p - Vector3.UP * 9.0

var _ou_saut := Vector3.ZERO
func _essaie(a: Vector3, b: Vector3, tot: float, force: float, cote: float, essais) -> bool:
	var u := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var l := Vector3(u.z, 0, -u.x)
	var de := a
	for k in 6:                                              # il prend un peu d'élan, si la place le permet
		var q := a - u * (2.4 - 0.4 * k)
		var r := _rayon(q + Vector3.UP * 0.9, q - Vector3.UP * 0.6, 1, false)
		if not r.is_empty() and absf(r.position.y - a.y) < 0.4 and _libre(r.position + Vector3.UP * 0.08) and _rayon(q + Vector3.UP * 0.9, a + Vector3.UP * 0.9, 1).is_empty(): de = r.position; break
	h.remplir(); h.invincible = 9.0
	h.placer(de + Vector3.UP * 0.05, atan2(u.x, u.z))
	h.cognes = []
	essais.va(Vector3.ZERO)
	await essais.images(8)
	var but := b + l * cote
	var saute := false
	var depuis := 0
	var d3 := Vector2(b.x - a.x, b.z - a.z).length()
	for k in 200:
		var f := Vector3(but.x - h.global_position.x, 0, but.z - h.global_position.z)
		if not saute:
			essais.va(f.normalized() * force)
			var devant: Vector3 = h.global_position + u * (0.30 + tot)
			var r := _rayon(devant + Vector3.UP * 0.5, devant - Vector3.UP * 0.7, 1, false)
			if r.is_empty() or r.position.y > h.global_position.y + 0.5 or f.length() < 2.0 or h.is_on_wall() and k > 10: saute = true; _ou_saut = h.global_position; Input.action_press("saut")
		else:
			essais.va((f * 0.8).limit_length(force) if f.length() < 1.3 else f.normalized() * force)      # il lâche le stick en arrivant dessus
			depuis += 1
			if depuis == (60 if d3 > 3.7 or b.y - a.y > 1.1 else 9): Input.action_release("saut")      # tout près : un petit saut suffit
		await essais.images(1)
		if OS.get_cmdline_user_args().has("--suivi") and k % 6 == 0: print("          ", h.global_position.snapped(Vector3.ONE * 0.1), " v ", h.velocity.snapped(Vector3.ONE * 0.1), " ", h.figure, " ", h.etat, " mur ", h.is_on_wall(), h.get_wall_normal() if h.is_on_wall() else "")
		if depuis > 6 and h.etat == Heros.E.SOL: break
		if h.etat == Heros.E.CORNICHE: break
		if h.global_position.y < minf(a.y, b.y) - 3.0: break
	Input.action_release("saut")
	essais.va(Vector3.ZERO)
	if h.etat == Heros.E.CORNICHE:
		await essais.images(12); await essais.tape("saut"); await essais.images(30)
	await essais.images(4)
	if OS.get_cmdline_user_args().has("--detail"): print("        élan %.1f, saute à %s, arrive %s (but %s) figure %s état %d, monte à %.1f" % [Vector2(de.x - a.x, de.z - a.z).length(), _ou_saut.snapped(Vector3.ONE * 0.1), h.global_position.snapped(Vector3.ONE * 0.1), b.snapped(Vector3.ONE * 0.1), h.figure, h.etat, h.haut_max - a.y])
	return absf(h.global_position.y - b.y) < 0.6 and Vector2(h.global_position.x - b.x, h.global_position.z - b.z).length() < 3.0 and h.etat == Heros.E.SOL

# --fantomes <lieu> : les objets et les bâtis qu'on voit bien, et qu'Ocre traverserait
const SANS_CORPS := ["goutte", "perle", "eclat", "croquis", "tache", "gomme", "taillecrayon", "punaise", "colle", "faufil", "agrafeuse", "adhesif", "cameleon", "papillons", "poisson", "geyser", "courant", "ombre", "nenuphars", "souffle"]
func fantomes(monde, nom: String) -> void:
	m = monde; h = m.heros
	ss = h.get_world_3d().direct_space_state
	var vus := {}
	for x in m.lieu.get_children():
		if not x is Node3D or not x.is_visible_in_tree(): continue
		var g := str(x.get_meta("genre")) if x.has_meta("genre") else ""
		if g == "" and x.has_meta("decor"): g = "bâti " + str(x.get_meta("decor"))
		elif g == "": g = "? " + (str(x.get_script().get_global_name()) if x.get_script() else x.get_class())
		if g in SANS_CORPS: continue
		for mi in x.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree() or mi.mesh == null: continue
			var b: AABB = mi.global_transform * mi.get_aabb()
			if b.size.y < 0.5 or maxf(b.size.x, b.size.z) < 0.35 or b.size.length() > 30.0: continue
			var f: PackedVector3Array = mi.mesh.get_faces()
			var creux := 0; var n := 0
			var ou := AABB()
			for i in range(0, f.size() - 2, maxi(3, int(f.size() / 1200.0) * 3)):                 # des points de la surface, à hauteur d'Ocre
				var p: Vector3 = mi.global_transform * ((f[i] + f[i + 1] + f[i + 2]) / 3.0)
				var bas := ss.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.02, p + Vector3.DOWN * 2.2, 25))
				if bas.is_empty(): continue
				var haut: float = p.y - bas.position.y
				if haut < 0.35 or haut > 1.5: continue
				n += 1
				var q := PhysicsShapeQueryParameters3D.new()
				var s := SphereShape3D.new(); s.radius = 0.16
				q.shape = s; q.transform = Transform3D(Basis.IDENTITY, p); q.collision_mask = 25
				if ss.intersect_shape(q, 1).is_empty():
					creux += 1
					ou = AABB(p, Vector3.ZERO) if creux == 1 else ou.expand(p)
			if creux >= 5 and ou.size.length() > 0.7 and (creux > n * 0.5 or ou.size.y > 0.6 and creux > 14):
				var c := "%s %s" % [g, str(mi.get_meta("tex", ""))]
				if not vus.has(c): vus[c] = [0, ou.size, ou.get_center(), str(x.get_meta("code", ""))]
				vus[c][0] += 1
	print("== %s : %d choses qu'on traverse" % [nom, vus.size()])
	for g in vus: print("   %-28s x%d  %.1f x %.1f x %.1f  en (%.1f, %.1f, %.1f) %s" % [g, vus[g][0], vus[g][1].x, vus[g][1].y, vus[g][1].z, vus[g][2].x, vus[g][2].y, vus[g][2].z, vus[g][3]])
