-- Les Deux Époques (niveau 64, outils/aventure_epoques.py ; plan : docs/trois_epoques_conception.md)
-- Le 4e tableau de la mairie de Bourg-Champignon. Un vrai niveau (types_niveaux.lua) à deux zones aux
-- mêmes coordonnées : 1 = Autrefois, 2 = Aujourd'hui (cent ans plus tard). Une attaque au sol sur un
-- sablier fait passer d'une époque à l'autre, au même endroit (changer_zone : les pièces sont gardées).
-- Ce que Mario fait autrefois reste fait pour toujours (carnet « epoques ») : la graine d'or plantée
-- devient l'arbre de cent ans, la capsule scellée attend sous la place.
--
-- Le tableau de la mairie est voilé : il se découvre au fil des étoiles du mod, et ne s'ouvre qu'avec
-- toutes les autres étoiles du mod (menu_aventure.lua : etoiles_du_mod).
--
-- Ce fichier est lu après voute_celeste.lua (ordre alphabétique) : numéro 64.

LEVEL_EPOQUES = level_register("level_epoques_entry", COURS_TABLEAUX, "LES DEUX EPOQUES", "epoques", 28000,
                               0x28, 0x28, 0x28)
if LEVEL_EPOQUES ~= 64 then
    log_to_console(string.format("Chateau Secret : Deux Epoques au niveau %d (attendu 64)", LEVEL_EPOQUES))
end

local D = EPOQUES_DONNEES
local AUTREFOIS, AUJOURDHUI = 1, 2
local NOEUD_SABLIER = 0x20
local NOMS_EPOQUES = { "Autrefois", "Aujourd'hui (cent ans plus tard)" }

-- Les étoiles, dans le carnet du mod (bits 16 à 22 ; les bits 6 à 12 sont à éviter)
TABLEAUX_CARNET[LEVEL_EPOQUES] = { nom = "Les Deux Époques", nb = 7, etoiles = {
    [0] = { nil, 16, "La tour du bâtisseur" },
    [1] = { nil, 17, "L'arbre de cent ans" },
    [2] = { nil, 18, "La grotte engloutie" },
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
local GRAINE, PLANTEE, CAPSULE = 0, 1, 2
local function fait(b) return carnet_lire("epoques") & (1 << b) ~= 0 end
local function faire(b) carnet_cocher("epoques", b) end
function epoques_fait(b) return fait(b) end            -- (pour les tests)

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

---------------------------------------------------------------------------
-- Les objets (sabliers, arbre, pousse, graine, dalles, voile du tableau)
---------------------------------------------------------------------------
local E_MODEL_SABLIER = smlua_model_util_get_id("sablier_geo")
local E_MODEL_ARBRE = smlua_model_util_get_id("arbre_cent_ans_geo")
local COL_ARBRE = smlua_collision_util_get("arbre_cent_ans_collision")
local E_MODEL_POUSSE = smlua_model_util_get_id("pousse_geo")
local E_MODEL_GRAINE = smlua_model_util_get_id("graine_or_geo")
local E_MODEL_DALLE = smlua_model_util_get_id("dalle_capsule_geo")
local COL_DALLE = smlua_collision_util_get("dalle_capsule_collision")
local E_MODEL_DALLE_GRAVEE = smlua_model_util_get_id("dalle_gravee_geo")
local COL_DALLE_GRAVEE = smlua_collision_util_get("dalle_gravee_collision")
local E_MODEL_VOILE = smlua_model_util_get_id("voile_tableau_geo")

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

local function init_plateforme(col, distance)
    return function(o)
        init_decor(o)
        o.collisionData = col
        o.oCollisionDistance = distance
    end
end
local id_bhvArbre = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_ARBRE, 5000), function(o)
    load_object_collision_model()
end)
-- la dalle de la capsule : autrefois, elle glisse sur le trou quand on lui donne une attaque au sol
local id_bhvDalle = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_DALLE, 800), function(o)
    if o.oAction == 1 then
        local t = math.min(1, o.oTimer / 25)
        local x = o.oHomeX + (D.capsule.x - o.oHomeX) * t
        local y = o.oHomeY + (30 - o.oHomeY) * t
        o.oVelX, o.oVelY = x - o.oPosX, y - o.oPosY
        o.oPosX, o.oPosY = x, y
        if t >= 1 then o.oAction = 2 end
    end
    load_object_collision_model()
end)
local id_bhvDalleGravee = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme(COL_DALLE_GRAVEE, 800), function(o)
    load_object_collision_model()
end)
local id_bhvDecorEp = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    if o.oBehParams2ndByte == 1 then         -- la graine d'or : elle tourne et flotte
        o.oFaceAngleYaw = o.oFaceAngleYaw + 0x300
        o.oPosY = o.oHomeY + 15 * math.sin(get_global_timer() * 0.1)
    end
end)
local id_bhvVoile = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, nil)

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
        [DIALOG_107] = "Je suis le Gardien du\ntemps. Ce val existe a\ndeux epoques : autrefois,\net aujourd'hui, cent ans\nplus tard. Une attaque au\nsol sur un sablier, et tu\npasses de l'une a l'autre,\nau meme endroit. Ce que\ntu fais autrefois change\naujourd'hui...",
        [DIALOG_111] = "Te revoila ! Ici, cent\nans ont passe : la tour\nest en ruine, la riviere\net le lac sont a sec, et\nles pierres de la grotte\nont pousse... Les pieces\nrouges ? Il y en a 4 a\nchaque epoque.",
        [DIALOG_110] = "La tour sera la plus\nhaute du val ! Pour\nl'instant, il n'y a que\nles echafaudages. Tout\nen haut, on a pose un\nsablier... Dans cent ans,\nil sera encore la.",
        [DIALOG_112] = "Mon arriere-grand-pere\netait macon. Il disait\navoir cache un tresor\nsous la place, quand on\nl'a construite... Personne\nne l'a jamais trouve.",
    }
    if fait(CAPSULE) then
        t[DIALOG_108] = "Merci ! Ma capsule est\nbien cachee. Dans cent\nans, quelqu'un la\ntrouvera peut-etre..."
    else
        t[DIALOG_108] = "Je suis l'apprenti macon.\nJ'ai mis mon tresor dans\nce trou, sous la place.\nTu veux bien refermer la\ndalle ? Une attaque au\nsol dessus ! Rendez-vous\ndans cent ans..."
    end
    if fait(PLANTEE) then
        t[DIALOG_109] = "Elle a pris ! Dans cent\nans, ce sera le plus\ngrand arbre du val."
        t[DIALOG_113] = "Cet arbre, c'est mon\narriere-grand-pere qui\nl'a plante, il y a cent\nans ! On dit qu'une\netoile brille tout en\nhaut."
    elseif fait(GRAINE) then
        t[DIALOG_109] = "Une graine d'or ?! Vite,\nplante-la dans ma\nparcelle : une attaque\nau sol sur la terre !"
        t[DIALOG_113] = "Mon arriere-grand-pere\njardinait ici. Il revait\nd'un arbre geant... Il\ndisait qu'il fallait une\ngraine d'or."
    else
        t[DIALOG_109] = "Ma parcelle est prete,\nmais il me faudrait une\ngraine extraordinaire...\nOn raconte qu'une graine\nd'or dort au fond de la\ngrotte du lac. Mais la\ngrotte est noyee..."
        t[DIALOG_113] = "Mon arriere-grand-pere\njardinait ici. Il revait\nd'un arbre geant... mais\nil n'a jamais trouve la\ngraine qu'il lui fallait."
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

-- poser les objets de la zone (après chaque passage, les objets de l'autre zone ont disparu)
local function poser(zone)
    if jeu.poses == zone then return end
    jeu.poses = zone
    for k, s in ipairs(D.sabliers) do
        spawn_non_sync_object(id_bhvSablier, E_MODEL_SABLIER, s[1], s[2] + 450, s[3], function(o)
            o.oHomeY = s[2] + 450
            o.oBehParams2ndByte = k
        end)
    end
    local p, c = D.parcelle, D.capsule
    if zone == AUTREFOIS then
        if fait(PLANTEE) then
            spawn_non_sync_object(id_bhvDecorEp, E_MODEL_POUSSE, p.x, 0, p.z, nil)
        end
        local x, y = c.dalle_x, 40
        if fait(CAPSULE) then x, y = c.x, 30 end
        spawn_non_sync_object(id_bhvDalle, E_MODEL_DALLE, x, y, c.z, function(o)
            o.oHomeX, o.oHomeY = x, y
            o.oAction = fait(CAPSULE) and 2 or 0
        end)
    else
        if not fait(GRAINE) then
            local g = D.graine
            spawn_non_sync_object(id_bhvDecorEp, E_MODEL_GRAINE, g[1], g[2] + 40, g[3], function(o)
                o.oBehParams2ndByte = 1
                o.oHomeY = g[2] + 40
            end)
        end
        if fait(PLANTEE) then
            spawn_non_sync_object(id_bhvArbre, E_MODEL_ARBRE, p.x, 0, p.z, nil)
            local e = D.etoiles[1]
            spawn_non_sync_object(id_bhvStar, E_MODEL_STAR, e[1], e[2], e[3], function(o) o.oBehParams = 1 << 24 end)
        end
        if fait(CAPSULE) then
            spawn_non_sync_object(id_bhvDalleGravee, E_MODEL_DALLE_GRAVEE, c.x, 20, c.z, nil)
        end
    end
end

-- une attaque au sol qui vient de toucher le sol, dans le carré (cx, cz, demi), à la hauteur y
local function pile(m, cx, cz, demi, y)
    return m.action == ACT_GROUND_POUND_LAND and jeu.action ~= ACT_GROUND_POUND_LAND
        and math.abs(m.pos.x - cx) <= demi and math.abs(m.pos.z - cz) <= demi and math.abs(m.pos.y - y) < 70
end

-- Les sabliers : on passe dans l'autre époque, au même sablier
local function sabliers_update(m, zone)
    for k, s in ipairs(D.sabliers) do
        if m.action == ACT_GROUND_POUND_LAND and jeu.action ~= ACT_GROUND_POUND_LAND
            and dist2(m, s[1], s[3]) < 230 * 230 and math.abs(m.pos.y - s[2]) < 70 then
            jeu.voyage = { t = 0, k = k, vers = zone == AUTREFOIS and AUJOURDHUI or AUTREFOIS, yaw = m.faceAngle.y }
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

-- La graine d'or (aujourd'hui, au fond de la grotte), la parcelle (autrefois), la capsule
local function graine_update(m, zone)
    if zone == AUJOURDHUI and not fait(GRAINE) then
        local g = D.graine
        if dist2(m, g[1], g[3]) < 160 * 160 and math.abs(m.pos.y - g[2]) < 250 then
            faire(GRAINE)
            son(m, SOUND_MENU_COLLECT_SECRET)
            local o = obj_get_first_with_behavior_id(id_bhvDecorEp)
            while o ~= nil do
                if o.oBehParams2ndByte == 1 then obj_mark_for_deletion(o) end
                o = obj_get_next_with_same_behavior_id(o)
            end
            djui_popup_create("La graine d'or !\nElle attend ici depuis cent ans...\nIl faudrait la planter autrefois.", 4)
        end
    end
    local p = D.parcelle
    if zone == AUTREFOIS and pile(m, p.x, p.z, p.demi, 0) then
        if fait(GRAINE) and not fait(PLANTEE) then
            faire(PLANTEE)
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            spawn_non_sync_object(id_bhvDecorEp, E_MODEL_POUSSE, p.x, 0, p.z, nil)
            djui_popup_create("Tu as planté la graine d'or.\nDans cent ans...", 4)
        elseif not fait(GRAINE) and not jeu.terre_vue then
            jeu.terre_vue = true
            djui_popup_create("La terre est bien meuble...\nIl manque une graine.", 3)
        end
    end
end
local function capsule_update(m, zone)
    local c = D.capsule
    if zone == AUTREFOIS and not fait(CAPSULE) and pile(m, c.dalle_x, c.z, c.demi + 20, 40) then
        local o = obj_get_first_with_behavior_id(id_bhvDalle)
        if o ~= nil and o.oAction == 0 then
            o.oAction = 1
            o.oTimer = 0
            faire(CAPSULE)
            son(m, SOUND_GENERAL_ELEVATOR_MOVE_2)
            djui_popup_create("La dalle glisse sur le trou.\n« Merci ! Rendez-vous dans cent ans ! »", 4)
        end
    elseif zone == AUJOURDHUI and fait(CAPSULE) and not jeu.capsule and pile(m, c.x, c.z, c.demi + 20, 20) then
        jeu.capsule = true
        son(m, SOUND_GENERAL_OPEN_CHEST)
        djui_popup_create("Sous la vieille dalle : la capsule de l'apprenti !", 3)
        donner(3, { c.x, 100, c.z }, D.etoiles[3])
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

-- Les pièces rouges : 4 à chaque époque, un seul compte
hook_event(HOOK_ON_INTERACT, function(m, o, typeInteraction, valeur)
    if m.playerIndex ~= 0 or lieu() ~= LEVEL_EPOQUES then return end
    if typeInteraction == INTERACT_STAR_OR_KEY then
        prises[(o.oBehParams >> 24) & 0xFF] = true
    elseif typeInteraction == INTERACT_COIN and get_id_from_behavior(o.behavior) == id_bhvRedCoin then
        jeu.rouges = (jeu.rouges or 0) + 1
        if jeu.rouges >= 8 then
            djui_popup_create("8 pièces rouges !\nUne étoile apparaît au-dessus du cadran solaire.", 3)
            local c = D.cadran
            donner(5, { c[1], c[2] + 200, c[3] }, D.etoiles[5])
        else
            djui_popup_create(string.format("Pièce rouge : %d / 8", jeu.rouges), 2)
        end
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
        jeu, recompenses, donnees, prises = { rouges = 0 }, {}, {}, {}
        djui_popup_create(string.format("Les Deux Époques\n%s\n%d / 7 étoiles", NOMS_EPOQUES[zone] or "",
                                        etoiles_trouvees(LEVEL_EPOQUES)), 3)
    else
        djui_popup_create(NOMS_EPOQUES[zone] or "", 2)
        -- une étoile donnée mais pas prise est reposée dans la nouvelle zone
        for idx, d in pairs(donnees) do
            if not prises[idx] and d.zone ~= zone then
                recompenses[idx] = nil
                local vers = d.vers
                if idx == CENT then vers = { m.pos.x, m.pos.y + 300, m.pos.z } end
                donner(idx, vers, vers)
            end
        end
    end
    jeu.poses = nil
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
    dialogues(true)
    regler_etoiles_carnet(ETOILES, true, CENT)
    if plongeon_en_cours() then return end
    if voyage_update(m) then
        jeu.action = m.action
        return
    end
    poser(zone)
    sabliers_update(m, zone)
    graine_update(m, zone)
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
    graines = function()
        local n, o = 0, obj_get_first_with_behavior_id(id_bhvDecorEp)
        while o ~= nil do
            if o.oBehParams2ndByte == 1 then n = n + 1 end
            o = obj_get_next_with_same_behavior_id(o)
        end
        return n
    end,
    carnet = function() return carnet_lire("carnet") end,
}

hook_chat_command("epoques", "[ouvrir] Aller dans Les Deux Époques (ou ouvrir le tableau de la mairie)", function(msg)
    if msg == "ouvrir" then
        EPOQUES_OUVERT_FORCE = true
        djui_chat_message_create("Le tableau des Deux Époques est ouvert.")
        return true
    end
    warp_to_warpnode(LEVEL_EPOQUES, 1, 0, 0x0A)
    return true
end)
