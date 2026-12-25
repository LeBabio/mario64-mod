class_name ObjetsG
# Les trois petites aventures de la Vallée du Miroir. Chaque miroir dort tant que la sienne n'est pas finie :
# le bois (des lampions à allumer au jaune, tous avant que le premier ne sèche), le belvédère (trois taches qui ont bu le tain du miroir),
# l'observatoire (un rayon de soleil à mener de miroir en miroir jusqu'à la lunette). Ensuite, il faut encore y monter, et taper dessus.
const PRETS := ["lampions_vallee", "tain_vallee", "rayon_vallee"]
const COPIEUSES := 3

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"lampion": return Lampion.new(monde, o)
		"lampions_arbre": return Guirlande.new(monde, o)
		"copieuse": return Copieuse.new(monde, o)
		"pivot": return Pivot.new(monde, o)
	return null

static func pret(i: int) -> bool: return Jeu.fait(PRETS[i]) or Jeu.a("miroirs", "vallee", i)
static func gueries() -> int: return COPIEUSES if pret(1) else range(COPIEUSES).filter(func(i): return Jeu.fait("copieuse_%d" % i)).size()
static func objectif() -> String:
	var n := Jeu.nombre("miroirs", "vallee")
	if n == 0 and not Jeu.fait("vallee_vue"): return "Retrouver le bleu dans la Vallée du Miroir"
	if n >= 3: return "Marcher sur le lac de papier" if not Jeu.fait("marine_vue") else "Faire trois ronds de lumière autour de Marine (%d / 3)" % int(Jeu.partie["etapes"].get("marine_coups", 0))
	return "Réveiller les trois miroirs de la Vallée (%d / 3)" % n
static func conseil(hi) -> String:
	var monde = hi.monde
	var p: Vector3 = monde.heros.global_position
	var l := []
	for i in 3:
		if Jeu.a("miroirs", "vallee", i): continue
		var ou: Vector3 = [Vector3(-28, 0, 54), Vector3(-58, 0, -8), Vector3(0, 0, -64)][i]
		l.append([Vector2(p.x - ou.x, p.z - ou.z).length(), i])
	if l.is_empty():
		if not Jeu.fait("marine_vue"): return "Le bleu est sous le lac de papier, dans les bras de quelqu'un ! Il faut marcher dessus."
		return ["Marine a peur du noir. Attends qu'elle sorte la tête, et ferme un rond de jaune tout autour d'elle.",
			"Tu n'as plus de jaune ? Quand elle crève le papier, il y a des gouttes qui sautent partout. Ramasse-les !",
			"Quand elle lève les bras, elle va taper sur la feuille : un pli court vers toi. Saute par-dessus !"][hi.suite("marine_c", 3)]
	l.sort_custom(func(a, b): return a[0] < b[0])
	var i: int = l[0][1] if l[0][0] < 34.0 else l[hi.suite("miroirs", l.size())][1]      # (tout près : le conseil de l'endroit ; sinon, chacun son tour)
	if pret(i): return ["Le miroir du grand arbre est prêt ! Grimpe de plateau en plateau, et tape dessus : saute, puis accroupis-toi en l'air.",
		"Le miroir du belvédère a retrouvé son argent ! On y monte par les rochers, du côté du lac.", "Le miroir de l'observatoire est tout chaud, sur le toit ! Les blocs de pierre, sur le côté, font un escalier."][i]
	return [["Les lampions du bois ! Un trait de jaune au pied de chacun. Ils brillent tant que la peinture est fraîche : il faut les allumer tous avant que le premier sèche.",
			"Repère d'abord où sont les sept lampions, en te promenant. Ensuite, un grand tour, sans t'arrêter !"],
		["Autour du belvédère, à l'ouest, trois taches te copient. Elles s'arrêtent devant ton trait : enferme-les dans un rond.",
			"Une copieuse bouge quand tu bouges. Peins d'abord un trait derrière elle : elle ne pourra plus reculer."],
		["À l'observatoire, au nord, le soleil tombe sur un miroir, derrière. Tourne-les pour faire passer le rayon de l'un à l'autre !",
			"Le côté des blocs de pierre arrête la lumière. Essaie de l'autre côté ! Et le dernier miroir doit viser la grande lunette, tout en haut."]][i][hi.suite("miroir_%d" % i, 2)]

static func ouvre(monde, i: int) -> void:                 # l'aventure est finie : ce miroir-là n'attend plus qu'un bon coup
	Jeu.faire(PRETS[i])
	Jeu.sauver()
	for x in monde.get_tree().get_nodes_in_group("miroirs"): if x.id == i: x.pret_()
	Jeu.compte_change.emit()

# un rayon de lumière, d'un point à un autre
class Jet extends MeshInstance3D:
	static var _mat := {}
	func _init(c := Color("ffe49a"), r := 0.13, force := 0.55) -> void:
		mesh = Formes.cylindre(r, r, 1.0, 10)
		var k := "%s%s" % [c.to_html(), force]
		if not _mat.has(k):
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(c, force)
			_mat[k] = m
		material_override = _mat[k]
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func va(a: Vector3, b: Vector3) -> void:
		var d := b - a
		visible = d.length() > 0.05
		if not visible: return
		var y := d.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		global_transform = Transform3D(Basis(x, d, x.cross(y)), (a + b) / 2.0)

# ---------------------------------------------------------------- le bois : les lampions de la fête du lac
class Lampion extends StaticBody3D:
	const TEINTE := Color("ffcf57")
	var monde
	var o: Dictionary
	var id := 0
	var force := 0.0                    # la peinture à son pied : 1, toute fraîche ; puis elle faiblit
	var allume := false
	var balle: Node3D
	var papier: ShaderMaterial
	var halo: MeshInstance3D
	var age := randf() * 6.0
	func _init(w, d: Dictionary) -> void: monde = w; o = d; id = int(o["id"])
	func _ready() -> void:
		add_to_group("lampions")
		collision_layer = 1; collision_mask = 0
		set_meta("matiere", "bois")
		var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.16; s.height = 2.6; c.shape = s; c.position.y = 1.3; add_child(c)
		var bois := Formes.matiere(Color("8a6242")); var corde := Formes.matiere(Color("6d5a55"))
		var g := Formes.noeud(self)
		g.rotation.y = deg_to_rad(float(o.get("angle", 0.0)))
		Formes.pose(g, Formes.tour([Vector2(0.16, -0.4), Vector2(0.13, 0.3), Vector2(0.10, 1.4), Vector2(0.085, 2.5), Vector2(0.0, 2.56)], 9), bois)
		Formes.pose(g, Formes.cylindre(0.05, 0.07, 0.95, 8), bois, Vector3(0.36, 2.50, 0), Vector3.ONE, Vector3(0, 0, -1.25))      # la crosse, un peu relevée
		Formes.pose(g, Formes.cylindre(0.04, 0.045, 0.62, 7), bois, Vector3(0.21, 2.14, 0), Vector3.ONE, Vector3(0, 0, -0.72))
		balle = Formes.noeud(g, Vector3(0.74, 2.60, 0))
		Formes.pose(balle, Formes.cylindre(0.012, 0.012, 0.26, 5), corde, Vector3(0, -0.12, 0))
		papier = Formes.matiere(Color("d8c49a"))
		var pr := []
		for i in 13:                                       # le papier plissé, comme un accordéon
			var a := PI * i / 12.0
			pr.append(Vector2(0.10 + 0.30 * sin(a) * (1.0 if i % 2 else 0.90), -0.62 - 0.36 * cos(a)))
		Formes.pose(balle, Formes.tour(pr, 16), papier)
		for y in [-0.26, -0.98]: Formes.pose(balle, Formes.cylindre(0.13, 0.13, 0.05, 12), corde, Vector3(0, y, 0))
		halo = MeshInstance3D.new()
		var q := QuadMesh.new(); q.size = Vector2.ONE * 3.4; halo.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var gr := Gradient.new(); gr.set_color(0, Color(1.0, 0.80, 0.36, 0.55)); gr.set_color(1, Color(1.0, 0.7, 0.2, 0.0))
		var t := GradientTexture2D.new(); t.gradient = gr; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 96; t.height = 96
		m.albedo_texture = t
		halo.material_override = m; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		balle.add_child(halo); halo.position.y = -0.62
		if ObjetsG.pret(0): force = 1.0; allume = true
		_montre()
	func _pied() -> float:                               # la peinture jaune la plus fraîche, à son pied
		var f := 0.0
		for k in 13:
			var p := global_position + (Vector3.ZERO if k == 0 else Vector3(cos(k * 1.047), 0, sin(k * 1.047)) * (0.6 if k < 7 else 1.15))
			if monde.trace.ici(p) == "jaune": f = maxf(f, monde.trace.force(p))
		return f
	func _montre() -> void:
		papier.set_shader_parameter("teinte", Color("d8c49a").lerp(TEINTE, 1.0 if allume else 0.0))
		papier.set_shader_parameter("lueur", 1.15 * force if allume else 0.0)
		papier.set_shader_parameter("vivant", 1.0 if allume else 0.0)
		halo.visible = allume
	func _physics_process(dt: float) -> void:
		age += dt
		balle.rotation = Vector3(0.05 * sin(age * 1.3), 0, 0.06 * sin(age * 1.7 + id))
		if ObjetsG.pret(0): return
		if allume and force < 1.0:                       # les dernières secondes : elle vacille
			var v := force * (0.75 + 0.25 * sin(age * 19.0))
			papier.set_shader_parameter("lueur", 1.15 * v); halo.transparency = 1.0 - clampf(v + 0.1, 0.0, 1.0)
		else: halo.transparency = 0.0
		if (Engine.get_physics_frames() + id * 2) % 5: return
		var h: Heros = monde.heros
		if not Jeu.fait("lampions_vus") and h.global_position.distance_to(global_position) < 8.0 and h.etat == Heros.E.SOL and not monde.occupe and not monde.histoire.scene and Jeu.pigment("jaune"):
			ObjetsG.lampions_vus(monde.histoire, self)
			return
		force = _pied()
		if (force > 0.0) == allume: return
		allume = force > 0.0
		_montre()
		var l: Array = monde.get_tree().get_nodes_in_group("lampions")
		var n: int = l.filter(func(x): return x.allume).size()
		if allume:
			Jeu.son("lampe", 0.86 + 0.07 * n, 0.8)
			Formes.particules(monde.lieu, balle.global_position + Vector3.DOWN * 0.6, TEINTE, 12, 2.6, 0.07, 0.6, true)
			if n == l.size(): ObjetsG.lampions_finis(monde.histoire)
			else: Jeu.message.emit("Lampion %d / %d" % [n, l.size()], 1.6)
		else:
			Jeu.son("lampe_souffle", 1.0, 0.7)
			if n > 0 and not Jeu.fait("lampion_seche"):
				Jeu.faire("lampion_seche")
				Jeu.message.emit("Le jaune a séché, un lampion s'est éteint. Il les faut tous ensemble !", 3.2)

static func lampions_vus(hi, x: Lampion) -> void:
	Jeu.faire("lampions_vus")
	hi._debut()
	var p := x.global_position
	var h: Heros = hi.h
	hi.plan(h.global_position + (h.global_position - p).normalized() * 4.2 + Vector3.UP * 2.6, p + Vector3.UP * 1.7)
	await hi.dit([["plume", "Des lampions ! C'est Ambre qui les accroche dans le bois, le soir de la fête du lac. Ils sont restés là.", "content"],
		["plume", "Tu as du jaune, et le jaune, c'est de la lumière. Un petit trait au pied, juste pour voir ?"]])
	var a: Array = hi.monde.infos["chemins"]["arbre"][4]
	hi.vol(hi.vue(Vector3(a[0] + 15.0, a[1] + 2.0, a[2] + 6.0), Vector3(a[0], a[1], a[2])), hi.vue(Vector3(a[0] + 8.5, a[1] + 2.2, a[2] + 3.5), Vector3(a[0], a[1], a[2])), 3.2)
	await hi.dit([["plume", "Et là-haut, dans le grand arbre... Un miroir. Il dort. Il fait trop noir sous les feuilles.", "curieux"],
		["plume", "Si tout le chemin s'allumait d'un coup, je parie qu'il ouvrirait l'œil. Il y en a sept. Fais vite, le jaune sèche !"]])
	hi._fin()
	hi.monde.cam.derriere()

static func lampions_finis(hi) -> void:
	var monde = hi.monde
	hi._debut()
	hi.h.figer()
	for x in monde.get_tree().get_nodes_in_group("lampions"): x.force = 1.0; x.allume = true; x.halo.transparency = 0.0; x._montre()
	Jeu.son("eclat", 1.1, 0.6)
	var a: Array = monde.infos["chemins"]["arbre"]
	var c := Vector3(-28, 0, 54)
	hi.vol(hi.vue(c + Vector3(21, 6.0, 12), c + Vector3(0, 6.0, 0)), hi.vue(c + Vector3(13, 13.5, 9.5), Vector3(a[4][0], a[4][1], a[4][2])), 4.6)
	await hi.attend(0.9)
	for x in monde.lieu.get_children():
		if x is Guirlande:
			for i in x.balles.size():
				x.allume(i)
				Jeu.son("lampe", 0.95 + 0.07 * i, 0.7)
				await hi.attend(0.34)
			break
	ouvre(monde, 0)
	Jeu.son("miroir", 0.8, 0.8)
	await hi.attend(1.2)
	hi.h.liberer()
	await hi.dit([["plume", "Oh... Tout le bois s'allume. Comme le soir de la fête !", "emerveille"], ["plume", "Et la lumière a grimpé jusqu'au miroir. Il a ouvert l'œil ! Monte, et finis de le réveiller : un bon coup dessus, en tombant."]])
	hi._fin()
	monde.cam.derriere()

# les petits lampions du grand arbre : un par plateau, ils s'allument quand tout le bois brille
class Guirlande extends Node3D:
	var monde
	var o: Dictionary
	var balles := []
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func _ready() -> void:
		var pts: Array = monde.infos["chemins"][o["chemin"]]
		var c := Vector3(global_position.x, 0, global_position.z)
		for q in pts:
			var p := Vector3(q[0], q[1], q[2])
			var d := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
			var n := Formes.noeud(self)
			n.global_position = p + d * 1.15 + Vector3.DOWN * 0.42                 # (pendu sous le bord du plateau, vers le dehors)
			var m := Formes.matiere(Color("f2dfb4"))
			Formes.pose(n, Formes.cylindre(0.012, 0.012, 0.34, 5), Formes.matiere(Color("6d5a55")), Vector3(0, 0.12, 0))
			Formes.pose(n, Formes.boule(0.21, 12), m, Vector3(0, -0.22, 0), Vector3(1, 0.86, 1))
			balles.append(m)
			if ObjetsG.pret(0): allume(balles.size() - 1)
	func allume(i: int) -> void:
		balles[i].set_shader_parameter("teinte", Lampion.TEINTE)
		balles[i].set_shader_parameter("lueur", 1.3)
		balles[i].set_shader_parameter("vivant", 1.0)

# ---------------------------------------------------------------- le belvédère : les copieuses. Elles ont bu le tain du miroir, alors elles font tout comme Ocre, à l'envers
class Copieuse extends Objets.Tache:
	const PART := 0.38                 # elle copie, mais avec de toutes petites jambes
	const LAISSE := 9.0
	var o: Dictionary
	var id := 0
	var _haut := false
	func _init(w, d: Dictionary) -> void:
		super(w, "violet")
		o = d; id = int(o["id"])
	func _ready() -> void:
		super()
		add_to_group("copieuses")
		var v := Formes.matiere(Color("dfe6ef"), 0.25)       # l'argent du miroir, sur son ventre
		v.set_shader_parameter("brillant", 1.0)
		Formes.pose(corps, Formes.boule(0.25, 16), v, Vector3(0, 0.22, 0.31), Vector3(1.05, 0.70, 0.42), Vector3(0.25, 0, 0))
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 45.0: return
		t += dt
		age += dt
		if plat.length() < 9.0 and absf(d.y) < 3.0 and not Jeu.fait("copieuse_vue") and h.etat == Heros.E.SOL and not monde.occupe and not monde.histoire.scene and Jeu.pigment("jaune"):
			ObjetsG.copieuse_vue(monde.histoire, self)
		if mode != "touchee" and is_on_floor() and _touchee():
			mode = "touchee"; t = 0.0
			Jeu.son("miroir", 1.5, 0.5)
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, COULEURS["jaune"], 10, 3.0, 0.08, 0.5)
		var vise := Vector3.ZERO
		if mode == "touchee":
			if t >= TREMBLE: guerit(); return
		elif mode == "sonnee":
			if t > SONNEE: mode = "rode"; t = 0.0
		elif plat.length() < 13.0 and absf(d.y) < 4.0 and h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue():
			mode = "copie"
			var n := plat.normalized()                       # le miroir est entre eux deux : ce qui va vers elle revient, ce qui passe de côté l'accompagne
			var vh := Vector3(h.velocity.x, 0, h.velocity.z)
			vise = (vh - 2.0 * n * vh.dot(n)) * PART
			cap = rotate_toward(cap, atan2(plat.x, plat.z), 9.0 * dt)
			if h.etat == Heros.E.AIR and h.vy > 5.0 and not _haut and is_on_floor(): vy = 7.5; _haut = true; Jeu.son("saut", 1.7, 0.35)
			elif h.etat == Heros.E.SOL: _haut = false
		else:
			mode = "rode"
			var r := depart - global_position; r.y = 0.0
			if r.length() > 1.2: vise = r.normalized() * 1.3; cap = rotate_toward(cap, atan2(r.x, r.z), 4.0 * dt)
		# la laisse : elle ne s'éloigne pas trop du belvédère
		var e := global_position - depart; e.y = 0.0
		if e.length() > LAISSE and vise.dot(e) > 0.0: vise -= e.normalized() * vise.dot(e.normalized())
		_barree = maxf(0.0, _barree - dt)
		if vise.length() > 0.15:
			var a := atan2(vise.x, vise.z)
			if _barre(a):                                    # un trait de lumière : elle trépigne devant
				if _barree <= 0.0: Jeu.son("menu", 0.45, 0.35)
				_barree = 0.5
				vise = Vector3.ZERO
			elif is_on_floor() and h._rayon(global_position + vise.normalized() * 0.9 + Vector3.UP * 0.6, global_position + vise.normalized() * 0.9 + Vector3.DOWN * 1.6).is_empty(): vise = Vector3.ZERO
		poussee = poussee.move_toward(Vector3.ZERO, 20.0 * dt)
		vy = maxf(vy - 26.0 * dt, -25.0)
		velocity = vise + poussee + Vector3(0, vy, 0)
		move_and_slide()
		if is_on_floor() and vy < 0.0: vy = maxf(vy, -1.0)
		rotation.y = cap
		var marche := clampf(vise.length() / 2.0, 0.0, 1.0)
		var o_ := sin(age * lerpf(4.0, 13.0, marche))
		corps.scale = Vector3(1.0 - 0.07 * o_, 1.0 + 0.10 * o_, 1.0 - 0.07 * o_)
		corps.position = Vector3.ZERO
		if h.etat in [Heros.E.BAS, Heros.E.ASSIS] and mode == "copie": corps.scale = Vector3(1.18, 0.66, 1.18)        # il s'accroupit ? elle aussi
		if mode == "touchee":
			var k := t / TREMBLE
			corps.position = Vector3(sin(t * 71.0), 0, cos(t * 83.0)) * 0.05 * (0.5 + k)
			corps.scale = Vector3.ONE * (1.0 + 0.28 * k * k + 0.05 * sin(t * 40.0))
			peau.regle("lueur", 1.6 * k)
			peau.regle("clignote", 0.55 * k * (0.5 + 0.5 * sin(t * (14.0 + 26.0 * k))))
		elif mode == "sonnee": corps.scale = Vector3(1.22, 0.66 + 0.05 * sin(age * 6.0), 1.22)
		elif _barree > 0.0: corps.position.x = sin(age * 38.0) * 0.03
		etoiles.visible = mode == "sonnee"
		etoiles.rotation.y += 4.0 * dt
		peau.vit(dt)
		peau.mine("humeur", -1.0 if mode in ["touchee", "sonnee"] or _barree > 0.0 else 0.3)
		peau.os["pointe"].rotation = Vector3(0.35 * sin(age * 6.0), 0, 0.3 * sin(age * 4.3))
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.3: _part(false); return
		if plat.length() < 0.95 and d.y < 1.15 and d.y > -1.3 and h.etat not in [Heros.E.FIGE, Heros.E.CORNICHE, Heros.E.OMBRE]:
			if h.vy < -0.5 and d.y > 0.35 and h.etat == Heros.E.AIR: h.rebond(); sonne()
			elif mode in ["touchee", "sonnee"]: pass
			elif h.blesser(global_position): poussee = -plat.normalized() * 6.0
	func guerit() -> void:
		if is_queued_for_deletion(): return
		Jeu.faire("copieuse_%d" % id)
		var ou := global_position + Vector3.UP * 0.8
		var m = monde
		super()
		ObjetsG.tain_rendu(m, ou)
	func _part(gagne: bool) -> void:
		if gagne: super(true); return
		global_position = depart + Vector3.UP * 3.0             # tombée quelque part : elle revient, c'est tout
		vy = 0.0; mode = "rode"
		reset_physics_interpolation()

static func copieuse_vue(hi, x: Copieuse) -> void:
	Jeu.faire("copieuse_vue")
	hi._debut()
	var p := x.global_position
	var h: Heros = hi.h
	var d := h.global_position - p; d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else Vector3.BACK
	hi.plan(p + d * 3.6 + d.cross(Vector3.UP) * 1.5 + Vector3.UP * 1.7, p + Vector3.UP * 0.55)
	await hi.dit([["plume", "Regarde celle-là. Tu bouges, elle bouge. Tu t'arrêtes, elle s'arrête. Elle te copie !"], ["plume", "Et son ventre brille comme... Mais oui. Le miroir ! Elles ont bu le tain."]])
	hi.vol(hi.vue(Vector3(-42.0, 13.5, 6.0), Vector3(-58.0, 10.0, -8.0)), hi.vue(Vector3(-50.0, 12.2, -1.0), Vector3(-58.0, 9.8, -8.0)), 3.2)
	await hi.dit([["plume", "Le tain, c'est l'argent qu'on met derrière le verre. Sans lui, le miroir du belvédère n'est plus qu'une vitre : il ne reflète plus rien."],
		["plume", "Elles sont trois. Un rond de jaune, comme sur la place... mais tourne bien autour : elle, elle tournera avec toi !"]])
	hi._fin()
	hi.monde.cam.derriere()

static func tain_rendu(monde, ou: Vector3) -> void:         # une larme d'argent s'envole vers le miroir du belvédère
	var n := gueries()
	var but := Vector3(-58.0, 10.0, -8.0)
	for x in monde.get_tree().get_nodes_in_group("miroirs"): if x.id == 1: but = x.global_position + Vector3.UP * 0.2
	var g := Formes.noeud(monde.lieu)
	g.global_position = ou
	var m := Formes.matiere(Color("eef3fa"), 0.9); m.set_shader_parameter("vivant", 1.0); m.set_shader_parameter("brillant", 1.0)
	Formes.pose(g, Formes.boule(0.26, 12), m)
	var w := g.create_tween()
	w.tween_method(func(k: float): g.global_position = ou.lerp(but, k) + Vector3.UP * 26.0 * k * (1.0 - k), 0.0, 1.0, 0.1 if Jeu.vite else 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	w.tween_callback(func():
		Formes.particules(monde.lieu, but, Color("eef3fa"), 18, 4.0, 0.08, 0.6, true)
		Jeu.son("miroir", 0.8 + 0.12 * n, 0.8)
		for x in monde.get_tree().get_nodes_in_group("miroirs"): if x.id == 1: x.tain(n)
		g.queue_free())
	if n < COPIEUSES: Jeu.message.emit("Un peu d'argent est retourné au miroir du belvédère. %d / %d" % [n, COPIEUSES], 3.0); return
	Jeu.faire(PRETS[1])
	tain_fini(monde.histoire)

static func tain_fini(hi) -> void:
	await hi.attend(1.2)
	while hi.scene or hi.monde.occupe: await hi.get_tree().process_frame
	hi._debut()
	hi.h.figer()
	hi.vol(hi.vue(Vector3(-45.0, 15.5, 4.5), Vector3(-58.0, 10.0, -8.0)), hi.vue(Vector3(-52.6, 12.0, -3.4), Vector3(-58.0, 9.8, -8.0)), 3.0)
	await hi.attend(1.6)
	ouvre(hi.monde, 1)
	Jeu.son("miroir", 1.0)
	await hi.attend(1.2)
	hi.h.liberer()
	await hi.dit([["plume", "Tout son argent est revenu ! Le miroir du belvédère se remet à refléter.", "content"], ["plume", "On y monte par les rochers, du côté du lac. Un bon coup dessus, et ça fera un miroir de plus !"]])
	hi._fin()
	hi.monde.cam.derriere()

# ---------------------------------------------------------------- l'observatoire : des miroirs sur pied qu'on tourne d'un cran, et un rayon de soleil qui passe de l'un à l'autre
class Pivot extends StaticBody3D:
	const HAUT := 1.42
	const LUNETTE := Vector3(0.0, 20.86, -57.55)          # le gros verre de la lunette, au bout du dôme
	const TRONC := 25.0                                   # les huit crans : 25°, 70°, 115°... (le carré des quatre miroirs est un peu de travers)
	const CRAN_LUNETTE := 4                               # face au bâtiment : celui de devant regarde alors en l'air, vers la lunette
	var monde
	var o: Dictionary
	var id := 0
	var cran := 0
	var tete: Node3D
	var glace: ShaderMaterial
	var jet: Jet
	var soleil: Jet
	var recu := Vector3.ZERO                              # d'où vient la lumière (zéro : il est dans l'ombre)
	var _angle := 0.0
	var _tenue := 0.0
	var _vu := 0.0
	func _init(w, d: Dictionary) -> void: monde = w; o = d; id = int(o["id"]); cran = int(o["cran"])
	func _ready() -> void:
		add_to_group("pivots")
		collision_layer = 1; collision_mask = 0
		set_meta("matiere", "bois")
		var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.42; s.height = 2.1; c.shape = s; c.position.y = 1.05; add_child(c)
		var bois := Formes.matiere(Color("8a6242")); var or_ := Formes.matiere(Color("e0a92e"))
		Formes.pose(self, Formes.tour([Vector2(0.62, -0.3), Vector2(0.60, 0.10), Vector2(0.40, 0.18), Vector2(0.15, 0.26), Vector2(0.11, 0.52), Vector2(0.0, 0.54)], 18), bois)
		for k in 8:                                           # les huit crans, sur le socle
			var a := deg_to_rad(TRONC + 45.0 * k)
			Formes.pose(self, Formes.boule(0.045, 6), or_, Vector3(sin(a), 0, cos(a)) * 0.52 + Vector3.UP * 0.14)
		tete = Formes.noeud(self, Vector3(0, HAUT, 0))
		var fourche := Formes.noeud(tete)
		for x in [-1, 1]: Formes.pose(fourche, Formes.cylindre(0.05, 0.05, 0.98, 8), bois, Vector3(0.80 * x, -0.42, 0))
		Formes.pose(fourche, Formes.cylindre(0.055, 0.055, 1.66, 8), bois, Vector3(0, -0.88, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		var d := Formes.noeud(tete); d.name = "disque"
		Formes.pose(d, Formes.cylindre(0.80, 0.80, 0.10, 26), or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		glace = Formes.matiere(Color("9aa2b2"), 0.0, false)
		for z in [0.06, -0.06]: Formes.pose(d, Formes.cylindre(0.68, 0.68, 0.02, 26), glace, Vector3(0, 0, z), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var f := Formes.noeud(tete); f.name = "fleche"           # une petite flèche dorée : par où il renvoie
		Formes.pose(f, Formes.cylindre(0.0, 0.10, 0.26, 8), or_, Vector3(0, -0.88, 0.34), Vector3.ONE, Vector3(PI / 2, 0, 0))
		jet = Jet.new(); add_child(jet); jet.visible = false
		if id == 0: soleil = Jet.new(Color("fff0c0"), 0.30, 0.34); add_child(soleil)
		if fini(): cran = int(o["bon"])
		_angle = _lacet()
		_tourne(1.0)
	func fini() -> bool: return ObjetsG.pret(2)
	func _lacet() -> float: return deg_to_rad(TRONC + 45.0 * cran)
	func coeur() -> Vector3: return global_position + Vector3.UP * HAUT
	func vers() -> Vector3:                                  # par où part la lumière
		if id == 3 and cran == CRAN_LUNETTE: return (LUNETTE - coeur()).normalized()
		return Vector3(sin(_lacet()), 0, cos(_lacet()))
	func _tourne(k: float) -> void:
		_angle = lerp_angle(_angle, _lacet(), k)
		var sort := vers()
		var lev := asin(clampf(sort.y, -1.0, 1.0))
		tete.rotation = Vector3(0, _angle, 0)
		(tete.get_node("disque") as Node3D).rotation = Vector3(-lev * (0.5 if recu != Vector3.ZERO else 0.8), 0, 0)
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var loin := d.length() > 60.0
		if id == 0 and Engine.get_physics_frames() % (40 if loin else 4) == 0: _chaine()
		if loin: return
		_tourne(1.0 - exp(-14.0 * dt))
		if fini(): return
		var pres := Vector2(d.x, d.z).length() < 1.75 and absf(d.y) < 1.2
		_vu = move_toward(_vu, 0.0, dt)
		if Vector2(d.x, d.z).length() < 6.0 and absf(d.y) < 2.5 and h.etat == Heros.E.SOL and not Jeu.fait("pivots_vus") and not monde.occupe and not monde.histoire.scene:
			ObjetsG.pivots_vus(monde.histoire, self); return
		if not pres or not h.controle or h.etat != Heros.E.SOL or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "tourner")
		if Input.is_action_just_pressed("parler"): d_un_cran()
	func d_un_cran() -> void:
		cran = (cran + 1) % 8
		Jeu.son("tic", 0.7, 0.9)
		Jeu.son("engrenage", 1.2, 0.5)
		if recu != Vector3.ZERO: Formes.particules(monde.lieu, coeur(), Color("ffe49a"), 6, 2.0, 0.05, 0.35, true)
	func _allume(d_ou: Vector3) -> void:
		var neuf := recu == Vector3.ZERO and d_ou != Vector3.ZERO
		recu = d_ou
		glace.set_shader_parameter("lueur", 0.9 if d_ou != Vector3.ZERO else 0.0)
		glace.set_shader_parameter("vivant", 1.0 if d_ou != Vector3.ZERO else 0.0)
		glace.set_shader_parameter("teinte", Color("fff0c0") if d_ou != Vector3.ZERO else Color("9aa2b2"))
		if d_ou == Vector3.ZERO: jet.visible = false
		if neuf and id > 0 and not fini() and monde.heros.global_position.distance_to(global_position) < 40.0: Jeu.son("miroir", 1.1 + 0.15 * id, 0.6)
	func _chaine() -> void:                                 # le rayon part du soleil, et saute de miroir en miroir
		var l: Array = monde.get_tree().get_nodes_in_group("pivots")
		var vers_soleil: Vector3 = monde.soleil.global_basis.z.normalized()
		soleil.va(coeur() + vers_soleil * 60.0, coeur())
		var vus := {}
		var x: Pivot = self
		var de := vers_soleil
		var au_but := false
		while x and not vus.has(x):
			vus[x] = true
			x._allume(de)
			var a := x.coeur()
			var v := x.vers()
			var suivant: Pivot = null
			var fin := a + v * 46.0
			if x.id == 3 and x.cran == CRAN_LUNETTE: fin = LUNETTE; au_but = true
			else:
				var r: Dictionary = monde.heros._rayon(a + v * 0.95, fin)
				if not r.is_empty():
					fin = r.position
					if r.collider is Pivot: suivant = r.collider; fin = suivant.coeur()
			x.jet.va(a, fin)
			de = -v
			x = suivant
		for q in l: if not vus.has(q): q._allume(Vector3.ZERO)
		if fini(): return
		_tenue = _tenue + 4.0 / 60.0 if au_but else 0.0
		if _tenue > 0.7 and not monde.occupe and not monde.histoire.scene: _tenue = -99.0; ObjetsG.rayon_fini(monde.histoire)

static func pivots_vus(hi, x: Pivot) -> void:
	Jeu.faire("pivots_vus")
	hi._debut()
	var p := x.coeur()
	var h: Heros = hi.h
	var d := h.global_position - x.global_position; d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else Vector3.BACK
	hi.plan(p + d * 4.0 + d.cross(Vector3.UP) * 1.6 + Vector3.UP * 0.9, p)
	await hi.dit([["plume", "Un miroir sur un pied ! Avec des crans, pour le tourner. Il y en a quatre, tout autour de l'observatoire.", "curieux"]])
	hi.vol(hi.vue(Vector3(-13.0, 17.5, -84.0), Vector3(-4.0, 9.0, -72.0)), hi.vue(Vector3(-15.0, 14.5, -80.5), Vector3(-5.0, 8.6, -73.0)), 3.4)
	await hi.dit([["plume", "Oh, regarde, derrière : un rayon de soleil ! Il tombe pile sur celui-là."]])
	hi.vol(hi.vue(Vector3(9.0, 17.0, -40.0), Vector3(0.0, 17.5, -60.0)), hi.vue(Vector3(6.0, 18.5, -44.0), Pivot.LUNETTE), 3.0)
	await hi.dit([["plume", "Et la lunette, en haut... Elle a passé sa vie à regarder les étoiles. Si on y envoyait la lumière, dans l'autre sens ?"],
		["plume", "D'un miroir à l'autre, jusqu'au gros verre. Tourne-les avec « %s » !" % Jeu.touche("parler")]])
	hi._fin()
	hi.monde.cam.derriere()

static func rayon_fini(hi) -> void:
	var monde = hi.monde
	hi._debut()
	hi.h.figer()
	hi.vol(hi.vue(Vector3(17.0, 12.0, -42.0), Vector3(2.0, 12.5, -56.0)), hi.vue(Vector3(9.5, 22.0, -47.0), Vector3(0, 18.6, -59.0)), 3.6)
	Jeu.son("projecteur", 0.8, 0.8)
	await hi.attend(1.4)
	Jeu.son("eclat", 0.9, 0.7)
	Objets.Lueur.sur(monde, Pivot.LUNETTE, Color("ffd76a"), 5.0)
	Formes.particules(monde.lieu, Pivot.LUNETTE, Color("fff0c0"), 26, 5.0, 0.10, 0.9, true)
	await hi.attend(1.5)
	for x in monde.get_tree().get_nodes_in_group("miroirs"):
		if x.id == 2: hi.plan(x.global_position + Vector3(-4.5, 4.0, 7.0), x.global_position)
	await hi.attend(0.7)
	ouvre(monde, 2)
	Jeu.son("miroir", 0.9)
	await hi.attend(1.3)
	hi.h.liberer()
	await hi.dit([["plume", "En plein dans la lunette ! La lumière a traversé tout le dôme... et elle est ressortie sur le toit.", "rit"], ["plume", "Le miroir est tout chaud ! Les blocs de pierre, sur le côté, font un escalier. Grimpe !"]])
	hi._fin()
	monde.cam.derriere()
