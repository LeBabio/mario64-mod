-- La suite de l'aventure : la Grand-Route (niveau 1). Voir docs/aventure_conception.md.
--
-- Ce fichier est lu après main.lua (le jeu lit les fichiers d'un mod dans l'ordre alphabétique) :
-- le niveau de la route est donc déclaré après ceux de main.lua et reçoit le numéro 58, celui
-- qu'utilisent les scripts de niveau générés (outils/aventure_route.py). Les positions utiles
-- (étoiles, quêtes, plateformes) viennent de route_donnees.lua, généré lui aussi.

---------------------------------------------------------------------------
-- Le niveau
---------------------------------------------------------------------------
-- Il emprunte le cours de la Tour de la casquette ailée : le jeu n'y range que l'étoile n°0.
COURS_ROUTE = COURSE_TOTWC
LEVEL_ROUTE = level_register("level_route_entry", COURS_ROUTE, "LA GRAND-ROUTE", "route", 28000, 0x28, 0x28, 0x28)
if LEVEL_ROUTE ~= 58 then
    log_to_console(string.format("Chateau Secret : Grand-Route au niveau %d au lieu de 58 (un autre mod décale les numéros)", LEVEL_ROUTE))
end

local D = ROUTE_DONNEES

-- Les étoiles de l'aventure : on les prend sans sortir du niveau. Le jeu les rangerait dans le cours
-- du niveau, au numéro de leur paramètre ; on les range à la place dans les places encore libres de
-- la sauvegarde (Tour de la casquette ailée 1-6, Bowser dans le ciel 1-6, Glissade de la princesse 2).
-- [index (paramètre de l'étoile)] = { cours, numéro, nom }
ETOILES_ROUTE = {
    [0]  = { COURSE_TOTWC, 1, "Le sommet du moulin" },
    [1]  = { COURSE_TOTWC, 2, "Les épis d'or du fermier" },
    [2]  = { COURSE_TOTWC, 3, "La course contre la montre" },
    [3]  = { COURSE_TOTWC, 4, "Le trésor de la cascade" },
    -- [4] (« Sous le pont suspendu ») : retirée, une pièce rouge l'a remplacée
    [5]  = { COURSE_TOTWC, 6, "La cabane dans les arbres" },
    -- [6] (« Le sommet de la tour de guet ») : retirée, l'étoile de la course apparaît à sa place
    [7]  = { COURSE_BITS, 2, "Les 8 pièces rouges de la route" },
    [8]  = { COURSE_BITS, 3, "Au-dessus de la porte du col" },
    [9]  = { COURSE_BITS, 4, "100 pièces sur la route" },
    [10] = { COURSE_BITS, 5, "Le Roi Goomba de la clairière" },
    [11] = { COURSE_BITS, 6, "Le grand pommier du Verger" },
    [12] = { COURSE_PSS, 2, "Les 8 pommes d'or du Verger" },
}
local ETOILES_ZONE = { [1] = { 0, 1, 2, 3, 5, 7, 8, 9, 10 }, [3] = { 11, 12 } }
local NB_ETOILES_ROUTE = 9

local function fichier()
    return get_current_save_file_num() - 1
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

function etoile_route_trouvee(idx)
    local e = ETOILES_ROUTE[idx]
    if e == nil then return false end
    return save_file_get_star_flags(fichier(), e[1] - 1) & (1 << e[2]) ~= 0
end

local function compter(liste)
    local n = 0
    for _, idx in ipairs(liste) do
        if etoile_route_trouvee(idx) then n = n + 1 end
    end
    return n
end

function etoiles_grand_route() return compter(ETOILES_ZONE[1]) end
function etoiles_verger() return compter(ETOILES_ZONE[3]) end

local function dans_route()
    return gNetworkPlayers[0].currLevelNum == LEVEL_ROUTE
end

-- Toutes les étoiles du niveau : sans sortie.
local COMPORTEMENTS_ETOILE = { id_bhvStar, id_bhvStarSpawnCoordinates, id_bhvSpawnedStarNoLevelExit }
local function regler_etoiles(zone)
    -- le Verger (zone 3) est un petit niveau : ses étoiles font sortir (types_niveaux.lua)
    if regle_niveau(LEVEL_ROUTE, zone, "etoile_sort") then return end
    for _, bhv in ipairs(COMPORTEMENTS_ETOILE) do
        local o = obj_get_first_with_behavior_id(bhv)
        while o ~= nil do
            o.oInteractionSubtype = o.oInteractionSubtype | INT_SUBTYPE_NO_EXIT
            -- (la couleur, dorée ou bleue : etoiles.lua)
            o = obj_get_next_with_same_behavior_id(o)
        end
    end
end

-- Quand Mario prend une étoile : le jeu coche le numéro de l'étoile dans le cours du niveau. On
-- retire ce qu'il vient de cocher et on coche la bonne place (voir ETOILES_ROUTE).
local avantEtoile = nil
hook_event(HOOK_ALLOW_INTERACT, function(m, o, typeInteraction)
    if m.playerIndex == 0 and typeInteraction == INTERACT_STAR_OR_KEY and dans_route() then
        avantEtoile = { flags = save_file_get_star_flags(fichier(), COURS_ROUTE - 1), idx = (o.oBehParams >> 24) & 0xFF }
    end
end)
hook_event(HOOK_ON_INTERACT, function(m, o, typeInteraction, valeur)
    if m.playerIndex ~= 0 or typeInteraction ~= INTERACT_STAR_OR_KEY or avantEtoile == nil then return end
    local f = fichier()
    local maintenant = save_file_get_star_flags(f, COURS_ROUTE - 1)
    local nouveaux = maintenant & ~avantEtoile.flags & 0xFF
    if nouveaux ~= 0 then save_file_remove_star_flags(f, COURS_ROUTE - 1, nouveaux) end
    local e = ETOILES_ROUTE[avantEtoile.idx]
    avantEtoile = nil
    if e == nil then return end
    save_file_set_star_flags(f, e[1] - 1, 1 << e[2])
    save_file_do_save(f, true)
    m.numStars = save_file_get_total_star_count(f, COURSE_MIN - 1, COURSE_MAX - 1)
    djui_popup_create("Étoile trouvée !\n" .. e[3], 2)
end)

---------------------------------------------------------------------------
-- Les objets mobiles : les ailes du moulin et leurs planches, le pont suspendu
---------------------------------------------------------------------------
local E_MODEL_AILES = smlua_model_util_get_id("ailes_moulin_geo")
local E_MODEL_PLANCHE = smlua_model_util_get_id("planche_moulin_geo")
local COL_PLANCHE = smlua_collision_util_get("planche_moulin_collision")
local E_MODEL_PONT = smlua_model_util_get_id("pont_suspendu_geo")
local COL_PONT = smlua_collision_util_get("pont_suspendu_collision")
local E_MODEL_EPI = smlua_model_util_get_id("epi_or_geo")
local E_MODEL_BARRIERE = smlua_model_util_get_id("barriere_portail_geo")
local COL_BARRIERE = smlua_collision_util_get("barriere_portail_collision")

local MOULIN = D.moulin
local DECALAGE_PLANCHES = -220      -- les planches passent devant les ailes (côté chemin)

-- Angle des ailes (radians) : le temps commun à tous les joueurs.
local function angle_moulin(t)
    return 2 * math.pi * (t % MOULIN.periode) / MOULIN.periode
end

local function ailes_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 30000
end
local function ailes_boucle(o)
    -- le modèle a ses ailes dans le plan y-z ; le tangage les fait tourner autour de l'axe x
    o.oFaceAnglePitch = math.floor(angle_moulin(get_global_timer()) * 32768 / math.pi) & 0xFFFF
end
local id_bhvAilesMoulin = hook_behavior(nil, OBJ_LIST_DEFAULT, true, ailes_init, ailes_boucle, "bhvRouteAilesMoulin")

local function position_planche(k, t)
    -- Le moteur tourne le modèle des ailes de -angle (tangage : (0, 0, r) va en (0, -r sin, r cos)) :
    -- l'aile k est donc à l'angle k.pi/2 - angle. Avant, les planches tournaient dans l'autre sens.
    local a = k * math.pi / 2 - angle_moulin(t)
    return MOULIN.moyeu[1] + DECALAGE_PLANCHES, MOULIN.moyeu[2] + MOULIN.rayon * math.sin(a),
           MOULIN.moyeu[3] + MOULIN.rayon * math.cos(a)
end
local function planche_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_PLANCHE
    o.oCollisionDistance = 600
    o.oDrawingDistance = 30000
end
local function planche_boucle(o)
    local x, y, z = position_planche(o.oBehParams2ndByte, get_global_timer())
    o.oVelX, o.oVelY, o.oVelZ = x - o.oPosX, y - o.oPosY, z - o.oPosZ
    o.oPosX, o.oPosY, o.oPosZ = x, y, z
    load_object_collision_model()
end
local id_bhvPlancheMoulin = hook_behavior(nil, OBJ_LIST_SURFACE, true, planche_init, planche_boucle, "bhvRoutePlancheMoulin")

-- Le pont suspendu se balance (roulis) : le jeu emporte Mario avec lui grâce à oAngleVelRoll.
local PONT = D.pont_suspendu
local function pont_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_PONT
    o.oCollisionDistance = 1200
    o.oDrawingDistance = 30000
end
local function pont_boucle(o)
    local t = get_global_timer()
    local roulis = math.floor(0x480 * math.sin(2 * math.pi * t / 160))
    o.oAngleVelRoll = roulis - o.oFaceAngleRoll
    o.oFaceAngleRoll = roulis
    o.oMoveAngleRoll = roulis
    load_object_collision_model()
end
local id_bhvPontSuspendu = hook_behavior(nil, OBJ_LIST_SURFACE, true, pont_init, pont_boucle, "bhvRoutePontSuspendu")

-- La barrière du portail, sur la route du château (tant qu'on n'a pas 30 étoiles)
local function barriere_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_BARRIERE
    o.oCollisionDistance = 600
end
local function barriere_boucle(o)
    load_object_collision_model()
end
local id_bhvBarriere = hook_behavior(nil, OBJ_LIST_SURFACE, true, barriere_init, barriere_boucle, "bhvRouteBarriere")

---------------------------------------------------------------------------
-- La quête du fermier : 5 épis d'or perdus dans les champs
---------------------------------------------------------------------------
local EPIS = { D.epi_grange, D.epi_silo, D.epi_epouvantail, D.epi_cheminee, D.epi_ecurie }
-- Un épi ramassé l'est pour toujours (carnet du mod, clé « objets », bits 0 à 4)
local function epi_trouve(i)
    return carnet_lire ~= nil and carnet_lire("objets") & (1 << (i - 1)) ~= 0
end
local function nb_epis()
    local n = 0
    for i = 1, #EPIS do if epi_trouve(i) then n = n + 1 end end
    return n
end

local function epi_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 8000
end
local function epi_boucle(o)
    o.oFaceAngleYaw = (o.oFaceAngleYaw + 0x300) & 0xFFFF
    local m = gMarioStates[0]
    local i = o.oBehParams2ndByte
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y + 80 - (o.oPosY + 80), m.pos.z - o.oPosZ
    if dx * dx + dy * dy + dz * dz < 150 * 150 then
        carnet_cocher("objets", i - 1)
        son(m, SOUND_MENU_COLLECT_SECRET)
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE, o.oPosX, o.oPosY + 80, o.oPosZ, nil)
        local n = nb_epis()
        if n < #EPIS then
            djui_popup_create(string.format("Épi d'or : %d / %d", n, #EPIS), 2)
        else
            djui_popup_create("Les 5 épis d'or !\nRapporte-les au fermier, près de sa ferme.", 3)
        end
        obj_mark_for_deletion(o)
    end
end
local id_bhvEpiOr = hook_behavior(nil, OBJ_LIST_LEVEL, true, epi_init, epi_boucle, "bhvRouteEpiOr")

-- Les donneurs d'étoiles (invisibles) : ils font apparaître l'étoile de leur quête (paramètre =
-- index de l'étoile) quand la quête est finie. oBehParams2ndByte : 1 fermier, 2 course.
local recompenses = {}      -- [index] = true : l'étoile de cette quête est due (pendant la visite)
local function donneur_init(o)
    o.oFlags = OBJ_FLAG_ACTIVE_FROM_AFAR
end
local function donneur_boucle(o)
    local idx = (o.oBehParams >> 24) & 0xFF
    if recompenses[idx] == true then
        recompenses[idx] = "donnee"
        local x, y, z = o.oHomeX, o.oHomeY, o.oHomeZ
        spawn_no_exit_star(x, y, z)
    end
end
local id_bhvDonneur = hook_behavior(nil, OBJ_LIST_DEFAULT, true, donneur_init, donneur_boucle, "bhvRouteDonneur")

local function poser_donneur(idx, depuis, vers)
    spawn_non_sync_object(id_bhvDonneur, E_MODEL_NONE, depuis[1], depuis[2], depuis[3], function(o)
        o.oBehParams = idx << 24
        o.oHomeX, o.oHomeY, o.oHomeZ = vers[1], vers[2], vers[3]
    end)
end

local function quete_fermier(m)
    if nb_epis() < #EPIS or recompenses[1] ~= nil or etoile_route_trouvee(1) then return end
    local f = D.fermier
    if (m.pos.x - f[1]) ^ 2 + (m.pos.z - f[3]) ^ 2 < 500 * 500 then
        djui_popup_create("Le fermier : Mes épis d'or ! Merci, Mario !\nTiens, voilà pour toi.", 3)
        recompenses[1] = true
    end
end

---------------------------------------------------------------------------
-- La course contre la montre : du relais au sommet de la tour de guet
---------------------------------------------------------------------------
local DUREE_COURSE = 90 * 30       -- 1 min 30
local course = nil                 -- { fin = frame } pendant la course
local immobile = 0

local function course_update(m)
    local d = D.depart_course
    if course == nil then
        if recompenses[2] ~= nil then return end
        local surDalle = (m.pos.x - d[1]) ^ 2 + (m.pos.z - d[3]) ^ 2 < 140 * 140 and m.pos.y < d[2] + 40
        if surDalle and (m.action == ACT_IDLE or m.action == ACT_PANTING) then
            immobile = immobile + 1
        else
            immobile = 0
        end
        if immobile == 45 then
            course = { fin = get_global_timer() + DUREE_COURSE }
            son(m, SOUND_GENERAL_RACE_GUN_SHOT)
            djui_popup_create("Partez ! Le sommet de la tour de guet,\nen moins de 1 min 30 !", 3)
        end
        return
    end
    local reste = course.fin - get_global_timer()
    local T = D.tour
    if m.pos.y >= T.haut - 20 and m.pos.x > T.x0 and m.pos.x < T.x1 and m.pos.z > T.z0 and m.pos.z < T.z1 then
        course = nil
        recompenses[2] = true
        son(m, SOUND_GENERAL_RACE_GUN_SHOT)
        djui_popup_create(string.format("Gagné ! Il restait %d secondes.", math.floor(reste / 30)), 3)
    elseif reste <= 0 then
        course = nil
        son(m, SOUND_MENU_CAMERA_BUZZ)
        djui_popup_create("Trop tard ! Reviens au relais pour réessayer.", 3)
    end
end

hook_event(HOOK_ON_HUD_RENDER, function()
    if course == nil or not dans_route() then return end
    local reste = math.max(0, course.fin - get_global_timer())
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_font(FONT_HUD)
    djui_hud_set_color(255, 255, 255, 255)
    local texte = string.format("%d'%02d", math.floor(reste / 1800), math.floor(reste / 30) % 60)
    djui_hud_print_text(texte, djui_hud_get_screen_width() / 2 - djui_hud_measure_text(texte) / 2, 210, 1)
end)

---------------------------------------------------------------------------
-- Le Roi Goomba de la clairière : trois vagues de Goombas, puis l'étoile
---------------------------------------------------------------------------
-- (jamais DIALOG_076, 082 ni 083 : un Toad qui dit ces bulles-là donne une étoile du château)
local DIALOGUES = {
    { DIALOG_137, "Defi du relais ! Tiens-toi\nsur la dalle au fanion, sans\nbouger : le chrono part.\nRejoins le sommet de la\ntour de guet en moins de\n1 min 30, et l'etoile est\na toi !" },
    { DIALOG_133, "J'ai perdu mes 5 epis d'or\ndans les champs ! Un sur le\ntoit de la grange, un dans\nle silo, un sous\nl'epouvantail... et les\nautres ? Rapporte-les moi !" },
    { DIALOG_134, "Attention, les gorges sont\nprofondes : on ne remonte\npas du torrent ! On dit\nqu'une grotte se cache\nderriere la cascade, a\nl'est. Une vieille\nplanche y descend." },
    { DIALOG_135, "Le col monte en lacets\njusqu'a Bourg-Champignon.\nGare aux Thwomps ! La\ngrande porte est ouverte :\nle bourg t'attend. Et une\netoile brille tout en haut." },
    { DIALOG_136, "Bienvenue au Champignon\nDore ! Ce tableau ? C'est\nle Verger Volant. On dit\nque ceux qui sautent dedans\nreviennent les poches\npleines de pommes d'or !" },
}

local VAGUES = {
    { message = "La garde du Roi Goomba !", petits = 6, gros = 0 },
    { message = "Les gardes géants arrivent !", petits = 4, gros = 2 },
    { message = "LE ROI GOOMBA EN PERSONNE !", petits = 4, gros = 0, roi = true },
}
local ECHELLE_ROI = 5.0
local bataille = nil       -- { vague = n, pause = frames } pendant la visite

local function goombas_clairiere()
    local c = D.clairiere
    local n = 0
    local o = obj_get_first_with_behavior_id(id_bhvGoomba)
    while o ~= nil do
        if (o.oPosX - c[1]) ^ 2 + (o.oPosZ - c[3]) ^ 2 < 1800 * 1800 then n = n + 1 end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return n
end

local function goomba(x, z, taille, roi)
    spawn_non_sync_object(id_bhvGoomba, E_MODEL_GOOMBA, x, D.clairiere[2], z, function(o)
        o.oBehParams = taille << 16
        o.oBehParams2ndByte = taille
        if roi then o.oHomeY = -12345 end      -- marque du roi (le Goomba n'utilise pas oHomeY)
    end)
end

local function lancer_vague(m, v)
    local c, V = D.clairiere, VAGUES[v]
    djui_popup_create(V.message, 2)
    son(m, SOUND_OBJ_GOOMBA_ALERT)
    local total = V.petits + V.gros
    for k = 0, total - 1 do
        local a = k / total * 2 * math.pi
        goomba(c[1] + 800 * math.sin(a), c[3] + 800 * math.cos(a), k < V.gros and GOOMBA_SIZE_HUGE or GOOMBA_SIZE_REGULAR)
    end
    if V.roi then goomba(c[1], c[3], GOOMBA_SIZE_HUGE, true) end
end

local function clairiere(m)
    local c = D.clairiere
    -- le roi est plus gros qu'un Goomba géant (le jeu remet l'échelle à chaque image)
    local o = obj_get_first_with_behavior_id(id_bhvGoomba)
    while o ~= nil do
        if o.oHomeY == -12345 then o.oGoombaScale = ECHELLE_ROI end
        o = obj_get_next_with_same_behavior_id(o)
    end
    if bataille == nil then
        if recompenses[10] ~= nil then return end
        if (m.pos.x - c[1]) ^ 2 + (m.pos.z - c[3]) ^ 2 < 1300 * 1300 and m.pos.y < c[2] + 300 then
            bataille = { vague = 1, pause = 0 }
            lancer_vague(m, 1)
        end
        return
    end
    -- Mario s'en va (loin de la clairière) : la bataille s'arrête, et repartira à son retour
    if (m.pos.x - c[1]) ^ 2 + (m.pos.z - c[3]) ^ 2 > 3000 * 3000 then
        local g = obj_get_first_with_behavior_id(id_bhvGoomba)
        while g ~= nil do
            local suivant = obj_get_next_with_same_behavior_id(g)
            if (g.oPosX - c[1]) ^ 2 + (g.oPosZ - c[3]) ^ 2 < 1800 * 1800 then obj_mark_for_deletion(g) end
            g = suivant
        end
        bataille = nil
        djui_popup_create("Le Roi Goomba attendra ton retour...", 2)
        return
    end
    if goombas_clairiere() > 0 then return end
    bataille.pause = bataille.pause + 1
    if bataille.pause < 60 then return end
    bataille.pause = 0
    if bataille.vague < #VAGUES then
        bataille.vague = bataille.vague + 1
        lancer_vague(m, bataille.vague)
    else
        bataille = nil
        recompenses[10] = true
        son(m, SOUND_GENERAL_RACE_GUN_SHOT)
        djui_popup_create("Le Roi Goomba est vaincu !", 2)
        -- l'étoile vient d'un donneur (spawn_no_exit_star prend son index dans l'objet qui l'appelle)
        poser_donneur(10, { c[1], c[2] + 600, c[3] }, D.etoile_clairiere)
    end
end

local dialoguesRoute = false
local BULLE_ETOILE = gBehaviorValues.ShowStarDialog
local BULLE_PALIERS = gBehaviorValues.ShowStarMilestones
local function dialogues_route(dedans)
    if dedans and not dialoguesRoute then
        dialoguesRoute = true
        -- pas de bulle « Wow! Another Power Star! / sauvegarder ? » : on sauvegarde à chaque étoile
        gBehaviorValues.ShowStarDialog = 0
        -- ni les bulles de paliers du château (« la grande porte s'ouvre… ») : elles viendront au château
        gBehaviorValues.ShowStarMilestones = 0
        for _, d in ipairs(DIALOGUES) do
            smlua_text_utils_dialog_replace(d[1], 1, 6, 95, 200, d[2])
        end
    elseif not dedans and dialoguesRoute then
        dialoguesRoute = false
        gBehaviorValues.ShowStarDialog = BULLE_ETOILE
        gBehaviorValues.ShowStarMilestones = BULLE_PALIERS
        for _, d in ipairs(DIALOGUES) do
            smlua_text_utils_dialog_restore(d[1])
        end
    end
end

---------------------------------------------------------------------------
-- Panneaux, passages, tableau de l'auberge, champignons rebondissants
---------------------------------------------------------------------------
local PANNEAUX = {
    { D.panneau_relais, "LA GRAND-ROUTE\nBourg-Champignon : tout droit, vers le nord.\nAu sud, le portail ramène au château." },
    { D.panneau_ferme, "FERME DES ÉPIS\nLe moulin, la grange et le silo : propriété privée !" },
    { D.panneau_gorges, "LES GORGES\nNe vous penchez pas. Le pont suspendu est à l'ouest." },
    { D.panneau_foret, "FORÊT DES MURMURES\nChampignons sauteurs. À l'est, la clairière du Roi Goomba." },
    { D.panneau_porte, "BOURG-CHAMPIGNON\nEntrez par la grande porte.\nBienvenue au bourg !" },
}
local panneauLu = nil
-- Le torrent des gorges : le courant emporte Mario vers l'est, dans le tunnel noir, qui le
-- recrache au relais (on ne remonte pas des gorges).
local torrent = 0
local function torrent_update(m)
    local T = D.torrent
    if torrent > 0 then
        torrent = torrent + 1
        vec3f_set(m.vel, 0, 0, 0)
        if torrent == 22 then
            -- Mario ressort de la source, dans l'eau, sous son arche, tourné vers l'aval (ouest)
            vec3f_set(m.pos, T.retour[1], T.retour[2], T.retour[3])
            m.faceAngle.y = -0x4000
            m.health = 0x880
            set_mario_action(m, ACT_WATER_IDLE, 0)
            reset_camera(m.area.camera)
            play_transition(WARP_TRANSITION_FADE_FROM_COLOR, 20, 0, 0, 0)
            djui_popup_create("Le torrent t'a ramené à la source de la rivière.", 2)
        elseif torrent > 40 then
            torrent = 0
        end
        return
    end
    if m.pos.z < T.zn or m.pos.z > T.zs or m.pos.y > T.y + 60 then return end
    m.pos.x = m.pos.x + 30
    if m.pos.x > T.x_fin then
        torrent = 1
        set_mario_action(m, ACT_DISAPPEARED, 0)
        play_transition(WARP_TRANSITION_FADE_INTO_COLOR, 20, 0, 0, 0)
        son(m, SOUND_ACTION_UNKNOWN430)
    end
end

-- La grotte de la cascade est sous le lit de la rivière : pour le moteur, l'eau d'une boîte
-- descend jusqu'en bas, Mario y nageait et remontait à travers la roche jusqu'à la rivière.
-- Sous le lit, il n'y a donc plus que l'eau du bassin de la grotte.
hook_event(HOOK_ON_FIND_WATER_LEVEL, function(x, z, niveau)
    local np = gNetworkPlayers[0]
    if np.currLevelNum ~= LEVEL_ROUTE or np.currAreaIndex ~= 1 then return nil end
    local G = D.grotte_eau
    if G == nil or gMarioStates[0].pos.y > G.y_max then return nil end
    local c = G.zone
    if x < c[1] or x > c[2] or z < c[3] or z > c[4] then return nil end
    local b = G.bassin
    if x > b[1] and x < b[2] and z > b[3] and z < b[4] then return G.bassin_y end
    return gLevelValues.floorLowerLimit
end)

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

local function rebonds(m, precedente)
    if m.floor == nil or m.floor.type ~= SURFACE_NOISE_DEFAULT then return end
    if m.pos.y > m.floorHeight + 4 then return end
    local groupe = m.action & ACT_GROUP_MASK
    if groupe ~= ACT_GROUP_MOVING and groupe ~= ACT_GROUP_STATIONARY then return end
    if (m.action & ACT_FLAG_INTANGIBLE) ~= 0 then return end
    local fort = precedente == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND
    set_mario_action(m, ACT_TRIPLE_JUMP, 0)
    -- hauteur ≈ v² / 8 : 108 -> ~1 450, 135 (après une attaque au sol) -> ~2 280
    m.vel.y = fort and 135 or 108
    son(m, SOUND_GENERAL_BOING1)
end

local function devant_verger(m)
    local tb = D.tableau_verger
    local devant = m.pos.z - tb.mur
    return devant > -20 and devant < 70 and math.abs(m.pos.x - tb.centre) < 180 and m.pos.y + 150 > tb.bas
        and m.pos.y < tb.haut and (m.action & ACT_FLAG_AIR) ~= 0                   -- on saute dedans
end
table.insert(TABLEAUX_DEVANT, function(m)
    local np = gNetworkPlayers[0]
    return np.currLevelNum == LEVEL_ROUTE and np.currAreaIndex == 2 and devant_verger(m)
end)
local function tableau_verger(m)
    if devant_verger(m) then
        plonger_dans(m, function() warp_to_warpnode(LEVEL_ROUTE, 3, 0, 0x0A) end)
    end
end

ETOILES_PORTAIL_ROUTE = 0      -- (ouvert : seules la Grande Galerie, la cour et la mairie demandent des étoiles)

local passage = 0
local function passages(m, niv, zone)
    if passage > 0 then passage = passage - 1 return end
    if niv == LEVEL_ROUTE and zone == 1 then
        -- l'arche du sud : retour sur la route du château
        if m.pos.z > D.portail_sud[2] - 40 and math.abs(m.pos.x) < 300 and m.pos.y < 700 then
            passage = 60
            warp_to_warpnode(LEVEL_ANNEXES, 4, 0, 0x22)
        end
        -- la grande porte du col : on entre dans Bourg-Champignon (village.lua)
        local pv = D.porte_village
        if LEVEL_VILLAGE ~= nil and m.pos.z < pv[3] - 120 and math.abs(m.pos.x) < 400 and m.pos.y < pv[2] + 700 then
            passage = 60
            warp_to_warpnode(LEVEL_VILLAGE, 1, 0, 0x0A)
        end
    elseif niv == LEVEL_ANNEXES and zone == 4 then
        -- le tunnel au bout de la tranchée (entrée en z = -9000, voir generer_salle.route)
        if m.pos.z < -9150 and m.pos.z > -9700 and math.abs(m.pos.x) < 220 and m.pos.y < 560 then
            passage = 60
            warp_to_warpnode(LEVEL_ROUTE, 1, 0, 0x0A)
        end
    end
end

-- La barrière du portail du château, et les objets mobiles de la route : posés à l'arrivée
local function poser_objets(niv, zone)
    if niv == LEVEL_ANNEXES and zone == 4 then
        local o = obj_get_first_with_behavior_id(id_bhvBarriere)
        local ferme = gMarioStates[0].numStars < ETOILES_PORTAIL_ROUTE   -- comme les portes à étoiles du jeu
        if ferme and o == nil then
            spawn_non_sync_object(id_bhvBarriere, E_MODEL_BARRIERE, 0, 0, -8920, nil)
        elseif not ferme and o ~= nil then
            obj_mark_for_deletion(o)
        end
        return
    end
    if niv ~= LEVEL_ROUTE or zone ~= 1 then return end
    if obj_get_first_with_behavior_id(id_bhvAilesMoulin) == nil then
        spawn_non_sync_object(id_bhvAilesMoulin, E_MODEL_AILES, MOULIN.moyeu[1], MOULIN.moyeu[2], MOULIN.moyeu[3], nil)
        for k = 0, 3 do
            local x, y, z = position_planche(k, get_global_timer())
            spawn_non_sync_object(id_bhvPlancheMoulin, E_MODEL_PLANCHE, x, y, z, function(o)
                o.oBehParams2ndByte = k
                o.oBehParams = k << 16
            end)
        end
        spawn_non_sync_object(id_bhvPontSuspendu, E_MODEL_PONT, PONT[1], 0, PONT[3], nil)
        for i, p in ipairs(EPIS) do
            if not epi_trouve(i) then
                spawn_non_sync_object(id_bhvEpiOr, E_MODEL_EPI, p[1], p[2], p[3], function(o)
                    o.oBehParams2ndByte = i
                    o.oBehParams = i << 16
                end)
            end
        end
        local f = D.fermier
        poser_donneur(1, { f[1], f[2] + 200, f[3] }, { f[1] + 250, f[2] + 250, f[3] })
        -- l'étoile de la course apparaît au milieu du sommet de la tour
        local a = D.etoile_tour
        poser_donneur(2, { a[1], a[2] + 300, a[3] }, { a[1], a[2], a[3] })
    end
end

-- L'étoile des 100 pièces (le jeu ne la donne que dans les 15 niveaux principaux)
local etoile100 = false
local function cent_pieces(m)
    if not etoile100 and m.numCoins >= 100 then
        etoile100 = true
        bhv_spawn_star_no_level_exit(m.marioObj, 9, true)
    end
end

local function annoncer(zone)
    if zone == 1 then
        djui_popup_create(string.format("La Grand-Route\n%d / %d étoiles", etoiles_grand_route(), NB_ETOILES_ROUTE), 3)
    elseif zone == 2 then
        djui_popup_create("Auberge « Au Champignon Doré »", 2)
    elseif zone == 3 then
        djui_popup_create(string.format("Le Verger Volant\n%d / 2 étoiles", etoiles_verger()), 3)
    end
end

---------------------------------------------------------------------------
-- Boucle
---------------------------------------------------------------------------
local lieu = { 0, 0 }
local actionPrecedente = 0

hook_event(HOOK_ON_WARP, function()
    local m = gMarioStates[0]
    -- Après une mort dans la route, on repart du relais : la vie revient (sinon elle resterait vide).
    if dans_route() and m.health < 0x100 then m.health = 0x880 end
    -- Un warp (chute, porte de l'auberge, Verger...) efface la garde du Roi Goomba et son étoile si
    -- elle n'était pas prise : la bataille repart de zéro quand on revient dans la clairière.
    bataille = nil
    if recompenses[10] ~= nil then recompenses[10] = nil end
end)

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or plongeon_en_cours() then return end
    local np = gNetworkPlayers[0]
    local niv, zone = np.currLevelNum, np.currAreaIndex
    local route = niv == LEVEL_ROUTE
    if niv ~= lieu[1] or zone ~= lieu[2] then
        if niv ~= lieu[1] and route then
            -- nouvelle visite : les pièces et les défis repartent de zéro (les épis d'or ramassés restent)
            recompenses, etoile100, course, bataille = {}, false, nil, nil
        end
        lieu = { niv, zone }
        if route then annoncer(zone) end
        if route and m.health < 0x100 then m.health = 0x880 end
    end
    -- La Grand-Route est rangée dans le cours de la tour de la casquette ailée : le jeu y donne
    -- la casquette ailée à l'arrivée, et aussi quand on recommence le niveau (même lieu). Il n'y a pas
    -- de casquette ailée dans la Grand-Route : on la retire dès qu'elle apparaît (et sa musique).
    if route and (m.flags & MARIO_WING_CAP) ~= 0 then
        m.flags = m.flags & ~MARIO_WING_CAP
        m.capTimer = 0
        stop_cap_music()
    end
    dialogues_route(route)
    poser_objets(niv, zone)
    passages(m, niv, zone)
    if not route then
        course = nil
        actionPrecedente = m.action
        return
    end
    regler_etoiles(zone)
    cent_pieces(m)
    rebonds(m, actionPrecedente)
    if zone == 1 then
        panneaux(m)
        quete_fermier(m)
        course_update(m)
        clairiere(m)
        torrent_update(m)
    elseif zone == 2 then
        tableau_verger(m)
    end
    actionPrecedente = m.action
end)
