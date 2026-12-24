class_name ObjetsB
# Ce qui se cache dans les maisons et dans les coins : les croquis perdus, les choses qu'on regarde de près, les stores qui font rebondir,
# le rayon qui glisse.

# les croquis perdus de Garance : un nom, et ce que Plume en dit
const CROQUIS := [
	["Le chien à cinq pattes", "Le tout premier. Elle l'a recommencé cent fois, celui-là. Et elle l'a barré cent fois."],
	["La chambre", "Une chambre d'enfant. Il y a déjà les deux lits, mais il manque les enfants."],
	["Le poisson du puits", "Il est énorme, et il tient dans un puits. Elle ne savait pas encore mesurer. Enfin, j'espère."],
	["Le manteau gris", "Un manteau, sans personne dedans. Et pas une seule couleur dans la marge."],
	["La Galerie vide", "Rien que des cadres vides. C'est joli, une maison pour des choses qui n'existent pas encore."],
	["La maison à l'endroit", "La même maison, dans le bon sens. Elle a dû accrocher l'autre à l'envers."],
	["Le jardin, vu du ciel", "Tiens, c'est le jardin. Vu de haut. De très haut. Qui l'a dessiné, à ton avis ?"],
	["L'arche sous l'étang", "Une arche. Dans la marge : « personne n'ira la chercher là »."],
	["Les aiguilles du clocher", "Elle a dessiné toutes les heures, sauf une. Minuit, on dirait."],
	["Deux clochers", "Un à l'endroit, un à l'envers. Et un petit bonhomme entre les deux."],
	["Le vent du lac", "Comment on dessine le vent ? Elle a mis trois traits, et ça marche."],
	["La barque", "Une barque avec deux rames. Une grande et une petite."],
]

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"croquis": return Croquis.new(monde, o)
		"curieux": return Curieux.new(monde, o)
		"store": return Store.new(monde, o)
		"rayon": return Rayon.new(monde, o)
	return null

static func croquis_trouves() -> int: return Jeu.partie["croquis"].size()
static func a_croquis(i: int) -> bool: return Jeu.partie["croquis"].any(func(x): return int(x) == i)

# ---------------------------------------------------------------- un croquis perdu : une feuille qui flotte, un peu cornée
class Croquis extends Node3D:
	static var forme: ArrayMesh
	var monde
	var id := 0
	var m: MeshInstance3D
	var age := randf() * 5.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		id = int(d["id"])
	func _ready() -> void:
		add_to_group("croquis")
		var pris := ObjetsB.a_croquis(id)
		if pris: visible = false; set_physics_process(false); return
		if forme == null: forme = _feuille(0.62, 0.8)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/toile.gdshader")
		mat.set_shader_parameter("image", load("res://assets/croquis/c_%d.png" % id))
		m = Formes.pose(self, forme, mat)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.94, 0.8)
		l.light_energy = 0.9
		l.omni_range = 3.0
		add_child(l)
	static func _feuille(l: float, h: float) -> ArrayMesh:              # la page ondule, les deux coins du bas rebiquent
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 9:
			for i in 7:
				var u := i / 6.0; var v := j / 8.0
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3((u - 0.5) * l, (0.5 - v) * h, 0.05 * sin(v * 5.0) + 0.16 * pow(v, 4.0) * pow(absf(u - 0.5) * 2.0, 2.0)))
		for j in 8:
			for i in 6:
				var a := j * 7 + i
				for k in [a, a + 1, a + 8, a, a + 8, a + 7]: st.add_index(k)
		st.generate_normals()
		return st.commit()
	func _physics_process(dt: float) -> void:
		age += dt
		m.rotation = Vector3(0.10 * sin(age * 1.3), age * 1.1, 0.12 * sin(age * 0.9))
		m.position.y = 0.10 * sin(age * 1.7)
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if absf(d.y) < 1.4 and Vector2(d.x, d.z).length() < 1.0 and not monde.occupe and not monde.histoire.scene:
			set_physics_process(false)
			Formes.particules(monde.lieu, global_position, Color("fbf6ec"), 22, 5.0, 0.14)
			Jeu.son("miroir", 1.25)
			Jeu.partie["croquis"].append(id)
			Jeu.sauver()
			Jeu.compte_change.emit()
			monde.histoire.croquis(id)
			queue_free()

# ---------------------------------------------------------------- une chose curieuse : on s'approche, on la regarde, on lit
class Curieux extends Node3D:
	var monde
	var o: Dictionary
	var page := 0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _physics_process(_dt: float) -> void:
		if o.has("sauf") and monde.vrai(o["sauf"]): set_physics_process(false); return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if absf(d.y + 0.6) > 1.6 or Vector2(d.x, d.z).length() > float(o.get("portee", 1.75)) or monde.occupe or monde.histoire.scene: return
		var vue := -Vector2(d.x, d.z).normalized()
		if Vector2(d.x, d.z).length() > 0.8 and vue.dot(Vector2(h.avant().x, h.avant().z)) < 0.2: return
		monde.ui.invite(self, "regarder")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			var qui: String = o.get("qui", "")
			if o.has("son"): Jeu.son(o["son"])
			if o.has("soin"): h.soigne()
			monde.histoire.dit(o["texte"].map(func(t): return [qui if Jeu.fait("plume") else "", t]))

# ---------------------------------------------------------------- le store d'une boutique : une toile bien tendue, on rebondit jusqu'au toit
class Store extends StaticBody3D:
	const FORCE := 15.6                    # (assez pour passer la gouttière)
	var monde
	var o: Dictionary
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		set_meta("matiere", "toile")
		set_meta("rebond", FORCE)
		var p: float = o["prof"]
		var c := CollisionShape3D.new()
		var f := ConvexPolygonShape3D.new()                    # la pente de la toile, 0,55 plus basse au bord
		var pts := PackedVector3Array()
		for x in [-0.5, 0.5]:
			for q in [[0.0, 0.06], [p, -0.49], [p, -0.62], [0.0, -0.14]]: pts.append(Vector3(x * float(o["l"]), q[1], q[0]))
		f.points = pts
		c.shape = f
		add_child(c)

# ---------------------------------------------------------------- chez Safran : un livre brille ; un coup de pinceau, et tout le rayon glisse
class Rayon extends Node3D:                    # (le rayon lui-même est un bâti mobile, nommé « rayon » : voir outils/maisons.py)
	var monde
	var o: Dictionary
	var rayon := 0.55
	var livre: MeshInstance3D
	var age := 0.0
	var _meuble: Node3D
	var _d := Vector3.ZERO
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		livre = Formes.pose(self, Formes.boite(Vector3(0.17, 0.46, 0.34)), Formes.matiere(Color("f4c83a"), 0.35))
		for x in monde.lieu.get_children(): if x is Mobile and x.m.get("cle", "") == "rayon": _meuble = x
		_d = position - _meuble._p0
		if not Jeu.fait("rayon"): add_to_group("frappable")
	func _process(dt: float) -> void:
		age += dt
		global_position = _meuble.global_position + _d
		livre.position.z = -0.12 if Jeu.fait("rayon") else 0.02 * sin(age * 3.0)
	func frappe(_genre: String, _h) -> void:
		remove_from_group("frappable")
		Jeu.faire("rayon")
		Jeu.son("porte", 0.8)
		Jeu.son("gomme", 0.7, 0.5)
		monde.cam.secoue(0.25)
		await get_tree().create_timer(0.05 if Jeu.vite else 1.7).timeout
		if not is_inside_tree(): return
		Jeu.son("carillon")
		monde.poser_genre("croquis")
