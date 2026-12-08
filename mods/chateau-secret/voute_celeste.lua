-- Les deux tableaux du 1er étage du château d'origine (outils/aventure_ciel.py) :
--   - la nuit étoilée du mur de briques, au pied de l'escalier : « La Nuit étoilée » (niveau 62).
--     Une étoile : la casquette ailée, le tremplin des étoiles, et sept anneaux à traverser d'un seul
--     vol (la constellation de la Couronne). Ensuite l'étoile attend sur la lune, qu'on atteint en volant.
--   - les deux tableaux de nuages qui encadrent celui de Trempe-Sèche : « La Mer de nuages »
--     (niveau 63). Une étoile, dans le jardin des vents, tout en haut. Par le tableau de gauche on
--     rallume le soleil couchant (le nuage d'orage de la tour se dissipe), par celui de droite on
--     réveille le vent (un courant d'air monte de la tour). Les deux restent faits pour de bon.
-- On y entre en sautant dedans, comme dans les vrais tableaux ; on en ressort devant le même tableau
-- (chute, « Quitter le niveau »). Les étoiles et les mécanismes sont notés dans la sauvegarde et le
-- carnet du mod (village_tableaux.lua, etoiles.lua).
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

-- Une étoile par niveau. (Les anciennes versions en avaient 3 et 4, bits 6 à 12 du carnet : ils ne
-- comptent plus. La nouvelle étoile de la Mer de nuages prend un bit neuf, le 13.)
TABLEAUX_CARNET[LEVEL_NUIT] = { nom = "La Nuit étoilée", nb = 1, etoiles = {
    [0] = { COURSE_BITS, 1, "La constellation de la Couronne" },
} }
TABLEAUX_CARNET[LEVEL_NUAGES] = { nom = "La Mer de nuages", nb = 1, etoiles = {
    [0] = { nil, 13, "Le jardin des vents" },
} }

-- Les mécanismes permanents (carnet « ciel ») : le soleil, le vent, la constellation.
local SOLEIL, VENT, CONSTELLATION = 0, 1, 2
local function ciel_a(b) return carnet_lire("ciel") & (1 << b) ~= 0 end
function ciel_mecanisme(b) return ciel_a(b) end          -- (pour les tests)

local function lieu()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

---------------------------------------------------------------------------
-- Les tableaux du château (1er étage, zone 2)
---------------------------------------------------------------------------
-- c : centre du tableau au mur (x, z) ; n : la direction vers laquelle il regarde ;
-- bas, haut : la toile ; sortie : où Mario ressort (x, y, z, angle).
local NOEUD_SORTIE = 0x64       -- le point « retour sans étoile » du tableau de Trempe-Sèche (pas de menu de sauvegarde)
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
-- Les objets : nuages mobiles, arc-en-ciel, nuages qui fondent, boutons, soleil, girouette, orage,
-- anneaux de la constellation, casquette ailée
---------------------------------------------------------------------------
local E_MODEL_NUAGE_MOBILE = smlua_model_util_get_id("nuage_mobile_geo")
local COL_NUAGE_MOBILE = smlua_collision_util_get("nuage_mobile_collision")
local E_MODEL_ARC = smlua_model_util_get_id("arc_en_ciel_geo")
local COL_ARC = smlua_collision_util_get("arc_en_ciel_collision")
local E_MODEL_FONDANT = smlua_model_util_get_id("nuage_fondant_geo")
local COL_FONDANT = smlua_collision_util_get("nuage_fondant_collision")
local E_MODEL_ORAGE = smlua_model_util_get_id("nuage_orage_geo")
local COL_ORAGE = smlua_collision_util_get("nuage_orage_collision")
local E_MODEL_BOUTON = smlua_model_util_get_id("bouton_ciel_geo")
local COL_BOUTON = smlua_collision_util_get("bouton_ciel_collision")
local E_MODEL_SOLEIL_ETEINT = smlua_model_util_get_id("soleil_eteint_geo")
local E_MODEL_SOLEIL_ALLUME = smlua_model_util_get_id("soleil_allume_geo")
local E_MODEL_GIROUETTE = smlua_model_util_get_id("girouette_geo")
local E_MODEL_ANNEAU_ETEINT = smlua_model_util_get_id("anneau_eteint_geo")
local E_MODEL_ANNEAU_ALLUME = smlua_model_util_get_id("anneau_allume_geo")

local function deplacer(o, x, y, z)
    o.oVelX, o.oVelY, o.oVelZ = x - o.oPosX, y - o.oPosY, z - o.oPosZ
    o.oPosX, o.oPosY, o.oPosZ = x, y, z
end
local function init_decor(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end
local function init_plateforme(o)
    init_decor(o)
    o.oCollisionDistance = 900
end

-- Les nuages qui bougent. oBehParams (octet du haut) : 2 = ascenseurs (à l'est), 3 = jardin des vents ;
-- oBehParams2ndByte : numéro dans la liste.
local id_bhvMobileCiel = hook_behavior(nil, OBJ_LIST_SURFACE, true, init_plateforme, function(o)
    local liste = ((o.oBehParams >> 24) & 0xFF) == 2 and D.ascenseurs or D.mobiles_jardin
    local p = liste[o.oBehParams2ndByte]
    if p == nil then return end
    if o.collisionData == nil then o.collisionData = COL_NUAGE_MOBILE end
    deplacer(o, position_mobile(p, get_global_timer()))
    load_object_collision_model()
end, "bhvCielMobile")

local id_bhvArc = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
    init_plateforme(o)
    o.oCollisionDistance = 3200
    o.collisionData = COL_ARC
end, function(o)
    load_object_collision_model()
end, "bhvCielArc")

-- Les nuages roses du couchant : posé dessus, Mario les fait trembler, puis ils fondent (disparaissent)
-- et reviennent un peu plus tard. Actions : 0 là, 1 tremble, 2 fondu.
local FONDANT_TREMBLE, FONDANT_PARTI, FONDANT_RETOUR = 1, 2, 0
local id_bhvFondant = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
    init_plateforme(o)
    o.collisionData = COL_FONDANT
    o.oHomeX, o.oHomeY, o.oHomeZ = o.oPosX, o.oPosY, o.oPosZ
end, function(o)
    if o.oAction == 0 then
        if cur_obj_is_mario_on_platform() == 1 then cur_obj_change_action(FONDANT_TREMBLE) end
    elseif o.oAction == FONDANT_TREMBLE then
        o.oPosX = o.oHomeX + 10 * math.sin(o.oTimer * 1.7)
        if o.oTimer % 8 == 0 then cur_obj_play_sound_2(SOUND_GENERAL2_SWITCH_TICK_FAST) end
        if o.oTimer >= 35 then
            cur_obj_change_action(FONDANT_PARTI)
            o.oPosX = o.oHomeX
            spawn_mist_particles()
            cur_obj_hide()
        end
    elseif o.oAction == FONDANT_PARTI then
        if o.oTimer >= 110 then
            cur_obj_change_action(0)
            cur_obj_unhide()
        end
    end
    if o.oAction ~= FONDANT_PARTI then load_object_collision_model() end
end, "bhvCielFondant")

-- Les boutons des autels : enfoncés pour de bon quand le mécanisme est fait.
-- oBehParams2ndByte : le mécanisme (SOLEIL, VENT).
local id_bhvBouton = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
    init_plateforme(o)
    o.collisionData = COL_BOUTON
    o.oHomeY = o.oPosY
end, function(o)
    o.oPosY = o.oHomeY + (ciel_a(o.oBehParams2ndByte) and 4 or 40)
    load_object_collision_model()
end, "bhvCielBouton")

-- Le soleil couchant, dans le ciel de l'ouest : éteint (gris) ou rallumé.
local id_bhvSoleil = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    local voulu = ciel_a(SOLEIL) and E_MODEL_SOLEIL_ALLUME or E_MODEL_SOLEIL_ETEINT
    if obj_has_model_extended(o, voulu) == 0 then obj_set_model_extended(o, voulu) end
    o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x40) & 0xFFFF
end, "bhvCielSoleil")

-- La girouette de l'autel du vent : immobile tant que le vent dort, puis elle tourne vite.
local id_bhvGirouette = hook_behavior(nil, OBJ_LIST_DEFAULT, true, init_decor, function(o)
    if ciel_a(VENT) then
        o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x900) & 0xFFFF
    else
        o.oFaceAngleYaw = math.floor(0x800 * math.sin(get_global_timer() / 40)) & 0xFFFF
    end
end, "bhvCielGirouette")

-- Le nuage d'orage qui coiffe la tour : il bloque le courant d'air. Il se dissipe quand le soleil
-- est rallumé.
local id_bhvOrage = hook_behavior(nil, OBJ_LIST_SURFACE, true, function(o)
    init_plateforme(o)
    o.oCollisionDistance = 1500
    o.collisionData = COL_ORAGE
end, function(o)
    if ciel_a(SOLEIL) then
        spawn_mist_particles()
        obj_mark_for_deletion(o)
        return
    end
    if get_global_timer() % 90 == 0 then
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, o.oPosX + math.random(-400, 400), o.oPosY - 200,
                              o.oPosZ + math.random(-400, 400), nil)
    end
    load_object_collision_model()
end, "bhvCielOrage")

-- Les anneaux de la constellation. oBehParams2ndByte : numéro (1 à 7).
local anneauSuivant = 1                -- le prochain anneau à traverser
local id_bhvAnneau = hook_behavior(nil, OBJ_LIST_DEFAULT, true, function(o)
    init_decor(o)
end, function(o)
    local k = o.oBehParams2ndByte
    local allume = ciel_a(CONSTELLATION) or k < anneauSuivant
    if not allume and k == anneauSuivant then
        allume = (get_global_timer() // 12) % 2 == 0          -- le prochain clignote
    end
    local voulu = allume and E_MODEL_ANNEAU_ALLUME or E_MODEL_ANNEAU_ETEINT
    if obj_has_model_extended(o, voulu) == 0 then obj_set_model_extended(o, voulu) end
end, "bhvCielAnneau")

-- La casquette ailée, qui tourne au-dessus de son autel : la toucher donne (ou recharge) les ailes.
local id_bhvCasquette = hook_behavior(nil, OBJ_LIST_DEFAULT, true, function(o)
    init_decor(o)
    o.oHomeY = o.oPosY
    o.oOpacity = 255            -- (le modèle de la casquette est transparent avec une opacité de 0)
    obj_scale(o, 1.6)
end, function(o)
    o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x500) & 0xFFFF
    o.oPosY = o.oHomeY + 20 * math.sin(get_global_timer() / 12)
end, "bhvCielCasquette")

local function compter(bhv)
    local n, o = 0, obj_get_first_with_behavior_id(bhv)
    while o ~= nil do n, o = n + 1, obj_get_next_with_same_behavior_id(o) end
    return n
end

-- L'étoile du niveau : posée une fois par visite (une fois prise, elle ne revient pas tout de suite).
local etoilePosee = false
local function poser_etoile(p)
    if etoilePosee then return end
    etoilePosee = true
    spawn_non_sync_object(id_bhvStar, E_MODEL_STAR, p[1], p[2], p[3], function(o) o.oBehParams = 0 end)
end

local function poser_nuit()
    if compter(id_bhvAnneau) == 0 then
        for k, a in ipairs(D.anneaux) do
            spawn_non_sync_object(id_bhvAnneau, E_MODEL_ANNEAU_ETEINT, a.x, a.y, a.z, function(o)
                o.oBehParams = k << 16
                o.oBehParams2ndByte = k
                o.oFaceAngleYaw = math.floor(a.yaw * 65536 / 360) & 0xFFFF
            end)
        end
    end
    if compter(id_bhvCasquette) == 0 then
        local c = D.casquette
        spawn_non_sync_object(id_bhvCasquette, E_MODEL_MARIOS_WING_CAP, c[1], c[2], c[3], nil)
    end
    if ciel_a(CONSTELLATION) then poser_etoile(D.etoiles_nuit[0]) end
end

local function poser_nuages()
    if compter(id_bhvSoleil) == 0 then
        local s = D.soleil
        spawn_non_sync_object(id_bhvSoleil, E_MODEL_SOLEIL_ETEINT, s[1], s[2], s[3], nil)
        local g = D.girouette
        spawn_non_sync_object(id_bhvGirouette, E_MODEL_GIROUETTE, g[1], g[2], g[3], nil)
        for b, p in pairs({ [SOLEIL] = D.bouton_soleil, [VENT] = D.bouton_vent }) do
            spawn_non_sync_object(id_bhvBouton, E_MODEL_BOUTON, p[1], p[2], p[3], function(o)
                o.oBehParams = b << 16
                o.oBehParams2ndByte = b
            end)
        end
        for k, f in ipairs(D.fondants) do
            spawn_non_sync_object(id_bhvFondant, E_MODEL_FONDANT, f[1], f[2], f[3], nil)
        end
        for i, p in ipairs(D.mobiles_jardin) do
            local x, y, z = position_mobile(p, get_global_timer())
            spawn_non_sync_object(id_bhvMobileCiel, E_MODEL_NUAGE_MOBILE, x, y, z, function(o)
                o.oBehParams = (3 << 24) | (i << 16)
                o.oBehParams2ndByte = i
            end)
        end
        -- d'un côté l'arc-en-ciel, de l'autre les nuages-ascenseurs (selon le tableau d'entrée)
        if coteNuages == "gauche" then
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
    if not ciel_a(SOLEIL) and compter(id_bhvOrage) == 0 then
        local p = D.orage
        spawn_non_sync_object(id_bhvOrage, E_MODEL_ORAGE, p[1], p[2], p[3], nil)
    end
    if ciel_a(SOLEIL) and ciel_a(VENT) then poser_etoile(D.etoiles_nuages[0]) end
end

---------------------------------------------------------------------------
-- La Nuit étoilée : la casquette, le tremplin, la constellation
---------------------------------------------------------------------------
local actionAvant = 0
local dejaDitTremplin = false
local cotePlan = {}                   -- de quel côté du plan de chaque anneau était Mario

local function sparkle(x, y, z)
    spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, x, y, z, nil)
end

local function donner_ailes(m)
    local avait = (m.flags & MARIO_WING_CAP) ~= 0
    m.flags = (m.flags & ~(MARIO_CAP_ON_HEAD | MARIO_CAP_IN_HAND)) | MARIO_WING_CAP | MARIO_CAP_ON_HEAD
    if m.capTimer < 1800 then m.capTimer = 1800 end
    if not avait then
        son(m, SOUND_MENU_STAR_SOUND)
        play_character_sound(m, CHAR_SOUND_HERE_WE_GO)
        play_cap_music((4 << 8) | SEQ_EVENT_POWERUP)
        djui_popup_create("La casquette ailée !\nSaute sur le tremplin des étoiles\npour t'envoler.", 3)
    end
end

local function casquette(m)
    local c = D.casquette
    local dx, dy, dz = m.pos.x - c[1], m.pos.y + 80 - c[2], m.pos.z - c[3]
    if dx * dx + dz * dz < 150 * 150 and math.abs(dy) < 180 then donner_ailes(m) end
end

-- Le tremplin : quand Mario saute dessus avec la casquette ailée, il part comme d'un canon.
function nuit_tremplin(m)
    local t = D.tremplin
    local dx, dz = m.pos.x - t.x, m.pos.z - t.z
    if dx * dx + dz * dz > t.r * t.r or math.abs(m.pos.y - t.y) > 60 then return false end
    if (m.flags & MARIO_WING_CAP) == 0 then
        if not dejaDitTremplin then
            dejaDitTremplin = true
            djui_popup_create("Le tremplin des étoiles ne lance\nque Mario ailé : prends la\ncasquette sur l'autel.", 3)
        end
        return false
    end
    -- assez pour monter un peu au-dessus du premier anneau, pas pour traverser tout le ciel
    m.vel.y = 64
    set_mario_action(m, ACT_SHOT_FROM_CANNON, 0)
    m.vel.y = 64
    mario_set_forward_vel(m, 34)
    son(m, SOUND_OBJ_POUNDING_CANNON)
    return true
end

local function constellation(m)
    if ciel_a(CONSTELLATION) then return end
    local a = D.anneaux[anneauSuivant]
    local R = D.rayon_anneau
    -- se poser éteint la constellation (il faut la traverser d'un seul vol)
    if anneauSuivant > 1 and (m.action & ACT_FLAG_AIR) == 0 then
        anneauSuivant, cotePlan = 1, {}
        son(m, SOUND_MENU_CAMERA_BUZZ)
        djui_popup_create("La constellation s'est éteinte...\nIl faut traverser les sept anneaux\nd'un seul vol, sans se poser.", 3)
        return
    end
    if a == nil then return end
    local yaw = math.rad(a.yaw)
    local nx, nz = math.sin(yaw), math.cos(yaw)
    local dx, dy, dz = m.pos.x - a.x, m.pos.y + 60 - a.y, m.pos.z - a.z
    local plan = dx * nx + dz * nz
    local rx, rz = dx - plan * nx, dz - plan * nz
    local radial = math.sqrt(rx * rx + dy * dy + rz * rz)
    local avant = cotePlan[anneauSuivant]
    cotePlan[anneauSuivant] = plan
    local traverse = radial < R and (math.abs(plan) < 70 or (avant ~= nil and avant < 0 and plan >= 0))
    if traverse and (m.action & ACT_FLAG_AIR) ~= 0 then
        son(m, SOUND_MENU_COLLECT_RED_COIN + ((anneauSuivant - 1) << 16))
        sparkle(a.x, a.y, a.z)
        anneauSuivant = anneauSuivant + 1
        if anneauSuivant > #D.anneaux then
            carnet_cocher("ciel", CONSTELLATION)
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            djui_popup_create("La Couronne brille dans le ciel !\nUne étoile s'est posée\nsur le croissant de lune.", 4)
        end
    end
end

---------------------------------------------------------------------------
-- La Mer de nuages : les autels, les rafales, le courant d'air
---------------------------------------------------------------------------
local dejaDitOrage = false

local function autels(m)
    if m.action ~= ACT_GROUND_POUND_LAND then return end
    for b, p in pairs({ [SOLEIL] = D.bouton_soleil, [VENT] = D.bouton_vent }) do
        local dx, dz = m.pos.x - p[1], m.pos.z - p[3]
        if not ciel_a(b) and dx * dx + dz * dz < 230 * 230 and math.abs(m.pos.y - p[2] - 40) < 80 then
            carnet_cocher("ciel", b)
            son(m, SOUND_GENERAL_ACTIVATE_CAP_SWITCH)
            son(m, SOUND_GENERAL2_RIGHT_ANSWER)
            if b == SOLEIL then
                djui_popup_create("Le soleil couchant s'est rallumé !\nLe nuage d'orage de la tour\nse dissipe.", 4)
            else
                djui_popup_create("Le vent du levant s'est réveillé !\nUn courant d'air monte\ndu sommet de la tour.", 4)
            end
            if ciel_a(SOLEIL) and ciel_a(VENT) then
                djui_popup_create("Le soleil et le vent sont là :\nle courant d'air de la tour mène\nau jardin des vents.", 4)
            end
        end
    end
end

-- Les rafales du pont de l'est : elles soufflent vers l'ouest (et jettent Mario dans le vide), sauf
-- juste à l'ouest d'un pilier, à son abri. Cycle de 130 images : calme, puis le vent se lève
-- (avertissement : quelques bouffées), puis la rafale (des bouffées partout, sauf derrière les piliers).
local CYCLE, ALERTE, RAFALE = 130, 55, 90
local ABRI = 175                -- demi-largeur de l'abri d'un pilier (le pilier fait ±160)
function rafale_en_cours() return get_global_timer() % CYCLE >= RAFALE end
local dejaDitVent = false

local function a_l_abri(z)
    for _, pz in ipairs(D.pont.piliers) do
        if math.abs(z - pz) < ABRI then return true end
    end
    return false
end

-- Une bouffée de vent : un nuage de brume qui file vers l'ouest et se brise sur les piliers.
local id_bhvBouffee = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, function(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj_set_billboard(o)
    o.oOpacity = 0
    obj_scale(o, 2.5 + math.random() * 2)
end, function(o)
    local p = D.pont
    o.oPosX = o.oPosX - o.oForwardVel
    o.oOpacity = math.min(o.oOpacity + 25, 170)
    if o.oTimer > 70 or o.oPosX < p.x0 - 900
        or (o.oPosX < p.x1 + 180 and o.oPosX > p.x1 - 60 and a_l_abri(o.oPosZ) and o.oPosY < p.y + 400) then
        obj_mark_for_deletion(o)
    end
end, "bhvCielBouffee")

local function bouffee(vitesse)
    local p = D.pont
    local z = p.z0 - 200 + math.random() * (p.z1 - p.z0 + 400)
    spawn_non_sync_object(id_bhvBouffee, E_MODEL_MIST, p.x1 + 700, p.y + 40 + math.random() * 380, z,
        function(o) o.oForwardVel = vitesse end)
end

local function rafales(m)
    local p = D.pont
    local t = get_global_timer() % CYCLE
    local proche = math.abs(m.pos.x - (p.x0 + p.x1) / 2) < 4000 and math.abs(m.pos.z - (p.z0 + p.z1) / 2) < 4000
    if proche and t >= ALERTE then
        if t < RAFALE then
            if t % 6 == 0 then bouffee(18) end
        elseif t % 2 == 0 then
            bouffee(46)
        end
    end
    local sur = m.pos.x > p.x0 - 400 and m.pos.x < p.x1 + 250 and m.pos.z > p.z0 and m.pos.z < p.z1
        and m.pos.y > p.y - 300 and m.pos.y < p.y + 800
    if not sur then return end
    if not dejaDitVent then
        dejaDitVent = true
        djui_popup_create("Le vent d'est souffle par rafales !\nQuand il se lève, colle-toi à l'ouest\nd'un pilier, puis cours pendant le calme.", 6)
    end
    if t < ALERTE then return end
    if t == ALERTE then son(m, SOUND_ENV_WIND2) end
    if t < RAFALE then return end
    if a_l_abri(m.pos.z) then return end
    m.pos.x = m.pos.x - 20
    if t % 10 == 0 then son(m, SOUND_AIR_BLOW_WIND) end
end

-- Le bord du monde (Nuit et Nuages) : pas de mur invisible. Passé la limite, un vent contraire
-- ramène Mario vers le centre, de plus en plus fort ; en vol, il le fait tourner doucement.
local dejaDitBord = false
local function bord_du_monde(m)
    local L = D.limite
    local d = math.sqrt(m.pos.x * m.pos.x + m.pos.z * m.pos.z)
    if d < L then
        if d < L - 1500 then dejaDitBord = false end
        return
    end
    local ux, uz = m.pos.x / d, m.pos.z / d
    local force = math.min(6 + (d - L) * 0.03, 60)
    m.pos.x = m.pos.x - ux * force
    m.pos.z = m.pos.z - uz * force
    if m.action == ACT_FLYING or m.action == ACT_SHOT_FROM_CANNON then
        local vers = atan2s(-uz, -ux)
        local ecart = (vers - m.faceAngle.y + 0x8000) % 0x10000 - 0x8000
        m.faceAngle.y = (m.faceAngle.y + math.max(-0x200, math.min(0x200, ecart)) + 0x8000) % 0x10000 - 0x8000
    end
    if get_global_timer() % 3 == 0 then
        spawn_non_sync_object(id_bhvBouffee, E_MODEL_MIST, m.pos.x + ux * 600, m.pos.y + math.random(-200, 300),
            m.pos.z + uz * 600, function(o) o.oForwardVel = 0 end)
    end
    if get_global_timer() % 20 == 0 then son(m, SOUND_AIR_BLOW_WIND) end
    if not dejaDitBord then
        dejaDitBord = true
        djui_popup_create("Un vent contraire souffle au bord\ndu tableau : impossible d'aller\nplus loin.", 3)
    end
end

-- Une chute dans la Mer de nuages ne tue pas (exception des petits niveaux, types_niveaux.lua) :
-- avant le vide mortel, Mario ressort devant le tableau comme par « Quitter le niveau » (à plat
-- ventre, sans perdre de vie ni voir de menu).
local chuteEnCours = false
function chute_sans_mort(m)
    if m.pos.y > 0 then chuteEnCours = false end
    if chuteEnCours or m.pos.y > -1600 or regle_niveau(LEVEL_NUAGES, 1, "chute") ~= "sortie" then return end
    chuteEnCours = true
    level_trigger_warp(m, WARP_OP_EXIT)
end

-- Le courant d'air du sommet de la tour (quand le vent est réveillé).
local function courant_air(m)
    if not ciel_a(VENT) then return end
    local c = D.colonne
    if get_global_timer() % 3 == 0 then
        sparkle(c.x + math.random(-c.r, c.r), c.y0 + math.random() * (c.y1 - c.y0), c.z + math.random(-c.r, c.r))
    end
    local dx, dz = m.pos.x - c.x, m.pos.z - c.z
    if dx * dx + dz * dz > c.r * c.r or m.pos.y < c.y0 then
        if m.action == ACT_VERTICAL_WIND and m.pos.y > c.y1 then set_mario_action(m, ACT_FREEFALL, 0) end
        return
    end
    if m.pos.y < c.y1 then
        if m.action ~= ACT_VERTICAL_WIND then set_mario_action(m, ACT_VERTICAL_WIND, 0) end
        m.vel.y = 42
        if not ciel_a(SOLEIL) and m.pos.y > D.orage[2] - 500 and not dejaDitOrage then
            dejaDitOrage = true
            djui_popup_create("Le nuage d'orage bloque le\ncourant d'air... Il faudrait\nrallumer le soleil couchant.", 4)
        end
    elseif m.action == ACT_VERTICAL_WIND then
        set_mario_action(m, ACT_FREEFALL, 0)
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

local function annonce(niv)
    local c = TABLEAUX_CARNET[niv]
    local n = etoiles_trouvees(niv)
    if niv == LEVEL_NUIT then
        local etat = ciel_a(CONSTELLATION) and "La Couronne brille : l'étoile\nt'attend sur la lune."
            or "Traverse les 7 anneaux de la\nCouronne d'un seul vol."
        djui_popup_create(string.format("La Nuit étoilée\n%d / %d étoile\n%s", n, c.nb, etat), 4)
    else
        local note = coteNuages == "gauche" and "Par la gauche : l'arc-en-ciel\nmène au couchant."
            or "Par la droite : les nuages\nmontent au levant."
        djui_popup_create(string.format("La Mer de nuages\n%d / %d étoile\nSoleil du couchant : %s\nVent du levant : %s\n%s",
            n, c.nb, ciel_a(SOLEIL) and "rallumé" or "éteint", ciel_a(VENT) and "réveillé" or "endormi", note), 5)
    end
end

local dernier = nil
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    local niv, zone = lieu()
    if niv ~= dernier then
        dernier = niv
        bulles_etoile(niv == LEVEL_NUIT or niv == LEVEL_NUAGES)
        anneauSuivant, cotePlan, dejaDitTremplin, dejaDitOrage, etoilePosee = 1, {}, false, false, false
        if niv == LEVEL_NUIT or niv == LEVEL_NUAGES then
            annonce(niv)
            if m.health < 0x100 then m.health = 0x880 end
        end
    end
    if plongeon_en_cours() then return end
    if niv == LEVEL_ANNEXES and zone == 2 then
        cle_salon()
    end
    if niv == LEVEL_CASTLE and zone == 2 then
        tableaux_chateau(m)
    elseif niv == LEVEL_NUIT then
        poser_nuit()
        regler_etoiles_carnet(TABLEAUX_CARNET[niv].etoiles)
        casquette(m)
        if (actionAvant & ACT_FLAG_AIR) == 0 and (m.action & ACT_FLAG_AIR) ~= 0 and m.vel.y > 0 then
            nuit_tremplin(m)
        end
        constellation(m)
        bord_du_monde(m)
    elseif niv == LEVEL_NUAGES then
        poser_nuages()
        regler_etoiles_carnet(TABLEAUX_CARNET[niv].etoiles)
        autels(m)
        rafales(m)
        courant_air(m)
        bord_du_monde(m)
        chute_sans_mort(m)
    end
    actionAvant = m.action
end)

-- Pour le mod de tests (chaque mod a ses propres variables globales ; _G est commun).
_G.CielTests = {
    mecanisme = ciel_a,
    anneau = function() return anneauSuivant end,
    rafale = rafale_en_cours,
    carnet = function() return carnet_lire("carnet") end,
}
