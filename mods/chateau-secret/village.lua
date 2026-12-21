-- La suite de l'aventure : Bourg-Champignon (niveau 2). Voir docs/aventure_conception.md.
--
-- Ce fichier est lu après suite_aventure.lua (ordre alphabétique) : le niveau du village est
-- déclaré après la Grand-Route et reçoit le numéro 59, celui des scripts générés par
-- outils/aventure_village.py. Les positions utiles viennent de donnees_village.lua (généré).
--
-- Zones : 1 le bourg (dehors), 2 le clocher, 3 la mairie (les cadres vides attendent de futurs
-- tableaux), 4 les égouts.

---------------------------------------------------------------------------
-- Le niveau
---------------------------------------------------------------------------
-- Il emprunte le cours de Bowser des ténèbres (le jeu n'y range que l'étoile n°0 : la clé).
COURS_VILLAGE = COURSE_BITDW
LEVEL_VILLAGE = level_register("level_village_entry", COURS_VILLAGE, "BOURG-CHAMPIGNON", "village", 28000, 0x28, 0x28, 0x28)
if LEVEL_VILLAGE ~= 59 then
    log_to_console(string.format("Chateau Secret : Bourg-Champignon au niveau %d au lieu de 59 (un autre mod décale les numéros)", LEVEL_VILLAGE))
end

local D = VILLAGE_DONNEES

-- Les 12 étoiles du bourg, rangées dans des places libres de la sauvegarde.
-- [index (paramètre de l'étoile)] = { cours, numéro, nom }
ETOILES_VILLAGE = {
    [0]  = { COURSE_BITDW, 2, "Le facteur en retard" },
    [1]  = { COURSE_BITDW, 3, "Cache-cache avec Pipo" },
    [2]  = { COURSE_BITDW, 4, "Sonner la grosse cloche" },
    [3]  = { COURSE_BITDW, 5, "Le trésor du marchand" },
    [4]  = { COURSE_BITDW, 6, "La course sur les toits" },
    [5]  = { COURSE_PSS, 3, "Le bébé pingouin perdu" },
    [6]  = { COURSE_PSS, 4, "La vanne des égouts" },
    [7]  = { COURSE_PSS, 5, "Le secret de la fontaine" },
    [8]  = { COURSE_PSS, 6, "La roue du moulin à eau" },
    [9]  = { COURSE_COTMC, 4, "Les 8 pièces rouges du bourg" },
    [10] = { COURSE_COTMC, 5, "Le chemin de ronde" },
    [11] = { COURSE_COTMC, 6, "100 pièces au bourg" },
}
local NB_ETOILES_VILLAGE = 12

local function fichier()
    return get_current_save_file_num() - 1
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

function etoile_village_trouvee(idx)
    local e = ETOILES_VILLAGE[idx]
    if e == nil then return false end
    return save_file_get_star_flags(fichier(), e[1] - 1) & (1 << e[2]) ~= 0
end

function etoiles_village()
    local n = 0
    for idx = 0, NB_ETOILES_VILLAGE - 1 do
        if etoile_village_trouvee(idx) then n = n + 1 end
    end
    return n
end

local function dans_village()
    return gNetworkPlayers[0].currLevelNum == LEVEL_VILLAGE
end

local function pres(m, p, r, dy)
    if (m.pos.x - p[1]) ^ 2 + (m.pos.z - p[3]) ^ 2 > r * r then return false end
    return dy == nil or math.abs(m.pos.y - p[2]) < dy
end

-- Toutes les étoiles du niveau : sans sortie.
local COMPORTEMENTS_ETOILE = { id_bhvStar, id_bhvStarSpawnCoordinates, id_bhvSpawnedStarNoLevelExit }
local function regler_etoiles()
    for _, bhv in ipairs(COMPORTEMENTS_ETOILE) do
        local o = obj_get_first_with_behavior_id(bhv)
        while o ~= nil do
            o.oInteractionSubtype = o.oInteractionSubtype | INT_SUBTYPE_NO_EXIT
            -- (la couleur, dorée ou bleue : etoiles.lua)
            o = obj_get_next_with_same_behavior_id(o)
        end
    end
end

-- Quand Mario prend une étoile : on retire ce que le jeu vient de cocher dans le cours du niveau
-- et on coche la bonne place (voir ETOILES_VILLAGE).
local avantEtoile = nil
hook_event(HOOK_ALLOW_INTERACT, function(m, o, typeInteraction)
    if m.playerIndex == 0 and typeInteraction == INTERACT_STAR_OR_KEY and dans_village() then
        avantEtoile = { flags = save_file_get_star_flags(fichier(), COURS_VILLAGE - 1), idx = (o.oBehParams >> 24) & 0xFF }
    end
end)
hook_event(HOOK_ON_INTERACT, function(m, o, typeInteraction, valeur)
    if m.playerIndex ~= 0 or typeInteraction ~= INTERACT_STAR_OR_KEY or avantEtoile == nil then return end
    local f = fichier()
    local maintenant = save_file_get_star_flags(f, COURS_VILLAGE - 1)
    local nouveaux = maintenant & ~avantEtoile.flags & 0xFF
    if nouveaux ~= 0 then save_file_remove_star_flags(f, COURS_VILLAGE - 1, nouveaux) end
    local e = ETOILES_VILLAGE[avantEtoile.idx]
    avantEtoile = nil
    if e == nil then return end
    save_file_set_star_flags(f, e[1] - 1, 1 << e[2])
    save_file_do_save(f, true)
    m.numStars = save_file_get_total_star_count(f, COURSE_MIN - 1, COURSE_MAX - 1)
    djui_popup_create(string.format("Étoile trouvée !\n%s\n(Bourg-Champignon : %d / %d)", e[3], etoiles_village(), NB_ETOILES_VILLAGE), 3)
end)

---------------------------------------------------------------------------
-- Les donneurs d'étoiles (invisibles) : quand une quête est finie, ils font apparaître son
-- étoile (paramètre = index de l'étoile), qui vole jusqu'à sa place.
---------------------------------------------------------------------------
local recompenses = {}      -- [index] = true : l'étoile est due (pendant la visite)
local function donneur_init(o)
    o.oFlags = OBJ_FLAG_ACTIVE_FROM_AFAR
end
local function donneur_boucle(o)
    local idx = (o.oBehParams >> 24) & 0xFF
    if recompenses[idx] == true then
        recompenses[idx] = "donnee"
        spawn_no_exit_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        obj_mark_for_deletion(o)
    end
end
local id_bhvDonneur = hook_behavior(nil, OBJ_LIST_DEFAULT, true, donneur_init, donneur_boucle, "bhvVillageDonneur")

local function donner_etoile(idx, depuis, vers)
    recompenses[idx] = true
    spawn_non_sync_object(id_bhvDonneur, E_MODEL_NONE, depuis[1], depuis[2], depuis[3], function(o)
        o.oBehParams = idx << 24
        o.oHomeX, o.oHomeY, o.oHomeZ = vers[1], vers[2], vers[3]
    end)
end

---------------------------------------------------------------------------
-- Les objets mobiles : la roue du moulin à eau et ses aubes, les engrenages du clocher,
-- l'eau des égouts
---------------------------------------------------------------------------
local E_MODEL_ROUE = smlua_model_util_get_id("roue_moulin_geo")
local E_MODEL_AUBE = smlua_model_util_get_id("planche_moulin_geo")
local COL_AUBE = smlua_collision_util_get("planche_moulin_collision")
local E_MODEL_ENGRENAGE = smlua_model_util_get_id("engrenage_geo")
local COL_ENGRENAGE = smlua_collision_util_get("engrenage_collision")
local E_MODEL_ENGRENAGE_DECO = smlua_model_util_get_id("engrenage_deco_geo")
local E_MODEL_EAU_CANAL = smlua_model_util_get_id("eau_canal_geo")
local E_MODEL_EAU_CITERNE = smlua_model_util_get_id("eau_citerne_geo")

local ROUE = D.roue
local DECALAGE_AUBES = 180         -- les aubes dépassent de la roue côté lac (pas dans le mur du moulin)

local function angle_roue(t)
    return 2 * math.pi * (t % ROUE.periode) / ROUE.periode
end

local function roue_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end
local function roue_boucle(o)
    o.oFaceAnglePitch = math.floor(angle_roue(get_global_timer()) * 32768 / math.pi) & 0xFFFF
end
local id_bhvRoue = hook_behavior(nil, OBJ_LIST_DEFAULT, true, roue_init, roue_boucle, "bhvVillageRoue")

-- Même calcul que les planches du moulin de la route : l'aube k est à l'angle 2.pi.k/n - angle.
function position_aube(k, t)
    local a = 2 * math.pi * k / ROUE.n - angle_roue(t)
    return ROUE.moyeu[1] + DECALAGE_AUBES, ROUE.moyeu[2] + ROUE.rayon * math.sin(a),
           ROUE.moyeu[3] + ROUE.rayon * math.cos(a)
end
local function aube_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_AUBE
    o.oCollisionDistance = 600
    o.oDrawingDistance = 30000
end
local function aube_boucle(o)
    local x, y, z = position_aube(o.oBehParams2ndByte, get_global_timer())
    o.oVelX, o.oVelY, o.oVelZ = x - o.oPosX, y - o.oPosY, z - o.oPosZ
    o.oPosX, o.oPosY, o.oPosZ = x, y, z
    load_object_collision_model()
end
local id_bhvAube = hook_behavior(nil, OBJ_LIST_SURFACE, true, aube_init, aube_boucle, "bhvVillageAube")

-- Les engrenages du clocher : on monte dessus, ils tournent (et emportent Mario)
local function engrenage_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_ENGRENAGE
    o.oCollisionDistance = 900
    o.oDrawingDistance = 20000
end
local function engrenage_boucle(o)
    o.oAngleVelYaw = o.oHomeY == 0 and 0 or math.floor(o.oHomeY)   -- la vitesse est rangée dans oHomeY
    o.oFaceAngleYaw = (o.oFaceAngleYaw + o.oAngleVelYaw) & 0xFFFF
    o.oMoveAngleYaw = o.oFaceAngleYaw
    load_object_collision_model()
end
local id_bhvEngrenage = hook_behavior(nil, OBJ_LIST_SURFACE, true, engrenage_init, engrenage_boucle, "bhvVillageEngrenage")

-- Les engrenages des murs (décor) : debout contre le mur (roulis), ils tournent sur eux-mêmes
local function deco_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 20000
    o.oFaceAngleRoll = 0x4000
end
local function deco_boucle(o)
    o.oFaceAnglePitch = (o.oFaceAnglePitch + 0xA0) & 0xFFFF
end
local id_bhvEngrenageDeco = hook_behavior(nil, OBJ_LIST_DEFAULT, true, deco_init, deco_boucle, "bhvVillageEngrenageDeco")

-- L'eau des égouts (le dessin ; la collision d'eau suit avec set_water_level)
local EAUX = D.eaux_egouts
local niveauxEau = { EAUX.haute, EAUX.haute }       -- canal, citerne (pendant la visite)
local vanneOuverte = false
local function eau_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end
local function eau_boucle(o)
    o.oPosY = niveauxEau[o.oBehParams2ndByte]
end
local id_bhvEauEgouts = hook_behavior(nil, OBJ_LIST_DEFAULT, true, eau_init, eau_boucle, "bhvVillageEauEgouts")

---------------------------------------------------------------------------
-- Les quêtes du bourg
---------------------------------------------------------------------------
local quete = {}            -- l'état des quêtes pendant la visite (remis à zéro à chaque visite)

local function chrono(frames)
    return string.format("%d'%02d", math.floor(frames / 1800), math.floor(frames / 30) % 60)
end

-- 1. Le facteur : trois lettres à livrer en 2 minutes
local DUREE_FACTEUR = 120 * 30
local DESTINATAIRES = {
    { cle = "pecheur", nom = "au pêcheur" },
    { cle = "garde_nord", nom = "au garde de la porte du nord" },
    { cle = "ramoneur", nom = "au ramoneur" },
}
local function facteur_commencer(m)
    if recompenses[0] ~= nil or quete.facteur ~= nil then return end
    quete.facteur = { fin = get_global_timer() + DUREE_FACTEUR, livrees = {}, n = 0 }
    son(m, SOUND_GENERAL_RACE_GUN_SHOT)
    djui_popup_create("Trois lettres à livrer en 2 minutes :\nle pêcheur, le garde du nord, le ramoneur !", 3)
end
local function facteur_update(m)
    local F = quete.facteur
    if F == nil then return end
    for i, d in ipairs(DESTINATAIRES) do
        if not F.livrees[i] and pres(m, D[d.cle], 300, 300) then
            F.livrees[i] = true
            F.n = F.n + 1
            son(m, SOUND_MENU_COLLECT_SECRET)
            if F.n < #DESTINATAIRES then
                djui_popup_create(string.format("Lettre remise %s (%d / %d)", d.nom, F.n, #DESTINATAIRES), 2)
            end
        end
    end
    if F.n == #DESTINATAIRES then
        quete.facteur = nil
        son(m, SOUND_GENERAL_RACE_GUN_SHOT)
        djui_popup_create("Toutes les lettres sont livrées !\nLe facteur te remercie.", 3)
        local f = D.facteur
        donner_etoile(0, { m.pos.x, m.pos.y + 200, m.pos.z }, { f[1] + 250, f[2] + 250, f[3] + 150 })
    elseif get_global_timer() > F.fin then
        quete.facteur = nil
        son(m, SOUND_MENU_CAMERA_BUZZ)
        djui_popup_create("Trop tard ! Retourne voir le facteur,\ndevant la mairie.", 3)
    end
end

-- 2. Cache-cache : les 5 copains de Pipo
local E_MODEL_TOAD_ID = E_MODEL_TOAD
local function cache_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 8000
    o.oAnimations = gObjectAnimations.toad_seg6_anims_0600FB58
    obj_init_animation(o, 6)
    obj_scale(o, 0.6)
end
local function cache_boucle(o)
    local m = gMarioStates[0]
    o.oFaceAngleYaw = obj_angle_to_object(o, m.marioObj)
    if quete.caches == nil then return end
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    if dx * dx + dz * dz < 180 * 180 and math.abs(dy) < 200 then
        local i = o.oBehParams2ndByte
        quete.caches[i] = true
        local n = 0
        for _ in pairs(quete.caches) do n = n + 1 end
        son(m, SOUND_MENU_COLLECT_SECRET)
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, o.oPosX, o.oPosY + 60, o.oPosZ, nil)
        if n < #D.caches then
            djui_popup_create(string.format("Trouvé ! (%d / %d)", n, #D.caches), 2)
        else
            djui_popup_create("Tous trouvés ! Pipo t'attend sur la place.", 3)
            local c = D.chef_cache
            donner_etoile(1, { c[1], c[2] + 300, c[3] }, { c[1], c[2] + 260, c[3] + 350 })
        end
        obj_mark_for_deletion(o)
    end
end
local id_bhvToadCache = hook_behavior(nil, OBJ_LIST_LEVEL, true, cache_init, cache_boucle, "bhvVillageToadCache")

local function cache_commencer(m)
    if quete.caches ~= nil or recompenses[1] ~= nil then return end
    quete.caches = {}
    for i, p in ipairs(D.caches) do
        spawn_non_sync_object(id_bhvToadCache, E_MODEL_TOAD_ID, p[1], p[2], p[3], function(o)
            o.oBehParams2ndByte = i
            o.oBehParams = i << 16
        end)
    end
    djui_popup_create("Cache-cache ! Retrouve les 5 copains de Pipo.", 3)
end

-- 3. La grosse cloche (zone 2) : une attaque au sol sur son sommet
local function cloche_update(m)
    if recompenses[2] ~= nil then return end
    local c = D.cloche
    if m.action ~= ACT_GROUND_POUND_LAND or not pres(m, c, c[4] + 20, 40) then return end
    son(m, SOUND_GENERAL_METAL_POUND)
    son(m, SOUND_GENERAL_BIG_CLOCK)
    set_camera_shake_from_point(SHAKE_POS_LARGE, c[1], c[2], c[3])
    djui_popup_create("DONG ! La cloche résonne dans tout le bourg.", 2)
    -- (pas au-dessus de la cloche : la corde y passe, l'étoile apparaissait dedans) : elle sort de la
    -- cloche et se pose sur la poutre sud, à côté
    donner_etoile(2, { c[1], c[2] + 200, c[3] + 150 }, { c[1], c[2] + 160, c[3] + 480 })
end

-- 4. Le marchand : 150 pièces pour son trésor. Le bourg en compte environ 170 (155 jaunes, 8 rouges,
-- quelques ennemis) : il faut presque tout ramasser, dans toutes les zones (les pièces sont gardées
-- d'une zone à l'autre). L'étoile des 100 pièces vient d'abord : le marchand prend les pièces.
local PRIX = 150

-- 5. La course sur les toits
local DUREE_TOITS = 75 * 30
local immobile = 0
local function toits_update(m)
    local d = D.depart_toits
    local C = quete.toits
    if C == nil then
        if recompenses[4] ~= nil then return end
        local surDalle = pres(m, d, 150, 60)
        if surDalle and (m.action == ACT_IDLE or m.action == ACT_PANTING) then immobile = immobile + 1 else immobile = 0 end
        if immobile == 45 then
            quete.toits = { fin = get_global_timer() + DUREE_TOITS }
            son(m, SOUND_GENERAL_RACE_GUN_SHOT)
            djui_popup_create("Partez ! Le toit plat de la tour,\nau nord-ouest, en moins de 1 min 15 !", 3)
        end
        return
    end
    local reste = C.fin - get_global_timer()
    local a = D.arrivee_toits
    if m.pos.y >= a[2] - 20 and math.abs(m.pos.x - a[1]) < a[4] and math.abs(m.pos.z - a[3]) < a[5] then
        quete.toits = nil
        son(m, SOUND_GENERAL_RACE_GUN_SHOT)
        djui_popup_create(string.format("Gagné ! Il restait %d secondes.", math.floor(reste / 30)), 3)
        donner_etoile(4, { a[1], a[2] + 400, a[3] }, { a[1], a[2] + 250, a[3] })
    elseif reste <= 0 then
        quete.toits = nil
        son(m, SOUND_MENU_CAMERA_BUZZ)
        djui_popup_create("Trop tard ! Reviens au fanion pour réessayer.", 3)
    end
end

-- 6. Le bébé pingouin : le jeu s'en charge (la maman au bout du ponton du sud) ; on règle
-- seulement l'endroit où son étoile apparaît, le temps de la visite.
local POS_PINGOUIN = gLevelValues.starPositions.TuxieMotherStarPos
local posPingouinJeu = { POS_PINGOUIN.x, POS_PINGOUIN.y, POS_PINGOUIN.z }

-- 7. La vanne des égouts (zone 4) : une attaque au sol sur le disque vide l'eau
local function vanne_update(m)
    local v = D.vanne
    if not vanneOuverte and m.action == ACT_GROUND_POUND_LAND and pres(m, v, v[4] + 20, 40) then
        vanneOuverte = true
        son(m, SOUND_GENERAL_SWITCH_DOOR_OPEN)
        son(m, SOUND_ENV_WATER_DRAIN)
        set_camera_shake_from_point(SHAKE_POS_MEDIUM, v[1], v[2], v[3])
        djui_popup_create("La vanne s'ouvre ! L'eau des égouts baisse...", 3)
    end
    -- l'eau descend doucement jusqu'en bas (ou reste haute)
    local cibles = vanneOuverte and { EAUX.basse_canal, EAUX.basse_citerne } or { EAUX.haute, EAUX.haute }
    for i = 1, 2 do
        local h = niveauxEau[i]
        if h > cibles[i] then h = math.max(cibles[i], h - 6) elseif h < cibles[i] then h = math.min(cibles[i], h + 6) end
        if h ~= niveauxEau[i] or get_global_timer() % 30 == 0 then
            niveauxEau[i] = h
            set_water_level(i - 1, h, false)
        end
    end
    -- tant que la citerne est pleine, un courant repousse Mario vers le haut (le trésor est au fond)
    local c = EAUX.citerne
    if not vanneOuverte and m.pos.x > c[1] and m.pos.x < c[2] and m.pos.z > c[3] and m.pos.z < c[4] and m.pos.y < EAUX.haute - 600 then
        m.pos.y = m.pos.y + 30
        if m.vel.y < 10 then m.vel.y = 10 end
        if not quete.courant then
            quete.courant = true
            djui_popup_create("Un courant violent te repousse !\nIl faudrait vider la citerne...", 3)
        end
    end
end

-- L'étoile des 100 pièces
local function cent_pieces(m)
    if not quete.cent and m.numCoins >= 100 then
        quete.cent = true
        bhv_spawn_star_no_level_exit(m.marioObj, 11, true)
    end
end

---------------------------------------------------------------------------
-- Les dialogues des habitants (remplacés le temps de la visite)
-- (jamais DIALOG_076, 082 ni 083 : un Toad qui dit ces bulles-là donne une étoile du château ; ni les
-- bulles que le jeu traite à part : 005, 009-014, 017, 055, 114-118, 128, 150-156, 162-164, 168)
---------------------------------------------------------------------------
local DIALOGUES = {
    { DIALOG_140, "Je suis Lettrin, le\nfacteur. J'ai 3 lettres\nen retard ! Pour le\npecheur du ponton nord,\nle garde de la porte du\nnord et le ramoneur, sur\nles toits des terrasses.\nTu les livres en moins\nde 2 minutes ? Vite !" },
    { DIALOG_141, "Bienvenue chez Troc-\nChampignon ! Pour 150\npieces, je te vends un\ntresor qui brille...\nReviens avec 150 pieces\nen poche ! Fouille bien\ntout le bourg..." },
    { DIALOG_142, "Tu sais quoi ? On dit\nque le bassin de la\nfontaine cache un puits\nsecret... Et le meunier\na perdu un tresor au\ngrenier : sa roue monte\njusqu'a la lucarne !" },
    { DIALOG_143, "Course sur les toits !\nReste immobile sur la\ndalle au fanion : le\nchrono part. Rejoins le\ntoit plat de la tour, au\nnord-ouest, en moins de\n1 min 15 !" },
    { DIALOG_144, "Je suis Pipo ! Mes 5\ncopains se sont caches\ndans le bourg. Tu les\nretrouves tous ? Il y en\na un sur l'ilot du lac,\net un tout la-haut..." },
    { DIALOG_145, "Bienvenue a Bourg-\nChampignon ! La porte du\nsud ramene a la Grand-\nRoute. La mairie est au\nnord de la place, le\nclocher au nord-est." },
    { DIALOG_146, "La porte du nord est\nouverte ! Elle mene a la\nVallee du Miroir. Le lac\ny est si calme qu'on y\nvoit un clocher a\nl'envers... On dit meme\nqu'on peut y entrer !" },
    { DIALOG_147, "Ca ne mord pas... Un\npetit pingouin s'est\nperdu, tout en haut des\nterrasses. Sa maman\nl'attend au bout du\nponton du sud." },
    { DIALOG_148, "Il fait bon sur les\ntoits ! D'ici on voit le\nmoulin a eau : ses aubes\nmontent jusqu'a la\nlucarne du grenier..." },
    { DIALOG_149, "Bienvenue a la mairie !\nTrois tableaux viennent\nd'arriver : l'un ramene\nau chateau de Peach,\nl'autre mene a la Fete\nForaine, et le dernier...\non s'y perd ! Saute\ndedans pour y entrer." },
    { DIALOG_157, "Les egouts sont inondes !\nLa vanne, dans la salle\na l'est, vide l'eau :\nune attaque au sol sur\nle disque. On dit que la\nciterne cache un tresor." },
    { DIALOG_057, "Mon bebe ! Mon petit\npingouin s'est perdu\ntout la-haut, sur les\nterrasses du bourg...\nTu veux bien me le\nramener, ici, au ponton ?" },
    { DIALOG_058, "Mon bebe ! Tu l'as\nretrouve ! Merci, merci\nmille fois ! Tiens, c'est\npour toi." },
    { DIALOG_059, "Ce n'est pas mon bebe...\nLe mien est tout la-haut,\nsur les terrasses." },
}

local dialoguesVillage = false
local BULLE_ETOILE = gBehaviorValues.ShowStarDialog
local BULLE_PALIERS = gBehaviorValues.ShowStarMilestones
local function dialogues_village(dedans)
    if dedans and not dialoguesVillage then
        dialoguesVillage = true
        gBehaviorValues.ShowStarDialog = 0
        gBehaviorValues.ShowStarMilestones = 0
        for _, d in ipairs(DIALOGUES) do
            smlua_text_utils_dialog_replace(d[1], 1, 6, 95, 200, d[2])
        end
        local p = D.maman_pingouin
        vec3f_set(POS_PINGOUIN, p[1] - 500, p[2] + 60, p[3])
    elseif not dedans and dialoguesVillage then
        dialoguesVillage = false
        gBehaviorValues.ShowStarDialog = BULLE_ETOILE
        gBehaviorValues.ShowStarMilestones = BULLE_PALIERS
        for _, d in ipairs(DIALOGUES) do
            smlua_text_utils_dialog_restore(d[1])
        end
        vec3f_set(POS_PINGOUIN, posPingouinJeu[1], posPingouinJeu[2], posPingouinJeu[3])
    end
end

-- Ce qui se passe quand un habitant parle (le facteur lance sa tournée, Pipo le cache-cache,
-- le marchand vend son trésor). Aussi appelé par les tests.
function village_dialogue(id)
    if not dans_village() then return nil end
    local m = gMarioStates[0]
    if id == DIALOG_140 then
        facteur_commencer(m)
    elseif id == DIALOG_144 then
        cache_commencer(m)
    elseif id == DIALOG_141 then
        if recompenses[3] ~= nil or etoile_village_trouvee(3) then
            return "Merci pour ton achat !\nReviens quand tu veux,\nla boutique est toujours\nouverte."
        elseif m.numCoins >= PRIX then
            m.numCoins = m.numCoins - PRIX
            hud_set_value(HUD_DISPLAY_COINS, m.numCoins)
            son(m, SOUND_GENERAL_COIN_SPURT)
            local b = D.marchand
            donner_etoile(3, { b[1], b[2] + 300, b[3] }, { b[1] - 350, b[2] + 250, b[3] - 300 })
            return "150 pieces ? Marche\nconclu ! Voici le tresor\nde la boutique. Merci,\nMario, et a bientot !"
        end
    end
    return nil
end
hook_event(HOOK_ON_DIALOG, function(id)
    local texte = village_dialogue(id)
    if texte ~= nil then return true, texte end
end)

---------------------------------------------------------------------------
-- Panneaux, passages, objets
---------------------------------------------------------------------------
local PANNEAUX = {
    { D.panneau_place, "LA GRAND-PLACE\nAu nord : la mairie. À l'est : la boutique.\nAu sud : la porte de la Grand-Route." },
    { D.panneau_clocher, "LE CLOCHER\nMontez par les engrenages... si vous l'osez." },
    { D.panneau_egouts, "LES ÉGOUTS\nAccès réservé au gardien. Attention, inondé !" },
}
local panneauLu = nil
local function panneaux(m)
    for i, p in ipairs(PANNEAUX) do
        local d = (m.pos.x - p[1][1]) ^ 2 + (m.pos.z - p[1][2]) ^ 2
        if d < 300 * 300 then
            if panneauLu ~= i then
                djui_popup_create(p[2], 3)
                panneauLu = i
            end
            return
        elseif panneauLu == i and d > 700 * 700 then
            panneauLu = nil
        end
    end
end

local passage = 0
local function passages(m, zone)
    if passage > 0 then passage = passage - 1 return end
    if zone == 1 then
        -- la porte du sud : retour sur la Grand-Route, devant la grande porte du col
        local p = D.porte_sud
        if m.pos.z > p[3] + 100 and math.abs(m.pos.x) < 450 and m.pos.y < 600 then
            passage = 60
            warp_to_warpnode(LEVEL_ROUTE, 1, 0, 0x0C)
        end
    end
end

local function poser_objets(zone)
    if zone == 1 and D.porte_mairie ~= nil and poser_plaque ~= nil then
        local pm = D.porte_mairie
        poser_plaque(ETOILES_MAIRIE or 30, pm[1], pm[2] + 335, pm[3] + 58, 0)
    end
    if zone == 1 and obj_get_first_with_behavior_id(id_bhvRoue) == nil then
        spawn_non_sync_object(id_bhvRoue, E_MODEL_ROUE, ROUE.moyeu[1], ROUE.moyeu[2], ROUE.moyeu[3], nil)
        for k = 0, ROUE.n - 1 do
            local x, y, z = position_aube(k, get_global_timer())
            spawn_non_sync_object(id_bhvAube, E_MODEL_AUBE, x, y, z, function(o)
                o.oBehParams2ndByte = k
                o.oBehParams = k << 16
            end)
        end
        -- les copains de Pipo déjà en jeu (on revient d'une autre zone)
        if quete.caches ~= nil and recompenses[1] == nil then
            local reste = quete.caches
            quete.caches = nil
            cache_commencer(gMarioStates[0])
            quete.caches = reste
            local o = obj_get_first_with_behavior_id(id_bhvToadCache)
            while o ~= nil do
                if reste[o.oBehParams2ndByte] then obj_mark_for_deletion(o) end
                o = obj_get_next_with_same_behavior_id(o)
            end
        end
    elseif zone == 2 and obj_get_first_with_behavior_id(id_bhvEngrenage) == nil then
        for _, e in ipairs(D.engrenages) do
            spawn_non_sync_object(id_bhvEngrenage, E_MODEL_ENGRENAGE, e[1], e[2], e[3], function(o)
                o.oHomeY = e[4]
            end)
        end
        for _, e in ipairs(D.engrenages_murs) do
            spawn_non_sync_object(id_bhvEngrenageDeco, E_MODEL_ENGRENAGE_DECO, e[1], e[2], e[3], nil)
        end
    elseif zone == 4 and obj_get_first_with_behavior_id(id_bhvEauEgouts) == nil then
        local ca, ci = EAUX.canal, EAUX.citerne
        spawn_non_sync_object(id_bhvEauEgouts, E_MODEL_EAU_CANAL, 0, niveauxEau[1], 0, function(o) o.oBehParams2ndByte = 1 end)
        spawn_non_sync_object(id_bhvEauEgouts, E_MODEL_EAU_CITERNE, 0, niveauxEau[2], 0, function(o) o.oBehParams2ndByte = 2 end)
        set_water_level(0, niveauxEau[1], false)
        set_water_level(1, niveauxEau[2], false)
    end
end

local function annoncer(zone)
    if zone == 1 then
        djui_popup_create(string.format("Bourg-Champignon\n%d / %d étoiles", etoiles_village(), NB_ETOILES_VILLAGE), 3)
    elseif zone == 2 then
        djui_popup_create("Le clocher", 2)
    elseif zone == 3 then
        djui_popup_create("La mairie de Bourg-Champignon", 2)
    elseif zone == 4 then
        djui_popup_create("Les égouts", 2)
    elseif zone == 5 then
        djui_popup_create("Le théâtre de Bourg-Champignon", 2)
    end
end

hook_event(HOOK_ON_HUD_RENDER, function()
    if not dans_village() then return end
    local fin = nil
    if quete.facteur ~= nil then fin = quete.facteur.fin elseif quete.toits ~= nil then fin = quete.toits.fin end
    if fin == nil then return end
    local reste = math.max(0, fin - get_global_timer())
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_font(FONT_HUD)
    djui_hud_set_color(255, 255, 255, 255)
    local texte = chrono(reste)
    djui_hud_print_text(texte, djui_hud_get_screen_width() / 2 - djui_hud_measure_text(texte) / 2, 210, 1)
    if quete.facteur ~= nil then
        local t = string.format("%d/3", quete.facteur.n)
        djui_hud_print_text(t, djui_hud_get_screen_width() / 2 - djui_hud_measure_text(t) / 2, 190, 1)
    end
end)

---------------------------------------------------------------------------
-- Boucle
---------------------------------------------------------------------------
local lieu = { 0, 0 }

hook_event(HOOK_ON_WARP, function()
    local m = gMarioStates[0]
    if dans_village() and m.health < 0x100 then m.health = 0x880 end
end)

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or plongeon_en_cours() then return end
    local np = gNetworkPlayers[0]
    local niv, zone = np.currLevelNum, np.currAreaIndex
    local village = niv == LEVEL_VILLAGE
    if niv ~= lieu[1] or zone ~= lieu[2] then
        if niv ~= lieu[1] and village then
            -- nouvelle visite : les quêtes, l'eau et les pièces repartent de zéro
            quete, recompenses, vanneOuverte, immobile = {}, {}, false, 0
            niveauxEau = { EAUX.haute, EAUX.haute }
        end
        lieu = { niv, zone }
        if village then
            annoncer(zone)
            if m.health < 0x100 then m.health = 0x880 end
        end
    end
    dialogues_village(village)
    if not village then return end
    poser_objets(zone)
    passages(m, zone)
    regler_etoiles()
    cent_pieces(m)
    facteur_update(m)
    if zone == 1 then
        panneaux(m)
        toits_update(m)
    elseif zone == 2 then
        cloche_update(m)
    elseif zone == 4 then
        vanne_update(m)
    end
end)
