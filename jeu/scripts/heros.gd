class_name Heros
extends CharacterBody3D
# Le héros : Ocre, l'apprenti peintre. Tous ses mouvements. Unités : mètres et secondes.
# Les réglages sont tous ici, en haut : c'est ce qu'on ajuste après chaque essai à la manette.

signal impact(point: Vector3)          # une attaque au sol a touché le sol

# --- au sol
const V_MAX := 7.4
const ACC_LENT := 25.0                 # départ : un tiers de seconde pour se lancer
const ACC_VITE := 9.0                  # près de la vitesse maximale : plus doux
const FREIN := 27.0
const TOURNE_LENT := 11.0              # rad/s à l'arrêt
const TOURNE_VITE := 5.2               # rad/s à pleine vitesse
# --- le saut (vitesse de départ) : ~2,3 m de haut et 5 m de long. Pas de double saut : c'est la peinture, l'air chaud et les plumes perdues qui font monter
const SAUT_1 := 11.8
const SAUT_ARRIERE := 16.4
const SAUT_COTE := 15.6
const SAUT_LONG := 9.4
const SAUT_MUR := 15.4
const SAUT_PILON := 16.4               # juste après une attaque au sol
const BONUS_COURSE := 0.05             # courir fait sauter un peu plus haut
const V_LONG := 10.6                   # ~10 m, une compétence qui se débloque (Jeu.geste)
const V_MUR := 7.4
# --- en l'air
const G_MONTE := 30.0
const G_LACHE := 62.0                  # bouton relâché en montant : saut plus court
const G_TOMBE := 35.0
const G_LONG := 20.0
const CHUTE_MAX := 28.0
const ACC_AIR := 17.0                   # en l'air, le stick donne la vitesse voulue : à moitié poussé, on retombe plus près
const FREIN_AIR := 24.0
const LACHE_AIR := 9.0                 # stick lâché
const REBOND_VERT := 17.0               # sur un tapis de feuilles ; plus haut si on tient le saut, encore plus après une attaque au sol
const REBOND_VERT_HAUT := 23.8          # ~9,4 m
const REBOND_VERT_PILON := 27.0         # ~12 m
const PLANE_CHUTE := 2.6                # accroché à Plume : on descend tout doucement
const PLANE_V := 8.2                    # (avec les grandes ailes de Rémige : 1,5 et 9,4)
const OMBRE_V := 7.8                    # couché dans son ombre : il file sous les rideaux et à travers les grilles
const COUT_OMBRE := 0.35               # peinture par mètre
const GLISSE_MUR := 4.5                # vitesse de chute, collé contre un mur
# --- tolérances
const COYOTE := 0.10
const TAMPON := 0.14

enum E { SOL, AIR, AVION, GLISSE, PILON, PILON_SOL, BAS, CORNICHE, NAGE, BLESSE, FIGE, GRIMPE, OMBRE, VENT, COMPAS, ASSIS, WAGON }

var etat := E.AIR
var t := 0.0                           # temps passé dans l'état
var cap := PI                          # direction du regard (0 = +z)
var v := 0.0                           # vitesse au sol, vers le cap
var vh := Vector3.ZERO                 # vitesse horizontale en l'air
var vy := 0.0
var figure := ""                       # saut, double (une plume, le compas), triple (le compas), long, arriere, cote, mur, roulade, haut : pour l'animation
var t_sol := 9.0
var derape := 0.0
var coup := 0.0:                        # temps restant du coup de pinceau
	set(x):
		if x > coup + 0.1: _touches.clear()
		coup = x
var _touches := {}                     # ce que ce coup de pinceau a déjà touché : une seule fois par coup

var coup_n := 0
# la vie : trois pastilles d'ocre, six au plus (trois grands moments en donnent une). La peinture est à part, dans trois bocaux (voir Jeu.POTS)
const COUT_METRE := 0.6                # peindre un mètre de sol
const COUT_MAISON := 4.0
const COUT_ETINCELLE := 4.0
var vie := 3
var quarts := 0                        # les quarts de la pastille suivante, déjà rendus par des gouttes
var _calme := 0.0                      # depuis combien de temps il n'a pas été blessé
var couleur := ""                      # la couleur active ("" : aucune, le pinceau est gris)
var peint := false                     # il est en train de peindre
var _trait := Vector3.INF
var _glisse_bleu := 0.0
var colle := 0.0                       # quelque chose le retient par les jambes (le pot de colle, un ruban) : 1, on marche à moitié et on ne saute plus. Ce qui colle le redit à chaque image
var pinceau_colle := 0.0               # son pinceau est pris dans la colle : ni coup, ni peinture, un moment
var invincible := 0.0
var avion := false                     # sur Plume, pliée en avion de papier
var penche_avion := 0.0
var _sonne := 0.0                      # il vient de se cogner : l'avion ne repart pas tout de suite
var _garde_coup := 0.0                 # depuis combien de temps on garde le bouton du pinceau (l'avion, le compas)
var plane := false                     # accroché à Plume
var ombre: Node3D                      # la flaque d'ombre où il se couche
var _forme := CapsuleShape3D.new()
var _coll := CollisionShape3D.new()
var _passe := 0.0                      # il vient de tomber à travers une grille
var _fait := 0.0
var lierre: Node3D                     # la treille qu'il escalade
var niveau: Node3D
var pesanteur := 1.0                   # plus légère dans le rêve
var cam: Node3D
var modele: Node3D
var cache := false                     # la caméra est trop près, ou dans ses yeux
var seul := Vector3.ZERO               # il marche tout seul par là (le passage d'un pays à l'autre)
var controle := true                   # faux : dialogue, menu
var entrees_test = null                # essais automatiques : {"dir": Vector3}

var _coyote := 0.0
var _tampon := 0.0
var _coupable := false                 # le saut peut être raccourci en relâchant le bouton
var _mur_n := Vector3.ZERO
var _mur_t := 0.0
var _colle := false
var _raide := 0.0                      # peu de contrôle juste après un saut mural
var plume_perdue := false              # une plume attrapée en l'air : un saut de plus, jusqu'au sol
var _bord_haut := Vector3.ZERO
var _monte := -1.0
var _depart := Vector3.ZERO
var _sur := Vector3.ZERO               # dernier endroit sûr
var _t_sur := 0.0
var _sur_couche := 0                   # (à Sépia : dans quelle couche)
var _pas := 0.0
var cognes := []                       # (essais) où il s'est cogné la tête
var haut_max := 0.0                    # (essais) point le plus haut du dernier saut

func _ready() -> void:
	add_to_group("heros")
	collision_layer = 2
	collision_mask = 25                         # (8 : les rideaux et les grilles, que son ombre traverse ; 16 : les poteaux, que la caméra ignore)
	floor_max_angle = deg_to_rad(51)            # (les toits à deux pentes se grimpent)
	floor_snap_length = 0.45
	safe_margin = 0.02
	_forme.radius = 0.34
	_forme.height = 1.5
	_coll.shape = _forme
	_coll.position.y = 0.75
	add_child(_coll)
	ombre = load("res://scripts/ombre.gd").new()
	add_child(ombre)
	ombre.visible = false
	modele = load("res://scripts/heros_modele.gd").new()
	add_child(modele)

func avant() -> Vector3: return Vector3(sin(cap), 0, cos(cap))

func placer(p: Vector3, angle: float) -> void:
	global_position = p
	cap = angle
	v = 0.0; vy = 0.0; vh = Vector3.ZERO
	velocity = Vector3.ZERO
	anneau = null; cible_anneau = null
	_sur = p
	_sur_couche = Couches.ici_static
	_va(E.AIR)
	figure = ""; plume_perdue = false
	plane = false
	reset_physics_interpolation()

func vie_pleine() -> int:
	return [5, 3, 2][Jeu.niveau()] + mini(3, int(Jeu.partie["cadeaux"].get("vie", 0)))
func remplir() -> void: vie = vie_pleine(); quarts = 0
func soigne(n := 1) -> bool:                              # n pastilles ; faux : il n'y avait rien à soigner
	if vie >= vie_pleine(): return false
	vie = mini(vie_pleine(), vie + n)
	if vie >= vie_pleine(): quarts = 0
	Jeu.son("vermillon", 0.9, 0.6)
	Jeu.compte_change.emit()
	return true
func soigne_quart() -> bool:                              # une goutte : quatre font une pastille
	if vie >= vie_pleine(): quarts = 0; return false
	quarts += 1
	if quarts >= 4: quarts = 0; soigne()
	else: Jeu.compte_change.emit()
	return true
func _repos(dt: float) -> void:                           # au crayon, et là seulement : à l'abri un moment, il se soigne tout seul
	_calme += dt
	if Jeu.niveau() == 0 and vie > 0 and vie < vie_pleine() and _calme > 6.0:
		_calme = 2.0
		soigne()
func remplir_pots() -> void:
	for p in Jeu.POTS: Jeu.partie["pots"][p] = Jeu.pot_plein()

func changer_couleur(sens := 1) -> void:
	var c: Array = Jeu.du_pinceau()
	if c.is_empty(): return
	couleur = c[posmod(c.find(couleur) + sens, c.size())]
	Jeu.son("menu", 1.2)
	Jeu.compte_change.emit()

# --- le flacon de Fusain : accroupi sur de la peinture fraîche, il souffle dans le petit tuyau, et elle ne sèche plus jamais
const FIXER := 0.80
const RAYON_FIXE := 3.0
const BOUFFEES := 3
var bouffees := BOUFFEES                # (un banc remplit le flacon)
var fixe_t := 0.0                       # temps restant du geste
var _souffle_fixe := false
func _flacon() -> bool:                                  # vrai : il s'en occupe
	if not Jeu.geste("fixatif") or niveau == null or Duel.en_cours or not niveau.trace.a_fixer(global_position): return false
	niveau.ui.invite_mur(global_position + Vector3.UP * 0.25, "fixer la peinture  (%d)" % bouffees if bouffees > 0 else "le flacon est vide", "coup")
	if not _appui("coup"): return false
	if bouffees <= 0:
		Jeu.son("menu", 0.5); Jeu.message.emit("Le flacon est vide. Un banc, et il se remplit : on a le temps, assis.", 2.6)
		return false
	fixe_t = FIXER; _souffle_fixe = false; v = 0.0
	return true
func _fixe(dt: float) -> void:
	fixe_t = maxf(0.0, fixe_t - dt)
	_avance(Vector3(0, -2.0, 0))
	if _souffle_fixe or fixe_t > FIXER * 0.55: return
	_souffle_fixe = true
	bouffees -= 1
	Jeu.son("vapo", randf_range(0.95, 1.05))
	Formes.brumise(get_parent(), global_position + avant() * 0.35 + Vector3.UP * 0.38, Color("fbf8ee"), RAYON_FIXE)
	niveau.trace.fixer(global_position, RAYON_FIXE)
	if not Jeu.fait("vu_fixe"): Jeu.faire("vu_fixe"); Jeu.message.emit("Fixée ! Cette peinture-là ne sèchera plus. Et les gommes peuvent toujours essayer.", 4.0)

# --- l'eau claire : tout au bout de la palette. Elle enlève ce qu'Ocre a peint, large, sans rien coûter ; deux attaques au sol, et tout le lieu est propre
const LARGE_EAU := 2.2
const EAU := Color("bfe6ff")
var _eau_t := -99.0
func _lave_ici(pas: float) -> void:
	_trait = global_position
	var ou := global_position + avant() * 0.35 * minf(1.0, v / 4.0)
	niveau.trace.effacer(ou, LARGE_EAU, true)
	if niveau.ombres: niveau.ombres.peint(ou, "eau", pas)
	if randf() < 0.6: Formes.particules(get_parent(), modele.pointe(), EAU, 5, 2.8, 0.08, 0.45)
	Jeu.son("peinture", randf_range(1.35, 1.6), 0.4)
func _grand_seau() -> void:
	var t0 := Time.get_ticks_msec() * 0.001
	if t0 - _eau_t > 6.0:
		_eau_t = t0
		Jeu.message.emit("Encore une fois, et l'eau emporte tout ce que tu as peint ici.", 4.0)
		Formes.particules(get_parent(), global_position + Vector3.UP * 0.2, EAU, 24, 5.0, 0.12)
		return
	_eau_t = -99.0
	Jeu.son("lavage"); Jeu.son("plouf", 0.8, 0.5)
	for k in 12: Formes.particules(get_parent(), global_position + Vector3(cos(k * PI / 6), 0.2, sin(k * PI / 6)) * 1.2, EAU, 9, 8.0, 0.14, 0.9)
	niveau.trace.laver(global_position)
	if niveau.ombres: niveau.ombres.tout_debout()

# peindre : une traînée sous les pas, ou toute une maison si on est devant un mur
func _peindre(_dt: float) -> void:
	var miennes: Array = Jeu.du_pinceau()
	if not miennes.has(couleur): couleur = miennes[0] if not miennes.is_empty() else ""
	if couleur == "eau" and (Duel.en_cours or GrandeToile.en_cours): couleur = miennes[0]      # (ici, on peint)
	_revient(_dt)
	if pinceau_colle > 0.0:                                   # (la touffe est toute collée)
		peint = false; _trait = Vector3.INF
		if _appui("peindre"): Jeu.son("splotch", 1.9, 0.35)
		return
	if couleur == "":                                         # sans couleur, le pinceau tape mais ne peint pas
		peint = false
		if _appui("peindre"): Jeu.son("pinceau", 1.2, 0.6); Jeu.message.emit("Ton pinceau est tout gris : il n'a encore aucune couleur.", 2.2)
		return
	if _appui("couleur"): changer_couleur()
	elif _appui("couleur_avant"): changer_couleur(-1)
	peint = false
	if niveau and Pinceaux.mien() == "stylo" and _tenu("peindre") and _relief():
		peint = true; _tenait = true; _trait = Vector3.INF
		return
	if niveau == null or etat not in [E.SOL, E.BAS, E.GLISSE]:
		_trait = Vector3.INF
		if niveau and couleur == "orange" and etat == E.AIR and not Jeu.veille() and _tenu("peindre") and not _tenait and depense(COUT_ETINCELLE): _lance_etincelle()      # en sautant aussi
		_tenait = _tenu("peindre")
		return
	var mur := maison_devant() if Jeu.geste("coup") and couleur != "eau" else {}
	if not mur.is_empty() and niveau.trace.maison_a_peindre(mur.collider.get_meta("facade"), couleur): niveau.ui.invite_mur(mur.position)
	var chose := chose_devant()
	if chose and couleur != "eau" and (Jeu.geste("coup") or chose.au_sol): niveau.ui.invite_mur(chose.global_position + Vector3.UP * 1.4, chose.consigne(), "peindre" if chose.au_sol else "coup")
	if couleur != "eau":
		var croquis := Veille.devant(niveau, global_position + avant() * 0.4)
		if croquis: niveau.ui.invite_mur(croquis.global_position + Vector3.UP * 1.3, "réveiller", "peindre")
	var appui := _tenu("peindre") and not _tenait
	_tenait = _tenu("peindre")
	var sur_toile: bool = GrandeToile.en_cours != null and GrandeToile.en_cours.dedans(global_position)
	if couleur == "orange" and not sur_toile and not Jeu.veille():      # l'orange ne se pose pas : il part en étincelle
		if appui and depense(COUT_ETINCELLE): _lance_etincelle()
		return
	if appui:
		_trait = Vector3.INF
		niveau.trace.nouveau_trait()
	if not _tenu("peindre"): _attend_relache = false
	if _attend_relache or not _tenu("peindre"): _trait = Vector3.INF; return
	peint = true
	if _trait != Vector3.INF and _trait.distance_to(global_position) < 0.42: return
	var pas := 0.42 if _trait == Vector3.INF else minf(1.0, _trait.distance_to(global_position))
	if couleur == "eau": _lave_ici(pas); return
	var prix := pas * COUT_METRE * Pinceaux.cout()
	if not sur_toile and (_a_sec() or not depense(prix)): peint = false; _seche(prix); return
	_trait = global_position
	if sur_toile:                                             # la toute dernière toile : la peinture n'y manque jamais
		GrandeToile.en_cours.peins(global_position + avant() * 0.35 * minf(1.0, v / 4.0), couleur, GrandeToile.LARGE * Pinceaux.outil())
		if randf() < 0.6: Formes.particules(get_parent(), modele.pointe(), couleur_vive(), 5, 3.0, 0.08, 0.35)
		Jeu.son("peinture", randf_range(0.9, 1.15), 0.5)
		return
	if Duel.en_cours:
		if Duel.en_cours.dedans(global_position): Duel.en_cours.colorie(global_position + avant() * 0.35 * minf(1.0, v / 4.0), couleur, 1.15 * Pinceaux.outil())
		return
	var ou := global_position + avant() * 0.35 * minf(1.0, v / 4.0)
	var obtenu: String = niveau.trace.poser(ou, couleur, 0.95 * Pinceaux.large(), Pinceaux.trait_(), avant())
	Veille.peint(niveau, ou, couleur, appui)
	if not Jeu.veille():                                      # (la veille : ni cercle, ni ombre)
		niveau.trace.boucle(ou, couleur, 0.95 * Pinceaux.large())
		if niveau.ombres: niveau.ombres.peint(ou, couleur, pas)
	for x in get_tree().get_nodes_in_group("peignables"):      # une lanterne s'allume quand la lumière passe à son pied
		if x.au_sol and x.couleur == couleur and Vector2(x.global_position.x - ou.x, x.global_position.z - ou.z).length() < 1.5 and absf(x.global_position.y - ou.y) < 1.6: x.peint_en(couleur, ou)
	if obtenu != couleur: melange_vu(global_position + avant() * 0.35, couleur, obtenu)
	if randf() < 0.5: Formes.particules(get_parent(), modele.pointe(), couleur_vive(), 4, 2.6, 0.07, 0.35)
	Jeu.son("peinture", randf_range(0.9, 1.15), 0.5)
# le stylo en relief : en retombant, il dessine une planche sous les pieds ; dessus, il dessine la suivante devant
const COUT_RELIEF := 1.0
func _relief() -> bool:                                  # faux : il n'y a rien à dessiner, il peint comme un autre
	var y := global_position.y
	var ou := global_position
	if etat == E.AIR:
		if velocity.y > 0.5 or not _rayon(ou + Vector3.UP * 0.3, ou + Vector3.DOWN * 0.9).is_empty(): return false
		ou += Vector3(velocity.x, 0, velocity.z) * 0.07
		y -= 0.04
	elif etat == E.SOL:
		var r := _rayon(ou + Vector3.UP * 0.3, ou + Vector3.DOWN * 0.4)
		var dessus: bool = not r.is_empty() and r.collider is ObjetsO.Relief
		if v < 0.6: return dessus
		ou += avant() * 0.95
		if not _rayon(ou + Vector3.UP * 0.5, ou + Vector3.DOWN * 0.55).is_empty(): return dessus
		if dessus: y = r.collider.global_position.y
	else: return false
	if not depense(COUT_RELIEF): return true
	niveau.lieu.add_child(ObjetsO.Relief.new(Vector3(ou.x, y, ou.z), cap, couleur_vive()))
	Jeu.son("peinture", randf_range(1.2, 1.5), 0.6)
	return true

# deux couleurs viennent de se mélanger par terre : un petit tourbillon ; et si les trois y sont, la couleur juste
var _t_remous := -999
func melange_vu(p: Vector3, k: String, obtenu: String) -> void:
	if Engine.get_physics_frames() - _t_remous > 22:
		_t_remous = Engine.get_physics_frames()
		var r := _rayon(p + Vector3.UP * 0.7, p + Vector3.DOWN * 0.9)
		if not r.is_empty(): Remous.sur(niveau, r.position, r.normal, Jeu.POTS if obtenu == "ocre" else Jeu.RECETTES[obtenu], obtenu)
	if obtenu == "ocre":
		if not Jeu.fait("couleur_juste") and not niveau.occupe and not niveau.histoire.scene: niveau.histoire.trouve_juste.call_deferred(p, k, niveau.trace.dessous)
	elif obtenu == Trace.essai: get_tree().call_group("roi", "vert_vu", p)      # (le premier vert du jeu)
	elif not Jeu.fait("vu_melange_sol"):
		Jeu.faire("vu_melange_sol")
		Jeu.message.emit("%s sur %s : au sol aussi, ça fait %s !" % [_du(k), _du(_autre(obtenu, k)).to_lower(), _du(obtenu).to_lower()], 3.2)

static func _du(k: String) -> String: return "De l'orange" if k == "orange" else "Du " + k
static func _autre(m: String, k: String) -> String:
	for q in Jeu.RECETTES[m]: if q != k: return q
	return k
var _attend_relache := false
var _tenait := false

func couleur_vive() -> Color:
	if couleur == "eau": return EAU
	if couleur == "ocre": return Color.from_hsv(fmod(Time.get_ticks_msec() * 0.00022, 1.0), 0.62, 1.0)      # la couleur juste : toutes à la fois
	return Color("b9b2a4") if couleur == "" else Histoire.TEINTES[couleur]

# --- la largeur du trait : pendant qu'il peint, la molette ou la croix la change (scripts/pinceaux.gd). Un anneau la montre au sol.
var _anneau: MeshInstance3D
var _anneau_t: Tween
func regle_trait(d: int) -> bool:
	if not controle or not _tenu("peindre") or couleur in ["", "orange", "eau"]: return false
	if not Pinceaux.reglable(): Jeu.message.emit("Ton trait est encore tout fin. Il s'élargira en route.", 1.6); return true
	if Pinceaux.choisit(Pinceaux.cran() + d): Jeu.son("tic", 0.8 + 0.12 * Pinceaux.cran(), 0.7)
	Jeu.message.emit("Trait : " + ["le plus fin", "fin", "moyen", "large", "le plus large"][Pinceaux.cran()], 1.0)
	if not is_instance_valid(_anneau):
		_anneau = MeshInstance3D.new(); _anneau.mesh = TorusMesh.new(); _anneau.mesh.rings = 40; _anneau.mesh.ring_segments = 6
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.no_depth_test = true
		_anneau.material_override = m; _anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _anneau.scale.y = 0.4
		add_child(_anneau); _anneau.position = Vector3(0, 0.06, 0)
	var r := 0.95 * Pinceaux.large()
	_anneau.mesh.inner_radius = r - 0.035; _anneau.mesh.outer_radius = r + 0.035
	_anneau.material_override.albedo_color = couleur_vive().darkened(0.25); _anneau.visible = true
	if _anneau_t: _anneau_t.kill()
	_anneau_t = create_tween(); _anneau_t.tween_interval(0.5); _anneau_t.tween_property(_anneau.material_override, "albedo_color:a", 0.0, 0.35); _anneau_t.tween_callback(_anneau.hide)
	return true

func depense(x: float) -> bool:
	if couleur == "eau": return true                     # (de l'eau, il y en a toujours)
	if Duel.en_cours and Duel.en_cours.mode == "joue": return true      # pendant le duel, la peinture ne manque pas
	if not Jeu.peut_payer(couleur, x):
		if _t_sec <= 0.0: Jeu.message.emit(_manque(), 2.0); Jeu.son("menu", 0.5)
		_t_sec = 1.5
		return false
	Jeu.payer(couleur, x)
	return true
# le bocal vidé jusqu'au bout, le pinceau est sec : cliquer très vite n'en tire plus rien, il faut une goutte, ou lui laisser le temps de se remplir un peu
const HUMIDE := 3.0
var sec := {}                          # bocal -> à sec
func _a_sec() -> bool:
	if Jeu.triche["peinture"] or GrandPortrait.sans_fin() or Duel.en_cours: sec = {}; return false
	for p in sec.keys(): if float(Jeu.partie["pots"][p]) >= HUMIDE: sec.erase(p)
	if not Jeu.MELANGES[couleur].keys().any(func(p): return sec.has(p)): return false
	if _t_sec <= 0.0: Jeu.message.emit(_manque(), 2.0); Jeu.son("menu", 0.5)
	_t_sec = 1.5
	return true
func _seche(prix: float) -> void:
	for p in Jeu.MELANGES[couleur]: if float(Jeu.partie["pots"][p]) < Jeu.MELANGES[couleur][p] * prix: sec[p] = true
func _manque() -> String:
	var l: Array = Jeu.MELANGES[couleur].keys().filter(func(p): return float(Jeu.partie["pots"][p]) < Jeu.MELANGES[couleur][p] * COUT_MAISON)
	return "Plus assez de %s. %s" % [" ni de ".join(l), {} if l.size() > 2 else {"jaune": "Cherche près des lumières.", "bleu": "Cherche près de l'eau.", "rouge": "Cherche près du feu."}.get(l[0] if not l.is_empty() else "", "")]
var _t_sec := 0.0

# le fond d'un bocal revient toujours tout seul, doucement : de quoi peindre une chose, on n'est jamais bloqué
const FOND := 4.5
func _revient(dt: float) -> void:
	for p in Jeu.pots_a_soi():
		if float(Jeu.partie["pots"][p]) < FOND and not _tenu("peindre") and etat != E.OMBRE: Jeu.partie["pots"][p] = float(Jeu.partie["pots"][p]) + 0.6 * dt
	if etat == E.NAGE and Jeu.pots_a_soi().has("bleu"): Jeu.verser("bleu", 2.5 * dt)      # l'eau est pleine de bleu

func _lance_etincelle() -> void:
	coup = 0.32
	Jeu.son("pinceau", 1.1)
	Jeu.son("feu", 1.5, 0.5)
	var e := ObjetsC.Etincelle.new(niveau)
	e.position = global_position + Vector3.UP * 0.95 + avant() * 0.7
	e.vitesse = avant() * (15.0 + v * 0.5) + Vector3.UP * 4.2
	if wagon: e.vitesse += wagon.tangente() * wagon.v; e.position += Vector3.UP * 0.15      # (lancée d'un wagonnet, elle part avec son élan)
	niveau.lieu.add_child(e)

func maison_devant() -> Dictionary:
	var h := _rayon(global_position + Vector3.UP * 0.9, global_position + Vector3.UP * 0.9 + avant() * 1.7)
	return h if not h.is_empty() and h.collider.has_meta("facade") else {}

# une treille, un mur de papier, un braséro : ce qui réagit à une couleur
func chose_devant() -> Node3D:
	var la: Node3D = null
	for o in get_tree().get_nodes_in_group("peignables"):
		if o.devant(self) and (la == null or o.global_position.distance_to(global_position) < la.global_position.distance_to(global_position)): la = o
	return la

func sans_vent() -> bool: return niveau != null and niveau.infos.has("sans_vent")      # (à Sépia, pas un souffle : Plume ne porte personne)
func vol_possible() -> bool: return Jeu.fait("nuit") and Jeu.partie["pigments"].has("rouge") and not sans_vent()

func _va(e: int) -> void:
	if etat == E.OMBRE and e != E.OMBRE: _ombre_fin()
	etat = e
	if e != E.AIR: plane = false
	if e != E.ASSIS and siege: siege.quitte(); siege = null
	if e != E.WAGON and wagon: wagon.quitte(); wagon = null
	if e != E.COMPAS and anneau: _decroche()                  # (blessé, emporté, figé : il lâche)
	if e == E.AVION: _touches.clear()
	avion = e == E.AVION
	_souffle = minf(_souffle, 0.0)
	fixe_t = 0.0
	t = 0.0

func _voulu() -> Vector3:
	if seul != Vector3.ZERO: return seul
	if entrees_test != null: return entrees_test.get("dir", Vector3.ZERO)
	if not controle: return Vector3.ZERO
	var s := Input.get_vector("gauche", "droite", "avant", "arriere", 0.2)
	return Vector3(s.x, 0, s.y).rotated(Vector3.UP, cam.repere(s) if cam else 0.0)

func _appui(a: String) -> bool: return controle and Input.is_action_just_pressed(a)
func _tenu(a: String) -> bool: return controle and Input.is_action_pressed(a)

# ---------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	t += dt
	invincible = maxf(0.0, invincible - dt)
	colle = maxf(0.0, colle - 3.0 * dt)
	pinceau_colle = maxf(0.0, pinceau_colle - dt)
	_tampon = TAMPON if _appui("saut") else maxf(0.0, _tampon - dt)
	_mur_t = maxf(0.0, _mur_t - dt)
	_raide = maxf(0.0, _raide - dt)
	_sonne = maxf(0.0, _sonne - dt)
	_garde_coup = _garde_coup + dt if _tenu("coup") and not _appui("coup") else 0.0
	ebloui = maxf(0.0, ebloui - dt)
	if _ombre_finie and not _tenu("bas"): _ombre_finie = false
	_sol_brulant(dt)
	_passe = maxf(0.0, _passe - dt)
	if Jeu.triche["vol"] and controle: _vole_libre(dt); return
	collision_mask = 17 if etat == E.OMBRE or _passe > 0.0 else 25
	var dir := _voulu()
	var vise := dir
	if cam and cam.face != null and etat in [E.AIR, E.AVION, E.COMPAS]: dir = cam.face.u * dir.dot(cam.face.u)       # (devant un dessin : à gauche, à droite)
	if cam and cam.premiere and controle and etat == E.SOL and (v < 0.6 or _appui("coup")): cap = wrapf(cam.lacet + PI, -PI, PI)      # il se tourne vers ce qu'on regarde
	var eau: float = niveau.eau_a(global_position) if niveau else -INF
	if etat == E.AIR and figure == "long" and vy < 0.0 and eau > -INF and global_position.y < eau + 0.05 and _ricochets < 3 and Jeu.geste("ricochet"): _ricoche(eau)
	elif eau - global_position.y > (1.15 if vy < 4.0 else 1.7) and etat not in [E.NAGE, E.FIGE, E.VENT, E.COMPAS, E.WAGON]:       # (en train de sauter hors de l'eau : on le laisse partir)
		if vy < -6.0:
			Jeu.son("plouf")
			Formes.particules(get_parent(), Vector3(global_position.x, eau, global_position.z), Color(0.75, 0.92, 0.95), 18, 6.0)
		vh = (avant() * v if is_on_floor() else vh) * 0.6
		vy *= 0.35
		_va(E.NAGE)
	match etat:
		E.SOL: _sol(dt, dir)
		E.BAS: _bas(dt, dir)
		E.AIR: _air(dt, dir)
		E.AVION: _vole(dt, dir)
		E.GLISSE: _glisse(dt, dir)
		E.PILON: _pilon(dt)
		E.PILON_SOL: _pilon_sol()
		E.CORNICHE: _corniche(dt, dir)
		E.NAGE: _nage(dt, dir, eau)
		E.BLESSE: _blesse(dt)
		E.FIGE: _fige(dt)
		E.GRIMPE: _grimpe(dt, dir)
		E.OMBRE: _ombre(dt, dir)
		E.VENT: _vent(dt)
		E.COMPAS: _balance(dt, dir)
		E.ASSIS: _sieger(dir)
		E.WAGON: _conduit(dt, dir)
	_vise_anneau(dt, vise)
	_coup(dt)
	_t_sec = maxf(0.0, _t_sec - dt)
	_peindre(dt)
	_repos(dt)
	haut_max = maxf(haut_max, global_position.y)
	if etat != E.AIR: _ricochets = 0
	# l'endroit sûr, où l'on revient après une chute dans le vide
	_t_sur += dt
	if etat == E.SOL and is_on_floor() and _t_sur > 0.4 and v < V_MAX * 1.1 and _sol_large():
		_sur = global_position
		_sur_couche = Couches.ici_static
		_t_sur = 0.0
	if niveau and global_position.y < niveau.fond:
		if niveau.infos.has("plouf"):                       # (la mer d'encre, sous le livre)
			Jeu.son("plouf", 0.7)
			Formes.particules(niveau.lieu, global_position + Vector3.UP * 1.4, Color("4a4a78"), 26, 8.0, 0.16)
		_tombe_dans_le_vide()
	rotation.y = cap
	modele.anime(self, dt)

# le ricochet, appris au Reflet : un saut en longueur rebondit trois fois sur l'eau
var _ricochets := 0
func _ricoche(eau: float) -> void:
	_ricochets += 1
	global_position.y = eau + 0.05
	_saute(8.6 - 0.9 * _ricochets, vh * 0.96, "long", false)
	Jeu.son("plouf", 1.5 + 0.15 * _ricochets, 0.6)
	Formes.particules(niveau.lieu, Vector3(global_position.x, eau + 0.1, global_position.z), Color("dff4ff"), 18, 5.0, 0.10)

func _vole_libre(dt: float) -> void:                      # (l'atelier : rien ne l'arrête)
	var d := _voulu() * (22.0 if _tenu("coup") else 11.0)
	d.y = 9.0 * (float(_tenu("saut")) - float(_tenu("bas")))
	if d.length() > 0.5 and Vector2(d.x, d.z).length() > 0.5: cap = lerp_angle(cap, atan2(d.x, d.z), 1.0 - exp(-10.0 * dt))
	global_position += d * dt
	velocity = d; v = 0.0; vy = 0.0; vh = Vector3.ZERO
	haut_max = global_position.y
	_va(E.AIR); figure = "tombe"

func _avance(vel: Vector3) -> void:
	velocity = vel
	move_and_slide()
	if etat == E.SOL and is_on_floor() and get_slide_collision_count() > 0:
		for i in get_slide_collision_count():
			var bord := get_slide_collision(i).get_collider()
			if bord is Mobile: bord.tient(self); break

# ------------------------------------------------------------------- au sol
func _sol(dt: float, dir: Vector3) -> void:
	t_sol += dt
	var m := minf(1.0, dir.length())
	# sur la peinture bleue, on glisse : plus vite, plus loin
	_glisse_bleu = move_toward(_glisse_bleu, 1.0 if niveau and niveau.trace.fraiche(global_position) == "bleu" else 0.0, dt * (6.0 if v > 1.0 else 9.0))
	if derape > 0.0:
		derape -= dt
		v = move_toward(v, 0.0, 34.0 * dt)
		if v < 0.6:
			derape = 0.0
			if m > 0.1: cap = atan2(dir.x, dir.z); v = 2.5
	elif m > 0.05:
		var voulu := atan2(dir.x, dir.z)
		var ecart := angle_difference(cap, voulu)
		if v > 4.6 and absf(ecart) > 2.1:
			derape = 0.35
			Jeu.son("pas", 0.7, 1.5)
		else:
			var k := clampf(v / V_MAX, 0.0, 1.0)
			cap = rotate_toward(cap, voulu, lerpf(TOURNE_LENT, TOURNE_VITE, k) * dt)
			var cible := m * V_MAX * (1.0 + 0.45 * _glisse_bleu) * (0.84 if Duel.en_cours and Duel.en_cours.noir(global_position) else 1.0)      # (le charbon colle un peu)
			if is_on_floor(): cible *= 1.0 + 0.35 * clampf(get_floor_normal().dot(avant()), -0.6, 0.6)
			cible *= 1.0 - 0.45 * colle
			if niveau and niveau.broussaille: cible *= 1.0 - 0.58 * niveau.broussaille.dedans      # dans un buisson, dans les fleurs : on avance en écartant les tiges
			v = move_toward(v, cible, (lerpf(ACC_LENT, ACC_VITE, k) * (1.0 + _glisse_bleu) if v < cible else 20.0) * dt)
	else:
		v = move_toward(v, 0.0, FREIN * (1.0 - 0.8 * _glisse_bleu) * dt)
	if _tampon > 0.0:
		if derape > 0.0:
			derape = 0.0
			cap = wrapf(cap + PI, -PI, PI)
			_saute(SAUT_COTE, avant() * 4.6, "cote", false)
			Jeu.son("saut2")
		else:
			_saute(SAUT_1 + v * BONUS_COURSE, avant() * v, "saut", true)
			Jeu.son("saut")
		return
	if _tenu("bas") and not _ombre_finie and ombre_possible():      # avec le violet : tout de suite une ombre, même en pleine course
		_ombre_debut()
		return
	if _appui("bas") or (_tenu("bas") and t > 0.1 and m < 0.1):
		_va(E.BAS)
		return
	if _appui("coup"):
		_donner_un_coup()
	if v > 0.5 and is_on_wall() and _sur_lierre(dir): return
	_pas += v * dt
	if _pas > 1.9:
		_pas = 0.0
		if v > 6.0: Formes.particules(get_parent(), global_position - avant() * 0.3, Color(0.96, 0.92, 0.84), 2, 1.6, 0.08, 0.3)
		Jeu.son(niveau.pas_sous(global_position) if niveau else "pas", randf_range(0.9, 1.1), 0.6)
	_monter_marche(dt)
	_avance(avant() * v + Vector3(0, -2.0, 0))
	if _toile(): return
	if is_on_wall():
		var n := get_wall_normal()
		var face := -n.dot(avant())
		if face > 0.5: v = minf(v, lerpf(V_MAX, 2.0, face))
	if not is_on_floor():
		_coyote = COYOTE
		vh = avant() * v
		vy = 0.0
		figure = "tombe"
		_coupable = false
		_va(E.AIR)

# une petite marche (moins de 40 cm) ne doit pas arrêter le héros
func _monter_marche(dt: float) -> void:
	if v < 0.5 or not is_on_floor(): return
	var pas := avant() * maxf(v * dt, 0.06)
	if not test_move(global_transform, pas): return
	var k := KinematicCollision3D.new()
	test_move(global_transform, pas, k)
	if k.get_normal().y > 0.7: return
	for h in [0.2, 0.42]:
		var g := global_transform.translated(Vector3(0, h, 0))
		if not test_move(global_transform, Vector3(0, h, 0)) and not test_move(g, pas + avant() * 0.12):
			global_position.y += h
			return

func _sol_large() -> bool:                              # (un vitrail peut s'éteindre, une ombre s'en aller : on ne revient jamais dessus après une chute)
	var sous := _rayon(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 0.8)
	if not sous.is_empty() and sous["collider"] is Node and (sous["collider"].is_in_group("vitraux") or sous["collider"].is_in_group("ombres")): return false
	for a in 4:
		var p := global_position + Vector3(cos(a * PI / 2), 0, sin(a * PI / 2)) * 0.9 + Vector3.UP * 0.5
		if _rayon(p, p + Vector3.DOWN * 1.6).is_empty(): return false
	return true

func _saute(vitesse: float, h: Vector3, nom: String, coupable: bool) -> void:
	if colle > 0.6 and _tampon > 0.0:                              # collé : un tout petit bond
		vitesse = 5.2; h = h.limit_length(3.4); nom = "saut"; coupable = false
		Jeu.son("splotch", 1.8, 0.4)
	vy = vitesse
	vh = h
	figure = nom
	_coupable = coupable
	_tampon = 0.0
	_coyote = 0.0
	haut_max = global_position.y
	_va(E.AIR)
	if nom != "": Formes.particules(get_parent(), global_position, Color(0.98, 0.95, 0.88), 5, 2.5, 0.09, 0.35)

func _bas(dt: float, dir: Vector3) -> void:
	if fixe_t > 0.0: _fixe(dt); return
	v = move_toward(v, 0.0, 10.0 * dt)
	if v < 1.7 and _flacon(): return
	if _tenu("bas") and not _ombre_finie and ombre_possible():
		_ombre_debut()
		return
	if dir.length() > 0.3 and v < 1.6:
		cap = rotate_toward(cap, atan2(dir.x, dir.z), 7.0 * dt)
		v = 1.6
	if _tampon > 0.0:
		if v > 3.0 and Jeu.geste("long"):
			_saute(SAUT_LONG, avant() * clampf(v * 1.5, 8.4, V_LONG), "long", false)
			Jeu.son("saut2", 0.9)
		elif v > 3.0:                                         # pas encore appris : un petit saut
			_saute(SAUT_1, avant() * v, "saut", true)
			Jeu.son("saut")
		else:
			_saute(SAUT_ARRIERE, -avant() * 2.8, "arriere", false)
			Jeu.son("saut3", 0.9)
		return
	_avance(avant() * v + Vector3(0, -2.0, 0))
	if not is_on_floor():
		vh = avant() * v; vy = 0.0; figure = "tombe"; _coyote = COYOTE
		_va(E.AIR)
	elif not _tenu("bas"): _va(E.SOL)

# --- le violet : Maj, et il est une ombre, sans attendre. Il en saute, et s'il garde Maj, il y retombe. Il laisse du violet derrière lui :
# sans peinture, plus d'ombre, sauf là où il y en a déjà une (son propre trait, le pied d'un rideau ou d'une grille). On ne reste donc jamais coincé.
var _ombre_finie := false               # le violet a manqué : il faut lâcher Maj avant de recommencer
var _ombre_ok := Vector3.ZERO           # le dernier endroit où il aurait pu se relever
var _ombre_retour := -1.0               # plus de violet là où il ne peut pas se relever : il y revient
var ebloui := 0.0                       # un projecteur vient d'effacer son ombre
func eblouit() -> void:
	_va(E.SOL); v = 0.0; t_sol = 9.0; ebloui = 0.8
	Jeu.son("gresille", 1.3, 0.7)
	Formes.particules(get_parent(), global_position + Vector3.UP * 0.5, Color("ffe9a0"), 18, 4.0, 0.10)
func ombre_possible() -> bool:
	if ebloui > 0.0: return false
	if Poursuite.contour: return true                      # (Fusain lui a prêté un contour)
	if not (Jeu.fait("nuit") and Jeu.partie["pigments"].has("violet")): return false
	return niveau and niveau.trace.ici(global_position) == "violet" or couleur == "violet" and (_assez_de_violet() or _ombre_offerte(global_position))
func _assez_de_violet() -> bool:                        # (à sec, il faut attendre que le fond du bocal revienne, comme pour peindre)
	if Jeu.triche["peinture"] or GrandPortrait.sans_fin(): return true
	return Jeu.MELANGES["violet"].keys().all(func(p): return float(Jeu.partie["pots"][p]) >= (HUMIDE if sec.has(p) else 0.7 * COUT_OMBRE))
func _ombre_offerte(p: Vector3) -> bool:                # il y a déjà une ombre ici
	if Poursuite.contour or niveau and niveau.trace.ici(p) == "violet": return true
	for x in get_tree().get_nodes_in_group("passables"): if x.global_position.distance_squared_to(p) < 400.0 and x.pres(x.to_local(global_position)): return true
	return false

func _ombre_debut() -> void:
	_va(E.OMBRE)
	_forme.height = 0.70
	_coll.position.y = 0.36
	collision_mask = 1
	modele.visible = false
	ombre.sort()
	_fait = 0.0; _ombre_ok = global_position; _ombre_retour = -1.0
	Jeu.son("ombre")
	Formes.particules(get_parent(), global_position, Color("4a4658") if Poursuite.contour else Color("5a3a9a"), 14, 4.0, 0.12)
	if niveau and not Poursuite.contour: niveau.trace.pose_pure(global_position, "violet", 0.8)

func _ombre_fin() -> void:
	_forme.height = 1.5
	_coll.position.y = 0.75
	modele.visible = true
	ombre.visible = false; _ombre_retour = -1.0
	Formes.particules(get_parent(), global_position, Color("4a4658") if Poursuite.contour else Color("5a3a9a"), 14, 5.0, 0.12)

# y a-t-il la place de se relever ?
func debout_possible() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var f := CapsuleShape3D.new()
	f.radius = 0.30; f.height = 1.36
	q.shape = f
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.84)
	q.collision_mask = 25
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _ombre_seche() -> void:                            # plus de violet
	_ombre_finie = true
	for p in Jeu.MELANGES["violet"]: if float(Jeu.partie["pots"][p]) < 0.4 * COUT_OMBRE: sec[p] = true
	Jeu.son("menu", 0.5)
	Jeu.message.emit("Plus de violet : plus d'ombre. Du bleu et du rouge, et ça repart !", 3.0)
	if debout_possible(): t_sol = 9.0; v = 0.0; _va(E.SOL)
	else: _ombre_retour = 0.0; v = 0.0

func _ombre(dt: float, dir: Vector3) -> void:
	if _ombre_retour >= 0.0:                            # il revient d'où il est entré, puis il se relève
		_ombre_retour += dt
		var d := _ombre_ok - global_position
		if d.length() < 0.06 or _ombre_retour > 1.5: global_position = _ombre_ok; t_sol = 9.0; _va(E.SOL)
		else: global_position += d.limit_length(9.0 * dt)
		return
	if t > 0.12 and debout_possible() and Jeu.geste("fixatif") and _appui("coup") and niveau.trace.a_fixer(global_position):      # (sur du violet, accroupi, il est déjà une ombre : il en sort pour souffler)
		_va(E.BAS)
		if _flacon(): return
	if dir.length() > 0.05: cap = rotate_toward(cap, atan2(dir.x, dir.z), 14.0 * dt)
	v = move_toward(v, minf(1.0, dir.length()) * OMBRE_V * (Poursuite.en_cours.glisse(global_position) if Poursuite.en_cours else 1.0), 42.0 * dt)
	if Engine.get_physics_frames() % 4 == 0 and is_on_floor() and debout_possible(): _ombre_ok = global_position
	if (_tampon > 0.0 or t > 0.12 and not _tenu("bas")) and debout_possible():
		if _tampon > 0.0 and t < 0.25 and v > 3.0 and Jeu.geste("long"):      # Maj puis Espace en pleine course : le saut en longueur, comme avec les autres couleurs
			_saute(SAUT_LONG, avant() * clampf(v * 1.5, 8.4, V_LONG), "long", false)
			Jeu.son("saut2", 0.9)
		elif _tampon > 0.0:                                 # il jaillit
			_saute(SAUT_ARRIERE, avant() * v * 0.7, "haut", false)
			Jeu.son("saut3", 0.9)
		else:
			t_sol = 9.0
			_va(E.SOL)
		return
	_fait += v * dt
	if _fait > 0.6:
		_fait = 0.0
		if not Poursuite.contour:
			if not _ombre_offerte(global_position + avant() * 0.7):
				if not Jeu.peut_payer("violet", 0.6 * COUT_OMBRE): _ombre_seche(); return
				Jeu.payer("violet", 0.6 * COUT_OMBRE)
			if niveau: niveau.trace.pose_pure(global_position, "violet", 0.75)
		Jeu.son("peinture", 0.7, 0.35)
	_avance(avant() * v + Vector3(0, -3.0, 0))
	if not is_on_floor():
		vh = avant() * v; vy = -2.0; figure = "tombe"; _coyote = 0.0
		_va(E.AIR)
		_passe = 0.45
		collision_mask = 1

# ------------------------------------------------------------------- en l'air
func _air(dt: float, dir: Vector3) -> void:
	_coyote = maxf(0.0, _coyote - dt)
	if _tampon > 0.0 and _coyote > 0.0 and _tenu("bas") and v > 3.0 and Jeu.geste("long"):      # le saut en longueur aussi a droit au dernier instant
		cap = atan2(vh.x, vh.z)
		_saute(SAUT_LONG, avant() * clampf(v * 1.5, 8.4, V_LONG), "long", false)
		Jeu.son("saut2", 0.9)
		return
	if _tampon > 0.0 and _coyote > 0.0:
		_saute(SAUT_1 + v * BONUS_COURSE, vh, "saut", true)
		Jeu.son("saut")
		return
	if _tampon > 0.0 and plume_perdue and t > 0.08:                # la plume perdue : un saut de plus, une seule fois
		plume_perdue = false
		_saute(SAUT_1 + 1.5, vh, "double", true)
		Jeu.son("saut2"); Jeu.son("feuille", 1.5, 0.6)
		Formes.particules(get_parent(), global_position, Color("fffaf0"), 16, 4.0, 0.10)
		return
	if _tampon > 0.0 and Jeu.triche["sauts"] and t > 0.12: _saute(SAUT_1, vh, "double", true); Jeu.son("saut2"); return
	var long := figure == "long"
	# contrôle : on pousse la vitesse vers la direction voulue
	var maxi := maxf(V_MAX, vh.length())
	var acc := ACC_AIR * (0.35 if long else 1.0) * (0.12 if _raide > 0.0 else 1.0)
	if long:
		if dir.length() > 0.05: vh = (vh + dir * acc * dt).limit_length(maxi)
		else: vh = vh.move_toward(Vector3.ZERO, 3.0 * dt)
	elif dir.length() > 0.05:
		var voulu := dir * maxi
		if voulu.length() < vh.length() - 0.1 or vh.dot(dir) < 0.0: acc *= FREIN_AIR / ACC_AIR
		vh = vh.move_toward(voulu, acc * dt)
	else: vh = vh.move_toward(Vector3.ZERO, LACHE_AIR * (0.3 if _raide > 0.0 else 1.0) * dt)
	if figure in ["saut", "double", "tombe", "mur", "roulade", "haut"] and _raide <= 0.0 and dir.length() > 0.2:
		cap = rotate_toward(cap, atan2(dir.x, dir.z), 6.0 * dt)
	var g := G_LONG if long else (G_TOMBE if vy < 0 else (G_LACHE if _coupable and not _tenu("saut") else G_MONTE))
	vy = maxf(vy - g * pesanteur * dt, -CHUTE_MAX * pesanteur)
	# contre un mur : on freine la chute, et on peut rebondir
	_colle = _mur_t > 0.12 and vy < 0 and dir.dot(_mur_n) < -0.25 and figure != "long"
	if _colle: vy = maxf(vy, -GLISSE_MUR)
	if _tampon > 0.0 and _mur_t > 0.0 and not _pres_du_sol():
		cap = atan2(_mur_n.x, _mur_n.z)
		var le_long := vh - _mur_n * vh.dot(_mur_n)
		_saute(SAUT_MUR, _mur_n * V_MUR + le_long * 0.4, "mur", false)
		_raide = 0.2
		_mur_t = 0.0
		Jeu.son("mur")
		return
	if _appui("bas") and _coyote <= 0.0:
		_va(E.PILON)
		vh = Vector3.ZERO
		Jeu.son("elan", 1.3)
		return
	if cible_anneau and (_appui("coup") or _tenu("coup") and _garde_coup < 0.35): _accroche(cible_anneau); return      # (un rien trop tôt : il l'attrape quand même)
	if _appui("coup"): _donner_un_coup()                 # en l'air aussi, le clic donne un coup de pinceau, et rien d'autre
	if _garde_coup > 0.16 and _garde_coup < t + 0.03 and vy < 1.0 and _sonne <= 0.0 and Jeu.geste("avion") and not sans_vent() and not _pres_du_sol():
		if dir.length() > 0.2: cap = atan2(dir.x, dir.z)
		vh = avant() * maxf(vh.length(), 7.5)
		coup = 0.0
		_va(E.AVION)
		Jeu.son("avion")
		return
	if vy < 7.5 and dir.length() > 0.2 and _sur_lierre(dir): return
	_planer(dt, dir)
	var pousse: float = niveau.poussee_a(global_position) if niveau else 0.0      # l'air d'un geyser
	if pousse > 0.0: vy = move_toward(vy, pousse, 55.0 * dt) + (G_TOMBE if vy < 0 else G_MONTE) * dt * float(vy < pousse); _coupable = false
	var avant_choc := vh
	_avance(vh + Vector3(0, vy, 0))
	if vy > 0 and is_on_ceiling():
		if Jeu.essais and vy > 3.0: cognes.append("%.1f, %.1f, %.1f" % [global_position.x, global_position.y, global_position.z])
		vy = 0.0
	if is_on_floor():
		_atterrit()
		return
	if is_on_wall():
		var n := get_wall_normal()
		n.y = 0
		n = n.normalized()
		if n.length() > 0.5 and avant_choc.dot(n) < 0.5 and (avant_choc.dot(n) < -1.2 or dir.dot(n) < -0.3):
			_mur_n = n
			_mur_t = 0.2
			vh = avant_choc - n * minf(0.0, avant_choc.dot(n)) * 0.85      # (on garde un appui contre le mur)
			if vy < 3.0 and _attraper(n): return

# --- un courant d'air (reveils.gd) : il emporte Ocre le long de son chemin ; saut pour en sortir, accroupi pour se laisser tomber
var vent                               # le Courant
var _vent_s := 0.0
var _vent_d := Vector3.ZERO
func prendre_vent(c, s: float) -> void:
	vent = c
	_vent_s = s
	_vent_d = global_position + Vector3.UP * 0.7 - c.en(s)
	plane = false; figure = "vent"
	_va(E.VENT)
	Jeu.son("plane", 1.2)
func souleve() -> void:                 # l'air d'un geyser le décolle du sol
	vh = avant() * v if etat != E.NAGE else vh
	vy = 7.0
	figure = "haut"; _coupable = false; _coyote = 0.0
	_va(E.AIR)
func _quitte_vent(force: float, elan := 0.75) -> void:
	var d: Vector3 = vent.vers(_vent_s) if is_instance_valid(vent) else avant()
	if is_instance_valid(vent): vent.quitte()
	vh = Vector3(d.x, 0, d.z) * V_MAX * elan
	vy = force
	figure = "haut" if force > 4.0 else "tombe"
	_coupable = false; _coyote = 0.0; _mur_t = 0.0
	_va(E.AIR)
func _vent(dt: float) -> void:
	if not is_instance_valid(vent): _va(E.AIR); figure = "tombe"; return
	if _tampon > 0.0 and t > 0.25: _tampon = 0.0; Jeu.son("saut2"); _quitte_vent(SAUT_1, 1.1); return
	if _appui("bas"): _quitte_vent(0.0, 0.3); return
	if _appui("coup") and cible_anneau: vent.quitte(); _accroche(cible_anneau); return
	_vent_s += vent.v * minf(1.0, 0.35 + t) * dt
	if _vent_s >= vent.long(): _quitte_vent(4.0); return
	_vent_d = _vent_d.lerp(Vector3.ZERO, 1.0 - exp(-3.5 * dt))
	var but: Vector3 = vent.en(_vent_s) + _vent_d - Vector3.UP * 0.7
	var d: Vector3 = vent.vers(_vent_s)
	cap = lerp_angle(cap, atan2(d.x, d.z), 1.0 - exp(-8.0 * dt))
	vh = Vector3(d.x, 0, d.z) * vent.v; vy = d.y * vent.v
	velocity = ((but - global_position) / dt).limit_length(vent.v * 2.2)
	move_and_slide()
	if global_position.distance_to(but) > 2.5: _quitte_vent(2.0, 0.2)        # (un mur l'a arrêté)

# --- le compas, cadeau de Carmin et de Vermeil : planté dans un anneau de cuivre, on se balance, et on s'élance (scripts/compas.gd)
# Ocre pend au bout : l'anneau, le compas et son corps sont sur une seule ligne. _ca : l'angle (0, tout en bas ; positif, devant), _cw : sa vitesse.
const COMPAS_PRISE := 7.6              # d'où il peut le lancer
const COMPAS_L := 3.05                 # de l'anneau au milieu du corps, une fois accroché
const COMPAS_BRAS := 0.92              # du milieu du corps aux mains
const COMPAS_G := 25.0
const COMPAS_POUSSE := 3.4             # l'élan que donne le stick
const COMPAS_SAUT := 8.8
var anneau: Node3D
var cible_anneau: Node3D               # celui qu'il attraperait maintenant
var _ca := 0.0
var _cw := 0.0
var _cl := COMPAS_L
var _cd := Vector3.FORWARD             # l'axe du balancement
var _c_cote := Vector3.ZERO
var _cp := Vector3.ZERO
var _cv := Vector3.ZERO                # (l'anneau peut bouger)
var _c_quitte: Node3D
var _c_repos := 0.0
func pendu() -> Vector3: return _cd * sin(_ca) - Vector3.UP * cos(_ca)

func _vise_anneau(dt: float, dir: Vector3) -> void:
	_c_repos = maxf(0.0, _c_repos - dt)
	cible_anneau = null
	if etat not in [E.AIR, E.AVION, E.VENT, E.COMPAS] or not controle or not Jeu.geste("compas"): return
	var m := global_position + Vector3.UP * (0.8 + COMPAS_BRAS)
	var vers := dir if dir.length() > 0.25 else avant()
	var mieux := INF
	for a in get_tree().get_nodes_in_group("anneaux"):
		if not a.is_visible_in_tree(): continue
		if a == anneau or a == _c_quitte and _c_repos > 0.0 or not a.libre(): continue
		var d: Vector3 = a.point() - m
		var n := d.length()
		if n > COMPAS_PRISE or d.y < -1.6: continue
		var plat := Vector3(d.x, 0, d.z)
		var face := plat.normalized().dot(vers) if plat.length() > 0.8 else 1.0
		if a.plan != Vector3.ZERO and dir.length() > 0.25:           # sur un dessin, le haut du stick, c'est le haut de l'image
			var w := Vector2(dir.dot(Vector3.UP.cross(a.plan)), -dir.dot(a.plan)).normalized()
			face = w.dot(Vector2(d.dot(Vector3.UP.cross(a.plan)), d.y).normalized())
		if face < -0.1: continue
		var s: float = n * (1.7 - 0.7 * face) * (a.envie() if a.has_method("envie") else 1.0)
		if s < mieux and _rayon(m, m + d * maxf(0.0, 1.0 - 0.55 / maxf(n, 0.56))).is_empty(): mieux = s; cible_anneau = a

func _accroche(a: Node3D) -> void:
	var p: Vector3 = a.point()
	var rel := global_position + Vector3.UP * 0.8 - p
	var plat := Vector3(rel.x, 0, rel.z)
	var va := Vector3(velocity.x, 0, velocity.z)
	if anneau and is_instance_valid(anneau): anneau.lache(self)
	if a.plan != Vector3.ZERO:                                # à plat, comme un dessin
		_cd = a.plan.cross(Vector3.UP).normalized()
		var s := va.dot(_cd) - plat.dot(_cd) * 1.5
		if s < 0.0: _cd = -_cd
	else:
		var d := -plat * 1.4 + va * 0.5
		_cd = d.normalized() if d.length() > 0.8 else avant()
	_cl = maxf(1.4, rel.length())
	_ca = atan2(rel.dot(_cd), -rel.y)
	_c_cote = plat - _cd * plat.dot(_cd)
	var tangent := _cd * cos(_ca) + Vector3.UP * sin(_ca)
	_cw = clampf(maxf(velocity.dot(tangent), 2.4) / _cl, -3.0, 3.0)
	anneau = a
	_cp = p
	_cv = Vector3.ZERO
	_va(E.COMPAS)
	figure = "compas"; plane = false; _coupable = false; _coyote = 0.0; _tampon = 0.0
	a.prend(self)
	Jeu.partie["etapes"]["n_compas"] = int(Jeu.partie["etapes"].get("n_compas", 0)) + 1
	Jeu.son("compas", randf_range(0.95, 1.08))

func _decroche() -> void:
	if is_instance_valid(anneau): anneau.lache(self)
	_c_quitte = anneau
	_c_repos = 0.45
	anneau = null

func _balance(dt: float, dir: Vector3) -> void:
	if not is_instance_valid(anneau) or not anneau.libre():
		vh = Vector3(velocity.x, 0, velocity.z); vy = velocity.y; figure = "tombe"
		_decroche(); _va(E.AIR); return
	var p: Vector3 = anneau.point()
	_cv = _cv.lerp((p - _cp) / dt, 0.5)
	_cp = p
	if _tampon > 0.0 and t > 0.07: _elance(dir); return
	if _appui("bas"):
		vh = Vector3(velocity.x, 0, velocity.z) * 0.6; vy = minf(velocity.y, 0.0); figure = "tombe"
		_decroche(); _va(E.AIR); Jeu.son("elan", 1.3, 0.6)
		return
	if _appui("coup"):
		if cible_anneau: _accroche(cible_anneau); return
		Jeu.son("menu", 0.6, 0.6)
	# le stick : dans le sens du balancement, il donne de l'élan ; de côté, il fait tourner doucement
	var k := dir.dot(_cd)
	if anneau.plan == Vector3.ZERO and dir.length() > 0.2:
		var but := dir.normalized() * (1.0 if k > -0.25 else -1.0)
		var e := _cd.signed_angle_to(but, Vector3.UP)
		_cd = _cd.rotated(Vector3.UP, clampf(e, -1.7 * dt, 1.7 * dt))
	elif k < -0.4 and _cw < 0.0 and _ca < 0.4: _cd = -_cd; _ca = -_ca; _cw = -_cw; k = -k      # il se retourne
	_cw += k * COMPAS_POUSSE * (1.0 if k * _cw > -0.05 else 0.7) * dt
	_cw -= COMPAS_G * pesanteur / _cl * sin(_ca) * dt
	_cw *= exp(-(0.14 if dir.length() > 0.2 else 0.42) * dt)
	var l := move_toward(_cl, COMPAS_L, 15.0 * dt)
	_cw = clampf(_cw * minf(1.2, _cl / l), -3.35, 3.35)
	_cl = l
	_ca += _cw * dt
	if absf(_ca) > 1.36 and _ca * _cw > 0.0: _ca = signf(_ca) * 1.36; _cw = 0.0
	_c_cote = _c_cote.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * dt))
	cap = lerp_angle(cap, atan2(_cd.x, _cd.z), 1.0 - exp(-12.0 * dt))
	var ou := p + pendu() * _cl + _c_cote - Vector3.UP * 0.8
	velocity = ((ou - global_position) / dt).limit_length(26.0)
	var v_ := velocity
	move_and_slide()
	if is_on_floor() and t > 0.2:                             # les pieds touchent le sol : il se pose en courant
		vh = Vector3(v_.x, 0, v_.z).limit_length(V_MAX); vy = -1.0; figure = "compas"
		_decroche(); _atterrit(); return
	var ecart := global_position - ou
	if ecart.length() > 0.06 and get_slide_collision_count() > 0:      # un mur : il rebondit
		var rel := global_position + Vector3.UP * 0.8 - p - _c_cote
		_ca = clampf(atan2(rel.dot(_cd), -rel.y), -1.36, 1.36)
		if t > 0.12 and _cw * v_.dot(_cd) > 0.0: _cw *= -0.35
		if ecart.length() > 1.3 and t > 0.4: vh = Vector3.ZERO; vy = 0.0; figure = "tombe"; _decroche(); _va(E.AIR)
	else: velocity = (_cd * cos(_ca) + Vector3.UP * sin(_ca)) * _cw * _cl + _cv

func _elance(dir: Vector3) -> void:
	var vit := (_cd * cos(_ca) + Vector3.UP * sin(_ca)) * _cw * _cl + _cv
	vh = Vector3(vit.x, 0, vit.z) * 1.08
	vh = (vh + dir * 1.8).limit_length(maxf(V_MAX * 1.25, _cv.length() + V_MAX))
	_decroche()
	if vh.length() > 1.0: cap = atan2(vh.x, vh.z)
	var haut := COMPAS_SAUT + clampf(vit.y, -1.0, 9.0) * 0.62
	_saute(haut, vh, "triple" if haut > 12.0 else "double", false)
	Jeu.son("saut3" if haut > 12.0 else "saut2")

# --- Plume se déplie : on plane, et l'air chaud fait monter
func _planer(dt: float, dir: Vector3) -> void:
	if not plane:
		if _appui("saut") and vol_possible() and _coyote <= 0.0 and _mur_t <= 0.0 and t > 0.1 and not _pres_du_sol():
			plane = true
			figure = "plane"
			_tampon = 0.0
			_coupable = false
			Jeu.son("plane")
		return
	if not _tenu("saut"):
		plane = false
		figure = "tombe"
		return
	var s: float = niveau.souffle_a(global_position) if niveau else 0.0
	if s > 0.0: vy = move_toward(vy, s, 60.0 * dt) + (G_TOMBE if vy < 0 else G_MONTE) * dt * float(vy < s)
	else: vy = maxf(vy, -PLANE_CHUTE if not Jeu.fait("don_ailes") else -1.5)
	# on se dirige sans glisser : la vitesse suit le stick
	vh = vh.move_toward(dir * (PLANE_V if not Jeu.fait("don_ailes") else 9.4), (16.0 if s > 0.0 else 11.0) * dt)
	if dir.length() > 0.2: cap = rotate_toward(cap, atan2(dir.x, dir.z), 4.0 * dt)

# --- le lierre
func _sur_lierre(dir: Vector3) -> bool:
	for l in get_tree().get_nodes_in_group("lierres"):
		if l.vif and l.contient(global_position) and dir.dot(l.normale()) < -0.35:
			lierre = l
			vh = Vector3.ZERO; vy = 0.0
			cap = atan2(-l.normale().x, -l.normale().z)
			_va(E.GRIMPE)
			Jeu.son("mur", 1.4, 0.6)
			return true
	return false

func _grimpe(dt: float, dir: Vector3) -> void:
	if not is_instance_valid(lierre): _va(E.AIR); return
	var n: Vector3 = lierre.normale()
	var cote := Vector3(n.z, 0, -n.x)
	var haut := -dir.dot(n)
	_mur_n = n
	if _tampon > 0.0:
		cap = atan2(n.x, n.z)
		_saute(SAUT_MUR, n * V_MUR * 0.8, "mur", false)
		_raide = 0.2
		Jeu.son("mur")
		return
	if _appui("bas"):
		vh = n * 1.5; vy = 0.0; figure = "tombe"
		_va(E.AIR)
		return
	vy = haut * 5.0
	vh = cote * dir.dot(cote) * 3.6
	_pas += (absf(vy) + vh.length()) * dt
	if _pas > 1.1:
		_pas = 0.0
		Jeu.son("pas", 1.3, 0.5)
	var l: Vector3 = lierre.to_local(global_position)
	if haut > 0.3 and _attraper(n): return
	_avance(vh + Vector3(0, vy, 0) + -n * clampf((l.z - 0.42) * 8.0, -3.0, 3.0))
	cap = rotate_toward(cap, atan2(-n.x, -n.z), 12.0 * dt)
	if is_on_floor() and haut < -0.1:
		v = 0.0; vy = 0.0
		_va(E.SOL)
	elif not lierre.contient(global_position):
		vy = maxf(vy, 0.0); figure = "tombe"
		_va(E.AIR)

# propulsé vers le haut : tapis de feuilles, fleurs à ressort
func rebondir(force: float, sur := "feuille") -> void:
	_saute(force, vh if etat == E.AIR else avant() * v, "vert" if sur == "feuille" else "haut", false)
	if sur != "feuille":
		Formes.particules(get_parent(), global_position, Color("efe4cc"), 8, 3.5, 0.10)
		return
	Jeu.son("feuille", randf_range(0.95, 1.1))
	Formes.particules(get_parent(), global_position, Histoire.TEINTES["vert"], 14, 6.0, 0.11)

func _pres_du_sol() -> bool:
	return not _rayon(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 0.45).is_empty()

# une toile tendue (les stores des boutiques) : dès qu'on pose le pied dessus, elle nous renvoie
func _toile() -> bool:
	if _tenu("bas") or not is_on_floor(): return false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c == null or not c.has_meta("rebond") or get_slide_collision(i).get_normal().y < 0.5: continue
		var dehors: Vector3 = c.global_basis.z                 # un peu vers la rue, pour passer la gouttière
		rebondir(float(c.get_meta("rebond")) * (1.12 if _tenu("saut") else 1.0), "toile")
		if not c.has_meta("droit"): vh = vh - dehors * vh.dot(dehors) + dehors * maxf(2.6, vh.dot(dehors))
		Jeu.son("boing", 1.0, 0.7)
		return true
	return false

func _atterrit() -> void:
	if vy < -5.0 and not _tenu("bas") and niveau and niveau.trace.fraiche(global_position) == "vert":
		rebondir(REBOND_VERT_HAUT if _tenu("saut") else REBOND_VERT)
		return
	if _toile(): return
	if niveau and vy < -6.0 and not _tenu("bas") and niveau.sur_papier(global_position):      # l'eau sans bleu : une feuille tendue, elle renvoie
		niveau.choc_papier(global_position, -vy)
		rebondir(clampf(-vy * (0.82 if _tenu("saut") else 0.5), 4.0, 12.5), "papier")
		return
	var dure := vy < -17.0
	v = maxf(0.0, vh.dot(avant()))
	plume_perdue = false
	if figure in ["arriere"]: v = 0.0
	if vh.length() > 2.0 and figure not in ["arriere"]:
		cap = atan2(vh.x, vh.z)
		v = minf(vh.length(), V_MAX * 1.25)
	vy = 0.0
	t_sol = 0.0
	figure = ""
	_mur_t = 0.0
	Jeu.son("chute", 0.8 if dure else 1.15, 1.0 if dure else 0.55)
	Formes.particules(get_parent(), global_position, Color(0.96, 0.92, 0.84), 10 if dure else 5, 3.0, 0.1, 0.35)
	if _tenu("bas") and not _ombre_finie and ombre_possible(): _ombre_debut(); return      # il retombe droit dans son ombre
	_va(E.SOL)

const AVION_V := 11.6                  # l'avion de papier : il file, et descend d'un mètre tous les trois mètres
const AVION_CHUTE := 3.8
func _vole(dt: float, dir: Vector3) -> void:
	if cible_anneau and _appui("coup"): _accroche(cible_anneau); return
	if not _tenu("coup") or sans_vent():      # on lâche : Plume se déplie, et on retombe en gardant la main
		vh *= 0.55
		figure = "tombe"
		_va(E.AIR)
		Jeu.son("plane", 1.2, 0.6)
		return
	vy = move_toward(vy, -AVION_CHUTE, 70.0 * dt)
	var tour_ := clampf(angle_difference(atan2(vh.x, vh.z), atan2(dir.x, dir.z)), -1, 1) if dir.length() > 0.3 else 0.0
	penche_avion = tour_
	vh = vh.normalized() * move_toward(vh.length(), AVION_V, 12.0 * dt)
	vh = vh.rotated(Vector3.UP, tour_ * 2.3 * dt)
	cap = atan2(vh.x, vh.z)
	frapper(global_position + avant() * 0.7 + Vector3.UP * 0.5, 1.25, "coup")
	if etat != E.AVION: return
	var a := vh
	_avance(vh + Vector3(0, vy, 0))
	if is_on_floor():
		v = vh.length()
		_va(E.GLISSE)
		Jeu.son("chute", 1.3, 0.6)
	elif is_on_wall() and a.normalized().dot(get_wall_normal()) < -0.6:
		_saute(1.0, get_wall_normal() * 4.5, "tombe", false)      # (il rebondit : un mur n'est pas une échelle)
		_sonne = 0.5
		Jeu.son("chute", 0.7)

func _glisse(dt: float, dir: Vector3) -> void:
	v = move_toward(v, 0.0, 14.0 * dt)
	if dir.length() > 0.3: cap = rotate_toward(cap, atan2(dir.x, dir.z), 1.4 * dt)
	if _tampon > 0.0:
		_saute(9.6, avant() * maxf(v, 4.4), "roulade", false)
		Jeu.son("saut")
		return
	frapper(global_position + avant() * 0.7 + Vector3.UP * 0.4, 1.0, "coup")
	_avance(avant() * v + Vector3(0, -3.0, 0))
	if v < 0.8:
		t_sol = 9.0
		_va(E.SOL)
	elif not is_on_floor():
		vh = avant() * v; vy = 0.0; figure = "tombe"
		_va(E.AIR)

const PILON_TEMPS := 0.26                # il remonte les genoux, il a l'air d'attendre, et il se laisse tomber assis
const PILON_V := 21.0
func _pilon(dt: float) -> void:
	if t < PILON_TEMPS: vy = 1.9 * (1.0 - t / PILON_TEMPS)
	else: vy = maxf(vy - 80.0 * dt, -PILON_V)
	_avance(Vector3(0, vy, 0))
	if t > PILON_TEMPS:
		frapper(global_position, 1.3, "pilon")
		if is_on_floor():
			Jeu.son("pouf", randf_range(0.95, 1.06))
			Formes.poussiere(get_parent(), global_position)
			if cam: cam.secoue(0.05)
			frapper(global_position, 2.3, "pilon")
			impact.emit(global_position)
			v = 0.0
			if niveau and niveau.trace.fraiche(global_position) == "vert":
				vh = Vector3.ZERO
				rebondir(REBOND_VERT_PILON)
				return
			if niveau and niveau.sur_papier(global_position):
				vh = Vector3.ZERO
				niveau.choc_papier(global_position, 30.0)
				rebondir(14.0, "papier")
				return
			if couleur == "eau" and niveau and controle: _grand_seau()
			_va(E.PILON_SOL)

func _pilon_sol() -> void:
	_avance(Vector3(0, -2, 0))
	if _tampon > 0.0:
		_saute(SAUT_PILON, Vector3.ZERO, "haut", false)
		Jeu.son("saut3")
	elif t > 0.34: _va(E.SOL)

# ------------------------------------------------------------------- les rebords
func _rayon(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))

func _attraper(n: Vector3) -> bool:
	var f := -n
	var tete := global_position + Vector3.UP * 2.2
	if not _rayon(global_position + Vector3.UP * 0.1, tete).is_empty(): return false       # (rien au-dessus : sinon on entrerait dans un toit)
	if not _rayon(tete, tete + f * 0.95).is_empty(): return false
	var h := _rayon(tete + f * 0.62, tete + f * 0.62 + Vector3.DOWN * 1.25)
	if h.is_empty() or h.normal.y < 0.62 or h.collider is AnimatableBody3D: return false
	var y: float = h.position.y
	if not _rayon(h.position + Vector3.UP * 0.1, h.position + Vector3.UP * 1.5).is_empty(): return false
	if y - global_position.y < 1.0: return false
	_bord_haut = h.position
	global_position.y = y - 1.5
	cap = atan2(f.x, f.z)
	_mur_n = n
	_monte = -1.0
	vh = Vector3.ZERO; vy = 0.0; velocity = Vector3.ZERO
	_va(E.CORNICHE)
	Jeu.son("mur", 1.4, 0.6)
	return true

func _corniche(dt: float, dir: Vector3) -> void:
	if _monte >= 0.0:
		_monte += dt / 0.28
		var p := Vector3(_depart.x, _bord_haut.y, _depart.z)
		global_position = _depart.lerp(p, minf(1.0, _monte * 1.6)) if _monte < 0.625 else p.lerp(_bord_haut, minf(1.0, (_monte - 0.625) / 0.375))
		if _monte >= 1.0:
			global_position = _bord_haut + Vector3.UP * 0.03
			v = 0.0; t_sol = 9.0
			_va(E.SOL)
		return
	var vers := -_mur_n
	if _tampon > 0.0 or (t > 0.16 and dir.dot(vers) > 0.5):
		_tampon = 0.0
		_monte = 0.0
		_depart = global_position
	elif _appui("bas") or (t > 0.25 and dir.dot(vers) < -0.6):
		vh = _mur_n * 1.5; vy = 0.0; figure = "tombe"
		_mur_t = 0.0
		_va(E.AIR)

# ------------------------------------------------------------------- dans l'eau
func _nage(dt: float, dir: Vector3, eau: float) -> void:
	if eau == -INF:
		vy = maxf(vy, 0.0); figure = "tombe"
		_va(E.AIR)
		return
	var prof := eau - global_position.y
	if _souffle > 0.0 or fatigue < 0.3 and _appui("coup") and _souffle < -0.35 and Jeu.geste("souffle"): _torpille(dt, dir, prof); return
	_souffle -= dt
	vh = vh.move_toward(dir * 5.4 * (1.0 - 0.72 * fatigue), 12.0 * dt)
	if dir.length() > 0.1: cap = rotate_toward(cap, atan2(dir.x, dir.z), 6.0 * dt)
	var cible := 0.9 if prof > 1.25 and controle else 0.0      # (pendant qu'on se parle, il reste à sa profondeur)
	if _tenu("saut"): cible = 5.6
	elif _tenu("bas"): cible = -5.8
	if fatigue > 0.0: cible = lerpf(cible, -1.6, smoothstep(0.45, 1.0, fatigue))      # (trop loin en mer : ses bras n'en peuvent plus)
	vy = move_toward(vy, cible, 26.0 * dt)
	_pas += vh.length() * dt
	if _pas > 4.0:
		_pas = 0.0
		Jeu.son("nage", randf_range(0.9, 1.1), 0.7)
	var surface := prof < 1.45
	if surface and _tampon > 0.0:
		_saute(13.6, vh, "saut", true)
		Jeu.son("plouf", 1.3, 0.6)
		return
	if surface and vy > 0.0 and prof <= 1.2:
		vy = (1.2 - prof) * -2.0
	var courant := Vector3.ZERO                       # un courant : plus fort que lui
	for c in get_tree().get_nodes_in_group("courants_eau"): courant += c.pousse_eau(global_position + Vector3.UP * 0.7)
	_avance(vh + Vector3(0, vy, 0) + courant)
	if is_on_floor() and prof < 1.05:
		v = vh.length(); vy = 0.0
		_va(E.SOL)
	elif surface and is_on_wall() and dir.length() > 0.2:
		var n := get_wall_normal()
		n.y = 0
		if n.length() > 0.5: _attraper(n.normalized())

# le grand souffle (cadeau d'Outremer) : une torpille, droit où il regarde ; Saut et Maj la font monter ou descendre
const SOUFFLE_T := 0.55
const SOUFFLE_V := 15.0
var fatigue := 0.0                                # 0 frais, 1 épuisé : la mer (scripts/mer.gd)
var _souffle := -1.0                              # > 0 : il file ; ensuite, le temps qu'il reprenne haleine
var _souffle_d := Vector3.FORWARD
func _torpille(dt: float, dir: Vector3, prof: float) -> void:
	if _souffle <= 0.0:
		_souffle = SOUFFLE_T
		var d := dir if dir.length() > 0.1 else avant()
		if cam and cam.premiere: d = -cam.oeil.global_basis.z
		_souffle_d = d.normalized()
		Jeu.son("souffle")
	_souffle -= dt
	var leve := (1.0 if _tenu("saut") else 0.0) - (1.0 if _tenu("bas") else 0.0)
	var but := Vector3(_souffle_d.x, _souffle_d.y if leve == 0.0 else leve * 0.75, _souffle_d.z)
	if dir.length() > 0.1: but = Vector3(dir.x, but.y, dir.z)
	_souffle_d = _souffle_d.slerp(but.normalized(), 1.0 - exp(-6.0 * dt)) if _souffle_d.angle_to(but) < 3.0 else but.normalized()
	if prof < 1.4 and _souffle_d.y > 0.0: _souffle_d.y = 0.0
	cap = atan2(_souffle_d.x, _souffle_d.z)
	var q := _souffle_d * SOUFFLE_V * (0.55 + 0.45 * smoothstep(0.0, SOUFFLE_T * 0.6, _souffle))
	vh = Vector3(q.x, 0, q.z) * 0.5; vy = q.y * 0.5
	if randf() < 0.7: Formes.particules(get_parent(), global_position + Vector3.UP * 0.6 - _souffle_d * 0.7, Color("dff6ff"), 3, 1.5, 0.09, 0.6)
	_avance(q)
	frapper(global_position + Vector3.UP * 0.6 + _souffle_d * 0.8, 1.1, "souffle")
	if is_on_wall() and get_wall_normal().dot(_souffle_d) < -0.7: _souffle = minf(_souffle, 0.0)

# ------------------------------------------------------------------- coups, blessures
# le coup de pinceau : Fusain l'apprend à Ocre. Il étourdit, il casse les caisses, et il peint ce qu'on a devant soi
var _a_touche := false
var _a_peint := false
var _t_sans := 0.0
func _donner_un_coup() -> void:
	if coup > 0.12: return
	if pinceau_colle > 0.0: Jeu.son("splotch", 1.9, 0.35); return
	if not Jeu.geste("coup"):
		if Time.get_ticks_msec() * 0.001 > _t_sans and get_tree().get_nodes_in_group("frappable").any(func(o): return o.global_position.distance_to(global_position) < 5.0):
			_t_sans = Time.get_ticks_msec() * 0.001 + 25.0
			Jeu.message.emit("Ocre ne sait pas encore frapper avec son pinceau" + (". Avec du jaune, on entoure !" if couleur != "" else ""), 2.6)
		return
	_a_touche = false; _a_peint = false
	coup_n = (coup_n + 1) % 2 if coup > 0.0 else 0
	coup = 0.32
	v = maxf(v, 2.5)
	Jeu.son("pinceau", 1.0 + 0.12 * coup_n)

func _coup(dt: float) -> void:
	if coup <= 0.0: return
	coup = maxf(0.0, coup - dt)
	if etat not in [E.SOL, E.BAS, E.AIR]: coup = 0.0
	elif coup > 0.1:
		if frapper(global_position + avant() * 1.05 + Vector3.UP * 0.6, 1.25, "coup"): _a_touche = true
		if not _a_peint and coup < 0.23 and (not _a_touche or chose_devant()): _a_peint = true; _peint_devant()
func _peint_devant() -> void:
	if couleur in ["", "eau"] or niveau == null: return
	var chose := chose_devant()
	if chose:
		if couleur != chose.couleur and not (couleur == "orange" and chose.couleur in ["rouge", "jaune"]): Jeu.message.emit(chose.refus(), 2.0); Jeu.son("menu", 0.5)
		elif depense(COUT_MAISON):
			Jeu.son("splotch", 0.9)
			Formes.particules(get_parent(), global_position + avant() * 0.9 + Vector3.UP, couleur_vive(), 34, 7.0, 0.13)
			chose.peint_en(couleur, global_position)
		return
	var mur := maison_devant()
	if mur.is_empty(): return
	var i: int = mur.collider.get_meta("facade")
	if not niveau.trace.maison_a_peindre(i, couleur): return
	if depense(COUT_MAISON):
		Jeu.son("splotch", 0.8)
		Formes.particules(get_parent(), mur.position, couleur_vive(), 34, 7.0, 0.13)
		niveau.trace.repeindre(i, mur.position, couleur)
		niveau.histoire.maison_repeinte()

func frapper(p: Vector3, r: float, genre: String) -> bool:
	var un := false
	for o in get_tree().get_nodes_in_group("frappable"):
		if _touches.has(o) or (o.coeur() if o.has_method("coeur") else o.global_position).distance_to(p) > r + o.rayon: continue      # (coeur : là où ça se tape, pour ce qui est très grand)
		if genre == "coup": _touches[o] = true
		o.frappe(genre, self)
		un = true
	return un

func rebond() -> void:                                    # sur la tête d'un ennemi
	_saute(14.4 if _tenu("saut") else 9.8, vh, "saut", false)

func blesser(depuis: Vector3, force := 1) -> bool:
	if Jeu.triche["intouchable"] or invincible > 0.0 or _souffle > 0.0 or niveau and niveau.parle() or etat in [E.FIGE, E.AVION, E.PILON, E.OMBRE]: return false
	force = force if Jeu.niveau() == 2 else mini(force, 1)                          # (à l'encre, les gros coups des derniers lieux valent deux)
	vie = maxi(0, vie - force)
	_calme = 0.0
	Jeu.compte_change.emit()
	Jeu.son("mal")
	if niveau: _renverse()
	if cam: cam.secoue(0.3)
	var d := global_position - depuis
	d.y = 0
	d = d.normalized() if d.length() > 0.05 else -avant()
	cap = atan2(-d.x, -d.z)
	vh = d * 5.6; vy = 7.0
	invincible = 1.8
	_va(E.BLESSE)
	return true

# du rouge tout frais, des braises : ça pique ! un petit bond, et un quart de pastille (on n'en meurt pas)
var _brulure := 0.0
func se_brule() -> void:
	if _brulure > 0.0 or invincible > 0.0 or Jeu.triche["intouchable"] or etat not in [E.SOL, E.BAS, E.GLISSE, E.PILON_SOL] or niveau and niveau.parle(): return
	_brulure = 1.1
	if quarts > 0: quarts -= 1
	elif vie > 1: vie -= 1; quarts = 3
	_calme = 0.0
	Jeu.compte_change.emit()
	Jeu.son("feu", 1.7, 0.6); Jeu.son("mal", 1.35, 0.5)
	Formes.particules(get_parent(), global_position + Vector3.UP * 0.2, Jeu.connue(Color("ff8a4a")), 12, 4.0, 0.09, 0.5)
	if niveau and niveau.trace.fraiche(global_position) == "rouge" and not Jeu.fait("vu_brulure"):
		Jeu.faire("vu_brulure")
		Jeu.message.emit("Aïe ! Le rouge frais brûle tout le monde, toi aussi. Saute par-dessus, ou attends qu'il sèche.", 4.5)
	_saute(8.5, avant() * v, "haut", false)
	modele.montre("surpris", 0.7)
func _sol_brulant(dt: float) -> void:
	_brulure = maxf(0.0, _brulure - dt)
	if niveau == null or _brulure > 0.0 or not is_on_floor() or Duel.en_cours or GrandPortrait.sans_fin(): return
	var tr: Trace = niveau.trace
	if not tr.sans_juste and tr.fraiche(global_position) == "rouge" and tr.age(global_position) > 1.0: se_brule()

# un choc renverse un tiers du bocal le plus plein : par terre, exactement ce qu'on a perdu, le temps de le reprendre
func _renverse() -> void:
	var miens: Array = Jeu.pots_a_soi()
	if miens.is_empty() or Jeu.triche["peinture"] or GrandPortrait.sans_fin(): return
	var p: String = miens.reduce(func(a, b): return b if float(Jeu.partie["pots"][b]) > float(Jeu.partie["pots"][a]) else a)
	var q: float = float(Jeu.partie["pots"][p]) * (1.0 / 6.0 if Jeu.geste("biscuit") else 1.0 / 3.0)
	if q < 0.4: return
	Jeu.partie["pots"][p] = float(Jeu.partie["pots"][p]) - q
	if niveau.ui: niveau.ui.bocal_renverse(p, q)
	Jeu.son("splotch", 1.2, 0.7)
	Objets.renverser(niveau, global_position + Vector3.UP * 1.0, p, q)

func _blesse(dt: float) -> void:
	vy -= 30.0 * dt
	vh = vh.move_toward(Vector3.ZERO, 5.5 * dt)
	_avance(vh + Vector3(0, vy, 0))
	if t > 0.25 and is_on_floor() or t > 1.5:
		if vie <= 0 and not Recits.croque(self): niveau.recommencer()
		v = 0.0; t_sol = 9.0; vy = 0.0; figure = "tombe"
		_va(E.SOL if is_on_floor() else E.AIR)

func _tombe_dans_le_vide() -> void:
	if niveau.occupe: return
	if niveau.couches and _sur_couche > 0: niveau.couches.met(_sur_couche)
	if Jeu.triche["intouchable"]: placer(_sur + Vector3.UP * 0.6, cap); return
	if Jeu.niveau() > 0: vie = maxi(0, vie - 1)
	Jeu.compte_change.emit()
	Jeu.son("mal", 0.8)
	if vie <= 0 and not Recits.croque(self):
		niveau.recommencer()
		return
	placer(_sur + Vector3.UP * 0.6, cap)
	invincible = 1.8
	Jeu.message.emit("Oups !", 1.0)

func figer() -> void:                                     # la petite danse de l'éclat
	vh = Vector3.ZERO; v = 0.0; vy = minf(vy, 0.0)
	_va(E.FIGE)
func lache() -> void:                                     # (le mur auquel il se tenait vient de disparaître)
	lierre = null
	figure = "tombe"; vy = 0.0; _monte = -1.0
	_va(E.AIR)

func liberer() -> void:
	figure = "tombe"; t_sol = 9.0
	_va(E.SOL if is_on_floor() else E.AIR)

# --- assis sur un banc, sur un tabouret (scripts/sieges.gd) : un petit saut, il se tourne, il se pose
var siege: Siege = null
var _de_siege := Vector3.ZERO
func asseoir(s: Siege) -> void:
	_va(E.ASSIS)
	siege = s
	_de_siege = global_position
	v = 0.0; vy = 0.0; vh = Vector3.ZERO; velocity = Vector3.ZERO
	figure = ""
const ASSEOIR := 0.46
func _sieger(dir: Vector3) -> void:
	var q := clampf(t / ASSEOIR, 0.0, 1.0)
	global_position = _de_siege.lerp(siege.place, smoothstep(0.0, 1.0, q)) + Vector3.UP * sin(PI * q) * 0.30
	cap = lerp_angle(cap, siege.tourne, smoothstep(0.0, 1.0, q))
	if q >= 1.0 and not siege.has_meta("son"): siege.set_meta("son", 1); Jeu.son("assis", 1.0, 0.7)
	if t < ASSEOIR + 0.15: return
	if dir.length() > 0.45 or _appui("saut") or _appui("parler") or _appui("coup") or _tenu("peindre"):
		siege.remove_meta("son")
		var a := siege.tourne
		_tampon = 0.0
		_va(E.AIR)
		figure = "saut"; vy = 4.6; vh = Vector3(sin(a), 0, cos(a)) * 2.6; v = 2.6
		Jeu.son("saut", 1.1, 0.5)
# --- dans le wagonnet de la Mine (scripts/wagonnet.gd) : il suit sa voie, Ocre tient les commandes
var wagon: Wagonnet = null
func entre_wagon(w: Wagonnet) -> void:
	_va(E.WAGON)
	wagon = w
	v = 0.0; vy = 0.0; vh = Vector3.ZERO; velocity = Vector3.ZERO
	figure = ""; _tampon = 0.0
func _conduit(dt: float, dir: Vector3) -> void:
	if not is_instance_valid(wagon): wagon = null; _va(E.AIR); return
	var w := wagon
	var bond := _appui("saut")
	w.conduit(dt, dir, bond and w.couleur == "vert")
	global_position = w.siege()
	cap = w.rotation.y
	velocity = w.tangente() * w.v
	if t < 0.15: return
	if bond and w.couleur != "vert": _descend(dir, 12.0)
	elif _appui("bas"): _descend(dir, 7.0)
	elif _appui("parler"): w.sonne()
	elif (_appui("coup") or _appui("peindre")) and couleur not in ["", "eau"]:
		if couleur == "orange" and w.couleur == "orange":
			if depense(COUT_ETINCELLE): _lance_etincelle()
		elif w.couleur != couleur and depense(COUT_WAGON): w.peins(couleur); _coup_wagon = 0.3
	_coup_wagon = maxf(0.0, _coup_wagon - dt)
const COUT_WAGON := 1.0
var _coup_wagon := 0.0
func _descend(dir: Vector3, haut: float) -> void:              # il saute du wagonnet, avec l'élan qu'il a
	var w := wagon
	var va := w.tangente() * w.v
	_va(E.AIR)
	global_position += Vector3.UP * 0.35
	figure = "saut"; vy = haut + maxf(0.0, va.y) * 0.5
	vh = (Vector3(va.x, 0, va.z) * 0.75 + dir * 4.6).limit_length(11.0)
	v = Vector2(vh.x, vh.z).length()
	Jeu.son("saut", 1.05)
func _fige(dt: float) -> void:
	if niveau and niveau.eau_a(global_position) > global_position.y + 1.0: vy = 0.0
	else: vy = maxf(vy - 30.0 * dt, -20.0)
	_avance(Vector3(0, vy, 0))
	if is_on_floor(): vy = 0.0
