extends Node
# --pose <lieu> <dossier> : toute la géométrie qu'on voit, chose par chose avec son code, pour outils/pose.py
# (qui cherche ce qui est à moitié dans le sol, ce qui flotte, ce qui clignote, et l'herbe qui passe au travers)
func sort(m, nom: String, dossier: String) -> void:
	var f := FileAccess.open(dossier + "/%s.pose" % nom, FileAccess.WRITE)
	var l := []; var herbe := []
	for x in m.lieu.find_children("*", "GeometryInstance3D", true, false):
		if not x.is_visible_in_tree(): continue
		if x is MultiMeshInstance3D:
			if x.is_in_group("herbes"):
				herbe.append([f.get_position(), x.multimesh.instance_count]); f.store_buffer(x.multimesh.buffer.to_byte_array())
			continue
		if not x is MeshInstance3D or x.mesh == null: continue
		var n: Node = x
		while n and not n.has_meta("code") and n != m.lieu: n = n.get_parent()
		var code: String = n.get_meta("code") if n and n.has_meta("code") else ""
		var quoi: String = (n.get_meta("decor") if n.has_meta("decor") else str(n.get_meta("genre", ""))) if code != "" else str(x.name)
		if code == "":                                   # sans code : une goutte, un oiseau, un reflet… ou un morceau d'un objet : le nom de celui qui l'a posé
			var q: Node = x
			while q and q != m.lieu and q.get_script() == null: q = q.get_parent()
			if q and q != m.lieu: quoi = "goutte" if q.is_in_group("gouttes") else str(q.get_script().resource_path.get_file().get_basename()) + "/" + str(q.get_groups()[0] if q.get_groups().size() else q.name).rstrip("0123456789").replace("@", "")
		for s in x.mesh.get_surface_count():
			if x.mesh is ArrayMesh and x.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: continue
			var mat: Material = x.get_active_material(s)
			var sh: String = mat.shader.resource_path.get_file() if mat is ShaderMaterial and mat.shader else ("clair" if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else "")
			if sh in ["clair", "eau.gdshader", "ciel.gdshader"]: continue
			var a: Array = x.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = x.global_transform * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			if v.is_empty(): continue
			var i: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var coul: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var tex := ""
			if coul.is_empty() and mat is BaseMaterial3D: coul.resize(v.size()); coul.fill(mat.albedo_color)
			if mat is ShaderMaterial and mat.get_shader_parameter("image") is Texture2D: tex = mat.get_shader_parameter("image").resource_path.get_file().get_basename()
			l.append({"code": code, "quoi": quoi, "noeud": str(x.name), "shader": sh, "tex": tex, "v": f.get_position(), "nv": v.size(), "ni": i.size(), "nc": coul.size(), "cote": str(n.get_meta("cote")) if n and n.has_meta("cote") else "", "o": [n.global_position.x, n.global_position.y, n.global_position.z] if n is Node3D else [0, 0, 0]})
			f.store_buffer(v.to_byte_array()); f.store_buffer(i.to_byte_array()); f.store_buffer(coul.to_byte_array())
	f.close()
	var j := FileAccess.open(dossier + "/%s.pose.json" % nom, FileAccess.WRITE)
	j.store_string(JSON.stringify({"choses": l, "herbe": herbe}))
	print("      %s : %d maillages" % [nom, l.size()])
