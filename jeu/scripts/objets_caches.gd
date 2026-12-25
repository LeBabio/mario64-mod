class_name ObjetsK
# Les tableaux cachés et ce qu'on y trouve : la toile qu'il faut regarder à la loupe, les nuages qu'on appelle, les cadeaux.

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"cache": x = Cache.new()
		"appel": x = Appel.new()
		"nuage": x = Nuage.new()
		"don": x = Don.new()
		"cadenas": x = Cadenas.new()
		"rond": x = Rond.new()
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

# les cadeaux : ce qu'ils donnent, et ce que Plume en dit
const DONS := {
	"avion": {"nom": "L'avion de papier", "touches": ["clic gauche en l'air, et garder", "X en l'air, et garder"], "quoi": "Saute, puis garde le bouton du pinceau : Plume se plie en avion et t'emporte très loin.",
		"dit": [["plume", "Oh ! Un pliage de Garance ! Regarde : on rabat les ailes, on marque le pli..."], ["plume", "Je sais me plier en avion ! Saute du bord de l'île, et garde le bouton du pinceau. Je te porterai loin, très loin !"]]},
	"ricochet": {"nom": "Le ricochet", "touches": ["un saut en longueur, au-dessus d'un lac", "un saut en longueur, au-dessus d'un lac"], "quoi": "Dans tous les lacs, un saut en longueur rebondit trois fois sur l'eau.",
		"dit": [["plume", "Trois bonds sur l'eau, comme un galet plat ! Ça marche dans tous les lacs, tu crois ?"], ["plume", "La Vallée ! La cascade des Collines ! La mer des îles ! Oh, il faut qu'on essaie."]]},
	"souffle": {"nom": "Le grand souffle", "touches": ["clic gauche, sous l'eau", "X, sous l'eau"], "quoi": "Ocre part comme une torpille : plus fort que les courants, et de quoi ouvrir les grosses huîtres des autres lacs.",
		"dit": [["plume", "Tu as les joues toutes rondes ! On dirait que tu vas t'envoler."], ["plume", "Il y a de grosses huîtres bien fermées dans les lacs du monde. Avec un souffle pareil, elles n'ont qu'à bien se tenir !"]]},
	"compas": {"nom": "Le grand compas de cuivre", "touches": ["clic gauche en l'air, près d'un anneau de cuivre", "X en l'air, près d'un anneau de cuivre"], "quoi": "Sa pointe se plante dans l'anneau : on se balance, le stick donne de l'élan. Saut pour s'élancer, encore un coup pour passer à l'anneau suivant.",
		"dit": [["plume", "Des anneaux de cuivre ! J'en ai vu à la Mine, à la Fête, un peu partout. Je croyais que c'était pour faire joli !"], ["plume", "Saute, plante le compas, et balance-toi. Lâche quand tu montes, pas quand tu descends !"]]},
	"ailes": {"nom": "Les grandes ailes", "touches": ["sauter, puis garder Espace", "sauter, puis garder A"], "quoi": "Plume ouvre les ailes, et attend le vent : on plane presque deux fois plus loin, partout.",
		"dit": [["plume", "J'ai ouvert les ailes, et j'ai... attendu. Et ça a MARCHÉ !"], ["plume", "Tous ces toits, toutes ces îles où on n'arrivait pas tout à fait. On va y arriver !"]]},
	"coup": {"nom": "Le coup de pinceau", "touches": ["clic gauche", "X"], "quoi": "Il repeint les maisons et les objets, casse les caisses, et étourdit les ennemis.", "dit": []},
	"biscuit": {"nom": "Le petit bonhomme en biscuit", "touches": ["tout le temps", "tout le temps"], "quoi": "Quand on te cogne, ton bocal se renverse deux fois moins.",
		"dit": [["plume", "Un bonhomme en pain d'épices, avec un béret ! Garance l'a fait à ton image."], ["plume", "Mange-le. Si, si, il est là pour ça ! ...Alors ? Tu te sens plus costaud ?"]]},
	"secrets": {"nom": "La carte des secrets", "touches": ["M", "croix directionnelle, vers le bas"], "quoi": "Tes cartes montrent maintenant ce qui reste à trouver : éclats, croquis, toiles cachées et cadeaux.",
		"dit": [["plume", "Une page arrachée... C'est l'écriture de Garance ! « Pour ne pas oublier où j'ai tout caché. »"], ["plume", "Je la glisse dans tes cartes. Maintenant, on sait où chercher !"]]},
	"chapeau": {"nom": "Le chapeau de papier", "touches": ["tout le temps", "tout le temps"], "quoi": "Plié dans la dernière page d'un cahier. Mimosa peut te le garder, si tu préfères ton béret.", "dit": []},
	"couteau": {"nom": "Le couteau à palette", "touches": ["tout seul", "tout seul"], "quoi": "Ocre sait séparer les couleurs. Une goutte verte, orange ou violette remplit aussi les deux bocaux d'où elle vient.", "dit": []},
	"carte": {"nom": "La carte de Sienne", "touches": ["M", "croix directionnelle, vers le bas"], "quoi": "Elle est presque blanche. Chaque point de vue (un petit cadre, un fanion rouge) en dessine un morceau.", "dit": []},
	"fixatif": {"nom": "Le flacon de Fusain", "touches": ["accroupi (Maj) sur de la peinture fraîche : clic gauche", "accroupi (LB) sur de la peinture fraîche : X"], "quoi": "La peinture fraîche autour de toi ne sèche plus jamais, et les gommes ne l'emportent plus. Trois souffles ; un banc remplit le flacon.",
		"dit": [["plume", "Il t'a donné son flacon... Il fait comme si ce n'était rien. Regarde, il a les joues toutes rouges.", "content"], ["plume", "Accroupis-toi sur un trait encore frais, et souffle dans le petit tuyau. Il gardera son pouvoir pour toujours !"]]},
	"eau": {"nom": "L'eau claire", "touches": ["C : tout au bout de la palette", "la croix : tout au bout de la palette"], "quoi": "Elle enlève ce que tu as peint par terre, large, sans rien coûter. Deux attaques au sol, et tout le lieu est propre.",
		"dit": [["plume", "De l'eau. Juste de l'eau. C'est le plus beau cadeau pour quelqu'un qui en met partout.", "malin"]]},
	"loupe": {"nom": "La loupe de Safran", "touches": ["V : regarder par ses yeux.  R : viser", "clic du stick droit : regarder.  RB : viser"], "quoi": "Ce qui est caché brille quand on le regarde. Vise longtemps ce qui n'est pas encore dessiné.", "dit": []},
}

# ---------------------------------------------------------------- le cadenas de Fusain : un gros dessin au charbon, en travers de la porte du nord
class Cadenas extends StaticBody3D:
	const NOIR := Color("35313c")
	var monde
	var o: Dictionary
	var rayon := 1.6
	var n: Node3D
	var t := 0.0
	func coeur() -> Vector3: return global_position + Vector3.UP * 1.7
	func _ready() -> void:
		add_to_group("frappable")
		collision_layer = 1; collision_mask = 0
		var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(5.0, 4.4, 0.35); c.shape = b; c.position.y = 2.2
		add_child(c)
		n = Formes.noeud(self)
		var m := Formes.matiere(NOIR); m.set_shader_parameter("vivant", -1.0)
		var g := Formes.matiere(Color("6d6878")); g.set_shader_parameter("vivant", -1.0)
		# des chaînes en croix, faites de gros maillons un peu de travers
		for s in [-1.0, 1.0]:
			for i in 15:
				if i in [6, 7, 8]: continue
				var k: float = (i - 7) / 7.0
				var an := TorusMesh.new(); an.inner_radius = 0.085; an.outer_radius = 0.165; an.rings = 14; an.ring_segments = 7
				Formes.pose(n, an, m, Vector3(k * 2.55, 1.95 + s * k * 1.35, 0.10 + 0.02 * (i % 2)), Vector3(1.45, 1.0, 1.0), Vector3(PI / 2 if i % 2 else 0.35, 0, s * atan2(1.35, 2.55) if i % 2 else s * 0.49))
		# le cadenas : le corps, l'anse, et des hachures à la place du trou de la clé
		var anse := TorusMesh.new(); anse.inner_radius = 0.42; anse.outer_radius = 0.62; anse.rings = 28; anse.ring_segments = 9
		Formes.pose(n, anse, m, Vector3(0, 2.42, 0.14), Vector3(1, 1, 1), Vector3(PI / 2, 0, 0))
		Formes.pose(n, Formes.gelule(0.24, 1.30), m, Vector3(-0.42, 1.72, 0.16), Vector3(1, 1, 0.8))
		Formes.pose(n, Formes.gelule(0.24, 1.30), m, Vector3(0.42, 1.72, 0.16), Vector3(1, 1, 0.8))
		Formes.pose(n, Formes.boite(Vector3(1.10, 1.02, 0.34)), m, Vector3(0, 1.72, 0.16))
		for i in 5: Formes.pose(n, Formes.boite(Vector3(0.62 - 0.08 * absf(i - 2), 0.05, 0.02)), g, Vector3(0.02 * (i % 2), 1.40 + 0.155 * i, 0.345), Vector3.ONE, Vector3(0, 0, 0.42 + 0.05 * (i % 3)))
	func _process(dt: float) -> void:
		if t > 0.0:
			t = maxf(0.0, t - dt)
			n.position = Vector3(sin(t * 60.0), 0, 0) * 0.05 * t
	func frappe(genre: String, h) -> void:
		if genre != "coup" and genre != "pilon": return
		if h.couleur == "" or not Jeu.geste("coup"): t = 0.5; Jeu.son("coince", 0.8, 0.6); return
		remove_from_group("frappable")
		collision_layer = 0
		Jeu.son("splotch", 0.7); Jeu.son("pilon", 0.7, 0.6)
		for i in 9: Formes.particules(monde.lieu, global_position + Vector3(-2.2 + 0.55 * i, 1.2 + 0.4 * (i % 4), 0.2), NOIR if i % 3 else h.couleur_vive(), 16, 5.0, 0.13, 0.9)
		n.visible = false
		monde.histoire.porte_du_nord.call_deferred()
		queue_free()

# ---------------------------------------------------------------- un rond à la craie : ce qui est caché là ne se montre qu'à la lumière (un cercle de jaune)
class Rond extends Node3D:
	const CRAIE := Color("efe6d2")
	var monde
	var o: Dictionary
	var mat: ShaderMaterial
	func cle() -> String: return "rond_%s_%d" % [monde.chez(o), int(o["id"])]
	func _ready() -> void:
		mat = Formes.matiere(CRAIE, 0.10, false); mat.set_shader_parameter("vivant", -1.0)
		for i in 20:                                              # le bord, en pointillés un peu tremblés
			var a := TAU * i / 20.0 + 0.05 * sin(i * 2.7); var r := 1.18 + 0.03 * sin(i * 1.9)
			_trait(Vector3(sin(a), 0, cos(a)) * r, a + 0.06 * sin(i * 4.1), 0.24)
		for i in 12: var a := TAU * i / 12.0; _trait(Vector3(sin(a), 0, cos(a)) * 0.30, a, 0.17)
		for i in 9: var a := TAU * i / 9.0 + 0.1; _trait(Vector3(sin(a), 0, cos(a)) * 0.58, a + PI / 2, 0.26 + 0.05 * (i % 2))
		if Jeu.fait(cle()): _dore()
		else: add_to_group("cerclables")
	func _trait(p: Vector3, a: float, l: float) -> void: Formes.pose(self, Formes.boite(Vector3(l, 0.010, 0.045)), mat, p + Vector3.UP * 0.008, Vector3.ONE, Vector3(0, a, 0))
	func _dore() -> void: mat.set_shader_parameter("teinte", Color("ffd95a")); mat.set_shader_parameter("vivant", 1.0)
	func au_cercle(k: String) -> void:
		if k != "jaune" or Jeu.fait(cle()): return
		remove_from_group("cerclables")
		Jeu.faire(cle())
		_dore()
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree(): return
		Jeu.son("cle", 1.15, 0.7)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.7, Color("ffd95a"), 26, 4.5, 0.10, 0.9)
		for q in monde.infos["objets"]:
			if q.get("si", "") != cle(): continue
			var x: Node3D = monde._poser(q)
			if x: x.scale = Vector3.ONE * 0.05; x.create_tween().tween_property(x, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if not Jeu.fait("vu_rond"): Jeu.faire("vu_rond"); Jeu.message.emit("Un cercle de lumière montre ce qui est caché.", 4.0)

# ---------------------------------------------------------------- une toile blanche ; à la loupe, son dessin revient, et on peut y plonger
class Cache extends Node3D:
	const DUREE := 1.1
	var monde
	var o: Dictionary
	var toile: Node3D
	var vu := 0.0                              # depuis combien de temps on le vise
	func cle() -> String: return "vu_" + o["vers"]
	func _ready() -> void:
		if Jeu.fait(cle()): _ouvre(); return
		toile = Formes.noeud(self)
		if not o.has("l"): Objets.Toile.chevalet(toile, "vide", 3.6, 2.7)
		else: Objets.Toile._toile(Formes.noeud(toile, Vector3(0, o["centre"], 0)), "vide", o["l"], o["h"])
		_guette()
	func _guette() -> void:                    # derrière quelque chose, on ne le voit pas encore
		if not is_in_group("caches") and (not o.has("quand") or monde.vrai(o["quand"])): add_to_group("caches")
	func centre() -> Vector3: return global_position + Vector3.UP * float(o.get("centre", 2.2))
	func _ouvre() -> void:
		if toile: toile.queue_free()
		toile = Objets.Toile.new(monde, {"vers": o["vers"]} if not o.has("l") else {"vers": o["vers"], "l": o["l"], "h": o["h"], "centre": o["centre"]})
		add_child(toile)
	func _physics_process(_dt: float) -> void:
		if Jeu.fait(cle()) or monde.occupe or monde.histoire.scene: return
		if not is_in_group("caches"): _guette(); return
		var h: Heros = monde.heros
		if h.global_position.distance_to(global_position) > (2.6 if h.etat != Heros.E.NAGE else 4.5) or monde.cam.premiere: return
		monde.ui.invite(self, "regarder")
		if h.controle and h.etat in [Heros.E.SOL, Heros.E.NAGE] and Input.is_action_just_pressed("parler"):
			monde.histoire.dit([["plume", "Une toile toute blanche... Pourtant, quelqu'un a pris la peine de l'accrocher ici."],
				["plume", "Et si elle n'était pas vide ? Regarde-la à travers la loupe de Safran !" if Jeu.fait("don_loupe") else "Si on avait de quoi la regarder de tout près... Safran a une loupe, à la Galerie."]])
	func revele() -> void:
		if Jeu.fait(cle()): return
		Jeu.faire(cle())
		remove_from_group("caches")
		Jeu.son("revele")
		_ouvre()
		toile.scale = Vector3(1, 0.02, 1)
		create_tween().tween_property(toile, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for c in ["f2c233", "4f9fe0", "e8566c"]: Formes.particules(monde.lieu, centre(), Color(c), 16, 6.0)
		Jeu.message.emit("Un tableau caché : %s" % o["titre"], 4.0)

# ---------------------------------------------------------------- le gros bouton de cuivre : une attaque au sol, et les nuages arrivent, pour un moment
class Appel extends StaticBody3D:
	var monde
	var o: Dictionary
	var dessus: Node3D
	var t := 0.0
	func _ready() -> void:
		add_to_group("frappable")
		collision_layer = 1; collision_mask = 0
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(1.7, 0.0), Vector2(1.62, 0.07), Vector2(1.08, 0.33), Vector2(0.96, 0.33), Vector2(0.96, 0.2), Vector2(0.0, 0.2)], 28), Formes.matiere(Color("8a5a38")))
		dessus = Formes.noeud(self, Vector3(0, 0.2, 0))
		Formes.pose(dessus, Formes.tour([Vector2(0.0, 0.0), Vector2(0.9, 0.0), Vector2(0.9, 0.14), Vector2(0.78, 0.22), Vector2(0.0, 0.24)], 28), Formes.matiere(Color("e8b13c")))
		var feu: bool = o.get("motif", "") == "feu"                           # un petit nuage gravé dessus, ou une flamme
		var blanc := Formes.matiere(Color("ff8a3c") if feu else Color("fffaf0"), 0.2, false)
		if feu:
			Formes.pose(dessus, Formes.cylindre(0.36, 0.36, 0.03, 20), blanc, Vector3(0, 0.245, 0.1))
			Formes.pose(dessus, Formes.boite(Vector3(0.5, 0.03, 0.5)), blanc, Vector3(0, 0.244, -0.13), Vector3.ONE, Vector3(0, PI / 4, 0))
			Formes.pose(dessus, Formes.cylindre(0.17, 0.17, 0.03, 16), Formes.matiere(Color("ffe08a"), 0.3, false), Vector3(0, 0.262, 0.16))
		else:
			for q in [[-0.28, 0.02, 0.17], [0.0, -0.08, 0.23], [0.28, 0.03, 0.17], [0.0, 0.10, 0.18]]: Formes.pose(dessus, Formes.cylindre(q[2], q[2], 0.03, 18), blanc, Vector3(q[0], 0.245, q[1]))
		var c := CollisionShape3D.new()
		var s := ConvexPolygonShape3D.new()                  # (le bord est en pente : on monte dessus en marchant)
		var pts := PackedVector3Array()
		for i in 20:
			var a := TAU * i / 20
			for q in [[1.75, -0.02], [1.0, 0.40]]: pts.append(Vector3(cos(a) * q[0], q[1], sin(a) * q[0]))
		s.points = pts
		c.shape = s
		add_child(c)
		set_meta("matiere", "bois")
	var rayon := 1.3
	func frappe(genre: String, _h) -> void:
		if genre != "pilon": return
		t = float(o["duree"]) * Jeu.large()
		Jeu.son("cadeau", 1.5, 0.35); Jeu.son("chauffe" if o.get("motif", "") == "feu" else "nuage")
		var l := get_tree().get_nodes_in_group("nuages").filter(func(n): return n.o.get("appel", "") == o["cle"])
		for i in l.size(): l[i].viens(t, 0.12 * i)      # (le tic-tac du bouton dit la vérité, à toutes les difficultés)
	func _physics_process(dt: float) -> void:
		dessus.position.y = move_toward(dessus.position.y, 0.06 if t > 0.0 else 0.2, dt * 0.8)
		if t <= 0.0: return
		var a := t
		t -= dt
		var pas := 1.0 if t > 3.0 else 0.5
		if floori(a / pas) != floori(t / pas): Jeu.son("tic", 1.0 if t > 3.0 else 1.35, 0.7)

# ---------------------------------------------------------------- un nuage bien ferme : il se balance, il se promène, ou il ne vient que quand on l'appelle
class Nuage extends ObjetsC.Porteur:
	var monde
	var o: Dictionary
	var r := 1.5
	var corps: Node3D
	var cs: CollisionShape3D
	var p0 := Vector3.ZERO
	var age := 0.0
	var reste := -1.0                        # (appelé : le temps qu'il lui reste)
	var attend := 0.0
	var creux := 0.0
	func bati() -> void:
		add_to_group("nuages")
		r = float(o.get("r", 1.5))
		p0 = position
		age = float(o.get("phase", 0.0)) * float(o.get("duree", 5.0))
		set_meta("matiere", "toile")
		corps = Formes.noeud(self)
		var blanc := Formes.matiere(Color("fffdf8")); var ombre := Formes.matiere(Color("d9e6f5"))
		Formes.pose(corps, Formes.tour([Vector2(0.0, -0.46), Vector2(r * 0.72, -0.42), Vector2(r * 0.98, -0.16), Vector2(r * 0.94, 0.0), Vector2(r * 0.8, 0.02), Vector2(0.0, 0.0)], 26), blanc)
		var n := 7
		for i in n:
			var a := TAU * i / n + r
			Formes.pose(corps, Formes.boule(r * (0.36 + 0.07 * (i % 3)), 14), blanc, Vector3(cos(a) * r * 0.72, -r * 0.30, sin(a) * r * 0.72), Vector3(1, 0.72, 1))
		Formes.pose(corps, Formes.boule(r * 0.72, 14), ombre, Vector3(0, -r * 0.42, 0), Vector3(1, 0.6, 1))
		var s := CylinderShape3D.new()
		s.radius = r * 0.97; s.height = 0.3
		cs = CollisionShape3D.new()
		cs.shape = s; cs.position.y = -0.15
		add_child(cs)
		if o.has("appel"): _part(true)
		if o.has("toujours"):
			add_to_group("reveils")
			if monde.vrai(o["toujours"]): eveil(true)
	func cle() -> String: return o.get("toujours", "")
	func donnees() -> Dictionary: return o
	func eveil(_vite: bool) -> void:                  # il ne s'en ira plus
		o.erase("appel")
		visible = true
		cs.set_deferred("disabled", false)
		corps.position.x = 0.0
		create_tween().tween_property(corps, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _part(vite := false) -> void:
		reste = -1.0
		cs.set_deferred("disabled", true)
		if vite: visible = false; return
		Jeu.son("nuage", 0.7, 0.5)
		var tw := create_tween()
		tw.tween_property(corps, "scale", Vector3.ONE * 0.02, 0.25)
		tw.tween_callback(func(): if reste < 0.0 and o.has("appel"): visible = false)
	func viens(d: float, retard: float) -> void:
		reste = d + retard
		attend = maxf(retard, 0.02)
		if not visible: corps.scale = Vector3.ONE * 0.02
	func _physics_process(dt: float) -> void:
		age += dt
		if o.has("appel"):
			if reste < 0.0: return
			reste -= dt
			if attend > 0.0:
				attend -= dt
				if attend <= 0.0:
					visible = true
					cs.set_deferred("disabled", false)
					Jeu.son("nuage", 1.0 + randf() * 0.2, 0.7)
					create_tween().tween_property(corps, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			elif reste < 2.0: corps.position.x = 0.09 * sin(age * 34.0)                  # il tremble : il va partir
			if reste <= 0.0: corps.position.x = 0.0; _part(); return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var dessus: bool = h.is_on_floor() and absf(d.y) < 0.35 and Vector2(d.x, d.z).length() < r + 0.1
		creux = move_toward(creux, 0.14 if dessus else 0.0, dt * 0.7)
		var p := p0 + Vector3.UP * (0.05 * sin(age * 1.1) - creux)
		if o.has("vers"):
			var w: Array = o["vers"]
			p += Vector3(w[0], w[1], w[2]) * smoothstep(0.08, 0.92, 0.5 - 0.5 * cos(TAU * age / float(o["duree"])))
		position = p
		tient(h, dessus)

# ---------------------------------------------------------------- un cadeau de Garance, sur son socle : un pouvoir, pour toujours
class Don extends Node3D:
	var monde
	var o: Dictionary
	var m: Node3D
	var age := 0.0
	func _ready() -> void:
		var pierre := Formes.matiere(Color("e8dcc2")); var or_ := Formes.matiere(Color("e8b13c"))
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(0.85, 0.0), Vector2(0.8, 0.18), Vector2(0.5, 0.28), Vector2(0.44, 0.72), Vector2(0.66, 0.84), Vector2(0.66, 0.96), Vector2(0.0, 0.96)], 26), pierre)
		Formes.pose(self, Formes.tour([Vector2(0.46, 0.58), Vector2(0.52, 0.62), Vector2(0.52, 0.68), Vector2(0.46, 0.72)], 26), or_)
		var b := StaticBody3D.new()
		b.collision_layer = 1; b.collision_mask = 0
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.66; s.height = 0.96
		c.shape = s; c.position.y = 0.48
		b.add_child(c)
		add_child(b)
		if Jeu.fait("don_" + o["don"]): set_physics_process(false); return
		add_to_group("dons")
		m = Formes.noeud(self, Vector3(0, 1.9, 0))
		match o["don"]:
			"avion":
				var a := MeshInstance3D.new()
				a.mesh = Plume.pli()
				a.material_override = Plume.papier()
				a.scale = Vector3.ONE * 0.62
				m.add_child(a)
			"secrets":                                    # une page roulée, un ruban, et une croix rouge
				var f := Formes.matiere(Color("f6e6c0")); var enc := Formes.matiere(Color("d8432f"), 0.1, false); var gris := Formes.matiere(Color("7a6a8a"), 0.0, false)
				Formes.pose(m, Formes.boite(Vector3(0.95, 0.72, 0.03)), f)
				for q in [-1, 1]:
					Formes.pose(m, Formes.cylindre(0.09, 0.09, 0.82, 16), f, Vector3(q * 0.5, 0, 0.03))
					Formes.pose(m, Formes.boite(Vector3(0.26, 0.055, 0.02)), enc, Vector3(0.2, -0.1, 0.02), Vector3.ONE, Vector3(0, 0, q * PI / 4))
				for k in 5: Formes.pose(m, Formes.boite(Vector3(0.07, 0.03, 0.02)), gris, Vector3(-0.32 + 0.09 * k, 0.16 - 0.03 * k * (k % 2), 0.02), Vector3.ONE, Vector3(0, 0, -0.5))
			"biscuit":                                    # un petit bonhomme, avec un béret en sucre
				var pain := Formes.matiere(Color("c98238")); var sucre := Formes.matiere(Color("fffaf0"), 0.1, false); var beret := Formes.matiere(Color("d8432f"))
				Formes.pose(m, Formes.boule(0.30, 18), pain, Vector3(0, 0.34, 0), Vector3(1, 1, 0.36))
				Formes.pose(m, Formes.boule(0.33, 18), pain, Vector3(0, -0.12, 0), Vector3(0.86, 1, 0.36))
				for q in [-1, 1]:
					Formes.pose(m, Formes.gelule(0.115, 0.46), pain, Vector3(q * 0.33, 0.03, 0), Vector3(1, 1, 0.85), Vector3(0, 0, q * 1.05))
					Formes.pose(m, Formes.gelule(0.125, 0.46), pain, Vector3(q * 0.17, -0.48, 0), Vector3(1, 1, 0.85), Vector3(0, 0, q * 0.25))
					Formes.pose(m, Formes.boule(0.045, 8), sucre, Vector3(q * 0.11, 0.38, 0.105))
					Formes.pose(m, Formes.gelule(0.022, 0.16), sucre, Vector3(q * 0.45, -0.03, 0.09), Vector3.ONE, Vector3(0, 0, q * -0.5))
				for k in 5: Formes.pose(m, Formes.boule(0.024, 8), sucre, Vector3(-0.12 + 0.06 * k, 0.21 + 0.022 * absf(k - 2), 0.105))
				for k in 2: Formes.pose(m, Formes.boule(0.05, 8), beret, Vector3(0, -0.02 - 0.17 * k, 0.12))
				Formes.pose(m, Formes.boule(0.27, 16), beret, Vector3(0.05, 0.60, 0), Vector3(1.05, 0.36, 0.7), Vector3(0, 0, -0.22))
				Formes.pose(m, Formes.boule(0.045, 8), beret, Vector3(0.08, 0.72, 0))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.93, 0.7); l.light_energy = 1.6; l.omni_range = 5.0
		m.add_child(l)
	func _physics_process(dt: float) -> void:
		age += dt
		m.rotation.y = age * 1.2
		m.position.y = 1.9 + 0.12 * sin(age * 2.0)
		var h: Heros = monde.heros
		var d := h.global_position + Vector3.UP * 0.8 - m.global_position
		if absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < 1.5 and not monde.occupe and not monde.histoire.scene and h.controle:
			set_physics_process(false)
			m.queue_free()
			monde.histoire.cadeau(o["don"])
