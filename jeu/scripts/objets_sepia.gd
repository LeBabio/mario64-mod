class_name ObjetsS
# Sépia (chapitre 5) : l'arbre à finir dans l'esquisse, les quatre visages perdus, l'horloge et ses manivelles, la chambre en haut de la tour.
# Le décor vient de outils/sepia.py ; les trois couches, de scripts/couches.gd.

const HEURE_BLANC := 7                                   # les aiguilles prises dans le blanc : on ne les bougera pas
const HEURES := {1: 2, 2: 3}                             # les deux autres horloges, au début

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"pousse": return Pousse.new(monde, o)
		"portrait":
			if Jeu.fait("portrait_" + String(o["qui"])): return null
			x = Portrait.new()
		"horloge": x = Horloge.new()
		"manivelle": x = Manivelle.new()
		"chambre": x = Chambre.new()
		"bosse": x = Bosse.new()
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

static func heure(c: int) -> int:
	if Jeu.fait("horloge") or c == 3: return HEURE_BLANC
	return int(Jeu.partie["etapes"].get("heure_%d" % c, HEURES[c]))
static func portraits() -> int: return ["muscade", "cannelle", "noisette", "bistre"].filter(func(q): return Jeu.fait("rendu_" + q)).size()

# ---------------------------------------------------------------- le tilleul : à peine un trait dans l'esquisse ; un peu de vert, et il aura toujours été là
class Pousse extends ObjetsC.Peignable:
	var feuilles: Array[Node3D] = []
	var mats: Array[ShaderMaterial] = []
	func construit() -> void:
		portee = 2.6
		var bois := Formes.matiere(Color("9a6a42"))
		var vert := Formes.matiere(Color("7fae45"))
		mats = [bois, vert]
		Formes.pose(self, Formes.cylindre(0.10, 0.05, 1.9, 8), bois, Vector3(0.03, 0.95, 0), Vector3.ONE, Vector3(0, 0, -0.05))
		for i in 7:
			var a := TAU * i / 7.0
			var y := 0.95 + 0.17 * i
			var n := Formes.noeud(self, Vector3(0.03, y, 0))
			n.rotation = Vector3(0, a, 0)
			Formes.pose(n, Formes.cylindre(0.035, 0.018, 0.6, 6), bois, Vector3(0, 0.16, 0.24), Vector3.ONE, Vector3(0.95, 0, 0))
			feuilles.append(Formes.pose(n, Formes.boule(0.26, 10), vert, Vector3(0, 0.34, 0.52), Vector3(1.0, 0.72, 1.0)))
		feuilles.append(Formes.pose(self, Formes.boule(0.30, 10), vert, Vector3(0.06, 2.1, 0)))
	func consigne() -> String: return "finir l'arbre"
	func eveil(vite: bool) -> void:
		for m in mats: m.set_shader_parameter("vivant", 1.0)
		for f in feuilles:
			if vite: f.scale *= 1.25
			else:
				var e: Vector3 = f.scale
				create_tween().tween_property(f, "scale", e * 1.25, 0.8).from(e * 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if vite: return
		Jeu.faire("tilleul")
		Jeu.son("pousse")
		Formes.particules(monde.lieu, global_position + Vector3.UP * 1.6, Color("7fae45"), 26, 5.0)
		monde.histoire.tilleul.call_deferred(global_position)

# ---------------------------------------------------------------- un visage au crayon, resté dans l'esquisse
class Portrait extends Node3D:
	var monde
	var o: Dictionary
	var m: Node3D
	var age := randf() * 6.0
	var pris := false
	func _ready() -> void:
		add_to_group("portraits")
		m = Formes.noeud(self)
		var bois := Formes.matiere(Color("c98b3a"))
		bois.set_shader_parameter("vivant", 1.0)
		var papier := Formes.matiere(Color("fff8e8"), 0.12, false)
		papier.set_shader_parameter("vivant", 1.0)
		Formes.pose(m, Formes.boite(Vector3(0.86, 1.02, 0.05)), papier)
		for s in [-1.0, 1.0]:
			Formes.pose(m, Formes.boite(Vector3(0.09, 1.20, 0.10)), bois, Vector3(s * 0.46, 0, 0))
			Formes.pose(m, Formes.boite(Vector3(1.0, 0.09, 0.10)), bois, Vector3(0, s * 0.55, 0))
		var c := Corps.new("pantin_" + String(o["qui"]), true)
		c.scale = Vector3(0.66, 0.66, 0.08)
		c.position = Vector3(0, -0.47, 0.06)
		m.add_child(c)
		var l := OmniLight3D.new()
		l.light_color = Color("ffd9a0"); l.light_energy = 1.1; l.omni_range = 4.0
		add_child(l)
	func _process(dt: float) -> void:
		age += dt
		m.position.y = 0.12 * sin(age * 1.9)
		var h: Heros = monde.heros
		var v: Vector3 = h.global_position - global_position                # il se tourne vers celui qui le cherche
		m.rotation.y = lerp_angle(m.rotation.y, atan2(v.x, v.z) - rotation.y + 0.25 * sin(age * 0.8), 1.0 - exp(-3.0 * dt))
		if pris: return
		if (h.global_position + Vector3.UP * 0.7).distance_to(global_position) > 1.45 or monde.occupe or monde.histoire.scene: return
		pris = true
		Jeu.faire("portrait_" + String(o["qui"]))
		Jeu.son("pages", 1.2); Jeu.son("vermillon", 1.1)
		Formes.particules(monde.lieu, global_position, Color("ffe2a8"), 22, 5.0)
		create_tween().tween_property(m, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		monde.histoire.portrait.call_deferred(String(o["qui"]))
		await get_tree().create_timer(0.4).timeout
		if is_inside_tree(): queue_free()

# ---------------------------------------------------------------- l'horloge de la tour : une heure par couche
class Horloge extends Node3D:
	var monde
	var o: Dictionary
	var petite: Node3D
	var grande: Node3D
	var _a := 0.0
	var _b := 0.0
	var _c := 0
	var mats: Array[ShaderMaterial] = []
	func _ready() -> void:
		add_to_group("horloges")
		var r: float = o["r"]
		var encre := Formes.matiere(Color("4a2c22"))
		mats = [encre]
		petite = Formes.noeud(self); grande = Formes.noeud(self)
		Formes.pose(petite, Formes.boite(Vector3(0.15, r * 0.52, 0.05)), encre, Vector3(0, r * 0.24, 0.02))
		Formes.pose(petite, Formes.boule(0.15, 10), encre, Vector3(0, r * 0.50, 0.02), Vector3(1.0, 1.25, 0.3))
		Formes.pose(grande, Formes.boite(Vector3(0.09, r * 0.86, 0.05)), encre, Vector3(0, r * 0.38, 0.08))
		Formes.pose(self, Formes.boule(0.13, 12), encre, Vector3(0, 0, 0.08), Vector3(1, 1, 0.6))
		_c = Couches.ici_static
		_a = -TAU * ObjetsS.heure(_c) / 12.0
	func _process(dt: float) -> void:
		var c := Couches.ici_static
		if c == 0: return
		var but := -TAU * ObjetsS.heure(c) / 12.0
		if c != _c: _c = c; _a = but
		_a = lerp_angle(_a, but, 1.0 - exp(-9.0 * dt))
		_b = lerpf(_b, 0.0, 1.0 - exp(-5.0 * dt))
		petite.rotation.z = _a
		grande.rotation.z = _b
	func tourne() -> void: _b += TAU                        # la grande aiguille fait le tour

class Manivelle extends Node3D:
	var monde
	var o: Dictionary
	var rayon := 0.9
	var roue: Node3D
	var _r := 0.0
	var _but := 0.0
	var reste := 0.0
	func _ready() -> void:
		add_to_group("frappable")
		var fer := Formes.matiere(Color("8a5a38")); var or_ := Formes.matiere(Color("e0a92e")); var rouge := Formes.matiere(Color("b8503a"))
		Formes.pose(self, Formes.boite(Vector3(0.9, 1.0, 0.6)), fer, Vector3(0, 0.5, 0))
		Formes.pose(self, Formes.boite(Vector3(1.06, 0.14, 0.76)), or_, Vector3(0, 1.05, 0))
		roue = Formes.noeud(self, Vector3(0, 0.62, 0.36))
		var t := TorusMesh.new()
		t.inner_radius = 0.40; t.outer_radius = 0.52
		Formes.pose(roue, t, or_, Vector3(0, 0, 0.08), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for i in 3: Formes.pose(roue, Formes.boite(Vector3(0.09, 0.92, 0.06)), or_, Vector3(0, 0, 0.08), Vector3.ONE, Vector3(0, 0, PI * i / 3.0))
		Formes.pose(roue, Formes.cylindre(0.075, 0.075, 0.34, 10), rouge, Vector3(0, 0.46, 0.26), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var corps := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.0, 1.1, 0.75)
		s.shape = b; s.position.y = 0.55
		corps.add_child(s)
		add_child(corps)
	func frappe(_genre: String, _h) -> void:
		if reste > 0.0 or monde.histoire.scene or not visible: return
		if Jeu.fait("horloge"): Jeu.son("toc"); return
		if not Jeu.fait("tampon") and get_tree().get_first_node_in_group("tampon"):
			reste = 0.6
			Jeu.son("coince")
			Jeu.message.emit("Quelque chose de très lourd est assis sur la place : la manivelle ne tourne pas.", 3.0)
			return
		reste = 0.45
		_but -= TAU / 6.0
		var c := int(o["id"])
		var n := ObjetsS.heure(c) % 12 + 1
		Jeu.partie["etapes"]["heure_%d" % c] = n
		Jeu.sauver()
		Jeu.son("manivelle")
		for x in get_tree().get_nodes_in_group("horloges"): x.tourne()
		if ObjetsS.heure(1) == ObjetsS.HEURE_BLANC and ObjetsS.heure(2) == ObjetsS.HEURE_BLANC: monde.histoire.horloge_juste.call_deferred()
		else:
			Jeu.son("cloche", 1.25, 0.45)
			Jeu.message.emit("%s : %d heure%s" % [["", "L'horloge de l'esquisse", "L'horloge de la peinture"][c], n, "s" if n > 1 else ""], 1.8)
	func _physics_process(dt: float) -> void:
		reste = maxf(0.0, reste - dt)
		_r = lerpf(_r, _but, 1.0 - exp(-10.0 * dt))
		roue.rotation.z = _r

# ---------------------------------------------------------------- la chambre de Garance, en haut : un petit lit, une fenêtre sur toute la ville, un tableau sous un drap
class Chambre extends Node3D:
	var monde
	var o: Dictionary
	var drap: Node3D
	func _solide(e: Vector3, p: Vector3) -> void:
		var corps := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = e
		s.shape = b
		corps.position = p
		corps.add_child(s)
		add_child(corps)
	func _ready() -> void:
		add_to_group("chambres")
		var bois := Formes.matiere(Color("a8703c")); var blanc := Formes.matiere(Color("fff6e6")); var rouge := Formes.matiere(Color("b8503a")); var or_ := Formes.matiere(Color("e0a92e"))
		# le lit
		var lit := Formes.noeud(self, Vector3(-2.3, 0, 1.3)); lit.rotation.y = 0.5
		Formes.pose(lit, Formes.boite(Vector3(1.0, 0.34, 1.9)), bois, Vector3(0, 0.25, 0))
		Formes.pose(lit, Formes.boite(Vector3(0.94, 0.22, 1.84)), blanc, Vector3(0, 0.50, 0))
		Formes.pose(lit, Formes.boite(Vector3(1.0, 0.10, 1.25)), rouge, Vector3(0, 0.62, 0.30))
		Formes.pose(lit, Formes.boule(0.30, 12), blanc, Vector3(0, 0.68, -0.66), Vector3(1.25, 0.5, 0.8))
		Formes.pose(lit, Formes.boite(Vector3(1.06, 0.95, 0.10)), bois, Vector3(0, 0.55, -0.98))
		_solide(Vector3(1.5, 0.66, 1.9), Vector3(-2.3, 0.33, 1.3))
		# le tabouret, les pots, les pinceaux
		var t := Formes.noeud(self, Vector3(0.9, 0, -1.9))
		Formes.pose(t, Formes.cylindre(0.34, 0.30, 0.10, 16), bois, Vector3(0, 0.55, 0))
		for i in 3: Formes.pose(t, Formes.cylindre(0.035, 0.035, 0.55, 6), bois, Vector3(cos(TAU * i / 3) * 0.22, 0.27, sin(TAU * i / 3) * 0.22))
		for i in 3: Formes.pose(t, Formes.cylindre(0.085, 0.075, 0.16, 12), Formes.matiere([Color("f4b81f"), Color("2f7fd0"), Color("e2492f")][i]), Vector3(cos(TAU * i / 3 + 0.5) * 0.16, 0.68, sin(TAU * i / 3 + 0.5) * 0.16))
		# le tableau
		var c := Formes.noeud(self, Vector3(-0.6, 0, -2.1)); c.rotation.y = 0.12; c.scale = Vector3.ONE * 0.62
		Objets.Toile.chevalet(c, "sepia", 3.0, 2.25)
		drap = Formes.noeud(c, Vector3(0, 2.2, 0.16))
		var plis := Formes.matiere(Color("fbf3e2"), 0.0, false)
		Formes.pose(drap, Formes.boite(Vector3(3.5, 0.16, 0.5)), plis, Vector3(0, 1.30, -0.10))
		for i in 9: Formes.pose(drap, Formes.cylindre(0.23, 0.28, 2.5 + 0.18 * (i % 3), 10), plis, Vector3(-1.56 + 0.39 * i, 0.08 - 0.09 * (i % 3), 0.02 * (i % 2)), Vector3(1.0, 1.0, 0.5))
		_solide(Vector3(2.0, 2.4, 0.8), Vector3(-0.6, 1.2, -2.2))
		if Jeu.fait("chapitre5"): drap.visible = false
	func devoile() -> void:
		Jeu.son("voile")
		if Jeu.vite: drap.visible = false; return
		var tw := create_tween().set_parallel()
		tw.tween_property(drap, "position", drap.position + Vector3(0.6, -2.0, 0.7), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(drap, "scale", Vector3(0.9, 0.12, 1.6), 1.1).set_ease(Tween.EASE_IN)
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if absf(d.y) > 1.6 or Vector2(d.x, d.z).length() > 3.4 or monde.occupe or monde.histoire.scene or h.etat != Heros.E.SOL: return
		if not Jeu.fait("chapitre5"): monde.histoire.la_chambre(self); return
		if Vector2(d.x + 0.6, d.z + 1.2).length() > 1.5: return
		monde.ui.invite(self, "regarder")
		if h.controle and Input.is_action_just_pressed("parler"): monde.histoire.revoir_sepia()

# ---------------------------------------------------------------- sous le blanc, quelqu'un
class Bosse extends StaticBody3D:
	var monde
	var o: Dictionary
	func _ready() -> void:
		var m := Formes.matiere(Color("fbf8f1"))
		Formes.pose(self, Formes.gelule(0.44, 1.25), m, Vector3(0, 0.55, 0), Vector3(1.05, 1.0, 0.9))
		Formes.pose(self, Formes.boule(0.40, 14), m, Vector3(0, 1.16, 0), Vector3(1.0, 0.95, 0.95))
		Formes.pose(self, Formes.boule(0.72, 14), m, Vector3(0, 0.0, 0), Vector3(1.0, 0.32, 1.0))
		for s in [-1.0, 1.0]: Formes.pose(self, Formes.boule(0.20, 10), m, Vector3(s * 0.44, 0.62, 0.10), Vector3(1.0, 1.5, 1.0))
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.42; k.height = 1.6
		c.shape = k; c.position.y = 0.8
		add_child(c)
	func _physics_process(_dt: float) -> void:
		if Jeu.fait("vu_bosse") or not visible or monde.histoire.scene or monde.occupe: return
		if monde.heros.global_position.distance_to(global_position) < 3.2 and monde.heros.etat == Heros.E.SOL: monde.histoire.sous_le_blanc(global_position)
