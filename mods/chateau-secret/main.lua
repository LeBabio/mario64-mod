-- name: Château Secret
-- description: Ajoute une salle secrète au château, avec 2 nouvelles étoiles.\n\nIndice : le cœur du hall cache quelque chose... frappe-le fort, trois fois.\n\nCommandes : /secret pos, /secret go

---------------------------------------------------------------------------
-- Réglages
---------------------------------------------------------------------------

-- Endroit secret dans le hall du château (zone 1 du niveau LEVEL_CASTLE).
-- Utilise "/secret pos" en jeu pour lire la position de Mario et déplacer le secret.
local SECRET_X      = -1024
local SECRET_Z      = 717
local SECRET_RAYON  = 250   -- rayon de la zone, en unités
local NB_FRAPPES    = 3     -- nombre de « pilonnages » à enchaîner
local DELAI_FRAPPES = 150   -- frames (30 par seconde) pour les enchaîner

-- Étoiles de la salle : bits 5 et 6 des étoiles secrètes du château
-- (0-2 = Toad, 3-4 = MIPS dans le jeu d'origine).
local ETOILE_BALCON = 5
local ETOILE_ROUGES = 6

---------------------------------------------------------------------------
-- Déclaration du niveau (fichiers dans levels/salle_secrete)
---------------------------------------------------------------------------

LEVEL_SALLE_SECRETE = level_register("level_salle_secrete_entry", COURSE_NONE,
    "SALLE SECRETE", "secret", 20000, 0x28, 0x28, 0x28)

---------------------------------------------------------------------------
-- Le secret du hall
---------------------------------------------------------------------------

local frappes = 0
local minuteur = 0
local actionPrecedente = 0
local scintillement = 0

local function dans_le_hall()
    local np = gNetworkPlayers[0]
    return np.currLevelNum == LEVEL_CASTLE and np.currAreaIndex == 1
end

local function dans_la_zone(m)
    local dx = m.pos.x - SECRET_X
    local dz = m.pos.z - SECRET_Z
    return dx * dx + dz * dz <= SECRET_RAYON * SECRET_RAYON
end

local function etoiles_obtenues()
    local flags = save_file_get_star_flags(get_current_save_file_num() - 1, -1)
    local n = 0
    if flags & (1 << ETOILE_BALCON) ~= 0 then n = n + 1 end
    if flags & (1 << ETOILE_ROUGES) ~= 0 then n = n + 1 end
    return n
end

local function entrer_salle_secrete(m)
    play_sound(SOUND_MENU_COLLECT_SECRET, m.marioObj.header.gfx.cameraToObject)
    warp_to_level(LEVEL_SALLE_SECRETE, 1, 0)
end

local function mario_update(m)
    -- Uniquement pour le joueur local.
    if m.playerIndex ~= 0 then return end

    if not dans_le_hall() then
        frappes = 0
        actionPrecedente = m.action
        return
    end

    if minuteur > 0 then
        minuteur = minuteur - 1
        if minuteur == 0 then frappes = 0 end
    end

    -- Un pilonnage vient d'atterrir dans la zone ?
    if m.action == ACT_GROUND_POUND_LAND and actionPrecedente ~= ACT_GROUND_POUND_LAND then
        if dans_la_zone(m) then
            frappes = frappes + 1
            minuteur = DELAI_FRAPPES
            if frappes < NB_FRAPPES then
                play_sound(SOUND_GENERAL_SHORT_STAR, m.marioObj.header.gfx.cameraToObject)
            else
                frappes = 0
                entrer_salle_secrete(m)
            end
        else
            frappes = 0
        end
    end
    actionPrecedente = m.action

    -- Petit indice visuel : quelques étincelles de temps en temps sur la zone,
    -- seulement tant que les deux étoiles n'ont pas été trouvées.
    scintillement = scintillement + 1
    if scintillement >= 90 and etoiles_obtenues() < 2 then
        scintillement = 0
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE,
            SECRET_X + math.random(-120, 120), m.floorHeight + 20, SECRET_Z + math.random(-120, 120), nil)
    end
end

hook_event(HOOK_MARIO_UPDATE, mario_update)

---------------------------------------------------------------------------
-- Message d'accueil dans la salle
---------------------------------------------------------------------------

local function on_level_init()
    if gNetworkPlayers[0].currLevelNum == LEVEL_SALLE_SECRETE then
        djui_popup_create("Salle secrète\n" .. etoiles_obtenues() .. " / 2 étoiles trouvées", 2)
    end
end

hook_event(HOOK_ON_LEVEL_INIT, on_level_init)

---------------------------------------------------------------------------
-- Commandes de test : /secret pos  et  /secret go
---------------------------------------------------------------------------

local function commande_secret(msg)
    local m = gMarioStates[0]
    if msg == "pos" then
        local np = gNetworkPlayers[0]
        djui_chat_message_create(string.format("Niveau %d, zone %d : X=%d  Y=%d  Z=%d",
            np.currLevelNum, np.currAreaIndex, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z)))
        return true
    elseif msg == "go" then
        entrer_salle_secrete(m)
        return true
    end
    djui_chat_message_create("Utilisation : /secret pos  ou  /secret go")
    return true
end

hook_chat_command("secret", "[pos|go] Position de Mario, ou aller à la salle secrète", commande_secret)
