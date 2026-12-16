-- La Cuisine et la Bibliothèque de la Grande Galerie (LEVEL_GALERIE, zones 2 et 3 ; géométrie :
-- outils/generer_salle.py, plan : docs/cuisine_bibliotheque.md). Les valeurs ci-dessous reprennent
-- celles du générateur (MARMITES, LIVRES_MARCHES, ECHELLE_*...).
-- Cuisine : la vapeur des marmites porte Mario vers le haut, par bouffées. (Les poêles du
-- porte-casseroles sont des plateformes mobiles : GAUFRETTES, dans main.lua.)
-- Bibliothèque : un coup sur le livre d'or fait sortir six livres du rayon (un escalier) pour 10 s ;
-- l'échelle roulante (un poteau du jeu, qu'on grimpe) va et vient le long du mur ouest.
-- Ces deux salles géantes (Mario minuscule) sont de petits niveaux (types_niveaux.lua) : on y entre par
-- un mini-champignon caché dans la Cuisine et la Bibliothèque à taille normale (zones 6 et 7, derrière
-- les portes de la Grande Galerie) ; une étoile ou une chute ramène dans la salle normale.

local E_LIVRE_MARCHE = smlua_model_util_get_id("livre_marche_geo")
local COL_LIVRE_MARCHE = smlua_collision_util_get("livre_marche_collision")
local E_LIVRE_OR = smlua_model_util_get_id("livre_or_geo")
local E_ECHELLE = smlua_model_util_get_id("echelle_geo")

---------------------------------------------------------------------------
-- La Cuisine : la vapeur des marmites
---------------------------------------------------------------------------
-- Les deux marmites (sur la cuisinière, mur ouest). Elles soufflent l'une après l'autre.
local MARMITES = { { x = -1600, z = -1600, decalage = 0 }, { x = -1600, z = -2450, decalage = 75 } }
-- bas : le dessus de la cuisinière ; haut : un peu au-dessus de l'étagère à épices (1 600)
local VAPEUR = { rayon = 330, bas = 506, haut = 1950, soupe = 820, periode = 150, duree = 80, vitesse = 34 }

local function vapeur_active(mm, t)
    return ((t + mm.decalage) % VAPEUR.periode) < VAPEUR.duree
end

-- Une bouffée de vapeur : elle monte, grossit et s'efface.
local function bouffee_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oOpacity = 170
    obj_scale(o, 2)
end

local function bouffee_boucle(o)
    o.oPosY = o.oPosY + 22
    local k = o.oTimer / 48
    obj_scale(o, 2 + 4 * k)
    o.oOpacity = math.max(0, math.floor(170 * (1 - k)))
    if o.oTimer >= 48 then obj_mark_for_deletion(o) end
end

local id_bhvBouffee = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bouffee_init, bouffee_boucle, "bhvChateauBouffee")

local function cuisine(m)
    local t = get_global_timer()
    local dedans = false
    for _, mm in ipairs(MARMITES) do
        local active = vapeur_active(mm, t)
        if active then
            if t % 3 == 0 then
                local a = math.random() * 2 * math.pi
                local r = math.random() * 180
                spawn_non_sync_object(id_bhvBouffee, E_MODEL_WHITE_PUFF, mm.x + r * math.cos(a), VAPEUR.soupe,
                    mm.z + r * math.sin(a), nil)
            end
            if (t + mm.decalage) % VAPEUR.periode == 0 then
                play_sound(SOUND_AIR_BLOW_FIRE, m.marioObj.header.gfx.cameraToObject)
            end
            local dx, dz = m.pos.x - mm.x, m.pos.z - mm.z
            if dx * dx + dz * dz < VAPEUR.rayon * VAPEUR.rayon and m.pos.y >= VAPEUR.bas and m.pos.y < VAPEUR.haut then
                dedans = true
            end
        end
    end
    if dedans then
        -- en l'air dans la vapeur : Mario est porté vers le haut (comme par le vent du jeu)
        if (m.action & ACT_FLAG_AIR) ~= 0 and m.action ~= ACT_VERTICAL_WIND and m.action ~= ACT_GROUND_POUND
            and (m.action & ACT_FLAG_ON_POLE) == 0 then
            set_mario_action(m, ACT_VERTICAL_WIND, 0)
        end
        if m.action == ACT_VERTICAL_WIND then
            m.vel.y = math.max(m.vel.y, VAPEUR.vitesse)
        end
    elseif m.action == ACT_VERTICAL_WIND then
        set_mario_action(m, ACT_FREEFALL, 0)          -- hors de la vapeur : il retombe normalement
    end
end

---------------------------------------------------------------------------
-- La Bibliothèque : le livre d'or et l'escalier de livres
---------------------------------------------------------------------------
local MUR_EST = 1800
local LIVRE_OR = { x = MUR_EST, y = 60, z = -600 }
-- (dessus, z) de chaque livre-marche (LIVRES_MARCHES du générateur)
local MARCHES = {}
for k = 0, 5 do MARCHES[k + 1] = { 200 + 180 * k, -1100 - 440 * k } end
local SORTIE = 360            -- un livre sorti dépasse du rayon de 360
local DUREE_LIVRES = 300      -- 10 secondes
local ECART = 8               -- les livres sortent (et rentrent) l'un après l'autre
local GLISSE = 12             -- un livre met 12 images à sortir

local livresT0 = nil          -- l'instant du coup sur le livre d'or (nil : livres rangés)

-- 0 : rangé dans le rayon, 1 : sorti
local function sortie_livre(k, t)
    if livresT0 == nil then return 0 end
    local e = t - livresT0
    local dehors = math.min(1, math.max(0, (e - (k - 1) * ECART) / GLISSE))
    local rentre = math.min(1, math.max(0, (e - DUREE_LIVRES - (k - 1) * ECART) / GLISSE))
    return dehors - rentre
end

local function livre_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_LIVRE_MARCHE
    o.oCollisionDistance = 700
    o.oDrawingDistance = 12000
end

local function livre_boucle(o)
    local k = o.oBehParams2ndByte
    local e = sortie_livre(k, get_global_timer())
    local x = MUR_EST + SORTIE * (1 - e)
    o.oVelX = x - o.oPosX
    o.oPosX = x
    -- rangé, le livre est tout entier derrière le rayon : on ne le dessine pas (sa tranche, posée
    -- pile sur le mur, clignotait au travers des livres peints)
    if e <= 0 then
        o.header.gfx.node.flags = o.header.gfx.node.flags | GRAPH_RENDER_INVISIBLE
    else
        o.header.gfx.node.flags = o.header.gfx.node.flags & ~GRAPH_RENDER_INVISIBLE
    end
    load_object_collision_model()
end

local id_bhvLivreMarche = hook_behavior(nil, OBJ_LIST_SURFACE, true, livre_init, livre_boucle, "bhvChateauLivreMarche")

local function livre_or_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 12000
end

local function livre_or_boucle(o)
    -- enfoncé dans le rayon tant que les livres sont sortis
    local cible = LIVRE_OR.x + ((livresT0 ~= nil) and 60 or 0)
    o.oPosX = o.oPosX + math.max(-6, math.min(6, cible - o.oPosX))
end

local id_bhvLivreOr = hook_behavior(nil, OBJ_LIST_GENACTOR, true, livre_or_init, livre_or_boucle, "bhvChateauLivreOr")

local COUPS = { [ACT_PUNCHING] = true, [ACT_MOVE_PUNCHING] = true, [ACT_JUMP_KICK] = true, [ACT_DIVE] = true,
                [ACT_SLIDE_KICK] = true, [ACT_SLIDE_KICK_SLIDE] = true }

local function livres(m)
    local t = get_global_timer()
    if livresT0 ~= nil then
        local e = t - livresT0
        if e < DUREE_LIVRES then
            if e % (e > DUREE_LIVRES - 90 and 8 or 15) == 0 then
                play_sound(e > DUREE_LIVRES - 90 and SOUND_GENERAL2_SWITCH_TICK_FAST or SOUND_GENERAL2_SWITCH_TICK_SLOW,
                    m.marioObj.header.gfx.cameraToObject)
            end
        elseif e > DUREE_LIVRES + 6 * ECART + GLISSE then
            livresT0 = nil
        end
        return
    end
    if COUPS[m.action] and MUR_EST - m.pos.x < 230 and math.abs(m.pos.z - LIVRE_OR.z) < 170
        and m.pos.y < LIVRE_OR.y + 400 then
        livresT0 = t
        play_sound(SOUND_GENERAL_OPEN_CHEST, m.marioObj.header.gfx.cameraToObject)
        djui_popup_create("Les livres sortent du rayon !", 2)
    end
end

---------------------------------------------------------------------------
-- La Bibliothèque : l'échelle roulante
---------------------------------------------------------------------------
-- Un poteau (comme les mâts du jeu) qui porte le modèle de l'échelle et roule le long du mur ouest,
-- de la mezzanine (au nord) jusqu'au plus haut rayon (au sud). Mario accroché roule avec elle.
local ECHELLE = { x = -1680, bas = 1300, haut = 2650, z0 = -3750, z1 = -1150, periode = 420 }

local function z_echelle(t)
    local k = 0.5 - 0.5 * math.cos(2 * math.pi * t / ECHELLE.periode)
    return ECHELLE.z0 + (ECHELLE.z1 - ECHELLE.z0) * k
end

local function echelle_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oInteractType = INTERACT_POLE
    o.hitboxRadius = 80
    o.hitboxHeight = ECHELLE.haut - ECHELLE.bas
    o.hitboxDownOffset = 0
    o.oIntangibleTimer = 0
    o.oDrawingDistance = 12000
end

local function echelle_boucle(o)
    o.oPosX, o.oPosY = ECHELLE.x, ECHELLE.bas
    local z = z_echelle(get_global_timer())
    o.oVelZ = z - o.oPosZ
    o.oPosZ = z
    o.oInteractStatus = 0
end

local id_bhvEchelle = hook_behavior(nil, OBJ_LIST_POLELIKE, true, echelle_init, echelle_boucle, "bhvChateauEchelle")

---------------------------------------------------------------------------

local function poser_bibliotheque()
    if obj_get_first_with_behavior_id(id_bhvLivreMarche) ~= nil then return end
    for k, mk in ipairs(MARCHES) do
        spawn_non_sync_object(id_bhvLivreMarche, E_LIVRE_MARCHE, MUR_EST + SORTIE, mk[1], mk[2], function(o)
            o.oBehParams2ndByte = k
            o.oBehParams = k << 16
        end)
    end
    spawn_non_sync_object(id_bhvLivreOr, E_LIVRE_OR, LIVRE_OR.x, LIVRE_OR.y, LIVRE_OR.z, nil)
    spawn_non_sync_object(id_bhvEchelle, E_ECHELLE, ECHELLE.x, ECHELLE.bas, z_echelle(get_global_timer()), nil)
end

---------------------------------------------------------------------------
-- La Cuisine et la Bibliothèque à taille normale (zones 6 et 7) : le mini-champignon
---------------------------------------------------------------------------
-- (valeurs de outils/generer_salle.py : CHAMPI_CUISINE, CHAMPI_BIBLIO, LIVRE_SECRET, PAN_BIBLIO)
local E_CHAMPI = smlua_model_util_get_id("mini_champignon_geo")
local E_PAN = smlua_model_util_get_id("porte_biblio_geo")
local COL_PAN = smlua_collision_util_get("porte_biblio_collision")
local CHAMPIS = { [6] = { x = 330, y = 420, z = -1730, vers = 2 }, [7] = { x = 1250, y = 20, z = -950, vers = 3 } }
local LIVRE_SECRET = { x = 1040, y = 150, z = -1250 }
local PAN = { x = 1040, y = 0, z = -800 }

local function fichier() return get_current_save_file_num() - 1 end
local function cle_secret() return "biblio_secret_" .. fichier() end
local function secret_ouvert() return mod_storage_load(cle_secret()) == "1" end

-- Le mini-champignon : il tourne sur lui-même et sautille un peu.
local function champi_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 8000
    o.oHomeY = o.oPosY
end

local function champi_boucle(o)
    o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x280) & 0xFFFF
    o.oPosY = o.oHomeY + 4 + 4 * math.sin(o.oTimer * 0.12)
    if o.oTimer % 45 == 0 then
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_SPARKLES, o.oPosX, o.oPosY + 20, o.oPosZ, nil)
    end
end

local id_bhvMiniChampi = hook_behavior(nil, OBJ_LIST_GENACTOR, true, champi_init, champi_boucle, "bhvChateauMiniChampi")

-- Le pan de bibliothèque secret : il pivote sur sa charnière (vers la salle) une fois le livre doré frappé.
local function pan_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_PAN
    o.oCollisionDistance = 900
    o.oDrawingDistance = 8000
    o.oFaceAngleYaw = secret_ouvert() and 0x4000 or 0
    o.oMoveAngleYaw = o.oFaceAngleYaw
end

local function pan_boucle(o)
    local cible = secret_ouvert() and 0x4000 or 0
    local d = math.max(-0x180, math.min(0x180, cible - o.oFaceAngleYaw))
    o.oAngleVelYaw = d
    o.oFaceAngleYaw = o.oFaceAngleYaw + d
    o.oMoveAngleYaw = o.oFaceAngleYaw
    load_object_collision_model()
end

local id_bhvPanBiblio = hook_behavior(nil, OBJ_LIST_SURFACE, true, pan_init, pan_boucle, "bhvChateauPanBiblio")

-- Le livre doré qui dépasse du rayon (le modèle du livre d'or de la grande bibliothèque, en petit).
local function livre_secret_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 8000
    obj_scale(o, 0.3)
end

local function livre_secret_boucle(o)
    local cible = LIVRE_SECRET.x + (secret_ouvert() and 15 or 0)
    o.oPosX = o.oPosX + math.max(-2, math.min(2, cible - o.oPosX))
end

local id_bhvLivreSecret = hook_behavior(nil, OBJ_LIST_GENACTOR, true, livre_secret_init, livre_secret_boucle,
    "bhvChateauLivreSecret")

local function poser_salle_normale(zone)
    local c = CHAMPIS[zone]
    if obj_get_first_with_behavior_id(id_bhvMiniChampi) == nil then
        spawn_non_sync_object(id_bhvMiniChampi, E_CHAMPI, c.x, c.y, c.z, nil)
    end
    if zone == 7 and obj_get_first_with_behavior_id(id_bhvPanBiblio) == nil then
        spawn_non_sync_object(id_bhvPanBiblio, E_PAN, PAN.x, PAN.y, PAN.z, nil)
        spawn_non_sync_object(id_bhvLivreSecret, E_LIVRE_OR, LIVRE_SECRET.x, LIVRE_SECRET.y, LIVRE_SECRET.z, nil)
    end
end

-- Un coup sur le livre doré : le pan pivote (et reste ouvert pour toujours).
local function livre_secret(m)
    if secret_ouvert() or not COUPS[m.action] then return end
    if math.abs(m.pos.x - LIVRE_SECRET.x) < 170 and math.abs(m.pos.z - LIVRE_SECRET.z) < 130
        and m.pos.y > LIVRE_SECRET.y - 220 and m.pos.y < LIVRE_SECRET.y + 60 then
        mod_storage_save(cle_secret(), "1")
        play_sound(SOUND_GENERAL_OPEN_CHEST, m.marioObj.header.gfx.cameraToObject)
        djui_popup_create("Un pan de la bibliothèque pivote...", 2)
    end
end

-- Toucher le mini-champignon : Mario rapetisse (le plongeon commun des tableaux, main.lua) et se
-- retrouve, minuscule, dans la version géante de la salle.
local function champignon(m, zone)
    if plongeon_en_cours() then return end
    local o = obj_get_first_with_behavior_id(id_bhvMiniChampi)
    if o == nil then return end
    local dx, dz = m.pos.x - o.oPosX, m.pos.z - o.oPosZ
    if dx * dx + dz * dz < 90 * 90 and m.pos.y > o.oHomeY - 100 and m.pos.y < o.oHomeY + 60 then
        local vers = CHAMPIS[zone].vers
        obj_mark_for_deletion(o)
        djui_popup_create("Mario rapetisse !", 2)
        plonger_dans(m, function() changer_zone(LEVEL_GALERIE, vers, 0x0A) end, 0x50, 0x90, 0xFF)
    end
end

-- Au retour du niveau géant (étoile, chute ou « Quitter »), Mario reprend sa taille.
local grandir = nil
local zonePrecedente = nil
local DUREE_GRANDIR = 24

local function grandir_update(m)
    if grandir == nil then return end
    grandir = grandir + 1
    local e = math.min(1, 0.1 + 0.9 * grandir / DUREE_GRANDIR)
    m.squishTimer = 0xFF
    vec3f_set(m.marioObj.header.gfx.scale, e, e, e)
    if grandir % 3 == 0 then m.particleFlags = m.particleFlags | PARTICLE_SPARKLES end
    if grandir >= DUREE_GRANDIR then
        m.squishTimer = 0
        vec3f_set(m.marioObj.header.gfx.scale, 1, 1, 1)
        grandir = nil
    end
end

hook_event(HOOK_ON_WARP, function(typeWarp, niv, zone)
    if LEVEL_GALERIE ~= nil and niv == LEVEL_GALERIE and (zone == 6 or zone == 7) and zonePrecedente == zone - 4 then
        grandir = 0
    end
end)

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    local np = gNetworkPlayers[0]
    if LEVEL_GALERIE == nil or np.currLevelNum ~= LEVEL_GALERIE then
        livresT0 = nil
        zonePrecedente = nil
        return
    end
    local zone = np.currAreaIndex
    zonePrecedente = zone
    grandir_update(m)
    if zone == 2 then
        cuisine(m)
    elseif zone == 3 then
        poser_bibliotheque()
        livres(m)
    else
        livresT0 = nil
    end
    if zone == 6 or zone == 7 then
        poser_salle_normale(zone)
        if zone == 7 then livre_secret(m) end
        champignon(m, zone)
    end
end)

-- Pour les tests (mod séparé)
_G.AileTests = {
    secret_ouvert = secret_ouvert,
    fermer_secret = function() mod_storage_save(cle_secret(), "0") end,
    champignon = function() return obj_get_first_with_behavior_id(id_bhvMiniChampi) end,
    pan = function() return obj_get_first_with_behavior_id(id_bhvPanBiblio) end,
}
