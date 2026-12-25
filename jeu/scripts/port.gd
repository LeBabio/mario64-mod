class_name Port
# Le petit phare du bourg, au bout de la jetée de l'ouest (outils/port.py) : l'ardoise d'Ambre, les trois morceaux à retrouver une fois le jaune revenu
# (le verre chez Ambre, l'huile dans la cave de Mimosa, la mèche sur le toit du théâtre : objets_lanterne.gd), la lampe qu'on remonte, et les bateaux.
# Rien n'y oblige. Au bout : un éclat, et un bocal plus grand.
const PIECES := {"verre": "le verre", "huile": "l'huile", "meche": "la mèche"}

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"ardoise": return Ardoise.new(monde)
		"phare_lampe": return Lampe.new(monde)
		"flottille": return Flottille.new(monde)
	return null

static func trouvees() -> int: return PIECES.keys().filter(func(k): return Jeu.fait("piece_" + k)).size()
static func manque() -> String:
	var l: Array = PIECES.keys().filter(func(k): return not Jeu.fait("piece_" + k)).map(func(k): return PIECES[k])
	return "" if l.is_empty() else l[0] if l.size() == 1 else ", ".join(l.slice(0, -1)) + " et " + l[-1]
static func attend() -> bool: return Jeu.pigment("jaune") and not Jeu.fait("phare_bourg") and not Lecon.en_cours()
static func fil(hi) -> String:                            # ce qu'en dit Plume (rien, si ce n'est pas le moment)
	if not attend(): return ""
	var n: String = hi.monde.nom
	if not n in ["bourg", "maison_lanternes", "maison_cave", "maison_boulangerie"]: return ""
	if trouvees() == 3: return "Un verre, de l'huile, une mèche : on a tout pour le petit phare ! Il est à l'ouest du bourg, au bout de la jetée."
	if not Jeu.fait("ardoise_lue"): return "Tu as vu, à l'ouest, derrière le moulin ? Une jetée, et un petit phare tout éteint. Avec ton jaune, on pourrait peut-être..." if n == "bourg" else ""
	var l := []
	if not Jeu.fait("piece_verre") and n != "maison_cave": l.append("Le verre du petit phare est chez Ambre. Sa maison est au sud-est du bourg, juste après la place du marché." if n == "bourg" else "Le verre doit être quelque part au milieu de toutes ces lampes...")
	if not Jeu.fait("piece_huile") and n != "maison_lanternes": l.append({"maison_cave": "Tu entends ? Ça goutte. De l'huile, ça glisse, et ça vient d'en haut.", "maison_boulangerie": "La cave ? Il y a une trappe dans le plancher, juste là."}.get(n, "L'huile du petit phare est dans la cave de Mimosa : sous la boulangerie, sur la place."))
	if not Jeu.fait("piece_meche") and n == "bourg": l.append("La mèche du petit phare sèche sur le toit du théâtre, au nord-ouest. On repeignait la corniche : il doit rester des planches, derrière.")
	return "" if l.is_empty() else l[hi.suite("pieces", l.size())]

# ---------------------------------------------------------------- les scènes
static func lit(hi, x: Ardoise) -> void:
	hi._debut()
	hi.h.visible = false                     # (le nez sur l'ardoise : on la lit par ses yeux)
	hi.plan(x.global_position + x.global_basis * Vector3(0.10, 1.40, 1.75), x.global_position + x.global_basis * Vector3(0.0, 1.24, 0))
	Jeu.son("menu")
	if Jeu.fait("phare_bourg"):
		await hi.dit([["", "L'ardoise a été essuyée. Dessous, on lit encore un peu. Dessus, c'est tout frais :"], ["", "« REMONTÉ ! Et ce n'est même pas moi. Qui que tu sois : merci. Ambre. »"], ["plume", "Elle a dessiné un soleil. Il a ton pinceau dans la main."]])
	else:
		await hi.dit([["", "Une ardoise. C'est l'écriture d'Ambre, celle qui allume les lanternes."],
			["", "« GRAND NETTOYAGE ! Le petit phare est démonté. Le verre est chez moi. L'huile est dans la cave de Mimosa. La mèche sèche sur le toit du théâtre. »"],
			["", "« On remonte tout demain matin. »"]])
		if not Jeu.pigment("jaune"): await hi.dit([["plume", "Demain matin... C'était ce matin. Et il n'y a plus une étincelle pour l'allumer. La Lanterne d'abord, Ocre !"]])
		elif not Jeu.fait("ardoise_lue"):
			await hi.dit([["plume", "Demain matin... Et le lendemain, tout était gris. Personne n'est revenu."],
				["plume", "Un phare, même un petit, ça sert à dire : par ici, il y a quelqu'un. On le remonte ?"]] + ([["plume", "Et regarde : on a déjà %s !" % _deja()]] if trouvees() else []))
			Jeu.faire("ardoise_lue")
		else: await hi.dit([["plume", "Il nous manque encore %s." % manque() if trouvees() < 3 else "On a tout ! L'escalier fait le tour, on monte."]])
	hi.h.visible = true
	hi._fin()
	hi.monde.cam.derriere()
	Jeu.sauver()
	Jeu.compte_change.emit()
static func _deja() -> String:
	var l: Array = PIECES.keys().filter(func(k): return Jeu.fait("piece_" + k)).map(func(k): return PIECES[k])
	return l[0] if l.size() == 1 else ", ".join(l.slice(0, -1)) + " et " + l[-1]

static func sous_titre() -> String: return "pour le petit phare  ·  %d / 3" % trouvees() if Jeu.fait("ardoise_lue") else "ça manque sûrement à quelqu'un"
static func suite_piece() -> Array:                        # ce que Plume ajoute quand on en trouve une
	if trouvees() == 3: return [["plume", "Et de trois ! Au petit phare, maintenant, au bout de la jetée !" if Jeu.fait("ardoise_lue") else "Un verre, de l'huile, une mèche... C'est une lampe en morceaux ! Dis, le petit phare, à l'ouest, au bout de la jetée : il est éteint, non ?"]]
	return []
static func prend(hi, k: String, x: Node3D, dit: Array) -> void:
	hi._debut()
	hi.h.figer()
	Jeu.faire("piece_" + k)
	Jeu.sauver()
	Jeu.son("cadeau")
	Formes.particules(hi.monde.lieu, hi.h.global_position + Vector3.UP * 2.0, Color("fff3d0"), 20, 5.0, 0.10, 0.7, true)
	if x: x.queue_free()
	hi.monde.ui.banniere(PIECES[k].substr(0, 1).to_upper() + PIECES[k].substr(1), Color("6d5a55"), sous_titre())
	await hi.attend(1.9)
	hi.h.liberer()
	await hi.dit(dit + suite_piece())
	hi._fin()

static func rallumer(hi, x: Lampe) -> void:
	var h: Heros = hi.h
	hi._debut()
	var p := x.global_position
	var d := h.global_position - p; d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else x.global_basis.z
	h.cap = atan2(-d.x, -d.z)
	h.figer()
	hi.plan(p + d * 2.9 + d.cross(Vector3.UP) * 2.3 + Vector3.UP * 0.9, p + Vector3.UP * 0.45)
	await hi.attend(0.7)
	for q in [["huile", "gorgee"], ["meche", "tic"], ["verre", "verre"]]:
		x.montre(q[0], true)
		Jeu.son(q[1])
		await hi.attend(0.75)
	h.liberer()
	await hi.dit([["plume", "Il ne lui manque plus que le feu. Et le feu, Ocre, c'est toi qui l'as."]])
	x.allume()
	Jeu.son("lampe")
	await hi.attend(1.1)
	# de la plage : le rayon part vers la mer
	var b := x.global_basis                  # (z : vers la ville)
	hi.vol(hi.vue(p + b * Vector3(10.0, -0.6, 13.0), p + b * Vector3(-1.0, 0.0, -5.0)), hi.vue(p + b * Vector3(12.0, 0.6, 14.0), p + b * Vector3(-1.0, 0.2, -5.0)), 5.0)
	Jeu.son("phare")
	Jeu.faire("phare_bourg")
	Jeu.sauver()
	x.tourne = true
	for f in hi.monde.lieu.get_children(): if f is Flottille: f.salue()
	await hi.attend(2.6)
	await hi.dit([["plume", "Il tourne ! Regarde, ça va jusqu'au bout de la mer.", "emerveille"],
		["plume", "Si quelqu'un s'est perdu, là-bas, maintenant il sait où c'est, chez nous."],
		["plume", "Et l'huile est toute versée... Garde donc le bocal : il est bien plus grand que les tiens !"]])
	Habitants.donner({"pot": 1}, hi.monde)
	hi._fin()
	hi.monde.cam.derriere()
	Jeu.compte_change.emit()

# ---------------------------------------------------------------- l'ardoise, dans la niche du petit phare
class Ardoise extends Node3D:
	var monde
	func _init(w) -> void: monde = w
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
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := to_local(h.global_position)
		if absf(d.x) > 1.4 or absf(d.y) > 1.2 or d.z > 2.4 or d.z < -0.3 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "lire l'ardoise")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): Port.lit(monde.histoire, self)

# ---------------------------------------------------------------- la lampe : trois morceaux, une flamme, et deux rayons qui font le tour
class Lampe extends Node3D:
	var monde
	var parts := {}
	var flamme: Node3D
	var halo := ShaderMaterial.new()
	var rayons: Node3D
	var tourne := false
	var force := 0.0
	var age := 0.0
	func _init(w) -> void: monde = w
	func _ready() -> void:
		var or_ := Formes.matiere(Color("e0a838"))
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(0.44, 0.0), Vector2(0.47, 0.06), Vector2(0.31, 0.11), Vector2(0.26, 0.09), Vector2(0.0, 0.07)], 26), or_)
		var n := Formes.noeud(self, Vector3(0, 0.08, 0)); parts["huile"] = n
		var hu := Formes.matiere(Color("d9b25e")); hu.set_shader_parameter("brillant", 1.0)
		Formes.pose(n, Formes.tour([Vector2(0.0, 0.0), Vector2(0.21, 0.0), Vector2(0.24, 0.08), Vector2(0.0, 0.09)], 20), hu)
		n = Formes.noeud(self, Vector3(0, 0.45, 0)); parts["meche"] = n
		ObjetsF.Meche.tresse(n, 0.32)
		n = Formes.noeud(self, Vector3(0, 0.10, 0)); parts["verre"] = n
		ObjetsF.Verre.globe(n, 1.12, 0.22)
		Formes.pose(n, Formes.tour([Vector2(0.22, 0.85), Vector2(0.28, 0.87), Vector2(0.17, 0.99), Vector2(0.08, 1.03), Vector2(0.08, 1.11), Vector2(0.0, 1.14)], 24), or_)
		flamme = Formes.noeud(self, Vector3(0, 0.46, 0))
		var fm := Formes.matiere(Color("ffd34d"), 1.4, false); var co := Formes.matiere(Color("fff6d8"), 1.6, false)
		var p := []
		for i in 11: var k := i / 10.0; p.append(Vector2(0.14 * sin(PI * pow(k, 0.72)), 0.42 * k))
		Formes.pose(flamme, Formes.tour(p, 16), fm)
		Formes.pose(flamme, Formes.tour(p, 14), co, Vector3(0, 0.02, 0), Vector3(0.5, 0.55, 0.5))
		halo.shader = preload("res://shaders/halo.gdshader")
		halo.set_shader_parameter("teinte", Vector3(1.0, 0.78, 0.36))
		var q := QuadMesh.new(); q.size = Vector2(3.4, 3.4)
		Formes.pose(self, q, halo, Vector3(0, 0.62, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rayons = Formes.noeud(self, Vector3(0, 0.62, 0))
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/rayon_phare.gdshader")
		for s in [0.0, PI]:
			var c := Formes.cylindre(2.5, 0.20, 24.0, 22)          # (couché : la pointe dans la lampe)
			var x := Formes.pose(rayons, c, m, Vector3(0, 0, -12.6).rotated(Vector3.UP, s), Vector3.ONE, Vector3(-PI / 2, s, 0))
			x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rayons.set_meta("mat", m)
		var fini := Jeu.fait("phare_bourg")
		for k in parts: parts[k].visible = fini
		flamme.visible = fini
		tourne = fini; force = 1.0 if fini else 0.0
		_eclaire()
	func montre(k: String, oui: bool) -> void:
		parts[k].visible = oui
		parts[k].scale = Vector3.ONE * 0.6
		create_tween().tween_property(parts[k], "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func allume() -> void:
		flamme.visible = true
		flamme.scale = Vector3.ONE * 0.1
		create_tween().tween_property(flamme, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Formes.particules(monde.lieu, flamme.global_position + Vector3.UP * 0.3, Color("ffd84a"), 24, 4.5, 0.10, 0.8, true)
	func _eclaire() -> void:
		halo.set_shader_parameter("force", (0.75 + 0.05 * sin(age * 7.0)) * (force if tourne else 0.5 if flamme.visible else 0.0))
		rayons.visible = force > 0.01
		rayons.get_meta("mat").set_shader_parameter("force", force)
	func _process(dt: float) -> void:
		if not flamme.visible: return
		age += dt
		flamme.get_child(0).scale = Vector3(1.0 + 0.06 * sin(age * 13.0), 1.0 + 0.10 * sin(age * 9.0 + 1.0), 1.0 + 0.06 * sin(age * 11.0))
		if tourne: force = move_toward(force, 1.0, dt / 1.6); rayons.rotation.y += 0.55 * dt
		_eclaire()
	func _physics_process(_dt: float) -> void:
		if Jeu.fait("phare_bourg") or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if absf(d.y + 0.9) > 0.9 or Vector2(d.x, d.z).length() > 1.9: return
		var tout: bool = Port.trouvees() == 3 and Jeu.pigment("jaune")
		monde.ui.invite(self, "remonter la lampe" if tout else "regarder la lampe")
		if not (h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler")): return
		if tout: Port.rallumer(monde.histoire, self)
		else: monde.histoire.dit([["plume", "Un pied de lampe, et rien dessus. Il manque %s." % Port.manque()]] + ([] if Jeu.fait("ardoise_lue") else [["plume", "Il y a une ardoise, en bas. Elle en sait peut-être plus."]]))

# ---------------------------------------------------------------- trois bateaux de papier. Tant que le phare dort, ils attendent ; quand il s'allume, ils partent (s'il y a de l'eau)
class Flottille extends Node3D:
	const TOUR := Vector2(10.5, 7.5)
	var monde
	var bateaux: Array[Node3D] = []
	var age := 0.0
	var allure := 0.0
	func _init(w) -> void: monde = w
	static func coque(c: Color) -> MeshInstance3D:        # un bateau plié : deux flancs qui se rejoignent aux pointes, et la voile au milieu
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(0, 0.62, 1.35); var b := Vector3(0, 0.62, -1.35)
		var g := Vector3(-0.46, 0.44, 0); var d := Vector3(0.46, 0.44, 0)
		var q0 := Vector3(0, -0.12, 0.62); var q1 := Vector3(0, -0.12, -0.62)
		var v := Vector3(0, 1.30, 0); var v0 := Vector3(0, 0.30, 0.62); var v1 := Vector3(0, 0.30, -0.62)
		var gv := Vector3(-0.20, 0.30, 0); var dv := Vector3(0.20, 0.30, 0)
		for t in [[a, g, q0], [g, q1, q0], [g, b, q1], [a, q0, d], [d, q0, q1], [d, q1, b], [v, v0, gv], [v, gv, v1], [v, dv, v0], [v, v1, dv]]:
			var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
			if n.dot((t[0] + t[1] + t[2]) / 3.0 * Vector3(1, 0, 0)) < 0.0: n = -n
			for p in t: st.set_normal(n); st.add_vertex(p)
			for p in [t[0], t[2], t[1]]: st.set_normal(n); st.add_vertex(p)
		var x := MeshInstance3D.new(); x.mesh = st.commit(); x.material_override = Formes.matiere(c, 0.0, false)
		return x
	func _ready() -> void:
		for i in 3:
			var n := Formes.noeud(self)
			n.add_child(coque([Color("fbf3e2"), Color("f4d9d2"), Color("d6e6ee")][i]))
			bateaux.append(n)
		allure = 1.0 if Jeu.fait("phare_bourg") and Jeu.pigment("bleu") else 0.0
		_place(0.0)
	func salue() -> void:
		if Jeu.pigment("bleu"): create_tween().tween_property(self, "allure", 1.0, 3.0)
	func _place(dt: float) -> void:
		age += allure * dt
		var eau := Jeu.pigment("bleu")
		for i in 3:
			var k: float = 0.16 * age * TAU / 8.0 + [2.55, 3.35, 4.45][i]      # (au départ : du côté du phare)
			var p: Vector3 = Vector3(sin(k) * TOUR.x, 0, cos(k) * TOUR.y) * [1.0, 1.10, 0.86][i]
			var t := Time.get_ticks_msec() * 0.001 + i * 2.1
			bateaux[i].position = p + Vector3.UP * (0.05 * sin(t * 1.4) if eau else -0.02)
			bateaux[i].rotation = Vector3(0.05 * sin(t * 1.1) if eau else 0.0, atan2(cos(k) * TOUR.x, -sin(k) * TOUR.y), 0.08 * sin(t * 0.9) if eau else [0.10, -0.14, 0.05][i])
	func _process(dt: float) -> void: _place(dt)
