-- name: Chateau Secret
-- description: Agrandit le château d'origine : une salle secrète, une nouvelle aile (Grande Galerie, salle de lave, arène, labyrinthe, Tour) et deux nouveaux niveaux dans les tableaux de la Grande Galerie (les Îles du ciel, le Glacier). 12 nouvelles étoiles.\n\nCommandes : /secret pos, /secret go, /aile 1-5, /niveau iles|glacier

---------------------------------------------------------------------------
-- Réglages
---------------------------------------------------------------------------

-- Endroit secret dans le hall du château (zone 1 du niveau LEVEL_CASTLE).
local SECRET_X      = -1024    -- sur l'emblème au sol, au centre du hall
local SECRET_Z      = 717
local SECRET_RAYON  = 250
local NB_FRAPPES    = 3
local DELAI_FRAPPES = 150   -- frames (30 par seconde)

-- Étoiles de la salle secrète : bits 5 et 6 des étoiles secrètes du château.
local ETOILE_BALCON = 5
local ETOILE_ROUGES = 6

-- Nouvelles portes du hall, posées sur les deux murs diagonaux près de l'entrée.
-- x, z : charnière de la porte ; angle : orientation (en degrés), porte tournée vers le hall.
-- zone : salle de la Grande Galerie où mène la porte ; etoiles : étoiles nécessaires.
local PORTES_HALL = {
    { nom = "la Grande Galerie", x = -2056, z = 994, angle = 135, modele = E_MODEL_CASTLE_CASTLE_DOOR, etoiles = 0,  zone = 1 },
    { nom = "la Tour",           x = 118,   z = 885, angle = 225, modele = E_MODEL_CASTLE_METAL_DOOR,  etoiles = 10, zone = 5 },
}

-- Portes verrouillées à l'intérieur de la galerie : [zone][noeud] = étoiles nécessaires.
local PORTES_GALERIE = {
    [1] = { [0x0B] = 1, [0x0D] = 3 },
}

-- Salles de la galerie : nom affiché et étoile (bit du cours « Aquarium secret »).
local SALLES = {
    [1] = { nom = "Grande Galerie" },
    [2] = { nom = "Salle de lave",          etoile = 1 },
    [3] = { nom = "Arène des Goombas",      etoile = 2 },
    [4] = { nom = "Labyrinthe aux secrets", etoile = 3 },
    [5] = { nom = "La Tour",                etoile = 4 },
}

-- Nouveaux niveaux, dans les tableaux de la Grande Galerie (zone 1). On saute dans le tableau.
-- mur : x du mur ; centre : z du milieu du tableau ; bas/haut : hauteur de l'image ; etoiles : étoiles
-- nécessaires ; bits : étoiles du niveau dans son cours (le jeu d'origine n'y utilise que le bit 0).
local TABLEAUX = {
    { nom = "Les Îles du ciel", cle = "iles",    mur = -900, sens = 1,  centre = -750, bas = 220, haut = 580, etoiles = 0 },
    { nom = "Le Glacier",       cle = "glacier", mur = 900,  sens = -1, centre = -750, bas = 220, haut = 580, etoiles = 2 },
}
local DEMI_LARGEUR_TABLEAU = 180

-- Noeud de warp du château réutilisé par les nouvelles portes (redirigé plus bas).
local NOEUD_HALL = 0x20

---------------------------------------------------------------------------
-- Déclaration des niveaux (dossiers dans levels/)
---------------------------------------------------------------------------

LEVEL_SALLE_SECRETE = level_register("level_salle_secrete_entry", COURSE_NONE,
    "SALLE SECRETE", "secret", 20000, 0x28, 0x28, 0x28)

-- La galerie utilise le numéro de cours de l'Aquarium secret : le jeu d'origine
-- n'y utilise que l'étoile n°0, les n°1 à 4 sont donc libres et comptent dans le total.
LEVEL_GALERIE = level_register("level_galerie_entry", COURSE_SA,
    "GRANDE GALERIE", "galerie", 20000, 0x28, 0x28, 0x28)

-- Les niveaux des tableaux empruntent les cours des casquettes Vanish et Metal : le jeu
-- d'origine n'y utilise que l'étoile n°0, les n°1 à 3 sont libres et comptent dans le total.
LEVEL_ILES = level_register("level_iles_entry", COURSE_VCUTM,
    "LES ILES DU CIEL", "iles", 28000, 0x08, 0x08, 0x08)
LEVEL_GLACIER = level_register("level_glacier_entry", COURSE_COTMC,
    "LE GLACIER", "glacier", 28000, 0x08, 0x08, 0x08)

TABLEAUX[1].niveau, TABLEAUX[1].cours = LEVEL_ILES, COURSE_VCUTM
TABLEAUX[2].niveau, TABLEAUX[2].cours = LEVEL_GLACIER, COURSE_COTMC

---------------------------------------------------------------------------
-- Outils
---------------------------------------------------------------------------

local function angle_sm64(degres)
    local a = math.floor(degres * 65536 / 360 + 0.5) % 65536
    if a >= 32768 then a = a - 65536 end
    return a
end

local function niveau_actuel()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

local function dans_le_hall()
    local niv, zone = niveau_actuel()
    return niv == LEVEL_CASTLE and zone == 1
end

local function fichier()
    return get_current_save_file_num() - 1
end

local function a_le_bit(flags, bit)
    return flags & (1 << bit) ~= 0
end

local function etoiles_salle_secrete()
    local flags = save_file_get_star_flags(fichier(), -1)
    local n = 0
    if a_le_bit(flags, ETOILE_BALCON) then n = n + 1 end
    if a_le_bit(flags, ETOILE_ROUGES) then n = n + 1 end
    return n
end

local function etoiles_galerie()
    local flags = save_file_get_star_flags(fichier(), COURSE_SA - 1)
    local n = 0
    for _, s in pairs(SALLES) do
        if s.etoile and a_le_bit(flags, s.etoile) then n = n + 1 end
    end
    return n
end

local function etoiles_tableau(tb)
    local flags = save_file_get_star_flags(fichier(), tb.cours - 1)
    local n = 0
    for bit = 1, 3 do
        if a_le_bit(flags, bit) then n = n + 1 end
    end
    return n
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

---------------------------------------------------------------------------
-- Les portes du hall
---------------------------------------------------------------------------

local function porte_du_hall(o)
    if o == nil then return nil end
    for _, p in ipairs(PORTES_HALL) do
        if math.abs(o.oPosX - p.x) < 2 and math.abs(o.oPosZ - p.z) < 2 then
            return p
        end
    end
    return nil
end

local function porte_existe(p)
    local o = obj_get_first_with_behavior_id(id_bhvDoorWarp)
    while o ~= nil do
        if porte_du_hall(o) == p then return true end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return false
end

local function poser_portes_du_hall()
    for _, p in ipairs(PORTES_HALL) do
        if not porte_existe(p) then
            local yaw = angle_sm64(p.angle)
            spawn_non_sync_object(id_bhvDoorWarp, p.modele, p.x, 0, p.z, function(o)
                o.oFaceAngleYaw = yaw
                o.oMoveAngleYaw = yaw
                o.oBehParams = NOEUD_HALL << 16
                o.oBehParams2ndByte = NOEUD_HALL
            end)
        end
    end
end

-- Place Mario face au hall, juste devant une porte.
local function placer_devant(m, p)
    local s, c = math.sin(math.rad(p.angle)), math.cos(math.rad(p.angle))
    local cx, cz = p.x + 77 * c, p.z - 77 * s      -- milieu de la porte
    m.pos.x = cx + 220 * s
    m.pos.y = 0
    m.pos.z = cz + 220 * c
    vec3f_set(m.vel, 0, 0, 0)
    m.forwardVel = 0
    m.faceAngle.y = angle_sm64(p.angle)
    set_mario_action(m, ACT_IDLE, 0)
    if m.area ~= nil and m.area.camera ~= nil then
        reset_camera(m.area.camera)
    end
end

---------------------------------------------------------------------------
-- Redirection des warps
---------------------------------------------------------------------------

local retour = nil        -- porte du hall devant laquelle replacer Mario
local attenteRetour = 0

-- Les scripts de niveau désignent nos niveaux par leur numéro attendu (voir NUMEROS dans
-- outils/generer_salle.py). Si un autre mod a décalé les numéros, on corrige ici.
local NUMEROS_PREVUS = { [50] = LEVEL_SALLE_SECRETE, [51] = LEVEL_GALERIE, [52] = LEVEL_ILES, [53] = LEVEL_GLACIER }
for prevu, reel in pairs(NUMEROS_PREVUS) do
    if prevu ~= reel then
        log_to_console(string.format("Chateau Secret : niveau %d attendu, %d obtenu (corrige automatiquement)", prevu, reel))
    end
end

local function before_warp(destLevel, destArea, destWarpNode, arg)
    local niv, zone = niveau_actuel()

    -- Sortie d'un niveau des tableaux (étoile ou chute) vers la Grande Galerie. Un warp normal ne
    -- sait pas charger un niveau de mod : on passe par DynOS, et le warp normal devient un simple
    -- déplacement sur place (DynOS l'annule en prenant la main).
    if (niv == LEVEL_ILES or niv == LEVEL_GLACIER) and (destLevel == 51 or destLevel == LEVEL_GALERIE) then
        warp_to_warpnode(LEVEL_GALERIE, destArea, 0, destWarpNode)
        return { destLevel = niv, destArea = zone, destWarpNode = 0x0A }
    end

    -- Passage vers un de nos niveaux, dont le numéro a été décalé par un autre mod.
    local reel = NUMEROS_PREVUS[destLevel]
    if reel ~= nil and reel ~= destLevel and (niv == reel or niv == LEVEL_GALERIE or niv == LEVEL_ILES or niv == LEVEL_GLACIER) then
        return { destLevel = reel, destArea = destArea, destWarpNode = destWarpNode }
    end

    -- Sortie de la galerie vers le hall : on retient la porte d'où l'on revient.
    if niv == LEVEL_GALERIE and destLevel == LEVEL_CASTLE and destWarpNode == NOEUD_HALL then
        for _, p in ipairs(PORTES_HALL) do
            if p.zone == zone then
                retour = p
                attenteRetour = 2
            end
        end
    end
    return nil
end

hook_event(HOOK_BEFORE_WARP, before_warp)

---------------------------------------------------------------------------
-- Portes verrouillées par des étoiles
---------------------------------------------------------------------------

local delaiMessage = 0

local function etoiles_requises(o)
    local niv, zone = niveau_actuel()
    if niv == LEVEL_CASTLE then
        local p = porte_du_hall(o)
        return p and p.etoiles or 0
    elseif niv == LEVEL_GALERIE then
        local t = PORTES_GALERIE[zone]
        return t and t[o.oBehParams2ndByte] or 0
    end
    return 0
end

-- Ouverture d'une porte du hall. Ces portes sont posées contre un mur plein : l'animation
-- normale (Mario pousse la porte et avance à travers) le ferait sortir du château. On joue
-- donc nous-mêmes la séquence : la porte s'ouvre, l'écran se ferme, puis le warp.
local ouverture = nil

local function allow_interact(m, o, interactType)
    if m.playerIndex ~= 0 or interactType ~= INTERACT_WARP_DOOR then return true end
    local requis = etoiles_requises(o)
    if requis > 0 and m.numStars < requis then
        if delaiMessage == 0 then
            djui_popup_create(string.format("Cette porte est scellée.\nIl faut %d étoile%s.", requis, requis > 1 and "s" or ""), 2)
            son(m, SOUND_MENU_CAMERA_BUZZ)
            delaiMessage = 150
        end
        return false
    end
    local niv = niveau_actuel()
    local p = (niv == LEVEL_CASTLE) and porte_du_hall(o) or nil
    if p ~= nil then
        if ouverture == nil then
            ouverture = { porte = p, obj = o, t = 0 }
            o.oInteractStatus = o.oInteractStatus | 0x20000   -- animation d'ouverture du jeu
        end
        return false
    end
    return true
end

local function animer_ouverture(m)
    local ov = ouverture
    ov.t = ov.t + 1
    m.forwardVel = 0
    vec3f_set(m.vel, 0, 0, 0)
    m.faceAngle.y = angle_sm64(ov.porte.angle + 180)     -- face à la porte
    if m.action ~= ACT_WAITING_FOR_DIALOG then
        set_mario_action(m, ACT_WAITING_FOR_DIALOG, 0)
    end
    if ov.t == 14 then
        play_transition(WARP_TRANSITION_FADE_INTO_CIRCLE, 16, 0, 0, 0)
    elseif ov.t == 32 then
        -- Un niveau de mod ne s'atteint depuis un autre niveau que par DynOS :
        -- Mario ressort par la porte d'arrivée (noeud 0x0A, tournée vers la salle).
        warp_to_warpnode(LEVEL_GALERIE, ov.porte.zone, 0, 0x0A)
    elseif ov.t > 90 then
        ouverture = nil   -- sécurité si le warp n'a pas eu lieu
        set_mario_action(m, ACT_IDLE, 0)
    end
end

hook_event(HOOK_ALLOW_INTERACT, allow_interact)

---------------------------------------------------------------------------
-- Les tableaux de la Grande Galerie
---------------------------------------------------------------------------

local plongeon = nil   -- { tableau, t } pendant l'entrée dans un tableau

local function tableau_touche(m)
    for _, tb in ipairs(TABLEAUX) do
        local devant = (m.pos.x - tb.mur) * tb.sens        -- distance au mur, côté salle
        if devant > -20 and devant < 70
            and math.abs(m.pos.z - tb.centre) < DEMI_LARGEUR_TABLEAU
            and m.pos.y + 150 > tb.bas and m.pos.y < tb.haut then
            return tb
        end
    end
    return nil
end

local function tableaux(m)
    if plongeon ~= nil then
        plongeon.t = plongeon.t + 1
        vec3f_set(m.vel, 0, 0, 0)
        m.forwardVel = 0
        if plongeon.t == 24 then
            warp_to_warpnode(plongeon.tableau.niveau, 1, 0, 0x0A)
        elseif plongeon.t > 90 then
            plongeon = nil
            set_mario_action(m, ACT_IDLE, 0)
        end
        return
    end
    local tb = tableau_touche(m)
    if tb == nil then return end
    if m.numStars < tb.etoiles then
        if delaiMessage == 0 then
            djui_popup_create(string.format("%s\nIl faut %d étoile%s pour entrer.", tb.nom, tb.etoiles, tb.etoiles > 1 and "s" or ""), 2)
            son(m, SOUND_MENU_CAMERA_BUZZ)
            delaiMessage = 150
        end
        return
    end
    plongeon = { tableau = tb, t = 0 }
    son(m, SOUND_MENU_STAR_SOUND)
    set_mario_action(m, ACT_DISAPPEARED, 0)
    play_transition(WARP_TRANSITION_FADE_INTO_COLOR, 20, 0xFF, 0xFF, 0xFF)
end

---------------------------------------------------------------------------
-- Boucle principale
---------------------------------------------------------------------------

local frappes, minuteur, actionPrecedente = 0, 0, 0
local scintillement, verifPortes = 0, 0
local dernierNiveau, derniereZone = -1, -1

local function secret_du_hall(m)
    if minuteur > 0 then
        minuteur = minuteur - 1
        if minuteur == 0 then frappes = 0 end
    end

    if m.action == ACT_GROUND_POUND_LAND and actionPrecedente ~= ACT_GROUND_POUND_LAND then
        local dx, dz = m.pos.x - SECRET_X, m.pos.z - SECRET_Z
        if dx * dx + dz * dz <= SECRET_RAYON * SECRET_RAYON then
            frappes = frappes + 1
            minuteur = DELAI_FRAPPES
            if frappes < NB_FRAPPES then
                son(m, SOUND_GENERAL_SHORT_STAR)
            else
                frappes = 0
                son(m, SOUND_MENU_COLLECT_SECRET)
                warp_to_level(LEVEL_SALLE_SECRETE, 1, 0)
            end
        else
            frappes = 0
        end
    end

    scintillement = scintillement + 1
    if scintillement >= 90 and etoiles_salle_secrete() < 2 then
        scintillement = 0
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE,
            SECRET_X + math.random(-120, 120), m.floorHeight + 20, SECRET_Z + math.random(-120, 120), nil)
    end
end

local function annoncer_salle(niv, zone)
    if niv == LEVEL_SALLE_SECRETE then
        djui_popup_create("Salle secrète\n" .. etoiles_salle_secrete() .. " / 2 étoiles trouvées", 2)
    elseif niv == LEVEL_ILES or niv == LEVEL_GLACIER then
        for _, tb in ipairs(TABLEAUX) do
            if tb.niveau == niv then
                djui_popup_create(tb.nom .. "\n" .. etoiles_tableau(tb) .. " / 3 étoiles trouvées", 2)
            end
        end
    elseif niv == LEVEL_GALERIE and SALLES[zone] ~= nil then
        local s = SALLES[zone]
        local texte = s.nom
        if s.etoile then
            local trouvee = a_le_bit(save_file_get_star_flags(fichier(), COURSE_SA - 1), s.etoile)
            texte = texte .. (trouvee and "\nÉtoile trouvée !" or "\nUne étoile se cache ici...")
        else
            texte = texte .. "\n" .. etoiles_galerie() .. " / 4 étoiles de l'aile trouvées"
        end
        djui_popup_create(texte, 2)
    end
end

local function mario_update(m)
    if m.playerIndex ~= 0 then return end
    if delaiMessage > 0 then delaiMessage = delaiMessage - 1 end

    local niv, zone = niveau_actuel()
    if niv ~= dernierNiveau or zone ~= derniereZone then
        dernierNiveau, derniereZone = niv, zone
        verifPortes = 0
        annoncer_salle(niv, zone)
    end

    if niv == LEVEL_GALERIE and zone == 1 then
        tableaux(m)
    else
        plongeon = nil
    end

    if ouverture ~= nil then
        if dans_le_hall() then
            animer_ouverture(m)
            actionPrecedente = m.action
            return
        end
        ouverture = nil
    end

    if dans_le_hall() then
        -- (Re)pose les portes du hall si besoin (au chargement et toutes les secondes).
        if verifPortes <= 0 then
            poser_portes_du_hall()
            verifPortes = 30
        end
        verifPortes = verifPortes - 1

        -- Retour depuis la galerie : Mario réapparaît devant la bonne porte.
        if retour ~= nil then
            if attenteRetour > 0 then
                attenteRetour = attenteRetour - 1
            else
                placer_devant(m, retour)
                retour = nil
            end
        end

        secret_du_hall(m)
    elseif retour ~= nil and niv ~= LEVEL_GALERIE then
        retour = nil
    end

    actionPrecedente = m.action
end

hook_event(HOOK_MARIO_UPDATE, mario_update)

---------------------------------------------------------------------------
-- Commandes de test
---------------------------------------------------------------------------

local function commande_secret(msg)
    local m = gMarioStates[0]
    if msg == "pos" then
        local niv, zone = niveau_actuel()
        djui_chat_message_create(string.format("Niveau %d, zone %d : X=%d  Y=%d  Z=%d  angle=%d",
            niv, zone, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z),
            math.floor((m.faceAngle.y % 65536) * 360 / 65536)))
        return true
    elseif msg == "go" then
        warp_to_level(LEVEL_SALLE_SECRETE, 1, 0)
        return true
    end
    djui_chat_message_create("Utilisation : /secret pos  ou  /secret go")
    return true
end

local function commande_aile(msg)
    local n = tonumber(msg)
    if n == nil or SALLES[n] == nil then
        djui_chat_message_create("Utilisation : /aile 1 à 5  (1 galerie, 2 lave, 3 arène, 4 labyrinthe, 5 tour)")
        return true
    end
    warp_to_warpnode(LEVEL_GALERIE, n, 0, 0x09)
    return true
end

hook_chat_command("secret", "[pos|go] Position de Mario, ou aller à la salle secrète", commande_secret)
hook_chat_command("aile", "[1-5] Aller dans une salle de la nouvelle aile", commande_aile)

hook_chat_command("niveau", "[iles|glacier] Aller dans un des nouveaux niveaux", function(msg)
    for _, tb in ipairs(TABLEAUX) do
        if msg == tb.cle then
            warp_to_warpnode(tb.niveau, 1, 0, 0x0A)
            return true
        end
    end
    djui_chat_message_create("Utilisation : /niveau iles  ou  /niveau glacier")
    return true
end)
