class_name ObjetsF
# La Lanterne du bourg, démontée pour le grand nettoyage : l'ardoise d'Ambre à la porte du clocher, les trois pièces à retrouver (le verre chez Ambre,
# l'huile dans la cave de Mimosa, la mèche sur le toit du théâtre), la grosse tache couchée dessus, la corde de la cloche, et la Lanterne qu'on remonte.
const PIECES := {"verre": "le verre", "huile": "l'huile", "meche": "la mèche"}

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"ardoise": return Ardoise.new()
		"piece_lanterne": return Verre.new(monde) if o["k"] == "verre" else Meche.new(monde)
		"robinet": return Robinet.new(monde, o)
		"dormeuse": return Dormeuse.new(monde)
		"corde": return Corde.new(monde, o)
		"lanterne_haut": return LanterneHaut.new(monde)
	return null

static func trouvees() -> int: return PIECES.keys().filter(func(k): return Jeu.fait("piece_" + k)).size()
static func manque() -> String:
	var l: Array = PIECES.keys().filter(func(k): return not Jeu.fait("piece_" + k)).map(func(k): return PIECES[k])
	return "" if l.is_empty() else l[0] if l.size() == 1 else ", ".join(l.slice(0, -1)) + " et " + l[-1]
static func objectif() -> String:
	if not Jeu.fait("ardoise_lue") and trouvees() < 3: return "Rallumer la Lanterne, tout en haut du clocher"
	if trouvees() < 3: return "Remonter la Lanterne : il manque %s (%d / 3)" % [manque(), trouvees()]
	if Jeu.fait("tache_reveillee"): return "Remonter la Lanterne, avec le verre, l'huile et la mèche"
	return "Réveiller la tache couchée sur la Lanterne" if Jeu.fait("dormeuse_vue") else "Porter le verre, l'huile et la mèche tout en haut du clocher"
static func conseil(hi) -> String:
	if hi.monde.nom == "clocher":
		if Jeu.fait("tache_reveillee"): return "Elle est partie ! Vite, la Lanterne : le verre, l'huile, la mèche."
		if Jeu.fait("dormeuse_vue"): return ["Elle dort comme une pierre. Il faudrait un sacré vacarme pour la réveiller... Dis, la cloche, là, elle a une corde !",
			"Tire la corde, puis attends que la poignée remonte tout en haut, et tire encore. Trois fois de suite, sans perdre l'élan !"][hi.suite("cloche", 2)]
		return "Monte de corniche en corniche. Quand il n'y en a plus, prends le grand engrenage : il tourne, il t'emmènera de l'autre côté."
	if not Jeu.fait("ardoise_lue") and trouvees() < 3: return "La Lanterne est tout en haut du clocher, au nord-est de la place. On entre par la porte du bas."
	if trouvees() == 3: return "On a tout ! Le clocher est au nord-est de la place. On monte !"
	var l := []
	if not Jeu.fait("piece_verre"): l.append("Le verre est chez Ambre. Sa maison est au sud-est du bourg, juste après la place du marché." if hi.monde.nom == "bourg" else "Le verre doit être quelque part au milieu de toutes ces lanternes.")
	if not Jeu.fait("piece_huile"): l.append({"maison_cave": "Tu entends ? Ça goutte. De l'huile, ça glisse, et ça vient d'en haut.", "maison_boulangerie": "La cave ? Il y a une trappe dans le plancher, juste là."}.get(hi.monde.nom, "L'huile est dans la cave de Mimosa. C'est la boulangerie, au bord de la place, avec un store."))
	if not Jeu.fait("piece_meche"): l.append("La mèche sèche sur le toit du théâtre, au nord-ouest. On repeignait la corniche : il doit rester des planches, derrière.")
	return l[hi.suite("pieces", l.size())]

# ---------------------------------------------------------------- les scènes
static func ardoise(hi) -> void:
	hi._debut()
	var p: Node3D = null
	for x in hi.monde.lieu.get_children(): if x is Ardoise: p = x
	hi.h.visible = false                     # (le nez sur l'ardoise : on la lit par ses yeux)
	if p: hi.plan(p.global_position + p.global_basis * Vector3(0.10, 1.40, 1.75), p.global_position + p.global_basis * Vector3(0.0, 1.24, 0))
	Jeu.son("menu")
	if not Jeu.fait("ardoise_lue"):
		await hi.dit([["", "Une ardoise, accrochée à la poignée. C'est l'écriture d'Ambre, celle qui allume les lanternes."],
			["", "« GRAND NETTOYAGE ! La Lanterne est démontée. Le verre est chez moi. L'huile est dans la cave de Mimosa. La mèche sèche sur le toit du théâtre. »"],
			["", "« On remonte tout demain matin. »"],
			["plume", "Demain matin... C'était ce matin. Alors elle était éteinte, cette nuit-là. La seule nuit de l'année !"],
			["plume", "Quatre étages les mains vides, ça ne sert à rien. Trouvons les trois morceaux, et on la remontera nous-mêmes !"],
			["plume", "Et attention aux taches. On ne peut rien leur faire, pour l'instant : on passe derrière, ou on court."]])
		Jeu.faire("ardoise_lue")
	else: await hi.dit([["", "« Le verre est chez moi. L'huile est dans la cave de Mimosa. La mèche sèche sur le toit du théâtre. »"], ["plume", "Il nous manque encore %s." % manque()]])
	hi.h.visible = true
	hi._fin()
	hi.monde.cam.derriere()
	Jeu.compte_change.emit()

static func prend(hi, k: String, x: Node3D, dit: Array) -> void:
	hi._debut()
	hi.h.figer()
	Jeu.faire("piece_" + k)
	Jeu.sauver()
	Jeu.son("cadeau")
	Formes.particules(hi.monde.lieu, hi.h.global_position + Vector3.UP * 2.0, Color("fff3d0"), 20, 5.0, 0.10, 0.7, true)
	if x: x.queue_free()
	hi.monde.ui.banniere(PIECES[k].substr(0, 1).to_upper() + PIECES[k].substr(1), Color("6d5a55"), "pour la Lanterne  ·  %d / 3" % trouvees())
	await hi.attend(1.9)
	hi.h.liberer()
	await hi.dit(dit + ([["plume", "Et de trois ! On a tout. Au clocher, maintenant, jusqu'en haut !"]] if trouvees() == 3 else []))
	hi._fin()

static func reveil(hi, x: Dormeuse) -> void:              # troisième coup de cloche : elle se lève d'un bond
	var h: Heros = hi.h
	hi._debut()
	var p := x.global_position
	var d := h.global_position - p; d.y = 0.0
	d = d.normalized() if d.length() > 0.3 else Vector3.BACK
	hi.plan(p + d * 5.4 + d.cross(Vector3.UP) * 1.8 + Vector3.UP * 2.7, p + Vector3.UP * 1.5)
	x.debout(d)
	await hi.attend(1.1)
	await hi.dit([["plume", "Oh. Oh-oh. Là, elle est réveillée.", "peur"]])
	x.file(d)
	await hi.attend(0.9)
	Jeu.son("splotch", 0.5, 0.5)
	await hi.attend(0.4)
	Jeu.faire("tache_reveillee")
	Jeu.sauver()
	hi.plan(p + d * 2.9 + d.cross(Vector3.UP) * 0.8 + Vector3.UP * 2.2, p + Vector3.UP * 1.1)
	await hi.dit([["plume", "Regarde ! Dessous... Une goutte. Une toute petite goutte de jaune !", "emerveille"],
		["plume", "C'est ça qu'elle couvait. C'est la dernière chose encore tiède de tout le bourg."],
		["plume", "Vite, avant qu'elle refroidisse : le verre, l'huile, la mèche !"]])
	hi._fin()
	hi.monde.cam.derriere()

static func remonter(hi, x: LanterneHaut) -> void:
	var h: Heros = hi.h
	hi._debut()
	var p := x.global_position
	var d := h.global_position - p; d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else Vector3.BACK
	h.cap = atan2(-d.x, -d.z)
	h.figer()
	hi.plan(p + d * 2.6 + d.cross(Vector3.UP) * 1.9 + Vector3.UP * 1.0, p + Vector3.UP * 0.45)
	await hi.attend(0.6)
	for k in ["huile", "meche", "verre"]:
		x.montre(k, true)
		Jeu.son({"huile": "gorgee", "meche": "ping", "verre": "verre"}[k], 1.0)
		await hi.attend(0.85)
	x.goutte_monte()
	await hi.attend(1.3)
	x.allume()
	Jeu.son("lampe")
	await hi.attend(0.8)
	h.liberer()
	hi._fin()
	await hi.pigment("jaune", p + Vector3.UP * 0.6)

# ---------------------------------------------------------------- l'ardoise, à la porte du clocher
class Ardoise extends Node3D:
	func _ready() -> void:
		var n := Formes.noeud(self, Vector3(0, 1.42, 0.30))
		n.rotation = Vector3(-0.05, 0, 0.07)
		var bois := Formes.matiere(Color("b98552")); var craie := Formes.matiere(Color("f4efe2"), 0.0, false)
		Formes.pose(n, Formes.boite(Vector3(0.98, 0.72, 0.04)), Formes.matiere(Color("3d3a44")))
		for s in [-1.0, 1.0]:
			Formes.pose(n, Formes.boite(Vector3(1.08, 0.07, 0.07)), bois, Vector3(0, 0.37 * s, 0.01))
			Formes.pose(n, Formes.boite(Vector3(0.07, 0.80, 0.07)), bois, Vector3(0.50 * s, 0, 0.01))
			Formes.pose(n, Formes.cylindre(0.012, 0.012, 0.52, 5), craie, Vector3(0.23 * s, 0.53, 0), Vector3.ONE, Vector3(0, 0, 0.98 * s))
		for i in 4: Formes.pose(n, Formes.boite(Vector3([0.66, 0.52, 0.60, 0.34][i], 0.028, 0.01)), craie, Vector3([0.0, -0.07, -0.03, -0.16][i], 0.22 - 0.13 * i, 0.025))
		var t := TorusMesh.new(); t.inner_radius = 0.055; t.outer_radius = 0.075; t.rings = 16; t.ring_segments = 5      # un petit soleil, à la craie
		Formes.pose(n, t, craie, Vector3(0.28, -0.20, 0.025), Vector3(1, 0.4, 1), Vector3(PI / 2, 0, 0))
		for i in 8: Formes.pose(n, Formes.boite(Vector3(0.05, 0.018, 0.01)), craie, Vector3(0.28 + 0.115 * cos(TAU * i / 8), -0.20 + 0.115 * sin(TAU * i / 8), 0.025), Vector3.ONE, Vector3(0, 0, TAU * i / 8))

# ---------------------------------------------------------------- le verre : retourné sur la table d'Ambre, avec une tache dessous
class Verre extends Node3D:
	var monde
	var petite: Corps
	var age := 0.0
	func _init(w) -> void: monde = w
	static func globe(parent: Node3D, e := 1.0, a := 0.34) -> Node3D:
		var n := Formes.noeud(parent)
		n.scale = Vector3.ONE * e
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.92, 0.96, a)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.08; m.rim_enabled = true; m.rim = 1.0
		Formes.pose(n, Formes.tour([Vector2(0.20, 0.0), Vector2(0.32, 0.10), Vector2(0.385, 0.27), Vector2(0.36, 0.46), Vector2(0.25, 0.62), Vector2(0.16, 0.70), Vector2(0.17, 0.78)], 26), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return n
	func _ready() -> void:
		var g := globe(self, 1.15)
		var bord := TorusMesh.new(); bord.inner_radius = 0.21; bord.outer_radius = 0.255; bord.rings = 24; bord.ring_segments = 6
		Formes.pose(g, bord, Formes.matiere(Color("e0a838")), Vector3(0, 0.02, 0))
		petite = Corps.new("tache", true)
		petite.scale = Vector3.ONE * 0.46
		petite.position.y = 0.03
		petite.regle("vivant", -1.0)
		add_child(petite)
		var mot := Formes.pose(self, Formes.boite(Vector3(0.30, 0.20, 0.006)), Formes.matiere(Color("f7ecd6")), Vector3(0.0, 0.36, 0.44), Vector3.ONE, Vector3(-0.12, 0, 0.10))
		for i in 3: Formes.pose(mot, Formes.boite(Vector3([0.22, 0.18, 0.12][i], 0.016, 0.006)), Formes.matiere(Color("5a4a48"), 0.0, false), Vector3(0, 0.055 - 0.05 * i, 0.004))
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		petite.rotation.y = lerp_angle(petite.rotation.y, atan2(d.x, d.z), 4.0 * dt)
		petite.position.y = 0.03 + absf(sin(age * 6.5)) * (0.10 if fmod(age, 3.0) < 1.0 else 0.0)      # elle saute contre le verre
		petite.vit(dt)
		petite.mine("humeur", 1.0)
		if Vector2(d.x, d.z).length() > 1.9 or absf(d.y + 0.88) > 1.2 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "soulever le verre")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): _souleve(h)
	func _souleve(h: Heros) -> void:
		set_physics_process(false)
		var hi = monde.histoire
		hi._debut()
		var p := global_position; var d := h.global_position - p; d.y = 0.0; d = d.normalized()
		h.cap = atan2(-d.x, -d.z)
		hi.plan(p + d * 1.9 + d.cross(Vector3.UP) * 1.5 + Vector3.UP * 1.0, p + Vector3.UP * 0.25)
		monde.plume.but = p - d.cross(Vector3.UP) * 1.5 + Vector3.UP * 0.9
		await hi.dit([["", "Un mot est collé sur le verre : « NE PAS SOULEVER ! Elle voulait souffler mes lanternes. »"], ["plume", "C'est bien le verre de la Lanterne. Et il n'y en a pas d'autre... Tu es prêt à courir ?"]])
		hi._fin()
		Jeu.faire("piece_verre"); Jeu.sauver()
		Jeu.son("verre"); Jeu.son("cadeau", 1.0, 0.7)
		monde.ui.banniere("Le verre", Color("6d5a55"), "pour la Lanterne  ·  %d / 3" % ObjetsF.trouvees())
		var x := Objets.Tache.new(monde)
		x.position = position + Vector3.UP * 0.05
		monde.lieu.add_child(x)
		x.vy = 7.5; x.mode = "vu"; x.t = -0.7
		x.set_meta("genre", "tache"); x.set_meta("code", "maison_lanternes")
		Jeu.son("boing", 0.9)
		Jeu.message.emit("Elle est furieuse ! La porte, vite !", 3.0)
		queue_free()

# ---------------------------------------------------------------- la mèche : pendue à une ficelle, sur le faîte du théâtre
class Meche extends Node3D:
	var monde
	var brin: Node3D
	var age := 0.0
	func _init(w) -> void: monde = w
	static func tresse(parent: Node3D, l: float) -> void:
		var m := Formes.matiere(Color("fbf3e0"))
		for i in 7: Formes.pose(parent, Formes.gelule(0.055, l / 5.0), m, Vector3(0.035 * (1 if i % 2 else -1), -l * (i + 0.5) / 7.0, 0), Vector3.ONE, Vector3(0, 0, 0.5 * (1 if i % 2 else -1)))
	func _ready() -> void:
		var bois := Formes.matiere(Color("9a6a42")); var fil := Formes.matiere(Color("d9c9a6"), 0.0, false)
		for s in [-1.0, 1.0]: Formes.pose(self, Formes.cylindre(0.05, 0.04, 1.75, 8), bois, Vector3(1.05 * s, 0.70, 0), Vector3.ONE, Vector3(0, 0, -0.06 * s))
		Formes.pose(self, Formes.cylindre(0.012, 0.012, 2.16, 5), fil, Vector3(0, 1.50, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		brin = Formes.noeud(self, Vector3(0.0, 1.50, 0))
		tresse(brin, 0.95)
		for s in [-0.05, 0.05]: Formes.pose(brin, Formes.boite(Vector3(0.05, 0.16, 0.05)), bois, Vector3(s, 0.02, 0))
	func _physics_process(dt: float) -> void:
		age += dt
		brin.rotation = Vector3(0.25 * sin(age * 1.7), 0.4 * sin(age * 0.9), 0.10 * sin(age * 2.3))
		if monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		if h.global_position.distance_to(global_position + Vector3.UP * 0.4) > 1.25: return
		set_physics_process(false)
		while h.etat not in [Heros.E.SOL, Heros.E.GLISSE] or not h.controle or monde.histoire.scene: await get_tree().physics_frame
		await ObjetsF.prend(monde.histoire, "meche", self, [["plume", "La mèche ! Elle est sèche, et bien raide. Et d'ici, tu as vu ? On voit tout le bourg. Enfin, tous ses traits."]])

# ---------------------------------------------------------------- les robinets de la cave : du sirop, du vinaigre, et de l'huile tout en haut
class Robinet extends Node3D:
	var monde
	var k: String
	var flaque: Node3D
	var larme: MeshInstance3D
	var bas := 0.0
	var t := 0.0
	func _init(w, o: Dictionary) -> void: monde = w; k = o["k"]
	func _ready() -> void:
		var cuivre := Formes.matiere(Color("e0a838"))
		Formes.pose(self, Formes.cylindre(0.045, 0.045, 0.30, 10), cuivre, Vector3(0, 0, 0.12), Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(self, Formes.cylindre(0.05, 0.035, 0.15, 10), cuivre, Vector3(0, -0.07, 0.25))
		Formes.pose(self, Formes.gelule(0.03, 0.22), cuivre, Vector3(0, 0.10, 0.17), Vector3.ONE, Vector3(0, 0, PI / 2 + 0.3))
		if k != "huile" or Jeu.essais and Jeu.vite and false: return
		var h: Dictionary = monde.heros._rayon(global_position + global_basis.z * 0.28, global_position + global_basis.z * 0.28 + Vector3.DOWN * 6.0) if monde.heros.is_inside_tree() else {}
		bas = h.position.y if not h.is_empty() else 0.02
		var m := Formes.matiere(Color("8a7f5a"), 0.0, false); m.set_shader_parameter("brillant", 1.0)
		flaque = Formes.noeud(self)
		flaque.global_position = Vector3(global_position.x, bas + 0.012, global_position.z) + global_basis.z * 0.28
		for i in 6: Formes.pose(flaque, Formes.cylindre(0.62 if i == 0 else 0.30, 0.60 if i == 0 else 0.28, 0.014, 20), m, Vector3(0.52 * cos(i * 1.3), 0.001 * i, 0.52 * sin(i * 1.3)) if i else Vector3.ZERO)
		larme = Formes.pose(self, Formes.boule(0.045, 8), m, Vector3(0, -0.16, 0.25), Vector3(1, 1.5, 1))
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		if larme:
			t += dt
			var q := fmod(t, 1.8)
			var y := maxf(global_position.y - 0.16 - 14.0 * maxf(0.0, q - 0.9) ** 2, bas)
			larme.global_position.y = y
			larme.visible = y > bas + 0.03
			larme.scale = Vector3(1, 1.5, 1) * clampf(q / 0.9, 0.1, 1.0)
			if q - dt < 0.0: pass
			elif y <= bas + 0.03 and not has_meta("tic"): set_meta("tic", 1); Jeu.son("tic", 0.7, clampf(0.8 - flaque.global_position.distance_to(h.global_position) * 0.07, 0.12, 0.7))
			if q < 0.5 and has_meta("tic"): remove_meta("tic")
			var g := h.global_position - flaque.global_position
			if Vector2(g.x, g.z).length() < 0.95 and absf(g.y) < 0.3 and h.etat == Heros.E.SOL: h._glisse_bleu = maxf(h._glisse_bleu, 0.95)      # ça glisse !
		if Jeu.pigment("jaune") or Jeu.fait("piece_huile") or monde.occupe or monde.histoire.scene: return
		var d := h.global_position - global_position
		if absf(d.y + 0.5) > 0.75 or Vector2(d.x, d.z).length() > 1.7: return
		monde.ui.invite(self, "ouvrir le robinet")
		if not (h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler")): return
		match k:
			"mure":
				Jeu.son("gorgee", 0.8)
				if not Jeu.fait("sirop"): Jeu.faire("sirop"); h.soigne()
				monde.histoire.dit([["", "Ça coule tout doucement. Ça sent la mûre."], ["plume", "C'est du sirop ! C'est très bon, mais ça n'éclaire rien du tout. Il y a d'autres tonneaux."]])
			"vinaigre":
				Jeu.son("atchoum")
				monde.histoire.dit([["", "ATCHOUM !", "aie"], ["plume", "Du vinaigre ! Même moi, ça me pique, et je n'ai pas de nez. Ce n'est pas celui-là."]])
			_:
				Jeu.son("gorgee", 1.2)
				await ObjetsF.prend(monde.histoire, "huile", null, [["plume", "Ça glisse, ça brille, ça ne sent rien : c'est l'huile ! Verse-la dans ton bocal. Pour une fois qu'il est vide, ça tombe bien."]])

# ---------------------------------------------------------------- la grosse tache, couchée sur la Lanterne : elle dort, et rien ne la réveille, sauf la cloche
class Dormeuse extends StaticBody3D:
	const GROS := 2.35
	var monde
	var corps: Node3D
	var peau: Corps
	var bulle: MeshInstance3D
	var age := 0.0
	var coups := 0                     # combien de coups de cloche elle a entendus
	var oubli := 0.0
	var _boing := 0.0
	var _scene := false
	func _init(w) -> void: monde = w
	func _ready() -> void:
		collision_layer = 1; collision_mask = 0
		set_meta("rebond", 10.5); set_meta("matiere", "toile")
		var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.98; c.shape = s; c.position.y = 1.55; add_child(c)
		corps = Formes.noeud(self, Vector3(0, 0.86, 0))
		peau = Corps.new("tache", true)
		corps.add_child(peau)
		peau.scale = Vector3.ONE * GROS
		peau.regle("vivant", 2.0 if Jeu.a_couleur("jaune") else -1.0)
		peau.dort = true
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.95, 1.0, 0.45); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.rim_enabled = true; m.roughness = 0.05
		bulle = Formes.pose(corps, Formes.boule(0.30, 14), m, Vector3(0.42, 0.95, 0.85))
		bulle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func secouee(n: int) -> void:
		coups = n; oubli = 6.5
		_boing = 1.0
		if n == 1:
			Formes.particules(monde.lieu, bulle.global_position, Color("eef4ff"), 8, 2.5, 0.06, 0.4, true)
			Jeu.son("boing", 0.55, 0.7)
			create_tween().tween_property(corps, "rotation:y", corps.rotation.y + 1.9, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Jeu.message.emit("Elle se retourne... et elle se rendort.", 2.2)
		elif n == 2:
			peau.dort = false
			Jeu.son("menu", 0.4, 0.9)
			Jeu.message.emit("Elle ouvre un œil !", 2.0)
		elif not _scene:
			_scene = true
			ObjetsF.reveil(monde.histoire, self)
	func debout(d: Vector3) -> void:
		peau.dort = false
		var w := create_tween().set_parallel()
		w.tween_property(corps, "rotation:y", atan2(d.x, d.z) - rotation.y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		w.tween_property(corps, "position:y", 1.7, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		w.chain().tween_property(corps, "position:y", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		Jeu.son("boing", 0.45)
		Jeu.son("menu", 0.35)
	func file(_d: Vector3) -> void:                       # elle saute dans le grand trou du clocher, les deux pointes sur les oreilles
		collision_layer = 0
		Jeu.son("elan", 0.6)
		var a := corps.global_position
		var b := Vector3(1.8, a.y - 16.0, 0.4)
		var w := create_tween()
		w.tween_method(func(k: float):
			corps.global_position = a.lerp(b, k) + Vector3.UP * (4.0 * k * (1.0 - k) * 9.0 if k < 1.0 else 0.0)
			corps.rotation.x = -5.0 * k, 0.0, 1.0, 0.1 if Jeu.vite else 1.35)
		w.tween_callback(queue_free)
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		if coups > 0 and not _scene:
			oubli -= dt
			if oubli <= 0.0: coups = 0; peau.dort = true
		_boing = move_toward(_boing, 0.0, 1.6 * dt)
		var s := sin(age * 1.9) if peau.dort else sin(age * 9.0) * 0.4
		corps.scale = Vector3(1.10 - 0.035 * s, 0.76 + 0.05 * s, 1.10 - 0.035 * s) * (Vector3.ONE + Vector3(0.10, -0.16, 0.10) * sin(_boing * 14.0) * _boing) if peau.dort else Vector3.ONE * (1.0 + 0.05 * s) + Vector3(0.10, -0.16, 0.10) * sin(_boing * 14.0) * _boing
		bulle.visible = peau.dort and _boing <= 0.0
		bulle.scale = Vector3.ONE * (0.55 + 0.45 * s)
		peau.vit(dt)
		peau.mine("humeur", 0.0 if peau.dort else 0.8)
		peau.os["pointe"].rotation = Vector3(0.10 * sin(age * 1.9), 0, 0.9 if peau.dort else 0.2 * sin(age * 7.0))
		var d := h.global_position - global_position
		if Jeu.fait("dormeuse_vue") or Vector2(d.x, d.z).length() > 4.6 or absf(d.y) > 2.0 or h.etat != Heros.E.SOL or monde.occupe or monde.histoire.scene: return
		Jeu.faire("dormeuse_vue")
		var hi = monde.histoire
		hi._debut()
		var q := global_position
		hi.plan(q + Vector3(d.x, 0, d.z).normalized() * 4.6 + Vector3(1.6, 3.2, 0), q + Vector3.UP * 1.3)
		await hi.dit([["plume", "La Lanterne ! Et... une tache. Énorme. Elle s'est couchée dessus.", "surpris"], ["plume", "Elle ronfle ! Pousse-la, pour voir... Non, attends. On n'a rien pour se défendre."],
			["plume", "Il faudrait qu'elle s'en aille toute seule. Une grosse, grosse frayeur. Quelque chose de très bruyant..."]])
		hi._fin()
		monde.cam.derriere()

# ---------------------------------------------------------------- la corde de la cloche : on tire quand la poignée est en haut, et l'élan grandit
class Corde extends Node3D:
	const PAS := 7.4                   # (2,3 secondes pour un aller et retour)
	const AMPLES := [0.0, 0.27, 0.48, 0.74]
	var monde
	var haut: float
	var a := 0.0
	var w := 0.0
	var ample := 0.0
	var elan := 0
	var tirage := 0.0
	var brin: Node3D
	var _cloche: Mobile
	var _son := 0.0
	func _init(m, o: Dictionary) -> void: monde = m; haut = o["haut"]
	func _ready() -> void:
		var chanvre := Formes.matiere(Color("d9c08a")); var bois := Formes.matiere(Color("8a5233"))
		var t := TorusMesh.new(); t.inner_radius = 0.10; t.outer_radius = 0.24; t.rings = 22; t.ring_segments = 8
		Formes.pose(self, t, bois, Vector3(0, haut, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		Formes.pose(self, Formes.cylindre(0.03, 0.03, 4.6, 6), chanvre, Vector3(0, haut + 0.22, 2.4), Vector3.ONE, Vector3(PI / 2, 0, 0))
		brin = Formes.noeud(self)
		Formes.pose(brin, Formes.cylindre(0.03, 0.03, haut - 1.0, 6), chanvre, Vector3(0, 1.35 + (haut - 1.0) / 2, 0.17))
		Formes.pose(brin, Formes.gelule(0.075, 0.42), bois, Vector3(0, 1.35, 0.17))
		Formes.pose(brin, Formes.boule(0.09, 10), chanvre, Vector3(0, 1.10, 0.17))
	func cloche() -> Mobile:
		if not is_instance_valid(_cloche): for x in monde.lieu.get_children(): if x is Mobile and x.m["type"] == "cloche": _cloche = x
		return _cloche
	func mure() -> bool: return elan == 0 or a > 0.35 * ample          # la poignée est en haut : c'est le moment
	func tire() -> void:
		var h: Heros = monde.heros
		tirage = 1.0
		h.cap = atan2(global_position.x - h.global_position.x, global_position.z - h.global_position.z)
		Jeu.son("grince", 1.3, 0.5)
		if mure():
			elan = mini(elan + 1, 3)
			ample = AMPLES[elan]
			w = -sqrt(PAS * maxf(ample * ample - a * a, 0.02))
			_sonne.call_deferred()
		else:
			elan = maxi(elan - 1, 0)
			ample = AMPLES[elan]
			w *= 0.35
			Jeu.message.emit("Trop tôt ! Tire quand la poignée est tout en haut.", 2.2)
	func _sonne() -> void:
		var n := elan
		await get_tree().create_timer(0.05 if Jeu.vite else 0.42).timeout
		Jeu.son("cloche", 0.62 - 0.05 * n, 0.45 + 0.28 * n)
		monde.cam.secoue(0.10 * n)
		if cloche(): Formes.particules(monde.lieu, _cloche.global_position + Vector3.DOWN * 2.6, Color("fff6d8"), 6 + 6 * n, 4.0 + 2.0 * n, 0.10, 0.6)
		for x in monde.lieu.get_children(): if x is Dormeuse and not x.is_queued_for_deletion(): x.secouee(n)
	func _physics_process(dt: float) -> void:
		w -= PAS * a * dt
		a += w * dt
		var q := pow(0.94 if elan else 0.7, dt)
		a *= q; w *= q; ample *= q
		if ample < 0.16: elan = 0
		var c := cloche()
		if c: c.m["a"] = a
		_son = maxf(0.0, _son - dt)
		if ample > 0.22 and absf(a) < 0.06 and _son <= 0.0 and tirage <= 0.0: _son = 0.7; Jeu.son("cloche", 0.62 - 0.05 * elan, 0.35 * ample / 0.74)
		var h: Heros = monde.heros
		if tirage > 0.0:
			tirage = maxf(0.0, tirage - dt * 2.2)
			h.modele.geste = "tire" if tirage > 0.0 else ""
			h.modele.tirage = tirage
			h.v = 0.0
		brin.position.y = lerpf(brin.position.y, 0.62 * a / 0.74 - (0.35 * sin(PI * tirage) if tirage > 0.0 else 0.0), minf(1.0, 14.0 * dt))
		if monde.occupe or monde.histoire.scene: return
		var d := h.global_position - global_position
		if absf(d.y) > 1.2 or Vector2(d.x, d.z).length() > 1.5: return
		monde.ui.invite(brin, "tirer" if elan == 0 else "tirer !" if mure() else "attendre")
		if tirage <= 0.0 and h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): tire()

# ---------------------------------------------------------------- la Lanterne elle-même, sur son pied
class LanterneHaut extends Node3D:
	var monde
	var parts := {}
	var flamme: Node3D
	var lum: OmniLight3D
	var goutte: Node3D
	var age := 0.0
	func _init(w) -> void: monde = w
	func _ready() -> void:
		var or_ := Formes.matiere(Color("e0a838"))
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(0.52, 0.0), Vector2(0.55, 0.07), Vector2(0.36, 0.13), Vector2(0.30, 0.10), Vector2(0.0, 0.08)], 28), or_)
		var n := Formes.noeud(self, Vector3(0, 0.10, 0)); parts["huile"] = n
		var hu := Formes.matiere(Color("d9b25e")); hu.set_shader_parameter("brillant", 1.0)
		Formes.pose(n, Formes.tour([Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.27, 0.09), Vector2(0.0, 0.10)], 20), hu)
		n = Formes.noeud(self, Vector3(0, 0.52, 0)); parts["meche"] = n
		Meche.tresse(n, 0.36)
		n = Formes.noeud(self, Vector3(0, 0.12, 0)); parts["verre"] = n
		Verre.globe(n, 1.35, 0.22)
		Formes.pose(n, Formes.tour([Vector2(0.27, 1.02), Vector2(0.34, 1.05), Vector2(0.20, 1.20), Vector2(0.09, 1.24), Vector2(0.10, 1.34), Vector2(0.0, 1.38)], 24), or_)
		flamme = Formes.noeud(self, Vector3(0, 0.55, 0))
		var fm := Formes.matiere(Color("ffd34d"), 1.4, false); fm.set_shader_parameter("vivant", 1.0)
		var co := Formes.matiere(Color("fff6d8"), 1.6, false); co.set_shader_parameter("vivant", 1.0)
		var p := []
		for i in 11: var k := i / 10.0; p.append(Vector2(0.17 * sin(PI * pow(k, 0.72)), 0.52 * k))
		Formes.pose(flamme, Formes.tour(p, 16), fm)
		Formes.pose(flamme, Formes.tour(p, 14), co, Vector3(0, 0.02, 0), Vector3(0.5, 0.55, 0.5))
		lum = OmniLight3D.new(); lum.light_color = Color("ffd98a"); lum.omni_range = 13.0; lum.position.y = 0.8
		add_child(lum)
		goutte = Formes.noeud(self, Vector3(0, 0.24, 0))
		var gm := Formes.matiere(Color("ffc928"), 0.9); gm.set_shader_parameter("vivant", 2.0)      # (la seule couleur de tout le bourg)
		Formes.pose(goutte, Formes.tour([Vector2(0.0, -0.13), Vector2(0.09, -0.10), Vector2(0.13, 0.0), Vector2(0.09, 0.09), Vector2(0.03, 0.19), Vector2(0.0, 0.24)], 14), gm)
		var fini := Jeu.pigment("jaune")
		for k in parts: montre(k, fini)
		flamme.visible = fini; lum.light_energy = 1.7 if fini else 0.0
		goutte.visible = not fini
	func montre(k: String, oui: bool) -> void:
		parts[k].visible = oui
		if oui and monde.histoire and monde.histoire.scene:
			parts[k].scale = Vector3.ONE * 0.6
			create_tween().tween_property(parts[k], "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func goutte_monte() -> void:
		Jeu.son("goutte", 0.8)
		create_tween().tween_property(goutte, "position:y", 0.62, 0.05 if Jeu.vite else 1.0).set_trans(Tween.TRANS_SINE)
	func allume() -> void:
		goutte.visible = false
		flamme.visible = true
		flamme.scale = Vector3.ONE * 0.1
		create_tween().tween_property(flamme, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(lum, "light_energy", 1.7, 0.8)
		Formes.particules(monde.lieu, flamme.global_position + Vector3.UP * 0.3, Color("ffd84a"), 24, 4.5, 0.10, 0.8, true)
	func _physics_process(dt: float) -> void:
		age += dt
		if flamme.visible: flamme.get_child(0).scale = Vector3(1.0 + 0.06 * sin(age * 13.0), 1.0 + 0.10 * sin(age * 9.0 + 1.0), 1.0 + 0.06 * sin(age * 11.0))
		if goutte.visible and not monde.histoire.scene: goutte.position.y = 0.24 + 0.02 * sin(age * 2.2)
		if Jeu.pigment("jaune") or not Jeu.fait("tache_reveillee") or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if absf(d.y + 1.0) > 1.2 or Vector2(d.x, d.z).length() > 2.3: return
		monde.ui.invite(self, "remonter la Lanterne")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): ObjetsF.remonter(monde.histoire, self)
