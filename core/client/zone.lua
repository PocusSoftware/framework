local ClientConfig = require('core.config.client')

local CHECKPOINT <const> = ClientConfig.Safezone
local GHOST_ALPHA <const> = 100

local inZone = false
---@type integer?
local checkpoint

---@param state boolean
local function enablePvP(state)
    local game = lib.cache.game
    local protectTeam = game ~= nil and game.teams ~= nil and not game.friendlyFire
    SetCanAttackFriendly(lib.cache.ped, state and not protectTeam, false)
    NetworkSetFriendlyFireOption(state)
    SetPlayerInvincible(lib.cache.playerId, not state)
end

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

    local safezone = game.options?.safezone
    if safezone?.coords ~= shownSafezone?.coords or safezone?.radius ~= shownSafezone?.radius then
        shownSafezone = safezone
        showCheckpoint(safezone)
    end
    if not inZone then
        enablePvP(true)
    end
end)

lib.onCache('weapon', function(weapon)
    if lib.cache.game == nil and weapon and weapon ~= `WEAPON_UNARMED` then
        RemoveAllPedWeapons(PlayerPedId(), false)
    end
end)

lib.onCache('spawned', function(spawned)
    if not spawned then return end

    if lib.cache.game == nil then
        enterLobby()
        return
    end

    local safezone = core.gamemode.option('safezone')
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
