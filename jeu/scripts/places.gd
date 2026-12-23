extends Node
# Où mettre les coins oubliés ? (--places <lieu>) : autour des gouttes (elles bordent les chemins), les ronds de sol les plus plats et les plus dégagés.
const R := 5.0
func inspecte(m, nom: String) -> void:
	var h = m.heros
	var ss: PhysicsDirectSpaceState3D = h.get_world_3d().direct_space_state
	var l := []
	var graines := []
	for o in m.infos["objets"]:
		if o["genre"] in ["goutte", "perle", "tache", "pantin", "punaise"]: graines.append(Vector3(o["pos"][0], o["pos"][1], o["pos"][2]))
	for g in graines:
		for d in [Vector3.ZERO, Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4)]:
			var a: Vector3 = g + d
			var r := ss.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.2, a + Vector3.DOWN * 4.0, 1))
			if r.is_empty() or r.normal.y < 0.85: continue
			l.append(r.position)
	var notes := []
	for c in l:
		var bon := 0
		var plat := 0.0
		for i in 48:
			var q: Vector3 = c + Vector3(cos(i * 2.399963), 0, sin(i * 2.399963)) * R * sqrt((i + 0.5) / 48.0)
			var r := ss.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 2.2, q + Vector3.DOWN * 2.5, 1))
			if r.is_empty() or r.normal.y < 0.8 or absf(r.position.y - c.y) > 1.1 or m.eau_a(r.position) > r.position.y - 0.1: continue
			bon += 1
			plat += absf(r.position.y - c.y)
		notes.append([bon / 48.0 - 0.10 * plat / 48.0, c])
	notes.sort_custom(func(a, b): return a[0] > b[0])
	var pris := []
	for x in notes:
		if x[0] < 0.72: break
		if pris.any(func(y): return y[1].distance_to(x[1]) < 16.0): continue
		pris.append(x)
		if pris.size() >= 16: break
	print("== %s" % nom)
	for x in pris: print("   %.2f  (%.1f, %.2f, %.1f)" % [x[0], x[1].x, x[1].y, x[1].z])


# --places <lieu>:<rayon> : sur tout le lieu, les ronds de ce rayon les plus plats, sans rien dessus
func grille(m, nom: String, r0: float) -> void:
	var ss: PhysicsDirectSpaceState3D = m.heros.get_world_3d().direct_space_state
	var c: Array = m.infos["carte"]
	var l := []
	var x := float(c[0])
	while x < float(c[2]):
		var z := float(c[1])
		while z < float(c[3]):
			var ha := 60.0
			var o := ss.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, ha, z), Vector3(x, -20, z), 1))
			if not o.is_empty() and o.normal.y > 0.9:
				var y0: float = o.position.y; var lo := y0; var hi := y0; var ok := true
				for i in 40:
					var q := Vector3(x, y0, z) + Vector3(cos(i * 2.399963), 0, sin(i * 2.399963)) * r0 * sqrt((i + 0.5) / 40.0)
					var s := ss.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 5.0, q + Vector3.DOWN * 3.0, 1))
					if s.is_empty() or s.normal.y < 0.86 or absf(s.position.y - y0) > 1.6 or m.eau_a(s.position) > s.position.y - 0.1: ok = false; break
					lo = minf(lo, s.position.y); hi = maxf(hi, s.position.y)
				if ok: l.append([hi - lo, Vector3(x, y0, z)])
			z += 2.0
		x += 2.0
	l.sort_custom(func(a, b): return a[0] < b[0])
	var pris := []
	for q in l:
		if pris.any(func(y): return y[1].distance_to(q[1]) < 2.0 * r0): continue
		pris.append(q)
		if pris.size() >= 28: break
	print("== %s, rayon %.1f" % [nom, r0])
	for q in pris: print("   écart %.2f  (%.0f, %.2f, %.0f)" % [q[0], q[1].x, q[1].y, q[1].z])
