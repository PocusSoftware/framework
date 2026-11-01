local games = require('core.server.gamemodes.games')

local MAX_ROWS <const> = 16
local OWN_COLOUR <const> = 116 -- HUD_COLOUR_FREEMODE
local OTHER_COLOUR <const> = 3 -- HUD_COLOUR_GREY

---@class ScoreboardRow
---@field serverId integer
---@field name string
---@field level integer? set by whatever tracks levels (the economy addon), through the `scoreboard:row` hook
---@field text string
---@field colour integer HUD colour id

---@param player integer
---@param viewer integer
---@param entry ScoreboardEntry?
---@return ScoreboardRow
local function row(player, viewer, entry)
    local key = tostring(player)
    local result = {
        serverId = player,
        name = GetPlayerName(key) or key,
        text = entry?.text or '',
        colour = entry?.colour or (player == viewer and OWN_COLOUR or OTHER_COLOUR),
    }
    lib.hook.emit('scoreboard:row', player, result)
    return result
end

--- A player's row inside a game: the mode's own entry, else their team colour and kills.
---@param gameId integer
---@param mode GameMode
---@param player integer
---@return ScoreboardEntry
local function gameEntry(gameId, mode, player)
    local entry = mode.scoreboard and mode.scoreboard(gameId, player) or {}

    if entry.colour == nil then
        local teamId = games.getTeam(player)
        for _, team in ipairs(mode.teams or {}) do
            if team.id == teamId then
                entry.colour = team.hudColour
            end
        end
    end

    if entry.text == nil then
        local kills, deaths = games.getStats(player)
        entry.text = lib.locale('scoreboard.kills', kills or 0, deaths or 0)
    end

    return entry
end

--- The players of the caller's game with what the mode wants to show, or everyone online
--- outside of a game.
lib.callback.register(lib.CALLBACK.GET_SCOREBOARD, function(source)
    local viewer = math.tointeger(tonumber(source)) --[[@as integer]]
    local gameId = games.getFromPlayer(viewer)
    local rows = {}

    if gameId then
        local mode = games.getMode(gameId) --[[@as GameMode]]
        for _, player in ipairs(games.getPlayers(gameId) or {}) do
            if #rows >= MAX_ROWS then break end
            rows[#rows + 1] = row(player, viewer, gameEntry(gameId, mode, player))
        end
        return { title = mode.label, rows = rows }
    end

    for _, key in ipairs(GetPlayers()) do
        if #rows >= MAX_ROWS then break end
        local player = math.tointeger(tonumber(key)) --[[@as integer]]
        rows[#rows + 1] = row(player, viewer, nil)
    end
    return { title = lib.locale('scoreboard.lobby'), rows = rows }
end)
