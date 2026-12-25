class_name ObjetsQ
# Les gardiens des couleurs, et ce qu'il faut faire avant de les rencontrer (docs/lot4.md, 4.3).
# Le vert : trois terriers où le Roi des taches a caché ce qu'il aime. Le rouge : la Mine dans le noir, ses lampes, et Fusain devant la forge.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"terrier": return [TerrierNoir, TerrierBouche, TerrierVoleuse][int(o["id"])].new(monde, o)
		"empreintes": return Empreintes.new(monde, o)
		"lampe_mine": return LampeMine.new(monde, o)
		"foyer": return Foyer.new(monde)
	return null

static func au_sol(monde, p: Vector3) -> Vector3:
	var s := ObjetsH.sol(monde, p, 3.0, 8.0)
	return p if s == Vector3.INF else s
static func forge() -> bool: return Jeu.fait("soufflets") or Jeu.pigment("rouge")      # rallumée ?
static func terriers() -> int: return range(3).filter(func(i): return Jeu.fait("terrier_%d" % i)).size()
const TRESORS := ["la pelote", "le crayon mâchouillé", "la pantoufle"]

# ---------------------------------------------------------------- ce que le Roi a caché
static func tresor(k: int) -> Node3D:
	var n := Node3D.new()
	match k:
		0:                                               # la pelote : de la laine, et un bout qui traîne
			var l := Formes.matiere(Color("e8a24a")); var f := Formes.matiere(Color("c97f2c"))
			Formes.pose(n, Formes.boule(0.30, 18), l, Vector3(0, 0.30, 0))
			for i in 6:
				var t := TorusMesh.new()
				t.inner_radius = 0.272; t.outer_radius = 0.322; t.rings = 26; t.ring_segments = 7
				Formes.pose(n, t, f if i % 2 else l, Vector3(0, 0.30, 0), Vector3.ONE, Vector3(0.5 * i, 1.1 * i, 0.7 * i))
			for i in 7: Formes.pose(n, Formes.gelule(0.022, 0.16), l, Vector3(0.26 + 0.09 * i, 0.03, 0.07 * sin(i * 1.4)), Vector3.ONE, Vector3(0, 0.5 * cos(i * 1.4), PI / 2))
		1:                                               # le crayon qui l'a dessiné, tout mâchouillé
			var c := Formes.matiere(Color("4f9bd0")); var b := Formes.matiere(Color("ecc894"))
			var x := Formes.noeud(n, Vector3(0, 0.10, 0))
			x.rotation = Vector3(0, 0, PI / 2 - 0.10)
			Formes.pose(x, Formes.cylindre(0.085, 0.085, 0.62, 6), c, Vector3(0, 0.05, 0))
			Formes.pose(x, Formes.cylindre(0.085, 0.018, 0.17, 6), b, Vector3(0, 0.445, 0))
			Formes.pose(x, Formes.cylindre(0.018, 0.0, 0.05, 6), Formes.matiere(Color("3a3a42")), Vector3(0, 0.55, 0))
			for i in 5: Formes.pose(x, Formes.boule(0.045, 7), b, Vector3(0.07 * cos(i * 2.4), -0.22 + 0.07 * i, 0.07 * sin(i * 2.4)), Vector3(1, 0.6, 1))
		2:                                               # la pantoufle de Garance, celle qu'elle cherche depuis des années
			var r := Formes.matiere(Color("c9546a")); var d := Formes.matiere(Color("f3ddc4"))
			Formes.pose(n, Formes.gelule(0.17, 0.66), d, Vector3(0, 0.05, 0), Vector3(1, 1, 0.34), Vector3(PI / 2, 0, 0))
			Formes.pose(n, Formes.boule(0.20, 16), r, Vector3(0, 0.12, 0.13), Vector3(0.92, 0.78, 1.15))
			Formes.pose(n, Formes.boule(0.075, 10), d, Vector3(0, 0.29, 0.13))
	return n

static func trouve(monde, k: int) -> void:
	if Jeu.fait("terrier_%d" % k): return
	Jeu.faire("terrier_%d" % k)
	Jeu.son("retrouve")
	Jeu.sauver()
	monde.histoire.terrier_vide.call_deferred(k)

# un trésor sorti de son trou : il roule un peu, puis on le ramasse
class Tresor extends Node3D:
	var monde
	var k := 0
	var vers := Vector3.ZERO
	var t := 0.0
	var _dep := Vector3.ZERO
	func _init(w, i: int, a: Vector3) -> void: monde = w; k = i; vers = a
	func _ready() -> void:
		add_to_group("tresors")
		_dep = global_position
		add_child(ObjetsQ.tresor(k))
		scale = Vector3.ONE * 1.5
	func _physics_process(dt: float) -> void:
		t += dt
		var u := minf(1.0, t / 0.8)
		var p := _dep.lerp(vers, u)
		p.y += 1.3 * sin(PI * u)
		global_position = p
		rotation.y += (6.0 * (1.0 - u) + 0.9) * dt
		if u < 1.0: return
		if fmod(t, 0.5) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color("ffe9a8"), 3, 1.6, 0.05, 0.7)
		if global_position.distance_to(monde.heros.global_position) < 1.5 and not monde.histoire.scene:
			set_physics_process(false); visible = false
			ObjetsQ.trouve(monde, k); queue_free()

# ---------------------------------------------------------------- un terrier (la butte est sculptée par collines.py, « terrier » ; ici, sa bouche et ce qui s'y passe)
class Terrier extends Node3D:
	var monde
	var o: Dictionary
	var k := 0
	var vide := false
	var t := 0.0
	var ombre: MeshInstance3D
	var _dit := false
	func _init(w, d: Dictionary) -> void: monde = w; o = d; k = int(d["id"])
	func _ready() -> void:
		add_to_group("terriers")
		vide = Jeu.fait("terrier_%d" % k) or Jeu.fait("roi") or Jeu.pigment("vert")
		construit()
	func construit() -> void: pass
	func bouche(d := 0.0, y := 0.0) -> Vector3: return global_position + global_basis.z.normalized() * (1.95 + d) + Vector3.UP * y      # devant le trou
	func pres() -> float: return Vector2(monde.heros.global_position.x - bouche().x, monde.heros.global_position.z - bouche().z).length()
	func sort_tresor() -> void:
		vide = true
		var x := Tresor.new(monde, k, ObjetsQ.au_sol(monde, bouche(2.3)))
		x.position = bouche(-0.5, 0.5)
		monde.lieu.add_child(x)
	func mot(s: String) -> void:                          # la première fois qu'on s'approche
		if _dit or pres() > 4.6 or monde.histoire.scene or monde.occupe: return
		_dit = true
		Jeu.message.emit(s, 4.5)

# --- 1. le terrier noir : on n'y voit rien, et ça bouge. Du jaune devant la bouche, et la lumière entre
class TerrierNoir extends Terrier:
	var yeux := []
	var _seuil := []
	var lampe: OmniLight3D
	func construit() -> void:
		if vide: return
		var m := Formes.matiere(Color("fff3c8"), 1.0, false)
		m.set_shader_parameter("vivant", 1.0)
		for i in 4:
			var x := Formes.pose(self, Formes.boule(0.055, 8), m, Vector3([-0.42, -0.22, 0.18, 0.38][i], [0.62, 0.64, 0.42, 0.40][i], 1.30), Vector3(1, 1.3, 0.5))
			x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			yeux.append(x)
	func _physics_process(dt: float) -> void:
		if vide: return
		t += dt
		for i in 4: yeux[i].scale.y = 0.08 if fmod(t + (i / 2) * 1.7, 3.4) < 0.14 else 1.3
		mot("Il fait tout noir, là-dedans. Et quelque chose cligne des yeux...")
		if pres() > 9.0: return
		if _seuil.is_empty(): for q in [0.5, 1.2, 2.0, 2.8]: _seuil.append(ObjetsQ.au_sol(monde, bouche(q)))      # (le vrai sol : il peut monter ou descendre devant l'entrée)
		for p in _seuil:
			if monde.trace.fraiche(p) == "jaune": _allume(); return
	func _allume() -> void:
		vide = true
		for x in yeux: x.visible = false
		lampe = OmniLight3D.new()
		lampe.light_color = Color(1.0, 0.86, 0.45); lampe.omni_range = 5.0; lampe.light_energy = 0.0
		lampe.position = Vector3(0, 0.8, 0.9)
		add_child(lampe)
		create_tween().tween_property(lampe, "light_energy", 3.0, 0.5)
		Jeu.son("eclat", 1.3, 0.6)
		Jeu.message.emit("La lumière entre ! Il y avait du monde là-dedans !", 3.0)
		for s in [-1.0, 1.0]:                             # deux petites violettes : elles avaient trouvé un coin sombre
			var x := Objets.Tache.new(monde, "violet")
			x.position = bouche(0.9, 0.7) + global_basis.x.normalized() * 1.5 * s
			monde.lieu.add_child(x)
			x.vy = 6.0
			Formes.particules(monde.lieu, x.position, Color("7a62c9"), 14, 5.0, 0.12)
		Jeu.son("splotch", 1.2)
		await get_tree().create_timer(0.7).timeout
		sort_tresor()

# --- 2. le terrier bouché : une grosse pierre ronde. Elle est bien trop lourde ; mais sur du bleu, elle glisse
class Pierre extends CharacterBody3D:
	const R := 0.98
	var monde
	var dir := Vector3.ZERO
	var v := 0.0
	var dessin: Node3D
	var _tremble := 0.0
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("frappable")
		collision_layer = 1; collision_mask = 1
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = R; s.height = 1.7
		c.shape = s; c.position.y = 0.95
		add_child(c)
		dessin = Formes.noeud(self)
		Formes.pose(dessin, Formes.boule(R, 20), Formes.matiere(Color("b9a992")), Vector3(0, 0.84, 0), Vector3(1.02, 0.94, 1.0), Vector3(0.2, 0.6, 0.1))
		for i in 5: Formes.pose(dessin, Formes.boule(0.30, 9), Formes.matiere(Color("8fb35a")), Vector3(0.62 * cos(i * 1.3), 1.42 - 0.05 * (i % 3), 0.62 * sin(i * 1.3)), Vector3(1.3, 0.42, 1.1))
	var rayon := R
	func frappe(genre: String, h) -> void:
		if genre != "pilon": pousse(h.avant())
	func bleu(p: Vector3) -> bool: return monde.trace.fraiche(p) == "bleu"
	func pousse(d: Vector3) -> void:
		if v > 1.0: return
		var a := Vector3(d.x, 0, d.z).normalized()
		if not (bleu(global_position) or bleu(global_position + a * 0.9) or bleu(global_position + a * 1.5)):
			if _tremble <= 0.0:
				_tremble = 0.6; Jeu.son("toc", 0.6, 0.6)
				Jeu.message.emit("Bien trop lourde ! Il faudrait que ça glisse, par terre...", 2.5)
			return
		dir = a; v = 7.5
		Jeu.son("frotte", 0.8, 0.8)
	func _physics_process(dt: float) -> void:
		_tremble = maxf(0.0, _tremble - dt)
		dessin.rotation.z = 0.05 * sin(_tremble * 40.0) * minf(1.0, _tremble * 4.0)
		var h: Heros = monde.heros
		var d: Vector3 = global_position - h.global_position
		var plat := Vector3(d.x, 0, d.z)
		if v <= 0.0:                                         # on peut aussi la pousser, en marchant contre elle
			if plat.length() < R + 0.62 and absf(d.y) < 1.2 and h.etat == Heros.E.SOL and h.v > 1.5 and h.avant().dot(plat.normalized()) > 0.6 and _tremble <= 0.0: pousse(h.avant())
			return
		v = move_toward(v, 7.5, 12.0 * dt) if bleu(global_position + dir * 0.7) or bleu(global_position) else move_toward(v, 0.0, 15.0 * dt)
		dessin.rotate(dir.cross(Vector3.DOWN).normalized(), v / R * dt * 0.35)
		velocity = Vector3(dir.x * v, -6.0, dir.z * v)
		move_and_slide()
		if is_on_wall() and get_wall_normal().dot(dir) < -0.5: v = 0.0; Jeu.son("pouf", 0.8, 0.7); Formes.poussiere(monde.lieu, global_position)

class TerrierBouche extends Terrier:
	var pierre: Pierre
	func construit() -> void:
		pierre = Pierre.new(monde)
		pierre.position = bouche(0.30) if not vide else bouche(1.0) + global_basis.x.normalized() * 3.2
		pierre.position = ObjetsQ.au_sol(monde, pierre.position)
		monde.lieu.add_child.call_deferred(pierre)
	func _physics_process(_dt: float) -> void:
		if vide or not pierre.is_inside_tree(): return
		mot("Une grosse pierre bouche ce terrier. Elle est ronde, et bien lourde.")
		if pierre.v <= 0.6 and Vector2(pierre.global_position.x - bouche(0.3).x, pierre.global_position.z - bouche(0.3).z).length() > 1.7:
			sort_tresor()
			Jeu.message.emit("Le terrier est ouvert !", 2.0)

# --- 3. la voleuse : une petite violette court d'un trou à l'autre avec la pantoufle sur la tête. Du jaune sur sa route, et elle n'ose plus passer
class TerrierVoleuse extends Terrier:
	var trous: Array = []
	var v: Voleuse
	func construit() -> void:
		trous = o["trous"].map(func(q): return Vector3(q[0], q[1], q[2]))
		if vide: return
		v = Voleuse.new(monde, self)
		monde.lieu.add_child.call_deferred(v)
	func bouche(d := 0.0, y := 0.0) -> Vector3: return global_position + global_basis.z.normalized() * d + Vector3.UP * y
	func _physics_process(_dt: float) -> void:
		if vide: return
		if pres() < 9.0 and not _dit: _dit = true; Jeu.message.emit("Une petite tache file d'un trou à l'autre... avec une pantoufle sur la tête !", 4.5)
	func rendu(p: Vector3) -> void:
		vide = true
		var x := Tresor.new(monde, k, ObjetsQ.au_sol(monde, p + (monde.heros.global_position - p).limit_length(1.6) * Vector3(1, 0, 1)))
		x.position = p + Vector3.UP * 0.9
		monde.lieu.add_child(x)

class Voleuse extends Node3D:
	const VITE := 7.8
	var monde
	var chez: TerrierVoleuse
	var peau: Corps
	var charge: Node3D
	var de := 0                                          # le trou d'où elle part, celui où elle va
	var vers := 1
	var mode := "trou"                                   # trou, guette, court, hesite, tremble
	var demi := 0                                        # ses demi-tours : au deuxième, elle est entre deux traits, et elle ne sait plus où aller
	var t := 0.0
	var age := 0.0
	var cap := 0.0
	var rayon := 0.55
	func _init(w, c) -> void: monde = w; chez = c
	func _ready() -> void:
		add_to_group("frappable"); add_to_group("cerclables"); add_to_group("voleuse")
		peau = Corps.new("tache", true)
		peau.scale = Vector3.ONE * 0.86
		add_child(peau)
		charge = Formes.noeud(self, Vector3(0, 0.74, 0))
		charge.add_child(ObjetsQ.tresor(2))
		charge.scale = Vector3.ONE * 1.25
		global_position = chez.trous[0]
		_cache()
	func _cache() -> void: mode = "trou"; t = 0.0; demi = 0; visible = false
	func jaune(p: Vector3) -> bool: return monde.trace.fraiche(p) == "jaune"
	func _physics_process(dt: float) -> void:
		age += dt; t += dt
		var h: Heros = monde.heros
		var loin: float = chez.global_position.distance_to(h.global_position)
		if loin > 34.0: return
		peau.vit(dt)
		match mode:
			"trou":
				if t > (0.8 if loin < 12.0 else 1.6): mode = "guette"; t = 0.0; visible = true; Jeu.son("pouf", 1.7, 0.4)
			"guette":                                       # la tête dépasse, elle regarde où l'on est
				global_position = chez.trous[de] + Vector3.DOWN * 0.42 * (1.0 - minf(1.0, t * 5.0))
				cap = rotate_toward(cap, atan2(h.global_position.x - global_position.x, h.global_position.z - global_position.z), 9.0 * dt)
				if t > 1.1 / Jeu.allure():
					var l := range(chez.trous.size()).filter(func(i): return i != de)
					l.sort_custom(func(a, b): return chez.trous[a].distance_to(h.global_position) > chez.trous[b].distance_to(h.global_position))
					vers = l[0] if randf() < 0.7 else l[-1]      # (plutôt celui où l'on n'est pas)
					mode = "court"; t = 0.0; Jeu.son("saut", 1.8, 0.35)
			"court":
				var but: Vector3 = chez.trous[vers]
				var d := (but - global_position) * Vector3(1, 0, 1)
				if d.length() < 0.35: de = vers; global_position = but; Jeu.son("pouf", 1.4, 0.4); _cache(); return
				var a := d.normalized()
				cap = atan2(a.x, a.z)
				if jaune(global_position + a * 1.0) or jaune(global_position + a * 0.6):
					demi += 1
					if demi > 1: _prise(); return
					mode = "hesite"; t = 0.0; Jeu.son("mal", 1.7, 0.4)
					var x := vers; vers = de; de = x
					return
				global_position += a * minf(d.length(), VITE * Jeu.allure() * dt)
				global_position = ObjetsQ.au_sol(monde, global_position)
				if fmod(t, 0.14) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.1, Color("8a7ad0"), 2, 1.6, 0.06, 0.3)
			"hesite":                                       # un trait jaune : elle n'ose pas. Puis elle fait demi-tour ; si c'est jaune aussi, elle est prise
				if t > 1.5:
					var a := ((chez.trous[vers] as Vector3) - global_position) * Vector3(1, 0, 1)
					a = a.normalized()
					if jaune(global_position + a * 1.0) or jaune(global_position + a * 0.6): _prise(); return
					mode = "court"; t = 0.0
			"tremble":
				if t > 0.9: _rend(true); return
		if mode in ["court", "hesite"] and jaune(global_position): _prise()
		rotation.y = cap
		var saut := absf(sin(age * 13.0)) if mode == "court" else 0.0
		peau.position = Vector3(0.05 * sin(age * 60.0) if mode in ["hesite", "tremble"] else 0.0, 0.14 * saut, 0)
		charge.position.y = 0.74 + 0.14 * saut + (0.07 * absf(sin(age * 13.0 + 0.8)) if mode == "court" else 0.0)
		peau.mine("humeur", -1.0 if mode in ["hesite", "tremble"] else 0.6)
	func _prise() -> void:
		if mode == "tremble": return
		mode = "tremble"; t = 0.0
		Jeu.son("mal", 1.4, 0.5)
	func au_cercle(k: String) -> void:
		if k == "jaune" and visible and mode != "guette": _prise()
	func frappe(genre: String, _h) -> void:              # la rattraper à la course et lui taper dessus : ça marche aussi
		if genre == "pilon" or mode in ["trou", "tremble"]: return
		_rend(false)
	func _rend(lumiere: bool) -> void:
		remove_from_group("frappable"); remove_from_group("cerclables")
		mode = "fini"; set_physics_process(false)
		Jeu.son("splotch", 1.2)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, Color("ffe28a") if lumiere else Color("8a7ad0"), 26, 6.0, 0.12)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.8, 3)
		chez.rendu(global_position)
		queue_free()

# ---------------------------------------------------------------- les traces de pattes : cinq par cinq, elles mènent aux terriers et chez le Roi
class Empreintes extends Node3D:
	var monde
	var o: Dictionary
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func _ready() -> void:
		await get_tree().physics_frame                   # (le sol doit être là)
		await get_tree().physics_frame
		if not is_inside_tree(): return
		var pts: Array = o["pts"]
		var l := []
		var reste := 0.0
		var pas := 0
		for i in pts.size() - 1:
			var a := Vector3(pts[i][0], 0, pts[i][1]); var b := Vector3(pts[i + 1][0], 0, pts[i + 1][1])
			var d := (b - a).normalized(); var n := d.cross(Vector3.UP)
			var s := reste
			while s < a.distance_to(b):
				var p: Vector3 = a + d * s + n * [0.42, -0.42, 0.0][pas % 3]      # à droite, à gauche, et la cinquième au milieu
				l.append([p, atan2(d.x, d.z)]); pas += 1; s += 0.62
			reste = s - a.distance_to(b)
		var formes := []
		for q in l:
			var r: Dictionary = monde.heros._rayon(Vector3(q[0].x, 60, q[0].z), Vector3(q[0].x, -10, q[0].z))
			if r.is_empty() or r.normal.y < 0.6: continue
			var base := Basis(Quaternion(Vector3.UP, r.normal)) * Basis(Vector3.UP, q[1])
			for c in [[0.0, 0.0, 1.0], [-0.15, 0.20, 0.42], [0.0, 0.25, 0.42], [0.15, 0.20, 0.42]]:       # le coussinet, et trois doigts
				formes.append(Transform3D(base.scaled_local(Vector3(c[2], 1.0, c[2])), r.position + base * Vector3(c[0], 0.0, c[1]) + r.normal * 0.012))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Formes.cylindre(0.17, 0.17, 0.012, 10)
		mm.instance_count = formes.size()
		for i in formes.size(): mm.set_instance_transform(i, global_transform.affine_inverse() * formes[i])
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = Formes.matiere(Color("3a2a4a"), 0.0, false)
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(x)

# ---------------------------------------------------------------- le Roi des taches : assis sur la source du vert, il ne se lève que pour ses trésors.
# Il est rouge : ni le jaune ni le bleu ne lui font rien. Du bleu sur du jaune, juste sous lui, c'est le premier vert du jeu, et il s'envole
class Roi extends CharacterBody3D:
	const LOIN := 19.0
	const SONNE := 2.8
	var monde
	var rayon := 1.7
	var peau: Corps
	var corps: Node3D
	var couronne: Node3D
	var etoiles: Node3D
	var mode := "dort"                       # dort, parle, vise, bond, pose, glisse, vole, sonne, ami
	var t := 0.0
	var vy := 0.0
	var vh := Vector3.ZERO
	var coups := 0
	var depart := Vector3.ZERO
	var cap := 0.0
	var bonds := 0                           # depuis la dernière fois qu'il s'est envolé
	var serie := 0                           # les bonds qu'il enchaîne
	var tour := 0.0
	var _vert := false
	var _dits := {}
	func _init(w, _o: Dictionary) -> void: monde = w
	func _ready() -> void:
		add_to_group("roi")
		add_to_group("frappable")
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 1.3
		c.shape = s
		c.position.y = 1.32
		add_child(c)
		depart = global_position
		cap = rotation.y
		corps = Formes.noeud(self)
		peau = Corps.new("roi", true)
		corps.add_child(peau)
		couronne = ObjetsH.couronne(peau)
		etoiles = Objets.etourdi(self, 3.4, 1.0)
		if Jeu.fait("roi") or Jeu.pigment("vert"): _ami()
		corps.scale = Vector3.ONE * _taille()
	func _exit_tree() -> void:
		if Trace.essai == "vert": Trace.essai = ""
	func _taille() -> float: return 1.9 if mode == "ami" else 3.4 - 0.35 * coups
	# la place où il se couche quand la source est rendue : à côté du bassin, avec ses trois trésors autour de lui
	func panier() -> Vector3: return ObjetsQ.au_sol(monde, depart + Vector3(5.2, 0.5, 3.6))
	func _ami() -> void:
		mode = "ami"
		remove_from_group("frappable")
		vh = Vector3.ZERO; vy = 0.0; tour = 0.0
		if Trace.essai == "vert": Trace.essai = ""
		global_position = panier(); cap = atan2(depart.x - global_position.x, depart.z + 9.0 - global_position.z)
		for i in 3:
			var n := ObjetsQ.tresor(i)
			monde.lieu.add_child.call_deferred(n)
			var a: float = cap + [-1.0, 0.75, 1.75][i]
			n.position = ObjetsQ.au_sol(monde, global_position + Vector3(sin(a), 0.4, cos(a)) * [1.55, 1.5, 1.6][i])
			n.position.y -= 0.05; n.rotation.y = i * 1.9; n.scale = Vector3.ONE * 1.35
	func commence() -> void:                 # après sa tirade
		mode = "vise"; t = 0.0; bonds = 0; serie = 0
		Trace.essai = "vert"                 # ici, le bleu posé sur du jaune donne du vert, même si l'on ne sait pas encore le faire
		if coups == 0: _dit("debut", "Le jaune, il s'en moque. Le bleu, il glisse dessus. Et les deux... l'un sur l'autre ?", 5.0)
	func _dit(k: String, s: String, d := 3.0) -> void:
		if _dits.has(k): return
		_dits[k] = true
		Jeu.message.emit(s, d)
	func vert_vu(_p: Vector3) -> void:       # (heros.gd : le mélange vient de se faire par terre)
		if _vert or mode in ["dort", "ami"]: return
		_vert = true
		Jeu.son("pigment", 1.5, 0.5)
		Jeu.message.emit("Du VERT ! Tu as fait du vert ! Vite, attire-le dessus !", 4.0)
	func _mouille(k: String) -> bool:        # y a-t-il de cette couleur, bien fraîche, là où il s'est posé ?
		for a in 10:
			if monde.trace.fraiche(global_position + Vector3(cos(TAU * a / 10), 0, sin(TAU * a / 10)) * [0.4, 1.0, 1.55][a % 3]) == k: return true
		return false
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 70.0: return
		t += dt
		peau.vit(dt)
		var e := _taille()
		var resp := 1.0 + 0.04 * sin(t * 3.0)
		var tasse := 1.0
		etoiles.visible = mode == "sonne"
		if etoiles.visible: etoiles.rotation.y += 4.0 * dt; etoiles.position.y = e * 0.98
		match mode:
			"dort":
				peau.mine("ouvert", 0.0)
				resp = 1.0 + 0.07 * sin(t * 1.6)
				if monde.parle() or h.etat != Heros.E.SOL: pass
				elif plat.length() < 11.0 and (not Jeu.fait("roi_vu") or ObjetsQ.terriers() == 3):
					peau.mine("ouvert", 1.0)
					mode = "parle"
					if ObjetsQ.terriers() == 3: monde.histoire.roi_defi(self)
					else: monde.histoire.roi_dort(self)
				elif plat.length() < 3.4:
					monde.ui.invite(self)
					if h.controle and Input.is_action_just_pressed("parler"): monde.histoire.parler("roi")
			"parle", "ami":
				if plat.length() < 14.0: cap = rotate_toward(cap, atan2(plat.x, plat.z), 3.0 * dt)
				if mode == "ami":
					peau.mine("sourire", 1.0)
					if plat.length() < 3.2 and absf(d.y) < 2.0 and not monde.parle():
						monde.ui.invite(self)
						if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.histoire.parler("roi")
			"vise":
				peau.mine("humeur", 1.0)
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 5.0 * dt)
				tasse = 1.0 - 0.22 * smoothstep(0.3, 0.9, t)
				if (h.global_position - depart).length() > LOIN:          # Ocre s'est sauvé : il se recouche sur sa source
					if t > 3.0:
						mode = "dort"; t = 0.0; coups = 0
						Trace.essai = ""
						global_position = depart
						Jeu.message.emit("Le Roi des taches se recouche sur la source, en grognant...", 3.0)
						Jeu.musique(monde.air())
				elif t > (0.35 if serie > 0 else maxf(0.6, 1.1 - 0.15 * coups)) / Jeu.allure(): _bondit(h)
			"bond":
				tasse = 1.12
				if is_on_floor() and t > 0.2: _tombe(h, plat, d)
			"pose":
				tasse = lerpf(0.65, 1.0, smoothstep(0.0, 0.5, t))
				if t > (0.12 if serie > 0 else 1.1): mode = "vise"; t = 0.0
			"glisse":                                       # sur du bleu : il fait de la luge, et il trouve ça drôle
				vh = vh.move_toward(Vector3.ZERO, 7.0 * dt)
				cap += 9.0 * dt
				tasse = 0.86
				if t > 1.3 or (global_position - depart).length() > 14.0: vh = Vector3.ZERO; mode = "pose"; t = 0.0
			"vole":                                         # les feuilles l'ont renvoyé en l'air
				tour += 9.0 * dt
				tasse = 1.1
				peau.mine("humeur", -1.0)
				if fmod(t, 0.1) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 1.6, Color("7fcf5a"), 3, 3.0, 0.12, 0.6)
				if is_on_floor() and t > 0.4:
					mode = "sonne"; t = 0.0; tour = 0.0
					Jeu.son("pilon", 0.55); monde.cam.secoue(0.45)
					Formes.poussiere(monde.lieu, global_position)
					Jeu.message.emit("%d / 3" % coups, 1.5)
			"sonne":
				tasse = 0.55 + 0.35 * smoothstep(0.0, 0.7, t) + 0.03 * sin(t * 12.0)
				peau.mine("humeur", -1.0)
				if t > SONNE: mode = "vise"; t = 0.0; bonds = 0; serie = 0
		vy = maxf(vy - 26.0 * dt, -28.0)
		if is_on_floor() and vy < 0.0 and mode not in ["bond", "vole"]: vy = -1.0
		velocity = vh + Vector3(0, vy, 0)
		move_and_slide()
		rotation.y = cap
		corps.rotation = Vector3(tour, 0, 0)
		corps.position.y = 0.0 if tour == 0.0 else e * 0.42 * (1.0 - cos(tour))      # (il tourne autour de son ventre, pas de ses pieds)
		corps.scale = corps.scale.lerp(Vector3(e / sqrt(tasse), e * tasse * resp, e / sqrt(tasse)), 1.0 - exp(-14.0 * dt))
		ObjetsH.anime_roi(peau, 0.0, t, 1.2 if mode in ["bond", "vole"] else 0.0, mode == "dort")
		if global_position.y < monde.fond: global_position = depart
		# le contact
		if mode in ["vise", "bond", "pose", "glisse"]:
			var gros := e * 0.42
			var haut := e * 0.80
			if plat.length() < gros + 0.35 and d.y > haut * 0.45 and d.y < haut + 0.7 and h.vy < -0.5 and h.etat in [Heros.E.AIR, Heros.E.PILON]:
				h._va(Heros.E.AIR)
				h.rebond()
				h.vh = plat.normalized() * 7.0 if plat.length() > 0.2 else h.avant() * 7.0
				_rien()
			elif plat.length() < gros + 0.25 and d.y < haut * 0.45 and d.y > -0.5: h.blesser(global_position)
	func _bondit(h: Heros) -> void:
		mode = "bond"; t = 0.0
		if serie == 0: serie = [1, 2, 3][mini(coups, 2)]                # un bond, puis deux d'affilée, puis trois
		serie -= 1
		var but := h.global_position + h.vh * 0.25
		but = depart + (but - depart).limit_length(12.5)
		vy = 15.5
		vh = Vector3(but.x - global_position.x, 0, but.z - global_position.z) / (2.0 * vy / 26.0)
		vh = vh.limit_length(13.0)
		Jeu.son("saut", 0.5)
	func _tombe(h: Heros, plat: Vector3, d: Vector3) -> void:
		var elan := vh
		vh = Vector3.ZERO; t = 0.0
		bonds += 1
		if _mouille("vert"): _s_envole(); return
		Jeu.son("pilon", 0.7)
		monde.cam.secoue(0.35)
		Formes.particules(monde.lieu, global_position, Color("c2372a"), 20, 7.0, 0.15)
		if _mouille("bleu"):
			mode = "glisse"; serie = 0
			vh = (elan if elan.length() > 2.0 else plat).normalized() * 9.0
			Jeu.son("frotte", 0.7, 0.8)
			_dit("bleu", "Il glisse sur le bleu... et ça le fait rire ! Le bleu tout seul ne suffit pas.")
			return
		mode = "pose"
		if _mouille("jaune"): _dit("jaune", "Le jaune ? Il s'en moque. Mais si tu mettais du bleu par-dessus...")
		if plat.length() < 3.4 and absf(d.y) < 0.8 and h.is_on_floor(): h.blesser(global_position)
		elif coups > 0 and serie == 0: monde.lieu.add_child(Anneau.new(monde, global_position))
		if bonds % 5 == 4:                                   # de quoi continuer, si les bocaux sont vides
			for k in ["jaune", "bleu"]: Objets.jeter_gouttes(monde, global_position + Vector3.UP * 2.0, 2, k)
			_dits.erase("jaune"); _dits.erase("aide")
			_dit("aide", "Du vert par terre, et il est au-dessus ? Attire-le : il saute toujours vers toi !" if _vert else "Du jaune par terre... et du bleu par-dessus, avant que ça sèche !", 4.0)
	func _s_envole() -> void:
		coups += 1; serie = 0; bonds = 0
		mode = "vole"; t = 0.0; tour = 0.01
		vy = 24.0 if coups < 3 else 40.0
		Jeu.son("boing", 0.55); Jeu.son("splotch", 0.6)
		monde.cam.secoue(0.4)
		monde.trace.effacer(global_position, 2.6, true)            # (les feuilles s'en vont avec lui : il faudra en refaire)
		for c in [Color("7fcf5a"), Color("4fae3a"), Color("c8ec9a")]: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, c, 16, 9.0, 0.2, 1.0)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 1.0, 4)
		if coups >= 3:
			Jeu.faire("roi")
			remove_from_group("frappable")
			monde.histoire.roi_battu(self)
	func _rien() -> void:
		Jeu.son("chute", 0.7)
		Jeu.message.emit("Il ne sent rien ! C'est comme taper sur un oreiller", 2.5)
	func frappe(genre: String, _h) -> void:
		if genre != "pilon" and mode not in ["vole", "sonne", "ami"]: _rien()

# un anneau d'encre qui court au ras du sol : on saute par-dessus
class Anneau extends Node3D:
	var monde
	var r := 1.6
	var m: MeshInstance3D
	var _fait := false
	func _init(w, p: Vector3) -> void: monde = w; position = p
	func _ready() -> void:
		var t := TorusMesh.new()
		t.inner_radius = 0.93; t.outer_radius = 1.0; t.rings = 48; t.ring_segments = 6
		m = Formes.pose(self, t, Formes.matiere(Color("c2372a")), Vector3(0, 0.12, 0))
	func _physics_process(dt: float) -> void:
		r += 8.5 * Jeu.allure() * dt
		m.scale = Vector3(r, 2.6 * (1.0 - 0.5 * r / 9.0), r)
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if not _fait and absf(Vector2(d.x, d.z).length() - r) < 0.45 and absf(d.y) < 0.45 and h.is_on_floor(): _fait = true; h.blesser(global_position)
		if r > 9.0: queue_free()

# ---------------------------------------------------------------- le rouge : les lampes de la Mine. Du jaune au pied, et la mèche prend pour de bon
class LampeMine extends StaticBody3D:
	const TEINTE := Color("ffd08a")
	var monde
	var id := 0
	var allumee := false
	var taille := 0.8
	var rayon := 0.35
	var lampe: ShaderMaterial
	var jour: OmniLight3D
	var halo: MeshInstance3D
	var _f := 0.0
	func _init(w, o: Dictionary) -> void: monde = w; id = int(o["id"]); allumee = o.get("allumee", false)
	func cle() -> String: return "lampe_mine_%d" % id
	func _ready() -> void:
		add_to_group("lampes_mine")
		add_to_group("frappable")
		collision_layer = 1; collision_mask = 0
		set_meta("matiere", "metal")
		var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.2 * taille; s.height = 3.0 * taille; c.shape = s; c.position.y = 1.5 * taille; add_child(c)
		var m := Corps.new("lanterne")
		add_child(m)
		m.scale = Vector3.ONE * taille; m.rotation.y = position.x * 1.7
		var haut := 0.0
		for q in m.find_children("*", "MeshInstance3D", true, false):
			haut = maxf(haut, q.get_aabb().end.y)
			for i in q.mesh.get_surface_count():
				var x: Material = q.get_active_material(i)
				if x is ShaderMaterial and x.get_shader_parameter("lueur") != null and float(x.get_shader_parameter("lueur")) > 1.0: lampe = x
		jour = OmniLight3D.new()
		jour.light_color = TEINTE; jour.omni_range = 11.0; jour.omni_attenuation = 0.9; jour.shadow_enabled = false
		jour.distance_fade_enabled = true; jour.distance_fade_begin = 55.0; jour.distance_fade_length = 15.0
		add_child(jour)
		jour.position.y = 2.6
		halo = MeshInstance3D.new()
		var q := QuadMesh.new(); q.size = Vector2.ONE * 2.6; halo.mesh = q
		var h := ShaderMaterial.new(); h.shader = preload("res://shaders/halo.gdshader"); h.set_shader_parameter("flaque", false)
		halo.material_override = h; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position.y = haut * 0.80 * taille
		add_child(halo)
		if Jeu.fait(cle()) or ObjetsQ.forge(): allumee = true
		_f = 1.0 if allumee else 0.0
		_montre()
	func _montre() -> void:
		if lampe: lampe.set_shader_parameter("lueur", 1.6 * _f)
		jour.light_energy = 6.0 * _f; jour.visible = _f > 0.01
		halo.visible = _f > 0.01
		(halo.material_override as ShaderMaterial).set_shader_parameter("force", 0.55 * _f)
	func allume(seule := true) -> void:
		if allumee: return
		allumee = true
		Jeu.son("lampe", randf_range(0.95, 1.1), 0.8 if seule else 0.4)
		Formes.particules(monde.lieu, halo.global_position, TEINTE, 12, 2.6, 0.07, 0.6, true)
		if not seule: return
		Jeu.faire(cle())
		if not Jeu.fait("lampe_mine"): Jeu.faire("lampe_mine"); Jeu.message.emit("La mèche a pris. Cette lampe-là ne s'éteindra plus !", 3.0)
	func _physics_process(dt: float) -> void:
		if allumee and _f < 1.0: _f = minf(1.0, _f + 2.5 * dt); _montre()
		if allumee or (Engine.get_physics_frames() + id * 2) % 6: return
		if monde.heros.global_position.distance_to(global_position) > 12.0: return
		for k in 13:
			var p := global_position + (Vector3.ZERO if k == 0 else Vector3(cos(k * 1.047), 0, sin(k * 1.047)) * (0.6 if k < 7 else 1.15))
			if monde.trace.ici(p) == "jaune" and monde.trace.force(p) > 0.0: allume(); return
	func frappe(_genre: String, h) -> void:              # un coup de pinceau jaune fait aussi l'affaire
		if not allumee and h.couleur == "jaune" and h.depense(1.0): allume()
	func coeur() -> Vector3: return global_position + Vector3.UP * 1.0

# quand la forge se rallume, les lampes prennent l'une après l'autre, de la forge jusqu'à l'entrée
static func toutes_les_lampes(monde) -> void:
	var l: Array = monde.get_tree().get_nodes_in_group("lampes_mine")
	l.sort_custom(func(a, b): return a.global_position.z < b.global_position.z)
	for x in l:
		if not is_instance_valid(x): return
		if not x.allumee: x.allume(false); await monde.get_tree().create_timer(0.02 if Jeu.vite else 0.16).timeout

# la gueule de la forge : un trou noir, puis le premier feu du jeu (il garde sa vraie couleur, comme un pigment)
class Foyer extends Node3D:
	var monde
	var trou: Node3D
	var flammes: Node3D
	var jour: OmniLight3D
	var _f := 0.0
	var age := 0.0
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("foyer")
		var noir := Formes.matiere(Color("17131c"), 0.0, false); noir.set_shader_parameter("vivant", 1.0)
		trou = Formes.noeud(self, Vector3(0, 0, 0.0))
		Formes.pose(trou, Formes.cylindre(1.68, 1.68, 0.10, 34), noir, Vector3(0, 2.2, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var b := BoxMesh.new(); b.size = Vector3(3.36, 1.5, 0.10); Formes.pose(trou, b, noir, Vector3(0, 1.45, 0))
		flammes = Formes.noeud(self, Vector3(0, 0.72, 0.12))
		for i in 7:
			var m := Formes.matiere([Color("ec4a34"), Color("ffc93a"), Color("f58a2a")][i % 3], 1.0, false)
			m.set_shader_parameter("vivant", 2.0)
			Formes.pose(flammes, Formes.tour([Vector2(0.0, 0.0), Vector2(0.30, 0.20), Vector2(0.22, 0.55), Vector2(0.0, 1.15)], 10), m, Vector3(-1.2 + 0.4 * i, 0, 0.06 * (i % 3)), Vector3(1.25, [1.7, 2.3, 2.0][i % 3], 0.5))
		jour = OmniLight3D.new()
		jour.light_color = Color("ff8a48"); jour.set_meta("vraie", jour.light_color)      # (une vraie lumière rouge, même si le monde ne connaît pas encore cette couleur)
		jour.omni_range = 22.0; jour.shadow_enabled = false
		jour.distance_fade_enabled = true; jour.distance_fade_begin = 55.0; jour.distance_fade_length = 15.0
		add_child(jour); jour.position = Vector3(0, 3.0, 1.0)
		_f = 1.0 if ObjetsQ.forge() else 0.0
		_montre()
	func _montre() -> void:
		trou.visible = _f < 0.5
		flammes.visible = _f > 0.0
		flammes.scale = Vector3(1, maxf(0.01, _f), 1)
	func _process(dt: float) -> void:
		age += dt
		if _f < 1.0:
			jour.light_energy = 0.0; jour.visible = false
			if not ObjetsQ.forge(): return
			_f = minf(1.0, _f + 1.4 * dt); _montre()
		jour.visible = true
		jour.light_energy = 5.0 * _f * (0.94 + 0.06 * sin(age * 7.0) * sin(age * 3.1))
		for i in flammes.get_child_count():
			var x: Node3D = flammes.get_child(i)
			x.scale.y = [1.7, 2.3, 2.0][i % 3] * (0.88 + 0.16 * sin(age * (6.0 + i) + i * 1.7))
			x.rotation.z = 0.10 * sin(age * 4.3 + i * 2.1)
