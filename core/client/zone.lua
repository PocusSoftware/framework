--- Outside of a game the whole lobby is safe: nobody can fight and weapons are taken away.
--- Modes with `options.safezone` have one around their spawn, where players are ghosted and
--- can not fight.

local ClientConfig = require('core.client.config')

local CHECKPOINT <const> = ClientConfig.Safezone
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

--- The safezone's column, drawn while the player's mode has one.
---@param safezone GameModeSafezone?
local function showCheckpoint(safezone)
    if checkpoint then
        DeleteCheckpoint(checkpoint)
        checkpoint = nil
    end
    if not safezone then return end

    local coords, color = safezone.coords, CHECKPOINT.color
    checkpoint = CreateCheckpoint(CHECKPOINT.checkpointType, coords.x, coords.y, coords.z, coords.x, coords.y, coords.z, safezone.radius, color.r, color.g, color.b, color.a, 0)
end

---@type GameModeSafezone?
local shownSafezone

local function enterLobby()
    inZone = false
    shownSafezone = nil
    showCheckpoint(nil)
    SetEntityAlpha(PlayerPedId(), 255, false)
    enablePvP(false)
    RemoveAllPedWeapons(PlayerPedId(), false)
end

lib.onCache('game', function(game)
    if game == nil then
        enterLobby()
        return
    end

    -- Every state sync brings a new table, the checkpoint is only redone when the zone moved.
    local safezone = game.options?.safezone
    if safezone?.coords ~= shownSafezone?.coords or safezone?.radius ~= shownSafezone?.radius then
        shownSafezone = safezone
        showCheckpoint(safezone)
    end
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
    local safezone = lib.gamemode.option('safezone')
    if safezone then
        inZone = #(GetEntityCoords(PlayerPedId()) - safezone.coords.xyz) <= safezone.radius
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
    showCheckpoint(nil)
end)
