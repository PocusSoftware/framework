--- Outside of a game the whole lobby is safe: nobody can fight and weapons are taken away.
--- FFA games have a safezone around their spawn, where players are ghosted and can not fight.

local SharedConfig = require('core.shared.config')
local ClientConfig = require('core.client.config')

local SAFEZONE <const> = SharedConfig.Safezone
local CHECKPOINT <const> = ClientConfig.Safezone
local FFA_GROUP <const> = 'ffa'
local GHOST_ALPHA <const> = 100

local inZone = false
---@type integer?
local checkpoint

---@param state boolean
local function enablePvP(state)
    -- Teammates are friendlies (client/teams.lua), unless the mode has friendly fire.
    local game = lib.cache.game
    local protectTeam = game ~= nil and game.teams ~= nil and not game.friendlyFire
    SetCanAttackFriendly(PlayerPedId(), state and not protectTeam, false)
    NetworkSetFriendlyFireOption(state)
end

--- The safezone's column, only drawn for players in an FFA game.
---@param shown boolean
local function showCheckpoint(shown)
    if shown == (checkpoint ~= nil) then return end

    if checkpoint then
        DeleteCheckpoint(checkpoint)
        checkpoint = nil
        return
    end

    local coords, color = SAFEZONE.coords, CHECKPOINT.color
    checkpoint = CreateCheckpoint(CHECKPOINT.checkpointType, coords.x, coords.y, coords.z, coords.x, coords.y, coords.z, SAFEZONE.scale, color.r, color.g, color.b, color.a, 0)
end

local function enterLobby()
    inZone = false
    showCheckpoint(false)
    SetEntityAlpha(PlayerPedId(), 255, false)
    enablePvP(false)
    RemoveAllPedWeapons(PlayerPedId(), false)
end

lib.onCache('game', function(game)
    if game == nil then
        enterLobby()
        return
    end

    showCheckpoint(game.group == FFA_GROUP)
    if not inZone then
        enablePvP(true)
    end
end)

-- A weapon that shows up in the lobby, e.g. owned weapons handed out on join, goes again.
lib.onCache('weapon', function(weapon)
    if lib.cache.game == nil and weapon and weapon ~= `WEAPON_UNARMED` then
        RemoveAllPedWeapons(PlayerPedId(), false)
    end
end)

-- Every spawn makes a new ped, it takes the lobby or safezone rules over.
lib.onCache('spawned', function(spawned)
    if not spawned then return end

    if lib.cache.game == nil then
        enterLobby()
        return
    end

    -- The new ped can appear inside the safezone without an enter event for it.
    if lib.cache.game.group == FFA_GROUP then
        inZone = #(GetEntityCoords(PlayerPedId()) - SAFEZONE.coords.xyz) <= SAFEZONE.scale
    end

    SetEntityAlpha(PlayerPedId(), inZone and GHOST_ALPHA or 255, false)
    enablePvP(not inZone)
end)

lib.onClient(lib.CLIENT_EVENT.ZONE_ENTERED, function()
    if lib.cache.game == nil then return end
    inZone = true
    SetEntityAlpha(PlayerPedId(), GHOST_ALPHA, false)
    enablePvP(false)
end)

lib.onClient(lib.CLIENT_EVENT.ZONE_EXITED, function()
    if lib.cache.game == nil then return end
    inZone = false
    SetEntityAlpha(PlayerPedId(), 255, false)
    enablePvP(true)
end)

CreateThread(enterLobby)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end
    showCheckpoint(false)
end)
