class_name Vent extends MeshInstance3D
# Le vent se dessine comme Garance l'a montré : trois traits, et de temps en temps une boucle. Un seul maillage par courant ; ce sont
# les traits qui filent dedans (shaders/vent.gdshader). « en » donne le chemin : de la distance au point.
var mat := ShaderMaterial.new()

# des rubans qui suivent un chemin, chacun à sa place dans le tuyau de rayon r, avec quelques boucles
static func courant(en: Callable, long: float, r: float, combien := 9, boucle := 0.75, graine := 1) -> Vent:
	var al := RandomNumberGenerator.new()
	al.seed = graine
	var L: Array[PackedVector3Array] = []
	for i in combien:
		var a := TAU * (i + al.randf() * 0.7) / combien
		var e := r * (0.30 + 0.62 * al.randf())
		var tours := al.randf_range(0.02, 0.05) * (1.0 if al.randf() < 0.5 else -1.0)
		var P := PackedVector3Array()
		var s := 0.0
		var prochaine := al.randf_range(6.0, 16.0)                # où viendra la prochaine boucle
		while s < long:
			var d: Vector3 = (en.call(minf(long, s + 0.6)) - en.call(maxf(0.0, s - 0.6))).normalized()
			var c := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.BACK).normalized()
			var u := c.cross(d)
			var o := (c * cos(a + s * tours * TAU) + u * sin(a + s * tours * TAU)) * e
			if boucle > 0.0 and s > prochaine and s < long - 6.0 and i % 3 != 1:
				var R := boucle * al.randf_range(0.7, 1.25)
				var sens := (o * -1.0 + u * 0.4).normalized()            # (elle s'enroule vers le dedans)
				sens = (sens - d * sens.dot(d)).normalized()
				for k in range(1, 23):                               # un tour, en avançant un peu
					var t := TAU * k / 22.0
					P.append(en.call(s + 1.5 * k / 22.0) + o + d * R * sin(t) + sens * R * (1.0 - cos(t)))
				s += 1.5
				prochaine = s + al.randf_range(14.0, 30.0)
			else: P.append(en.call(s) + o)
			s += 0.55
		L.append(P)
	return rubans(L, al)

# l'air qui monte : des traits en vrille, qui s'ouvrent tout en haut et retombent en crosse
static func colonne(haut: float, r: float, combien := 9, graine := 1) -> Vent:
	var al := RandomNumberGenerator.new()
	al.seed = graine
	var L: Array[PackedVector3Array] = []
	for i in combien:
		var a := TAU * (i + al.randf() * 0.6) / combien
		var e := r * (0.35 + 0.55 * al.randf())
		var vrille := al.randf_range(0.05, 0.10)
		var P := PackedVector3Array()
		var h := haut * al.randf_range(0.86, 1.0)
		for k in int(h / 0.45) + 1:
			var y := 0.45 * k
			var b := a + y * vrille * TAU * 0.5
			P.append(Vector3(cos(b), 0, sin(b)) * e * (0.72 + 0.28 * y / h) + Vector3.UP * y)
		var fin := P[P.size() - 1]
		var f := Vector3(fin.x, 0, fin.z).normalized()
		var R := al.randf_range(0.55, 0.95)
		for k in range(1, 19):                                    # la crosse
			var t := k / 18.0 * 4.6
			var q := R * (1.0 - 0.10 * t)
			P.append(fin + f * R * 1.0 + (-f * cos(t) + Vector3.UP * sin(t)) * q)
		L.append(P)
	return rubans(L, al)

static func rubans(L: Array[PackedVector3Array], al: RandomNumberGenerator) -> Vent:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var W := PackedVector2Array(); var I := PackedInt32Array()
	for P in L:
		if P.size() < 3: continue
		var g := al.randf()
		var S := PackedFloat32Array([0.0])
		for k in range(1, P.size()): S.append(S[k - 1] + P[k].distance_to(P[k - 1]))
		var b := V.size()
		for k in P.size():
			var t := (P[mini(k + 1, P.size() - 1)] - P[maxi(k - 1, 0)]).normalized()
			for c in [-1.0, 1.0]:
				V.append(P[k]); N.append(t); U.append(Vector2(S[k], c)); W.append(Vector2(g, S[S.size() - 1]))
			if k: I.append_array([b + 2 * k - 2, b + 2 * k - 1, b + 2 * k, b + 2 * k - 1, b + 2 * k + 1, b + 2 * k])
	var m := ArrayMesh.new()
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = W; A[Mesh.ARRAY_INDEX] = I
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var x := Vent.new()
	x.mesh = m
	x.mat.shader = preload("res://shaders/vent.gdshader")
	x.material_override = x.mat
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	x.extra_cull_margin = 2.0
	return x

func regle(d: Dictionary) -> Vent:
	for k in d: mat.set_shader_parameter(k, d[k])
	return self
