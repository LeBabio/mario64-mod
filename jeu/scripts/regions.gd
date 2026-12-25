class_name Regions
# Un grand pays peut en contenir un plus petit, qui garde son nom, ses éclats, ses perles et sa musique : les Collines, dans l'ouest du Grand Pays.
# Un objet du fichier dit « lieu: collines » quand il est de là ; la frontière est dans infos["regions"] (outils/grandpays.py).
const DANS := {"collines": "grandpays"}

static func pays(n: String) -> String: return DANS.get(n, n)                    # le lieu qu'on charge vraiment
static func toutes(n: String) -> Array: return [n] + DANS.keys().filter(func(k): return DANS[k] == n)
static func de(o: Dictionary, n: String) -> bool: return o.get("lieu", pays(n)) == n      # cette chose est-elle de la région n ?

static var _bords := {}
static func a(infos: Dictionary, nom: String, p: Vector3) -> String:            # dans quelle région est ce point ?
	for r in infos.get("regions", {}):
		if not _bords.has(r):
			var l := PackedVector2Array()
			for q in infos["regions"][r]["bord"]: l.append(Vector2(q[0], q[1]))
			_bords[r] = l
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), _bords[r]): return r
	return nom
