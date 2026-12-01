-- name: Visite photo
-- description: Visite chaque salle et demande une capture.
local VISITES = {
    { "galerie", 51, 1, 0x09 }, { "lave", 51, 2, 0x09 }, { "arene", 51, 3, 0x09 },
    { "labyrinthe", 51, 4, 0x09 }, { "tour", 51, 5, 0x09 }, { "salle_secrete", 50, 1, 0x0A },
}
local i, t, debut = 0, 0, 0
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    debut = debut + 1
    if debut < 150 then return end
    t = t + 1
    if t == 1 then
        i = i + 1
        local v = VISITES[i]
        if v == nil then print("TEST: FIN"); t = -100000; return end
        warp_to_warpnode(v[2], v[3], 0, v[4])
    elseif t == 200 then
        print("CAPTURE " .. VISITES[i][1])
    elseif t == 600 then
        t = 0
    end
end)
