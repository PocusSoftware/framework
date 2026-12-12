local games = require('core.server.gamemodes.games')

local MAX_ROWS <const> = 16
local OWN_COLOUR <const> = 116
local OTHER_COLOUR <const> = 3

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

---@class ScoreboardData
---@field title string
---@field rows ScoreboardRow[]
---@field total integer
---@field page integer
---@field pages integer

lib.callback.register(lib.CALLBACK.GET_SCOREBOARD, function(source, page)
    local viewer = math.tointeger(tonumber(source)) --[[@as integer]]
    local gameId = games.getFromPlayer(viewer)
    local mode = gameId and games.getMode(gameId)
    local players = gameId and (games.getPlayers(gameId) or {}) or GetPlayers()
    local total = #players
    local pages = math.max(1, math.ceil(total / MAX_ROWS))

    -- Start on the viewer's page, including in large free-for-all matches.
    if not page then
        for i = 1, total do
            if tonumber(players[i]) == viewer then
                page = (i - 1) // MAX_ROWS + 1
                break
            end
        end
    end

    page = math.max(1, math.min(page or 1, pages))
    local first = (page - 1) * MAX_ROWS + 1
    local rows = {}
    for i = first, math.min(first + MAX_ROWS - 1, total) do
        local player = math.tointeger(tonumber(players[i])) --[[@as integer]]
        local entry = gameId and mode and gameEntry(gameId, mode, player) or nil
        rows[#rows + 1] = row(player, viewer, entry)
    end
    return { title = mode and mode.label or lib.locale('scoreboard.lobby'), rows = rows, total = total, page = page, pages = pages }
end)
