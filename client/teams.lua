-- Roles are private, so they come in their own events instead of the game state.

local hud = require('client.nativehud')
local sounds = require('client.ui.sounds')

local ROLE_DURATION <const> = 4000

lib.onClient(lib.CLIENT_EVENT.GAME_ROLE_ASSIGNED, function(payload)
    lib.cache.set('gameRole', payload.role)

    if payload.role then
        sounds.play('role')
        hud.midsized(lib.locale('gamemodes.role_title'), lib.locale('gamemodes.role_assigned', payload.role), hud.HUD_COLOURS.red, ROLE_DURATION)
    end
end)

lib.onClient(lib.CLIENT_EVENT.GAME_ROLE_REVEALED, function(payload)
    local name = GetPlayerName(GetPlayerFromServerId(payload.player))
    hud.feed(lib.locale('gamemodes.role_revealed', name, payload.role))
end)

-- Without friendly fire teammates share a relationship group of friendlies, enemy teams hate
-- each other, and the own ped can not attack friendlies (client/zone.lua). The shooter's game
-- then never applies a hit on a teammate, which the server could only cancel too late.

local RELATIONSHIP_COMPANION <const> = 0
local RELATIONSHIP_HATE <const> = 5
local TEAM_CHECK <const> = 500
local PLAYER_GROUP <const> = GetHashKey('PLAYER') -- signed, as the natives return group hashes

---@type table<string, integer> team id -> relationship group hash
local teamGroups = {}

---@param teamId string
---@return integer
local function teamGroup(teamId)
    local group = teamGroups[teamId]
    if group then return group end

    local _, hash = AddRelationshipGroup(('POCUS_TEAM_%s'):format(teamId))
    for _, other in pairs(teamGroups) do
        SetRelationshipBetweenGroups(RELATIONSHIP_HATE, hash, other)
        SetRelationshipBetweenGroups(RELATIONSHIP_HATE, other, hash)
    end
    SetRelationshipBetweenGroups(RELATIONSHIP_COMPANION, hash, hash)
    teamGroups[teamId] = hash
    return hash
end

---@param game ClientPayload.GameState?
---@return boolean
local function protectsTeam(game)
    return game ~= nil and game.teams ~= nil and not game.friendlyFire
end

---@param ped integer
---@param group integer
local function setGroup(ped, group)
    if ped ~= 0 and GetPedRelationshipGroupHash(ped) ~= group then
        SetPedRelationshipGroupHash(ped, group)
    end
end

--- Puts every player of the game, the own ped included, into their team's group. Remote peds
--- are set too, every client sees the others through its own groups.
---@param game ClientPayload.GameState
local function applyTeamGroups(game)
    for teamId, team in pairs(game.teams --[[@as table]]) do
        local group = teamGroup(teamId)
        for _, serverId in ipairs(team.players or {}) do
            local player = GetPlayerFromServerId(serverId)
            if player ~= -1 then
                setGroup(GetPlayerPed(player), group)
            end
        end
    end
end

local function resetGroups()
    for _, player in ipairs(GetActivePlayers()) do
        setGroup(GetPlayerPed(player), PLAYER_GROUP)
    end
end

local protecting = false

-- A new ped, own or remote, starts in the default group again, so the groups are kept up.
CreateThread(function()
    while true do
        local game = lib.cache.game
        if protectsTeam(game) then
            protecting = true
            applyTeamGroups(game --[[@as ClientPayload.GameState]])
        elseif protecting then
            protecting = false
            resetGroups()
        end
        Wait(TEAM_CHECK)
    end
end)

lib.onCache('game', function(game)
    if protectsTeam(game) then
        protecting = true
        applyTeamGroups(game)
    end
end)
