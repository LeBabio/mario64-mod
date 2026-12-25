extends SceneTree
# Précalcule les versions allégées de chaque maillage (de loin, moins de triangles), avec l'éditeur Godot :
#   godot --headless --path jeu -s outils/lods.gd
# À relancer après chaque outil qui fabrique un lieu ou un personnage ;  « -- vallee » : ce lieu seulement.

func allege(t: Array) -> Dictionary:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, t)
	im.generate_lods(60.0, 25.0, [])
	var d := {}
	var avant: int = t[Mesh.ARRAY_INDEX].size()
	for i in im.get_surface_lod_count(0):
		var ix := im.get_surface_lod_indices(0, i)
		if ix.size() < avant * 0.7 and ix.size() >= 24:         # (inutile de garder deux versions presque pareilles)
			d[im.get_surface_lod_size(0, i)] = ix
			avant = ix.size()
	return d

func ecrire(chemin: String, d: Array) -> void:
	var b := var_to_bytes(d)
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_64(b.size())
	f.store_buffer(b.compress(FileAccess.COMPRESSION_DEFLATE))
	print(chemin.get_file(), " : ", d.size(), " maillages")

func _init() -> void:
	var demande := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at("res://assets/niveaux"):
		var n := f.get_basename()
		if not f.ends_with(".bin") or n.ends_with("_lods") or not (demande.is_empty() or demande.has(n)): continue
		var infos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % n))
		var o := FileAccess.get_file_as_bytes("res://assets/niveaux/%s.bin" % n).decompress(int(infos["taille"]), FileAccess.COMPRESSION_DEFLATE)
		var l := []
		for b in infos["batis"]:
			for s in b["surfaces"]: l.append(allege(Corps.tableaux_bati(s, o)) if s["tex"] not in ["eau"] and not infos.get("poupee", false) else {})
		ecrire("res://assets/niveaux/%s_lods.bin" % n, l)
	var loin := "res://assets/niveaux/loin/"
	var vues: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(loin + "index.json"))["maquettes"]
	for f in DirAccess.get_files_at(loin):               # les lieux vus de loin (après lointains.py) : « -- loin »
		var n := f.get_basename()
		if f.ends_with(".bin") and not n.ends_with("_lods") and (demande.is_empty() or demande.has("loin")):
			var l := [allege(Corps.tableaux_loin(loin, n, vues[n]))]
			print("   ", l[0].values().map(func(x): return x.size() / 3))
			ecrire(loin + n + "_lods.bin", l)
	if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has("persos"): quit(); return
	for f in DirAccess.get_files_at("res://assets/persos"):
		if not f.ends_with(".json"): continue
		var n := f.get_basename()
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/persos/" + f))
		var o := FileAccess.get_file_as_bytes("res://assets/persos/%s.bin" % n)
		ecrire("res://assets/persos/%s_lods.bin" % n, d["pieces"].map(func(p): return allege(Corps.tableaux(p, o))))
	quit()
