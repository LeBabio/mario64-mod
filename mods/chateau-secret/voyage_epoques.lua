-- Les Trois Époques (niveau 64, outils/aventure_epoques.py ; plan : docs/trois_epoques_conception.md)
-- Le 4e tableau de la mairie de Bourg-Champignon. Un vrai niveau (types_niveaux.lua) à trois zones aux
-- mêmes coordonnées : 1 = le Chantier, 2 = l'Âge d'or (50 ans plus tard), 3 = les Ruines (150 ans plus
-- tard). Le tableau mène à l'Âge d'or. Une attaque au sol sur un sablier fait avancer le temps d'une
-- époque (1 -> 2 -> 3 -> 1), au même endroit (changer_zone : les pièces sont gardées). Certains
-- sabliers n'existent qu'à une époque.
-- Ce qui est fait reste fait pour toujours (carnet « epoques ») : la graine d'or prise, plantée, la
-- rigole ouverte (l'arbre de 150 ans), la capsule scellée puis retrouvée, la clé trouvée puis rendue.
-- Les pièces rouges sont celles du jeu (bhvRedCoin, l'étoile cachée au-dessus du cadran) : le moteur
-- les compte par zone ; ici, le compte continue d'une époque à l'autre (rouges_update).
--
-- Le tableau de la mairie est voilé : il se découvre au fil des étoiles du mod, et ne s'ouvre qu'avec
-- toutes les autres étoiles du mod (menu_aventure.lua : etoiles_du_mod).
--
-- Ce fichier est lu après voute_celeste.lua (ordre alphabétique) : numéro 64.

LEVEL_EPOQUES = level_register("level_epoques_entry", COURS_TABLEAUX, "LES TROIS EPOQUES", "epoques", 28000,
                               0x28, 0x28, 0x28)
if LEVEL_EPOQUES ~= 64 then
    log_to_console(string.format("Chateau Secret : Trois Epoques au niveau %d (attendu 64)", LEVEL_EPOQUES))
end

local D = EPOQUES_DONNEES
local CHANTIER, OR, RUINES = 1, 2, 3
local NOEUD_SABLIER = 0x20
local NOMS_EPOQUES = { "Le Chantier", "L'Âge d'or (50 ans plus tard)", "Les Ruines (150 ans plus tard)" }

-- Les étoiles, dans le carnet du mod (bits 16 à 22 ; les bits 6 à 12 sont à éviter)
TABLEAUX_CARNET[LEVEL_EPOQUES] = { nom = "Les Trois Époques", nb = 7, etoiles = {
    [0] = { nil, 16, "Le sommet de la tour" },
    [1] = { nil, 17, "L'arbre de cent cinquante ans" },
    [2] = { nil, 18, "La clé du puits" },               -- (avant : la grotte engloutie, effacée une fois)
    [3] = { nil, 19, "La capsule de l'apprenti" },
    [4] = { nil, 20, "La traversée du gouffre" },
    [5] = { nil, 21, "Les 8 pièces rouges du temps" },
    [6] = { nil, 22, "100 pièces dans le temps" },
} }
local ETOILES = TABLEAUX_CARNET[LEVEL_EPOQUES].etoiles
local CENT = 6
ETOILE_CENT[LEVEL_EPOQUES] = CENT

-- Ce qui reste fait pour toujours (carnet « epoques », effacé avec le fichier de sauvegarde)
table.insert(CLES_CARNET, "epoques")
local GRAINE, PLANTEE, CAPSULE, RIGOLE, CLE, CLE_RENDUE, CAPSULE_OUVERTE = 0, 1, 2, 3, 4, 5, 6
local function fait(b) return carnet_lire("epoques") & (1 << b) ~= 0 end
local function faire(b) carnet_cocher("epoques", b) end

-- Une fois par fichier : l'étoile de la grotte engloutie (Deux Époques, bit 18) est effacée, sa place
-- sert à la clé du puits.
local migres = {}
local function migrer()
    local num = get_current_save_file_num()
    if migres[num] then return end
    migres[num] = true
    local cle = "epoques_v3_" .. num
    if mod_storage_load(cle) ~= "1" then
        mod_storage_save(cle, "1")
        carnet_effacer("carnet", 18)
    end
end

local function lieu()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

local function dist2(m, x, z)
    return (m.pos.x - x) ^ 2 + (m.pos.z - z) ^ 2
end

local function supprimer(bhv, filtre)
    local o = obj_get_first_with_behavior_id(bhv)
    while o ~= nil do
        if filtre == nil or filtre(o) then obj_mark_for_deletion(o) end
        o = obj_get_next_with_same_behavior_id(o)
    end
end

---------------------------------------------------------------------------
-- Les objets
---------------------------------------------------------------------------
local function modele(nom) return smlua_model_util_get_id(nom .. "_geo") end
local E_MODEL_SABLIER = modele("sablier")
local E_MODEL_ARBRE = modele("arbre_cent_ans")
local E_MODEL_JEUNE_ARBRE = modele("jeune_arbre")
local E_MODEL_SOUCHE = modele("souche")
local E_MODEL_POUSSE = modele("pousse")
local E_MODEL_GRAINE = modele("graine_or")
local E_MODEL_DALLE = modele("dalle_capsule")
local E_MODEL_FLEUR = modele("fleur_dalle")
local E_MODEL_ROUE = modele("vanne_roue")
local E_MODEL_RIGOLE = modele("rigole_eau")
local E_MODEL_COUVERCLE = modele("couvercle_tresor")
local E_MODEL_VOILE = modele("voile_tableau")

local function init_decor(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end

-- le sablier : il tourne doucement au-dessus de son socle ; quand on s'en sert, il se retourne
local id_bhvSablier = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    o.oFaceAngleYaw = o.oFaceAngleYaw + 0x180
    if o.oAction == 1 then
        o.oFaceAngleRoll = math.floor(0x8000 * math.min(1, o.oTimer / 15)) & 0xFFFF
        if o.oTimer >= 15 then o.oAction = 0 end
    end
    o.oPosY = o.oHomeY + 25 * math.sin(get_global_timer() * 0.06)
end)

-- les décors qui portent Mario (l'arbre, le jeune arbre, la souche, la dalle)
local plateformes = {}
local function bhv_plateforme(nom, distance, boucle)
    local col = smlua_collision_util_get(nom .. "_collision")
    local id = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
        init_decor(o)
        o.collisionData = col
        o.oCollisionDistance = distance
    end, function(o)
        if boucle ~= nil then boucle(o) end
        load_object_collision_model()
    end)
    plateformes[nom] = id
    return id
end
local id_bhvArbre = bhv_plateforme("arbre_cent_ans", 5000)
local id_bhvJeuneArbre = bhv_plateforme("jeune_arbre", 1500)
local id_bhvSouche = bhv_plateforme("souche", 1000)
-- la dalle de la capsule : au Chantier, elle glisse sur le trou quand on lui donne une attaque au sol
local id_bhvDalle = bhv_plateforme("dalle_capsule", 800, function(o)
    if o.oAction == 1 then
        local t = math.min(1, o.oTimer / 25)
        local x = o.oHomeX + (D.capsule.x - o.oHomeX) * t
        local y = o.oHomeY + (30 - o.oHomeY) * t
        o.oVelX, o.oVelY = x - o.oPosX, y - o.oPosY
        o.oPosX, o.oPosY = x, y
        if t >= 1 then o.oAction = 2 end
    end
end)

-- les décors sans collision : oBehParams2ndByte 1 = la graine d'or (elle tourne et flotte),
-- 2 = la clé rouillée (elle tourne), 3 = la roue de la vanne (elle tourne quand l'eau coule),
-- 4 = le couvercle du coffre (il s'ouvre)
local id_bhvDecorEp = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    local genre = o.oBehParams2ndByte
    if genre == 1 then
        o.oFaceAngleYaw = o.oFaceAngleYaw + 0x300
        o.oPosY = o.oHomeY + 15 * math.sin(get_global_timer() * 0.1)
    elseif genre == 2 then
        o.oFaceAngleYaw = o.oFaceAngleYaw + 0x200
        o.oPosY = o.oHomeY + 20 * math.sin(get_global_timer() * 0.08)
    elseif genre == 3 then
        if o.oAction == 1 then o.oFaceAngleYaw = o.oFaceAngleYaw + 0x280 end
    elseif genre == 4 then
        local cible = o.oAction == 1 and 0x5000 or 0
        o.oFaceAnglePitch = o.oFaceAnglePitch + math.max(-0x600, math.min(0x600, cible - o.oFaceAnglePitch))
    end
end)
local id_bhvVoile = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, nil)

local function decor(modele_id, genre, x, y, z, reglage)
    return spawn_non_sync_object(id_bhvDecorEp, modele_id, x, y, z, function(o)
        o.oBehParams2ndByte = genre
        o.oHomeY = y
        if reglage ~= nil then reglage(o) end
    end)
end
local function decors(genre, f)
    local o = obj_get_first_with_behavior_id(id_bhvDecorEp)
    while o ~= nil do
        if o.oBehParams2ndByte == genre then f(o) end
        o = obj_get_next_with_same_behavior_id(o)
    end
end

local function poser_etoile(idx)
    local e = D.etoiles[idx]
    spawn_non_sync_object(id_bhvStar, E_MODEL_STAR, e[1], e[2], e[3], function(o) o.oBehParams = idx << 24 end)
end

-- Les donneurs d'étoiles (invisibles) : ils font apparaître une étoile qui s'envole jusqu'à sa place
local recompenses, donnees, prises = {}, {}, {}
local id_bhvDonneurEp = hook_behavior(nil, OBJ_LIST_DEFAULT, true, function(o)
    o.oFlags = OBJ_FLAG_ACTIVE_FROM_AFAR
end, function(o)
    local idx = (o.oBehParams >> 24) & 0xFF
    if recompenses[idx] == true then
        recompenses[idx] = "donnee"
        if idx == CENT then
            spawn_no_exit_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        else
            spawn_default_star(o.oHomeX, o.oHomeY, o.oHomeZ)
        end
        obj_mark_for_deletion(o)
    end
end)
local function donner(idx, depuis, vers)
    if recompenses[idx] ~= nil then return end
    recompenses[idx] = true
    local _, zone = lieu()
    donnees[idx] = { zone = zone, vers = vers }
    spawn_non_sync_object(id_bhvDonneurEp, E_MODEL_NONE, depuis[1], depuis[2], depuis[3], function(o)
        o.oBehParams = idx << 24
        o.oHomeX, o.oHomeY, o.oHomeZ = vers[1], vers[2], vers[3]
    end)
end

---------------------------------------------------------------------------
-- Les dialogues (remplacés le temps de la visite ; jamais les bulles interdites, voir village.lua)
---------------------------------------------------------------------------
local function textes()
    local t = {
        -- Le Chantier
        [DIALOG_107] = "Je suis le Gardien du\ntemps. Ici, on construit\nle val. Une attaque au\nsol sur un sablier, et\nle temps avance : 50\nans, puis 150 ans... et\nle sablier se retourne :\nretour au chantier !",
        [DIALOG_110] = "La tour sera la plus\nhaute du val ! Pour\nl'instant, il n'y a que\nles echafaudages, et il\nmanque des planches :\nsaute ! Tout en haut, on\na pose un sablier.",
        -- L'Âge d'or
        [DIALOG_111] = "Cinquante ans ont passe :\nc'est l'age d'or du val !\nCertains sabliers\nn'existent qu'a une\nepoque : sur les bornes\ndu gouffre, en haut de\nla tour... Regarde bien\nou ils te menent.",
        -- Les Ruines
        [DIALOG_120] = "Cent cinquante ans...\nTout est en ruine, et\nl'eau est partie. Mais\nce que tu as fait jadis\nest reste fait. Les\npieces rouges ? Il y en\na 3 au chantier, 3 a\nl'age d'or, 2 ici.",
        [DIALOG_121] = "Mon arriere-grand-pere\netait macon. Il disait\navoir cache un tresor\nsous la place... Et le\nvieux puits s'est\neffondre : on peut y\ndescendre, maintenant.",
    }
    -- l'apprenti (Chantier), devenu maître maçon (Âge d'or)
    if fait(CAPSULE) then
        t[DIALOG_108] = "Merci ! Ma capsule est\nbien cachee. Un jour,\nquelqu'un la trouvera\npeut-etre..."
        t[DIALOG_113] = "Te souviens-tu de moi ?\nJ'etais l'apprenti ! Ma\ncapsule dort sous la\nplace. Depuis le cadran,\nregarde vers la tour :\nc'est la dalle a gauche,\na mi-chemin du bord. Et\nune fleur y poussera..."
    else
        t[DIALOG_108] = "Je suis l'apprenti\nmacon. J'ai mis mon\ntresor dans ce trou.\nTu veux bien refermer la\ndalle ? Une attaque au\nsol dessus ! Rendez-vous\ndans cent cinquante ans."
        t[DIALOG_113] = "J'etais apprenti, ici,\nil y a cinquante ans.\nJ'avais un tresor a\ncacher sous la place...\nmais personne n'a\nreferme la dalle, et il\na disparu."
    end
    -- le trésorier (Âge d'or) et sa clé
    if fait(CLE_RENDUE) then
        t[DIALOG_112] = "Merci ! Sans toi, mon\ncoffre serait reste\nferme pour toujours.\nGarde bien l'etoile !"
    elseif fait(CLE) then
        t[DIALOG_112] = "Cette cle rouillee... la\ncle de mon coffre !\nApproche-toi du coffre,\nvite !"
    else
        t[DIALOG_112] = "Malheur ! La cle de mon\ncoffre est tombee dans\nle puits, a travers la\ngrille. Personne ne peut\ndescendre la-dedans...\nIl faudrait attendre que\nle puits s'effondre !"
    end
    -- le jardinier (Chantier), son fils (Âge d'or), son arrière-petit-fils (Ruines)
    if fait(PLANTEE) then
        t[DIALOG_109] = "Elle a pris ! Mon fils\nposera une vanne sur la\nrigole, pour l'arroser.\nPourvu qu'il pense a\nl'ouvrir..."
    elseif fait(GRAINE) then
        t[DIALOG_109] = "Une graine d'or ?! Vite,\nplante-la : une attaque\nau sol sur ma parcelle !\nJ'ai deja creuse la\nrigole pour l'arroser."
    else
        t[DIALOG_109] = "Ma parcelle est prete,\nmais il me faudrait une\ngraine extraordinaire...\nOn raconte qu'une graine\nd'or dort au fond de la\ngrotte du lac. Mais la\ngrotte est noyee..."
    end
    if fait(PLANTEE) and fait(RIGOLE) then
        t[DIALOG_119] = "L'eau coule ! L'arbre de\nmon pere va pousser,\npousser... Dans cent\nans, on verra !"
        t[DIALOG_122] = "Cet arbre, c'est mon\naieul qui l'a plante, il\ny a cent cinquante ans !\nOn dit qu'une etoile\nbrille tout en haut."
    elseif fait(PLANTEE) then
        t[DIALOG_119] = "L'arbre de mon pere a\nsoif ! La rigole est a\nsec. Ouvre la vanne, au\nbord de la riviere : une\nattaque au sol dessus !"
        t[DIALOG_122] = "Une souche... L'arbre\nde mon aieul n'a jamais\neu assez d'eau. Si\nquelqu'un avait ouvert\nla vanne, jadis..."
    else
        t[DIALOG_119] = "Mon pere revait d'un\narbre geant. Il n'a\njamais trouve la graine\nqu'il lui fallait..."
        t[DIALOG_122] = "Ma famille jardinait\nici. Mon aieul revait\nd'un arbre geant... mais\nil n'a jamais trouve la\ngraine qu'il lui fallait."
    end
    return t
end
local actifs, derniers = false, {}
local BULLE_ETOILE, BULLE_PALIERS = nil, nil
local function dialogues(oui)
    if oui then
        if not actifs then
            actifs = true
            BULLE_ETOILE = gBehaviorValues.ShowStarDialog
            BULLE_PALIERS = gBehaviorValues.ShowStarMilestones
            gBehaviorValues.ShowStarDialog = 0
            gBehaviorValues.ShowStarMilestones = 0
        end
        for id, txt in pairs(textes()) do
            if derniers[id] ~= txt then
                smlua_text_utils_dialog_replace(id, 1, 6, 95, 200, txt)
                derniers[id] = txt
            end
        end
    elseif actifs then
        actifs = false
        for id in pairs(derniers) do smlua_text_utils_dialog_restore(id) end
        derniers = {}
        gBehaviorValues.ShowStarDialog = BULLE_ETOILE
        gBehaviorValues.ShowStarMilestones = BULLE_PALIERS
    end
end

---------------------------------------------------------------------------
-- Dans le niveau
---------------------------------------------------------------------------
local jeu = {}

local function sablier_ici(s, zone) return s[4] == 0 or s[4] == zone end

-- poser les objets de la zone (après chaque passage, les objets de l'autre zone ont disparu)
local function poser(zone)
    if jeu.poses == zone then return end
    jeu.poses = zone
    for k, s in ipairs(D.sabliers) do
        if sablier_ici(s, zone) then
            spawn_non_sync_object(id_bhvSablier, E_MODEL_SABLIER, s[1], s[2] + 450, s[3], function(o)
                o.oHomeY = s[2] + 450
                o.oBehParams2ndByte = k
            end)
        end
    end
    local p, c = D.parcelle, D.capsule
    if zone == CHANTIER then
        if fait(PLANTEE) then
            spawn_non_sync_object(id_bhvDecorEp, E_MODEL_POUSSE, p.x, 0, p.z, nil)
        end
        local x, y = c.dalle_x, 40
        if fait(CAPSULE) then x, y = c.x, 30 end
        spawn_non_sync_object(id_bhvDalle, E_MODEL_DALLE, x, y, c.z, function(o)
            o.oHomeX, o.oHomeY = x, y
            o.oAction = fait(CAPSULE) and 2 or 0
        end)
    elseif zone == OR then
        if fait(PLANTEE) then
            spawn_non_sync_object(id_bhvJeuneArbre, E_MODEL_JEUNE_ARBRE, p.x, 0, p.z, function(o)
                if not fait(RIGOLE) then o.oFaceAngleRoll = 0x900 end     -- (il a soif : il penche)
            end)
        end
        local v = D.vanne
        decor(E_MODEL_ROUE, 3, v.x, v.y + 260, v.z, function(o) o.oAction = fait(RIGOLE) and 1 or 0 end)
        if fait(RIGOLE) then
            spawn_non_sync_object(id_bhvDecorEp, E_MODEL_RIGOLE, D.rigole.x, 6, D.rigole.z0, nil)
        end
        local k = D.coffre
        decor(E_MODEL_COUVERCLE, 4, k[1], k[2], k[3] + 124, function(o)
            o.oAction = fait(CLE_RENDUE) and 1 or 0
            if fait(CLE_RENDUE) then o.oFaceAnglePitch = 0x5000 end
        end)
        if fait(CLE_RENDUE) then poser_etoile(2) end
    else
        if not fait(GRAINE) then
            local g = D.graine
            decor(E_MODEL_GRAINE, 1, g[1], g[2] + 40, g[3])
        end
        if fait(PLANTEE) and fait(RIGOLE) then
            spawn_non_sync_object(id_bhvArbre, E_MODEL_ARBRE, p.x, 0, p.z, nil)
            poser_etoile(1)
        elseif fait(PLANTEE) then
            spawn_non_sync_object(id_bhvSouche, E_MODEL_SOUCHE, p.x, 0, p.z, nil)
        end
        if not fait(CLE) then
            local k = D.cle
            decor(E_MODEL_BOWSER_KEY, 2, k[1], k[2] + 80, k[3], function(o) obj_scale(o, 0.7) end)
        end
        if fait(CAPSULE) and not fait(CAPSULE_OUVERTE) then
            spawn_non_sync_object(id_bhvDecorEp, E_MODEL_FLEUR, c.x + 60, 0, c.z - 40, nil)
        end
        if fait(CAPSULE_OUVERTE) then poser_etoile(3) end
    end
end

-- une attaque au sol qui vient de toucher le sol, dans le carré (cx, cz, demi), à la hauteur y
local function pile(m, cx, cz, demi, y)
    return m.action == ACT_GROUND_POUND_LAND and jeu.action ~= ACT_GROUND_POUND_LAND
        and math.abs(m.pos.x - cx) <= demi and math.abs(m.pos.z - cz) <= demi and math.abs(m.pos.y - y) < 70
end

-- Les sabliers : le temps avance d'une époque, Mario arrive au même sablier
local function sabliers_update(m, zone)
    for k, s in ipairs(D.sabliers) do
        if sablier_ici(s, zone) and m.action == ACT_GROUND_POUND_LAND and jeu.action ~= ACT_GROUND_POUND_LAND
            and dist2(m, s[1], s[3]) < 230 * 230 and math.abs(m.pos.y - s[2]) < 70 then
            jeu.voyage = { t = 0, k = k, vers = zone % 3 + 1, yaw = m.faceAngle.y }
            son(m, SOUND_MENU_MARIO_CASTLE_WARP)
            son(m, SOUND_GENERAL_BIG_CLOCK)
            play_transition(WARP_TRANSITION_FADE_INTO_COLOR, 16, 255, 255, 255)
            local o = obj_get_first_with_behavior_id(id_bhvSablier)
            while o ~= nil do
                if o.oBehParams2ndByte == k then
                    o.oAction = 1
                    o.oTimer = 0
                end
                o = obj_get_next_with_same_behavior_id(o)
            end
            return
        end
    end
end
local function voyage_update(m)
    local v = jeu.voyage
    if v == nil then return false end
    v.t = v.t + 1
    vec3f_set(m.vel, 0, 0, 0)
    m.forwardVel = 0
    if v.t == 16 then changer_zone(LEVEL_EPOQUES, v.vers, NOEUD_SABLIER + v.k - 1) end
    if v.t > 120 then jeu.voyage = nil end      -- (le passage n'a pas eu lieu)
    return true
end

-- L'arbre : la graine d'or (Ruines, au fond de la grotte), la parcelle (Chantier), la vanne (Âge d'or)
local function arbre_update(m, zone)
    if zone == RUINES and not fait(GRAINE) then
        local g = D.graine
        if dist2(m, g[1], g[3]) < 160 * 160 and math.abs(m.pos.y - g[2]) < 250 then
            faire(GRAINE)
            son(m, SOUND_MENU_COLLECT_SECRET)
            supprimer(id_bhvDecorEp, function(o) return o.oBehParams2ndByte == 1 end)
            djui_popup_create("La graine d'or !\nElle attend ici depuis 150 ans...\nIl faudrait la planter au Chantier.", 4)
        end
    end
    local p = D.parcelle
    if zone == CHANTIER and pile(m, p.x, p.z, p.demi, 0) then
        if fait(GRAINE) and not fait(PLANTEE) then
            faire(PLANTEE)
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            spawn_non_sync_object(id_bhvDecorEp, E_MODEL_POUSSE, p.x, 0, p.z, nil)
            djui_popup_create("Tu as planté la graine d'or.\nIl lui faudra de l'eau...", 4)
        elseif not fait(GRAINE) and not jeu.terre_vue then
            jeu.terre_vue = true
            djui_popup_create("La terre est bien meuble...\nIl manque une graine.", 3)
        end
    end
    local v = D.vanne
    if zone == OR and not fait(RIGOLE) and pile(m, v.x, v.z, v.demi, v.y) then
        faire(RIGOLE)
        son(m, SOUND_GENERAL_WATER_LEVEL_TRIG)
        son(m, SOUND_GENERAL2_RIGHT_ANSWER)
        decors(3, function(o) o.oAction = 1 end)
        spawn_non_sync_object(id_bhvDecorEp, E_MODEL_RIGOLE, D.rigole.x, 6, D.rigole.z0, nil)
        local o = obj_get_first_with_behavior_id(id_bhvJeuneArbre)
        if o ~= nil then o.oFaceAngleRoll = 0 end
        djui_popup_create(fait(PLANTEE) and "La vanne s'ouvre : l'eau coule\njusqu'au jeune arbre !"
                          or "La vanne s'ouvre : l'eau coule\njusqu'à la parcelle... vide.", 4)
    end
end

-- La clé du puits : la clé rouillée (Ruines, au fond du puits) ; le coffre du trésorier (Âge d'or)
local function cle_update(m, zone)
    if zone == RUINES and not fait(CLE) then
        local k = D.cle
        if dist2(m, k[1], k[3]) < 170 * 170 and math.abs(m.pos.y - k[2]) < 250 then
            faire(CLE)
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            supprimer(id_bhvDecorEp, function(o) return o.oBehParams2ndByte == 2 end)
            djui_popup_create("Une vieille clé rouillée !\nTombée dans le puits il y a\nbien longtemps...", 4)
        end
    elseif zone == OR and fait(CLE) and not fait(CLE_RENDUE) then
        local k = D.coffre
        if dist2(m, k[1], k[3]) < 380 * 380 and math.abs(m.pos.y - k[2]) < 300 then
            faire(CLE_RENDUE)
            son(m, SOUND_GENERAL_OPEN_CHEST)
            decors(4, function(o) o.oAction = 1 end)
            djui_popup_create("La clé tourne dans la serrure :\nle coffre du trésorier s'ouvre !", 4)
            donner(2, { k[1], k[2] + 50, k[3] }, D.etoiles[2])
        end
    end
end

-- La capsule : la dalle (Chantier) ; la bonne dalle des Ruines
local function capsule_update(m, zone)
    local c = D.capsule
    if zone == CHANTIER and not fait(CAPSULE) and pile(m, c.dalle_x, c.z, c.demi + 20, 40) then
        local o = obj_get_first_with_behavior_id(id_bhvDalle)
        if o ~= nil and o.oAction == 0 then
            o.oAction = 1
            o.oTimer = 0
            faire(CAPSULE)
            son(m, SOUND_GENERAL_ELEVATOR_MOVE_2)
            djui_popup_create("La dalle glisse sur le trou.\n« Merci ! Rendez-vous dans longtemps ! »", 4)
        end
    elseif zone == RUINES and not fait(CAPSULE_OUVERTE) and pile(m, c.x, c.z, c.demi + 20, 0) then
        if fait(CAPSULE) then
            faire(CAPSULE_OUVERTE)
            son(m, SOUND_GENERAL_OPEN_CHEST)
            supprimer(id_bhvDecorEp, function(o) return obj_has_model_extended(o, E_MODEL_FLEUR) ~= 0 end)
            djui_popup_create("Sous la vieille dalle : la capsule de l'apprenti !", 3)
            donner(3, { c.x, 100, c.z }, D.etoiles[3])
        elseif not jeu.dalle_vue then
            jeu.dalle_vue = true
            djui_popup_create("Une dalle comme les autres...\nRien dessous.", 3)
        end
    end
end

-- Les pièces rouges : celles du jeu. Le moteur les compte par zone (numRedCoins : le nombre de pièces
-- rouges de la zone) ; ici, on règle ce nombre pour que le compte continue d'une époque à l'autre :
-- numRedCoins = (rouges qui restent ici) + (rouges déjà prises, toutes époques). L'étoile cachée du
-- cadran (une par zone) ne sort qu'à 8.
local function rouges_update(m, zone)
    local total = 8
    for z = 1, 3 do total = total - jeu.restantes[z] end
    if jeu.tz >= 3 then
        local n, o = 0, obj_get_first_with_behavior_id(id_bhvRedCoin)
        while o ~= nil do
            n = n + 1
            o = obj_get_next_with_same_behavior_id(o)
        end
        if n < jeu.restantes[zone] then
            total = total + (jeu.restantes[zone] - n)
            jeu.restantes[zone] = n
            if total < 8 then djui_popup_create(string.format("Pièce rouge : %d / 8", total), 2) end
        end
    end
    jeu.rouges = total
    m.area.numRedCoins = is_game_paused() and 0 or jeu.restantes[zone] + total   -- (en pause : pas de compte faux)
    local o = obj_get_first_with_behavior_id(id_bhvHiddenRedCoinStar)
    if o ~= nil then
        o.oHiddenStarTriggerCounter = total
        if total < 8 and o.oAction == 1 then o.oAction = 0 end
    end
    -- (le jeu pose l'étoile d'office dans une zone sans pièce rouge : seulement si les 8 sont prises)
    if total < 8 then
        supprimer(id_bhvStar, function(s) return (s.oBehParams >> 24) & 0xFF == 5 end)
    end
end

local function cent_pieces(m)
    if not jeu.cent and m.numCoins >= 100 then
        jeu.cent = true
        donner(CENT, { m.pos.x, m.pos.y, m.pos.z }, { m.pos.x, m.pos.y + 300, m.pos.z })
    end
end

-- Tombé dans le gouffre : c'est un vrai niveau, Mario meurt et ressort à plat ventre devant le tableau
local function chute_update(m)
    if m.pos.y < D.mort and not jeu.chute then
        jeu.chute = true
        play_character_sound(m, CHAR_SOUND_WAAAOOOW)
        level_trigger_warp(m, WARP_OP_DEATH)
    end
end

hook_event(HOOK_ON_INTERACT, function(m, o, typeInteraction, valeur)
    if m.playerIndex ~= 0 or lieu() ~= LEVEL_EPOQUES then return end
    if typeInteraction == INTERACT_STAR_OR_KEY then
        prises[(o.oBehParams >> 24) & 0xFF] = true
    end
end)

local lieuPrecedent = { 0, 0 }
hook_event(HOOK_ON_WARP, function()
    jeu.poses = nil
    local m = gMarioStates[0]
    if lieu() ~= LEVEL_EPOQUES then return end
    if m.health < 0x100 then m.health = 0x880 end
    local v = jeu.voyage
    if v ~= nil then
        jeu.voyage = nil
        m.faceAngle.y = v.yaw
        play_transition(WARP_TRANSITION_FADE_FROM_COLOR, 16, 255, 255, 255)
    end
end)

local function entree(m, niv, zone, memeNiveau)
    if not memeNiveau then
        local r = D.rouges_par_zone
        jeu, recompenses, donnees, prises = { rouges = 0, restantes = { r[1], r[2], r[3] } }, {}, {}, {}
        djui_popup_create(string.format("Les Trois Époques\n%s\n%d / 7 étoiles", NOMS_EPOQUES[zone] or "",
                                        etoiles_trouvees(LEVEL_EPOQUES)), 3)
    else
        local txt = NOMS_EPOQUES[zone] or ""
        if (jeu.rouges or 0) > 0 and jeu.rouges < 8 then
            txt = txt .. string.format("\nPièces rouges : %d / 8", jeu.rouges)
        end
        djui_popup_create(txt, 2)
        -- l'étoile des 100 pièces, donnée mais pas prise, suit Mario dans la nouvelle zone
        -- (les autres sont reposées à leur place par poser)
        local d = donnees[CENT]
        if d ~= nil and not prises[CENT] and d.zone ~= zone then
            recompenses[CENT] = nil
            local vers = { m.pos.x, m.pos.y + 300, m.pos.z }
            donner(CENT, vers, vers)
        end
    end
    jeu.poses = nil
    jeu.tz = 0
    if m.health < 0x100 then m.health = 0x880 end
end

---------------------------------------------------------------------------
-- Le 4e tableau de la mairie : voilé, il se découvre au fil des étoiles du mod
---------------------------------------------------------------------------
EPOQUES_OUVERT_FORCE = false          -- (/epoques ouvrir, et les tests)

function tableau_epoques_ouvert()
    if EPOQUES_OUVERT_FORCE then return true end
    local n, nb = etoiles_du_mod()
    return nb > 0 and n >= nb
end

local refus = 0
function tableau_epoques_refus(m)
    set_mario_action(m, ACT_BACKWARD_AIR_KB, 0)
    mario_set_forward_vel(m, -28)
    m.vel.y = 24
    if get_global_timer() > refus then
        refus = get_global_timer() + 90
        son(m, SOUND_MENU_CAMERA_BUZZ)
        local n, nb = etoiles_du_mod()
        djui_popup_create(string.format("Ce tableau n'est pas fini...\nIl se peint à chaque étoile trouvée.\n(%d / %d étoiles du mod)",
                                        n, nb), 3)
    end
end

local CADRE = nil
for _, c in ipairs(VILLAGE_DONNEES.cadres_mairie) do
    if c.tableau == "epoques" then CADRE = c end
end
-- l'ordre dans lequel tombent les 16 morceaux du voile (de 0 à 15 : colonne + 4 * ligne)
local ORDRE_VOILE = { 5, 10, 0, 15, 6, 3, 12, 9, 1, 14, 7, 4, 11, 2, 13, 8 }
local voileVu = nil
local function voile_update()
    if CADRE == nil then return end
    local n, nb = etoiles_du_mod()
    local decouverts = tableau_epoques_ouvert() and 16 or math.floor(16 * n / math.max(1, nb))
    if voileVu == decouverts then return end
    voileVu = decouverts
    local o = obj_get_first_with_behavior_id(id_bhvVoile)
    while o ~= nil do
        obj_mark_for_deletion(o)
        o = obj_get_next_with_same_behavior_id(o)
    end
    local sens = CADRE.cote == "E" and -1 or 1
    local l, h = 700 / 4, 800 / 4
    for k = decouverts + 1, 16 do
        local i = ORDRE_VOILE[k]
        local col, lig = i % 4, i // 4
        local zz = CADRE.centre - 350 + l / 2 + col * l
        local y = CADRE.bas + lig * h
        spawn_non_sync_object(id_bhvVoile, E_MODEL_VOILE, CADRE.mur + sens * 6, y, zz, function(o)
            if sens > 0 then o.oFaceAngleYaw = 0x8000 end
        end)
    end
end
hook_event(HOOK_ON_WARP, function() voileVu = nil end)

---------------------------------------------------------------------------
-- La boucle
---------------------------------------------------------------------------
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    local niv, zone = lieu()
    if niv ~= 0 and niv ~= LEVEL_NONE then migrer() end
    if niv ~= LEVEL_EPOQUES then
        dialogues(false)
        if niv == LEVEL_VILLAGE and zone == 3 then voile_update() end
        lieuPrecedent = { niv, zone }
        return
    end
    if niv ~= lieuPrecedent[1] or zone ~= lieuPrecedent[2] then
        entree(m, niv, zone, niv == lieuPrecedent[1])
        lieuPrecedent = { niv, zone }
    end
    jeu.tz = (jeu.tz or 0) + 1
    dialogues(true)
    regler_etoiles_carnet(ETOILES, true, CENT)
    rouges_update(m, zone)
    if plongeon_en_cours() then return end
    if voyage_update(m) then
        jeu.action = m.action
        return
    end
    poser(zone)
    sabliers_update(m, zone)
    arbre_update(m, zone)
    cle_update(m, zone)
    capsule_update(m, zone)
    cent_pieces(m)
    chute_update(m)
    jeu.action = m.action
end)

-- (pour les tests : outils/tests/testeur.lua)
_G.EpoquesTests = {
    fait = fait,
    ouvrir = function(v) EPOQUES_OUVERT_FORCE = v end,
    ouvert = function() return tableau_epoques_ouvert() end,
    du_mod = function() return etoiles_du_mod() end,
    rouges = function() return jeu.rouges or 0 end,
    compter = function(genre)
        local n = 0
        decors(genre, function() n = n + 1 end)
        return n
    end,
    sabliers = function()
        local n, o = 0, obj_get_first_with_behavior_id(id_bhvSablier)
        while o ~= nil do
            n = n + 1
            o = obj_get_next_with_same_behavior_id(o)
        end
        return n
    end,
    plateformes = function(nom)
        local n, o = 0, obj_get_first_with_behavior_id(plateformes[nom])
        while o ~= nil do
            n = n + 1
            o = obj_get_next_with_same_behavior_id(o)
        end
        return n
    end,
    carnet = function() return carnet_lire("carnet") end,
}

hook_chat_command("epoques", "[ouvrir|1|2|3] Aller dans Les Trois Époques (ou ouvrir le tableau de la mairie)", function(msg)
    if msg == "ouvrir" then
        EPOQUES_OUVERT_FORCE = true
        djui_chat_message_create("Le tableau des Trois Époques est ouvert.")
        return true
    end
    local z = tonumber(msg) or OR
    if z < 1 or z > 3 then z = OR end
    warp_to_warpnode(LEVEL_EPOQUES, z, 0, 0x0A)
    return true
end)
