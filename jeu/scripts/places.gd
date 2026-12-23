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
