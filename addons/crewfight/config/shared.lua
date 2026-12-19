---@type { teamA: vector4[], teamB: vector4[] }
local arena = { teamA = {}, teamB = {} }
for i = -2, 2 do
    local y = -3076.0 + i * 1.5
    arena.teamA[#arena.teamA + 1] = vec4(932.9821, y, 341.2968, 268.8092)
    arena.teamB[#arena.teamB + 1] = vec4(994.4987, y, 341.2969, 92.1700)
end

return { Arena = arena }
