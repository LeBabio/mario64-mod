-- Les deux tableaux du 1er étage du château d'origine (outils/aventure_ciel.py) :
--   - la nuit étoilée du mur de briques, au pied de l'escalier : « La Nuit étoilée » (niveau 62) ;
--   - les deux tableaux de nuages qui encadrent celui de Trempe-Sèche : « La Mer de nuages »
--     (niveau 63). Par le tableau de gauche, on arrive à l'ouest et un arc-en-ciel mène à l'île du
--     couchant ; par celui de droite, on arrive à l'est et des nuages-ascenseurs montent à l'île du
--     levant.
-- On y entre en sautant dedans, comme dans les vrais tableaux ; on en ressort devant le même tableau
-- (chute, « Quitter le niveau »). Les étoiles vont dans le carnet du mod (village_tableaux.lua).
--
-- Ce fichier est lu après village_tableaux.lua (ordre alphabétique) : numéros 62 et 63.

LEVEL_NUIT = level_register("level_nuit_entry", COURS_TABLEAUX, "LA NUIT ETOILEE", "nuit", 28000, 0x28, 0x28, 0x28)
LEVEL_NUAGES = level_register("level_nuages_entry", COURS_TABLEAUX, "LA MER DE NUAGES", "nuages", 28000,
                              0x28, 0x28, 0x28)
if LEVEL_NUIT ~= 62 or LEVEL_NUAGES ~= 63 then
    log_to_console(string.format("Chateau Secret : Nuit etoilee au niveau %d, Mer de nuages au niveau %d (attendus 62 et 63)",
                                 LEVEL_NUIT, LEVEL_NUAGES))
end

local D = CIEL_DONNEES

TABLEAUX_CARNET[LEVEL_NUIT] = { nom = "La Nuit étoilée", nb = 3, etoiles = {
    [0] = { nil, 6, "Sur le croissant de lune" },
    [1] = { nil, 7, "Les étoiles filantes" },
    [2] = { nil, 8, "Les 8 pièces rouges de la nuit" },
} }
TABLEAUX_CARNET[LEVEL_NUAGES] = { nom = "La Mer de nuages", nb = 4, etoiles = {
    [0] = { nil, 9, "Au sommet de la tour de nuages" },
    [1] = { nil, 10, "L'étoile du couchant" },
    [2] = { nil, 11, "L'étoile du levant" },
    [3] = { nil, 12, "Les 8 pièces rouges du ciel" },
} }

local function lieu()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

---------------------------------------------------------------------------
-- Les tableaux du château (1er étage, zone 2)
---------------------------------------------------------------------------
-- c : centre du tableau au mur (x, z) ; n : la direction vers laquelle il regarde ;
-- bas, haut : la toile ; sortie : où Mario ressort (x, y, z, angle).
local NOEUD_SORTIE = 0x32       -- le point de sortie du tableau de Trempe-Sèche
local TABLEAUX = {
    nuit = { c = { -450, 1587 }, n = { 1, 0 }, demi = 160, bas = 1357, haut = 1664,
             sortie = { -290, 1420, 1587, 0x4000 } },
    gauche = { c = { -1560, 79 }, n = { 0.5, 0.866 }, demi = 140, bas = 1459, haut = 1766,
               sortie = { -1480, 1480, 218, 0x1555 } },
    droite = { c = { 227, 79 }, n = { -0.5, 0.866 }, demi = 140, bas = 1459, haut = 1766,
               sortie = { 147, 1480, 218, 0xEAAB } },
}
coteNuages = "gauche"         -- (global : les tests le lisent) le tableau de nuages par lequel on est entré
local retourCiel = nil        -- tableau devant lequel Mario doit ressortir
local repit = 0               -- images pendant lesquelles on ne replonge pas (juste après être ressorti)

local function devant(m, t)
    local dx, dz = m.pos.x - t.c[1], m.pos.z - t.c[2]
    local d = dx * t.n[1] + dz * t.n[2]
    local u = dx * t.n[2] - dz * t.n[1]
    if d < -20 or d > 100 or math.abs(u) > t.demi then return false end
    if m.pos.y + 150 < t.bas or m.pos.y > t.haut then return false end
    return (m.action & ACT_FLAG_AIR) ~= 0       -- comme les vrais tableaux : on saute dedans
end

table.insert(TABLEAUX_DEVANT, function(m)
    local niv, zone = lieu()
    return niv == LEVEL_CASTLE and zone == 2 and repit == 0
        and (devant(m, TABLEAUX.nuit) or devant(m, TABLEAUX.gauche) or devant(m, TABLEAUX.droite))
end)

local function tableaux_chateau(m)
    if repit > 0 then repit = repit - 1; return end
    if devant(m, TABLEAUX.nuit) then
        plonger_dans(m, function() warp_to_warpnode(LEVEL_NUIT, 1, 0, 0x0A) end, 0x30, 0x50, 0xA0)
    elseif devant(m, TABLEAUX.gauche) then
        coteNuages = "gauche"
        plonger_dans(m, function() warp_to_warpnode(LEVEL_NUAGES, 1, 0, 0x0A) end)
    elseif devant(m, TABLEAUX.droite) then
        coteNuages = "droite"
        plonger_dans(m, function() warp_to_warpnode(LEVEL_NUAGES, 1, 0, 0x0B) end)
    end
end

-- En sortant (chute, « Quitter le niveau ») : retour au 1er étage, puis devant le bon tableau.
hook_event(HOOK_BEFORE_WARP, function(destLevel, destArea, destWarpNode, arg)
    local niv = lieu()
    if niv ~= LEVEL_NUIT and niv ~= LEVEL_NUAGES then return nil end
    if destLevel == niv and arg ~= WARP_ARG_EXIT_COURSE then return nil end
    retourCiel = niv == LEVEL_NUIT and "nuit" or coteNuages
    if arg == WARP_ARG_EXIT_COURSE then
        return { destLevel = LEVEL_CASTLE, destArea = 2, destWarpNode = NOEUD_SORTIE }
    end
    return nil
end)

hook_event(HOOK_ON_WARP, function(typeWarp, niv, zone)
    if retourCiel == nil or niv ~= LEVEL_CASTLE then return end
    local t = TABLEAUX[retourCiel]
    retourCiel = nil
    if zone ~= 2 or t == nil then return end
    local m = gMarioStates[0]
    local s = t.sortie
    -- posé au sol, à un pas du tableau (pas en l'air devant la toile : il replongerait dedans)
    local sol = find_floor_height(s[1], s[2] + 300, s[3])
    m.pos.x, m.pos.y, m.pos.z = s[1], sol > -10000 and sol or s[2], s[3]
    vec3f_set(m.vel, 0, 0, 0)
    m.forwardVel = 0
    m.faceAngle.y = s[4]
    repit = 60
    vec3f_copy(m.marioObj.header.gfx.pos, m.pos)
    if m.area ~= nil and m.area.camera ~= nil then reset_camera(m.area.camera) end
end)

---------------------------------------------------------------------------
-- Les objets mobiles : étoiles filantes, arc-en-ciel, nuages-ascenseurs
---------------------------------------------------------------------------
local E_MODEL_FILANTE = smlua_model_util_get_id("etoile_filante_geo")
local COL_FILANTE = smlua_collision_util_get("etoile_filante_collision")
local E_MODEL_NUAGE_MOBILE = smlua_model_util_get_id("nuage_mobile_geo")
local COL_NUAGE_MOBILE = smlua_collision_util_get("nuage_mobile_collision")
local E_MODEL_ARC = smlua_model_util_get_id("arc_en_ciel_geo")
local COL_ARC = smlua_collision_util_get("arc_en_ciel_collision")

local function deplacer(o, x, y, z)
    o.oVelX, o.oVelY, o.oVelZ = x - o.oPosX, y - o.oPosY, z - o.oPosZ
    o.oPosX, o.oPosY, o.oPosZ = x, y, z
end
local function init_plateforme(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
    o.oCollisionDistance = 900
end

-- oBehParams2ndByte : numéro dans la liste ; oBehParams (octet du haut) : 1 = filantes, 2 = ascenseurs
local id_bhvMobileCiel = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme, function(o)
    local liste = ((o.oBehParams >> 24) & 0xFF) == 1 and D.filantes or D.ascenseurs
    local p = liste[o.oBehParams2ndByte]
    if p == nil then return end
    if o.collisionData == nil then
        o.collisionData = liste == D.filantes and COL_FILANTE or COL_NUAGE_MOBILE
    end
    deplacer(o, position_mobile(p, get_global_timer()))
    if liste == D.filantes then o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x80) & 0xFFFF end
    load_object_collision_model()
end, "bhvCielMobile")

local id_bhvArc = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
    init_plateforme(o)
    o.oCollisionDistance = 3200
    o.collisionData = COL_ARC
end, function(o)
    load_object_collision_model()
end, "bhvCielArc")

local function poser(niv)
    if obj_get_first_with_behavior_id(id_bhvMobileCiel) ~= nil or obj_get_first_with_behavior_id(id_bhvArc) ~= nil then
        return
    end
    if niv == LEVEL_NUIT then
        for i, p in ipairs(D.filantes) do
            local x, y, z = position_mobile(p, get_global_timer())
            spawn_non_sync_object(id_bhvMobileCiel, E_MODEL_FILANTE, x, y, z, function(o)
                o.oBehParams = (1 << 24) | (i << 16)
                o.oBehParams2ndByte = i
            end)
        end
    elseif coteNuages == "gauche" then
        local a = D.arc.depart
        spawn_non_sync_object(id_bhvArc, E_MODEL_ARC, a[1], a[2], a[3], nil)
    else
        for i, p in ipairs(D.ascenseurs) do
            local x, y, z = position_mobile(p, get_global_timer())
            spawn_non_sync_object(id_bhvMobileCiel, E_MODEL_NUAGE_MOBILE, x, y, z, function(o)
                o.oBehParams = (2 << 24) | (i << 16)
                o.oBehParams2ndByte = i
            end)
        end
    end
end

---------------------------------------------------------------------------
-- La clé du 1er étage dans le Salon des Voyageurs
---------------------------------------------------------------------------
-- Le Salon donne sur le 1er étage. Un joueur qui y arrive par le tableau du village sans avoir battu
-- Bowser dans la mer de feu y trouve la clé du 1er étage, en récompense. S'il l'a déjà (ou s'il a
-- déjà ouvert la porte de l'étage), elle n'y est pas.
local CLE_SALON = { 0, 170, -800 }
function cle_etage_obtenue()
    return save_file_get_flags() & (SAVE_FLAG_HAVE_KEY_2 | SAVE_FLAG_UNLOCKED_UPSTAIRS_DOOR) ~= 0
end
local id_bhvCleSalon = hook_behavior(nil, OBJ_LIST_LEVEL, true, function(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 20000
    o.oHomeY = o.oPosY
end, function(o)
    o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x300) & 0xFFFF
    o.oPosY = o.oHomeY + 25 * math.sin(get_global_timer() / 15)
    if (get_global_timer() % 8) == 0 then spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, o.oPosX, o.oPosY, o.oPosZ, nil) end
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y + 80 - o.oPosY, m.pos.z - o.oPosZ
    if dx * dx + dz * dz < 150 * 150 and math.abs(dy) < 200 then
        save_file_set_flags(SAVE_FLAG_HAVE_KEY_2)
        save_file_do_save(get_current_save_file_num() - 1, true)
        play_sound(SOUND_GENERAL2_RIGHT_ANSWER, m.marioObj.header.gfx.cameraToObject)
        play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
        djui_popup_create("La clé du 1er étage !\nElle ouvre la grande porte\nen haut de l'escalier du hall.", 4)
        obj_mark_for_deletion(o)
    end
end, "bhvSalonCle")

local function cle_salon()
    if cle_etage_obtenue() or obj_get_first_with_behavior_id(id_bhvCleSalon) ~= nil then return end
    spawn_non_sync_object(id_bhvCleSalon, E_MODEL_BOWSER_KEY, CLE_SALON[1], CLE_SALON[2], CLE_SALON[3], nil)
end

---------------------------------------------------------------------------
-- Chaque image
---------------------------------------------------------------------------
-- Pas de bulle « Sauvegarder ? » après chaque étoile (on reste dans le niveau), comme au village.
local BULLE_ETOILE = gBehaviorValues.ShowStarDialog
local BULLE_PALIERS = gBehaviorValues.ShowStarMilestones
local bullesCoupees = false
local function bulles_etoile(couper)
    if couper == bullesCoupees then return end
    bullesCoupees = couper
    gBehaviorValues.ShowStarDialog = couper and 0 or BULLE_ETOILE
    gBehaviorValues.ShowStarMilestones = couper and 0 or BULLE_PALIERS
end

local dernier = nil
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    local niv, zone = lieu()
    if niv ~= dernier then
        dernier = niv
        bulles_etoile(niv == LEVEL_NUIT or niv == LEVEL_NUAGES)
        local c = TABLEAUX_CARNET[niv]
        if niv == LEVEL_NUIT then
            djui_popup_create(string.format("La Nuit étoilée\n%d / %d étoiles", etoiles_trouvees(niv), c.nb), 3)
        elseif niv == LEVEL_NUAGES then
            local note = coteNuages == "gauche" and "Par la gauche : un arc-en-ciel\ns'est levé à l'ouest."
                or "Par la droite : des nuages\nmontent et descendent à l'est."
            djui_popup_create(string.format("La Mer de nuages\n%d / %d étoiles\n%s", etoiles_trouvees(niv), c.nb, note), 4)
        end
        if (niv == LEVEL_NUIT or niv == LEVEL_NUAGES) and m.health < 0x100 then m.health = 0x880 end
    end
    if plongeon_en_cours() then return end
    if niv == LEVEL_ANNEXES and zone == 2 then
        cle_salon()
    end
    if niv == LEVEL_CASTLE and zone == 2 then
        tableaux_chateau(m)
    elseif niv == LEVEL_NUIT or niv == LEVEL_NUAGES then
        poser(niv)
        regler_etoiles_carnet(TABLEAUX_CARNET[niv].etoiles)
    end
end)
