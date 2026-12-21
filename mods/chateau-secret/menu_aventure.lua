-- La page « Aventure » du menu Start : dans le menu pause, Z (ou L) ouvre une page qui liste
-- chaque lieu du mod, ses étoiles trouvées et le nom de chacune (en doré si elle est trouvée,
-- en gris sinon). Z encore : page suivante ; après la dernière (5 pages), la page se referme.
-- Elle s'ouvre aussi par une ligne du menu des mods (Mods > Chateau Secret > Page Aventure) et par /aventure.
-- Les noms viennent des tables des autres fichiers (NOMS_ETOILES, ETOILES_ROUTE, ETOILES_VILLAGE,
-- ETOILES_FETE, ETOILES_LABYRINTHE, TABLEAUX_CARNET) : on construit la liste au premier affichage.

-- e = { cours, numéro, nom } (sauvegarde) ou { nil, bit du carnet, nom }
local function trouvee(e) return etoile_est_trouvee(e) end

-- étoiles d'une table indexée { [i] = { cours, numéro, nom } }, dans l'ordre des index
local function depuis_table(t)
    local cles, res = {}, {}
    for k in pairs(t or {}) do table.insert(cles, k) end
    table.sort(cles)
    for _, k in ipairs(cles) do table.insert(res, t[k]) end
    return res
end
-- étoiles d'une table, pour les index donnés (dans cet ordre)
local function depuis_index(t, index)
    local res = {}
    for _, k in ipairs(index) do
        if t and t[k] then table.insert(res, t[k]) end
    end
    return res
end
-- étoiles d'un cours de la sauvegarde, avec leur nom dans NOMS_ETOILES
local function depuis_noms(cours, bits)
    local res = {}
    for _, b in ipairs(bits) do
        table.insert(res, { cours, b, (NOMS_ETOILES[cours] and NOMS_ETOILES[cours][b]) or "?" })
    end
    return res
end

local PAGES = nil
local function construire()
    local carnet = TABLEAUX_CARNET or {}
    local nuit, nuages = carnet[LEVEL_NUIT], carnet[LEVEL_NUAGES]
    PAGES = {
        { titre = "Le château et la Grande Galerie", lieux = {
            { nom = "Le cachot secret", etoiles = depuis_noms(COURSE_NONE, { 5 }) },
            { nom = "La nouvelle aile", etoiles = depuis_noms(COURSE_SA, { 1, 2, 3 }) },
            { nom = "La Tour", etoiles = depuis_noms(COURSE_SA, { 4 }) },
            { nom = "L'Arsenal des Bob-ombs", etoiles = depuis_noms(COURSE_SA, { 5 }) },
            { nom = "La grotte de la rivière", etoiles = depuis_noms(COURSE_SA, { 6 }) },
            { nom = "Les Îles flottantes", etoiles = depuis_noms(COURSE_VCUTM, { 2, 3 }) },
            { nom = "Le Glacier", etoiles = depuis_noms(COURSE_COTMC, { 2, 3 }) },
            { nom = "La Fontaine aux étoiles", etoiles = depuis_noms(COURSE_WMOTR, { 1, 2, 3 }) },
        } },
        { titre = "Les grands tableaux", lieux = {
            { nom = "Les Collines Sucrées", etoiles = depuis_noms(COURSE_CAKE_END, { 0, 1, 2, 3, 4, 5, 6 }) },
            { nom = "La Mine de Cristal", etoiles = (function()
                local t = depuis_noms(COURSE_BITFS, { 1, 2, 3, 4, 5, 6 })
                table.insert(t, { COURSE_BITDW, 1, "100 pièces" })
                return t
            end)() },
            { nom = nuit and nuit.nom or "La Nuit étoilée", etoiles = depuis_table(nuit and nuit.etoiles) },
            { nom = nuages and nuages.nom or "La Mer de nuages", etoiles = depuis_table(nuages and nuages.etoiles) },
        } },
        { titre = "La Grand-Route et la Fête", lieux = {
            { nom = "La Grand-Route", etoiles = depuis_index(ETOILES_ROUTE, { 0, 1, 2, 3, 5, 7, 8, 9, 10 }) },
            { nom = "Le Verger Volant", etoiles = depuis_index(ETOILES_ROUTE, { 11, 12 }) },
            { nom = "La Fête Foraine", etoiles = depuis_table(ETOILES_FETE) },
        } },
        { titre = "Bourg-Champignon, la Galerie et les Coulisses", lieux = {
            { nom = "Bourg-Champignon", etoiles = depuis_table(ETOILES_VILLAGE) },
            { nom = "La Galerie sans fin", etoiles = depuis_table(ETOILES_LABYRINTHE) },
            { nom = "Les Coulisses", etoiles = depuis_table(carnet[LEVEL_COULISSES] and carnet[LEVEL_COULISSES].etoiles) },
        } },
        { titre = "Au-delà du Bourg", lieux = {
            { nom = "La Vallée du Miroir", etoiles = depuis_table(carnet[LEVEL_VALLEE] and carnet[LEVEL_VALLEE].etoiles) },
        } },
        -- le tableau secret de la mairie : ses noms restent cachés (« ??? ») tant qu'il est fermé
        { titre = "Le tableau secret", secret = true, lieux = {
            { nom = "Les Trois Époques", etoiles = depuis_table(carnet[LEVEL_EPOQUES] and carnet[LEVEL_EPOQUES].etoiles) },
        } },
    }
end

local function compte(etoiles)
    local n = 0
    for _, e in ipairs(etoiles) do if trouvee(e) then n = n + 1 end end
    return n
end
local function total()
    local n, nb = 0, 0
    for _, p in ipairs(PAGES) do
        for _, l in ipairs(p.lieux) do n, nb = n + compte(l.etoiles), nb + #l.etoiles end
    end
    return n, nb
end

-- Toutes les étoiles du mod, sauf celles du tableau secret : c'est ce qu'il faut pour l'ouvrir
-- (voyage_epoques.lua). Rend (trouvées, total).
function etoiles_du_mod()
    if PAGES == nil then construire() end
    local n, nb = 0, 0
    for _, p in ipairs(PAGES) do
        if not p.secret then
            for _, l in ipairs(p.lieux) do n, nb = n + compte(l.etoiles), nb + #l.etoiles end
        end
    end
    return n, nb
end

---------------------------------------------------------------------------
-- Ouvrir, tourner les pages
---------------------------------------------------------------------------
local page = 0              -- 0 : fermée
local image = 0             -- compteur d'images (HOOK_UPDATE) : un appui = un seul changement
local dernierAppui = -1
local parMenu = false        -- ouverte par le bouton du menu des mods (et pas par Z dans le menu pause)
hook_event(HOOK_UPDATE, function()
    image = image + 1
    if page == 0 then parMenu = false end
    if not is_game_paused() and not parMenu then page = 0 end
end)

local function tourner_page()
    if PAGES == nil then construire() end
    page = page + 1
    if page > #PAGES then page = 0 end
    play_sound(page == 0 and SOUND_MENU_PAUSE_HIGHPRIO or SOUND_MENU_CHANGE_SELECT, gGlobalSoundSource)
end

-- Une ligne dans le menu pause (Mods > Le Château Secret) : ouvre la page sans dépendre de la touche Z
-- (utile si les touches ont été changées). Hors du menu pause, A ou Z tournent les pages, B ferme, et
-- Mario ne bouge pas tant que la page est ouverte.
hook_mod_menu_button("Page Aventure (les étoiles de chaque lieu)", function(index)
    page, parMenu = 0, true
    tourner_page()
end)
-- et dans le chat : /aventure
hook_chat_command("aventure", "- ouvre la page Aventure (les étoiles de chaque lieu)", function(msg)
    page, parMenu = 0, true
    tourner_page()
    return true
end)
hook_event(HOOK_BEFORE_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or not parMenu or page == 0 or is_game_paused() then return end
    local c = m.controller
    if dernierAppui ~= image then
        if c.buttonPressed & B_BUTTON ~= 0 then
            dernierAppui = image
            page = 0
            play_sound(SOUND_MENU_PAUSE_HIGHPRIO, gGlobalSoundSource)
        elseif c.buttonPressed & (A_BUTTON | Z_TRIG | L_TRIG) ~= 0 then
            dernierAppui = image
            tourner_page()
        end
    end
    c.buttonPressed, c.buttonDown = 0, 0
    c.stickX, c.stickY, c.stickMag = 0, 0, 0
end)

local function appui()
    local c = gMarioStates[0].controller
    if c == nil or (c.buttonPressed & (Z_TRIG | L_TRIG)) == 0 or dernierAppui == image then return end
    dernierAppui = image
    tourner_page()
end

---------------------------------------------------------------------------
-- Dessin
---------------------------------------------------------------------------
local function texte(t, x, y, s, r, g, b, a)
    djui_hud_set_color(0, 0, 0, a or 255)
    djui_hud_print_text(t, x + 2 * s, y + 2 * s, s)
    djui_hud_set_color(r, g, b, a or 255)
    djui_hud_print_text(t, x, y, s)
end

local function dessiner_page(p)
    local W, H = djui_hud_get_screen_width(), djui_hud_get_screen_height()
    -- le nombre de lignes de la plus longue colonne donne la taille du texte
    local colonnes = { {}, {} }
    local lignes = { 0, 0 }
    local tous = 0
    for _, l in ipairs(p.lieux) do tous = tous + #l.etoiles + 2 end
    local c = 1
    for _, l in ipairs(p.lieux) do
        if c == 1 and lignes[1] > 0 and lignes[1] + (#l.etoiles + 2) / 2 > tous / 2 then c = 2 end
        table.insert(colonnes[c], l)
        lignes[c] = lignes[c] + #l.etoiles + 2
    end
    local n = math.max(lignes[1], lignes[2]) + 4
    local marge = W * 0.05
    local haut, bas = H * 0.06, H * 0.94
    local pas = math.min(H * 0.045, (bas - haut) / n)
    local s = pas / 34
    djui_hud_set_color(12, 12, 40, 248)
    djui_hud_render_rect(marge * 0.6, haut - pas * 0.4, W - marge * 1.2, bas - haut + pas * 0.6)
    -- titre, page, total
    local trouvees, nb = total()
    texte("AVENTURE", marge, haut, s * 1.3, 255, 220, 80)
    local xt = marge + djui_hud_measure_text("AVENTURE") * s * 1.3 + 40 * s
    texte(string.format("%s   (page %d / %d)", p.titre, page, #PAGES), xt, haut + 6 * s, s, 255, 255, 255)
    local tot = string.format("%d / %d étoiles", trouvees, nb)
    texte(tot, W - marge - djui_hud_measure_text(tot) * s, haut + 6 * s, s, 255, 220, 80)
    local cache = p.secret and not (tableau_epoques_ouvert and tableau_epoques_ouvert())
    if cache then
        local n0, nb0 = etoiles_du_mod()
        local t = string.format("Il s'ouvrira avec toutes les étoiles du mod (%d / %d).", n0, nb0)
        texte(t, marge, bas - pas * 2.2, s, 200, 200, 255)
    end
    local largeur = (W - 2 * marge) / 2
    for c = 1, 2 do
        local x, y = marge + (c - 1) * largeur, haut + pas * 2
        for _, l in ipairs(colonnes[c]) do
            local k = compte(l.etoiles)
            local fini = k == #l.etoiles
            texte(string.format("%s  %d / %d", cache and "???" or l.nom, k, #l.etoiles), x, y, s, fini and 255 or 150, fini and 220 or 200, fini and 80 or 255)
            y = y + pas
            for _, e in ipairs(l.etoiles) do
                local ok = trouvee(e)
                if ok then djui_hud_set_color(255, 255, 255, 255) else djui_hud_set_color(60, 60, 80, 255) end
                djui_hud_render_texture(gTextures.star, x + 12 * s, y + 4 * s, s * 1.6, s * 1.6)
                if ok then
                    texte(e[3], x + 48 * s, y, s, 255, 220, 80)
                else
                    texte(cache and "???" or e[3], x + 48 * s, y, s, 140, 140, 150)
                end
                y = y + pas
            end
            y = y + pas
        end
    end
    local aide = page < #PAGES and "Z : page suivante" or "Z : fermer"
    if parMenu and not is_game_paused() then
        aide = page < #PAGES and "A : page suivante    B : fermer" or "A ou B : fermer"
    end
    texte(aide, W - marge - djui_hud_measure_text(aide) * s, bas - pas, s, 200, 200, 200)
end

hook_event(HOOK_ON_HUD_RENDER, function()
    if not is_game_paused() and not (parMenu and page > 0) then return end
    if is_game_paused() then appui() end
    djui_hud_set_resolution(RESOLUTION_DJUI)
    djui_hud_set_font(FONT_NORMAL)
    if page == 0 then
        -- un rappel discret, en bas de l'écran du menu pause
        local W, H = djui_hud_get_screen_width(), djui_hud_get_screen_height()
        local s = H / 750
        local t = "Z : page Aventure (ou : Mods > Chateau Secret, ou /aventure)"
        texte(t, (W - djui_hud_measure_text(t) * s) / 2, H * 0.93, s, 255, 220, 80)
        return
    end
    dessiner_page(PAGES[page])
end)
