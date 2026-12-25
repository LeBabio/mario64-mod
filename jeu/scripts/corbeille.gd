class_name Corbeille
extends Node3D
# Sur le plateau blanc, la corbeille à papier de Garance, renversée, et une boule de papier qui l'a ratée.
# La boule ne glisse que sur du bleu tout frais : on lui trace son chemin, on lui donne un coup de pinceau, et elle rentre toute seule (docs/audit_epreuves.md, « le trait bleu »).

const FAIT := "corbeille"
const FOND := 2.7                        # sa profondeur
const LARGE := 1.45                      # le rayon de son ouverture
var monde
var o: Dictionary
var boule: Boule
var panier: Node3D
var lot := self                          # (le palet regarde stand.lot.visible)
var _rate := 0

func _init(w, d: Dictionary) -> void: monde = w; o = d
func gagne() -> bool: return Jeu.fait(FAIT)
func ferme() -> bool: return false

func _ready() -> void:
	panier = Formes.noeud(self, Vector3(0, LARGE, 0))
	var fil := Formes.matiere(Color("6f86a8"), 0.1); var bord := Formes.matiere(Color("3f4f6e"), 0.1)
	for i in 6:                                                # couchée : des cercles de fil de fer, de plus en plus petits vers le fond (-z)
		var u := i / 5.0
		var a := TorusMesh.new()
		a.outer_radius = lerpf(LARGE, LARGE * 0.74, u) + (0.05 if i == 0 else 0.0); a.inner_radius = a.outer_radius - (0.15 if i == 0 else 0.07)
		a.rings = 40; a.ring_segments = 8
		Formes.pose(panier, a, bord if i in [0, 5] else fil, Vector3(0, -LARGE * 0.24 * u, -FOND * u), Vector3.ONE, Vector3(PI / 2, 0, 0))
	for i in 20:
		var b := TAU * i / 20.0
		var p := Vector3(cos(b), sin(b), 0) * (LARGE - 0.05); var q := Vector3(cos(b) * 0.74, sin(b) * 0.74, 0) * (LARGE - 0.05) + Vector3(0, -LARGE * 0.24, -FOND)
		var m := Formes.pose(panier, Formes.cylindre(0.028, 0.028, p.distance_to(q), 6), fil, (p + q) / 2.0)
		m.basis = Basis(Quaternion(Vector3.UP, (q - p).normalized()))
	Formes.pose(panier, Formes.cylindre(LARGE * 0.72, LARGE * 0.72, 0.05, 30), fil, Vector3(0, -LARGE * 0.24, -FOND), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var c := StaticBody3D.new()
	c.collision_layer = 1; c.collision_mask = 0; c.set_meta("matiere", "metal")
	for f in [[Vector3(0.14, 2.1, FOND), Vector3(LARGE - 0.12, 1.15, -FOND / 2)], [Vector3(0.14, 2.1, FOND), Vector3(0.12 - LARGE, 1.15, -FOND / 2)],
			[Vector3(2.4, 2.2, 0.14), Vector3(0, 1.1, -FOND)], [Vector3(1.9, 0.14, FOND), Vector3(0, 2 * LARGE - 0.28, -FOND / 2)]]:
		var s := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = f[0]; s.shape = b; s.position = f[1]; c.add_child(s)
	add_child(c)
	boule = Boule.new(self)
	boule.position = to_local(Vector3(o["boule"][0], o["boule"][1], o["boule"][2])) if is_inside_tree() else Vector3.ZERO
	add_child(boule)
	if gagne(): _range()

func _range() -> void:                                         # elle est dedans, pour de bon
	boule.mode = "rangee"; boule.position = Vector3(0.15, 0.06, -FOND + 0.95)
	boule.remove_from_group("frappable")

func _physics_process(_dt: float) -> void:
	if boule.mode != "file": return
	var p := boule.position
	var v := boule.velocity * global_basis                     # (dès l'ouverture : au bout d'un trait, la boule cherche où le bleu continue, et repartirait en arrière)
	if absf(p.x) < LARGE - 0.2 and p.z < 1.0 and p.z > -FOND - 0.2 and absf(p.y) < 1.2 and v.z < 0.0: _rentre()

func _rentre() -> void:
	boule.mode = "rangee"; boule.remove_from_group("frappable"); boule.sol.arrete()
	Jeu.faire(FAIT)
	Jeu.son("coince", 0.7); Jeu.son("froisse", 1.0)
	var tw := create_tween()
	tw.tween_property(boule, "position", Vector3(0.15, 0.06, -FOND + 0.95), 0.18)
	tw.tween_property(panier, "rotation:x", 0.13, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(panier, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		Jeu.son("eclat", 1.1)
		for x in get_tree().get_nodes_in_group("perles_ici"): if x.apres == FAIT: x.montre(true)
		Jeu.message.emit("Panier ! Après toutes ces années, elle y est.", 3.5))

func arrive(p: Vector3) -> void:                               # elle s'est arrêtée en route
	_rate += 1
	Jeu.son("froisse", 1.3, 0.6)
	if _rate == 1: Jeu.message.emit("Raté. Elle ne glisse que sur du bleu, tout frais : trace-lui son chemin jusqu'à la corbeille.", 4.5)
	elif _rate % 3 == 0: Jeu.message.emit("Au bout du trait, elle file encore tout droit, quatre grands pas. Vise bien l'ouverture.", 4.5)
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree() and boule.mode == "arrete": boule.revient()

# ---------------------------------------------------------------- la boule : elle glisse comme les palets de la Fête, mais elle roule
class Boule extends Stands.Palet:
	const GROS := 0.62
	var _tourne: Node3D
	func _ready() -> void:
		super()
		for x in dessin.get_children(): dessin.remove_child(x); x.queue_free()
		_tourne = Formes.noeud(dessin, Vector3(0, GROS, 0))
		var bruit := FastNoiseLite.new(); bruit.seed = 4; bruit.frequency = 1.5
		var st := SurfaceTool.new(); st.create_from(Formes.boule(GROS, 22), 0)
		var md := MeshDataTool.new(); md.create_from_surface(st.commit(), 0)
		for i in md.get_vertex_count():                       # froissée
			var v := md.get_vertex(i); md.set_vertex(i, v * (1.0 + 0.16 * bruit.get_noise_3dv(v * 3.0) - 0.10 * absf(bruit.get_noise_3dv(v * 6.0 + Vector3.ONE * 9.0))))
		var a := ArrayMesh.new(); md.commit_to_surface(a)
		st = SurfaceTool.new(); st.create_from(a, 0); st.deindex(); st.generate_normals()
		var papier := Formes.matiere(Color("fbf3e2")); var gris := Formes.matiere(Color("8b93a8"))
		Formes.pose(_tourne, st.commit(), papier)
		for i in 5: Formes.pose(_tourne, Formes.gelule(0.012, 0.34), gris, Vector3(sin(i * 1.3), cos(i * 2.1) * 0.8, cos(i * 1.3)).normalized() * GROS * 0.97, Vector3.ONE, Vector3(i * 0.9, i * 1.7, i * 0.6))
	func _physics_process(dt: float) -> void:
		if mode == "rangee": return
		super(dt)
		dessin.rotation.y = 0.0
		var d := Vector3(velocity.x, 0, velocity.z)
		if mode == "file" and d.length() > 0.1: _tourne.global_rotate(Vector3.UP.cross(d.normalized()), d.length() * dt / GROS)
