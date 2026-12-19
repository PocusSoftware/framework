local store = require('core.server.gamemodes.games.state')

local games, playerToGame, toPlayer in store

---@param player integer|string
---@param role string? nil clears it
---@param revealTo integer[]?
---@return boolean
local function setRole(player, role, revealTo)
    player = toPlayer(player)
    local game = playerToGame[player]
    if game == nil then
        return false
    end

    game.roles[player] = role
    lib.emitClient(player, lib.CLIENT_EVENT.GAME_ROLE_ASSIGNED, { role = role })

    if role ~= nil and revealTo ~= nil then
        for i = 1, #revealTo do
            local other = toPlayer(revealTo[i])
            if other ~= player and playerToGame[other] == game then
                lib.emitClient(other, lib.CLIENT_EVENT.GAME_ROLE_REVEALED, { player = player, role = role })
            end
        end
    end

    return true
end

---@param player integer|string
---@return string?
local function getRole(player)
    player = toPlayer(player)
    local game = playerToGame[player]
    return game and game.roles[player]
end

---@param id integer
---@param role string
---@return integer[]
local function getPlayersWithRole(id, role)
    ---@type integer[]
    local list = {}
    local game = games[id]
    if game == nil then
        return list
    end

    for player, playerRole in pairs(game.roles) do
        if playerRole == role then
            list[#list + 1] = player
        end
    end
    return list
end

return {
    setRole = setRole,
    getRole = getRole,
    getPlayersWithRole = getPlayersWithRole,
}
